import 'dart:convert';

import 'package:flutter/material.dart';

import '../../../core/widgets/shared_widgets.dart';

/// Parameters for a named CRC-8 or CRC-16 algorithm.
class CrcAlgorithm {
  const CrcAlgorithm({
    required this.id,
    required this.name,
    required this.width,
    required this.poly,
    required this.init,
    required this.reflectInput,
    required this.reflectOutput,
    required this.xorOut,
  });

  final String id;
  final String name;
  final int width;
  final int poly;
  final int init;
  final bool reflectInput;
  final bool reflectOutput;
  final int xorOut;
}

const List<CrcAlgorithm> crcAlgorithms = [
  CrcAlgorithm(
    id: 'crc8',
    name: 'CRC-8',
    width: 8,
    poly: 0x07,
    init: 0x00,
    reflectInput: false,
    reflectOutput: false,
    xorOut: 0x00,
  ),
  CrcAlgorithm(
    id: 'crc8-maxim',
    name: 'CRC-8/MAXIM',
    width: 8,
    poly: 0x31,
    init: 0x00,
    reflectInput: true,
    reflectOutput: true,
    xorOut: 0x00,
  ),
  CrcAlgorithm(
    id: 'crc8-rohc',
    name: 'CRC-8/ROHC',
    width: 8,
    poly: 0x07,
    init: 0xFF,
    reflectInput: true,
    reflectOutput: true,
    xorOut: 0x00,
  ),
  CrcAlgorithm(
    id: 'crc16-ccitt-false',
    name: 'CRC-16/CCITT-FALSE',
    width: 16,
    poly: 0x1021,
    init: 0xFFFF,
    reflectInput: false,
    reflectOutput: false,
    xorOut: 0x0000,
  ),
  CrcAlgorithm(
    id: 'crc16-xmodem',
    name: 'CRC-16/XMODEM',
    width: 16,
    poly: 0x1021,
    init: 0x0000,
    reflectInput: false,
    reflectOutput: false,
    xorOut: 0x0000,
  ),
  CrcAlgorithm(
    id: 'crc16-kermit',
    name: 'CRC-16/KERMIT',
    width: 16,
    poly: 0x1021,
    init: 0x0000,
    reflectInput: true,
    reflectOutput: true,
    xorOut: 0x0000,
  ),
  CrcAlgorithm(
    id: 'crc16-modbus',
    name: 'CRC-16/MODBUS',
    width: 16,
    poly: 0x8005,
    init: 0xFFFF,
    reflectInput: true,
    reflectOutput: true,
    xorOut: 0x0000,
  ),
  CrcAlgorithm(
    id: 'crc16-x25',
    name: 'CRC-16/X-25',
    width: 16,
    poly: 0x1021,
    init: 0xFFFF,
    reflectInput: true,
    reflectOutput: true,
    xorOut: 0xFFFF,
  ),
];

CrcAlgorithm crcAlgorithmById(String id) {
  for (final algorithm in crcAlgorithms) {
    if (algorithm.id == id) return algorithm;
  }
  throw ArgumentError('Unknown CRC algorithm: $id');
}

int _reflectBits(int value, int width) {
  var result = 0;
  var source = value;
  for (var index = 0; index < width; index++) {
    result = (result << 1) | (source & 1);
    source >>= 1;
  }
  return result;
}

/// Computes the CRC checksum of [data] using [algorithm].
int computeCrc(List<int> data, CrcAlgorithm algorithm) {
  final mask = (1 << algorithm.width) - 1;
  final topBit = 1 << (algorithm.width - 1);
  var crc = algorithm.init;
  for (final byte in data) {
    if (byte < 0 || byte > 255) {
      throw ArgumentError('CRC input bytes must be between 0 and 255.');
    }
    var current = byte;
    if (algorithm.reflectInput) current = _reflectBits(current, 8);
    crc ^= current << (algorithm.width - 8);
    for (var bit = 0; bit < 8; bit++) {
      if ((crc & topBit) != 0) {
        crc = ((crc << 1) ^ algorithm.poly) & mask;
      } else {
        crc = (crc << 1) & mask;
      }
    }
  }
  if (algorithm.reflectOutput) crc = _reflectBits(crc, algorithm.width);
  return (crc ^ algorithm.xorOut) & mask;
}

/// Formats a CRC value as zero-padded uppercase hexadecimal.
String formatCrcValue(int value, CrcAlgorithm algorithm) {
  final digits = algorithm.width ~/ 4;
  return '0x${value.toRadixString(16).padLeft(digits, '0').toUpperCase()}';
}

List<int> _parseHexBytes(String input) {
  final cleaned = input
      .replaceAll(RegExp('0x', caseSensitive: false), '')
      .replaceAll(RegExp(r'[\s,:-]+'), '');
  if (cleaned.isEmpty) {
    throw const FormatException('Hex byte input is required.');
  }
  if (cleaned.length.isOdd || !RegExp(r'^[0-9A-Fa-f]+$').hasMatch(cleaned)) {
    throw const FormatException(
      'Hex input must contain complete hexadecimal byte pairs.',
    );
  }
  return <int>[
    for (var index = 0; index < cleaned.length; index += 2)
      int.parse(cleaned.substring(index, index + 2), radix: 16),
  ];
}

class CrcCalculatorScreen extends StatefulWidget {
  const CrcCalculatorScreen({super.key});

  @override
  State<CrcCalculatorScreen> createState() => _CrcCalculatorScreenState();
}

class _CrcCalculatorScreenState extends State<CrcCalculatorScreen> {
  final _controller = TextEditingController(text: '123456789');
  String _algorithmId = 'crc16-ccitt-false';
  bool _hexInput = false;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final algorithm = crcAlgorithmById(_algorithmId);
    var output = '';
    var details = '';
    var error = '';
    try {
      final bytes = _hexInput
          ? _parseHexBytes(_controller.text)
          : utf8.encode(_controller.text);
      final value = computeCrc(bytes, algorithm);
      output = formatCrcValue(value, algorithm);
      details =
          '${algorithm.name} (${algorithm.width}-bit)\n'
          '${bytes.length} byte(s) processed';
    } on FormatException catch (caught) {
      error = caught.message;
    } on ArgumentError catch (caught) {
      error = '${caught.message}';
    }
    return Scaffold(
      appBar: AppBar(title: const Text('CRC-8 & CRC-16 Calculator')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text(
            'Compute CRC-8 and CRC-16 checksums for UTF-8 text or hex bytes '
            'using common polynomial variants.',
            style: theme.textTheme.bodyMedium,
          ),
          const SizedBox(height: 16),
          DropdownButtonFormField<String>(
            isExpanded: true,
            initialValue: _algorithmId,
            decoration: const InputDecoration(
              labelText: 'Algorithm',
              border: OutlineInputBorder(),
            ),
            items: [
              for (final entry in crcAlgorithms)
                DropdownMenuItem(value: entry.id, child: Text(entry.name)),
            ],
            onChanged: (value) =>
                setState(() => _algorithmId = value ?? 'crc16-ccitt-false'),
          ),
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            title: const Text('Input is hex bytes'),
            value: _hexInput,
            onChanged: (value) => setState(() => _hexInput = value),
          ),
          const SizedBox(height: 8),
          TextField(
            controller: _controller,
            minLines: 3,
            maxLines: 8,
            onChanged: (_) => setState(() {}),
            style: const TextStyle(fontFamily: 'monospace', fontSize: 12),
            decoration: InputDecoration(
              labelText: 'Data to checksum',
              alignLabelWithHint: true,
              border: const OutlineInputBorder(),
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
                          'CRC result',
                          style: theme.textTheme.titleSmall?.copyWith(
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                      CopyButton(text: output),
                    ],
                  ),
                  const SizedBox(height: 8),
                  SelectableText(
                    output,
                    style: const TextStyle(
                      fontFamily: 'monospace',
                      fontSize: 18,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  if (details.isNotEmpty) ...[
                    const SizedBox(height: 8),
                    Text(details, style: theme.textTheme.bodySmall),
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
