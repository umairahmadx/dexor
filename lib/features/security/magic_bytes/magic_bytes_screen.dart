import 'dart:convert';

import 'package:flutter/material.dart';

class FileSignature {
  const FileSignature({
    required this.name,
    required this.mimeType,
    required this.extension,
    required this.description,
  });

  final String name;
  final String mimeType;
  final String extension;
  final String description;

  String get label => '$name (.$extension)';
}

const _signatures = <String, FileSignature>{
  'png': FileSignature(
    name: 'PNG image',
    mimeType: 'image/png',
    extension: 'png',
    description: 'Portable Network Graphics image',
  ),
  'jpeg': FileSignature(
    name: 'JPEG image',
    mimeType: 'image/jpeg',
    extension: 'jpg',
    description: 'JPEG/JFIF image',
  ),
  'gif': FileSignature(
    name: 'GIF image',
    mimeType: 'image/gif',
    extension: 'gif',
    description: 'Graphics Interchange Format image',
  ),
  'webp': FileSignature(
    name: 'WebP image',
    mimeType: 'image/webp',
    extension: 'webp',
    description: 'WebP image (RIFF container)',
  ),
  'wav': FileSignature(
    name: 'WAV audio',
    mimeType: 'audio/wav',
    extension: 'wav',
    description: 'Waveform Audio File Format (RIFF container)',
  ),
  'avi': FileSignature(
    name: 'AVI video',
    mimeType: 'video/x-msvideo',
    extension: 'avi',
    description: 'Audio Video Interleave (RIFF container)',
  ),
  'pdf': FileSignature(
    name: 'PDF document',
    mimeType: 'application/pdf',
    extension: 'pdf',
    description: 'Portable Document Format document',
  ),
  'zip': FileSignature(
    name: 'ZIP archive',
    mimeType: 'application/zip',
    extension: 'zip',
    description: 'ZIP archive or Office/OpenDocument package',
  ),
  'gzip': FileSignature(
    name: 'GZIP archive',
    mimeType: 'application/gzip',
    extension: 'gz',
    description: 'GNU gzip compressed data',
  ),
  'bzip2': FileSignature(
    name: 'BZIP2 archive',
    mimeType: 'application/x-bzip2',
    extension: 'bz2',
    description: 'bzip2 compressed data',
  ),
  'xz': FileSignature(
    name: 'XZ archive',
    mimeType: 'application/x-xz',
    extension: 'xz',
    description: 'XZ compressed data',
  ),
  '7z': FileSignature(
    name: '7-Zip archive',
    mimeType: 'application/x-7z-compressed',
    extension: '7z',
    description: '7-Zip archive',
  ),
  'rar': FileSignature(
    name: 'RAR archive',
    mimeType: 'application/vnd.rar',
    extension: 'rar',
    description: 'RAR archive',
  ),
  'tar': FileSignature(
    name: 'TAR archive',
    mimeType: 'application/x-tar',
    extension: 'tar',
    description: 'POSIX tar archive (ustar header)',
  ),
  'elf': FileSignature(
    name: 'ELF executable',
    mimeType: 'application/x-executable',
    extension: 'elf',
    description: 'Executable and Linkable Format binary',
  ),
  'pe': FileSignature(
    name: 'Windows PE executable',
    mimeType: 'application/vnd.microsoft.portable-executable',
    extension: 'exe',
    description: 'DOS/Windows MZ executable',
  ),
  'macho': FileSignature(
    name: 'Mach-O executable',
    mimeType: 'application/x-mach-binary',
    extension: 'macho',
    description: 'macOS Mach-O binary',
  ),
  'java': FileSignature(
    name: 'Java class file',
    mimeType: 'application/java-vm',
    extension: 'class',
    description: 'Compiled Java class',
  ),
  'wasm': FileSignature(
    name: 'WebAssembly binary',
    mimeType: 'application/wasm',
    extension: 'wasm',
    description: 'WebAssembly module',
  ),
  'sqlite': FileSignature(
    name: 'SQLite database',
    mimeType: 'application/vnd.sqlite3',
    extension: 'sqlite',
    description: 'SQLite 3 database file',
  ),
  'ogg': FileSignature(
    name: 'Ogg media',
    mimeType: 'audio/ogg',
    extension: 'ogg',
    description: 'Ogg container (Vorbis/Opus/Theora)',
  ),
  'flac': FileSignature(
    name: 'FLAC audio',
    mimeType: 'audio/flac',
    extension: 'flac',
    description: 'Free Lossless Audio Codec stream',
  ),
  'mp3': FileSignature(
    name: 'MP3 audio',
    mimeType: 'audio/mpeg',
    extension: 'mp3',
    description: 'MP3 audio with ID3 tag',
  ),
  'mp4': FileSignature(
    name: 'MP4 media',
    mimeType: 'video/mp4',
    extension: 'mp4',
    description: 'ISO Base Media File Format (MP4)',
  ),
  'quicktime': FileSignature(
    name: 'QuickTime movie',
    mimeType: 'video/quicktime',
    extension: 'mov',
    description: 'Apple QuickTime movie',
  ),
  'heif': FileSignature(
    name: 'HEIF/HEIC image',
    mimeType: 'image/heic',
    extension: 'heic',
    description: 'High Efficiency Image Format',
  ),
  'avif': FileSignature(
    name: 'AVIF image',
    mimeType: 'image/avif',
    extension: 'avif',
    description: 'AV1 Image File Format',
  ),
  'webm': FileSignature(
    name: 'Matroska/WebM media',
    mimeType: 'video/webm',
    extension: 'webm',
    description: 'EBML Matroska or WebM container',
  ),
  'tiff': FileSignature(
    name: 'TIFF image',
    mimeType: 'image/tiff',
    extension: 'tiff',
    description: 'Tagged Image File Format',
  ),
  'bmp': FileSignature(
    name: 'BMP image',
    mimeType: 'image/bmp',
    extension: 'bmp',
    description: 'Windows Bitmap image',
  ),
  'ico': FileSignature(
    name: 'ICO icon',
    mimeType: 'image/x-icon',
    extension: 'ico',
    description: 'Windows icon or cursor',
  ),
  'psd': FileSignature(
    name: 'Photoshop document',
    mimeType: 'image/vnd.adobe.photoshop',
    extension: 'psd',
    description: 'Adobe Photoshop PSD file',
  ),
  'rtf': FileSignature(
    name: 'Rich Text Format',
    mimeType: 'application/rtf',
    extension: 'rtf',
    description: 'RTF document',
  ),
  'postscript': FileSignature(
    name: 'PostScript document',
    mimeType: 'application/postscript',
    extension: 'ps',
    description: 'PostScript document',
  ),
  'xml': FileSignature(
    name: 'XML document',
    mimeType: 'application/xml',
    extension: 'xml',
    description: 'XML document declaration',
  ),
  'html': FileSignature(
    name: 'HTML document',
    mimeType: 'text/html',
    extension: 'html',
    description: 'HTML document',
  ),
};

bool _startsWith(List<int> bytes, int offset, List<int> pattern) {
  if (offset < 0 || bytes.length < offset + pattern.length) return false;
  for (var index = 0; index < pattern.length; index++) {
    if (bytes[offset + index] != pattern[index]) return false;
  }
  return true;
}

String _asciiAt(List<int> bytes, int offset, int length) {
  if (bytes.length < offset + length) return '';
  return String.fromCharCodes(bytes.sublist(offset, offset + length));
}

bool _startsWithAsciiInsensitive(List<int> bytes, int offset, String text) {
  final expected = utf8.encode(text.toLowerCase());
  if (bytes.length < offset + expected.length) return false;
  final actual = _asciiAt(bytes, offset, expected.length).toLowerCase();
  return actual == text.toLowerCase();
}

/// Identifies a file type from its leading magic bytes, returning null if unknown.
FileSignature? detectFileSignature(List<int> bytes) {
  if (bytes.isEmpty) return null;
  if (_startsWith(bytes, 0, [0x89, 0x50, 0x4E, 0x47, 0x0D, 0x0A, 0x1A, 0x0A])) {
    return _signatures['png'];
  }
  if (_startsWith(bytes, 0, [0xFF, 0xD8, 0xFF])) return _signatures['jpeg'];
  if (_startsWith(bytes, 0, [0x47, 0x49, 0x46, 0x38, 0x37, 0x61]) ||
      _startsWith(bytes, 0, [0x47, 0x49, 0x46, 0x38, 0x39, 0x61])) {
    return _signatures['gif'];
  }
  if (_startsWithAsciiInsensitive(bytes, 0, 'RIFF')) {
    if (_startsWithAsciiInsensitive(bytes, 8, 'WEBP')) {
      return _signatures['webp'];
    }
    if (_startsWithAsciiInsensitive(bytes, 8, 'WAVE')) {
      return _signatures['wav'];
    }
    if (_startsWithAsciiInsensitive(bytes, 8, 'AVI ')) {
      return _signatures['avi'];
    }
  }
  if (_startsWith(bytes, 0, [0x25, 0x50, 0x44, 0x46, 0x2D])) {
    return _signatures['pdf'];
  }
  if (_startsWith(bytes, 0, [0x50, 0x4B, 0x03, 0x04]) ||
      _startsWith(bytes, 0, [0x50, 0x4B, 0x05, 0x06]) ||
      _startsWith(bytes, 0, [0x50, 0x4B, 0x07, 0x08])) {
    return _signatures['zip'];
  }
  if (_startsWith(bytes, 0, [0x1F, 0x8B])) return _signatures['gzip'];
  if (_startsWithAsciiInsensitive(bytes, 0, 'BZh')) return _signatures['bzip2'];
  if (_startsWith(bytes, 0, [0xFD, 0x37, 0x7A, 0x58, 0x5A, 0x00])) {
    return _signatures['xz'];
  }
  if (_startsWith(bytes, 0, [0x37, 0x7A, 0xBC, 0xAF, 0x27, 0x1C])) {
    return _signatures['7z'];
  }
  if (_startsWithAsciiInsensitive(bytes, 0, 'Rar!')) return _signatures['rar'];
  if (_startsWithAsciiInsensitive(bytes, 257, 'ustar')) {
    return _signatures['tar'];
  }
  if (_startsWith(bytes, 0, [0x7F, 0x45, 0x4C, 0x46])) {
    return _signatures['elf'];
  }
  if (_startsWithAsciiInsensitive(bytes, 0, 'MZ')) return _signatures['pe'];
  if (_startsWith(bytes, 0, [0xCA, 0xFE, 0xBA, 0xBE])) {
    return _signatures['java'];
  }
  if (_startsWith(bytes, 0, [0xFE, 0xED, 0xFA, 0xCE]) ||
      _startsWith(bytes, 0, [0xFE, 0xED, 0xFA, 0xCF]) ||
      _startsWith(bytes, 0, [0xCE, 0xFA, 0xED, 0xFE]) ||
      _startsWith(bytes, 0, [0xCF, 0xFA, 0xED, 0xFE])) {
    return _signatures['macho'];
  }
  if (_startsWith(bytes, 0, [0x00, 0x61, 0x73, 0x6D])) {
    return _signatures['wasm'];
  }
  if (_startsWithAsciiInsensitive(bytes, 0, 'SQLite format 3\u0000')) {
    return _signatures['sqlite'];
  }
  if (_startsWithAsciiInsensitive(bytes, 0, 'OggS')) return _signatures['ogg'];
  if (_startsWithAsciiInsensitive(bytes, 0, 'fLaC')) return _signatures['flac'];
  if (_startsWithAsciiInsensitive(bytes, 0, 'ID3')) return _signatures['mp3'];
  if (_startsWithAsciiInsensitive(bytes, 4, 'ftyp')) {
    final brand = _asciiAt(bytes, 8, 4).toLowerCase();
    if (brand == 'qt  ') return _signatures['quicktime'];
    if (brand == 'avif' || brand == 'avis') return _signatures['avif'];
    if (brand == 'heic' ||
        brand == 'heix' ||
        brand == 'hevc' ||
        brand == 'hevx' ||
        brand == 'mif1' ||
        brand == 'msf1') {
      return _signatures['heif'];
    }
    return _signatures['mp4'];
  }
  if (_startsWith(bytes, 0, [0x1A, 0x45, 0xDF, 0xA3])) {
    return _signatures['webm'];
  }
  if (_startsWith(bytes, 0, [0x49, 0x49, 0x2A, 0x00]) ||
      _startsWith(bytes, 0, [0x4D, 0x4D, 0x00, 0x2A])) {
    return _signatures['tiff'];
  }
  if (_startsWith(bytes, 0, [0x42, 0x4D])) return _signatures['bmp'];
  if (_startsWith(bytes, 0, [0x00, 0x00, 0x01, 0x00])) {
    return _signatures['ico'];
  }
  if (_startsWithAsciiInsensitive(bytes, 0, '8BPS')) return _signatures['psd'];
  if (_startsWithAsciiInsensitive(bytes, 0, r'{\rtf')) {
    return _signatures['rtf'];
  }
  if (_startsWith(bytes, 0, [0x25, 0x21, 0x50, 0x53])) {
    return _signatures['postscript'];
  }
  if (_startsWithAsciiInsensitive(bytes, 0, '<?xml')) return _signatures['xml'];
  if (_startsWithAsciiInsensitive(bytes, 0, '<!doctype html') ||
      _startsWithAsciiInsensitive(bytes, 0, '<html')) {
    return _signatures['html'];
  }
  return null;
}

/// Parses a contiguous or whitespace/colon/hyphen separated hex byte string.
List<int> parseMagicHexBytes(String input) {
  if (input.length > 1000000) {
    throw ArgumentError('Hex input must be at most 1000000 characters.');
  }
  var cleaned = input
      .replaceAll(RegExp(r'\s+'), '')
      .replaceAll(':', '')
      .replaceAll('-', '');
  if (cleaned.startsWith('0x') || cleaned.startsWith('0X')) {
    cleaned = cleaned.substring(2);
  }
  if (cleaned.isEmpty) {
    throw const FormatException('Hex input is required.');
  }
  if (cleaned.length.isOdd) {
    throw const FormatException(
      'Hex input must have an even number of digits.',
    );
  }
  if (!RegExp(r'^[0-9A-Fa-f]+$').hasMatch(cleaned)) {
    throw const FormatException('Hex input contains invalid characters.');
  }
  return <int>[
    for (var index = 0; index < cleaned.length; index += 2)
      int.parse(cleaned.substring(index, index + 2), radix: 16),
  ];
}

String _hexPreview(List<int> bytes, {int limit = 16}) {
  final shown = bytes
      .take(limit)
      .map((byte) => byte.toRadixString(16).padLeft(2, '0').toUpperCase());
  final suffix = bytes.length > limit ? ' …' : '';
  return '${shown.join(' ')}$suffix';
}

class MagicBytesIdentifierScreen extends StatefulWidget {
  const MagicBytesIdentifierScreen({super.key});

  @override
  State<MagicBytesIdentifierScreen> createState() =>
      _MagicBytesIdentifierScreenState();
}

class _MagicBytesIdentifierScreenState
    extends State<MagicBytesIdentifierScreen> {
  final _controller = TextEditingController(
    text: '89 50 4E 47 0D 0A 1A 0A 00 00 00 0D 49 48 44 52',
  );

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    List<int>? bytes;
    FileSignature? signature;
    var error = '';
    try {
      bytes = parseMagicHexBytes(_controller.text);
      signature = detectFileSignature(bytes);
    } on FormatException catch (caught) {
      error = caught.message;
    } on ArgumentError catch (caught) {
      error = '${caught.message}';
    }
    return Scaffold(
      appBar: AppBar(title: const Text('Magic Bytes Identifier')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text(
            'Identify a file type from its hex signature bytes (magic numbers) '
            'for common images, archives, documents, audio, video, and binaries.',
            style: theme.textTheme.bodyMedium,
          ),
          const SizedBox(height: 16),
          TextField(
            controller: _controller,
            minLines: 3,
            maxLines: 8,
            onChanged: (_) => setState(() {}),
            style: const TextStyle(fontFamily: 'monospace'),
            decoration: const InputDecoration(
              labelText: 'Hex bytes',
              helperText:
                  'Paste leading file bytes, e.g. 89 50 4E 47 0D 0A 1A 0A.',
              alignLabelWithHint: true,
              border: OutlineInputBorder(),
            ),
          ),
          if (error.isNotEmpty) ...[
            const SizedBox(height: 12),
            Text(
              error,
              style: theme.textTheme.bodySmall?.copyWith(
                color: theme.colorScheme.error,
              ),
            ),
          ],
          const SizedBox(height: 16),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    'Detected file type',
                    style: theme.textTheme.titleSmall?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 8),
                  if (bytes != null) ...[
                    Text(
                      signature?.label ?? 'Unknown file type',
                      style: theme.textTheme.headlineSmall,
                    ),
                    const SizedBox(height: 4),
                    if (signature != null) ...[
                      SelectableText(signature.description),
                      const SizedBox(height: 4),
                      SelectableText('MIME type: ${signature.mimeType}'),
                      SelectableText('Extension: .${signature.extension}'),
                    ] else
                      Text(
                        'No known magic-number signature matched the provided bytes.',
                        style: theme.textTheme.bodySmall,
                      ),
                    const SizedBox(height: 8),
                    Text(
                      'Provided bytes: ${bytes.length}',
                      style: theme.textTheme.bodySmall,
                    ),
                    SelectableText(
                      _hexPreview(bytes),
                      style: const TextStyle(fontFamily: 'monospace'),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
