import 'dart:io';
import 'dart:typed_data';

import 'package:image/image.dart' as img;
import 'package:path_provider/path_provider.dart';

class ImageConvolutionPreset {
  const ImageConvolutionPreset({
    required this.name,
    required this.kernel,
    this.divisor = 1,
    this.bias = 0,
  });

  final String name;
  final List<double> kernel;
  final double divisor;
  final double bias;
}

const List<ImageConvolutionPreset> imageConvolutionPresets = [
  ImageConvolutionPreset(
    name: 'Identity',
    kernel: [0.0, 0.0, 0.0, 0.0, 1.0, 0.0, 0.0, 0.0, 0.0],
  ),
  ImageConvolutionPreset(
    name: 'Sharpen',
    kernel: [0.0, -1.0, 0.0, -1.0, 5.0, -1.0, 0.0, -1.0, 0.0],
  ),
  ImageConvolutionPreset(
    name: 'Box Blur',
    kernel: [1.0, 1.0, 1.0, 1.0, 1.0, 1.0, 1.0, 1.0, 1.0],
    divisor: 9,
  ),
  ImageConvolutionPreset(
    name: 'Gaussian Blur',
    kernel: [1.0, 2.0, 1.0, 2.0, 4.0, 2.0, 1.0, 2.0, 1.0],
    divisor: 16,
  ),
  ImageConvolutionPreset(
    name: 'Edge Detect',
    kernel: [-1.0, -1.0, -1.0, -1.0, 8.0, -1.0, -1.0, -1.0, -1.0],
  ),
  ImageConvolutionPreset(
    name: 'Emboss',
    kernel: [-2.0, -1.0, 0.0, -1.0, 1.0, 1.0, 0.0, 1.0, 2.0],
    bias: 128,
  ),
];

List<double> parseImageKernel(String input) {
  final trimmed = input.trim();
  if (trimmed.isEmpty) {
    throw const FormatException(
      'Enter 9 kernel values separated by spaces, commas, or newlines.',
    );
  }
  final tokens = trimmed
      .split(RegExp(r'[\s,;]+'))
      .where((token) => token.isNotEmpty)
      .toList();
  if (tokens.length != 9) {
    throw const FormatException('Kernel must contain exactly 9 values (3×3).');
  }
  final kernel = <double>[];
  for (final token in tokens) {
    final value = double.tryParse(token);
    if (value == null || !value.isFinite) {
      throw const FormatException('Kernel values must be finite numbers.');
    }
    kernel.add(value);
  }
  return kernel;
}

String _formatKernelValue(double value) {
  if (value == value.roundToDouble()) return value.toInt().toString();
  var text = value.toStringAsFixed(3);
  text = text.replaceFirst(RegExp(r'0+$'), '');
  if (text.endsWith('.')) text = text.substring(0, text.length - 1);
  return text == '-0' ? '0' : text;
}

String formatImageKernel(List<double> kernel) {
  if (kernel.length != 9) {
    throw ArgumentError('Kernel must contain exactly 9 values.');
  }
  for (final value in kernel) {
    if (!value.isFinite) {
      throw ArgumentError('Kernel values must be finite.');
    }
  }
  final rows = <String>[];
  for (var row = 0; row < 3; row++) {
    rows.add(
      '${_formatKernelValue(kernel[row * 3])}, '
      '${_formatKernelValue(kernel[row * 3 + 1])}, '
      '${_formatKernelValue(kernel[row * 3 + 2])}',
    );
  }
  return rows.join('\n');
}

class ImageConvolution {
  const ImageConvolution._();

  static void _validate(List<double> kernel, double divisor, double bias) {
    if (kernel.length != 9) {
      throw ArgumentError('Kernel must contain exactly 9 values.');
    }
    for (final value in kernel) {
      if (!value.isFinite) {
        throw ArgumentError('Kernel values must be finite.');
      }
    }
    if (!divisor.isFinite || divisor == 0) {
      throw ArgumentError('Divisor must be a non-zero finite number.');
    }
    if (!bias.isFinite || bias < -255 || bias > 255) {
      throw ArgumentError('Bias must be between -255 and 255.');
    }
  }

  static String _normalizeFormat(String outputFormat) {
    final format = outputFormat.trim().toLowerCase();
    if (format == 'png' || format == 'jpg' || format == 'jpeg') {
      return format;
    }
    throw ArgumentError("Output format must be 'png' or 'jpg'.");
  }

  /// Applies an arbitrary 3×3 convolution kernel independently to RGB channels.
  static img.Image apply(
    img.Image source, {
    required List<double> kernel,
    double divisor = 1,
    double bias = 0,
  }) {
    _validate(kernel, divisor, bias);
    final width = source.width;
    final height = source.height;
    final output = img.Image(width: width, height: height, numChannels: 4);
    if (width == 0 || height == 0) return output;
    final count = width * height;
    final redChannel = Uint8List(count);
    final greenChannel = Uint8List(count);
    final blueChannel = Uint8List(count);
    final alphaChannel = Uint8List(count);
    final grayscale = source.numChannels == 1 || source.numChannels == 2;
    for (var y = 0; y < height; y++) {
      for (var x = 0; x < width; x++) {
        final pixel = source.getPixel(x, y);
        final index = y * width + x;
        final red = pixel.r.toInt().clamp(0, 255).toInt();
        redChannel[index] = red;
        greenChannel[index] = grayscale
            ? red
            : pixel.g.toInt().clamp(0, 255).toInt();
        blueChannel[index] = grayscale
            ? red
            : pixel.b.toInt().clamp(0, 255).toInt();
        alphaChannel[index] = pixel.a.toInt().clamp(0, 255).toInt();
      }
    }
    for (var y = 0; y < height; y++) {
      for (var x = 0; x < width; x++) {
        var sumRed = 0.0;
        var sumGreen = 0.0;
        var sumBlue = 0.0;
        var kernelIndex = 0;
        for (var offsetY = -1; offsetY <= 1; offsetY++) {
          final rawY = y + offsetY;
          final sampleY = rawY < 0 ? 0 : (rawY >= height ? height - 1 : rawY);
          for (var offsetX = -1; offsetX <= 1; offsetX++) {
            final weight = kernel[kernelIndex++];
            if (weight == 0) continue;
            final rawX = x + offsetX;
            final sampleX = rawX < 0 ? 0 : (rawX >= width ? width - 1 : rawX);
            final sampleIndex = sampleY * width + sampleX;
            sumRed += redChannel[sampleIndex] * weight;
            sumGreen += greenChannel[sampleIndex] * weight;
            sumBlue += blueChannel[sampleIndex] * weight;
          }
        }
        final index = y * width + x;
        final outRed = (sumRed / divisor + bias).round().clamp(0, 255).toInt();
        final outGreen = (sumGreen / divisor + bias)
            .round()
            .clamp(0, 255)
            .toInt();
        final outBlue = (sumBlue / divisor + bias)
            .round()
            .clamp(0, 255)
            .toInt();
        output.setPixelRgba(
          x,
          y,
          outRed,
          outGreen,
          outBlue,
          alphaChannel[index],
        );
      }
    }
    return output;
  }

  /// Applies a convolution kernel to encoded image bytes.
  static Uint8List applyBytes(
    Uint8List bytes, {
    required List<double> kernel,
    double divisor = 1,
    double bias = 0,
    String outputFormat = 'png',
    int jpegQuality = 92,
  }) {
    _validate(kernel, divisor, bias);
    final format = _normalizeFormat(outputFormat);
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
    final result = apply(decoded, kernel: kernel, divisor: divisor, bias: bias);
    if (format == 'png') {
      return Uint8List.fromList(img.encodePng(result));
    }
    return Uint8List.fromList(img.encodeJpg(result, quality: jpegQuality));
  }

  /// Applies a convolution kernel to a file and saves it to documents.
  static Future<File> applyFile(
    File input, {
    required List<double> kernel,
    double divisor = 1,
    double bias = 0,
    String outputFormat = 'png',
    int jpegQuality = 92,
  }) async {
    final format = _normalizeFormat(outputFormat);
    final processed = applyBytes(
      await input.readAsBytes(),
      kernel: kernel,
      divisor: divisor,
      bias: bias,
      outputFormat: format,
      jpegQuality: jpegQuality,
    );
    final directory = await getApplicationDocumentsDirectory();
    final output = File(
      '${directory.path}/convolved_'
      '${DateTime.now().millisecondsSinceEpoch}.'
      '${format == 'png' ? 'png' : 'jpg'}',
    );
    await output.writeAsBytes(processed, flush: true);
    return output;
  }
}
