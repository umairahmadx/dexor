import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:path_provider/path_provider.dart';

import '../../../core/services/file_service.dart';
import '../image_base64/image_base64_screen.dart'
    show detectBase64ImageMimeType, formatImageSize;

class DecodedImageData {
  const DecodedImageData({
    required this.bytes,
    required this.mimeType,
    required this.extension,
    required this.byteLength,
  });

  final Uint8List bytes;
  final String mimeType;
  final String extension;
  final int byteLength;
}

String imageExtensionForMimeType(String mimeType) => switch (mimeType) {
  'image/png' => 'png',
  'image/jpeg' => 'jpg',
  'image/gif' => 'gif',
  'image/webp' => 'webp',
  'image/bmp' => 'bmp',
  'image/x-icon' => 'ico',
  'image/tiff' => 'tiff',
  'image/svg+xml' => 'svg',
  'image/heic' => 'heic',
  'image/heif' => 'heif',
  'image/avif' => 'avif',
  _ => 'bin',
};

/// Decodes a raw Base64 string or image data URI into bytes and metadata.
DecodedImageData decodeBase64Image(String input) {
  var text = input.trim();
  if (text.toLowerCase().startsWith('data:')) {
    final comma = text.indexOf(',');
    if (comma < 0) {
      throw const FormatException('Invalid data URI: missing comma.');
    }
    final meta = text.substring(5, comma);
    final segments = meta.split(';');
    if (segments.length < 2 ||
        !segments
            .skip(1)
            .any((segment) => segment.trim().toLowerCase() == 'base64')) {
      throw const FormatException(
        'Only Base64-encoded data URIs are supported.',
      );
    }
    text = text.substring(comma + 1);
  }
  final cleaned = text.replaceAll(RegExp(r'\s+'), '');
  if (cleaned.isEmpty) {
    throw const FormatException('Enter Base64 image data.');
  }
  if (cleaned.length % 4 == 1) {
    throw const FormatException('Invalid Base64 data.');
  }
  final Uint8List bytes;
  try {
    final normalized = base64.normalize(
      cleaned.replaceAll('-', '+').replaceAll('_', '/'),
    );
    bytes = base64Decode(normalized);
  } on FormatException {
    throw const FormatException('Invalid Base64 data.');
  }
  if (bytes.isEmpty) {
    throw const FormatException('Base64 data decodes to empty bytes.');
  }
  final mime = detectBase64ImageMimeType(bytes);
  if (!mime.startsWith('image/')) {
    throw const FormatException(
      'Decoded data is not a recognizable image format.',
    );
  }
  return DecodedImageData(
    bytes: bytes,
    mimeType: mime,
    extension: imageExtensionForMimeType(mime),
    byteLength: bytes.length,
  );
}

class Base64ToImageScreen extends StatefulWidget {
  const Base64ToImageScreen({super.key});

  @override
  State<Base64ToImageScreen> createState() => _Base64ToImageScreenState();
}

class _Base64ToImageScreenState extends State<Base64ToImageScreen> {
  final _controller = TextEditingController();
  DecodedImageData? _result;
  File? _savedFile;
  String _error = '';
  bool _saving = false;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _decode(String value) {
    if (value.trim().isEmpty) {
      setState(() {
        _result = null;
        _savedFile = null;
        _error = '';
      });
      return;
    }
    try {
      final result = decodeBase64Image(value);
      setState(() {
        _result = result;
        _savedFile = null;
        _error = '';
      });
    } on FormatException catch (error) {
      setState(() {
        _result = null;
        _savedFile = null;
        _error = error.message;
      });
    }
  }

  Future<void> _saveImage() async {
    final result = _result;
    if (result == null) return;
    setState(() {
      _saving = true;
      _error = '';
    });
    try {
      final directory = await getApplicationDocumentsDirectory();
      final file = File(
        '${directory.path}/decoded_${DateTime.now().millisecondsSinceEpoch}.${result.extension}',
      );
      await file.writeAsBytes(result.bytes, flush: true);
      if (!mounted) return;
      setState(() => _savedFile = file);
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Saved: ${file.path}')));
    } catch (error) {
      if (mounted) setState(() => _error = 'Could not save image: $error');
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final result = _result;
    return Scaffold(
      appBar: AppBar(title: const Text('Base64 to Image')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text(
            'Paste Base64 text or an image data URI to preview and save the '
            'decoded image. The MIME type is detected from the decoded bytes.',
            style: theme.textTheme.bodyMedium,
          ),
          const SizedBox(height: 16),
          TextField(
            controller: _controller,
            minLines: 4,
            maxLines: 8,
            style: const TextStyle(fontFamily: 'monospace'),
            onChanged: _decode,
            decoration: const InputDecoration(
              labelText: 'Base64 or data URI',
              hintText: 'data:image/png;base64,iVBORw0KGgo...',
              alignLabelWithHint: true,
              border: OutlineInputBorder(),
            ),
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
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Container(
                      height: 180,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        color: theme.colorScheme.surfaceContainerHighest,
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(8),
                        child: Image.memory(
                          result.bytes,
                          height: 170,
                          fit: BoxFit.contain,
                          errorBuilder: (_, _, _) =>
                              const Icon(Icons.broken_image_outlined, size: 48),
                        ),
                      ),
                    ),
                    const SizedBox(height: 12),
                    _DecodedImageRow(
                      label: 'MIME type',
                      value: result.mimeType,
                    ),
                    _DecodedImageRow(
                      label: 'Extension',
                      value: result.extension,
                    ),
                    _DecodedImageRow(
                      label: 'Size',
                      value:
                          '${formatImageSize(result.byteLength)} '
                          '(${result.byteLength} bytes)',
                    ),
                    const SizedBox(height: 12),
                    FilledButton.icon(
                      onPressed: _saving ? null : _saveImage,
                      icon: _saving
                          ? const SizedBox(
                              width: 16,
                              height: 16,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            )
                          : const Icon(Icons.save_alt),
                      label: const Text('Save image'),
                    ),
                  ],
                ),
              ),
            ),
            if (_savedFile != null) ...[
              const SizedBox(height: 16),
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(12),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Text(
                        'Saved image',
                        style: theme.textTheme.titleSmall?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(_savedFile!.path.split(RegExp(r'[\\/]')).last),
                      const SizedBox(height: 8),
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: [
                          FilledButton.tonalIcon(
                            onPressed: () => FileService.share(_savedFile!),
                            icon: const Icon(Icons.share_outlined),
                            label: const Text('Share'),
                          ),
                          FilledButton.tonalIcon(
                            onPressed: () => FileService.open(_savedFile!),
                            icon: const Icon(Icons.open_in_new),
                            label: const Text('Open'),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ],
        ],
      ),
    );
  }
}

class _DecodedImageRow extends StatelessWidget {
  const _DecodedImageRow({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 3),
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
