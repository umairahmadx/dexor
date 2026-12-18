import 'dart:io';

import 'package:image/image.dart' as img;
import 'package:path_provider/path_provider.dart';

class ImageRotator {
  static Future<File> rotate({
    required File inputFile,
    required double degrees,
    bool expandCanvas = true,
    String outputFormat = 'jpg',
  }) async {
    final decoded = img.decodeImage(await inputFile.readAsBytes());
    if (decoded == null) throw Exception('Could not decode image');

    final rotated = img.copyRotate(decoded, angle: degrees);
    return _save(rotated, 'rotated_${degrees.toInt()}', outputFormat);
  }

  static Future<File> rotate90CW(File f) => rotate(inputFile: f, degrees: 90);
  static Future<File> rotate90CCW(File f) => rotate(inputFile: f, degrees: -90);
  static Future<File> rotate180(File f) => rotate(inputFile: f, degrees: 180);

  static Future<File> flipHorizontal(
    File inputFile, {
    String outputFormat = 'jpg',
  }) async {
    final src = img.decodeImage(await inputFile.readAsBytes());
    if (src == null) throw Exception('Could not decode image');
    return _save(img.flipHorizontal(src), 'flipped_h', outputFormat);
  }

  static Future<File> flipVertical(
    File inputFile, {
    String outputFormat = 'jpg',
  }) async {
    final src = img.decodeImage(await inputFile.readAsBytes());
    if (src == null) throw Exception('Could not decode image');
    return _save(img.flipVertical(src), 'flipped_v', outputFormat);
  }

  static Future<File> _save(
    img.Image image,
    String prefix,
    String outputFormat,
  ) async {
    final dir = await getApplicationDocumentsDirectory();
    final ext = outputFormat == 'png' ? 'png' : 'jpg';
    final out = File(
      '${dir.path}/${prefix}_${DateTime.now().millisecondsSinceEpoch}.$ext',
    );
    final encoded = ext == 'png'
        ? img.encodePng(image)
        : img.encodeJpg(image, quality: 92);
    await out.writeAsBytes(encoded);
    return out;
  }
}
