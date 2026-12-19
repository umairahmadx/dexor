import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' show Offset;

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

/// Normalized quadrilateral corners (values from 0 to 1) for a scanned page.
class ScanQuad {
  const ScanQuad({
    required this.topLeft,
    required this.topRight,
    required this.bottomRight,
    required this.bottomLeft,
  });

  static const fullFrame = ScanQuad(
    topLeft: Offset(0, 0),
    topRight: Offset(1, 0),
    bottomRight: Offset(1, 1),
    bottomLeft: Offset(0, 1),
  );

  final Offset topLeft;
  final Offset topRight;
  final Offset bottomRight;
  final Offset bottomLeft;

  List<Offset> get points => [topLeft, topRight, bottomRight, bottomLeft];

  bool get isNearFullFrame {
    for (final corner in [
      (topLeft, const Offset(0, 0)),
      (topRight, const Offset(1, 0)),
      (bottomRight, const Offset(1, 1)),
      (bottomLeft, const Offset(0, 1)),
    ]) {
      if ((corner.$1 - corner.$2).distance > 0.035) return false;
    }
    return true;
  }

  ScanQuad copyWith({
    Offset? topLeft,
    Offset? topRight,
    Offset? bottomRight,
    Offset? bottomLeft,
  }) {
    return ScanQuad(
      topLeft: topLeft ?? this.topLeft,
      topRight: topRight ?? this.topRight,
      bottomRight: bottomRight ?? this.bottomRight,
      bottomLeft: bottomLeft ?? this.bottomLeft,
    );
  }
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

  /// Flattens a quadrilateral document into a rectangle using a projective
  /// homography with bilinear sampling.
  static Uint8List warpPerspective(
    Uint8List bytes,
    ScanQuad quad, {
    int maxSide = maxDimension,
    int jpegQuality = 90,
  }) {
    final source = _flattenOnWhite(_decodeOrThrow(bytes));
    final w = source.width.toDouble();
    final h = source.height.toDouble();
    Offset toPixel(Offset p) =>
        Offset(p.dx.clamp(0.0, 1.0) * (w - 1), p.dy.clamp(0.0, 1.0) * (h - 1));

    final tl = toPixel(quad.topLeft);
    final tr = toPixel(quad.topRight);
    final br = toPixel(quad.bottomRight);
    final bl = toPixel(quad.bottomLeft);
    final topWidth = _distance(tl, tr);
    final bottomWidth = _distance(bl, br);
    final leftHeight = _distance(tl, bl);
    final rightHeight = _distance(tr, br);
    var outW = math.max(1, math.max(topWidth, bottomWidth).round());
    var outH = math.max(1, math.max(leftHeight, rightHeight).round());
    if (outW < 4 || outH < 4) {
      throw ArgumentError('Perspective corners form an invalid document.');
    }
    final longest = math.max(outW, outH);
    if (longest > maxSide) {
      final scale = maxSide / longest;
      outW = math.max(1, (outW * scale).round());
      outH = math.max(1, (outH * scale).round());
    }

    final coeffs = _solveHomography([
      (0.0, 0.0, tl.dx, tl.dy),
      (outW - 1.0, 0.0, tr.dx, tr.dy),
      (outW - 1.0, outH - 1.0, br.dx, br.dy),
      (0.0, outH - 1.0, bl.dx, bl.dy),
    ]);
    if (coeffs == null) {
      throw ArgumentError('Perspective corners are degenerate.');
    }

    final a = coeffs[0];
    final b = coeffs[1];
    final c = coeffs[2];
    final d = coeffs[3];
    final e = coeffs[4];
    final f = coeffs[5];
    final g = coeffs[6];
    final hh = coeffs[7];
    final dst = img.Image(width: outW, height: outH, numChannels: 3);
    final white = img.ColorRgb8(255, 255, 255);

    for (var y = 0; y < outH; y++) {
      var numU = b * y + c;
      var numV = e * y + f;
      var den = hh * y + 1.0;
      if (den.abs() < 1e-9) den = 1e-9;
      for (var x = 0; x < outW; x++) {
        final rawSx = numU / den;
        final rawSy = numV / den;
        if (rawSx.isNaN ||
            rawSy.isNaN ||
            rawSx < 0 ||
            rawSy < 0 ||
            rawSx > w - 1 ||
            rawSy > h - 1) {
          dst.setPixel(x, y, white);
        } else {
          final x0 = rawSx.floor();
          final y0 = rawSy.floor();
          final x1 = math.min(x0 + 1, source.width - 1);
          final y1 = math.min(y0 + 1, source.height - 1);
          final fx = rawSx - x0;
          final fy = rawSy - y0;
          final p00 = source.getPixel(x0, y0);
          final p10 = source.getPixel(x1, y0);
          final p01 = source.getPixel(x0, y1);
          final p11 = source.getPixel(x1, y1);
          final topR = p00.r + (p10.r - p00.r) * fx;
          final topG = p00.g + (p10.g - p00.g) * fx;
          final topB = p00.b + (p10.b - p00.b) * fx;
          final bottomR = p01.r + (p11.r - p01.r) * fx;
          final bottomG = p01.g + (p11.g - p01.g) * fx;
          final bottomB = p01.b + (p11.b - p01.b) * fx;
          dst.setPixelRgb(
            x,
            y,
            topR + (bottomR - topR) * fy,
            topG + (bottomG - topG) * fy,
            topB + (bottomB - topB) * fy,
          );
        }
        numU += a;
        numV += d;
        den += g;
      }
    }
    return Uint8List.fromList(img.encodeJpg(dst, quality: jpegQuality));
  }

  /// Splits a photographed two-page book spread into left and right pages.
  static (Uint8List, Uint8List) splitBookSpread(
    Uint8List bytes, {
    double gutter = 0.5,
    int jpegQuality = 90,
  }) {
    final source = _flattenOnWhite(_decodeOrThrow(bytes));
    final seam = (source.width * gutter.clamp(0.2, 0.8))
        .round()
        .clamp(1, source.width - 1)
        .toInt();
    final left = img.copyCrop(
      source,
      x: 0,
      y: 0,
      width: seam,
      height: source.height,
    );
    final right = img.copyCrop(
      source,
      x: seam,
      y: 0,
      width: source.width - seam,
      height: source.height,
    );
    return (
      Uint8List.fromList(img.encodeJpg(left, quality: jpegQuality)),
      Uint8List.fromList(img.encodeJpg(right, quality: jpegQuality)),
    );
  }

  /// Combines front and back ID card captures into one side-by-side sheet.
  static Uint8List mergeIdCardSides(
    Uint8List frontBytes,
    Uint8List backBytes, {
    int jpegQuality = 90,
    int maxHeight = 1600,
    int padding = 32,
    int gap = 24,
  }) {
    final front = _flattenOnWhite(_decodeOrThrow(frontBytes));
    final back = _flattenOnWhite(_decodeOrThrow(backBytes));
    final targetHeight = math.max(
      1,
      math.min(maxHeight, math.max(front.height, back.height)),
    );
    final frontWidth = math.max(
      1,
      (front.width * targetHeight / front.height).round(),
    );
    final backWidth = math.max(
      1,
      (back.width * targetHeight / back.height).round(),
    );
    final resizedFront = img.copyResize(
      front,
      width: frontWidth,
      height: targetHeight,
      interpolation: img.Interpolation.linear,
    );
    final resizedBack = img.copyResize(
      back,
      width: backWidth,
      height: targetHeight,
      interpolation: img.Interpolation.linear,
    );
    final canvas = img.Image(
      width: padding * 2 + frontWidth + gap + backWidth,
      height: padding * 2 + targetHeight,
      numChannels: 3,
    );
    img.fill(canvas, color: img.ColorRgb8(255, 255, 255));
    img.compositeImage(canvas, resizedFront, dstX: padding, dstY: padding);
    img.compositeImage(
      canvas,
      resizedBack,
      dstX: padding + frontWidth + gap,
      dstY: padding,
    );
    return Uint8List.fromList(img.encodeJpg(canvas, quality: jpegQuality));
  }

  /// Detects a bright document quadrilateral against a dark background.
  /// Returns normalized corners, or null when no confident quad is found.
  static ScanQuad? detectNormalizedQuad(Uint8List bytes) {
    img.Image? decoded;
    try {
      decoded = img.decodeImage(bytes);
    } catch (_) {
      decoded = null;
    }
    if (decoded == null) return null;
    final source = _limitSize(decoded, maxDimension);
    final w = source.width;
    final h = source.height;
    if (w < 40 || h < 40) return null;
    final borderLum = _borderLuminance(source);
    if (borderLum > 150) return null;
    final step = math.max(2, math.min(w, h) ~/ 140);
    const threshold = 42;
    final bgR = _cornerAverage(source, 0);
    final bgG = _cornerAverage(source, 1);
    final bgB = _cornerAverage(source, 2);

    var minSum = 1 << 30;
    var maxSum = -1;
    var minDiff = 1 << 30;
    var maxDiff = -1;
    var tl = Offset.zero;
    var tr = Offset.zero;
    var br = Offset.zero;
    var bl = Offset.zero;
    var count = 0;
    for (var y = 0; y < h; y += step) {
      for (var x = 0; x < w; x += step) {
        final p = source.getPixel(x, y);
        final lum = 0.299 * p.r + 0.587 * p.g + 0.114 * p.b;
        final delta = (p.r - bgR).abs() + (p.g - bgG).abs() + (p.b - bgB).abs();
        if (delta / 3 <= threshold || lum <= borderLum + 15) continue;
        count++;
        final sum = x + y;
        final diff = x - y;
        if (sum < minSum) {
          minSum = sum;
          tl = Offset(x / (w - 1), y / (h - 1));
        }
        if (sum > maxSum) {
          maxSum = sum;
          br = Offset(x / (w - 1), y / (h - 1));
        }
        if (diff > maxDiff) {
          maxDiff = diff;
          tr = Offset(x / (w - 1), y / (h - 1));
        }
        if (diff < minDiff) {
          minDiff = diff;
          bl = Offset(x / (w - 1), y / (h - 1));
        }
      }
    }
    final sampled = ((w + step - 1) ~/ step) * ((h + step - 1) ~/ step);
    if (count < sampled * 0.08) return null;
    final quad = ScanQuad(
      topLeft: tl,
      topRight: tr,
      bottomRight: br,
      bottomLeft: bl,
    );
    final topSide = (tr - tl).distance;
    final bottomSide = (br - bl).distance;
    final leftSide = (bl - tl).distance;
    final rightSide = (br - tr).distance;
    final minSide = math.min(w, h) / math.max(w, h) * 0.16;
    if (topSide < minSide ||
        bottomSide < minSide ||
        leftSide < minSide ||
        rightSide < minSide) {
      return null;
    }
    final area = _quadArea([tl, tr, br, bl]);
    if (area < 0.2) return null;
    if (quad.isNearFullFrame) return null;
    return quad;
  }

  /// Returns decoded pixel dimensions for aspect-ratio previews.
  static (int, int)? imageDimensions(Uint8List bytes) {
    img.Image? decoded;
    try {
      decoded = img.decodeImage(bytes);
    } catch (_) {
      decoded = null;
    }
    if (decoded == null) return null;
    return (decoded.width, decoded.height);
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

double _distance(Offset a, Offset b) => (a - b).distance;

double _quadArea(List<Offset> points) {
  final a = points[0];
  final b = points[1];
  final c = points[2];
  final d = points[3];
  return ((a.dx * b.dy - b.dx * a.dy) +
              (b.dx * c.dy - c.dx * b.dy) +
              (c.dx * d.dy - d.dx * c.dy) +
              (d.dx * a.dy - a.dx * d.dy))
          .abs() /
      2;
}

List<double>? _solveHomography(
  List<(double, double, double, double)> correspondences,
) {
  final matrix = List<List<double>>.generate(
    8,
    (_) => List<double>.filled(9, 0),
  );
  for (var i = 0; i < 4; i++) {
    final (x, y, u, v) = correspondences[i];
    final r1 = matrix[i * 2];
    final r2 = matrix[i * 2 + 1];
    r1[0] = x;
    r1[1] = y;
    r1[2] = 1;
    r1[6] = -u * x;
    r1[7] = -u * y;
    r1[8] = u;
    r2[3] = x;
    r2[4] = y;
    r2[5] = 1;
    r2[6] = -v * x;
    r2[7] = -v * y;
    r2[8] = v;
  }
  for (var col = 0; col < 8; col++) {
    var pivot = col;
    var best = matrix[col][col].abs();
    for (var row = col + 1; row < 8; row++) {
      final value = matrix[row][col].abs();
      if (value > best) {
        best = value;
        pivot = row;
      }
    }
    if (best < 1e-9) return null;
    if (pivot != col) {
      final tmp = matrix[col];
      matrix[col] = matrix[pivot];
      matrix[pivot] = tmp;
    }
    final diag = matrix[col][col];
    for (var row = col + 1; row < 8; row++) {
      final factor = matrix[row][col] / diag;
      if (factor == 0) continue;
      for (var k = col; k < 9; k++) {
        matrix[row][k] -= factor * matrix[col][k];
      }
    }
  }
  final result = List<double>.filled(8, 0);
  for (var row = 7; row >= 0; row--) {
    var sum = matrix[row][8];
    for (var k = row + 1; k < 8; k++) {
      sum -= matrix[row][k] * result[k];
    }
    final diag = matrix[row][row];
    if (diag.abs() < 1e-9) return null;
    result[row] = sum / diag;
  }
  return result;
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
