import 'dart:io';
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:image/image.dart' as img;

class HistogramChannel {
  const HistogramChannel({
    required this.counts,
    required this.minValue,
    required this.maxValue,
    required this.mean,
  });

  final List<int> counts;
  final int minValue;
  final int maxValue;
  final double mean;

  int get peakCount => counts.fold<int>(0, math.max);

  double blackRatio(int totalPixels) =>
      totalPixels <= 0 ? 0 : counts[0] / totalPixels;

  double whiteRatio(int totalPixels) =>
      totalPixels <= 0 ? 0 : counts[255] / totalPixels;
}

class ImageHistogramResult {
  const ImageHistogramResult({
    required this.red,
    required this.green,
    required this.blue,
    required this.luminance,
    required this.totalPixels,
    required this.sampledWidth,
    required this.sampledHeight,
  });

  final HistogramChannel red;
  final HistogramChannel green;
  final HistogramChannel blue;
  final HistogramChannel luminance;
  final int totalPixels;
  final int sampledWidth;
  final int sampledHeight;
}

class ImageHistogram {
  const ImageHistogram._();

  static HistogramChannel _buildChannel(List<int> counts, int total) {
    var minValue = 0;
    while (minValue < 256 && counts[minValue] == 0) {
      minValue++;
    }
    if (minValue > 255) minValue = 0;
    var maxValue = 255;
    while (maxValue >= 0 && counts[maxValue] == 0) {
      maxValue--;
    }
    if (maxValue < 0) maxValue = 0;
    var weighted = 0;
    for (var value = 0; value < 256; value++) {
      weighted += value * counts[value];
    }
    return HistogramChannel(
      counts: List<int>.unmodifiable(counts),
      minValue: minValue,
      maxValue: maxValue,
      mean: total == 0 ? 0 : weighted / total,
    );
  }

  static ImageHistogramResult analyze(
    img.Image source, {
    int maxSampleDimension = 512,
  }) {
    if (source.width <= 0 || source.height <= 0) {
      throw ArgumentError('Image has no pixels.');
    }
    if (maxSampleDimension < 1) {
      throw ArgumentError.value(maxSampleDimension, 'maxSampleDimension');
    }
    var sampled = source;
    final maxSide = math.max(source.width, source.height);
    if (maxSide > maxSampleDimension) {
      final scale = maxSampleDimension / maxSide;
      sampled = img.copyResize(
        source,
        width: (source.width * scale).round().clamp(1, maxSide).toInt(),
        height: (source.height * scale).round().clamp(1, maxSide).toInt(),
        interpolation: img.Interpolation.average,
      );
    }
    final redCounts = List<int>.filled(256, 0);
    final greenCounts = List<int>.filled(256, 0);
    final blueCounts = List<int>.filled(256, 0);
    final lumaCounts = List<int>.filled(256, 0);
    var total = 0;
    for (var y = 0; y < sampled.height; y++) {
      for (var x = 0; x < sampled.width; x++) {
        final pixel = sampled.getPixel(x, y);
        if (pixel.a < 32) continue;
        final r = pixel.r.toInt().clamp(0, 255).toInt();
        final g = pixel.g.toInt().clamp(0, 255).toInt();
        final b = pixel.b.toInt().clamp(0, 255).toInt();
        final luma = (0.299 * r + 0.587 * g + 0.114 * b)
            .round()
            .clamp(0, 255)
            .toInt();
        redCounts[r]++;
        greenCounts[g]++;
        blueCounts[b]++;
        lumaCounts[luma]++;
        total++;
      }
    }
    return ImageHistogramResult(
      red: _buildChannel(redCounts, total),
      green: _buildChannel(greenCounts, total),
      blue: _buildChannel(blueCounts, total),
      luminance: _buildChannel(lumaCounts, total),
      totalPixels: total,
      sampledWidth: sampled.width,
      sampledHeight: sampled.height,
    );
  }

  static ImageHistogramResult analyzeBytes(
    Uint8List bytes, {
    int maxSampleDimension = 512,
  }) {
    final img.Image decoded;
    try {
      final result = img.decodeImage(bytes);
      if (result == null) {
        throw const FormatException('Unsupported or invalid image.');
      }
      decoded = result;
    } on FormatException {
      rethrow;
    } catch (_) {
      throw const FormatException('Unsupported or invalid image.');
    }
    return analyze(decoded, maxSampleDimension: maxSampleDimension);
  }

  static Future<ImageHistogramResult> analyzeFile(
    File file, {
    int maxSampleDimension = 512,
  }) async {
    return analyzeBytes(
      await file.readAsBytes(),
      maxSampleDimension: maxSampleDimension,
    );
  }
}
