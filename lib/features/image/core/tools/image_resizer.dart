import 'dart:io';
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:image/image.dart' as img;
import 'package:path_provider/path_provider.dart';

import 'webp_converter.dart';

class ResizeConfig {
  final int? targetWidth;
  final int? targetHeight;
  final int maxDimension;
  final int maxFileSizeKB;
  final bool maintainAspect;

  const ResizeConfig({
    this.targetWidth,
    this.targetHeight,
    this.maxDimension = 8000,
    this.maxFileSizeKB = 0,
    this.maintainAspect = true,
  }) : assert(
         targetWidth != null || targetHeight != null,
         'Provide at least one of targetWidth or targetHeight',
       );
}

class ImageResizer {
  static Future<File> resize({
    required File inputFile,
    required ResizeConfig config,
    String outputFormat = 'jpg',
    int jpgQuality = 90,
  }) async {
    final bytes = await inputFile.readAsBytes();
    final src = img.decodeImage(bytes);
    if (src == null) throw Exception('Could not decode image');

    int rawW;
    int rawH;

    if (config.targetWidth != null && config.targetHeight != null) {
      if (config.maintainAspect) {
        final scale = math.min(
          config.targetWidth! / src.width,
          config.targetHeight! / src.height,
        );
        rawW = (src.width * scale).round();
        rawH = (src.height * scale).round();
      } else {
        rawW = config.targetWidth!;
        rawH = config.targetHeight!;
      }
    } else if (config.targetWidth != null) {
      rawW = config.targetWidth!;
      rawH = (rawW * src.height / src.width).round();
    } else {
      rawH = config.targetHeight!;
      rawW = (rawH * src.width / src.height).round();
    }

    if (rawW > config.maxDimension || rawH > config.maxDimension) {
      final largest = rawW > rawH ? rawW : rawH;
      final scale = config.maxDimension / largest;
      rawW = (rawW * scale).round();
      rawH = (rawH * scale).round();
    }

    rawW = rawW < 1 ? 1 : rawW;
    rawH = rawH < 1 ? 1 : rawH;

    final resized = img.copyResize(src, width: rawW, height: rawH);

    Uint8List output;
    String ext;
    switch (outputFormat.toLowerCase()) {
      case 'png':
        output = Uint8List.fromList(img.encodePng(resized));
        ext = 'png';
        break;
      case 'webp':
        output = await WebpConverter.encodeImageAsWebp(
          resized,
          quality: jpgQuality,
        );
        ext = 'webp';
        break;
      default:
        output = Uint8List.fromList(
          img.encodeJpg(resized, quality: jpgQuality),
        );
        ext = 'jpg';
        break;
    }

    if (config.maxFileSizeKB > 0 && ext == 'jpg') {
      int quality = jpgQuality;
      while (output.length > config.maxFileSizeKB * 1024 && quality > 10) {
        quality -= 5;
        output = Uint8List.fromList(img.encodeJpg(resized, quality: quality));
      }
    }

    final dir = await getApplicationDocumentsDirectory();
    final outFile = File(
      '${dir.path}/resized_${rawW}x${rawH}_${DateTime.now().millisecondsSinceEpoch}.$ext',
    );
    await outFile.writeAsBytes(output);
    return outFile;
  }
}
