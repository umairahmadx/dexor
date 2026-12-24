import 'dart:convert';

import 'package:flutter/material.dart';

import '../../../core/widgets/shared_widgets.dart';
import '../magic_bytes/magic_bytes_screen.dart'
    show FileSignature, detectFileSignature, parseMagicHexBytes;

const Map<String, Set<String>> _signatureAliases = {
  'jpg': {'jpg', 'jpeg', 'jpe', 'jfif'},
  'zip': {
    'zip',
    'docx',
    'xlsx',
    'pptx',
    'jar',
    'apk',
    'epub',
    'odt',
    'ods',
    'odp',
    'xpi',
  },
  'gz': {'gz', 'gzip', 'tgz'},
  'bz2': {'bz2', 'bzip2', 'tbz2'},
  'xz': {'xz', 'txz'},
  'exe': {'exe', 'dll', 'sys', 'com'},
  'macho': {'macho', 'dylib', 'bundle'},
  'tiff': {'tif', 'tiff'},
  'mp4': {'mp4', 'm4a', 'm4v', 'm4b', 'm4p'},
  'mov': {'mov', 'qt'},
  'heic': {'heic', 'heif'},
  'webm': {'webm', 'mkv'},
  'ps': {'ps', 'eps'},
  'xml': {'xml', 'xsl', 'xsd', 'svg'},
  'html': {'html', 'htm', 'xhtml'},
  'sqlite': {'sqlite', 'sqlite3', 'db'},
};

const Map<String, String> _expectedBinaryTypes = {
  'png': 'PNG image',
  'jpg': 'JPEG image',
  'jpeg': 'JPEG image',
  'jpe': 'JPEG image',
  'gif': 'GIF image',
  'webp': 'WebP image',
  'wav': 'WAV audio',
  'avi': 'AVI video',
  'pdf': 'PDF document',
  'zip': 'ZIP archive',
  'docx': 'ZIP-based Office document',
  'xlsx': 'ZIP-based Office document',
  'pptx': 'ZIP-based Office document',
  'jar': 'ZIP-based Java archive',
  'apk': 'ZIP-based Android package',
  'epub': 'ZIP-based EPUB archive',
  'gz': 'GZIP archive',
  'gzip': 'GZIP archive',
  'bz2': 'BZIP2 archive',
  'xz': 'XZ archive',
  '7z': '7-Zip archive',
  'rar': 'RAR archive',
  'tar': 'TAR archive',
  'elf': 'ELF executable',
  'exe': 'Windows PE executable',
  'dll': 'Windows PE executable',
  'class': 'Java class file',
  'wasm': 'WebAssembly binary',
  'sqlite': 'SQLite database',
  'sqlite3': 'SQLite database',
  'ogg': 'Ogg media',
  'flac': 'FLAC audio',
  'mp3': 'MP3 audio',
  'mp4': 'MP4 media',
  'm4a': 'MP4 media',
  'mov': 'QuickTime movie',
  'heic': 'HEIF/HEIC image',
  'heif': 'HEIF/HEIC image',
  'avif': 'AVIF image',
  'webm': 'WebM media',
  'mkv': 'Matroska/WebM media',
  'tiff': 'TIFF image',
  'tif': 'TIFF image',
  'bmp': 'BMP image',
  'ico': 'ICO icon',
  'psd': 'Photoshop document',
  'rtf': 'Rich Text Format',
  'ps': 'PostScript document',
  'eps': 'PostScript document',
};

const Set<String> _textExtensions = {
  'txt',
  'text',
  'md',
  'markdown',
  'csv',
  'tsv',
  'json',
  'jsonl',
  'ndjson',
  'yaml',
  'yml',
  'toml',
  'ini',
  'cfg',
  'conf',
  'log',
  'html',
  'htm',
  'xhtml',
  'xml',
  'xsl',
  'xsd',
  'svg',
  'css',
  'js',
  'mjs',
  'cjs',
  'ts',
  'tsx',
  'jsx',
  'py',
  'rb',
  'go',
  'rs',
  'java',
  'kt',
  'kts',
  'c',
  'cc',
  'cpp',
  'h',
  'hpp',
  'cs',
  'php',
  'sh',
  'bash',
  'zsh',
  'ps1',
  'bat',
  'sql',
  'env',
  'gitignore',
  'editorconfig',
};

/// The result of comparing a file's extension with its leading magic bytes.
class FileTypeVerdict {
  const FileTypeVerdict({
    required this.extension,
    required this.detected,
    required this.status,
    required this.isMatch,
    required this.message,
  });

  final String extension;
  final FileSignature? detected;
  final String status;
  final bool isMatch;
  final String message;

  String get statusLabel => switch (status) {
    'match' => 'Match',
    'text' => 'Plain text',
    'mismatch' => 'Mismatch',
    _ => 'Unknown',
  };
}

bool _looksLikeText(List<int> bytes) {
  if (bytes.isEmpty) return false;
  final end = bytes.length > 4096 ? 4096 : bytes.length;
  String? decoded;
  for (var trim = 0; trim <= 3 && end - trim > 0; trim++) {
    final sample = bytes.sublist(0, end - trim);
    if (sample.contains(0)) return false;
    try {
      decoded = utf8.decode(sample, allowMalformed: false);
      break;
    } on FormatException {
      decoded = null;
    }
  }
  if (decoded == null || decoded.isEmpty) return false;
  final runes = decoded.runes.toList();
  var printable = 0;
  for (final rune in runes) {
    if (rune == 0x09 ||
        rune == 0x0A ||
        rune == 0x0D ||
        (rune >= 0x20 && rune != 0x7F)) {
      printable++;
    }
  }
  return printable / runes.length >= 0.9;
}

/// Checks whether [filename]'s extension is consistent with [bytes]' magic bytes.
FileTypeVerdict verifyFileType(String filename, List<int> bytes) {
  if (filename.length > 1024) {
    throw ArgumentError('Filename must be at most 1024 characters.');
  }
  if (bytes.length > 1000000) {
    throw ArgumentError('Byte input must be at most 1000000 bytes.');
  }
  if (bytes.isEmpty) {
    throw const FormatException('File bytes are required.');
  }
  final trimmed = filename.trim();
  final dot = trimmed.lastIndexOf('.');
  if (dot < 0 || dot == trimmed.length - 1) {
    throw const FormatException(
      'Enter a filename with an extension such as photo.png.',
    );
  }
  final extension =
      (dot == 0 ? trimmed.substring(1) : trimmed.substring(dot + 1))
          .toLowerCase();
  if (!RegExp(r'^[a-z0-9][a-z0-9+_-]*$').hasMatch(extension)) {
    throw const FormatException('Filename has an invalid extension.');
  }
  final detected = detectFileSignature(bytes);
  if (detected != null) {
    final compatible =
        _signatureAliases[detected.extension] ?? {detected.extension};
    if (compatible.contains(extension)) {
      return FileTypeVerdict(
        extension: extension,
        detected: detected,
        status: 'match',
        isMatch: true,
        message:
            'Extension .$extension matches detected ${detected.name} '
            '(${detected.mimeType}).',
      );
    }
    return FileTypeVerdict(
      extension: extension,
      detected: detected,
      status: 'mismatch',
      isMatch: false,
      message:
          'Extension .$extension does not match detected ${detected.name} '
          '(${detected.mimeType}). The file may be mislabeled or spoofed.',
    );
  }
  final looksText = _looksLikeText(bytes);
  if (_textExtensions.contains(extension) && looksText) {
    return FileTypeVerdict(
      extension: extension,
      detected: null,
      status: 'text',
      isMatch: true,
      message:
          'No binary magic signature found; .$extension is consistent with '
          'plain-text content.',
    );
  }
  final expected = _expectedBinaryTypes[extension];
  if (expected != null) {
    return FileTypeVerdict(
      extension: extension,
      detected: null,
      status: 'mismatch',
      isMatch: false,
      message:
          'Extension .$extension expects $expected bytes, but no matching '
          'magic signature was found. The file may be truncated, mislabeled, '
          'or spoofed.',
    );
  }
  if (_textExtensions.contains(extension) && !looksText) {
    return FileTypeVerdict(
      extension: extension,
      detected: null,
      status: 'mismatch',
      isMatch: false,
      message:
          'Extension .$extension expects text content, but the bytes do not '
          'look like valid UTF-8 text.',
    );
  }
  return FileTypeVerdict(
    extension: extension,
    detected: null,
    status: 'unknown',
    isMatch: false,
    message: 'No known magic signature matched these bytes for .$extension.',
  );
}

class FileTypeVerifierScreen extends StatefulWidget {
  const FileTypeVerifierScreen({super.key});

  @override
  State<FileTypeVerifierScreen> createState() => _FileTypeVerifierScreenState();
}

class _FileTypeVerifierScreenState extends State<FileTypeVerifierScreen> {
  final _filenameController = TextEditingController(text: 'photo.png');
  final _bytesController = TextEditingController(
    text: '89 50 4E 47 0D 0A 1A 0A',
  );

  @override
  void dispose() {
    _filenameController.dispose();
    _bytesController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    FileTypeVerdict? verdict;
    var error = '';
    try {
      final bytes = parseMagicHexBytes(_bytesController.text);
      verdict = verifyFileType(_filenameController.text, bytes);
    } on FormatException catch (caught) {
      error = caught.message;
    } on ArgumentError catch (caught) {
      error = '${caught.message}';
    }
    final accent = verdict == null
        ? theme.colorScheme.onSurfaceVariant
        : verdict.isMatch
        ? theme.colorScheme.primary
        : verdict.status == 'unknown'
        ? theme.colorScheme.onSurfaceVariant
        : theme.colorScheme.error;
    return Scaffold(
      appBar: AppBar(title: const Text('File Type Verifier')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text(
            'Compare a filename extension with leading magic bytes to spot '
            'mislabeled or spoofed files.',
            style: theme.textTheme.bodyMedium,
          ),
          const SizedBox(height: 16),
          TextField(
            controller: _filenameController,
            onChanged: (_) => setState(() {}),
            style: const TextStyle(fontFamily: 'monospace'),
            decoration: const InputDecoration(
              labelText: 'Filename or extension',
              border: OutlineInputBorder(),
            ),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _bytesController,
            minLines: 3,
            maxLines: 6,
            onChanged: (_) => setState(() {}),
            style: const TextStyle(fontFamily: 'monospace', fontSize: 12),
            decoration: const InputDecoration(
              labelText: 'Leading bytes (hex)',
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
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          'File type verdict',
                          style: theme.textTheme.titleSmall?.copyWith(
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                      CopyButton(text: verdict?.message ?? ''),
                    ],
                  ),
                  const SizedBox(height: 8),
                  if (verdict != null) ...[
                    Text(
                      verdict.statusLabel,
                      style: theme.textTheme.titleMedium?.copyWith(
                        color: accent,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 4),
                    SelectableText(
                      verdict.message,
                      style: theme.textTheme.bodyMedium,
                    ),
                    const SizedBox(height: 8),
                    Text(
                      [
                        'Extension: .${verdict.extension}',
                        if (verdict.detected != null)
                          'Detected: ${verdict.detected!.name} '
                              '(${verdict.detected!.mimeType}, '
                              '.${verdict.detected!.extension})'
                        else
                          'Detected: no known binary signature',
                      ].join('\n'),
                      style: theme.textTheme.bodySmall,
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
