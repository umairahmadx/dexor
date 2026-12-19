import 'dart:math' as math;
import 'dart:typed_data';

import 'package:image/image.dart' as img;

enum ScanFilter {
  original,
  enhance,
  magicColor,
  grayscale,
  blackWhite,
  lighten,
}

enum ScanMode { document, whiteboard, idCard, photo }

extension ScanFilterX on ScanFilter {
  String get label => switch (this) {
    ScanFilter.original => 'Original',
    ScanFilter.enhance => 'Enhance',
    ScanFilter.magicColor => 'Magic Color',
    ScanFilter.grayscale => 'Grayscale',
    ScanFilter.blackWhite => 'Black & White',
    ScanFilter.lighten => 'Lighten',
  };
}

extension ScanModeX on ScanMode {
  String get label => switch (this) {
    ScanMode.document => 'Document',
    ScanMode.whiteboard => 'Whiteboard',
    ScanMode.idCard => 'ID Card',
    ScanMode.photo => 'Photo',
  };

  String get hint => switch (this) {
    ScanMode.document => 'Auto enhance text and colors',
    ScanMode.whiteboard => 'High contrast for boards',
    ScanMode.idCard => 'Balanced color for cards',
    ScanMode.photo => 'Keep natural colors',
  };

  ScanFilter get defaultFilter => switch (this) {
    ScanMode.document => ScanFilter.magicColor,
    ScanMode.whiteboard => ScanFilter.enhance,
    ScanMode.idCard => ScanFilter.enhance,
    ScanMode.photo => ScanFilter.original,
  };
}

/// Pure Dart scan processing used by the document scanner and unit tests.
class ScanProcessor {
  const ScanProcessor._();

  static const int maxDimension = 2400;

  /// Bakes EXIF orientation and caps large camera captures to a safe size.
  static Uint8List prepare(Uint8List bytes, {int maxSide = maxDimension}) {
    final decoded = _decodeOrThrow(bytes);
    var image = img.bakeOrientation(decoded);
    image = _limitSize(image, maxSide);
    return Uint8List.fromList(img.encodeJpg(image, quality: 92));
  }

  /// Applies optional auto-crop, rotation, and a color enhancement filter.
  static Uint8List process(
    Uint8List bytes, {
    ScanFilter filter = ScanFilter.original,
    int quarterTurns = 0,
    bool autoCrop = false,
    int jpegQuality = 88,
  }) {
    var image = _decodeOrThrow(bytes);
    image = img.bakeOrientation(image);
    image = _limitSize(image, maxDimension);
    if (quarterTurns % 4 != 0) {
      image = img.copyRotate(image, angle: (quarterTurns % 4) * 90);
    }
    if (autoCrop) {
      image = cropToContent(image);
    }
    image = applyFilter(image, filter);
    image = _flattenOnWhite(image);
    return Uint8List.fromList(img.encodeJpg(image, quality: jpegQuality));
  }

  static Uint8List rotate(Uint8List bytes, {int quarterTurns = 1}) {
    final image = _decodeOrThrow(bytes);
    final rotated = img.copyRotate(image, angle: (quarterTurns % 4) * 90);
    return Uint8List.fromList(img.encodeJpg(_flattenOnWhite(rotated)));
  }

  /// Crops a normalized [left, top, right, bottom] rectangle (0..1 values).
  static Uint8List cropNormalized(
    Uint8List bytes, {
    required double left,
    required double top,
    required double right,
    required double bottom,
  }) {
    final image = _decodeOrThrow(bytes);
    final l = left.clamp(0.0, 0.95);
    final t = top.clamp(0.0, 0.95);
    final r = right.clamp(l + 0.05, 1.0);
    final b = bottom.clamp(t + 0.05, 1.0);
    final x = (l * image.width).round().clamp(0, image.width - 1).toInt();
    final y = (t * image.height).round().clamp(0, image.height - 1).toInt();
    final w = ((r - l) * image.width).round().clamp(1, image.width - x).toInt();
    final h = ((b - t) * image.height)
        .round()
        .clamp(1, image.height - y)
        .toInt();
    final cropped = img.copyCrop(image, x: x, y: y, width: w, height: h);
    return Uint8List.fromList(img.encodeJpg(_flattenOnWhite(cropped)));
  }

  /// Trims dark desk/background borders from a photographed document.
  ///
  /// Light-colored borders are left untouched so a page that fills the frame
  /// is not cropped down to its text block.
  static img.Image cropToContent(img.Image source) {
    final rect = scanFindCropRect(source);
    if (rect == null) return source;
    return img.copyCrop(
      source,
      x: rect.$1,
      y: rect.$2,
      width: rect.$3 - rect.$1,
      height: rect.$4 - rect.$2,
    );
  }

  static img.Image applyFilter(img.Image image, ScanFilter filter) {
    switch (filter) {
      case ScanFilter.original:
        return image;
      case ScanFilter.enhance:
        img.normalize(image, min: 0, max: 255);
        return img.adjustColor(
          image,
          contrast: 1.16,
          saturation: 1.08,
          brightness: 1.03,
        );
      case ScanFilter.magicColor:
        img.normalize(image, min: 0, max: 255);
        return img.adjustColor(
          image,
          contrast: 1.22,
          saturation: 1.35,
          brightness: 1.04,
        );
      case ScanFilter.grayscale:
        img.normalize(image, min: 0, max: 255);
        return img.grayscale(image);
      case ScanFilter.blackWhite:
        img.normalize(image, min: 0, max: 255);
        img.grayscale(image);
        return img.luminanceThreshold(image, threshold: 0.62);
      case ScanFilter.lighten:
        img.normalize(image, min: 0, max: 255);
        return img.adjustColor(
          image,
          contrast: 1.08,
          brightness: 1.18,
          saturation: 1.04,
        );
    }
  }

  /// Returns normalized crop bounds detected by [cropToContent].
  static (double, double, double, double) detectNormalizedCrop(
    Uint8List bytes,
  ) {
    img.Image? decoded;
    try {
      decoded = img.decodeImage(bytes);
    } catch (_) {
      decoded = null;
    }
    if (decoded == null) return (0, 0, 1, 1);
    final rect = scanFindCropRect(decoded);
    if (rect == null) return (0, 0, 1, 1);
    return (
      rect.$1 / decoded.width,
      rect.$2 / decoded.height,
      rect.$3 / decoded.width,
      rect.$4 / decoded.height,
    );
  }
}

img.Image _decodeOrThrow(Uint8List bytes) {
  img.Image? decoded;
  try {
    decoded = img.decodeImage(bytes);
  } catch (_) {
    decoded = null;
  }
  if (decoded == null) {
    throw const FormatException('Could not decode image.');
  }
  return decoded;
}

img.Image _limitSize(img.Image image, int maxSide) {
  final longest = math.max(image.width, image.height);
  if (longest <= maxSide) return image;
  final scale = maxSide / longest;
  final w = math.max(1, (image.width * scale).round());
  final h = math.max(1, (image.height * scale).round());
  return img.copyResize(image, width: w, height: h);
}

img.Image _flattenOnWhite(img.Image image) {
  if (image.numChannels < 4) return image;
  final out = img.Image(width: image.width, height: image.height);
  img.fill(out, color: img.ColorRgb8(255, 255, 255));
  img.compositeImage(out, image);
  return out;
}

double _borderLuminance(img.Image image) {
  final w = image.width;
  final h = image.height;
  final samples = <double>[];
  void add(int x, int y) {
    final p = image.getPixel(x, y);
    samples.add((p.r + p.g + p.b) / 3);
  }

  final stepX = math.max(1, w ~/ 24);
  final stepY = math.max(1, h ~/ 24);
  for (var x = 0; x < w; x += stepX) {
    add(x, 0);
    add(x, h - 1);
  }
  for (var y = 0; y < h; y += stepY) {
    add(0, y);
    add(w - 1, y);
  }
  samples.sort();
  return samples[samples.length ~/ 2];
}

double _cornerAverage(img.Image image, int channel) {
  final w = image.width;
  final h = image.height;
  final coords = <(int, int)>[(0, 0), (w - 1, 0), (0, h - 1), (w - 1, h - 1)];
  var sum = 0.0;
  for (final (x, y) in coords) {
    final p = image.getPixel(x, y);
    sum += switch (channel) {
      0 => p.r.toDouble(),
      1 => p.g.toDouble(),
      _ => p.b.toDouble(),
    };
  }
  return sum / coords.length;
}

/// Finds a crop rectangle `(left, top, right, bottom)` for dark-background
/// document photos, or returns null when no confident crop is found.
(int, int, int, int)? scanFindCropRect(img.Image source) {
  final w = source.width;
  final h = source.height;
  if (w < 40 || h < 40) return null;
  final borderLum = _borderLuminance(source);
  if (borderLum > 150) return null;
  final step = math.max(2, math.min(w, h) ~/ 120);
  const threshold = 42;
  final bgR = _cornerAverage(source, 0);
  final bgG = _cornerAverage(source, 1);
  final bgB = _cornerAverage(source, 2);
  var minX = w;
  var minY = h;
  var maxX = -1;
  var maxY = -1;
  var count = 0;
  for (var y = 0; y < h; y += step) {
    for (var x = 0; x < w; x += step) {
      final p = source.getPixel(x, y);
      final lum = 0.299 * p.r + 0.587 * p.g + 0.114 * p.b;
      final delta = (p.r - bgR).abs() + (p.g - bgG).abs() + (p.b - bgB).abs();
      if (delta / 3 > threshold && lum > borderLum + 15) {
        count++;
        if (x < minX) minX = x;
        if (x > maxX) maxX = x;
        if (y < minY) minY = y;
        if (y > maxY) maxY = y;
      }
    }
  }
  if (maxX <= minX || maxY <= minY) return null;
  final sampled = ((w + step - 1) ~/ step) * ((h + step - 1) ~/ step);
  if (count < sampled * 0.08) return null;
  final padX = (w * 0.015).round();
  final padY = (h * 0.015).round();
  final x = math.max(0, minX - padX);
  final y = math.max(0, minY - padY);
  final right = math.min(w, maxX + step + padX);
  final bottom = math.min(h, maxY + step + padY);
  final cropW = right - x;
  final cropH = bottom - y;
  if (cropW < w * 0.25 || cropH < h * 0.25) return null;
  if (cropW >= w * 0.96 && cropH >= h * 0.96) return null;
  return (x, y, right, bottom);
}
