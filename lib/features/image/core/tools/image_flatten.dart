import 'dart:io';
import 'dart:typed_data';

import 'package:image/image.dart' as img;
import 'package:path_provider/path_provider.dart';

class ImageFlattenResult {
  const ImageFlattenResult({
    required this.image,
    required this.originalWidth,
    required this.originalHeight,
    required this.flattenedPixels,
  });

  final img.Image image;
  final int originalWidth;
  final int originalHeight;
  final int flattenedPixels;

  int get width => image.width;
  int get height => image.height;

  String get summary =>
      '$width×$height · flattened $flattenedPixels alpha pixel'
      '${flattenedPixels == 1 ? '' : 's'}';
}

class ImageFlattenFileResult {
  const ImageFlattenFileResult({required this.file, required this.result});

  final File file;
  final ImageFlattenResult result;
}

class ImageFlatten {
  const ImageFlatten._();

  /// Composites transparent and semi-transparent pixels over an opaque RGB
  /// background, returning a fully opaque image.
  static ImageFlattenResult apply(
    img.Image source, {
    int red = 255,
    int green = 255,
    int blue = 255,
  }) {
    if (red < 0 ||
        red > 255 ||
        green < 0 ||
        green > 255 ||
        blue < 0 ||
        blue > 255) {
      throw ArgumentError('Background color channels must be 0–255.');
    }
    final output = img.Image(
      width: source.width,
      height: source.height,
      numChannels: 3,
    );
    var flattened = 0;
    final grayscale = source.numChannels == 1 || source.numChannels == 2;
    for (var y = 0; y < source.height; y++) {
      for (var x = 0; x < source.width; x++) {
        final pixel = source.getPixel(x, y);
        final alpha = pixel.a.toInt();
        if (alpha < 255) flattened++;
        final sourceRed = pixel.r.toInt();
        final sourceGreen = grayscale ? sourceRed : pixel.g.toInt();
        final sourceBlue = grayscale ? sourceRed : pixel.b.toInt();
        final outRed = ((sourceRed * alpha + red * (255 - alpha)) / 255)
            .round()
            .clamp(0, 255);
        final outGreen = ((sourceGreen * alpha + green * (255 - alpha)) / 255)
            .round()
            .clamp(0, 255);
        final outBlue = ((sourceBlue * alpha + blue * (255 - alpha)) / 255)
            .round()
            .clamp(0, 255);
        output.setPixelRgb(x, y, outRed, outGreen, outBlue);
      }
    }
    return ImageFlattenResult(
      image: output,
      originalWidth: source.width,
      originalHeight: source.height,
      flattenedPixels: flattened,
    );
  }

  static img.Image _decode(Uint8List bytes) {
    try {
      final decoded = img.decodeImage(bytes);
      if (decoded == null) {
        throw const FormatException('Unsupported or invalid image.');
      }
      return decoded;
    } on FormatException {
      rethrow;
    } catch (_) {
      throw const FormatException('Unsupported or invalid image.');
    }
  }

  static String _normalizeFormat(String outputFormat) {
    final normalized = outputFormat.trim().toLowerCase();
    if (normalized == 'png' || normalized == 'jpg' || normalized == 'jpeg') {
      return normalized;
    }
    throw ArgumentError('Output format must be PNG or JPEG.');
  }

  /// Decodes image bytes and flattens transparency onto the background color.
  static ImageFlattenResult applyBytes(
    Uint8List bytes, {
    int red = 255,
    int green = 255,
    int blue = 255,
  }) {
    return apply(_decode(bytes), red: red, green: green, blue: blue);
  }

  /// Encodes a flatten result as PNG or JPEG bytes.
  static Uint8List encodeResult(
    ImageFlattenResult result, {
    String outputFormat = 'png',
  }) {
    final format = _normalizeFormat(outputFormat);
    if (format == 'png') {
      return Uint8List.fromList(img.encodePng(result.image));
    }
    return Uint8List.fromList(img.encodeJpg(result.image, quality: 92));
  }

  /// Flattens image bytes and returns encoded PNG or JPEG bytes.
  static Uint8List flattenBytes(
    Uint8List bytes, {
    int red = 255,
    int green = 255,
    int blue = 255,
    String outputFormat = 'png',
  }) {
    final result = applyBytes(bytes, red: red, green: green, blue: blue);
    return encodeResult(result, outputFormat: outputFormat);
  }

  /// Flattens an image file and writes it to the application documents folder.
  static Future<ImageFlattenFileResult> applyFile(
    File input, {
    int red = 255,
    int green = 255,
    int blue = 255,
    String outputFormat = 'png',
  }) async {
    final format = _normalizeFormat(outputFormat);
    final result = applyBytes(
      await input.readAsBytes(),
      red: red,
      green: green,
      blue: blue,
    );
    final bytes = encodeResult(result, outputFormat: format);
    final directory = await getApplicationDocumentsDirectory();
    final extension = format == 'png' ? 'png' : 'jpg';
    final file = File(
      '${directory.path}/flattened_'
      '${DateTime.now().millisecondsSinceEpoch}.$extension',
    );
    await file.writeAsBytes(bytes);
    return ImageFlattenFileResult(file: file, result: result);
  }
}
