import 'dart:convert';
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:flutter/material.dart';

import '../../../core/widgets/shared_widgets.dart';

const int sqliteMaxInputBytes = 1000000;
const int sqliteMaxBase64Characters = 2000000;
const int _sqliteMaxPages = 4096;
const int _sqliteMaxRecordBytes = 16 * 1024 * 1024;

const Map<int, String> _sqlitePageTypeNames = {
  0x02: 'Index interior',
  0x05: 'Table interior',
  0x0A: 'Index leaf',
  0x0D: 'Table leaf',
};

const Map<int, String> _sqliteEncodingNames = {
  0: 'Unspecified (UTF-8)',
  1: 'UTF-8',
  2: 'UTF-16le',
  3: 'UTF-16be',
};

class _SqliteVarint {
  const _SqliteVarint(this.value, this.next);

  final int value;
  final int next;
}

void _sqliteNeed(List<int> bytes, int offset, int length, String context) {
  if (offset < 0 || length < 0 || offset + length > bytes.length) {
    throw FormatException('SQLite $context is truncated or out of bounds.');
  }
}

int _sqliteU16(List<int> bytes, int offset, String context) {
  _sqliteNeed(bytes, offset, 2, context);
  return (bytes[offset] << 8) | bytes[offset + 1];
}

int _sqliteU32(List<int> bytes, int offset, String context) {
  _sqliteNeed(bytes, offset, 4, context);
  return (bytes[offset] << 24) |
      (bytes[offset + 1] << 16) |
      (bytes[offset + 2] << 8) |
      bytes[offset + 3];
}

_SqliteVarint _sqliteVarint(
  List<int> bytes,
  int offset,
  int limit,
  String context,
) {
  var value = 0;
  var cursor = offset;
  for (var index = 0; index < 8; index++) {
    if (cursor >= limit) {
      throw FormatException('SQLite $context varint is truncated.');
    }
    final byte = bytes[cursor++];
    value = (value << 7) | (byte & 0x7F);
    if (byte & 0x80 == 0) return _SqliteVarint(value, cursor);
  }
  if (cursor >= limit) {
    throw FormatException('SQLite $context varint is truncated.');
  }
  value = (value << 8) | bytes[cursor++];
  return _SqliteVarint(value, cursor);
}

String _sqliteDecodeText(List<int> bytes, int encoding) {
  if (encoding == 1 || encoding == 0) {
    return utf8.decode(bytes, allowMalformed: true);
  }
  if (bytes.length.isOdd) {
    throw const FormatException('SQLite UTF-16 text has an odd byte length.');
  }
  final units = <int>[];
  for (var index = 0; index < bytes.length; index += 2) {
    final first = bytes[index];
    final second = bytes[index + 1];
    units.add(encoding == 2 ? (second << 8) | first : (first << 8) | second);
  }
  return String.fromCharCodes(units);
}

int _sqliteLocalPayloadLength(int payloadLength, int usableSize) {
  final maxLocal = usableSize - 35;
  if (payloadLength <= maxLocal) return payloadLength;
  final minLocal = ((usableSize - 12) * 32 ~/ 255) - 23;
  final candidate = minLocal + ((payloadLength - minLocal) % (usableSize - 4));
  return candidate <= maxLocal ? candidate : minLocal;
}

class SqliteSchemaEntry {
  const SqliteSchemaEntry({
    required this.index,
    required this.type,
    required this.name,
    required this.tableName,
    required this.rootPage,
    required this.sql,
  });

  final int index;
  final String type;
  final String name;
  final String tableName;
  final int rootPage;
  final String sql;
}

class SqlitePageInfo {
  const SqlitePageInfo({
    required this.pageNumber,
    required this.type,
    required this.typeName,
    required this.cellCount,
    required this.headerOffset,
  });

  final int pageNumber;
  final int type;
  final String typeName;
  final int cellCount;
  final int headerOffset;

  bool get isBTreePage => _sqlitePageTypeNames.containsKey(type);
}

class SqliteInspection {
  const SqliteInspection({
    required this.fileSize,
    required this.pageSize,
    required this.reservedBytes,
    required this.writeVersion,
    required this.readVersion,
    required this.changeCounter,
    required this.headerPageCount,
    required this.actualPageCount,
    required this.headerPageCountValid,
    required this.freelistTrunkPage,
    required this.freelistPageCount,
    required this.schemaCookie,
    required this.schemaFormat,
    required this.defaultPageCacheSize,
    required this.largestRootPage,
    required this.textEncoding,
    required this.userVersion,
    required this.incrementalVacuumMode,
    required this.applicationId,
    required this.versionValidFor,
    required this.sqliteVersionNumber,
    required this.schemaEntries,
    required this.pages,
    required this.warnings,
  });

  final int fileSize;
  final int pageSize;
  final int reservedBytes;
  final int writeVersion;
  final int readVersion;
  final int changeCounter;
  final int headerPageCount;
  final int actualPageCount;
  final bool headerPageCountValid;
  final int freelistTrunkPage;
  final int freelistPageCount;
  final int schemaCookie;
  final int schemaFormat;
  final int defaultPageCacheSize;
  final int largestRootPage;
  final int textEncoding;
  final int userVersion;
  final int incrementalVacuumMode;
  final int applicationId;
  final int versionValidFor;
  final int sqliteVersionNumber;
  final List<SqliteSchemaEntry> schemaEntries;
  final List<SqlitePageInfo> pages;
  final List<String> warnings;

  int get usableSize => pageSize - reservedBytes;
  bool get isWal => readVersion == 2 || writeVersion == 2;
  String get encodingName =>
      _sqliteEncodingNames[textEncoding] ?? 'Unknown ($textEncoding)';
  String get writeVersionName => writeVersion == 2
      ? 'WAL'
      : writeVersion == 1
      ? 'Legacy rollback'
      : 'Unknown ($writeVersion)';
  String get readVersionName => readVersion == 2
      ? 'WAL'
      : readVersion == 1
      ? 'Legacy rollback'
      : 'Unknown ($readVersion)';
  String get applicationIdHex =>
      '0x${applicationId.toRadixString(16).padLeft(8, '0')}';
  String? get applicationIdText {
    final bytes = <int>[
      (applicationId >> 24) & 0xFF,
      (applicationId >> 16) & 0xFF,
      (applicationId >> 8) & 0xFF,
      applicationId & 0xFF,
    ];
    if (bytes.any((byte) => byte < 0x20 || byte > 0x7E)) return null;
    return String.fromCharCodes(bytes);
  }

  String get sqliteVersion {
    final value = sqliteVersionNumber;
    if (value <= 0) return 'unknown';
    final major = value ~/ 1000000;
    final minor = (value ~/ 1000) % 1000;
    final patch = value % 1000;
    return '$major.$minor.$patch';
  }

  int pageCountOfType(int type) =>
      pages.where((page) => page.type == type).length;
  int get btreePageCount => pages.where((page) => page.isBTreePage).length;
}

void _validateSqliteBytes(List<int> bytes) {
  if (bytes.isEmpty) {
    throw const FormatException('SQLite input is empty.');
  }
  if (bytes.length < 100) {
    throw const FormatException(
      'SQLite input is too short for the 100-byte database header.',
    );
  }
  if (bytes.length > sqliteMaxInputBytes) {
    throw ArgumentError(
      'SQLite input must be at most $sqliteMaxInputBytes bytes.',
    );
  }
  for (final byte in bytes) {
    if (byte < 0 || byte > 255) {
      throw ArgumentError('SQLite bytes must be between 0 and 255.');
    }
  }
}

List<int> _sqliteReadPayload(
  Uint8List bytes, {
  required int pageStart,
  required int pageSize,
  required int usableSize,
  required int contentOffset,
  required int payloadLength,
  required int actualPageCount,
  required Set<int> overflowVisited,
}) {
  final local = _sqliteLocalPayloadLength(payloadLength, usableSize);
  if (contentOffset + local > pageSize) {
    throw const FormatException('SQLite cell payload exceeds page bounds.');
  }
  final result = <int>[];
  if (payloadLength <= local) {
    result.addAll(
      bytes.sublist(
        pageStart + contentOffset,
        pageStart + contentOffset + payloadLength,
      ),
    );
    return result;
  }
  if (contentOffset + local + 4 > pageSize) {
    throw const FormatException('SQLite overflow pointer exceeds page bounds.');
  }
  result.addAll(
    bytes.sublist(pageStart + contentOffset, pageStart + contentOffset + local),
  );
  var overflowPage = _sqliteU32(
    bytes,
    pageStart + contentOffset + local,
    'overflow pointer',
  );
  var remaining = payloadLength - local;
  while (remaining > 0) {
    if (overflowPage < 1 || overflowPage > actualPageCount) {
      throw FormatException(
        'SQLite overflow page $overflowPage is out of range.',
      );
    }
    if (!overflowVisited.add(overflowPage)) {
      throw FormatException(
        'SQLite overflow chain contains a cycle at page $overflowPage.',
      );
    }
    final overflowStart = (overflowPage - 1) * pageSize;
    final nextPage = _sqliteU32(bytes, overflowStart, 'overflow page header');
    final available = usableSize - 4;
    final take = math.min(remaining, available);
    _sqliteNeed(bytes, overflowStart + 4, take, 'overflow page content');
    result.addAll(bytes.sublist(overflowStart + 4, overflowStart + 4 + take));
    remaining -= take;
    overflowPage = nextPage;
    if (remaining > 0 && overflowPage == 0) {
      throw const FormatException('SQLite overflow chain ends too early.');
    }
  }
  return result;
}

List<Object?> _sqliteDecodeRecord(List<int> payload, int encoding) {
  if (payload.isEmpty) {
    throw const FormatException('SQLite record payload is empty.');
  }
  final headerVarint = _sqliteVarint(
    payload,
    0,
    payload.length,
    'record header',
  );
  final headerLength = headerVarint.value;
  if (headerLength < headerVarint.next || headerLength > payload.length) {
    throw const FormatException('SQLite record header length is invalid.');
  }
  var position = headerVarint.next;
  final serialTypes = <int>[];
  while (position < headerLength) {
    final varint = _sqliteVarint(
      payload,
      position,
      headerLength,
      'serial type',
    );
    serialTypes.add(varint.value);
    position = varint.next;
  }
  if (position != headerLength) {
    throw const FormatException('SQLite record header overlaps data.');
  }
  final data = ByteData.sublistView(Uint8List.fromList(payload));
  var dataPosition = headerLength;
  final values = <Object?>[];
  for (final serialType in serialTypes) {
    if (serialType == 0) {
      values.add(null);
    } else if (serialType >= 1 && serialType <= 6) {
      const lengths = [0, 1, 2, 3, 4, 6, 8];
      final length = lengths[serialType];
      if (dataPosition + length > payload.length) {
        throw const FormatException('SQLite integer exceeds record payload.');
      }
      int value;
      if (length == 8) {
        value = data.getInt64(dataPosition, Endian.big);
      } else {
        value = 0;
        for (var index = 0; index < length; index++) {
          value = (value << 8) | payload[dataPosition + index];
        }
        final signBit = 1 << (length * 8 - 1);
        if (value & signBit != 0) value -= signBit << 1;
      }
      dataPosition += length;
      values.add(value);
    } else if (serialType == 7) {
      if (dataPosition + 8 > payload.length) {
        throw const FormatException('SQLite float exceeds record payload.');
      }
      values.add(data.getFloat64(dataPosition, Endian.big));
      dataPosition += 8;
    } else if (serialType == 8) {
      values.add(0);
    } else if (serialType == 9) {
      values.add(1);
    } else if (serialType == 10 || serialType == 11) {
      throw FormatException('SQLite reserved serial type $serialType found.');
    } else {
      final isText = serialType.isOdd;
      final length = isText ? (serialType - 13) ~/ 2 : (serialType - 12) ~/ 2;
      if (dataPosition + length > payload.length) {
        throw const FormatException(
          'SQLite column value exceeds record payload.',
        );
      }
      final slice = payload.sublist(dataPosition, dataPosition + length);
      dataPosition += length;
      values.add(
        isText ? _sqliteDecodeText(slice, encoding) : Uint8List.fromList(slice),
      );
    }
  }
  if (dataPosition != payload.length) {
    throw FormatException(
      'SQLite record has ${payload.length - dataPosition} trailing byte(s).',
    );
  }
  return values;
}

/// Parses a SQLite database file, including header, pages, and schema.
SqliteInspection parseSqliteBytes(List<int> input) {
  _validateSqliteBytes(input);
  final bytes = Uint8List.fromList(input);
  const magic = 'SQLite format 3\u0000';
  for (var index = 0; index < magic.length; index++) {
    if (bytes[index] != magic.codeUnitAt(index)) {
      throw const FormatException('Invalid SQLite header magic.');
    }
  }
  final pageSizeField = _sqliteU16(bytes, 16, 'page size');
  final pageSize = pageSizeField == 1 ? 65536 : pageSizeField;
  if (pageSize < 512 || pageSize > 65536 || (pageSize & (pageSize - 1)) != 0) {
    throw FormatException('Invalid SQLite page size $pageSize.');
  }
  final reservedBytes = bytes[20];
  if (reservedBytes >= pageSize) {
    throw const FormatException('SQLite reserved bytes exceed page size.');
  }
  final usableSize = pageSize - reservedBytes;
  if (usableSize < 480) {
    throw const FormatException('SQLite usable page size is too small.');
  }
  if (bytes.length < pageSize) {
    throw const FormatException('SQLite file is smaller than one full page.');
  }
  final warnings = <String>[];
  final writeVersion = bytes[18];
  final readVersion = bytes[19];
  if (writeVersion != 1 && writeVersion != 2) {
    warnings.add('Unexpected write format version $writeVersion.');
  }
  if (readVersion != 1 && readVersion != 2) {
    warnings.add('Unexpected read format version $readVersion.');
  }
  if (bytes[21] != 64 || bytes[22] != 32 || bytes[23] != 32) {
    warnings.add(
      'Non-default payload fractions ${bytes[21]}/${bytes[22]}/${bytes[23]}.',
    );
  }
  final changeCounter = _sqliteU32(bytes, 24, 'change counter');
  final headerPageCount = _sqliteU32(bytes, 28, 'database size');
  final freelistTrunkPage = _sqliteU32(bytes, 32, 'freelist trunk');
  final freelistPageCount = _sqliteU32(bytes, 36, 'freelist count');
  final schemaCookie = _sqliteU32(bytes, 40, 'schema cookie');
  final schemaFormat = _sqliteU32(bytes, 44, 'schema format');
  if (schemaFormat < 1 || schemaFormat > 4) {
    warnings.add('Unexpected schema format $schemaFormat.');
  }
  final defaultPageCacheSize = _sqliteU32(
    bytes,
    48,
    'default page cache',
  ).toSigned(32);
  final largestRootPage = _sqliteU32(bytes, 52, 'largest root page');
  final textEncoding = _sqliteU32(bytes, 56, 'text encoding');
  if (textEncoding > 3) {
    throw FormatException('Unsupported SQLite text encoding $textEncoding.');
  }
  final userVersion = _sqliteU32(bytes, 60, 'user version');
  final incrementalVacuumMode = _sqliteU32(bytes, 64, 'incremental vacuum');
  final applicationId = _sqliteU32(bytes, 68, 'application id');
  final versionValidFor = _sqliteU32(bytes, 92, 'version-valid-for');
  final sqliteVersionNumber = _sqliteU32(bytes, 96, 'SQLite version');
  final actualPageCount = bytes.length ~/ pageSize;
  if (actualPageCount > _sqliteMaxPages) {
    throw const FormatException('SQLite database contains too many pages.');
  }
  final trailing = bytes.length % pageSize;
  if (trailing != 0) {
    warnings.add('$trailing trailing byte(s) after the last complete page.');
  }
  final headerPageCountValid =
      changeCounter == versionValidFor && headerPageCount > 0;
  if (!headerPageCountValid) {
    warnings.add(
      'Header database size is not validated by the version-valid-for counter.',
    );
  } else if (headerPageCount != actualPageCount) {
    warnings.add(
      'Header declares $headerPageCount page(s), but the file contains '
      '$actualPageCount.',
    );
  }
  if (freelistPageCount > actualPageCount) {
    warnings.add('Freelist page count exceeds the actual page count.');
  }
  final pages = <SqlitePageInfo>[];
  for (var pageNumber = 1; pageNumber <= actualPageCount; pageNumber++) {
    final pageStart = (pageNumber - 1) * pageSize;
    final headerOffset = pageNumber == 1 ? 100 : 0;
    final typeOffset = pageStart + headerOffset;
    if (typeOffset >= bytes.length) {
      pages.add(
        SqlitePageInfo(
          pageNumber: pageNumber,
          type: -1,
          typeName: 'Truncated',
          cellCount: 0,
          headerOffset: headerOffset,
        ),
      );
      continue;
    }
    final pageType = bytes[typeOffset];
    final typeName = _sqlitePageTypeNames[pageType];
    if (typeName == null) {
      pages.add(
        SqlitePageInfo(
          pageNumber: pageNumber,
          type: -1,
          typeName: 'Other / overflow',
          cellCount: 0,
          headerOffset: headerOffset,
        ),
      );
      continue;
    }
    if (typeOffset + 8 > bytes.length) {
      throw const FormatException('SQLite page header exceeds file length.');
    }
    pages.add(
      SqlitePageInfo(
        pageNumber: pageNumber,
        type: pageType,
        typeName: typeName,
        cellCount: _sqliteU16(bytes, typeOffset + 3, 'page cell count'),
        headerOffset: headerOffset,
      ),
    );
  }
  final schemaEntries = <SqliteSchemaEntry>[];
  final visitedPages = <int>{};
  final overflowVisited = <int>{};

  void walkSchema(int pageNumber) {
    if (pageNumber < 1 || pageNumber > actualPageCount) {
      throw FormatException(
        'SQLite schema b-tree references page $pageNumber outside the file.',
      );
    }
    if (!visitedPages.add(pageNumber)) {
      throw FormatException(
        'SQLite schema b-tree contains a cycle at page $pageNumber.',
      );
    }
    final pageStart = (pageNumber - 1) * pageSize;
    final headerOffset = pageNumber == 1 ? 100 : 0;
    final header = pageStart + headerOffset;
    _sqliteNeed(bytes, header, 8, 'schema page header');
    final pageType = bytes[header];
    final cellCount = _sqliteU16(bytes, header + 3, 'schema cell count');
    if (cellCount > 65535) {
      throw const FormatException('SQLite schema page has too many cells.');
    }
    if (pageType == 0x0D) {
      final cellArrayStart = header + 8;
      _sqliteNeed(
        bytes,
        cellArrayStart,
        cellCount * 2,
        'schema cell pointer array',
      );
      for (var cellIndex = 0; cellIndex < cellCount; cellIndex++) {
        final cellOffset = _sqliteU16(
          bytes,
          cellArrayStart + cellIndex * 2,
          'schema cell pointer',
        );
        if (cellOffset >= pageSize) {
          throw const FormatException(
            'SQLite schema cell pointer is out of range.',
          );
        }
        final cellStart = pageStart + cellOffset;
        final payloadVarint = _sqliteVarint(
          bytes,
          cellStart,
          pageStart + pageSize,
          'schema payload length',
        );
        final rowidVarint = _sqliteVarint(
          bytes,
          payloadVarint.next,
          pageStart + pageSize,
          'schema rowid',
        );
        final payloadLength = payloadVarint.value;
        if (payloadLength > _sqliteMaxRecordBytes) {
          throw const FormatException('SQLite record payload is too large.');
        }
        final contentOffset = rowidVarint.next - pageStart;
        final payload = _sqliteReadPayload(
          bytes,
          pageStart: pageStart,
          pageSize: pageSize,
          usableSize: usableSize,
          contentOffset: contentOffset,
          payloadLength: payloadLength,
          actualPageCount: actualPageCount,
          overflowVisited: overflowVisited,
        );
        final values = _sqliteDecodeRecord(payload, textEncoding);
        if (values.length < 5 ||
            values[0] is! String ||
            values[1] is! String ||
            values[2] is! String ||
            values[3] is! int) {
          throw const FormatException(
            'SQLite sqlite_master record has an unexpected structure.',
          );
        }
        schemaEntries.add(
          SqliteSchemaEntry(
            index: schemaEntries.length + 1,
            type: values[0] as String,
            name: values[1] as String,
            tableName: values[2] as String,
            rootPage: values[3] as int,
            sql: values[4] is String ? values[4] as String : '',
          ),
        );
      }
    } else if (pageType == 0x05) {
      _sqliteNeed(bytes, header, 12, 'schema interior page header');
      final rightMostPage = _sqliteU32(
        bytes,
        header + 8,
        'right-most schema page',
      );
      final cellArrayStart = header + 12;
      _sqliteNeed(
        bytes,
        cellArrayStart,
        cellCount * 2,
        'schema interior cell pointers',
      );
      for (var cellIndex = 0; cellIndex < cellCount; cellIndex++) {
        final cellOffset = _sqliteU16(
          bytes,
          cellArrayStart + cellIndex * 2,
          'schema interior cell pointer',
        );
        if (cellOffset >= pageSize) {
          throw const FormatException(
            'SQLite schema interior cell pointer is out of range.',
          );
        }
        final cellStart = pageStart + cellOffset;
        final childPage = _sqliteU32(bytes, cellStart, 'schema child page');
        _sqliteVarint(
          bytes,
          cellStart + 4,
          pageStart + pageSize,
          'schema separator key',
        );
        walkSchema(childPage);
      }
      walkSchema(rightMostPage);
    } else {
      throw FormatException(
        'SQLite schema page $pageNumber is not a table b-tree page.',
      );
    }
  }

  walkSchema(1);
  return SqliteInspection(
    fileSize: bytes.length,
    pageSize: pageSize,
    reservedBytes: reservedBytes,
    writeVersion: writeVersion,
    readVersion: readVersion,
    changeCounter: changeCounter,
    headerPageCount: headerPageCount,
    actualPageCount: actualPageCount,
    headerPageCountValid: headerPageCountValid,
    freelistTrunkPage: freelistTrunkPage,
    freelistPageCount: freelistPageCount,
    schemaCookie: schemaCookie,
    schemaFormat: schemaFormat,
    defaultPageCacheSize: defaultPageCacheSize,
    largestRootPage: largestRootPage,
    textEncoding: textEncoding,
    userVersion: userVersion,
    incrementalVacuumMode: incrementalVacuumMode,
    applicationId: applicationId,
    versionValidFor: versionValidFor,
    sqliteVersionNumber: sqliteVersionNumber,
    schemaEntries: List<SqliteSchemaEntry>.unmodifiable(schemaEntries),
    pages: List<SqlitePageInfo>.unmodifiable(pages),
    warnings: List<String>.unmodifiable(warnings),
  );
}

String _cleanSqliteBase64(String input) {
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

/// Decodes Base64 SQLite bytes, accepting whitespace and data URLs.
Uint8List decodeSqliteBase64(String input) {
  if (input.length > sqliteMaxBase64Characters) {
    throw ArgumentError(
      'SQLite Base64 input must be at most $sqliteMaxBase64Characters characters.',
    );
  }
  final cleaned = _cleanSqliteBase64(input);
  if (cleaned.isEmpty) {
    throw const FormatException('SQLite Base64 input is required.');
  }
  List<int> decoded;
  try {
    decoded = base64Decode(cleaned);
  } on FormatException {
    throw const FormatException('Input is not valid Base64.');
  }
  return Uint8List.fromList(decoded);
}

/// Decodes Base64 SQLite data and inspects its header, pages, and schema.
SqliteInspection inspectSqliteBase64(String input) {
  return parseSqliteBytes(decodeSqliteBase64(input));
}

class SqliteInspectorScreen extends StatefulWidget {
  const SqliteInspectorScreen({super.key});

  @override
  State<SqliteInspectorScreen> createState() => _SqliteInspectorScreenState();
}

class _SqliteInspectorScreenState extends State<SqliteInspectorScreen> {
  static const String _sampleBase64 =
      'U1FMaXRlIGZvcm1hdCAzAAIAAQEAQCAgAAAACAAAAAUAAAAAAAAAAAAAAAUAAAAEAAAAAAAAAAAAAAABAAAAAAAAAABERVhSAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAIAC52iQUAAAAAAgAAAAAABQAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAANAAAAAQHkAAHkAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAGgEGABMXBxRBZGFhZG1pbkAjAAAAAAAA3q2+7w0AAAABAe0AAe0AAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAARAQUACSUJaGVsbG8gc3FsaXRlCgAAAAEB/AAB/AAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAMDCQkNAAAABAAdAAFnAMUAdwAdAAAATAMGFykXAWdpblgEBhUlJQh5dmlld2FjdGl2ZV91c2Vyc2FjdGl2ZV91c2Vyc0NSRUFURSBWSUVXIGFjdGl2ZV91c2VycyBBUyBTRUxFQ1QgaWQsIG5hbWUgRlJPTSB1c2Vyc0wDBhcpFwFnaW5kZXhpZHhfbm90ZXNfdXNlcm5vdGVzBENSRUFURSBJTkRFWCBpZHhfbm90ZXNfdXNlciBPTiBub3Rlcyh1c2VyX2lkKYEfAgcXFxcBgh10YWJsZW5vdGVzbm90ZXMDQ1JFQVRFIFRBQkxFIG5vdGVzKAogIGlkIElOVEVHRVIgUFJJTUFSWSBLRVksCiAgdXNlcl9pZCBJTlRFR0VSIE5PVCBOVUxMIFJFRkVSRU5DRVMgdXNlcnMoaWQpLAogIGJvZHkgVEVYVCwKICBhY3RpdmUgSU5URUdFUiBERUZBVUxUIDEKKYEWAQcXFxcBggt0YWJsZXVzZXJzdXNlcnMCQ1JFQVRFIFRBQkxFIHVzZXJzKAogIGlkIElOVEVHRVIgUFJJTUFSWSBLRVksCiAgbmFtZSBURVhUIE5PVCBOVUxMLAogIHJvbGUgVEVYVCBERUZBVUxUICdtZW1iZXInLAogIHNjb3JlIFJFQUwsCiAgYXZhdGFyIEJMT0IKKQ==';

  final _controller = TextEditingController(text: _sampleBase64);

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    SqliteInspection? info;
    var error = '';
    try {
      info = inspectSqliteBase64(_controller.text);
    } on FormatException catch (caught) {
      error = caught.message;
    } on ArgumentError catch (caught) {
      error = '${caught.message}';
    }
    var summary = '';
    var schemaLines = '';
    var pageLines = '';
    if (info != null) {
      final appText = info.applicationIdText;
      summary =
          'SQLite ${info.sqliteVersion} · page size ${info.pageSize} B · '
          'usable ${info.usableSize} B · reserved ${info.reservedBytes} B\n'
          'Pages: ${info.actualPageCount} actual · '
          '${info.headerPageCount} in header '
          '(${info.headerPageCountValid ? 'validated' : 'stale'}) · '
          'B-tree pages: ${info.btreePageCount}\n'
          'Write: ${info.writeVersionName} (${info.writeVersion}) · '
          'Read: ${info.readVersionName} (${info.readVersion}) · '
          'WAL: ${info.isWal ? 'yes' : 'no'} · '
          'Encoding: ${info.encodingName} · Schema format ${info.schemaFormat}\n'
          'Change counter ${info.changeCounter} · '
          'Schema cookie ${info.schemaCookie} · '
          'Version-valid-for ${info.versionValidFor}\n'
          'Freelist pages ${info.freelistPageCount} '
          '(trunk ${info.freelistTrunkPage}) · '
          'Largest root page ${info.largestRootPage} · '
          'User version ${info.userVersion} · '
          'Incremental vacuum ${info.incrementalVacuumMode} · '
          'Default cache ${info.defaultPageCacheSize}\n'
          'Application ID ${info.applicationIdHex}'
          '${appText == null ? '' : ' ($appText)'} · '
          'Schema entries: ${info.schemaEntries.length} · '
          'File: ${info.fileSize} bytes'
          '${info.warnings.isEmpty ? '' : '\nWarnings: ${info.warnings.join(' ')}'}';
      schemaLines = info.schemaEntries
          .map((entry) {
            final sql = entry.sql.replaceAll(RegExp(r'\s+'), ' ').trim();
            return '#${entry.index} ${entry.type} ${entry.name} · '
                'table ${entry.tableName} · root page ${entry.rootPage}'
                '${sql.isEmpty ? '' : ' · $sql'}';
          })
          .join('\n');
      pageLines = info.pages
          .map(
            (page) =>
                '#${page.pageNumber} ${page.typeName} · '
                '${page.cellCount} cell(s) · header @${page.headerOffset}',
          )
          .join('\n');
    }
    final report = [
      summary,
      if (schemaLines.isNotEmpty) 'Schema\n$schemaLines',
      if (pageLines.isNotEmpty) 'Pages\n$pageLines',
    ].join('\n\n');
    return Scaffold(
      appBar: AppBar(title: const Text('SQLite Database Inspector')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text(
            'Inspect SQLite database files from Base64: 100-byte header, page '
            'size and encoding, WAL/freelist metadata, page types, and '
            'sqlite_master schema records including overflow payloads.',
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
              labelText: 'SQLite Base64',
              helperText: 'Base64 of a SQLite .db file (max 1 MB).',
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
          if (info != null) ...[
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
                            'SQLite summary',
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
                      'Schema (${info.schemaEntries.length})',
                      style: theme.textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 8),
                    SelectableText(
                      schemaLines.isEmpty ? 'No schema entries.' : schemaLines,
                      style: const TextStyle(
                        fontFamily: 'monospace',
                        fontSize: 12,
                      ),
                    ),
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
                      'Pages (${info.pages.length})',
                      style: theme.textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 8),
                    SelectableText(
                      pageLines,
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
