import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter/material.dart';

import '../../../core/widgets/shared_widgets.dart';

const int cfbMaxInputBytes = 5000000;
const int cfbMaxBase64Characters = 10000000;

const int _cfbFreeSect = 0xFFFFFFFF;
const int _cfbEndOfChain = 0xFFFFFFFE;
const int _cfbFatSect = 0xFFFFFFFD;
const int _cfbDifatSect = 0xFFFFFFFC;

int _cfbU16(List<int> bytes, int offset) {
  if (offset < 0 || offset + 2 > bytes.length) {
    throw const FormatException('CFB data is truncated.');
  }
  return bytes[offset] | (bytes[offset + 1] << 8);
}

int _cfbU32(List<int> bytes, int offset) {
  if (offset < 0 || offset + 4 > bytes.length) {
    throw const FormatException('CFB data is truncated.');
  }
  return bytes[offset] |
      (bytes[offset + 1] << 8) |
      (bytes[offset + 2] << 16) |
      (bytes[offset + 3] << 24);
}

int _cfbU64(List<int> bytes, int offset) {
  final low = _cfbU32(bytes, offset);
  final high = _cfbU32(bytes, offset + 4);
  return low + high * 4294967296;
}

String _cfbHexBytes(List<int> bytes) {
  final buffer = StringBuffer();
  for (final byte in bytes) {
    buffer.write(byte.toRadixString(16).padLeft(2, '0'));
  }
  return buffer.toString();
}

bool _cfbIsSpecial(int value) =>
    value == _cfbFreeSect ||
    value == _cfbEndOfChain ||
    value == _cfbFatSect ||
    value == _cfbDifatSect;

DateTime? _cfbFileTime(int value) {
  if (value == 0) return null;
  final microseconds = value ~/ 10 - 11644473600 * 1000000;
  if (microseconds < -11644473600 * 1000000) return null;
  return DateTime.fromMicrosecondsSinceEpoch(microseconds, isUtc: true);
}

String _cfbFormatTime(DateTime? value) {
  if (value == null) return '(not set)';
  return value.toIso8601String();
}

String _cfbTypeName(int objectType) {
  return switch (objectType) {
    1 => 'Storage',
    2 => 'Stream',
    3 => 'Lock bytes',
    4 => 'Property',
    5 => 'Root storage',
    _ => 'Unused',
  };
}

String? _cfbClsid(List<int> bytes) {
  var nonZero = false;
  for (final byte in bytes) {
    if (byte != 0) {
      nonZero = true;
      break;
    }
  }
  if (!nonZero) return null;
  final hex = _cfbHexBytes(bytes);
  return '${hex.substring(0, 8)}-${hex.substring(8, 12)}-'
      '${hex.substring(12, 16)}-${hex.substring(16, 20)}-'
      '${hex.substring(20)}';
}

class CfbDirectoryEntry {
  const CfbDirectoryEntry({
    required this.index,
    required this.name,
    required this.objectType,
    required this.typeName,
    required this.colorFlag,
    required this.leftSibling,
    required this.rightSibling,
    required this.childId,
    required this.clsid,
    required this.stateBits,
    required this.createdAt,
    required this.modifiedAt,
    required this.startSector,
    required this.streamSize,
  });

  final int index;
  final String name;
  final int objectType;
  final String typeName;
  final int colorFlag;
  final int leftSibling;
  final int rightSibling;
  final int childId;
  final String? clsid;
  final int stateBits;
  final DateTime? createdAt;
  final DateTime? modifiedAt;
  final int startSector;
  final int streamSize;

  String get colorName => colorFlag == 0 ? 'Red' : 'Black';
}

class CfbStreamInfo {
  const CfbStreamInfo({
    required this.name,
    required this.directoryIndex,
    required this.sizeBytes,
    required this.startSector,
    required this.isMini,
    required this.sectorIds,
    required this.allocatedBytes,
  });

  final String name;
  final int directoryIndex;
  final int sizeBytes;
  final int startSector;
  final bool isMini;
  final List<int> sectorIds;
  final int allocatedBytes;

  int get sectorCount => sectorIds.length;
  String get storageKind => isMini ? 'MiniFAT' : 'FAT';
}

class CfbInfo {
  const CfbInfo({
    required this.fileSize,
    required this.majorVersion,
    required this.minorVersion,
    required this.byteOrder,
    required this.sectorShift,
    required this.miniSectorShift,
    required this.sectorSize,
    required this.miniSectorSize,
    required this.sectorCount,
    required this.fatSectorIds,
    required this.difatSectorIds,
    required this.firstDirSector,
    required this.transactionSignature,
    required this.miniStreamCutoff,
    required this.miniFatSectorIds,
    required this.miniFatEntryCount,
    required this.miniStreamBytes,
    required this.miniStreamSectorIds,
    required this.directorySectorIds,
    required this.directoryEntries,
    required this.streams,
    required this.warnings,
  });

  final int fileSize;
  final int majorVersion;
  final int minorVersion;
  final int byteOrder;
  final int sectorShift;
  final int miniSectorShift;
  final int sectorSize;
  final int miniSectorSize;
  final int sectorCount;
  final List<int> fatSectorIds;
  final List<int> difatSectorIds;
  final int firstDirSector;
  final int transactionSignature;
  final int miniStreamCutoff;
  final List<int> miniFatSectorIds;
  final int miniFatEntryCount;
  final int miniStreamBytes;
  final List<int> miniStreamSectorIds;
  final List<int> directorySectorIds;
  final List<CfbDirectoryEntry> directoryEntries;
  final List<CfbStreamInfo> streams;
  final List<String> warnings;

  int get storageCount =>
      directoryEntries.where((entry) => entry.objectType == 1).length;
  int get rootCount =>
      directoryEntries.where((entry) => entry.objectType == 5).length;
}

List<int> _cfbReadChain({
  required int startSector,
  required List<int> allocationTable,
  required int maxSectors,
  required String label,
  required bool allowEndOnStart,
}) {
  if (startSector == _cfbEndOfChain) {
    if (allowEndOnStart) return const <int>[];
    throw FormatException('$label has no sector chain.');
  }
  if (startSector < 0 || startSector >= maxSectors) {
    throw FormatException('$label starts at invalid sector $startSector.');
  }
  final sectors = <int>[];
  final seen = <int>{};
  var current = startSector;
  while (current != _cfbEndOfChain) {
    if (current < 0 || current >= maxSectors) {
      throw FormatException('$label references invalid sector $current.');
    }
    if (!seen.add(current)) {
      throw FormatException('$label has a circular sector chain.');
    }
    if (sectors.length >= maxSectors) {
      throw FormatException('$label sector chain is too long.');
    }
    sectors.add(current);
    final next = allocationTable[current];
    if (next == _cfbEndOfChain) break;
    if (_cfbIsSpecial(next)) {
      throw FormatException(
        '$label chain breaks at sector $current (marker 0x${next.toRadixString(16)}).',
      );
    }
    current = next;
  }
  return sectors;
}

/// Parses an OLE2 / Compound File Binary container.
CfbInfo parseCfbBytes(List<int> input) {
  if (input.isEmpty) {
    throw const FormatException('CFB input is empty.');
  }
  if (input.length < 512) {
    throw const FormatException(
      'CFB input is too short for its 512-byte header.',
    );
  }
  if (input.length > cfbMaxInputBytes) {
    throw ArgumentError('CFB input must be at most $cfbMaxInputBytes bytes.');
  }
  for (final byte in input) {
    if (byte < 0 || byte > 255) {
      throw ArgumentError('CFB bytes must be between 0 and 255.');
    }
  }
  final bytes = Uint8List.fromList(input);
  const signature = [0xD0, 0xCF, 0x11, 0xE0, 0xA1, 0xB1, 0x1A, 0xE1];
  for (var index = 0; index < signature.length; index++) {
    if (bytes[index] != signature[index]) {
      throw const FormatException('Invalid CFB signature.');
    }
  }
  final minorVersion = _cfbU16(bytes, 24);
  final majorVersion = _cfbU16(bytes, 26);
  final byteOrder = _cfbU16(bytes, 28);
  if (byteOrder != 0xFFFE) {
    throw FormatException(
      'Unsupported CFB byte order 0x${byteOrder.toRadixString(16)}.',
    );
  }
  if (majorVersion != 3 && majorVersion != 4) {
    throw FormatException('Unsupported CFB major version $majorVersion.');
  }
  final sectorShift = _cfbU16(bytes, 30);
  final miniSectorShift = _cfbU16(bytes, 32);
  final expectedSectorShift = majorVersion == 3 ? 9 : 12;
  if (sectorShift != expectedSectorShift) {
    throw FormatException(
      'CFB v$majorVersion requires sector shift $expectedSectorShift, got $sectorShift.',
    );
  }
  if (miniSectorShift != 6) {
    throw FormatException(
      'Unsupported CFB mini sector shift $miniSectorShift; expected 6.',
    );
  }
  final sectorSize = 1 << sectorShift;
  final miniSectorSize = 1 << miniSectorShift;
  final numDirectorySectors = _cfbU32(bytes, 40);
  final numFatSectors = _cfbU32(bytes, 44);
  final firstDirSector = _cfbU32(bytes, 48);
  final transactionSignature = _cfbU32(bytes, 52);
  final miniStreamCutoff = _cfbU32(bytes, 56);
  final firstMiniFatSector = _cfbU32(bytes, 60);
  final numMiniFatSectors = _cfbU32(bytes, 64);
  final firstDifatSector = _cfbU32(bytes, 68);
  final numDifatSectors = _cfbU32(bytes, 72);
  if (bytes.length < sectorSize) {
    throw const FormatException('CFB file has no sector storage after header.');
  }
  final sectorCount = bytes.length ~/ sectorSize - 1;
  if (sectorCount <= 0) {
    throw const FormatException('CFB file contains no data sectors.');
  }
  if (numFatSectors == 0) {
    throw const FormatException('CFB header declares no FAT sectors.');
  }
  if (numFatSectors > sectorCount) {
    throw FormatException(
      'CFB header declares $numFatSectors FAT sectors but file has $sectorCount.',
    );
  }
  if (firstDirSector == _cfbEndOfChain ||
      firstDirSector == _cfbFreeSect ||
      firstDirSector >= sectorCount) {
    throw const FormatException('CFB first directory sector is invalid.');
  }
  if (miniStreamCutoff < miniSectorSize) {
    throw FormatException('Invalid CFB mini stream cutoff $miniStreamCutoff.');
  }
  final warnings = <String>[];
  if (bytes.length % sectorSize != 0) {
    warnings.add(
      '${bytes.length % sectorSize} trailing byte(s) after the last full sector.',
    );
  }
  if (majorVersion == 3 && numDirectorySectors != 0) {
    warnings.add('CFB v3 header has non-zero directory sector count.');
  }

  final fatSectorIds = <int>[];
  final fatSeen = <int>{};
  void addFatSector(int id, String source) {
    if (id == _cfbFreeSect || id == _cfbEndOfChain) return;
    if (id >= sectorCount) {
      throw FormatException('$source references FAT sector $id outside file.');
    }
    if (!fatSeen.add(id)) {
      throw FormatException('$source lists FAT sector $id more than once.');
    }
    fatSectorIds.add(id);
  }

  final headerDifatCount = numFatSectors < 109 ? numFatSectors : 109;
  for (var index = 0; index < headerDifatCount; index++) {
    addFatSector(_cfbU32(bytes, 76 + index * 4), 'Header DIFAT');
  }
  final difatSectorIds = <int>[];
  if (fatSectorIds.length < numFatSectors) {
    if (firstDifatSector == _cfbEndOfChain ||
        firstDifatSector == _cfbFreeSect ||
        firstDifatSector >= sectorCount) {
      throw const FormatException(
        'CFB DIFAT chain is missing or starts at an invalid sector.',
      );
    }
    final entriesPerSector = sectorSize ~/ 4;
    final seenDifat = <int>{};
    var current = firstDifatSector;
    while (fatSectorIds.length < numFatSectors) {
      if (current == _cfbEndOfChain) {
        throw const FormatException('CFB DIFAT chain ended too early.');
      }
      if (current < 0 || current >= sectorCount) {
        throw FormatException('CFB DIFAT references invalid sector $current.');
      }
      if (!seenDifat.add(current)) {
        throw const FormatException('CFB DIFAT chain has a cycle.');
      }
      if (difatSectorIds.length > numDifatSectors + 1) {
        throw const FormatException('CFB DIFAT chain is longer than declared.');
      }
      difatSectorIds.add(current);
      final offset = (current + 1) * sectorSize;
      for (var slot = 0; slot < entriesPerSector - 1; slot++) {
        if (fatSectorIds.length >= numFatSectors) break;
        addFatSector(
          _cfbU32(bytes, offset + slot * 4),
          'DIFAT sector $current',
        );
      }
      current = _cfbU32(bytes, offset + (entriesPerSector - 1) * 4);
    }
    if (current != _cfbEndOfChain) {
      warnings.add('CFB DIFAT chain continues past the declared FAT sectors.');
    }
  } else if (firstDifatSector != _cfbEndOfChain &&
      firstDifatSector != _cfbFreeSect) {
    warnings.add('CFB header points to a DIFAT chain that is not needed.');
  }
  if (fatSectorIds.length != numFatSectors) {
    throw FormatException(
      'CFB header declares $numFatSectors FAT sectors but only '
      '${fatSectorIds.length} were found.',
    );
  }

  final entriesPerFatSector = sectorSize ~/ 4;
  final fat = <int>[];
  for (final fatSectorId in fatSectorIds) {
    final offset = (fatSectorId + 1) * sectorSize;
    if (offset + sectorSize > bytes.length) {
      throw FormatException('CFB FAT sector $fatSectorId is truncated.');
    }
    for (var slot = 0; slot < entriesPerFatSector; slot++) {
      fat.add(_cfbU32(bytes, offset + slot * 4));
    }
  }
  for (final fatSectorId in fatSectorIds) {
    if (fatSectorId >= fat.length || fat[fatSectorId] != _cfbFatSect) {
      throw FormatException(
        'CFB FAT sector $fatSectorId is not marked FATSECT in the FAT.',
      );
    }
  }

  final directorySectorIds = _cfbReadChain(
    startSector: firstDirSector,
    allocationTable: fat,
    maxSectors: sectorCount,
    label: 'Directory',
    allowEndOnStart: false,
  );
  if (directorySectorIds.isEmpty) {
    throw const FormatException('CFB directory chain is empty.');
  }
  final directoryBytes = BytesBuilder(copy: false);
  for (final sectorId in directorySectorIds) {
    final offset = (sectorId + 1) * sectorSize;
    if (offset + sectorSize > bytes.length) {
      throw FormatException('CFB directory sector $sectorId is truncated.');
    }
    directoryBytes.add(bytes.sublist(offset, offset + sectorSize));
  }
  final dirBytes = directoryBytes.toBytes();
  final directoryEntries = <CfbDirectoryEntry>[];
  for (var offset = 0; offset + 128 <= dirBytes.length; offset += 128) {
    final objectType = dirBytes[offset + 66];
    final nameLength = _cfbU16(dirBytes, offset + 64);
    if (objectType == 0 && nameLength == 0) continue;
    if (objectType < 1 || objectType > 5) {
      throw FormatException(
        'Invalid CFB directory entry type $objectType at offset $offset.',
      );
    }
    if (nameLength < 2 || nameLength > 64 || nameLength.isOdd) {
      throw FormatException(
        'Invalid CFB directory entry name length $nameLength.',
      );
    }
    final codeUnits = <int>[];
    for (var pos = 0; pos + 1 < nameLength - 1; pos += 2) {
      final unit = dirBytes[offset + pos] | (dirBytes[offset + pos + 1] << 8);
      if (unit == 0) break;
      codeUnits.add(unit);
    }
    final name = String.fromCharCodes(codeUnits);
    if (name.isEmpty) {
      throw FormatException(
        'CFB directory entry at offset $offset has no name.',
      );
    }
    final colorFlag = dirBytes[offset + 67];
    if (colorFlag > 1) {
      throw FormatException(
        'Invalid CFB directory entry color flag $colorFlag for "$name".',
      );
    }
    final startSector = _cfbU32(dirBytes, offset + 116);
    final rawSize = _cfbU64(dirBytes, offset + 120);
    final streamSize = majorVersion == 3 ? rawSize & 0xFFFFFFFF : rawSize;
    directoryEntries.add(
      CfbDirectoryEntry(
        index: directoryEntries.length,
        name: name,
        objectType: objectType,
        typeName: _cfbTypeName(objectType),
        colorFlag: colorFlag,
        leftSibling: _cfbU32(dirBytes, offset + 68),
        rightSibling: _cfbU32(dirBytes, offset + 72),
        childId: _cfbU32(dirBytes, offset + 76),
        clsid: _cfbClsid(dirBytes.sublist(offset + 80, offset + 96)),
        stateBits: _cfbU32(dirBytes, offset + 96),
        createdAt: _cfbFileTime(_cfbU64(dirBytes, offset + 100)),
        modifiedAt: _cfbFileTime(_cfbU64(dirBytes, offset + 108)),
        startSector: startSector,
        streamSize: streamSize,
      ),
    );
  }
  if (directoryEntries.isEmpty) {
    throw const FormatException('CFB directory contains no entries.');
  }
  final rootEntries = directoryEntries
      .where((entry) => entry.objectType == 5)
      .toList();
  if (rootEntries.length != 1) {
    throw const FormatException(
      'CFB directory must contain exactly one Root Entry.',
    );
  }
  final root = rootEntries.first;

  final miniFatSectorIds = <int>[];
  final miniFat = <int>[];
  if (numMiniFatSectors > 0) {
    if (firstMiniFatSector == _cfbEndOfChain ||
        firstMiniFatSector == _cfbFreeSect ||
        firstMiniFatSector >= sectorCount) {
      throw const FormatException('CFB mini FAT start sector is invalid.');
    }
    final chain = _cfbReadChain(
      startSector: firstMiniFatSector,
      allocationTable: fat,
      maxSectors: sectorCount,
      label: 'MiniFAT',
      allowEndOnStart: false,
    );
    if (chain.length < numMiniFatSectors) {
      throw FormatException(
        'CFB mini FAT chain has ${chain.length} sector(s), '
        'expected $numMiniFatSectors.',
      );
    }
    if (chain.length > numMiniFatSectors) {
      warnings.add(
        'CFB mini FAT chain has ${chain.length} sectors, header declares '
        '$numMiniFatSectors.',
      );
    }
    for (var index = 0; index < numMiniFatSectors; index++) {
      final sectorId = chain[index];
      miniFatSectorIds.add(sectorId);
      final offset = (sectorId + 1) * sectorSize;
      if (offset + sectorSize > bytes.length) {
        throw FormatException('CFB mini FAT sector $sectorId is truncated.');
      }
      for (var slot = 0; slot < entriesPerFatSector; slot++) {
        miniFat.add(_cfbU32(bytes, offset + slot * 4));
      }
    }
  } else if (firstMiniFatSector != _cfbEndOfChain &&
      firstMiniFatSector != _cfbFreeSect) {
    warnings.add('CFB header has a mini FAT start but zero mini FAT sectors.');
  }

  var miniStreamBytes = 0;
  var miniStreamSectorIds = <int>[];
  var miniStream = <int>[];
  if (root.streamSize > 0) {
    miniStreamSectorIds = _cfbReadChain(
      startSector: root.startSector,
      allocationTable: fat,
      maxSectors: sectorCount,
      label: 'Root mini stream',
      allowEndOnStart: false,
    );
    final capacity = miniStreamSectorIds.length * sectorSize;
    if (root.streamSize > capacity) {
      throw FormatException(
        'CFB mini stream size ${root.streamSize} exceeds chain capacity '
        '$capacity.',
      );
    }
    final builder = BytesBuilder(copy: false);
    for (final sectorId in miniStreamSectorIds) {
      final offset = (sectorId + 1) * sectorSize;
      if (offset + sectorSize > bytes.length) {
        throw FormatException('CFB mini stream sector $sectorId is truncated.');
      }
      builder.add(bytes.sublist(offset, offset + sectorSize));
    }
    miniStream = builder.toBytes().sublist(0, root.streamSize);
    miniStreamBytes = root.streamSize;
  } else if (root.startSector != _cfbEndOfChain &&
      root.startSector != _cfbFreeSect) {
    warnings.add('CFB root mini stream has start sector but zero size.');
  }
  final miniSectorCount = miniStream.length ~/ miniSectorSize;

  final streams = <CfbStreamInfo>[];
  for (final entry in directoryEntries) {
    if (entry.objectType != 2) continue;
    final isMini = entry.streamSize < miniStreamCutoff;
    List<int> chain;
    int unitSize;
    if (entry.streamSize == 0) {
      if (entry.startSector != _cfbEndOfChain &&
          entry.startSector != _cfbFreeSect) {
        warnings.add(
          'Stream "${entry.name}" is empty but has start sector '
          '${entry.startSector}.',
        );
      }
      chain = const <int>[];
      unitSize = isMini ? miniSectorSize : sectorSize;
    } else if (isMini) {
      if (miniFat.isEmpty) {
        throw FormatException(
          'Mini stream "${entry.name}" requires a mini FAT chain.',
        );
      }
      if (entry.startSector >= miniSectorCount &&
          entry.startSector != _cfbEndOfChain) {
        throw FormatException(
          'Mini stream "${entry.name}" references mini sector '
          '${entry.startSector} outside ${miniStream.length}-byte mini stream.',
        );
      }
      chain = _cfbReadChain(
        startSector: entry.startSector,
        allocationTable: miniFat,
        maxSectors: miniSectorCount,
        label: 'Mini stream "${entry.name}"',
        allowEndOnStart: entry.streamSize == 0,
      );
      unitSize = miniSectorSize;
      final capacity = chain.length * miniSectorSize;
      if (entry.streamSize > capacity) {
        throw FormatException(
          'Mini stream "${entry.name}" size ${entry.streamSize} exceeds '
          'chain capacity $capacity.',
        );
      }
    } else {
      chain = _cfbReadChain(
        startSector: entry.startSector,
        allocationTable: fat,
        maxSectors: sectorCount,
        label: 'Stream "${entry.name}"',
        allowEndOnStart: entry.streamSize == 0,
      );
      unitSize = sectorSize;
      final capacity = chain.length * sectorSize;
      if (entry.streamSize > capacity) {
        throw FormatException(
          'Stream "${entry.name}" size ${entry.streamSize} exceeds chain '
          'capacity $capacity.',
        );
      }
    }
    streams.add(
      CfbStreamInfo(
        name: entry.name,
        directoryIndex: entry.index,
        sizeBytes: entry.streamSize,
        startSector: entry.startSector,
        isMini: isMini,
        sectorIds: List<int>.unmodifiable(chain),
        allocatedBytes: chain.length * unitSize,
      ),
    );
  }

  return CfbInfo(
    fileSize: bytes.length,
    majorVersion: majorVersion,
    minorVersion: minorVersion,
    byteOrder: byteOrder,
    sectorShift: sectorShift,
    miniSectorShift: miniSectorShift,
    sectorSize: sectorSize,
    miniSectorSize: miniSectorSize,
    sectorCount: sectorCount,
    fatSectorIds: List<int>.unmodifiable(fatSectorIds),
    difatSectorIds: List<int>.unmodifiable(difatSectorIds),
    firstDirSector: firstDirSector,
    transactionSignature: transactionSignature,
    miniStreamCutoff: miniStreamCutoff,
    miniFatSectorIds: List<int>.unmodifiable(miniFatSectorIds),
    miniFatEntryCount: miniFat.length,
    miniStreamBytes: miniStreamBytes,
    miniStreamSectorIds: List<int>.unmodifiable(miniStreamSectorIds),
    directorySectorIds: List<int>.unmodifiable(directorySectorIds),
    directoryEntries: List<CfbDirectoryEntry>.unmodifiable(directoryEntries),
    streams: List<CfbStreamInfo>.unmodifiable(streams),
    warnings: List<String>.unmodifiable(warnings),
  );
}

/// Decodes Base64 CFB bytes and inspects the compound file structure.
CfbInfo inspectCfbBase64(String input) {
  return parseCfbBytes(decodeCfbBase64(input));
}

String _cleanCfbBase64(String input) {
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

/// Decodes Base64 CFB data, accepting whitespace and data URLs.
Uint8List decodeCfbBase64(String input) {
  if (input.length > cfbMaxBase64Characters) {
    throw ArgumentError(
      'CFB Base64 input must be at most $cfbMaxBase64Characters characters.',
    );
  }
  final cleaned = _cleanCfbBase64(input);
  if (cleaned.isEmpty) {
    throw const FormatException('CFB Base64 input is required.');
  }
  List<int> decoded;
  try {
    decoded = base64Decode(cleaned);
  } on FormatException {
    throw const FormatException('Input is not valid Base64.');
  }
  return Uint8List.fromList(decoded);
}

class CfbInspectorScreen extends StatefulWidget {
  const CfbInspectorScreen({super.key});

  @override
  State<CfbInspectorScreen> createState() => _CfbInspectorScreenState();
}

class _CfbInspectorScreenState extends State<CfbInspectorScreen> {
  static const String _sampleBase64 =
      '0M8R4KGxGuEAAAAAAAAAAAAAAAAAAAAAPgADAP7/CQAGAAAAAAAAAAAAAAABAAAAAAAAAAAAAAAAEAAAAQAAAAEAAAD+////AAAAAAsAAAD///////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////9SAG8AbwB0ACAARQBuAHQAcgB5AAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAFgAFAf//////////AQAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAFfhWCg92gEAV+FYKD3aAQoAAACAAAAAAAAAAEIAaQBnAFMAdAByAGUAYQBtAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAUAAIB/////wIAAAD/////AAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAgAAAAAQAAAAAAAAUwBtAGEAbABsAFMAdAByAGUAYQBtAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAABgAAgH/////AwAAAP////8AAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAACgAAAAAAAABOAG8AdABlAHMAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAADAACAf///////////////wAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAEAAAAFAAAAAAAAAP7////+////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////AAcOFRwjKjE4P0ZNVFtiaXB3foWMk5qhqK+2vcTL0tng5+71/AMKERgfJi00O0JJUFdeZWxzeoGIj5adpKuyucDHztXc4+rx+P8GDRQbIikwNz5FTFNaYWhvdn2Ei5KZoKeutbzDytHY3+bt9PsCCRAXHiUsMzpBSE9WXWRrcnmAh46VnKOqsbi/xs3U2+Lp8Pf+BQwTGiEoLzY9REtSWWBnbnV8g4qRmJ+mrbS7wsnQ197l7PP6AQgPFh0kKzI5QEdOVVxjanF4f4aNlJuiqbC3vsXM09rh6O/2/QQLEhkgJy41PENKUVhfZm10e4KJkJeepayzusHIz9bd5Ovy+QAHDhUcIyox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qK+2vcTL0tng5+71/AMKERgfJi00O0JJUFdeZWxzeoGIj5adpKuyucDHztXc4+rx+P8GDRQbIikwNz5FTFNaYWhvdn2Ei5KZoKeutbzDytHY3+bt9PsCCRAXHiUsMzpBSE9WXWRrcnmAh46VnKOqsbi/xs3U2+Lp8Pf+BQwTGiEoLzY9REtSWWBnbnV8g4qRmJ+mrbS7wsnQ197l7PP6AQgPFh0kKzI5QEdOVVxjanF4f4aNlJuiqbC3vsXM09rh6O/2/QQLEhkgJy41PENKUVhfZm10e4KJkJeepayzusHIz9bd5Ovy+UhlbGxvIENGQiEAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAABEZXhvcgAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAA/v////7///8DAAAABAAAAAUAAAAGAAAABwAAAAgAAAAJAAAA/v////7////9//////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////8=';

  final _controller = TextEditingController(text: _sampleBase64);

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    CfbInfo? info;
    var error = '';
    try {
      info = inspectCfbBase64(_controller.text);
    } on FormatException catch (caught) {
      error = caught.message;
    } on ArgumentError catch (caught) {
      error = '${caught.message}';
    }
    var summary = '';
    var directoryLines = '';
    var streamLines = '';
    if (info != null) {
      final root = info.directoryEntries.firstWhere(
        (entry) => entry.objectType == 5,
      );
      summary =
          'Compound File Binary v${info.majorVersion}.${info.minorVersion} · '
          '${info.fileSize} bytes · sector ${info.sectorSize} B '
          '(${info.sectorCount} sector(s)) · mini ${info.miniSectorSize} B\n'
          'FAT: ${info.fatSectorIds.length} sector(s) @ ${info.fatSectorIds} · '
          'DIFAT chain: ${info.difatSectorIds.length} sector(s)'
          '${info.difatSectorIds.isEmpty ? '' : ' @ ${info.difatSectorIds}'}\n'
          'Directory: sector ${info.firstDirSector} '
          '(${info.directorySectorIds.length} chain sector(s)) · '
          '${info.directoryEntries.length} entries '
          '(${info.rootCount} root, ${info.storageCount} storage, '
          '${info.streams.length} stream(s))\n'
          'MiniFAT: ${info.miniFatSectorIds.length} sector(s) '
          '@ ${info.miniFatSectorIds} · ${info.miniFatEntryCount} entries · '
          'mini stream ${info.miniStreamBytes} B '
          '(${info.miniStreamSectorIds.length} sector(s), '
          '${info.miniStreamBytes ~/ info.miniSectorSize} mini sector(s))\n'
          'Cutoff: ${info.miniStreamCutoff} B · '
          'transaction: 0x${info.transactionSignature.toRadixString(16)} · '
          'byte order: 0x${info.byteOrder.toRadixString(16)}\n'
          'Root "Root Entry": start @${root.startSector} · '
          '${root.streamSize} B · created ${_cfbFormatTime(root.createdAt)} · '
          'modified ${_cfbFormatTime(root.modifiedAt)}'
          '${info.warnings.isEmpty ? '' : '\nWarnings: ${info.warnings.join(' ')}'}';
      directoryLines = info.directoryEntries
          .map(
            (entry) =>
                '#${entry.index} ${entry.name} · type ${entry.objectType} '
                '${entry.typeName} · ${entry.colorName} · '
                'child ${entry.childId == _cfbFreeSect ? 'none' : entry.childId} · '
                'left ${entry.leftSibling == _cfbFreeSect ? '-' : entry.leftSibling} '
                'right ${entry.rightSibling == _cfbFreeSect ? '-' : entry.rightSibling}\n'
                '  start @${entry.startSector} · ${entry.streamSize} B · '
                'created ${_cfbFormatTime(entry.createdAt)} · '
                'modified ${_cfbFormatTime(entry.modifiedAt)}'
                '${entry.clsid == null ? '' : ' · CLSID ${entry.clsid}'}',
          )
          .join('\n');
      streamLines = info.streams
          .map(
            (stream) =>
                '#${stream.directoryIndex} ${stream.name} · '
                '${stream.isMini ? 'MiniFAT' : 'FAT'} · ${stream.sizeBytes} B · '
                '${stream.sectorCount} sector(s) '
                '(${stream.allocatedBytes} B allocated) · '
                'start @${stream.startSector}\n'
                '  chain: ${stream.sectorIds.isEmpty ? '(empty)' : stream.sectorIds.join(' → ')}',
          )
          .join('\n');
    }
    final report =
        '$summary\n\nDirectory entries (${info?.directoryEntries.length ?? 0})\n'
        '$directoryLines\n\nStreams (${info?.streams.length ?? 0})\n$streamLines';
    return Scaffold(
      appBar: AppBar(title: const Text('OLE2 Compound File Inspector')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text(
            'Inspect OLE2 / Compound File Binary containers (legacy Office '
            '.doc/.xls/.ppt, MSI, MSG): header, DIFAT/FAT, directory tree, '
            'MiniFAT, stream chains, sizes, CLSIDs, and timestamps.',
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
              labelText: 'CFB Base64',
              helperText: 'Base64 of an OLE2 compound file (max 5 MB).',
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
                            'CFB summary',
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
                      'Directory entries (${info.directoryEntries.length})',
                      style: theme.textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 8),
                    SelectableText(
                      directoryLines,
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
                      'Streams (${info.streams.length})',
                      style: theme.textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 8),
                    SelectableText(
                      streamLines.isEmpty ? 'No streams.' : streamLines,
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
