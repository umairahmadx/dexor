import 'dart:typed_data';

import 'package:flutter/material.dart';

import '../../../core/widgets/shared_widgets.dart';

class Ieee754Result {
  const Ieee754Result({
    required this.value,
    required this.hex,
    required this.binary,
    required this.signBit,
    required this.exponentBits,
    required this.mantissaBits,
  });

  final double value;
  final String hex;
  final String binary;
  final String signBit;
  final String exponentBits;
  final String mantissaBits;
}

/// Encodes a decimal value as IEEE 754 single- or double-precision bits.
Ieee754Result ieee754Encode(double value, {bool doublePrecision = false}) {
  final byteCount = doublePrecision ? 8 : 4;
  final data = ByteData(byteCount);
  if (doublePrecision) {
    data.setFloat64(0, value, Endian.big);
  } else {
    data.setFloat32(0, value, Endian.big);
  }
  final bytes = data.buffer.asUint8List();
  final hex = bytes
      .map((byte) => byte.toRadixString(16).padLeft(2, '0'))
      .join()
      .toUpperCase();
  final binary = bytes
      .map((byte) => byte.toRadixString(2).padLeft(8, '0'))
      .join();
  final exponentLength = doublePrecision ? 11 : 8;
  return Ieee754Result(
    value: value,
    hex: hex,
    binary: binary,
    signBit: binary.substring(0, 1),
    exponentBits: binary.substring(1, 1 + exponentLength),
    mantissaBits: binary.substring(1 + exponentLength),
  );
}

Uint8List _bytesFromHex(String input, int byteCount) {
  var cleaned = input.trim().replaceAll(RegExp(r'\s+'), '').replaceAll('_', '');
  if (cleaned.toLowerCase().startsWith('0x')) {
    cleaned = cleaned.substring(2);
  }
  if (cleaned.length != byteCount * 2 ||
      !RegExp(r'^[0-9a-fA-F]+$').hasMatch(cleaned)) {
    throw FormatException('Enter exactly ${byteCount * 2} hexadecimal digits.');
  }
  final bytes = Uint8List(byteCount);
  for (var index = 0; index < byteCount; index++) {
    bytes[index] = int.parse(
      cleaned.substring(index * 2, index * 2 + 2),
      radix: 16,
    );
  }
  return bytes;
}

Uint8List _bytesFromBinary(String input, int byteCount) {
  final cleaned = input
      .trim()
      .replaceAll(RegExp(r'\s+'), '')
      .replaceAll('_', '');
  if (cleaned.length != byteCount * 8 ||
      !RegExp(r'^[01]+$').hasMatch(cleaned)) {
    throw FormatException('Enter exactly ${byteCount * 8} binary digits.');
  }
  final bytes = Uint8List(byteCount);
  for (var index = 0; index < byteCount; index++) {
    bytes[index] = int.parse(
      cleaned.substring(index * 8, index * 8 + 8),
      radix: 2,
    );
  }
  return bytes;
}

double _decodeBytes(Uint8List bytes, bool doublePrecision) {
  final view = ByteData.sublistView(bytes);
  return doublePrecision
      ? view.getFloat64(0, Endian.big)
      : view.getFloat32(0, Endian.big);
}

/// Decodes IEEE 754 hexadecimal representation back to a decimal value.
double ieee754DecodeHex(String input, {bool doublePrecision = false}) {
  final byteCount = doublePrecision ? 8 : 4;
  return _decodeBytes(_bytesFromHex(input, byteCount), doublePrecision);
}

/// Decodes IEEE 754 binary representation back to a decimal value.
double ieee754DecodeBinary(String input, {bool doublePrecision = false}) {
  final byteCount = doublePrecision ? 8 : 4;
  return _decodeBytes(_bytesFromBinary(input, byteCount), doublePrecision);
}

class Ieee754Screen extends StatefulWidget {
  const Ieee754Screen({super.key});

  @override
  State<Ieee754Screen> createState() => _Ieee754ScreenState();
}

class _Ieee754ScreenState extends State<Ieee754Screen> {
  final _inputController = TextEditingController(text: '1.5');
  bool _doublePrecision = false;
  String _mode = 'decimal';

  @override
  void dispose() {
    _inputController.dispose();
    super.dispose();
  }

  void _setExample() {
    if (_mode == 'decimal') {
      _inputController.text = '1.5';
    } else if (_mode == 'hex') {
      _inputController.text = _doublePrecision
          ? '3FF8000000000000'
          : '3FC00000';
    } else {
      _inputController.text = _doublePrecision
          ? '0011111111111000000000000000000000000000000000000000000000000000'
          : '00111111110000000000000000000000';
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    Ieee754Result? encoded;
    double? decoded;
    var error = '';
    if (_mode == 'decimal') {
      final parsed = double.tryParse(_inputController.text.trim());
      if (parsed == null) {
        error = 'Enter a decimal number.';
      } else {
        encoded = ieee754Encode(parsed, doublePrecision: _doublePrecision);
      }
    } else {
      try {
        decoded = _mode == 'hex'
            ? ieee754DecodeHex(
                _inputController.text,
                doublePrecision: _doublePrecision,
              )
            : ieee754DecodeBinary(
                _inputController.text,
                doublePrecision: _doublePrecision,
              );
      } on FormatException catch (exception) {
        error = exception.message;
      }
    }
    final rows = <List<String>>[];
    if (encoded != null) {
      rows.addAll([
        ['Hex', encoded.hex],
        ['Binary', encoded.binary],
        ['Sign bit', encoded.signBit],
        ['Exponent', encoded.exponentBits],
        ['Mantissa', encoded.mantissaBits],
      ]);
    } else if (decoded != null) {
      rows.add(['Decimal', decoded.toString()]);
    }
    final copyText = rows.map((row) => '${row[0]}: ${row[1]}').join('\n');
    return Scaffold(
      appBar: AppBar(title: const Text('IEEE 754 Converter')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text(
            'Convert decimal numbers to IEEE 754 single/double precision hex '
            'and binary representations and decode them back.',
            style: theme.textTheme.bodyMedium,
          ),
          const SizedBox(height: 16),
          DropdownButtonFormField<bool>(
            isExpanded: true,
            initialValue: _doublePrecision,
            decoration: const InputDecoration(
              labelText: 'Precision',
              border: OutlineInputBorder(),
            ),
            items: const [
              DropdownMenuItem(value: false, child: Text('Single (32-bit)')),
              DropdownMenuItem(value: true, child: Text('Double (64-bit)')),
            ],
            onChanged: (value) {
              setState(() {
                _doublePrecision = value ?? false;
                _setExample();
              });
            },
          ),
          const SizedBox(height: 12),
          DropdownButtonFormField<String>(
            isExpanded: true,
            initialValue: _mode,
            decoration: const InputDecoration(
              labelText: 'Mode',
              border: OutlineInputBorder(),
            ),
            items: const [
              DropdownMenuItem(
                value: 'decimal',
                child: Text('Decimal → IEEE 754'),
              ),
              DropdownMenuItem(value: 'hex', child: Text('Hex → Decimal')),
              DropdownMenuItem(
                value: 'binary',
                child: Text('Binary → Decimal'),
              ),
            ],
            onChanged: (value) {
              setState(() {
                _mode = value ?? 'decimal';
                _setExample();
              });
            },
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _inputController,
            onChanged: (_) => setState(() {}),
            decoration: InputDecoration(
              labelText: 'Input',
              helperText: switch (_mode) {
                'decimal' => 'Decimal number, e.g. 1.5 or -0.25.',
                'hex' => '8 or 16 hex digits, e.g. 3FC00000.',
                _ => '32 or 64 binary digits.',
              },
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
                          'Result',
                          style: theme.textTheme.titleSmall?.copyWith(
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                      CopyButton(text: copyText),
                    ],
                  ),
                  const SizedBox(height: 8),
                  if (rows.isEmpty)
                    Text('—', style: theme.textTheme.bodyMedium)
                  else
                    for (final row in rows)
                      Padding(
                        padding: const EdgeInsets.symmetric(vertical: 4),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(row[0], style: theme.textTheme.labelMedium),
                            SelectableText(
                              row[1],
                              style: theme.textTheme.bodyMedium?.copyWith(
                                fontFamily: 'monospace',
                              ),
                            ),
                          ],
                        ),
                      ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),
          ToolStatusBar(
            info: [
              _doublePrecision ? '64-bit double' : '32-bit float',
              _mode == 'decimal' ? 'Encode' : 'Decode',
            ],
          ),
        ],
      ),
    );
  }
}
