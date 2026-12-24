import 'dart:convert';

import 'package:flutter/material.dart';

import '../../../core/widgets/shared_widgets.dart';

const _bech32Charset = 'qpzry9x8gf2tvdw0s3jn54khce6mua7l';
const _bech32Generators = <int>[
  0x3b6a57b2,
  0x26508e6d,
  0x1ea119fa,
  0x3d4233dd,
  0x2a1462b3,
];
const _bech32Const = 1;
const _bech32mConst = 0x2bc830a3;

class Bech32Decoded {
  const Bech32Decoded({
    required this.hrp,
    required this.words,
    required this.bytes,
    required this.variant,
  });

  final String hrp;
  final List<int> words;
  final List<int> bytes;
  final String variant;

  bool get isBech32m => variant == 'bech32m';
}

int _bech32Polymod(List<int> values) {
  var checksum = 1;
  for (final value in values) {
    final top = checksum >> 25;
    checksum = ((checksum & 0x1ffffff) << 5) ^ value;
    for (var index = 0; index < 5; index++) {
      if (((top >> index) & 1) == 1) {
        checksum ^= _bech32Generators[index];
      }
    }
  }
  return checksum;
}

List<int> _bech32HrpExpand(String hrp) {
  final expanded = <int>[];
  for (final unit in hrp.codeUnits) {
    expanded.add(unit >> 5);
  }
  expanded.add(0);
  for (final unit in hrp.codeUnits) {
    expanded.add(unit & 31);
  }
  return expanded;
}

List<int> _bech32CreateChecksum(String hrp, List<int> words, int constant) {
  final values = <int>[..._bech32HrpExpand(hrp), ...words, 0, 0, 0, 0, 0, 0];
  final polymod = _bech32Polymod(values) ^ constant;
  return <int>[
    for (var index = 0; index < 6; index++) (polymod >> (5 * (5 - index))) & 31,
  ];
}

String _normalizeBech32Hrp(String hrp) {
  final normalized = hrp.trim().toLowerCase();
  if (normalized.isEmpty || normalized.length > 83) {
    throw ArgumentError(
      'Human-readable part must be between 1 and 83 characters.',
    );
  }
  for (final unit in normalized.codeUnits) {
    if (unit < 33 || unit > 126) {
      throw ArgumentError(
        'Human-readable part must contain printable ASCII characters.',
      );
    }
  }
  return normalized;
}

/// Converts 8-bit bytes into 5-bit Bech32 data words with padding.
List<int> bech32BytesToWords(List<int> bytes) {
  var accumulator = 0;
  var bits = 0;
  final words = <int>[];
  for (final byte in bytes) {
    if (byte < 0 || byte > 255) {
      throw ArgumentError('Bytes must be between 0 and 255.');
    }
    accumulator = (accumulator << 8) | byte;
    bits += 8;
    while (bits >= 5) {
      bits -= 5;
      words.add((accumulator >> bits) & 31);
    }
  }
  if (bits > 0) {
    words.add((accumulator << (5 - bits)) & 31);
  }
  return words;
}

/// Converts 5-bit Bech32 data words into bytes, rejecting invalid padding.
List<int> bech32WordsToBytes(List<int> words) {
  var accumulator = 0;
  var bits = 0;
  final bytes = <int>[];
  for (final word in words) {
    if (word < 0 || word > 31) {
      throw ArgumentError('Bech32 data words must be between 0 and 31.');
    }
    accumulator = (accumulator << 5) | word;
    bits += 5;
    while (bits >= 8) {
      bits -= 8;
      bytes.add((accumulator >> bits) & 255);
    }
  }
  if (bits >= 5) {
    throw const FormatException('Invalid Bech32 data padding.');
  }
  if (bits > 0 && ((accumulator << (8 - bits)) & 255) != 0) {
    throw const FormatException('Invalid Bech32 data padding.');
  }
  return bytes;
}

/// Encodes 5-bit data words with a Bech32 or Bech32m checksum.
String bech32EncodeWords(String hrp, List<int> words, {bool bech32m = false}) {
  final normalizedHrp = _normalizeBech32Hrp(hrp);
  for (final word in words) {
    if (word < 0 || word > 31) {
      throw ArgumentError('Bech32 data words must be between 0 and 31.');
    }
  }
  final checksum = _bech32CreateChecksum(
    normalizedHrp,
    words,
    bech32m ? _bech32mConst : _bech32Const,
  );
  final payload = [...words, ...checksum];
  final buffer = StringBuffer(normalizedHrp)..write('1');
  for (final word in payload) {
    buffer.write(_bech32Charset[word]);
  }
  final result = buffer.toString();
  if (result.length > 90) {
    throw ArgumentError('Bech32 string must be at most 90 characters.');
  }
  return result;
}

/// Encodes arbitrary bytes as a Bech32 or Bech32m string.
String bech32Encode(String hrp, List<int> data, {bool bech32m = false}) {
  return bech32EncodeWords(hrp, bech32BytesToWords(data), bech32m: bech32m);
}

/// Decodes and validates a Bech32 or Bech32m string.
Bech32Decoded bech32Decode(String input) {
  final trimmed = input.trim();
  if (trimmed.length < 8 || trimmed.length > 90) {
    throw const FormatException(
      'Bech32 string must be between 8 and 90 characters.',
    );
  }
  final lower = trimmed.toLowerCase();
  final upper = trimmed.toUpperCase();
  if (trimmed != lower && trimmed != upper) {
    throw const FormatException(
      'Bech32 string must not mix uppercase and lowercase characters.',
    );
  }
  final normalized = lower;
  final separator = normalized.lastIndexOf('1');
  if (separator <= 0 || separator + 7 > normalized.length) {
    throw const FormatException('Invalid Bech32 separator position.');
  }
  final hrp = normalized.substring(0, separator);
  if (hrp.length > 83) {
    throw const FormatException('Bech32 HRP is too long.');
  }
  for (final unit in hrp.codeUnits) {
    if (unit < 33 || unit > 126) {
      throw const FormatException('Bech32 HRP contains invalid characters.');
    }
  }
  final data = <int>[];
  for (final char in normalized.substring(separator + 1).split('')) {
    final value = _bech32Charset.indexOf(char);
    if (value < 0) {
      throw FormatException('Invalid Bech32 character "$char".');
    }
    data.add(value);
  }
  final checksumValue = _bech32Polymod([..._bech32HrpExpand(hrp), ...data]);
  final String variant;
  if (checksumValue == _bech32Const) {
    variant = 'bech32';
  } else if (checksumValue == _bech32mConst) {
    variant = 'bech32m';
  } else {
    throw const FormatException('Invalid Bech32 checksum.');
  }
  final words = data.sublist(0, data.length - 6);
  return Bech32Decoded(
    hrp: hrp,
    words: List<int>.unmodifiable(words),
    bytes: List<int>.unmodifiable(bech32WordsToBytes(words)),
    variant: variant,
  );
}

List<int> _parseBech32Hex(String input) {
  final cleaned = input.replaceAll(RegExp(r'\s+'), '');
  if (cleaned.isEmpty) return const [];
  if (cleaned.length.isOdd) {
    throw const FormatException(
      'Hex payload must have an even number of digits.',
    );
  }
  if (!RegExp(r'^[0-9A-Fa-f]+$').hasMatch(cleaned)) {
    throw const FormatException('Hex payload contains invalid characters.');
  }
  return <int>[
    for (var index = 0; index < cleaned.length; index += 2)
      int.parse(cleaned.substring(index, index + 2), radix: 16),
  ];
}

String _formatBech32Bytes(List<int> bytes) => bytes
    .map((byte) => byte.toRadixString(16).padLeft(2, '0').toUpperCase())
    .join(' ');

class Bech32Screen extends StatefulWidget {
  const Bech32Screen({super.key});

  @override
  State<Bech32Screen> createState() => _Bech32ScreenState();
}

class _Bech32ScreenState extends State<Bech32Screen> {
  final _hrpController = TextEditingController(text: 'example');
  final _payloadController = TextEditingController(text: '48656c6c6f');
  late final TextEditingController _decodeController;
  String _variant = 'bech32m';
  bool _encode = true;

  @override
  void initState() {
    super.initState();
    _decodeController = TextEditingController(
      text: bech32Encode('example', const [
        0x48,
        0x65,
        0x6c,
        0x6c,
        0x6f,
      ], bech32m: true),
    );
  }

  @override
  void dispose() {
    _hrpController.dispose();
    _payloadController.dispose();
    _decodeController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    var output = '';
    var details = '';
    var preview = '';
    var error = '';
    if (_encode) {
      try {
        final bytes = _parseBech32Hex(_payloadController.text);
        output = bech32Encode(
          _hrpController.text,
          bytes,
          bech32m: _variant == 'bech32m',
        );
        details =
            '${output.length} character(s) | '
            '${_variant == 'bech32m' ? 'Bech32m' : 'Bech32'} | '
            '${bytes.length} byte(s)';
      } on FormatException catch (caught) {
        error = caught.message;
      } on ArgumentError catch (caught) {
        error = '${caught.message}';
      }
    } else {
      try {
        final decoded = bech32Decode(_decodeController.text);
        output = _formatBech32Bytes(decoded.bytes);
        details =
            'HRP: ${decoded.hrp} | Variant: ${decoded.variant} | '
            '${decoded.bytes.length} byte(s)';
        try {
          preview = utf8.decode(decoded.bytes);
          if (preview.contains(RegExp(r'[\x00-\x08\x0B\x0C\x0E-\x1F]'))) {
            preview = '';
          }
        } on FormatException {
          preview = '';
        }
      } on FormatException catch (caught) {
        error = caught.message;
      } on ArgumentError catch (caught) {
        error = '${caught.message}';
      }
    }
    return Scaffold(
      appBar: AppBar(title: const Text('Bech32 Encoder/Decoder')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text(
            'Encode payload bytes into Bech32 or Bech32m strings, or decode '
            'and validate checksummed Bech32 data with human-readable parts.',
            style: theme.textTheme.bodyMedium,
          ),
          const SizedBox(height: 16),
          SegmentedButton<bool>(
            segments: const [
              ButtonSegment(value: true, label: Text('Encode')),
              ButtonSegment(value: false, label: Text('Decode')),
            ],
            selected: {_encode},
            onSelectionChanged: (selection) =>
                setState(() => _encode = selection.first),
          ),
          const SizedBox(height: 12),
          if (_encode) ...[
            TextField(
              controller: _hrpController,
              onChanged: (_) => setState(() {}),
              decoration: const InputDecoration(
                labelText: 'Human-readable part (HRP)',
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 12),
            DropdownButtonFormField<String>(
              isExpanded: true,
              initialValue: _variant,
              decoration: const InputDecoration(
                labelText: 'Variant',
                border: OutlineInputBorder(),
              ),
              items: const [
                DropdownMenuItem(value: 'bech32', child: Text('Bech32')),
                DropdownMenuItem(value: 'bech32m', child: Text('Bech32m')),
              ],
              onChanged: (value) =>
                  setState(() => _variant = value ?? 'bech32m'),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _payloadController,
              minLines: 3,
              maxLines: 8,
              onChanged: (_) => setState(() {}),
              style: const TextStyle(fontFamily: 'monospace'),
              decoration: const InputDecoration(
                labelText: 'Payload hex',
                alignLabelWithHint: true,
                border: OutlineInputBorder(),
              ),
            ),
          ] else
            TextField(
              controller: _decodeController,
              minLines: 3,
              maxLines: 8,
              onChanged: (_) => setState(() {}),
              style: const TextStyle(fontFamily: 'monospace'),
              decoration: const InputDecoration(
                labelText: 'Bech32 string',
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
                          _encode ? 'Bech32 output' : 'Decoded payload',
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
                    style: const TextStyle(fontFamily: 'monospace'),
                  ),
                  if (preview.isNotEmpty) ...[
                    const SizedBox(height: 8),
                    Text('UTF-8: $preview'),
                  ],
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
