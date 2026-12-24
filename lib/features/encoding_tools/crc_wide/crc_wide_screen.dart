import 'dart:convert';

import 'package:flutter/material.dart';

import '../../../core/widgets/shared_widgets.dart';

const int crcWideMaxInputBytes = 100000;

enum CrcWideAlgorithm { crc32c, crc64Xz, crc64Ecma }

extension CrcWideAlgorithmLabel on CrcWideAlgorithm {
  String get label => switch (this) {
    CrcWideAlgorithm.crc32c => 'CRC-32C (Castagnoli)',
    CrcWideAlgorithm.crc64Xz => 'CRC-64/XZ',
    CrcWideAlgorithm.crc64Ecma => 'CRC-64/ECMA-182',
  };

  int get width => this == CrcWideAlgorithm.crc32c ? 32 : 64;

  String get checkValue => switch (this) {
    CrcWideAlgorithm.crc32c => 'e3069283',
    CrcWideAlgorithm.crc64Xz => '995dc9bbdf1939fa',
    CrcWideAlgorithm.crc64Ecma => '6c40df5f0b497347',
  };
}

void _validateCrcBytes(List<int> bytes) {
  if (bytes.length > crcWideMaxInputBytes) {
    throw ArgumentError(
      'CRC input must be at most $crcWideMaxInputBytes bytes.',
    );
  }
  for (final byte in bytes) {
    if (byte < 0 || byte > 255) {
      throw ArgumentError('CRC input bytes must be between 0 and 255.');
    }
  }
}

final List<int> _crc32cTable = List<int>.generate(256, (index) {
  var crc = index;
  for (var bit = 0; bit < 8; bit++) {
    if ((crc & 1) != 0) {
      crc = (crc >> 1) ^ 0x82F63B78;
    } else {
      crc >>= 1;
    }
  }
  return crc & 0xFFFFFFFF;
});

final BigInt _crc64Mask = (BigInt.one << 64) - BigInt.one;
final BigInt _crc64TopBit = BigInt.one << 63;
final BigInt _crc64XzPoly = BigInt.parse('C96C5795D7870F42', radix: 16);
final BigInt _crc64EcmaPoly = BigInt.parse('42F0E1EBA9EA3693', radix: 16);

final List<BigInt> _crc64XzTable = List<BigInt>.generate(256, (index) {
  var crc = BigInt.from(index);
  for (var bit = 0; bit < 8; bit++) {
    if ((crc & BigInt.one) != BigInt.zero) {
      crc = (crc >> 1) ^ _crc64XzPoly;
    } else {
      crc >>= 1;
    }
  }
  return crc & _crc64Mask;
});

final List<BigInt> _crc64EcmaTable = List<BigInt>.generate(256, (index) {
  var crc = BigInt.from(index) << 56;
  for (var bit = 0; bit < 8; bit++) {
    if ((crc & _crc64TopBit) != BigInt.zero) {
      crc = ((crc << 1) ^ _crc64EcmaPoly) & _crc64Mask;
    } else {
      crc = (crc << 1) & _crc64Mask;
    }
  }
  return crc;
});

int _crc32cValue(List<int> bytes) {
  var crc = 0xFFFFFFFF;
  for (final byte in bytes) {
    crc = _crc32cTable[(crc ^ byte) & 0xFF] ^ (crc >> 8);
  }
  return (crc ^ 0xFFFFFFFF) & 0xFFFFFFFF;
}

BigInt _crc64XzValue(List<int> bytes) {
  var crc = _crc64Mask;
  for (final byte in bytes) {
    final index = (crc & BigInt.from(0xFF)).toInt() ^ byte;
    crc = _crc64XzTable[index] ^ ((crc >> 8) & _crc64Mask);
  }
  return crc ^ _crc64Mask;
}

BigInt _crc64EcmaValue(List<int> bytes) {
  var crc = BigInt.zero;
  for (final byte in bytes) {
    final index = (crc >> 56).toInt() ^ byte;
    crc = ((crc << 8) & _crc64Mask) ^ _crc64EcmaTable[index];
  }
  return crc;
}

String crc32cHex(List<int> bytes) {
  _validateCrcBytes(bytes);
  return _crc32cValue(bytes).toRadixString(16).padLeft(8, '0');
}

String crc64XzHex(List<int> bytes) {
  _validateCrcBytes(bytes);
  return _crc64XzValue(bytes).toRadixString(16).padLeft(16, '0');
}

String crc64EcmaHex(List<int> bytes) {
  _validateCrcBytes(bytes);
  return _crc64EcmaValue(bytes).toRadixString(16).padLeft(16, '0');
}

String computeCrcHex(List<int> bytes, CrcWideAlgorithm algorithm) {
  _validateCrcBytes(bytes);
  return switch (algorithm) {
    CrcWideAlgorithm.crc32c => crc32cHex(bytes),
    CrcWideAlgorithm.crc64Xz => crc64XzHex(bytes),
    CrcWideAlgorithm.crc64Ecma => crc64EcmaHex(bytes),
  };
}

class CrcWideScreen extends StatefulWidget {
  const CrcWideScreen({super.key});

  @override
  State<CrcWideScreen> createState() => _CrcWideScreenState();
}

class _CrcWideScreenState extends State<CrcWideScreen> {
  final _controller = TextEditingController(text: '123456789');
  CrcWideAlgorithm _algorithm = CrcWideAlgorithm.crc32c;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    var output = '';
    var details = '';
    var error = '';
    try {
      final bytes = utf8.encode(_controller.text);
      output = computeCrcHex(bytes, _algorithm);
      details =
          '${_algorithm.label} · ${bytes.length} byte(s) · '
          '${_algorithm.width}-bit checksum';
    } on ArgumentError catch (caught) {
      error = '${caught.message}';
    }
    final report = '$output\n$details';
    return Scaffold(
      appBar: AppBar(title: const Text('CRC-32C & CRC-64 Calculator')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text(
            'Compute CRC-32C (Castagnoli), CRC-64/XZ, or CRC-64/ECMA-182 '
            'checksums over UTF-8 text.',
            style: theme.textTheme.bodyMedium,
          ),
          const SizedBox(height: 16),
          DropdownButtonFormField<CrcWideAlgorithm>(
            initialValue: _algorithm,
            isExpanded: true,
            decoration: const InputDecoration(
              labelText: 'Algorithm',
              border: OutlineInputBorder(),
            ),
            items: [
              for (final algorithm in CrcWideAlgorithm.values)
                DropdownMenuItem(
                  value: algorithm,
                  child: Text(algorithm.label),
                ),
            ],
            onChanged: (value) {
              if (value != null) setState(() => _algorithm = value);
            },
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _controller,
            minLines: 6,
            maxLines: 14,
            onChanged: (_) => setState(() {}),
            style: const TextStyle(fontFamily: 'monospace'),
            decoration: const InputDecoration(
              labelText: 'Input text',
              helperText:
                  'Hashed as UTF-8 bytes. Try 123456789 for check values.',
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
                          'Checksum',
                          style: theme.textTheme.titleSmall?.copyWith(
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                      CopyButton(text: report),
                    ],
                  ),
                  const SizedBox(height: 8),
                  SelectableText(
                    output,
                    style: const TextStyle(
                      fontFamily: 'monospace',
                      fontSize: 16,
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
