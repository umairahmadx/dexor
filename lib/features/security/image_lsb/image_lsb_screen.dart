import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:image/image.dart' as img;
import 'package:path_provider/path_provider.dart';

import '../../../core/services/file_service.dart';
import '../../../core/widgets/shared_widgets.dart';

const _lsbMagic = <int>[0x4C, 0x53, 0x42, 0x31];

class ImageLsbInfo {
  const ImageLsbInfo({
    required this.width,
    required this.height,
    required this.capacityBytes,
  });

  final int width;
  final int height;
  final int capacityBytes;
}

img.Image _decodeLsbImage(Uint8List imageBytes) {
  img.Image? decoded;
  try {
    decoded = img.decodeImage(imageBytes);
  } catch (_) {
    decoded = null;
  }
  if (decoded == null || decoded.width == 0 || decoded.height == 0) {
    throw const FormatException('Unsupported or invalid image.');
  }
  return decoded;
}

/// Reports image dimensions and the maximum LSB message capacity in bytes.
ImageLsbInfo inspectImageLsb(Uint8List imageBytes) {
  final image = _decodeLsbImage(imageBytes);
  final totalBytes = (image.width * image.height * 3) ~/ 8;
  final capacity = totalBytes > 8 ? totalBytes - 8 : 0;
  return ImageLsbInfo(
    width: image.width,
    height: image.height,
    capacityBytes: capacity,
  );
}

/// Hides a UTF-8 message in the least-significant bits of RGB channels.
Uint8List encodeImageLsb(Uint8List imageBytes, String message) {
  final source = _decodeLsbImage(imageBytes);
  final messageBytes = utf8.encode(message);
  if (messageBytes.length > 1000000) {
    throw ArgumentError('Message must be at most 1000000 bytes.');
  }
  final totalBytes = (source.width * source.height * 3) ~/ 8;
  final capacity = totalBytes - 8;
  if (capacity < 0) {
    throw ArgumentError('Image is too small to hold an LSB payload header.');
  }
  if (messageBytes.length > capacity) {
    throw ArgumentError(
      'Message is too long for this image (capacity $capacity bytes).',
    );
  }
  final payload = <int>[
    ..._lsbMagic,
    (messageBytes.length >> 24) & 0xFF,
    (messageBytes.length >> 16) & 0xFF,
    (messageBytes.length >> 8) & 0xFF,
    messageBytes.length & 0xFF,
    ...messageBytes,
  ];
  final totalBits = payload.length * 8;
  final output = img.Image(
    width: source.width,
    height: source.height,
    numChannels: 4,
  );
  var bitIndex = 0;
  for (var y = 0; y < source.height; y++) {
    for (var x = 0; x < source.width; x++) {
      final pixel = source.getPixel(x, y);
      var r = pixel.r.toInt();
      var g = pixel.g.toInt();
      var b = pixel.b.toInt();
      final a = pixel.a.toInt();
      for (var channel = 0; channel < 3; channel++) {
        if (bitIndex >= totalBits) break;
        final bit = (payload[bitIndex >> 3] >> (7 - (bitIndex & 7))) & 1;
        if (channel == 0) {
          r = (r & 0xFE) | bit;
        } else if (channel == 1) {
          g = (g & 0xFE) | bit;
        } else {
          b = (b & 0xFE) | bit;
        }
        bitIndex++;
      }
      output.setPixelRgba(x, y, r, g, b, a);
    }
  }
  return Uint8List.fromList(img.encodePng(output));
}

List<int> _readLsbBytes(img.Image image, int byteCount, {int startBit = 0}) {
  final result = <int>[];
  if (byteCount <= 0) return result;
  var skip = startBit;
  var bits = 0;
  var current = 0;
  outer:
  for (var y = 0; y < image.height; y++) {
    for (var x = 0; x < image.width; x++) {
      final pixel = image.getPixel(x, y);
      final channels = <int>[pixel.r.toInt(), pixel.g.toInt(), pixel.b.toInt()];
      for (final value in channels) {
        if (skip > 0) {
          skip--;
          continue;
        }
        current = (current << 1) | (value & 1);
        bits++;
        if (bits == 8) {
          result.add(current);
          current = 0;
          bits = 0;
          if (result.length == byteCount) break outer;
        }
      }
    }
  }
  if (result.length < byteCount) {
    throw const FormatException('Image does not contain enough pixel data.');
  }
  return result;
}

/// Extracts and validates a UTF-8 message hidden in RGB LSB channels.
String extractImageLsb(Uint8List imageBytes) {
  final image = _decodeLsbImage(imageBytes);
  final header = _readLsbBytes(image, 8);
  for (var index = 0; index < 4; index++) {
    if (header[index] != _lsbMagic[index]) {
      throw const FormatException('No LSB payload found in this image.');
    }
  }
  final length =
      (header[4] << 24) | (header[5] << 16) | (header[6] << 8) | header[7];
  final capacity = (image.width * image.height * 3) ~/ 8 - 8;
  if (length < 0 || length > capacity) {
    throw const FormatException('Corrupted LSB payload length header.');
  }
  final body = _readLsbBytes(image, length, startBit: 64);
  try {
    return utf8.decode(body);
  } on FormatException {
    throw const FormatException('Embedded LSB payload is not valid UTF-8.');
  }
}

class ImageLsbScreen extends StatefulWidget {
  const ImageLsbScreen({super.key});

  @override
  State<ImageLsbScreen> createState() => _ImageLsbScreenState();
}

class _ImageLsbScreenState extends State<ImageLsbScreen> {
  final _messageController = TextEditingController(
    text: 'Meet me at the library at 7pm.',
  );
  bool _encode = true;
  File? _selectedFile;
  Uint8List? _selectedBytes;
  ImageLsbInfo? _info;
  File? _resultFile;
  int _resultSize = 0;
  String _extracted = '';
  bool _hasExtracted = false;
  bool _isProcessing = false;
  String _error = '';

  @override
  void dispose() {
    _messageController.dispose();
    super.dispose();
  }

  Future<void> _pickFile() async {
    final file = await FileService.pickImage();
    if (file == null) return;
    try {
      final bytes = await file.readAsBytes();
      final info = inspectImageLsb(bytes);
      if (!mounted) return;
      setState(() {
        _selectedFile = file;
        _selectedBytes = bytes;
        _info = info;
        _resultFile = null;
        _resultSize = 0;
        _extracted = '';
        _hasExtracted = false;
        _error = '';
      });
    } on FormatException catch (caught) {
      if (mounted) setState(() => _error = caught.message);
    } catch (error) {
      if (mounted) setState(() => _error = 'Could not read image: $error');
    }
  }

  Future<void> _run() async {
    final bytes = _selectedBytes;
    if (bytes == null) return;
    setState(() {
      _isProcessing = true;
      _error = '';
      _resultFile = null;
      _resultSize = 0;
      _extracted = '';
      _hasExtracted = false;
    });
    try {
      if (_encode) {
        final encoded = encodeImageLsb(bytes, _messageController.text);
        final directory = await getApplicationDocumentsDirectory();
        final output = File(
          '${directory.path}/lsb_stego_${DateTime.now().millisecondsSinceEpoch}.png',
        );
        await output.writeAsBytes(encoded, flush: true);
        final size = await output.length();
        if (!mounted) return;
        setState(() {
          _resultFile = output;
          _resultSize = size;
        });
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text('Saved: ${output.path}')));
      } else {
        final message = extractImageLsb(bytes);
        if (!mounted) return;
        setState(() {
          _extracted = message;
          _hasExtracted = true;
        });
      }
    } on FormatException catch (caught) {
      if (mounted) setState(() => _error = caught.message);
    } on ArgumentError catch (caught) {
      if (mounted) setState(() => _error = '${caught.message}');
    } catch (error) {
      if (mounted) setState(() => _error = 'Error: $error');
    } finally {
      if (mounted) setState(() => _isProcessing = false);
    }
  }

  String _fileName(File file) => file.path.split(RegExp(r'[\\/]')).last;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final selectedFile = _selectedFile;
    final info = _info;
    return Scaffold(
      appBar: AppBar(title: const Text('Image LSB Steganography')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text(
            'Hide a UTF-8 text message in the least-significant bits of RGB '
            'channels or extract a message from a steganographic PNG.',
            style: theme.textTheme.bodyMedium,
          ),
          const SizedBox(height: 16),
          SegmentedButton<bool>(
            segments: const [
              ButtonSegment(value: true, label: Text('Encode')),
              ButtonSegment(value: false, label: Text('Decode')),
            ],
            selected: {_encode},
            onSelectionChanged: (selection) => setState(() {
              _encode = selection.first;
              _resultFile = null;
              _resultSize = 0;
              _extracted = '';
              _hasExtracted = false;
              _error = '';
            }),
          ),
          const SizedBox(height: 12),
          OutlinedButton.icon(
            onPressed: _isProcessing ? null : _pickFile,
            icon: const Icon(Icons.image_outlined),
            label: const Text('Pick image'),
          ),
          if (selectedFile != null && info != null) ...[
            const SizedBox(height: 12),
            Card(
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text('Selected image', style: theme.textTheme.labelMedium),
                    const SizedBox(height: 4),
                    Text(_fileName(selectedFile)),
                    const SizedBox(height: 4),
                    Text(
                      '${info.width} × ${info.height} px | '
                      'Capacity: ${info.capacityBytes} bytes',
                      style: theme.textTheme.bodySmall,
                    ),
                  ],
                ),
              ),
            ),
          ],
          if (_encode) ...[
            const SizedBox(height: 12),
            TextField(
              controller: _messageController,
              minLines: 4,
              maxLines: 10,
              onChanged: (_) {
                if (_error.isNotEmpty) setState(() => _error = '');
              },
              decoration: const InputDecoration(
                labelText: 'Secret message',
                alignLabelWithHint: true,
                border: OutlineInputBorder(),
              ),
            ),
          ],
          if (_error.isNotEmpty) ...[
            const SizedBox(height: 12),
            Text(
              _error,
              style: theme.textTheme.bodySmall?.copyWith(
                color: theme.colorScheme.error,
              ),
            ),
          ],
          const SizedBox(height: 16),
          FilledButton.icon(
            onPressed: _isProcessing || _selectedBytes == null ? null : _run,
            icon: _isProcessing
                ? const SizedBox(
                    width: 16,
                    height: 16,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : Icon(_encode ? Icons.lock_outline : Icons.visibility),
            label: Text(_encode ? 'Hide Message' : 'Extract Message'),
          ),
          if (_resultFile != null) ...[
            const SizedBox(height: 16),
            Card(
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text(
                      'Steganographic PNG',
                      style: theme.textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(_fileName(_resultFile!)),
                    const SizedBox(height: 8),
                    ClipRRect(
                      borderRadius: BorderRadius.circular(8),
                      child: Image.file(
                        _resultFile!,
                        height: 150,
                        fit: BoxFit.contain,
                        errorBuilder: (_, _, _) => const SizedBox(height: 60),
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      'Output size: $_resultSize bytes',
                      style: theme.textTheme.bodySmall,
                    ),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        FilledButton.tonalIcon(
                          onPressed: () => FileService.share(_resultFile!),
                          icon: const Icon(Icons.share_outlined),
                          label: const Text('Share'),
                        ),
                        FilledButton.tonalIcon(
                          onPressed: () => FileService.open(_resultFile!),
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
          if (_hasExtracted) ...[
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
                            'Extracted message',
                            style: theme.textTheme.titleSmall?.copyWith(
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                        CopyButton(text: _extracted),
                      ],
                    ),
                    const SizedBox(height: 8),
                    SelectableText(
                      _extracted.isEmpty ? '(empty message)' : _extracted,
                    ),
                  ],
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}
