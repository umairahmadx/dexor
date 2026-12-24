import 'package:flutter/material.dart';

import '../../../core/widgets/shared_widgets.dart';

const _base64VlqAlphabet =
    'ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789+/';

final Map<String, int> _base64VlqDecodeMap = {
  for (var index = 0; index < _base64VlqAlphabet.length; index++)
    _base64VlqAlphabet[index]: index,
};

/// The decoded value and the offset immediately after a varint.
class VarintDecodeResult {
  const VarintDecodeResult(this.value, this.nextOffset);

  final int value;
  final int nextOffset;
}

/// Encodes a non-negative integer as an unsigned LEB128 varint.
List<int> encodeVarint(int value) {
  if (value < 0 || value > 0x7FFFFFFFFFFFFFFF) {
    throw ArgumentError(
      'Varint value must be between 0 and 9223372036854775807.',
    );
  }
  final bytes = <int>[];
  var remaining = value;
  while (remaining >= 0x80) {
    bytes.add((remaining & 0x7F) | 0x80);
    remaining >>= 7;
  }
  bytes.add(remaining);
  return bytes;
}

/// Decodes one unsigned LEB128 varint starting at [offset].
VarintDecodeResult decodeVarintAt(List<int> bytes, {int offset = 0}) {
  if (offset < 0 || offset >= bytes.length) {
    throw const FormatException('Varint input is empty or offset is invalid.');
  }
  var result = 0;
  var shift = 0;
  var index = offset;
  while (true) {
    if (index >= bytes.length) {
      throw const FormatException('Truncated varint input.');
    }
    final byte = bytes[index];
    if (byte < 0 || byte > 255) {
      throw ArgumentError('Varint bytes must be between 0 and 255.');
    }
    if (shift >= 63) {
      throw const FormatException('Varint exceeds the 63-bit range.');
    }
    result |= (byte & 0x7F) << shift;
    if ((byte & 0x80) == 0) {
      return VarintDecodeResult(result, index + 1);
    }
    shift += 7;
    index++;
  }
}

/// Decodes a single unsigned varint, rejecting trailing bytes.
int decodeVarint(List<int> bytes) {
  final result = decodeVarintAt(bytes);
  if (result.nextOffset != bytes.length) {
    throw const FormatException('Trailing bytes after varint value.');
  }
  return result.value;
}

/// Decodes a complete sequence of unsigned varints.
List<int> decodeVarints(List<int> bytes) {
  final values = <int>[];
  var offset = 0;
  while (offset < bytes.length) {
    final result = decodeVarintAt(bytes, offset: offset);
    values.add(result.value);
    offset = result.nextOffset;
  }
  return values;
}

String _encodeBase64VlqValue(int value) {
  if (value < -0x7FFFFFFF || value > 0x7FFFFFFF) {
    throw ArgumentError(
      'Base64 VLQ integers must be between -2147483647 and 2147483647.',
    );
  }
  var vlq = value < 0 ? ((-value) << 1) + 1 : value << 1;
  final buffer = StringBuffer();
  do {
    var digit = vlq & 0x1F;
    vlq >>= 5;
    if (vlq > 0) digit |= 0x20;
    buffer.write(_base64VlqAlphabet[digit]);
  } while (vlq > 0);
  return buffer.toString();
}

/// Encodes signed integers as a comma-separated Base64 VLQ sequence.
String encodeBase64Vlq(List<int> values) =>
    values.map(_encodeBase64VlqValue).join(',');

/// Decodes a comma-separated Base64 VLQ sequence into signed integers.
List<int> decodeBase64Vlq(String input) {
  final trimmed = input.trim();
  if (trimmed.isEmpty) return const <int>[];
  final values = <int>[];
  for (final rawPart in trimmed.split(',')) {
    final part = rawPart.trim();
    if (part.isEmpty) {
      throw const FormatException('Base64 VLQ input has an empty value.');
    }
    var accumulator = 0;
    var shift = 0;
    var finished = false;
    for (var index = 0; index < part.length; index++) {
      final digit = _base64VlqDecodeMap[part[index]];
      if (digit == null) {
        throw FormatException('Invalid Base64 VLQ character: ${part[index]}');
      }
      if (shift >= 35) {
        throw const FormatException(
          'Base64 VLQ value exceeds the 32-bit range.',
        );
      }
      accumulator += (digit & 0x1F) << shift;
      if (accumulator > 0xFFFFFFFF) {
        throw const FormatException(
          'Base64 VLQ value exceeds the 32-bit range.',
        );
      }
      if ((digit & 0x20) == 0) {
        if (index != part.length - 1) {
          throw const FormatException(
            'Unexpected data after a Base64 VLQ value.',
          );
        }
        finished = true;
        break;
      }
      shift += 5;
    }
    if (!finished) {
      throw const FormatException('Truncated Base64 VLQ value.');
    }
    final negative = (accumulator & 1) == 1;
    final magnitude = accumulator >> 1;
    if (magnitude > 0x7FFFFFFF) {
      throw const FormatException('Base64 VLQ value exceeds the 32-bit range.');
    }
    values.add(negative ? -magnitude : magnitude);
  }
  return values;
}

String _formatHex(List<int> bytes) => bytes
    .map((byte) => byte.toRadixString(16).padLeft(2, '0').toUpperCase())
    .join(' ');

List<int> _parseHex(String input) {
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

List<int> _parseIntegers(String input, {required bool signed}) {
  final tokens = input
      .split(RegExp(r'[\s,]+'))
      .where((token) => token.isNotEmpty)
      .toList();
  if (tokens.isEmpty) {
    throw const FormatException('Integer input is required.');
  }
  final values = <int>[];
  for (final token in tokens) {
    final value = int.tryParse(token);
    if (value == null) {
      throw FormatException('Invalid integer: $token');
    }
    if (!signed && value < 0) {
      throw const FormatException(
        'Unsigned varint mode only accepts non-negative integers.',
      );
    }
    values.add(value);
  }
  return values;
}

class VlqCodecScreen extends StatefulWidget {
  const VlqCodecScreen({super.key});

  @override
  State<VlqCodecScreen> createState() => _VlqCodecScreenState();
}

class _VlqCodecScreenState extends State<VlqCodecScreen> {
  final _varintEncodeController = TextEditingController(
    text: '0 127 128 300 16384',
  );
  final _varintDecodeController = TextEditingController(
    text: '00 7F 80 01 AC 02 80 80 01',
  );
  final _vlqEncodeController = TextEditingController(text: '0 1 -1 16 -16 123');
  final _vlqDecodeController = TextEditingController(text: 'A,C,D,gB,hB,2H');
  bool _encode = true;
  bool _varint = true;

  @override
  void dispose() {
    _varintEncodeController.dispose();
    _varintDecodeController.dispose();
    _vlqEncodeController.dispose();
    _vlqDecodeController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    var output = '';
    var details = '';
    var error = '';
    var inputLabel = '';
    var outputTitle = '';
    try {
      if (_varint) {
        if (_encode) {
          inputLabel = 'Unsigned integers (space or comma separated)';
          outputTitle = 'Encoded varint bytes';
          final values = _parseIntegers(
            _varintEncodeController.text,
            signed: false,
          );
          final bytes = <int>[];
          for (final value in values) {
            bytes.addAll(encodeVarint(value));
          }
          output = _formatHex(bytes);
          details = '${values.length} value(s), ${bytes.length} byte(s)';
        } else {
          inputLabel = 'Varint bytes (hex)';
          outputTitle = 'Decoded integers';
          final bytes = _parseHex(_varintDecodeController.text);
          final values = decodeVarints(bytes);
          output = values.join(', ');
          details = '${values.length} value(s), ${bytes.length} byte(s)';
        }
      } else {
        if (_encode) {
          inputLabel = 'Signed integers (comma or space separated)';
          outputTitle = 'Base64 VLQ output';
          final values = _parseIntegers(
            _vlqEncodeController.text,
            signed: true,
          );
          output = encodeBase64Vlq(values);
          details = '${values.length} value(s)';
        } else {
          inputLabel = 'Base64 VLQ sequence';
          outputTitle = 'Decoded integers';
          final values = decodeBase64Vlq(_vlqDecodeController.text);
          output = values.join(', ');
          details = '${values.length} value(s)';
        }
      }
    } on FormatException catch (caught) {
      error = caught.message;
    } on ArgumentError catch (caught) {
      error = '${caught.message}';
    }
    final controller = _varint
        ? (_encode ? _varintEncodeController : _varintDecodeController)
        : (_encode ? _vlqEncodeController : _vlqDecodeController);
    return Scaffold(
      appBar: AppBar(title: const Text('VLQ & Varint Codec')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text(
            'Encode and decode unsigned LEB128 varints and signed Base64 VLQ '
            'integers used by protobuf and source maps.',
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
          SegmentedButton<bool>(
            segments: const [
              ButtonSegment(value: true, label: Text('Unsigned Varint')),
              ButtonSegment(value: false, label: Text('Base64 VLQ')),
            ],
            selected: {_varint},
            onSelectionChanged: (selection) =>
                setState(() => _varint = selection.first),
          ),
          const SizedBox(height: 16),
          TextField(
            controller: controller,
            minLines: 3,
            maxLines: 8,
            onChanged: (_) => setState(() {}),
            style: const TextStyle(fontFamily: 'monospace', fontSize: 12),
            decoration: InputDecoration(
              labelText: inputLabel,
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
                          outputTitle,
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
                      fontSize: 12,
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
