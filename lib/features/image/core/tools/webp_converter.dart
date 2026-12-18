import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_image_compress/flutter_image_compress.dart';
import 'package:image/image.dart' as img;
import 'package:path_provider/path_provider.dart';

class WebpConverter {
  // The `image` package cannot encode WebP, so route through flutter_image_compress.
  static Future<Uint8List> encodeImageAsWebp(
    img.Image image, {
    int quality = 85,
  }) async {
    // Use PNG as the intermediate so transparent pixels are preserved.
    final intermediate = img.encodePng(image);
    return FlutterImageCompress.compressWithList(
      intermediate,
      format: CompressFormat.webp,
      quality: quality,
    );
  }

  static Future<File> toWebp({
    required File inputFile,
    int quality = 85,
  }) async {
    final dir = await getApplicationDocumentsDirectory();
    final outPath =
        '${dir.path}/webp_${DateTime.now().millisecondsSinceEpoch}.webp';

    final result = await FlutterImageCompress.compressAndGetFile(
      inputFile.path,
      outPath,
      format: CompressFormat.webp,
      quality: quality,
    );
    if (result == null) throw Exception('WebP conversion failed');
    return File(result.path);
  }

  static Future<File> fromWebp({
    required File webpFile,
    String outputFormat = 'jpg',
    int quality = 90,
  }) async {
    final dir = await getApplicationDocumentsDirectory();
    final ext = outputFormat == 'png' ? 'png' : 'jpg';
    final outPath =
        '${dir.path}/from_webp_${DateTime.now().millisecondsSinceEpoch}.$ext';

    final result = await FlutterImageCompress.compressAndGetFile(
      webpFile.path,
      outPath,
      format: ext == 'png' ? CompressFormat.png : CompressFormat.jpeg,
      quality: quality,
    );
    if (result == null) throw Exception('WebP decode failed');
    return File(result.path);
  }
}
