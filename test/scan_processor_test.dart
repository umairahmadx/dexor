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
  });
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
