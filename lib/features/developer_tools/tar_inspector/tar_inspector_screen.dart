import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter/material.dart';

import '../../../core/widgets/shared_widgets.dart';

const int tarMaxInputBytes = 500000;
const int tarMaxBase64Characters = 1000000;
const int _tarBlockSize = 512;
const int _tarMaxEntries = 10000;

class TarEntry {
  const TarEntry({
    required this.name,
    required this.headerOffset,
    required this.dataOffset,
    required this.size,
    required this.typeFlag,
    required this.typeName,
    required this.mode,
    required this.uid,
    required this.gid,
    required this.mtimeSeconds,
    required this.userName,
    required this.groupName,
    required this.linkName,
    required this.devMajor,
    required this.devMinor,
  });

  final String name;
  final int headerOffset;
  final int dataOffset;
  final int size;
  final String typeFlag;
  final String typeName;
  final int mode;
  final int uid;
  final int gid;
  final int mtimeSeconds;
  final String userName;
  final String groupName;
  final String linkName;
  final int devMajor;
  final int devMinor;

  bool get isRegular => typeFlag == '0' || typeFlag == '7';
  bool get isDirectory => typeFlag == '5';
  bool get isSymlink => typeFlag == '2';
  bool get isHardLink => typeFlag == '1';
}

class TarArchive {
  const TarArchive({
    required this.entries,
    required this.warnings,
    required this.metadataHeaders,
    required this.hasEndMarker,
    required this.totalPayloadBytes,
  });

  final List<TarEntry> entries;
  final List<String> warnings;
  final int metadataHeaders;
  final bool hasEndMarker;
  final int totalPayloadBytes;
}

void _validateTarBytes(List<int> bytes) {
  if (bytes.isEmpty) {
    throw const FormatException('TAR input is empty.');
  }
  if (bytes.length < _tarBlockSize) {
    throw const FormatException(
      'TAR input is too short to contain a header block.',
    );
  }
  if (bytes.length > tarMaxInputBytes) {
    throw ArgumentError('TAR input must be at most $tarMaxInputBytes bytes.');
  }
  for (final byte in bytes) {
    if (byte < 0 || byte > 255) {
      throw ArgumentError('TAR bytes must be between 0 and 255.');
    }
  }
}

bool _isZeroBlock(List<int> data, int offset) {
  for (var index = 0; index < _tarBlockSize; index++) {
    if ((data[offset + index] & 0xFF) != 0) return false;
  }
  return true;
}

int _parseTarNumber(
  List<int> data,
  int offset,
  int length, {
  required String field,
}) {
  if (length <= 0) return 0;
  final first = data[offset] & 0xFF;
  if ((first & 0x80) != 0) {
    var value = first & 0x3F;
    if ((first & 0x40) != 0) value -= 0x40;
    for (var index = 1; index < length; index++) {
      value = value * 256 + (data[offset + index] & 0xFF);
    }
    return value;
  }
  var end = offset;
  while (end < offset + length && (data[end] & 0xFF) != 0) {
    end++;
  }
  final text = latin1
      .decode(data.sublist(offset, end))
      .replaceAll(RegExp(r'\s+'), '');
  if (text.isEmpty) return 0;
  final negative = text.startsWith('-');
  final digits = negative ? text.substring(1) : text;
  if (digits.isEmpty) {
    throw FormatException('Invalid TAR $field value.');
  }
  var value = 0;
  for (final codeUnit in digits.codeUnits) {
    final digit = codeUnit - 0x30;
    if (digit < 0 || digit > 7) {
      throw FormatException('Invalid octal TAR $field value.');
    }
    value = value * 8 + digit;
  }
  return negative ? -value : value;
}

String _tarString(List<int> data, int offset, int length) {
  var end = offset;
  while (end < offset + length && (data[end] & 0xFF) != 0) {
    end++;
  }
  return utf8.decode(data.sublist(offset, end), allowMalformed: true);
}

int _tarHeaderChecksum(List<int> data, int offset) {
  var sum = 0;
  for (var index = 0; index < _tarBlockSize; index++) {
    if (index >= 148 && index < 156) {
      sum += 0x20;
    } else {
      sum += data[offset + index] & 0xFF;
    }
  }
  return sum;
}

String _tarTypeName(String flag) {
  switch (flag) {
    case '0':
      return 'Regular file';
    case '1':
      return 'Hard link';
    case '2':
      return 'Symlink';
    case '3':
      return 'Character device';
    case '4':
      return 'Block device';
    case '5':
      return 'Directory';
    case '6':
      return 'FIFO';
    case '7':
      return 'Contiguous file';
    case 'S':
      return 'GNU sparse file';
    case 'V':
      return 'GNU volume header';
    default:
      return 'Unknown ($flag)';
  }
}

String _normalizePaxInt(String value, String key) {
  final parsed = double.tryParse(value.trim());
  if (parsed == null || !parsed.isFinite) {
    throw FormatException('Invalid PAX $key value: $value');
  }
  return parsed.floor().toString();
}

Map<String, String> _parsePaxRecords(List<int> payload) {
  final records = <String, String>{};
  var position = 0;
  while (position < payload.length) {
    if ((payload[position] & 0xFF) == 0) break;
    var space = position;
    while (space < payload.length && payload[space] != 0x20) {
      space++;
    }
    if (space >= payload.length) {
      throw const FormatException(
        'Malformed PAX record: missing length space.',
      );
    }
    final lengthText = ascii.decode(
      payload.sublist(position, space),
      allowInvalid: true,
    );
    final recordLength = int.tryParse(lengthText);
    if (recordLength == null || recordLength <= space - position + 1) {
      throw const FormatException('Invalid PAX record length.');
    }
    final end = position + recordLength;
    if (end > payload.length) {
      throw const FormatException('Truncated PAX record payload.');
    }
    var record = utf8.decode(
      payload.sublist(space + 1, end),
      allowMalformed: true,
    );
    if (record.endsWith('\n')) {
      record = record.substring(0, record.length - 1);
    }
    final equals = record.indexOf('=');
    if (equals <= 0) {
      throw const FormatException('Malformed PAX key=value record.');
    }
    final key = record.substring(0, equals);
    final value = record.substring(equals + 1);
    records[key] = value;
    position = end;
  }
  return records;
}

int _paddedTarSize(int size) =>
    ((size + _tarBlockSize - 1) ~/ _tarBlockSize) * _tarBlockSize;

/// Parses a TAR archive (V7, POSIX ustar, GNU long names, and PAX extended
/// headers) and returns its entries without extracting file payloads.
TarArchive parseTarArchive(List<int> bytes) {
  _validateTarBytes(bytes);
  final warnings = <String>[];
  final entries = <TarEntry>[];
  var metadataHeaders = 0;
  var offset = 0;
  var hasEndMarker = false;
  String? pendingLongName;
  String? pendingLongLink;
  Map<String, String> pendingPax = <String, String>{};

  while (offset < bytes.length) {
    final remaining = bytes.length - offset;
    if (remaining < _tarBlockSize) {
      if (_isPartialZeroBlock(bytes, offset)) {
        warnings.add('Skipped $remaining trailing zero byte(s).');
        offset = bytes.length;
        break;
      }
      throw FormatException('Truncated TAR header at offset $offset.');
    }
    if (_isZeroBlock(bytes, offset)) {
      hasEndMarker = true;
      offset += _tarBlockSize;
      while (offset + _tarBlockSize <= bytes.length &&
          _isZeroBlock(bytes, offset)) {
        offset += _tarBlockSize;
      }
      if (offset < bytes.length) {
        warnings.add(
          'Skipped ${bytes.length - offset} trailing byte(s) after the '
          'end-of-archive marker.',
        );
      }
      break;
    }
    if (entries.length + metadataHeaders >= _tarMaxEntries) {
      throw ArgumentError(
        'TAR archive contains more than $_tarMaxEntries headers.',
      );
    }
    final storedChecksum = _parseTarNumber(
      bytes,
      offset + 148,
      8,
      field: 'checksum',
    );
    final computedChecksum = _tarHeaderChecksum(bytes, offset);
    if (storedChecksum != computedChecksum) {
      throw FormatException(
        'TAR header checksum mismatch at offset $offset '
        '(stored $storedChecksum, computed $computedChecksum).',
      );
    }
    final rawFlagByte = bytes[offset + 156] & 0xFF;
    final typeFlag = rawFlagByte == 0 ? '0' : String.fromCharCode(rawFlagByte);
    final headerSize = _parseTarNumber(bytes, offset + 124, 12, field: 'size');
    if (headerSize < 0) {
      throw FormatException('Negative TAR entry size at offset $offset.');
    }
    final headerDataOffset = offset + _tarBlockSize;
    final headerDataBlocks = _paddedTarSize(headerSize);
    if (headerSize > bytes.length - headerDataOffset ||
        headerDataBlocks > bytes.length - headerDataOffset) {
      throw FormatException(
        'TAR entry payload at offset $headerDataOffset exceeds input length.',
      );
    }
    final payloadBytes = bytes.sublist(
      headerDataOffset,
      headerDataOffset + headerSize,
    );

    if (typeFlag == 'L') {
      pendingLongName = utf8
          .decode(payloadBytes, allowMalformed: true)
          .split('\u0000')
          .first
          .trimRight();
      metadataHeaders++;
      offset = headerDataOffset + headerDataBlocks;
      continue;
    }
    if (typeFlag == 'K') {
      pendingLongLink = utf8
          .decode(payloadBytes, allowMalformed: true)
          .split('\u0000')
          .first
          .trimRight();
      metadataHeaders++;
      offset = headerDataOffset + headerDataBlocks;
      continue;
    }
    if (typeFlag == 'x' || typeFlag == 'g') {
      final parsed = _parsePaxRecords(payloadBytes);
      metadataHeaders++;
      if (typeFlag == 'x') {
        pendingPax.addAll(parsed);
      }
      offset = headerDataOffset + headerDataBlocks;
      continue;
    }

    var size = headerSize;
    final paxSize = pendingPax['size'];
    if (paxSize != null) {
      final parsedSize = int.tryParse(_normalizePaxInt(paxSize, 'size'));
      if (parsedSize == null || parsedSize < 0) {
        throw FormatException('Invalid PAX size value: $paxSize');
      }
      size = parsedSize;
    }
    final dataBlocks = _paddedTarSize(size);
    if (size > bytes.length - headerDataOffset ||
        dataBlocks > bytes.length - headerDataOffset) {
      throw FormatException(
        'TAR entry payload at offset $headerDataOffset exceeds input length.',
      );
    }

    var name = _tarString(bytes, offset, 100);
    var linkName = _tarString(bytes, offset + 157, 100);
    final magic = _tarString(bytes, offset + 257, 6);
    final prefix = _tarString(bytes, offset + 345, 155);
    if (magic.startsWith('ustar') && prefix.isNotEmpty) {
      name = '$prefix/$name';
    }
    if (pendingLongName != null) name = pendingLongName;
    if (pendingLongLink != null) linkName = pendingLongLink;
    final paxPath = pendingPax['path'];
    if (paxPath != null) name = paxPath;
    final paxLinkPath = pendingPax['linkpath'];
    if (paxLinkPath != null) linkName = paxLinkPath;

    var mode = _parseTarNumber(bytes, offset + 100, 8, field: 'mode');
    var uid = _parseTarNumber(bytes, offset + 108, 8, field: 'uid');
    var gid = _parseTarNumber(bytes, offset + 116, 8, field: 'gid');
    var mtimeSeconds = _parseTarNumber(bytes, offset + 136, 12, field: 'mtime');
    var userName = _tarString(bytes, offset + 265, 32).trim();
    var groupName = _tarString(bytes, offset + 297, 32).trim();
    final paxUid = pendingPax['uid'];
    if (paxUid != null) {
      uid = int.tryParse(_normalizePaxInt(paxUid, 'uid')) ?? uid;
    }
    final paxGid = pendingPax['gid'];
    if (paxGid != null) {
      gid = int.tryParse(_normalizePaxInt(paxGid, 'gid')) ?? gid;
    }
    final paxMtime = pendingPax['mtime'];
    if (paxMtime != null) {
      final parsedMtime = double.tryParse(paxMtime.trim());
      if (parsedMtime == null || !parsedMtime.isFinite) {
        throw FormatException('Invalid PAX mtime value: $paxMtime');
      }
      mtimeSeconds = parsedMtime.floor();
    }
    final paxUname = pendingPax['uname'];
    if (paxUname != null) userName = paxUname;
    final paxGname = pendingPax['gname'];
    if (paxGname != null) groupName = paxGname;
    final devMajor = _parseTarNumber(bytes, offset + 329, 8, field: 'devmajor');
    final devMinor = _parseTarNumber(bytes, offset + 337, 8, field: 'devminor');
    if (mode < 0) mode = 0;
    final typeName = _tarTypeName(typeFlag);
    if (typeName.startsWith('Unknown')) {
      warnings.add(
        'Unknown TAR type flag "$typeFlag" on "$name" at offset $offset.',
      );
    }
    entries.add(
      TarEntry(
        name: name,
        headerOffset: offset,
        dataOffset: headerDataOffset,
        size: size,
        typeFlag: typeFlag,
        typeName: typeName,
        mode: mode,
        uid: uid,
        gid: gid,
        mtimeSeconds: mtimeSeconds,
        userName: userName,
        groupName: groupName,
        linkName: linkName,
        devMajor: devMajor,
        devMinor: devMinor,
      ),
    );
    pendingLongName = null;
    pendingLongLink = null;
    pendingPax = <String, String>{};
    offset = headerDataOffset + dataBlocks;
  }

  if (pendingLongName != null ||
      pendingLongLink != null ||
      pendingPax.isNotEmpty) {
    warnings.add('Archive ends with unused extended header metadata.');
  }
  if (!hasEndMarker && offset >= bytes.length && bytes.isNotEmpty) {
    warnings.add('Archive ended without an end-of-archive zero block.');
  }
  var totalPayloadBytes = 0;
  for (final entry in entries) {
    if (entry.isRegular) totalPayloadBytes += entry.size;
  }
  return TarArchive(
    entries: List<TarEntry>.unmodifiable(entries),
    warnings: List<String>.unmodifiable(warnings),
    metadataHeaders: metadataHeaders,
    hasEndMarker: hasEndMarker,
    totalPayloadBytes: totalPayloadBytes,
  );
}

bool _isPartialZeroBlock(List<int> bytes, int offset) {
  for (var index = offset; index < bytes.length; index++) {
    if ((bytes[index] & 0xFF) != 0) return false;
  }
  return true;
}

String _cleanTarBase64(String input) {
  var text = input.trim();
  if (text.toLowerCase().startsWith('data:')) {
    final comma = text.indexOf(',');
    if (comma > 0 &&
        text.substring(0, comma).toLowerCase().contains(';base64')) {
      text = text.substring(comma + 1);
    }
  }
  return text.replaceAll(RegExp(r'\s+'), '');
}

/// Decodes Base64 TAR bytes, accepting whitespace and data URLs.
Uint8List decodeTarBase64(String input) {
  if (input.length > tarMaxBase64Characters) {
    throw ArgumentError(
      'TAR Base64 input must be at most $tarMaxBase64Characters characters.',
    );
  }
  final cleaned = _cleanTarBase64(input);
  if (cleaned.isEmpty) {
    throw const FormatException('TAR Base64 input is required.');
  }
  List<int> decoded;
  try {
    decoded = base64Decode(cleaned);
  } on FormatException {
    throw const FormatException('Input is not valid Base64.');
  }
  return Uint8List.fromList(decoded);
}

/// Decodes Base64 TAR data and inspects its entries.
TarArchive inspectTarBase64(String input) {
  return parseTarArchive(decodeTarBase64(input));
}

String _formatTarMtime(int seconds) {
  try {
    final value = DateTime.fromMillisecondsSinceEpoch(
      seconds * 1000,
      isUtc: true,
    );
    return value.toIso8601String().replaceFirst('.000Z', 'Z');
  } on ArgumentError {
    return '${seconds}s';
  }
}

String _formatTarMode(int mode) =>
    (mode & 0x1FFF).toRadixString(8).padLeft(4, '0');

class TarInspectorScreen extends StatefulWidget {
  const TarInspectorScreen({super.key});

  @override
  State<TarInspectorScreen> createState() => _TarInspectorScreenState();
}

class _TarInspectorScreenState extends State<TarInspectorScreen> {
  static const String _sampleBase64 =
      'aGVsbG8udHh0AAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAA'
      'AAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAADAwMDA2NDQA'
      'MDAwMTc1MAAwMDAxNzUwADAwMDAwMDAwMDIwADE0NTI0NzcwNDAwADAxMzI0MQAgMAAAAAAA'
      'AAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAA'
      'AAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAB1c3RhcgAwMGRleG9y'
      'AAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAZGV4b3IAAAAAAAAAAAAAAAAAAAAAAAAAAAAA'
      'AAAAAAAwMDAwMDAwADAwMDAwMDAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAA'
      'AAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAA'
      'AAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAA'
      'AAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAABIZWxsbyBmcm9tIFRBUiEKAAAAAAAAAAAAAAAA'
      'AAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAA'
      'AAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAA'
      'AAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAA'
      'AAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAA'
      'AAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAA'
      'AAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAA'
      'AAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAA'
      'AAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAA'
      'AAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAGRv'
      'Y3MvAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAA'
      'AAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAwMDAwNzU1ADAw'
      'MDE3NTAAMDAwMTc1MAAwMDAwMDAwMDAwMAAxNDUyNDc3MDQwMAAwMTIzMzUAIDUAAAAAAAAA'
      'AAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAA'
      'AAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAdXN0YXIAMDBkZXhvcgAA'
      'AAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAGRleG9yAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAA'
      'AAAAMDAwMDAwMAAwMDAwMDAwAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAA'
      'AAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAA'
      'AAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAA'
      'AAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAA'
      'AAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAA'
      'AAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAA'
      'AAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAA'
      'AAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAA'
      'AAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAA'
      'AAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAA'
      'AAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAA'
      'AAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAA'
      'AAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAA'
      'AAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAA'
      'AAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAA'
      'AAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAA'
      'AAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAA'
      'AAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAA'
      'AAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAA'
      'AAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAA'
      'AAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAA'
      'AAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAA'
      'AAAAAAAAAAAAAAAAAAAAAAAAAAAAAA==';

  final _controller = TextEditingController(text: _sampleBase64);

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    TarArchive? archive;
    var error = '';
    try {
      archive = inspectTarBase64(_controller.text);
    } on FormatException catch (caught) {
      error = caught.message;
    } on ArgumentError catch (caught) {
      error = '${caught.message}';
    }
    var summary = '';
    var entryLines = '';
    if (archive != null) {
      final regularCount = archive.entries
          .where((entry) => entry.isRegular)
          .length;
      final directoryCount = archive.entries
          .where((entry) => entry.isDirectory)
          .length;
      summary =
          'Entries: ${archive.entries.length} · '
          'Regular files: $regularCount · Directories: $directoryCount · '
          'Link entries: ${archive.entries.where((entry) => entry.isSymlink || entry.isHardLink).length}\n'
          'Metadata headers skipped: ${archive.metadataHeaders} · '
          'Regular payload: ${archive.totalPayloadBytes} bytes · '
          'End marker: ${archive.hasEndMarker ? 'yes' : 'no'}'
          '${archive.warnings.isEmpty ? '' : '\nWarnings: ${archive.warnings.join(' ')}'}';
      final lines = <String>[];
      for (var index = 0; index < archive.entries.length; index++) {
        final entry = archive.entries[index];
        final userInfo = entry.userName.isEmpty && entry.groupName.isEmpty
            ? '${entry.uid}:${entry.gid}'
            : '${entry.userName.isEmpty ? entry.uid : entry.userName}:'
                  '${entry.groupName.isEmpty ? entry.gid : entry.groupName}';
        final link = entry.linkName.isEmpty ? '' : ' → ${entry.linkName}';
        final device = entry.typeFlag == '3' || entry.typeFlag == '4'
            ? ' · device ${entry.devMajor}:${entry.devMinor}'
            : '';
        lines.add(
          '#${index + 1} ${entry.name}$link · ${entry.typeName} · '
          '${entry.size} bytes · mode ${_formatTarMode(entry.mode)} · '
          '$userInfo · ${_formatTarMtime(entry.mtimeSeconds)}$device · '
          '@${entry.headerOffset}',
        );
      }
      entryLines = lines.join('\n');
    }
    final report = '$summary\n$entryLines';
    return Scaffold(
      appBar: AppBar(title: const Text('TAR Archive Inspector')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text(
            'Inspect TAR archives from Base64: entry names, types, sizes, '
            'octal modes, owners, timestamps, links, checksums, PAX extended '
            'headers, and GNU long names are parsed offline.',
            style: theme.textTheme.bodyMedium,
          ),
          const SizedBox(height: 16),
          TextField(
            controller: _controller,
            minLines: 5,
            maxLines: 12,
            onChanged: (_) => setState(() {}),
            style: const TextStyle(fontFamily: 'monospace', fontSize: 12),
            decoration: const InputDecoration(
              labelText: 'TAR Base64',
              helperText: 'Base64 of a .tar file (max 500 KB).',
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
          if (archive != null) ...[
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
                            'TAR summary',
                            style: theme.textTheme.titleSmall?.copyWith(
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                        CopyButton(text: report),
                      ],
                    ),
                    const SizedBox(height: 8),
                    SelectableText(summary, style: theme.textTheme.bodySmall),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 12),
            Card(
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text(
                      'Entries (${archive.entries.length})',
                      style: theme.textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 8),
                    SelectableText(
                      entryLines,
                      style: const TextStyle(
                        fontFamily: 'monospace',
                        fontSize: 12,
                      ),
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
