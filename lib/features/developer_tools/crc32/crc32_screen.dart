import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter/material.dart';

import '../../../core/widgets/shared_widgets.dart';

final List<int> _crc32Table = List<int>.generate(256, (index) {
  var value = index;
  for (var bit = 0; bit < 8; bit++) {
    value = (value & 1) != 0 ? 0xEDB88320 ^ (value >> 1) : value >> 1;
  }
  return value;
});

/// Computes the standard IEEE 802.3 CRC-32 checksum of [bytes].
int crc32(List<int> bytes) {
  var crc = 0xFFFFFFFF;
  for (final byte in bytes) {
    crc = _crc32Table[(crc ^ byte) & 0xFF] ^ (crc >> 8);
  }
  return (crc ^ 0xFFFFFFFF) & 0xFFFFFFFF;
}

String crc32Hex(int value) =>
    (value & 0xFFFFFFFF).toRadixString(16).padLeft(8, '0').toUpperCase();

List<int> _parseHexBytes(String input) {
  final cleaned = input.replaceAll(RegExp(r'\s+'), '');
  if (cleaned.isEmpty) return const [];
  if (cleaned.length.isOdd || !RegExp(r'^[0-9a-fA-F]+$').hasMatch(cleaned)) {
    throw const FormatException(
      'Hex input must contain an even number of hexadecimal characters.',
    );
  }
  return [
    for (var index = 0; index < cleaned.length; index += 2)
      int.parse(cleaned.substring(index, index + 2), radix: 16),
  ];
}

class Crc32Screen extends StatefulWidget {
  const Crc32Screen({super.key});

  @override
  State<Crc32Screen> createState() => _Crc32ScreenState();
}

class _Crc32ScreenState extends State<Crc32Screen> {
  final _inputController = TextEditingController();
  String _inputFormat = 'text';
  int? _checksum;
  int _byteCount = 0;
  String _error = '';

  @override
  void dispose() {
    _inputController.dispose();
    super.dispose();
  }

  void _recompute() {
    final input = _inputController.text;
    if (input.isEmpty) {
      _checksum = null;
      _byteCount = 0;
      _error = '';
      return;
    }
    try {
      final Uint8List bytes = _inputFormat == 'hex'
          ? Uint8List.fromList(_parseHexBytes(input))
          : Uint8List.fromList(utf8.encode(input));
      _checksum = crc32(bytes);
      _byteCount = bytes.length;
      _error = '';
    } on FormatException catch (error) {
      _checksum = null;
      _byteCount = 0;
      _error = error.message;
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final checksum = _checksum;
    final report = checksum == null
        ? ''
        : 'CRC32: ${crc32Hex(checksum)}\nDecimal: $checksum\nBytes: $_byteCount';
    return Scaffold(
      appBar: AppBar(
        title: const Text('CRC32 Calculator'),
        actions: [
          if (report.isNotEmpty) CopyButton(text: report, label: 'Result'),
        ],
      ),
      body: Column(
        children: [
          Expanded(
            child: ListView(
              padding: const EdgeInsets.all(16),
              children: [
                Text(
                  'Compute the standard IEEE 802.3 CRC-32 checksum for UTF-8 '
                  'text or hexadecimal byte data.',
                  style: theme.textTheme.bodyMedium,
                ),
                const SizedBox(height: 16),
                DropdownButtonFormField<String>(
                  initialValue: _inputFormat,
                  isExpanded: true,
                  decoration: const InputDecoration(
                    labelText: 'Input format',
                    border: OutlineInputBorder(),
                  ),
                  items: const [
                    DropdownMenuItem(value: 'text', child: Text('UTF-8 text')),
                    DropdownMenuItem(value: 'hex', child: Text('Hex bytes')),
                  ],
                  onChanged: (value) => setState(() {
                    _inputFormat = value ?? 'text';
                    _inputController.clear();
                    _recompute();
                  }),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: _inputController,
                  minLines: 4,
                  maxLines: 8,
                  style: const TextStyle(fontFamily: 'monospace'),
                  onChanged: (_) => setState(_recompute),
                  decoration: InputDecoration(
                    labelText: 'Input',
                    hintText: _inputFormat == 'hex'
                        ? '00 01 02 FF'
                        : 'Enter text to checksum...',
                    alignLabelWithHint: true,
                    border: const OutlineInputBorder(),
                  ),
                ),
                if (_error.isNotEmpty) ...[
                  const SizedBox(height: 12),
                  Text(
                    _error,
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: Colors.red,
                    ),
                  ),
                ],
                if (checksum != null) ...[
                  const SizedBox(height: 16),
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(12),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Text(
                            'CRC32 result',
                            style: theme.textTheme.titleSmall?.copyWith(
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          const SizedBox(height: 8),
                          _CrcRow(
                            label: 'CRC32 (hex)',
                            value: crc32Hex(checksum),
                          ),
                          _CrcRow(label: 'Decimal', value: '$checksum'),
                          _CrcRow(label: 'Bytes', value: '$_byteCount'),
                          _CrcRow(
                            label: 'Little-endian',
                            value: _littleEndianHex(checksum),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),
          ToolStatusBar(
            info: [
              checksum == null ? 'Ready' : crc32Hex(checksum),
              if (checksum != null) '$_byteCount bytes',
              _inputFormat == 'hex' ? 'Hex' : 'UTF-8',
            ],
          ),
        ],
      ),
    );
  }
}

String _littleEndianHex(int value) {
  final bytes = [
    value & 0xFF,
    (value >> 8) & 0xFF,
    (value >> 16) & 0xFF,
    (value >> 24) & 0xFF,
  ];
  return bytes
      .map((byte) => byte.toRadixString(16).padLeft(2, '0').toUpperCase())
      .join(' ');
}

class _CrcRow extends StatelessWidget {
  const _CrcRow({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 3),
      child: Row(
        children: [
          Expanded(
            child: Text(
              label,
              style: theme.textTheme.bodySmall?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
          ),
          SelectableText(value, style: theme.textTheme.bodyMedium),
        ],
      ),
    );
  }
}
