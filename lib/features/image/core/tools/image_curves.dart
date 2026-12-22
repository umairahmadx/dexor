import 'dart:io';
import 'dart:typed_data';

import 'package:image/image.dart' as img;
import 'package:path_provider/path_provider.dart';

class CurvePoint {
  const CurvePoint(this.input, this.output);

  final int input;
  final int output;
}

class ImageCurvePreset {
  const ImageCurvePreset({
    required this.id,
    required this.name,
    required this.points,
  });

  final String id;
  final String name;
  final List<CurvePoint> points;
}

const imageCurveChannels = <String>['rgb', 'red', 'green', 'blue'];

const imageCurvePresets = <ImageCurvePreset>[
  ImageCurvePreset(
    id: 'linear',
    name: 'Linear (identity)',
    points: [CurvePoint(0, 0), CurvePoint(255, 255)],
  ),
  ImageCurvePreset(
    id: 'brighten',
    name: 'Brighten',
    points: [CurvePoint(0, 0), CurvePoint(128, 160), CurvePoint(255, 255)],
  ),
  ImageCurvePreset(
    id: 'darken',
    name: 'Darken',
    points: [CurvePoint(0, 0), CurvePoint(128, 96), CurvePoint(255, 255)],
  ),
  ImageCurvePreset(
    id: 'contrast',
    name: 'Contrast',
    points: [
      CurvePoint(0, 0),
      CurvePoint(64, 32),
      CurvePoint(192, 224),
      CurvePoint(255, 255),
    ],
  ),
  ImageCurvePreset(
    id: 'fade',
    name: 'Fade',
    points: [CurvePoint(0, 32), CurvePoint(128, 148), CurvePoint(255, 223)],
  ),
  ImageCurvePreset(
    id: 'invert',
    name: 'Invert',
    points: [CurvePoint(0, 255), CurvePoint(255, 0)],
  ),
];

/// Builds a 256-entry lookup table from piecewise-linear control points.
List<int> buildCurveLut(List<CurvePoint> points) {
  if (points.length < 2) {
    throw ArgumentError('Curve requires at least 2 control points.');
  }
  var previousInput = -1;
  for (final point in points) {
    if (point.input < 0 || point.input > 255) {
      throw ArgumentError('Curve input values must be between 0 and 255.');
    }
    if (point.output < 0 || point.output > 255) {
      throw ArgumentError('Curve output values must be between 0 and 255.');
    }
    if (point.input <= previousInput) {
      throw ArgumentError('Curve input values must be strictly increasing.');
    }
    previousInput = point.input;
  }
  final lut = List<int>.filled(256, 0);
  for (var value = 0; value <= 255; value++) {
    if (value <= points.first.input) {
      lut[value] = points.first.output;
      continue;
    }
    if (value >= points.last.input) {
      lut[value] = points.last.output;
      continue;
    }
    for (var index = 0; index < points.length - 1; index++) {
      final start = points[index];
      final end = points[index + 1];
      if (value >= start.input && value <= end.input) {
        final span = end.input - start.input;
        final ratio = (value - start.input) / span;
        lut[value] = (start.output + (end.output - start.output) * ratio)
            .round()
            .clamp(0, 255)
            .toInt();
        break;
      }
    }
  }
  return lut;
}

String formatCurvePoints(List<CurvePoint> points) =>
    points.map((point) => '${point.input},${point.output}').join('; ');

List<CurvePoint> parseCurvePoints(String input) {
  final trimmed = input.trim();
  if (trimmed.isEmpty) {
    throw const FormatException('Enter at least two control points.');
  }
  final points = <CurvePoint>[];
  for (final segment in trimmed.split(RegExp(r'[;\n]+'))) {
    final part = segment.trim();
    if (part.isEmpty) continue;
    final pieces = part.split(RegExp(r'[,\s:]+')).where((p) => p.isNotEmpty);
    final values = pieces.toList(growable: false);
    if (values.length != 2) {
      throw FormatException('Invalid curve point "$part". Use input,output.');
    }
    final x = int.tryParse(values[0]);
    final y = int.tryParse(values[1]);
    if (x == null || y == null) {
      throw FormatException('Curve point "$part" must use whole numbers.');
    }
    points.add(CurvePoint(x, y));
  }
  if (points.length < 2) {
    throw const FormatException('Curve requires at least 2 control points.');
  }
  try {
    buildCurveLut(points);
  } on ArgumentError catch (error) {
    throw FormatException('${error.message}');
  }
  return List<CurvePoint>.unmodifiable(points);
}

class ImageCurves {
  const ImageCurves._();

  static img.Image apply(
    img.Image source, {
    required List<CurvePoint> points,
    String channel = 'rgb',
  }) {
    if (!imageCurveChannels.contains(channel)) {
      throw ArgumentError('Channel must be one of: rgb, red, green, blue.');
    }
    final lut = buildCurveLut(points);
    final output = img.Image.from(source);
    final applyAll = channel == 'rgb';
    for (var y = 0; y < source.height; y++) {
      for (var x = 0; x < source.width; x++) {
        final pixel = source.getPixel(x, y);
        final red = pixel.r.toInt();
        final green = pixel.g.toInt();
        final blue = pixel.b.toInt();
        output.setPixelRgba(
          x,
          y,
          applyAll || channel == 'red' ? lut[red] : red,
          applyAll || channel == 'green' ? lut[green] : green,
          applyAll || channel == 'blue' ? lut[blue] : blue,
          pixel.a.toInt(),
        );
      }
    }
    return output;
  }

  static Uint8List applyBytes(
    Uint8List bytes, {
    required List<CurvePoint> points,
    String channel = 'rgb',
    String outputFormat = 'png',
    int jpegQuality = 92,
  }) {
    final format = outputFormat.toLowerCase();
    if (format != 'png' && format != 'jpg' && format != 'jpeg') {
      throw ArgumentError("Output format must be 'png' or 'jpg'.");
    }
    if (jpegQuality < 1 || jpegQuality > 100) {
      throw ArgumentError('JPEG quality must be between 1 and 100.');
    }
    img.Image? decoded;
    try {
      decoded = img.decodeImage(bytes);
    } catch (_) {
      decoded = null;
    }
    if (decoded == null) {
      throw const FormatException('Unsupported or invalid image.');
    }
    final result = apply(decoded, points: points, channel: channel);
    if (format == 'png') {
      return Uint8List.fromList(img.encodePng(result));
    }
    final flattened = img.Image(width: result.width, height: result.height);
    img.fill(flattened, color: img.ColorRgb8(255, 255, 255));
    img.compositeImage(flattened, result);
    return Uint8List.fromList(img.encodeJpg(flattened, quality: jpegQuality));
  }

  static Future<File> applyFile(
    File input, {
    required List<CurvePoint> points,
    String channel = 'rgb',
    String outputFormat = 'png',
    int jpegQuality = 92,
  }) async {
    final bytes = await input.readAsBytes();
    final processed = applyBytes(
      bytes,
      points: points,
      channel: channel,
      outputFormat: outputFormat,
      jpegQuality: jpegQuality,
    );
    final directory = await getApplicationDocumentsDirectory();
    final isPng = outputFormat.toLowerCase() == 'png';
    final output = File(
      '${directory.path}/curves_${DateTime.now().millisecondsSinceEpoch}.${isPng ? 'png' : 'jpg'}',
    );
    await output.writeAsBytes(processed, flush: true);
    return output;
  }
}
