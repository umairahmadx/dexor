import 'dart:typed_data';

import 'package:flutter/material.dart';

import '../../../core/widgets/shared_widgets.dart';

const _maxIntelHexSpan = 16 * 1024 * 1024;

class IntelHexImage {
  const IntelHexImage({required this.baseAddress, required this.bytes});

  final int baseAddress;
  final Uint8List bytes;
}

String _intelHexRecord(int type, int address, List<int> data) {
  final bytes = <int>[
    data.length & 0xFF,
    (address >> 8) & 0xFF,
    address & 0xFF,
    type & 0xFF,
    ...data,
  ];
  var sum = 0;
  for (final byte in bytes) {
    sum += byte;
  }
  final checksum = (-sum) & 0xFF;
  final buffer = StringBuffer(':');
  for (final byte in [...bytes, checksum]) {
    buffer.write(byte.toRadixString(16).padLeft(2, '0').toUpperCase());
  }
  return buffer.toString();
}

List<int> _decodeIntelHexRecord(String line) {
  if (!line.startsWith(':')) {
    throw const FormatException('Intel HEX records must start with ":".');
  }
  final hex = line.substring(1);
  if (hex.isEmpty || hex.length.isOdd) {
    throw FormatException('Invalid Intel HEX record "$line".');
  }
  if (!RegExp(r'^[0-9A-Fa-f]+$').hasMatch(hex)) {
    throw FormatException('Intel HEX record contains non-hex characters.');
  }
  final bytes = <int>[
    for (var index = 0; index < hex.length; index += 2)
      int.parse(hex.substring(index, index + 2), radix: 16),
  ];
  if (bytes.length < 5) {
    throw const FormatException('Intel HEX record is too short.');
  }
  final declaredLength = bytes[0];
  if (bytes.length != 5 + declaredLength) {
    throw FormatException(
      'Intel HEX record length mismatch (declared $declaredLength bytes).',
    );
  }
  var sum = 0;
  for (final byte in bytes) {
    sum += byte;
  }
  if ((sum & 0xFF) != 0) {
    throw FormatException('Intel HEX checksum mismatch on record "$line".');
  }
  return bytes;
}

/// Parses Intel HEX into a contiguous byte image and its lowest base address.
IntelHexImage parseIntelHex(String input) {
  if (input.length > 500000) {
    throw ArgumentError('Intel HEX input must be at most 500000 characters.');
  }
  final normalized = input
      .replaceFirst('\uFEFF', '')
      .replaceAll('\r\n', '\n')
      .replaceAll('\r', '\n');
  if (normalized.trim().isEmpty) {
    throw const FormatException('Intel HEX input is required.');
  }
  final data = <int, int>{};
  var baseAddress = 0;
  var eofSeen = false;
  var recordCount = 0;
  for (final rawLine in normalized.split('\n')) {
    final line = rawLine.trim();
    if (line.isEmpty) continue;
    if (eofSeen) {
      throw const FormatException('Unexpected record after EOF record.');
    }
    recordCount++;
    final record = _decodeIntelHexRecord(line);
    final dataLength = record[0];
    final address = (record[1] << 8) | record[2];
    final type = record[3];
    final payload = record.sublist(4, 4 + dataLength);
    switch (type) {
      case 0:
        final absolute = baseAddress + address;
        if (absolute < 0 ||
            (dataLength > 0 && absolute > 0xFFFFFFFF - dataLength + 1)) {
          throw const FormatException(
            'Intel HEX data address exceeds 32-bit range.',
          );
        }
        for (var index = 0; index < payload.length; index++) {
          data[absolute + index] = payload[index];
        }
      case 1:
        if (dataLength != 0 || address != 0) {
          throw const FormatException(
            'Intel HEX EOF record must have zero length and address.',
          );
        }
        eofSeen = true;
      case 2:
        if (dataLength != 2) {
          throw const FormatException(
            'Intel HEX extended segment address record must contain 2 bytes.',
          );
        }
        baseAddress = ((payload[0] << 8) | payload[1]) << 4;
      case 3:
        if (dataLength != 4) {
          throw const FormatException(
            'Intel HEX start segment address record must contain 4 bytes.',
          );
        }
      case 4:
        if (dataLength != 2) {
          throw const FormatException(
            'Intel HEX extended linear address record must contain 2 bytes.',
          );
        }
        baseAddress = ((payload[0] << 8) | payload[1]) << 16;
      case 5:
        if (dataLength != 4) {
          throw const FormatException(
            'Intel HEX start linear address record must contain 4 bytes.',
          );
        }
      default:
        throw FormatException(
          'Unsupported Intel HEX record type 0x${type.toRadixString(16).padLeft(2, '0').toUpperCase()}.',
        );
    }
  }
  if (recordCount == 0) {
    throw const FormatException('Intel HEX input is required.');
  }
  if (!eofSeen) {
    throw const FormatException('Intel HEX input is missing an EOF record.');
  }
  if (data.isEmpty) {
    return IntelHexImage(baseAddress: 0, bytes: Uint8List(0));
  }
  var minimum = data.keys.first;
  var maximum = data.keys.first;
  for (final address in data.keys) {
    if (address < minimum) minimum = address;
    if (address > maximum) maximum = address;
  }
  final span = maximum - minimum + 1;
  if (span > _maxIntelHexSpan) {
    throw const FormatException('Intel HEX address span is too large.');
  }
  final bytes = Uint8List(span)..fillRange(0, span, 0xFF);
  for (final entry in data.entries) {
    bytes[entry.key - minimum] = entry.value;
  }
  return IntelHexImage(baseAddress: minimum, bytes: bytes);
}

Uint8List parseIntelHexBytes(String input) => parseIntelHex(input).bytes;

/// Encodes bytes into Intel HEX with extended linear address records as needed.
String encodeIntelHex(
  List<int> bytes, {
  int baseAddress = 0,
  int bytesPerRecord = 16,
}) {
  if (bytesPerRecord < 1 || bytesPerRecord > 255) {
    throw ArgumentError('Bytes per record must be between 1 and 255.');
  }
  if (baseAddress < 0 || baseAddress > 0xFFFFFFFF) {
    throw ArgumentError('Base address must fit in 32 bits.');
  }
  if (bytes.isNotEmpty && baseAddress > 0xFFFFFFFF - (bytes.length - 1)) {
    throw ArgumentError('Address range exceeds 32-bit Intel HEX limits.');
  }
  for (final byte in bytes) {
    if (byte < 0 || byte > 255) {
      throw ArgumentError('Bytes must be between 0 and 255.');
    }
  }
  final lines = <String>[];
  var offset = 0;
  int? currentUpper;
  while (offset < bytes.length) {
    final absolute = baseAddress + offset;
    final upper = (absolute >> 16) & 0xFFFF;
    if (currentUpper == null || upper != currentUpper) {
      if (upper != 0 || currentUpper != null) {
        lines.add(_intelHexRecord(4, 0, [(upper >> 8) & 0xFF, upper & 0xFF]));
      }
      currentUpper = upper;
    }
    final recordAddress = absolute & 0xFFFF;
    var count = bytesPerRecord;
    final remaining = bytes.length - offset;
    if (count > remaining) count = remaining;
    final untilBoundary = 0x10000 - recordAddress;
    if (count > untilBoundary) count = untilBoundary;
    lines.add(
      _intelHexRecord(0, recordAddress, bytes.sublist(offset, offset + count)),
    );
    offset += count;
  }
  lines.add(_intelHexRecord(1, 0, const []));
  return '${lines.join('\n')}\n';
}

String _formatIntelHexBytes(List<int> bytes) {
  final buffer = StringBuffer();
  for (var index = 0; index < bytes.length; index++) {
    if (index > 0) buffer.write(' ');
    buffer.write(bytes[index].toRadixString(16).padLeft(2, '0').toUpperCase());
  }
  return buffer.toString();
}

List<int> _parseInputHexBytes(String input) {
  var cleaned = input
      .replaceAll(RegExp(r'[\s,:]+'), '')
      .replaceAll(RegExp(r'0[xX]'), '');
  if (cleaned.isEmpty) {
    throw const FormatException('Byte values are required.');
  }
  if (cleaned.length.isOdd) {
    throw const FormatException(
      'Hex byte values must have an even number of digits.',
    );
  }
  if (!RegExp(r'^[0-9A-Fa-f]+$').hasMatch(cleaned)) {
    throw const FormatException('Hex byte values contain invalid characters.');
  }
  return <int>[
    for (var index = 0; index < cleaned.length; index += 2)
      int.parse(cleaned.substring(index, index + 2), radix: 16),
  ];
}

int _parseInputAddress(String input) {
  final trimmed = input.trim();
  if (trimmed.isEmpty) {
    throw const FormatException('Base address is required.');
  }
  final value = trimmed.toLowerCase().startsWith('0x')
      ? int.tryParse(trimmed.substring(2), radix: 16)
      : int.tryParse(trimmed);
  if (value == null || value < 0 || value > 0xFFFFFFFF) {
    throw const FormatException(
      'Base address must be a 32-bit hexadecimal or decimal value.',
    );
  }
  return value;
}

class IntelHexScreen extends StatefulWidget {
  const IntelHexScreen({super.key});

  @override
  State<IntelHexScreen> createState() => _IntelHexScreenState();
}

class _IntelHexScreenState extends State<IntelHexScreen> {
  final _bytesController = TextEditingController(
    text: '01 02 03 04 05 06 07 08',
  );
  final _baseAddressController = TextEditingController(text: '0');
  final _recordSizeController = TextEditingController(text: '16');
  late final TextEditingController _hexController;
  bool _encode = true;

  @override
  void initState() {
    super.initState();
    _hexController = TextEditingController(
      text: encodeIntelHex(const [1, 2, 3, 4, 5, 6, 7, 8]),
    );
  }

  @override
  void dispose() {
    _bytesController.dispose();
    _baseAddressController.dispose();
    _recordSizeController.dispose();
    _hexController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    var output = '';
    var details = '';
    var error = '';
    if (_encode) {
      try {
        final bytes = _parseInputHexBytes(_bytesController.text);
        final baseAddress = _parseInputAddress(_baseAddressController.text);
        final recordSize = int.tryParse(_recordSizeController.text.trim());
        if (recordSize == null || recordSize < 1 || recordSize > 255) {
          throw const FormatException(
            'Bytes per record must be between 1 and 255.',
          );
        }
        output = encodeIntelHex(
          bytes,
          baseAddress: baseAddress,
          bytesPerRecord: recordSize,
        );
        details =
            '${bytes.length} byte(s) | base 0x${baseAddress.toRadixString(16).padLeft(8, '0').toUpperCase()} | '
            '$recordSize byte(s) per record';
      } on FormatException catch (caught) {
        error = caught.message;
      } on ArgumentError catch (caught) {
        error = '${caught.message}';
      }
    } else {
      try {
        final image = parseIntelHex(_hexController.text);
        output = _formatIntelHexBytes(image.bytes);
        details =
            'Base address: 0x${image.baseAddress.toRadixString(16).padLeft(8, '0').toUpperCase()} | '
            '${image.bytes.length} byte(s)';
      } on FormatException catch (caught) {
        error = caught.message;
      } on ArgumentError catch (caught) {
        error = '${caught.message}';
      }
    }
    return Scaffold(
      appBar: AppBar(title: const Text('Intel HEX Converter')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text(
            'Encode hex byte values into Intel HEX records with checksums and '
            'extended addresses, or decode Intel HEX records back to bytes.',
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
              controller: _bytesController,
              minLines: 4,
              maxLines: 8,
              onChanged: (_) => setState(() {}),
              style: const TextStyle(fontFamily: 'monospace'),
              decoration: const InputDecoration(
                labelText: 'Byte values (hex)',
                alignLabelWithHint: true,
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _baseAddressController,
                    onChanged: (_) => setState(() {}),
                    decoration: const InputDecoration(
                      labelText: 'Base address',
                      border: OutlineInputBorder(),
                      isDense: true,
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: TextField(
                    controller: _recordSizeController,
                    keyboardType: TextInputType.number,
                    onChanged: (_) => setState(() {}),
                    decoration: const InputDecoration(
                      labelText: 'Bytes per record',
                      border: OutlineInputBorder(),
                      isDense: true,
                    ),
                  ),
                ),
              ],
            ),
          ] else
            TextField(
              controller: _hexController,
              minLines: 8,
              maxLines: 14,
              onChanged: (_) => setState(() {}),
              style: const TextStyle(fontFamily: 'monospace', fontSize: 12),
              decoration: const InputDecoration(
                labelText: 'Intel HEX input',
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
                          _encode ? 'Intel HEX output' : 'Decoded bytes',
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
