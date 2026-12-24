import 'dart:io';
import 'dart:typed_data';

import 'package:image/image.dart' as img;
import 'package:path_provider/path_provider.dart';

const Map<String, String> imageOverlayPositions = <String, String>{
  'top-left': 'Top Left',
  'top-center': 'Top Center',
  'top-right': 'Top Right',
  'center-left': 'Center Left',
  'center': 'Center',
  'center-right': 'Center Right',
  'bottom-left': 'Bottom Left',
  'bottom-center': 'Bottom Center',
  'bottom-right': 'Bottom Right',
};

class ImageOverlayResult {
  const ImageOverlayResult({
    required this.image,
    required this.backgroundWidth,
    required this.backgroundHeight,
    required this.overlayWidth,
    required this.overlayHeight,
    required this.x,
    required this.y,
  });

  final img.Image image;
  final int backgroundWidth;
  final int backgroundHeight;
  final int overlayWidth;
  final int overlayHeight;
  final int x;
  final int y;

  int get width => image.width;
  int get height => image.height;

  String get summary =>
      'Background $backgroundWidth×$backgroundHeight · overlay '
      '$overlayWidth×$overlayHeight at ($x, $y)';
}

class ImageOverlayFileResult {
  const ImageOverlayFileResult({required this.file, required this.result});

  final File file;
  final ImageOverlayResult result;
}

class ImageOverlay {
  const ImageOverlay._();

  static void _validate(double opacity, double scale) {
    if (!opacity.isFinite || opacity < 0 || opacity > 1) {
      throw ArgumentError('Opacity must be between 0 and 1.');
    }
    if (!scale.isFinite || scale <= 0 || scale > 20) {
      throw ArgumentError('Scale must be greater than 0 and at most 20.');
    }
  }

  static String _normalizePosition(String position) {
    final normalized = position
        .trim()
        .toLowerCase()
        .replaceAll('_', '-')
        .replaceAll(' ', '-');
    if (!imageOverlayPositions.containsKey(normalized)) {
      throw ArgumentError('Unsupported overlay position "$position".');
    }
    return normalized;
  }

  static String _normalizeFormat(String outputFormat) {
    final format = outputFormat.trim().toLowerCase();
    if (format == 'png' || format == 'jpg' || format == 'jpeg') {
      return format;
    }
    throw ArgumentError("Output format must be 'png' or 'jpg'.");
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

  static img.Image _scaledOverlay(img.Image foreground, double scale) {
    if (scale == 1.0) return foreground;
    final width = (foreground.width * scale).round();
    final height = (foreground.height * scale).round();
    if (width < 1 || height < 1) {
      throw ArgumentError(
        'Scaled overlay dimensions must be at least 1 pixel.',
      );
    }
    return img.copyResize(foreground, width: width, height: height);
  }

  /// Composites [foreground] over [background] with optional positioning,
  /// offsets, scaling, and opacity while preserving alpha.
  static ImageOverlayResult apply(
    img.Image background,
    img.Image foreground, {
    String position = 'center',
    int offsetX = 0,
    int offsetY = 0,
    double opacity = 1.0,
    double scale = 1.0,
  }) {
    _validate(opacity, scale);
    final normalizedPosition = _normalizePosition(position);
    final scaled = _scaledOverlay(foreground, scale);
    final backgroundWidth = background.width;
    final backgroundHeight = background.height;
    final overlayWidth = scaled.width;
    final overlayHeight = scaled.height;
    if (backgroundWidth == 0 ||
        backgroundHeight == 0 ||
        overlayWidth == 0 ||
        overlayHeight == 0) {
      throw ArgumentError('Images must contain at least one pixel.');
    }
    final baseX = switch (normalizedPosition) {
      'top-left' || 'center-left' || 'bottom-left' => 0,
      'top-center' ||
      'center' ||
      'bottom-center' => (backgroundWidth - overlayWidth) ~/ 2,
      _ => backgroundWidth - overlayWidth,
    };
    final baseY = switch (normalizedPosition) {
      'top-left' || 'top-center' || 'top-right' => 0,
      'center-left' ||
      'center' ||
      'center-right' => (backgroundHeight - overlayHeight) ~/ 2,
      _ => backgroundHeight - overlayHeight,
    };
    final destX = baseX + offsetX;
    final destY = baseY + offsetY;
    final output = img.Image(
      width: backgroundWidth,
      height: backgroundHeight,
      numChannels: 4,
    );
    final backgroundGray =
        background.numChannels == 1 || background.numChannels == 2;
    for (var y = 0; y < backgroundHeight; y++) {
      for (var x = 0; x < backgroundWidth; x++) {
        final pixel = background.getPixel(x, y);
        final red = pixel.r.toInt();
        output.setPixelRgba(
          x,
          y,
          red,
          backgroundGray ? red : pixel.g.toInt(),
          backgroundGray ? red : pixel.b.toInt(),
          pixel.a.toInt(),
        );
      }
    }
    final startX = destX < 0 ? 0 : destX;
    final startY = destY < 0 ? 0 : destY;
    final rawEndX = destX + overlayWidth;
    final rawEndY = destY + overlayHeight;
    final endX = rawEndX > backgroundWidth ? backgroundWidth : rawEndX;
    final endY = rawEndY > backgroundHeight ? backgroundHeight : rawEndY;
    final foregroundGray = scaled.numChannels == 1 || scaled.numChannels == 2;
    for (var y = startY; y < endY; y++) {
      for (var x = startX; x < endX; x++) {
        final foregroundPixel = scaled.getPixel(x - destX, y - destY);
        final foregroundAlpha = (foregroundPixel.a.toInt() / 255.0) * opacity;
        if (foregroundAlpha <= 0) continue;
        final sourceRed = foregroundPixel.r.toInt();
        final sourceGreen = foregroundGray
            ? sourceRed
            : foregroundPixel.g.toInt();
        final sourceBlue = foregroundGray
            ? sourceRed
            : foregroundPixel.b.toInt();
        final basePixel = output.getPixel(x, y);
        final baseAlpha = basePixel.a.toInt() / 255.0;
        final outAlpha = foregroundAlpha + baseAlpha * (1 - foregroundAlpha);
        if (outAlpha <= 0) {
          output.setPixelRgba(x, y, 0, 0, 0, 0);
          continue;
        }
        final baseContribution = baseAlpha * (1 - foregroundAlpha);
        final outRed =
            ((sourceRed * foregroundAlpha +
                        basePixel.r.toInt() * baseContribution) /
                    outAlpha)
                .round()
                .clamp(0, 255)
                .toInt();
        final outGreen =
            ((sourceGreen * foregroundAlpha +
                        basePixel.g.toInt() * baseContribution) /
                    outAlpha)
                .round()
                .clamp(0, 255)
                .toInt();
        final outBlue =
            ((sourceBlue * foregroundAlpha +
                        basePixel.b.toInt() * baseContribution) /
                    outAlpha)
                .round()
                .clamp(0, 255)
                .toInt();
        output.setPixelRgba(
          x,
          y,
          outRed,
          outGreen,
          outBlue,
          (outAlpha * 255).round().clamp(0, 255).toInt(),
        );
      }
    }
    return ImageOverlayResult(
      image: output,
      backgroundWidth: backgroundWidth,
      backgroundHeight: backgroundHeight,
      overlayWidth: overlayWidth,
      overlayHeight: overlayHeight,
      x: destX,
      y: destY,
    );
  }

  /// Decodes background and overlay image bytes and composites them.
  static ImageOverlayResult applyBytes(
    Uint8List backgroundBytes,
    Uint8List overlayBytes, {
    String position = 'center',
    int offsetX = 0,
    int offsetY = 0,
    double opacity = 1.0,
    double scale = 1.0,
  }) {
    final background = _decode(backgroundBytes);
    final foreground = _decode(overlayBytes);
    return apply(
      background,
      foreground,
      position: position,
      offsetX: offsetX,
      offsetY: offsetY,
      opacity: opacity,
      scale: scale,
    );
  }

  /// Encodes an overlay result as PNG or JPEG bytes.
  static Uint8List encodeResult(
    ImageOverlayResult result, {
    String outputFormat = 'png',
    int jpegQuality = 92,
  }) {
    final format = _normalizeFormat(outputFormat);
    if (jpegQuality < 1 || jpegQuality > 100) {
      throw ArgumentError('JPEG quality must be between 1 and 100.');
    }
    if (format == 'png') {
      return Uint8List.fromList(img.encodePng(result.image));
    }
    return Uint8List.fromList(
      img.encodeJpg(result.image, quality: jpegQuality),
    );
  }

  /// Composites two image files and saves the result to documents.
  static Future<ImageOverlayFileResult> applyFiles(
    File backgroundFile,
    File overlayFile, {
    String position = 'center',
    int offsetX = 0,
    int offsetY = 0,
    double opacity = 1.0,
    double scale = 1.0,
    String outputFormat = 'png',
    int jpegQuality = 92,
  }) async {
    final format = _normalizeFormat(outputFormat);
    final result = applyBytes(
      await backgroundFile.readAsBytes(),
      await overlayFile.readAsBytes(),
      position: position,
      offsetX: offsetX,
      offsetY: offsetY,
      opacity: opacity,
      scale: scale,
    );
    final bytes = encodeResult(
      result,
      outputFormat: format,
      jpegQuality: jpegQuality,
    );
    final directory = await getApplicationDocumentsDirectory();
    final output = File(
      '${directory.path}/overlay_'
      '${DateTime.now().millisecondsSinceEpoch}.'
      '${format == 'png' ? 'png' : 'jpg'}',
    );
    await output.writeAsBytes(bytes, flush: true);
    return ImageOverlayFileResult(file: output, result: result);
  }
}
