import 'dart:convert';
import 'dart:io';
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:archive/archive.dart';
import 'package:image/image.dart' as img;
import 'package:path_provider/path_provider.dart';

class FaviconGenerator {
  static const List<int> standardSizes = <int>[
    16,
    32,
    48,
    64,
    128,
    180,
    192,
    256,
    512,
  ];

  static Uint8List generateZip(
    Uint8List inputBytes, {
    List<int> sizes = standardSizes,
    bool includeIco = true,
  }) {
    img.Image? decoded;
    try {
      decoded = img.decodeImage(inputBytes);
    } catch (_) {
      decoded = null;
    }
    if (decoded == null) {
      throw const FormatException('Unsupported or invalid image.');
    }
    final square = _centerSquare(decoded);
    final archive = Archive();
    final manifestIcons = <Map<String, String>>[];
    final uniqueSizes = sizes.toSet().toList()..sort();
    for (final size in uniqueSizes) {
      if (size <= 0 || size > 2048) continue;
      final resized = img.copyResize(
        square,
        width: size,
        height: size,
        interpolation: img.Interpolation.cubic,
      );
      final fileName = _iconFileName(size);
      archive.addFile(ArchiveFile.bytes(fileName, img.encodePng(resized)));
      manifestIcons.add({
        'src': fileName,
        'sizes': '${size}x$size',
        'type': 'image/png',
      });
    }
    if (includeIco) {
      final icoImage = img.copyResize(
        square,
        width: 32,
        height: 32,
        interpolation: img.Interpolation.cubic,
      );
      archive.addFile(
        ArchiveFile.bytes('favicon.ico', img.encodeIco(icoImage)),
      );
    }
    final manifest = <String, dynamic>{
      'name': 'Dexor Icons',
      'short_name': 'Dexor',
      'icons': manifestIcons,
      'theme_color': '#000000',
      'background_color': '#ffffff',
      'display': 'standalone',
    };
    archive.addFile(
      ArchiveFile.bytes(
        'site.webmanifest',
        Uint8List.fromList(
          utf8.encode(const JsonEncoder.withIndent('  ').convert(manifest)),
        ),
      ),
    );
    return Uint8List.fromList(ZipEncoder().encodeBytes(archive));
  }

  static Future<File> generateFile(
    File inputFile, {
    List<int> sizes = standardSizes,
    bool includeIco = true,
  }) async {
    final bytes = await inputFile.readAsBytes();
    final zip = generateZip(bytes, sizes: sizes, includeIco: includeIco);
    final dir = await getApplicationDocumentsDirectory();
    final output = File(
      '${dir.path}/dexor_favicons_${DateTime.now().millisecondsSinceEpoch}.zip',
    );
    await output.writeAsBytes(zip, flush: true);
    return output;
  }

  static img.Image _centerSquare(img.Image source) {
    final side = math.min(source.width, source.height);
    if (source.width == side && source.height == side) return source;
    final x = (source.width - side) ~/ 2;
    final y = (source.height - side) ~/ 2;
    return img.copyCrop(source, x: x, y: y, width: side, height: side);
  }

  static String _iconFileName(int size) {
    if (size == 180) return 'apple-touch-icon.png';
    if (size == 192) return 'android-chrome-192x192.png';
    if (size == 512) return 'android-chrome-512x512.png';
    return 'favicon-${size}x$size.png';
  }
}
