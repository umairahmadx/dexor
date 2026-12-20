import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter/material.dart';

import '../../../core/services/file_service.dart';
import '../../../core/widgets/shared_widgets.dart';

class ImageBase64Result {
  const ImageBase64Result({
    required this.fileName,
    required this.mimeType,
    required this.byteLength,
    required this.base64,
    required this.dataUri,
  });

  final String fileName;
  final String mimeType;
  final int byteLength;
  final String base64;
  final String dataUri;
}

bool _hasPrefix(Uint8List bytes, List<int> prefix) {
  if (bytes.length < prefix.length) return false;
  for (var i = 0; i < prefix.length; i++) {
    if (bytes[i] != prefix[i]) return false;
  }
  return true;
}

bool _hasAscii(Uint8List bytes, int offset, String text) {
  final codes = text.codeUnits;
  if (bytes.length < offset + codes.length) return false;
  for (var i = 0; i < codes.length; i++) {
    if (bytes[offset + i] != codes[i]) return false;
  }
  return true;
}

String _extensionOf(String fileName) {
  final name = fileName.split('/').last.split('\\').last;
  final dot = name.lastIndexOf('.');
  if (dot < 0 || dot == name.length - 1) return '';
  return name.substring(dot + 1).toLowerCase();
}

/// Detects an image MIME type from magic bytes, falling back to the filename.
String detectBase64ImageMimeType(Uint8List bytes, {String fileName = ''}) {
  if (_hasPrefix(bytes, const [
    0x89,
    0x50,
    0x4E,
    0x47,
    0x0D,
    0x0A,
    0x1A,
    0x0A,
  ])) {
    return 'image/png';
  }
  if (_hasPrefix(bytes, const [0xFF, 0xD8, 0xFF])) return 'image/jpeg';
  if (_hasAscii(bytes, 0, 'GIF87a') || _hasAscii(bytes, 0, 'GIF89a')) {
    return 'image/gif';
  }
  if (_hasAscii(bytes, 0, 'RIFF') && _hasAscii(bytes, 8, 'WEBP')) {
    return 'image/webp';
  }
  if (_hasPrefix(bytes, const [0x42, 0x4D])) return 'image/bmp';
  if (_hasPrefix(bytes, const [0x00, 0x00, 0x01, 0x00])) {
    return 'image/x-icon';
  }
  if (_hasPrefix(bytes, const [0x49, 0x49, 0x2A, 0x00]) ||
      _hasPrefix(bytes, const [0x4D, 0x4D, 0x00, 0x2A])) {
    return 'image/tiff';
  }
  if (_hasAscii(bytes, 4, 'ftyp') && bytes.length >= 12) {
    final brand = String.fromCharCodes(bytes.sublist(8, 12));
    if (brand == 'avif' || brand == 'avis') return 'image/avif';
    if (brand == 'heic' || brand == 'heix' || brand == 'hevc') {
      return 'image/heic';
    }
    if (brand == 'heif' || brand == 'mif1' || brand == 'msf1') {
      return 'image/heif';
    }
  }
  final head = utf8
      .decode(
        bytes.sublist(0, bytes.length < 512 ? bytes.length : 512),
        allowMalformed: true,
      )
      .trimLeft()
      .toLowerCase();
  if (head.startsWith('<svg') ||
      (head.startsWith('<?xml') && head.contains('<svg'))) {
    return 'image/svg+xml';
  }
  return switch (_extensionOf(fileName)) {
    'png' => 'image/png',
    'jpg' || 'jpeg' => 'image/jpeg',
    'gif' => 'image/gif',
    'webp' => 'image/webp',
    'bmp' => 'image/bmp',
    'svg' => 'image/svg+xml',
    'ico' => 'image/x-icon',
    'tif' || 'tiff' => 'image/tiff',
    'heic' => 'image/heic',
    'heif' => 'image/heif',
    'avif' => 'image/avif',
    _ => 'application/octet-stream',
  };
}

/// Encodes image bytes as Base64 and a ready-to-use data URI.
ImageBase64Result encodeImageBase64(
  Uint8List bytes, {
  required String fileName,
}) {
  if (bytes.isEmpty) {
    throw ArgumentError('Image bytes are empty.');
  }
  final mimeType = detectBase64ImageMimeType(bytes, fileName: fileName);
  final encoded = base64Encode(bytes);
  return ImageBase64Result(
    fileName: fileName,
    mimeType: mimeType,
    byteLength: bytes.length,
    base64: encoded,
    dataUri: 'data:$mimeType;base64,$encoded',
  );
}

String formatImageSize(int bytes) {
  if (bytes < 1024) return '$bytes B';
  if (bytes < 1024 * 1024) {
    return '${(bytes / 1024).toStringAsFixed(1)} KB';
  }
  return '${(bytes / (1024 * 1024)).toStringAsFixed(2)} MB';
}

class ImageBase64Screen extends StatefulWidget {
  const ImageBase64Screen({super.key});

  @override
  State<ImageBase64Screen> createState() => _ImageBase64ScreenState();
}

class _ImageBase64ScreenState extends State<ImageBase64Screen> {
  ImageBase64Result? _result;
  Uint8List? _previewBytes;
  String _error = '';
  bool _loading = false;

  Future<void> _pickImage() async {
    setState(() {
      _loading = true;
      _error = '';
    });
    try {
      final file = await FileService.pickImage();
      if (file == null) {
        if (mounted) setState(() => _loading = false);
        return;
      }
      final bytes = await file.readAsBytes();
      final name = file.uri.pathSegments.isEmpty
          ? file.path
          : file.uri.pathSegments.last;
      final result = encodeImageBase64(bytes, fileName: name);
      if (!mounted) return;
      setState(() {
        _result = result;
        _previewBytes = bytes;
        _loading = false;
      });
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _result = null;
        _previewBytes = null;
        _error = 'Could not encode image: $error';
        _loading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final result = _result;
    return Scaffold(
      appBar: AppBar(title: const Text('Image to Base64')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text(
            'Pick an image and get its Base64 text and data URI, with the '
            'MIME type detected from the file contents.',
            style: theme.textTheme.bodyMedium,
          ),
          const SizedBox(height: 16),
          FilledButton.icon(
            onPressed: _loading ? null : _pickImage,
            icon: _loading
                ? const SizedBox(
                    width: 16,
                    height: 16,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Icon(Icons.image_outlined),
            label: const Text('Pick image'),
          ),
          if (_error.isNotEmpty) ...[
            const SizedBox(height: 12),
            Text(
              _error,
              style: theme.textTheme.bodySmall?.copyWith(color: Colors.red),
            ),
          ],
          if (result != null) ...[
            const SizedBox(height: 16),
            Card(
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    if (_previewBytes != null)
                      Center(
                        child: ClipRRect(
                          borderRadius: BorderRadius.circular(8),
                          child: Image.memory(
                            _previewBytes!,
                            height: 160,
                            fit: BoxFit.contain,
                            errorBuilder: (_, _, _) => const SizedBox.shrink(),
                          ),
                        ),
                      ),
                    const SizedBox(height: 12),
                    _ImageInfoRow(label: 'File name', value: result.fileName),
                    _ImageInfoRow(label: 'MIME type', value: result.mimeType),
                    _ImageInfoRow(
                      label: 'Size',
                      value:
                          '${formatImageSize(result.byteLength)} (${result.byteLength} bytes)',
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                Expanded(
                  child: Text('Base64', style: theme.textTheme.titleSmall),
                ),
                CopyButton(text: result.base64, label: 'Base64'),
              ],
            ),
            const SizedBox(height: 8),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: theme.colorScheme.surfaceContainerHighest,
                borderRadius: BorderRadius.circular(8),
              ),
              child: SelectableText(
                result.base64,
                style: const TextStyle(fontFamily: 'monospace', fontSize: 12),
              ),
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                Expanded(
                  child: Text('Data URI', style: theme.textTheme.titleSmall),
                ),
                CopyButton(text: result.dataUri, label: 'Data URI'),
              ],
            ),
            const SizedBox(height: 8),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: theme.colorScheme.surfaceContainerHighest,
                borderRadius: BorderRadius.circular(8),
              ),
              child: SelectableText(
                result.dataUri,
                style: const TextStyle(fontFamily: 'monospace', fontSize: 12),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _ImageInfoRow extends StatelessWidget {
  const _ImageInfoRow({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 95,
            child: Text(
              label,
              style: theme.textTheme.bodySmall?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
          ),
          Expanded(child: SelectableText(value)),
        ],
      ),
    );
  }
}
