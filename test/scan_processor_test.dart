import 'dart:typed_data';
import 'package:dexor/features/pdf_tools/scan_processor.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as img;

void main() {
  group('ScanProcessor', () {
    test('prepare caps large images and keeps aspect ratio', () {
      final source = _jpeg(width: 400, height: 200);
      final prepared = ScanProcessor.prepare(source, maxSide: 120);
      final decoded = img.decodeImage(prepared)!;
      expect(decoded.width, 120);
      expect(decoded.height, 60);
    });

    test('prepare and process reject invalid image bytes', () {
      final invalid = Uint8List.fromList([1, 2, 3, 4]);
      expect(() => ScanProcessor.prepare(invalid), throwsFormatException);
      expect(() => ScanProcessor.process(invalid), throwsFormatException);
    });

    test('auto-crop trims dark backgrounds around a bright page', () {
      final source = _jpeg(width: 200, height: 260, darkBorderPage: true);
      final bounds = ScanProcessor.detectNormalizedCrop(source);
      expect(bounds.$1, greaterThan(0.0));
      expect(bounds.$2, greaterThan(0.0));
      expect(bounds.$3, lessThan(1.0));
      expect(bounds.$4, lessThan(1.0));

      final cropped = img.decodeImage(
        ScanProcessor.process(
          source,
          autoCrop: true,
          filter: ScanFilter.original,
        ),
      )!;
      expect(cropped.width, lessThan(200));
      expect(cropped.height, lessThan(260));
    });

    test('auto-crop leaves light-background images untouched', () {
      final source = _jpeg(width: 200, height: 260, darkBorderPage: false);
      expect(ScanProcessor.detectNormalizedCrop(source), (0.0, 0.0, 1.0, 1.0));
      final processed = img.decodeImage(
        ScanProcessor.process(source, autoCrop: true),
      )!;
      expect(processed.width, 200);
      expect(processed.height, 260);
    });

    test('detects and flattens a tilted document quadrilateral', () {
      final source = _tiltedDocumentJpeg();
      final quad = ScanProcessor.detectNormalizedQuad(source);
      expect(quad, isNotNull);
      expect(quad!.topLeft.dx, closeTo(0.2, 0.06));
      expect(quad.topLeft.dy, closeTo(0.08, 0.06));
      expect(quad.bottomRight.dx, closeTo(0.8, 0.06));
      expect(quad.bottomRight.dy, closeTo(0.92, 0.06));
      expect(quad.isNearFullFrame, isFalse);

      final flattenedBytes = ScanProcessor.warpPerspective(source, quad);
      final flattened = img.decodeImage(flattenedBytes)!;
      expect(flattened.width, inInclusiveRange(120, 150));
      expect(flattened.height, inInclusiveRange(180, 220));
      final corner = flattened.getPixel(4, 4);
      final center = flattened.getPixel(
        flattened.width ~/ 2,
        flattened.height ~/ 2,
      );
      expect((corner.r + corner.g + corner.b) / 3, greaterThan(150));
      expect((center.r + center.g + center.b) / 3, greaterThan(150));
    });

    test('rejects degenerate perspective corners', () {
      final source = _jpeg(width: 120, height: 120);
      expect(
        () => ScanProcessor.warpPerspective(
          source,
          const ScanQuad(
            topLeft: Offset(0.5, 0.5),
            topRight: Offset(0.5, 0.5),
            bottomRight: Offset(0.5, 0.5),
            bottomLeft: Offset(0.5, 0.5),
          ),
        ),
        throwsArgumentError,
      );
    });

    test('rotates, crops normalized bounds, and applies filters', () {
      final source = _jpeg(width: 120, height: 80);
      final rotated = img.decodeImage(
        ScanProcessor.process(source, quarterTurns: 1),
      )!;
      expect(rotated.width, 80);
      expect(rotated.height, 120);

      final rotatedBytes = ScanProcessor.rotate(source, quarterTurns: 3);
      final leftRotated = img.decodeImage(rotatedBytes)!;
      expect(leftRotated.width, 80);
      expect(leftRotated.height, 120);

      final croppedBytes = ScanProcessor.cropNormalized(
        source,
        left: 0.1,
        top: 0.1,
        right: 0.9,
        bottom: 0.9,
      );
      final cropped = img.decodeImage(croppedBytes)!;
      expect(cropped.width, 96);
      expect(cropped.height, 64);

      final gray = img.decodeImage(
        ScanProcessor.process(source, filter: ScanFilter.grayscale),
      )!;
      final pixel = gray.getPixel(60, 40);
      expect((pixel.r - pixel.g).abs(), lessThanOrEqualTo(4));
      expect((pixel.g - pixel.b).abs(), lessThanOrEqualTo(4));

      final bw = img.decodeImage(
        ScanProcessor.process(source, filter: ScanFilter.blackWhite),
      )!;
      final bwPixel = bw.getPixel(60, 40);
      final lum = (bwPixel.r + bwPixel.g + bwPixel.b) / 3;
      expect(lum < 80 || lum > 175, isTrue);

      for (final filter in ScanFilter.values) {
        final bytes = ScanProcessor.process(source, filter: filter);
        expect(bytes, isNotEmpty);
        expect(img.decodeImage(bytes), isNotNull);
      }
    });

    test('splits a book spread into two pages with gutter control', () {
      final spread = img.Image(width: 200, height: 120);
      img.fillRect(
        spread,
        x1: 0,
        y1: 0,
        x2: 99,
        y2: 119,
        color: img.ColorRgb8(30, 60, 200),
      );
      img.fillRect(
        spread,
        x1: 100,
        y1: 0,
        x2: 199,
        y2: 119,
        color: img.ColorRgb8(40, 180, 70),
      );
      final bytes = Uint8List.fromList(img.encodePng(spread));
      final (leftBytes, rightBytes) = ScanProcessor.splitBookSpread(bytes);
      final left = img.decodeImage(leftBytes)!;
      final right = img.decodeImage(rightBytes)!;
      expect(left.width, 100);
      expect(right.width, 100);
      expect(left.height, 120);
      expect(right.height, 120);
      final lp = left.getPixel(50, 60);
      final rp = right.getPixel(50, 60);
      expect(lp.b, greaterThan(lp.g));
      expect(rp.g, greaterThan(rp.b));

      final (narrowLeft, wideRight) = ScanProcessor.splitBookSpread(
        bytes,
        gutter: 0.4,
      );
      expect(img.decodeImage(narrowLeft)!.width, 80);
      expect(img.decodeImage(wideRight)!.width, 120);
    });

    test('merges ID card front and back side by side on white canvas', () {
      final front = img.Image(width: 120, height: 80);
      img.fill(front, color: img.ColorRgb8(30, 70, 190));
      final back = img.Image(width: 160, height: 80);
      img.fill(back, color: img.ColorRgb8(40, 170, 80));
      final merged = img.decodeImage(
        ScanProcessor.mergeIdCardSides(
          Uint8List.fromList(img.encodePng(front)),
          Uint8List.fromList(img.encodePng(back)),
          padding: 20,
          gap: 10,
        ),
      )!;
      expect(merged.width, 20 * 2 + 120 + 10 + 160);
      expect(merged.height, 20 * 2 + 80);
      final corner = merged.getPixel(4, 4);
      expect(corner.r, greaterThan(240));
      expect(corner.g, greaterThan(240));
      expect(corner.b, greaterThan(240));
      final frontPixel = merged.getPixel(70, 60);
      expect(frontPixel.b, greaterThan(frontPixel.g));
      final gapPixel = merged.getPixel(145, 60);
      expect(gapPixel.r, greaterThan(235));
      expect(gapPixel.g, greaterThan(235));
      expect(gapPixel.b, greaterThan(235));
      final backPixel = merged.getPixel(230, 60);
      expect(backPixel.g, greaterThan(backPixel.b));
    });
  });
}

Uint8List _tiltedDocumentJpeg() {
  final image = img.Image(width: 200, height: 260);
  img.fill(image, color: img.ColorRgb8(18, 18, 18));
  img.fillPolygon(
    image,
    vertices: [
      img.Point(40, 20),
      img.Point(170, 35),
      img.Point(160, 240),
      img.Point(25, 225),
    ],
    color: img.ColorRgb8(238, 235, 225),
  );
  img.fillRect(
    image,
    x1: 60,
    y1: 80,
    x2: 145,
    y2: 170,
    color: img.ColorRgb8(220, 220, 210),
  );
  return Uint8List.fromList(img.encodeJpg(image, quality: 95));
}

Uint8List _jpeg({
  required int width,
  required int height,
  bool darkBorderPage = false,
}) {
  final image = img.Image(width: width, height: height);
  if (darkBorderPage) {
    img.fill(image, color: img.ColorRgb8(15, 15, 15));
    img.fillRect(
      image,
      x1: (width * 0.12).round(),
      y1: (height * 0.1).round(),
      x2: (width * 0.88).round(),
      y2: (height * 0.9).round(),
      color: img.ColorRgb8(235, 232, 220),
    );
    img.fillRect(
      image,
      x1: (width * 0.25).round(),
      y1: (height * 0.35).round(),
      x2: (width * 0.75).round(),
      y2: (height * 0.6).round(),
      color: img.ColorRgb8(35, 35, 35),
    );
  } else {
    img.fill(image, color: img.ColorRgb8(225, 225, 225));
    img.fillRect(
      image,
      x1: width ~/ 4,
      y1: height ~/ 4,
      x2: width * 3 ~/ 4,
      y2: height * 3 ~/ 4,
      color: img.ColorRgb8(35, 35, 35),
    );
  }
  return Uint8List.fromList(img.encodeJpg(image, quality: 95));
}
