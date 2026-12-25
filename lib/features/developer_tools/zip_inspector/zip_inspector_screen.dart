import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter/material.dart';

import '../../../core/widgets/shared_widgets.dart';

const int zipMaxInputBytes = 500000;
const int zipMaxBase64Characters = 1000000;
const int _zipMaxEntries = 20000;

const Map<int, String> _zipMethodNames = {
  0: 'Stored',
  1: 'Shrunk',
  2: 'Reduced (factor 1)',
  3: 'Reduced (factor 2)',
  4: 'Reduced (factor 3)',
  5: 'Reduced (factor 4)',
  6: 'Imploded',
  8: 'Deflated',
  9: 'Deflate64',
  12: 'Bzip2',
  14: 'LZMA',
  93: 'Zstandard',
  95: 'XZ',
  98: 'PPMd',
  99: 'AES encrypted',
};

int _zipU16(List<int> data, int offset) =>
    (data[offset] & 0xFF) | ((data[offset + 1] & 0xFF) << 8);

int _zipU32(List<int> data, int offset) =>
    (data[offset] & 0xFF) |
    ((data[offset + 1] & 0xFF) << 8) |
    ((data[offset + 2] & 0xFF) << 16) |
    ((data[offset + 3] & 0xFF) << 24);

int _zipU64(List<int> data, int offset) {
  final low = _zipU32(data, offset);
  final high = _zipU32(data, offset + 4);
  final value = (BigInt.from(high) << 32) | BigInt.from(low);
  if (value > BigInt.from(0x7FFFFFFFFFFFFFFF)) {
    throw const FormatException('ZIP64 value exceeds supported integer range.');
  }
  return value.toInt();
}

bool _zipSignature(List<int> data, int offset, List<int> signature) {
  if (offset < 0 || offset + signature.length > data.length) return false;
  for (var index = 0; index < signature.length; index++) {
    if ((data[offset + index] & 0xFF) != signature[index]) return false;
  }
  return true;
}

void _validateZipBytes(List<int> bytes) {
  if (bytes.isEmpty) {
    throw const FormatException('ZIP input is empty.');
  }
  if (bytes.length < 22) {
    throw const FormatException(
      'ZIP input is too short to contain an EOCD record.',
    );
  }
  if (bytes.length > zipMaxInputBytes) {
    throw ArgumentError('ZIP input must be at most $zipMaxInputBytes bytes.');
  }
  for (final byte in bytes) {
    if (byte < 0 || byte > 255) {
      throw ArgumentError('ZIP bytes must be between 0 and 255.');
    }
  }
}

class ZipExtraField {
  const ZipExtraField({required this.id, required this.data});

  final int id;
  final List<int> data;

  int get size => data.length;
}

class ZipEntry {
  const ZipEntry({
    required this.index,
    required this.name,
    required this.flags,
    required this.compressionMethod,
    required this.methodName,
    required this.versionMadeBy,
    required this.versionNeeded,
    required this.crc32,
    required this.compressedSize,
    required this.uncompressedSize,
    required this.localHeaderOffset,
    required this.dosTime,
    required this.dosDate,
    required this.modified,
    required this.comment,
    required this.diskNumberStart,
    required this.internalAttributes,
    required this.externalAttributes,
    required this.extraFields,
    required this.localHeaderValid,
  });

  final int index;
  final String name;
  final int flags;
  final int compressionMethod;
  final String methodName;
  final int versionMadeBy;
  final int versionNeeded;
  final int crc32;
  final int compressedSize;
  final int uncompressedSize;
  final int localHeaderOffset;
  final int dosTime;
  final int dosDate;
  final DateTime? modified;
  final String? comment;
  final int diskNumberStart;
  final int internalAttributes;
  final int externalAttributes;
  final List<ZipExtraField> extraFields;
  final bool localHeaderValid;

  bool get isEncrypted => (flags & 0x01) != 0;
  bool get hasDataDescriptor => (flags & 0x08) != 0;
  bool get isUtf8 => (flags & 0x800) != 0;
  bool get isDirectory =>
      name.endsWith('/') || (externalAttributes & 0x10) != 0;
  String get crc32Hex => crc32.toRadixString(16).padLeft(8, '0');
}

class ZipArchiveInfo {
  const ZipArchiveInfo({
    required this.fileSize,
    required this.entryCount,
    required this.centralDirectoryOffset,
    required this.centralDirectorySize,
    required this.comment,
    required this.isZip64,
    required this.entries,
    required this.warnings,
    required this.totalCompressedBytes,
    required this.totalUncompressedBytes,
  });

  final int fileSize;
  final int entryCount;
  final int centralDirectoryOffset;
  final int centralDirectorySize;
  final String comment;
  final bool isZip64;
  final List<ZipEntry> entries;
  final List<String> warnings;
  final int totalCompressedBytes;
  final int totalUncompressedBytes;

  int get fileCount => entries.where((entry) => !entry.isDirectory).length;
  int get directoryCount => entries.where((entry) => entry.isDirectory).length;

  double? get compressionRatio => totalUncompressedBytes == 0
      ? null
      : totalCompressedBytes / totalUncompressedBytes;
}

int _findZipEocd(List<int> bytes) {
  final minimum = bytes.length - 22 - 65535;
  final start = minimum < 0 ? 0 : minimum;
  var fallback = -1;
  for (var position = bytes.length - 22; position >= start; position--) {
    if (!_zipSignature(bytes, position, [0x50, 0x4B, 0x05, 0x06])) continue;
    final commentLength = _zipU16(bytes, position + 20);
    if (position + 22 + commentLength == bytes.length) return position;
    if (position + 22 + commentLength <= bytes.length && fallback < 0) {
      fallback = position;
    }
  }
  return fallback;
}

String _decodeZipText(List<int> bytes, bool utf8Flag) {
  if (utf8Flag) return utf8.decode(bytes, allowMalformed: true);
  try {
    return utf8.decode(bytes);
  } on FormatException {
    return latin1.decode(bytes);
  }
}

DateTime? _zipDosDateTime(int time, int date) {
  final year = 1980 + ((date >> 9) & 0x7F);
  final month = (date >> 5) & 0x0F;
  final day = date & 0x1F;
  final hour = (time >> 11) & 0x1F;
  final minute = (time >> 5) & 0x3F;
  final second = (time & 0x1F) * 2;
  if (month < 1 ||
      month > 12 ||
      day < 1 ||
      day > 31 ||
      hour > 23 ||
      minute > 59 ||
      second > 59) {
    return null;
  }
  final value = DateTime(year, month, day, hour, minute, second);
  if (value.year != year ||
      value.month != month ||
      value.day != day ||
      value.hour != hour ||
      value.minute != minute ||
      value.second != second) {
    return null;
  }
  return value;
}

List<ZipExtraField> _parseZipExtra(List<int> extra) {
  final fields = <ZipExtraField>[];
  var position = 0;
  while (position < extra.length) {
    if (extra.length - position < 4) {
      throw const FormatException('Truncated ZIP extra field header.');
    }
    final id = _zipU16(extra, position);
    final size = _zipU16(extra, position + 2);
    position += 4;
    if (position + size > extra.length) {
      throw const FormatException('ZIP extra field exceeds extra data.');
    }
    fields.add(
      ZipExtraField(
        id: id,
        data: List<int>.unmodifiable(extra.sublist(position, position + size)),
      ),
    );
    position += size;
  }
  return fields;
}

int _readZip64Extra(
  List<int> data,
  int position,
  int width, {
  required String label,
}) {
  if (position + width > data.length) {
    throw FormatException('ZIP64 extra field is missing $label.');
  }
  if (width == 8) return _zipU64(data, position);
  return _zipU32(data, position);
}

/// Inspects ZIP bytes directly.
ZipArchiveInfo inspectZipBytes(List<int> bytes) => parseZipBytes(bytes);

ZipArchiveInfo parseZipBytes(List<int> bytes) {
  _validateZipBytes(bytes);
  final warnings = <String>[];
  final eocdOffset = _findZipEocd(bytes);
  if (eocdOffset < 0) {
    throw const FormatException(
      'End of central directory record was not found.',
    );
  }
  final diskNumber = _zipU16(bytes, eocdOffset + 4);
  final cdStartDisk = _zipU16(bytes, eocdOffset + 6);
  final entriesOnDisk = _zipU16(bytes, eocdOffset + 8);
  final totalEntries16 = _zipU16(bytes, eocdOffset + 10);
  final cdSize32 = _zipU32(bytes, eocdOffset + 12);
  final cdOffset32 = _zipU32(bytes, eocdOffset + 16);
  final commentLength = _zipU16(bytes, eocdOffset + 20);
  final commentEnd = eocdOffset + 22 + commentLength;
  if (commentEnd > bytes.length) {
    throw const FormatException('ZIP archive comment exceeds file length.');
  }
  final comment = utf8.decode(
    bytes.sublist(eocdOffset + 22, commentEnd),
    allowMalformed: true,
  );
  if (commentEnd < bytes.length) {
    warnings.add(
      'Skipped ${bytes.length - commentEnd} trailing byte(s) after EOCD.',
    );
  }
  final needsZip64 =
      diskNumber == 0xFFFF ||
      cdStartDisk == 0xFFFF ||
      entriesOnDisk == 0xFFFF ||
      totalEntries16 == 0xFFFF ||
      cdSize32 == 0xFFFFFFFF ||
      cdOffset32 == 0xFFFFFFFF;
  var isZip64 = false;
  var entryCount = totalEntries16;
  var cdSize = cdSize32;
  var cdOffset = cdOffset32;
  if (needsZip64) {
    final locatorOffset = eocdOffset - 20;
    if (!_zipSignature(bytes, locatorOffset, [0x50, 0x4B, 0x06, 0x07])) {
      throw const FormatException(
        'ZIP64 archive is missing a valid ZIP64 EOCD locator.',
      );
    }
    final locatorDisk = _zipU32(bytes, locatorOffset + 4);
    final zip64EocdOffset = _zipU64(bytes, locatorOffset + 8);
    final totalDisks = _zipU32(bytes, locatorOffset + 16);
    if (locatorDisk != 0 || totalDisks != 1) {
      throw const FormatException(
        'Multi-disk ZIP64 archives are not supported.',
      );
    }
    if (zip64EocdOffset < 0 ||
        zip64EocdOffset + 56 > bytes.length ||
        !_zipSignature(bytes, zip64EocdOffset, [0x50, 0x4B, 0x06, 0x06])) {
      throw const FormatException(
        'Invalid ZIP64 end of central directory record.',
      );
    }
    final recordSize = _zipU64(bytes, zip64EocdOffset + 4);
    if (recordSize < 44) {
      throw const FormatException('Invalid ZIP64 EOCD record size.');
    }
    if (zip64EocdOffset + 12 + recordSize > bytes.length) {
      throw const FormatException(
        'ZIP64 EOCD record extends past the end of the file.',
      );
    }
    final zip64Disk = _zipU32(bytes, zip64EocdOffset + 16);
    final zip64CdDisk = _zipU32(bytes, zip64EocdOffset + 20);
    final zip64EntriesDisk = _zipU64(bytes, zip64EocdOffset + 24);
    final zip64Entries = _zipU64(bytes, zip64EocdOffset + 32);
    final zip64CdSize = _zipU64(bytes, zip64EocdOffset + 40);
    final zip64CdOffset = _zipU64(bytes, zip64EocdOffset + 48);
    if (zip64Disk != 0 || zip64CdDisk != 0) {
      throw const FormatException(
        'Multi-disk ZIP64 archives are not supported.',
      );
    }
    if (zip64EntriesDisk != zip64Entries) {
      warnings.add('ZIP64 entries-on-disk differs from total entries.');
    }
    entryCount = zip64Entries;
    cdSize = zip64CdSize;
    cdOffset = zip64CdOffset;
    isZip64 = true;
  } else {
    if (diskNumber != 0 || cdStartDisk != 0) {
      throw const FormatException('Multi-disk ZIP archives are not supported.');
    }
    if (entriesOnDisk != totalEntries16) {
      warnings.add('Entries-on-disk differs from total entries.');
    }
  }
  if (entryCount > _zipMaxEntries) {
    throw ArgumentError('ZIP contains more than $_zipMaxEntries entries.');
  }
  if (cdOffset < 0 ||
      cdOffset > bytes.length ||
      cdSize < 0 ||
      cdSize > bytes.length - cdOffset) {
    throw const FormatException(
      'Central directory offset or size is out of bounds.',
    );
  }
  final cdEnd = cdOffset + cdSize;
  if (cdEnd > eocdOffset) {
    throw const FormatException('Central directory overlaps the EOCD record.');
  }

  final entries = <ZipEntry>[];
  var position = cdOffset;
  for (var index = 0; index < entryCount; index++) {
    if (position + 46 > cdEnd || position + 46 > bytes.length) {
      throw FormatException(
        'Truncated ZIP central directory entry at offset $position.',
      );
    }
    if (!_zipSignature(bytes, position, [0x50, 0x4B, 0x01, 0x02])) {
      throw FormatException(
        'Invalid ZIP central directory signature at offset $position.',
      );
    }
    final versionMadeBy = _zipU16(bytes, position + 4);
    final versionNeeded = _zipU16(bytes, position + 6);
    final flags = _zipU16(bytes, position + 8);
    final method = _zipU16(bytes, position + 10);
    final dosTime = _zipU16(bytes, position + 12);
    final dosDate = _zipU16(bytes, position + 14);
    final crc32 = _zipU32(bytes, position + 16);
    var compressedSize = _zipU32(bytes, position + 20);
    var uncompressedSize = _zipU32(bytes, position + 24);
    final nameLength = _zipU16(bytes, position + 28);
    final extraLength = _zipU16(bytes, position + 30);
    final entryCommentLength = _zipU16(bytes, position + 32);
    var diskNumberStart = _zipU16(bytes, position + 34);
    final internalAttributes = _zipU16(bytes, position + 36);
    final externalAttributes = _zipU32(bytes, position + 38);
    var localHeaderOffset = _zipU32(bytes, position + 42);
    final entryEnd =
        position + 46 + nameLength + extraLength + entryCommentLength;
    if (entryEnd > cdEnd || entryEnd > bytes.length) {
      throw FormatException(
        'ZIP central directory entry at offset $position exceeds directory.',
      );
    }
    final nameBytes = bytes.sublist(position + 46, position + 46 + nameLength);
    final extraBytes = bytes.sublist(
      position + 46 + nameLength,
      position + 46 + nameLength + extraLength,
    );
    final commentBytes = bytes.sublist(
      position + 46 + nameLength + extraLength,
      entryEnd,
    );
    final extraFields = _parseZipExtra(extraBytes);
    final needsUncompressed = uncompressedSize == 0xFFFFFFFF;
    final needsCompressed = compressedSize == 0xFFFFFFFF;
    final needsOffset = localHeaderOffset == 0xFFFFFFFF;
    final needsDisk = diskNumberStart == 0xFFFF;
    if (needsUncompressed || needsCompressed || needsOffset || needsDisk) {
      ZipExtraField? zip64Extra;
      for (final field in extraFields) {
        if (field.id == 0x0001) {
          zip64Extra = field;
          break;
        }
      }
      if (zip64Extra == null) {
        throw const FormatException(
          'ZIP64 extra field is missing for sentinel entry sizes.',
        );
      }
      var cursor = 0;
      if (needsUncompressed) {
        uncompressedSize = _readZip64Extra(
          zip64Extra.data,
          cursor,
          8,
          label: 'uncompressed size',
        );
        cursor += 8;
      }
      if (needsCompressed) {
        compressedSize = _readZip64Extra(
          zip64Extra.data,
          cursor,
          8,
          label: 'compressed size',
        );
        cursor += 8;
      }
      if (needsOffset) {
        localHeaderOffset = _readZip64Extra(
          zip64Extra.data,
          cursor,
          8,
          label: 'local header offset',
        );
        cursor += 8;
      }
      if (needsDisk) {
        diskNumberStart = _readZip64Extra(
          zip64Extra.data,
          cursor,
          4,
          label: 'disk number',
        );
      }
    }
    if (diskNumberStart != 0) {
      throw const FormatException('Multi-disk ZIP entries are not supported.');
    }
    final name = _decodeZipText(nameBytes, (flags & 0x800) != 0);
    final entryComment = entryCommentLength == 0
        ? null
        : _decodeZipText(commentBytes, (flags & 0x800) != 0);
    final dataDescriptor = (flags & 0x08) != 0;

    var localHeaderValid = false;
    if (localHeaderOffset < 0 || localHeaderOffset + 30 > bytes.length) {
      warnings.add('Local header for "$name" is out of bounds.');
    } else if (!_zipSignature(bytes, localHeaderOffset, [
      0x50,
      0x4B,
      0x03,
      0x04,
    ])) {
      warnings.add('Local header signature for "$name" is invalid.');
    } else {
      final localFlags = _zipU16(bytes, localHeaderOffset + 6);
      final localMethod = _zipU16(bytes, localHeaderOffset + 8);
      final localCrc = _zipU32(bytes, localHeaderOffset + 14);
      final localCompressed = _zipU32(bytes, localHeaderOffset + 18);
      final localUncompressed = _zipU32(bytes, localHeaderOffset + 22);
      final localNameLength = _zipU16(bytes, localHeaderOffset + 26);
      final localExtraLength = _zipU16(bytes, localHeaderOffset + 28);
      final localNameOffset = localHeaderOffset + 30;
      final localExtraOffset = localNameOffset + localNameLength;
      final localDataOffset = localExtraOffset + localExtraLength;
      if (localDataOffset > bytes.length) {
        warnings.add('Local header for "$name" exceeds file length.');
      } else {
        localHeaderValid = true;
        if (localNameLength > 0 &&
            !_zipBytesEqual(
              bytes,
              localNameOffset,
              localNameLength,
              nameBytes,
            )) {
          warnings.add(
            'Local header filename differs from central directory for "$name".',
          );
        }
        if (!dataDescriptor) {
          if (localMethod != method) {
            warnings.add(
              'Local header compression method differs for "$name".',
            );
          }
          if (localFlags != flags) {
            warnings.add('Local header flags differ for "$name".');
          }
          if (localCrc != crc32) {
            warnings.add('Local header CRC differs for "$name".');
          }
          if (localCompressed != 0xFFFFFFFF &&
              localCompressed != compressedSize) {
            warnings.add('Local header compressed size differs for "$name".');
          }
          if (localUncompressed != 0xFFFFFFFF &&
              localUncompressed != uncompressedSize) {
            warnings.add('Local header uncompressed size differs for "$name".');
          }
        }
        if (compressedSize > bytes.length - localDataOffset) {
          warnings.add('Compressed data for "$name" exceeds file length.');
        }
      }
    }

    entries.add(
      ZipEntry(
        index: index + 1,
        name: name,
        flags: flags,
        compressionMethod: method,
        methodName: _zipMethodNames[method] ?? 'Method $method',
        versionMadeBy: versionMadeBy,
        versionNeeded: versionNeeded,
        crc32: crc32,
        compressedSize: compressedSize,
        uncompressedSize: uncompressedSize,
        localHeaderOffset: localHeaderOffset,
        dosTime: dosTime,
        dosDate: dosDate,
        modified: _zipDosDateTime(dosTime, dosDate),
        comment: entryComment,
        diskNumberStart: diskNumberStart,
        internalAttributes: internalAttributes,
        externalAttributes: externalAttributes,
        extraFields: List<ZipExtraField>.unmodifiable(extraFields),
        localHeaderValid: localHeaderValid,
      ),
    );
    position = entryEnd;
  }
  if (position < cdEnd) {
    warnings.add('Central directory has ${cdEnd - position} trailing byte(s).');
  }
  var totalCompressedBytes = 0;
  var totalUncompressedBytes = 0;
  for (final entry in entries) {
    totalCompressedBytes += entry.compressedSize;
    totalUncompressedBytes += entry.uncompressedSize;
  }
  return ZipArchiveInfo(
    fileSize: bytes.length,
    entryCount: entries.length,
    centralDirectoryOffset: cdOffset,
    centralDirectorySize: cdSize,
    comment: comment,
    isZip64: isZip64,
    entries: List<ZipEntry>.unmodifiable(entries),
    warnings: List<String>.unmodifiable(warnings),
    totalCompressedBytes: totalCompressedBytes,
    totalUncompressedBytes: totalUncompressedBytes,
  );
}

bool _zipBytesEqual(
  List<int> data,
  int offset,
  int length,
  List<int> expected,
) {
  if (length != expected.length) return false;
  if (offset < 0 || offset + length > data.length) return false;
  for (var index = 0; index < length; index++) {
    if ((data[offset + index] & 0xFF) != (expected[index] & 0xFF)) {
      return false;
    }
  }
  return true;
}

String _cleanZipBase64(String input) {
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

/// Decodes Base64 ZIP bytes, accepting whitespace and data URLs.
Uint8List decodeZipBase64(String input) {
  if (input.length > zipMaxBase64Characters) {
    throw ArgumentError(
      'ZIP Base64 input must be at most $zipMaxBase64Characters characters.',
    );
  }
  final cleaned = _cleanZipBase64(input);
  if (cleaned.isEmpty) {
    throw const FormatException('ZIP Base64 input is required.');
  }
  List<int> decoded;
  try {
    decoded = base64Decode(cleaned);
  } on FormatException {
    throw const FormatException('Input is not valid Base64.');
  }
  return Uint8List.fromList(decoded);
}

/// Decodes Base64 ZIP data and inspects its central directory.
ZipArchiveInfo inspectZipBase64(String input) {
  return parseZipBytes(decodeZipBase64(input));
}

class ZipInspectorScreen extends StatefulWidget {
  const ZipInspectorScreen({super.key});

  @override
  State<ZipInspectorScreen> createState() => _ZipInspectorScreenState();
}

class _ZipInspectorScreenState extends State<ZipInspectorScreen> {
  static const String _sampleBase64 =
      'UEsDBBQAAAAAAKqxbld3z7dcEAAAABAAAAAJAAAAaGVsbG8udHh0SGVsbG8gZnJvbSBaSVAhClBLAwQUAAAAAACqsW5XAAAAAAAAAAAAAAAABQAAAGRvY3MvUEsDBBQAAAAIAIMYIlhFbGspFQAAAFoAAAAOAAAAZG9jcy9ub3Rlcy50eHTzycxLVcjPS+XyATFKyvMhDCqIAABQSwMEFAAACAAAqrFuV3RygpwLAAAACwAAAAkAAABjYWbDqS50eHRVVEYtOCBuYW1lClBLAQIUAxQAAAAAAKqxbld3z7dcEAAAABAAAAAJAAAACAAAAAAAAACkAQAAAABoZWxsby50eHRncmVldGluZ1BLAQIUAxQAAAAAAKqxblcAAAAAAAAAAAAAAAAFAAAAAAAAAAAAEADtQTcAAABkb2NzL1BLAQIUAxQAAAAIAIMYIlhFbGspFQAAAFoAAAAOAAAAAAAAAAAAAACkAVoAAABkb2NzL25vdGVzLnR4dFBLAQIUAxQAAAgAAKqxbld0coKcCwAAAAsAAAAJAAAAAAAAAAAAAACkAZsAAABjYWbDqS50eHRQSwUGAAAAAAQABADlAAAAzQAAABAARGV4b3IgWklQIHNhbXBsZQ==';

  final _controller = TextEditingController(text: _sampleBase64);

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    ZipArchiveInfo? archive;
    var error = '';
    try {
      archive = inspectZipBase64(_controller.text);
    } on FormatException catch (caught) {
      error = caught.message;
    } on ArgumentError catch (caught) {
      error = '${caught.message}';
    }
    var summary = '';
    var entryLines = '';
    if (archive != null) {
      final ratio = archive.compressionRatio;
      final ratioText = ratio == null
          ? 'n/a'
          : '${(ratio * 100).toStringAsFixed(1)}%';
      summary =
          'Entries: ${archive.entryCount} · Files: ${archive.fileCount} · '
          'Directories: ${archive.directoryCount} · '
          'ZIP64: ${archive.isZip64 ? 'yes' : 'no'}\n'
          'Compressed: ${archive.totalCompressedBytes} bytes · '
          'Uncompressed: ${archive.totalUncompressedBytes} bytes · '
          'Ratio: $ratioText\n'
          'Central directory @${archive.centralDirectoryOffset} '
          '(${archive.centralDirectorySize} bytes) · '
          'File: ${archive.fileSize} bytes'
          '${archive.comment.isEmpty ? '' : '\nComment: ${archive.comment}'}'
          '${archive.warnings.isEmpty ? '' : '\nWarnings: ${archive.warnings.join(' ')}'}';
      final lines = <String>[];
      final limit = archive.entries.length > 200 ? 200 : archive.entries.length;
      for (var index = 0; index < limit; index++) {
        final entry = archive.entries[index];
        final date = entry.modified == null
            ? 'unknown date'
            : '${entry.modified!.year.toString().padLeft(4, '0')}-'
                  '${entry.modified!.month.toString().padLeft(2, '0')}-'
                  '${entry.modified!.day.toString().padLeft(2, '0')} '
                  '${entry.modified!.hour.toString().padLeft(2, '0')}:'
                  '${entry.modified!.minute.toString().padLeft(2, '0')}:'
                  '${entry.modified!.second.toString().padLeft(2, '0')}';
        final flags = <String>[
          if (entry.isDirectory) 'dir',
          if (entry.isEncrypted) 'encrypted',
          if (entry.hasDataDescriptor) 'data descriptor',
          if (entry.isUtf8) 'UTF-8',
          if (!entry.localHeaderValid) 'local header issue',
        ];
        final extras = entry.extraFields.isEmpty
            ? ''
            : ' · extra ${entry.extraFields.map((field) => '0x${field.id.toRadixString(16).padLeft(4, '0')}(${field.size})').join(',')}';
        lines.add(
          '#${entry.index} ${entry.name} · ${entry.methodName} · '
          '${entry.compressedSize} B → ${entry.uncompressedSize} B · '
          'CRC ${entry.crc32Hex} · $date · local @${entry.localHeaderOffset}'
          '${flags.isEmpty ? '' : ' · ${flags.join(', ')}'}'
          '${entry.comment == null ? '' : ' · comment: ${entry.comment}'}'
          '$extras',
        );
      }
      if (archive.entries.length > limit) {
        lines.add(
          '… ${archive.entries.length - limit} additional entry(s) omitted.',
        );
      }
      entryLines = lines.join('\n');
    }
    final report = '$summary\n$entryLines';
    return Scaffold(
      appBar: AppBar(title: const Text('ZIP Archive Inspector')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text(
            'Inspect ZIP archives from Base64: EOCD comment, central directory '
            'entries, methods, CRC checksums, sizes, DOS timestamps, UTF-8 '
            'flags, extra fields, ZIP64 records, and local header consistency.',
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
              labelText: 'ZIP Base64',
              helperText: 'Base64 of a .zip file (max 500 KB).',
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
                            'ZIP summary',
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
                      'Entries (${archive.entryCount})',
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
