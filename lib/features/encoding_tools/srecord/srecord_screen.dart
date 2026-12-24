import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter/material.dart';

import '../../../core/widgets/shared_widgets.dart';

const _maxSRecordSpan = 16 * 1024 * 1024;

class SRecordImage {
  const SRecordImage({
    required this.baseAddress,
    required this.startAddress,
    required this.header,
    required this.bytes,
  });

  final int baseAddress;
  final int startAddress;
  final String header;
  final Uint8List bytes;
}

String _sRecordLine(
  String type,
  int address,
  int addressBytes,
  List<int> data,
) {
  final count = addressBytes + data.length + 1;
  final body = <int>[count];
  for (var shift = (addressBytes - 1) * 8; shift >= 0; shift -= 8) {
    body.add((address >> shift) & 0xFF);
  }
  body.addAll(data);
  var sum = 0;
  for (final byte in body) {
    sum += byte;
  }
  final checksum = (~sum) & 0xFF;
  final buffer = StringBuffer('S$type');
  for (final byte in [...body, checksum]) {
    buffer.write(byte.toRadixString(16).padLeft(2, '0').toUpperCase());
  }
  return buffer.toString();
}

/// Parses Motorola S-record text into a contiguous byte image.
SRecordImage parseSRecords(String input) {
  if (input.length > 500000) {
    throw ArgumentError('S-Record input must be at most 500000 characters.');
  }
  final normalized = input
      .replaceFirst('\uFEFF', '')
      .replaceAll('\r\n', '\n')
      .replaceAll('\r', '\n');
  if (normalized.trim().isEmpty) {
    throw const FormatException('S-Record input is required.');
  }
  final data = <int, int>{};
  var header = '';
  var startAddress = 0;
  var terminationSeen = false;
  var dataRecordCount = 0;
  var recordCount = 0;

  for (final rawLine in normalized.split('\n')) {
    final line = rawLine.trim();
    if (line.isEmpty) continue;
    if (terminationSeen) {
      throw const FormatException(
        'Unexpected record after S-Record termination record.',
      );
    }
    if (line.length < 4 ||
        !line.startsWith('S') ||
        !RegExp(r'^[0-9]$').hasMatch(line[1])) {
      throw FormatException('Invalid S-record line "$line".');
    }
    final type = line[1];
    if (!const {'0', '1', '2', '3', '5', '6', '7', '8', '9'}.contains(type)) {
      throw FormatException('Unsupported S-record type "S$type".');
    }
    final hex = line.substring(2);
    if (hex.isEmpty ||
        hex.length.isOdd ||
        !RegExp(r'^[0-9A-Fa-f]+$').hasMatch(hex)) {
      throw FormatException('Invalid hex data in S-record "$line".');
    }
    final bytes = <int>[
      for (var index = 0; index < hex.length; index += 2)
        int.parse(hex.substring(index, index + 2), radix: 16),
    ];
    if (bytes.length < 2) {
      throw FormatException('S-record "$line" is too short.');
    }
    final count = bytes[0];
    if (bytes.length != 1 + count) {
      throw FormatException('S-record byte count mismatch on "$line".');
    }
    var sum = 0;
    for (final byte in bytes) {
      sum += byte;
    }
    if ((sum & 0xFF) != 0xFF) {
      throw FormatException('S-record checksum mismatch on "$line".');
    }
    final payload = bytes.sublist(1, bytes.length - 1);
    final addressBytes = switch (type) {
      '2' || '6' || '8' => 3,
      '3' || '7' => 4,
      _ => 2,
    };
    if (payload.length < addressBytes) {
      throw FormatException('S-record "$line" address is truncated.');
    }
    var address = 0;
    for (var index = 0; index < addressBytes; index++) {
      address = (address << 8) | payload[index];
    }
    final dataBytes = payload.sublist(addressBytes);
    switch (type) {
      case '0':
        header = utf8.decode(dataBytes, allowMalformed: true);
      case '1':
      case '2':
      case '3':
        dataRecordCount++;
        for (var index = 0; index < dataBytes.length; index++) {
          data[address + index] = dataBytes[index];
        }
      case '5':
      case '6':
        if (dataBytes.isNotEmpty) {
          throw FormatException('S$type count record must not contain data.');
        }
        if (address != dataRecordCount) {
          throw FormatException(
            'S$type record count $address does not match $dataRecordCount data records.',
          );
        }
      case '7':
      case '8':
      case '9':
        if (dataBytes.isNotEmpty) {
          throw FormatException(
            'S$type termination record must not contain data.',
          );
        }
        startAddress = address;
        terminationSeen = true;
    }
    recordCount++;
  }
  if (recordCount == 0) {
    throw const FormatException('S-Record input is required.');
  }
  if (!terminationSeen) {
    throw const FormatException(
      'S-Record input is missing a termination record (S7/S8/S9).',
    );
  }
  if (data.isEmpty) {
    return SRecordImage(
      baseAddress: 0,
      startAddress: startAddress,
      header: header,
      bytes: Uint8List(0),
    );
  }
  var minimum = data.keys.first;
  var maximum = data.keys.first;
  for (final address in data.keys) {
    if (address < minimum) minimum = address;
    if (address > maximum) maximum = address;
  }
  final span = maximum - minimum + 1;
  if (span > _maxSRecordSpan) {
    throw const FormatException('S-Record address span is too large.');
  }
  final bytes = Uint8List(span)..fillRange(0, span, 0xFF);
  for (final entry in data.entries) {
    bytes[entry.key - minimum] = entry.value;
  }
  return SRecordImage(
    baseAddress: minimum,
    startAddress: startAddress,
    header: header,
    bytes: bytes,
  );
}

/// Encodes bytes into S1/S2/S3 data records with count and termination records.
String encodeSRecords(
  List<int> bytes, {
  int baseAddress = 0,
  int bytesPerRecord = 16,
  String header = '',
}) {
  if (bytesPerRecord < 1 || bytesPerRecord > 250) {
    throw ArgumentError('Bytes per record must be between 1 and 250.');
  }
  if (baseAddress < 0 || baseAddress > 0xFFFFFFFF) {
    throw ArgumentError('Base address must fit in 32 bits.');
  }
  if (bytes.isNotEmpty && baseAddress > 0xFFFFFFFF - (bytes.length - 1)) {
    throw ArgumentError('Address range exceeds 32-bit S-Record limits.');
  }
  for (final byte in bytes) {
    if (byte < 0 || byte > 255) {
      throw ArgumentError('Bytes must be between 0 and 255.');
    }
  }
  final headerBytes = utf8.encode(header);
  if (headerBytes.length > 252) {
    throw ArgumentError('S-Record header must be at most 252 bytes.');
  }
  final maxAddress = bytes.isEmpty
      ? baseAddress
      : baseAddress + bytes.length - 1;
  final String dataType;
  final int addressBytes;
  final String terminationType;
  if (maxAddress <= 0xFFFF) {
    dataType = '1';
    addressBytes = 2;
    terminationType = '9';
  } else if (maxAddress <= 0xFFFFFF) {
    dataType = '2';
    addressBytes = 3;
    terminationType = '8';
  } else {
    dataType = '3';
    addressBytes = 4;
    terminationType = '7';
  }
  final lines = <String>[];
  if (headerBytes.isNotEmpty) {
    lines.add(_sRecordLine('0', 0, 2, headerBytes));
  }
  var offset = 0;
  var dataRecords = 0;
  while (offset < bytes.length) {
    var count = bytesPerRecord;
    final remaining = bytes.length - offset;
    if (count > remaining) count = remaining;
    lines.add(
      _sRecordLine(
        dataType,
        baseAddress + offset,
        addressBytes,
        bytes.sublist(offset, offset + count),
      ),
    );
    dataRecords++;
    offset += count;
  }
  if (dataRecords <= 0xFFFF) {
    lines.add(_sRecordLine('5', dataRecords, 2, const []));
  } else if (dataRecords <= 0xFFFFFF) {
    lines.add(_sRecordLine('6', dataRecords, 3, const []));
  }
  lines.add(_sRecordLine(terminationType, baseAddress, addressBytes, const []));
  return '${lines.join('\n')}\n';
}

String _formatSRecordBytes(List<int> bytes) {
  final buffer = StringBuffer();
  for (var index = 0; index < bytes.length; index++) {
    if (index > 0) buffer.write(' ');
    buffer.write(bytes[index].toRadixString(16).padLeft(2, '0').toUpperCase());
  }
  return buffer.toString();
}

List<int> _parseSRHexBytes(String input) {
  final cleaned = input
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

int _parseSRAddress(String input) {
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

class SRecordScreen extends StatefulWidget {
  const SRecordScreen({super.key});

  @override
  State<SRecordScreen> createState() => _SRecordScreenState();
}

class _SRecordScreenState extends State<SRecordScreen> {
  final _bytesController = TextEditingController(
    text: '01 02 03 04 05 06 07 08',
  );
  final _baseAddressController = TextEditingController(text: '0');
  final _recordSizeController = TextEditingController(text: '16');
  final _headerController = TextEditingController();
  late final TextEditingController _recordController;
  bool _encode = true;

  @override
  void initState() {
    super.initState();
    _recordController = TextEditingController(
      text: encodeSRecords(const [1, 2, 3, 4, 5, 6, 7, 8]),
    );
  }

  @override
  void dispose() {
    _bytesController.dispose();
    _baseAddressController.dispose();
    _recordSizeController.dispose();
    _headerController.dispose();
    _recordController.dispose();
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
        final bytes = _parseSRHexBytes(_bytesController.text);
        final baseAddress = _parseSRAddress(_baseAddressController.text);
        final recordSize = int.tryParse(_recordSizeController.text.trim());
        if (recordSize == null || recordSize < 1 || recordSize > 250) {
          throw const FormatException(
            'Bytes per record must be between 1 and 250.',
          );
        }
        output = encodeSRecords(
          bytes,
          baseAddress: baseAddress,
          bytesPerRecord: recordSize,
          header: _headerController.text,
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
        final image = parseSRecords(_recordController.text);
        output = _formatSRecordBytes(image.bytes);
        details =
            'Base address: 0x${image.baseAddress.toRadixString(16).padLeft(8, '0').toUpperCase()} | '
            'Start address: 0x${image.startAddress.toRadixString(16).padLeft(8, '0').toUpperCase()} | '
            '${image.bytes.length} byte(s)'
            '${image.header.isEmpty ? '' : ' | Header: ${image.header}'}';
      } on FormatException catch (caught) {
        error = caught.message;
      } on ArgumentError catch (caught) {
        error = '${caught.message}';
      }
    }
    return Scaffold(
      appBar: AppBar(title: const Text('S-Record Converter')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text(
            'Encode hex byte values into Motorola S-Records with checksums and '
            'S1/S2/S3 addressing, or decode S-Record text back to bytes.',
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
            const SizedBox(height: 12),
            TextField(
              controller: _headerController,
              onChanged: (_) => setState(() {}),
              decoration: const InputDecoration(
                labelText: 'Header text (optional)',
                border: OutlineInputBorder(),
              ),
            ),
          ] else
            TextField(
              controller: _recordController,
              minLines: 8,
              maxLines: 14,
              onChanged: (_) => setState(() {}),
              style: const TextStyle(fontFamily: 'monospace', fontSize: 12),
              decoration: const InputDecoration(
                labelText: 'S-Record input',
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
                          _encode ? 'S-Record output' : 'Decoded bytes',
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
