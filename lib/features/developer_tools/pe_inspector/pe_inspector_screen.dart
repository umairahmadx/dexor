import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter/material.dart';

import '../../../core/widgets/shared_widgets.dart';

const int peMaxInputBytes = 500000;
const int peMaxBase64Characters = 1000000;
const int _peMaxSections = 512;
const int _peMaxDataDirectories = 16;

const Map<int, String> _peMachineNames = {
  0x0000: 'Unknown',
  0x014C: 'x86',
  0x01C0: 'ARM',
  0x01C2: 'Thumb',
  0x01C4: 'ARMv7',
  0x01F0: 'PowerPC',
  0x0200: 'IA-64',
  0x5032: 'RISC-V 32-bit',
  0x5064: 'RISC-V 64-bit',
  0x8664: 'x86-64',
  0xAA64: 'ARM64',
};

const Map<int, String> _peSubsystemNames = {
  0: 'Unknown',
  1: 'Native',
  2: 'Windows GUI',
  3: 'Windows console',
  5: 'OS/2 console',
  7: 'POSIX console',
  9: 'Windows CE GUI',
  10: 'EFI application',
  11: 'EFI boot service driver',
  12: 'EFI runtime driver',
  13: 'EFI ROM',
  14: 'Xbox',
  16: 'Windows boot application',
};

const List<String> _peDataDirectoryNames = [
  'Export Table',
  'Import Table',
  'Resource Table',
  'Exception Table',
  'Certificate Table',
  'Base Relocation Table',
  'Debug',
  'Architecture',
  'Global Ptr',
  'TLS Table',
  'Load Config Table',
  'Bound Import',
  'Import Address Table',
  'Delay Import Descriptor',
  'CLR Runtime Header',
  'Reserved',
];

class _PeReader {
  _PeReader(List<int> bytes)
    : bytes = Uint8List.fromList(bytes),
      data = ByteData.sublistView(Uint8List.fromList(bytes));

  final Uint8List bytes;
  final ByteData data;

  void check(int offset, int length) {
    if (offset < 0 || length < 0 || offset + length > bytes.length) {
      throw const FormatException('PE data is truncated or out of bounds.');
    }
  }

  int u16(int offset) {
    check(offset, 2);
    return data.getUint16(offset, Endian.little);
  }

  int u32(int offset) {
    check(offset, 4);
    return data.getUint32(offset, Endian.little);
  }

  int u64(int offset) {
    check(offset, 8);
    final value = data.getUint64(offset, Endian.little);
    if (value < 0) {
      throw const FormatException('PE 64-bit value exceeds supported range.');
    }
    return value;
  }
}

String _peSectionCharacteristics(int flags) {
  final names = <String>[];
  if (flags & 0x00000020 != 0) names.add('CODE');
  if (flags & 0x00000040 != 0) names.add('INITIALIZED_DATA');
  if (flags & 0x00000080 != 0) names.add('UNINITIALIZED_DATA');
  if (flags & 0x00000200 != 0) names.add('INFO');
  if (flags & 0x00000800 != 0) names.add('REMOVE');
  if (flags & 0x00001000 != 0) names.add('COMDAT');
  if (flags & 0x00008000 != 0) names.add('GPREL');
  if (flags & 0x01000000 != 0) names.add('LNK_NRELOC_OVFL');
  if (flags & 0x02000000 != 0) names.add('MEM_DISCARDABLE');
  if (flags & 0x04000000 != 0) names.add('MEM_NOT_CACHED');
  if (flags & 0x08000000 != 0) names.add('MEM_NOT_PAGED');
  if (flags & 0x10000000 != 0) names.add('MEM_SHARED');
  if (flags & 0x20000000 != 0) names.add('MEM_EXECUTE');
  if (flags & 0x40000000 != 0) names.add('MEM_READ');
  if (flags & 0x80000000 != 0) names.add('MEM_WRITE');
  if (names.isEmpty) return 'none';
  return names.join(' | ');
}

String _peFileCharacteristics(int flags) {
  final names = <String>[];
  if (flags & 0x0001 != 0) names.add('RELOCS_STRIPPED');
  if (flags & 0x0002 != 0) names.add('EXECUTABLE_IMAGE');
  if (flags & 0x0004 != 0) names.add('LINE_NUMS_STRIPPED');
  if (flags & 0x0008 != 0) names.add('LOCAL_SYMS_STRIPPED');
  if (flags & 0x0010 != 0) names.add('AGGRESSIVE_WS_TRIM');
  if (flags & 0x0020 != 0) names.add('LARGE_ADDRESS_AWARE');
  if (flags & 0x0080 != 0) names.add('BYTES_REVERSED_LO');
  if (flags & 0x0100 != 0) names.add('32BIT_MACHINE');
  if (flags & 0x0200 != 0) names.add('DEBUG_STRIPPED');
  if (flags & 0x0400 != 0) names.add('REMOVABLE_RUN_FROM_SWAP');
  if (flags & 0x0800 != 0) names.add('NET_RUN_FROM_SWAP');
  if (flags & 0x1000 != 0) names.add('SYSTEM');
  if (flags & 0x2000 != 0) names.add('DLL');
  if (flags & 0x4000 != 0) names.add('UP_SYSTEM_ONLY');
  if (flags & 0x8000 != 0) names.add('BYTES_REVERSED_HI');
  if (names.isEmpty) return 'none';
  return names.join(' | ');
}

String _peDllCharacteristics(int flags) {
  final names = <String>[];
  if (flags & 0x0020 != 0) names.add('HIGH_ENTROPY_VA');
  if (flags & 0x0040 != 0) names.add('DYNAMIC_BASE');
  if (flags & 0x0080 != 0) names.add('FORCE_INTEGRITY');
  if (flags & 0x0100 != 0) names.add('NX_COMPAT');
  if (flags & 0x0200 != 0) names.add('NO_ISOLATION');
  if (flags & 0x0400 != 0) names.add('NO_SEH');
  if (flags & 0x0800 != 0) names.add('NO_BIND');
  if (flags & 0x1000 != 0) names.add('APPCONTAINER');
  if (flags & 0x2000 != 0) names.add('WDM_DRIVER');
  if (flags & 0x4000 != 0) names.add('GUARD_CF');
  if (flags & 0x8000 != 0) names.add('TERMINAL_SERVER_AWARE');
  if (names.isEmpty) return 'none';
  return names.join(' | ');
}

String _peTimestamp(int timestamp) {
  final date = DateTime.fromMillisecondsSinceEpoch(
    timestamp * 1000,
    isUtc: true,
  );
  String two(int value) => value.toString().padLeft(2, '0');
  return '${date.year.toString().padLeft(4, '0')}-${two(date.month)}-'
      '${two(date.day)} ${two(date.hour)}:${two(date.minute)}:'
      '${two(date.second)} UTC';
}

String _peSectionName(List<int> bytes, int offset) {
  var end = offset;
  final limit = offset + 8;
  while (end < limit && bytes[end] != 0) {
    end++;
  }
  return utf8.decode(bytes.sublist(offset, end), allowMalformed: true);
}

class PeSection {
  const PeSection({
    required this.index,
    required this.name,
    required this.virtualSize,
    required this.virtualAddress,
    required this.rawSize,
    required this.rawPointer,
    required this.characteristics,
  });

  final int index;
  final String name;
  final int virtualSize;
  final int virtualAddress;
  final int rawSize;
  final int rawPointer;
  final int characteristics;

  String get characteristicsText => _peSectionCharacteristics(characteristics);
  bool get isExecutable => characteristics & 0x20000000 != 0;
  bool get isReadable => characteristics & 0x40000000 != 0;
  bool get isWritable => characteristics & 0x80000000 != 0;
}

class PeDataDirectory {
  const PeDataDirectory({
    required this.index,
    required this.name,
    required this.virtualAddress,
    required this.size,
  });

  final int index;
  final String name;
  final int virtualAddress;
  final int size;

  bool get isPresent => virtualAddress != 0 || size != 0;
}

class PeInfo {
  const PeInfo({
    required this.fileSize,
    required this.peOffset,
    required this.machine,
    required this.machineName,
    required this.sectionCount,
    required this.timestamp,
    required this.timestampText,
    required this.characteristics,
    required this.optionalHeaderSize,
    required this.isPe32Plus,
    required this.majorLinkerVersion,
    required this.minorLinkerVersion,
    required this.sizeOfCode,
    required this.sizeOfInitializedData,
    required this.sizeOfUninitializedData,
    required this.addressOfEntryPoint,
    required this.baseOfCode,
    required this.baseOfData,
    required this.imageBase,
    required this.sectionAlignment,
    required this.fileAlignment,
    required this.osVersionMajor,
    required this.osVersionMinor,
    required this.imageVersionMajor,
    required this.imageVersionMinor,
    required this.subsystemVersionMajor,
    required this.subsystemVersionMinor,
    required this.sizeOfImage,
    required this.sizeOfHeaders,
    required this.checksum,
    required this.subsystem,
    required this.subsystemName,
    required this.dllCharacteristics,
    required this.sizeOfStackReserve,
    required this.sizeOfStackCommit,
    required this.sizeOfHeapReserve,
    required this.sizeOfHeapCommit,
    required this.loaderFlags,
    required this.numberOfRvaAndSizes,
    required this.dataDirectories,
    required this.sections,
    required this.warnings,
  });

  final int fileSize;
  final int peOffset;
  final int machine;
  final String machineName;
  final int sectionCount;
  final int timestamp;
  final String timestampText;
  final int characteristics;
  final int optionalHeaderSize;
  final bool isPe32Plus;
  final int majorLinkerVersion;
  final int minorLinkerVersion;
  final int sizeOfCode;
  final int sizeOfInitializedData;
  final int sizeOfUninitializedData;
  final int addressOfEntryPoint;
  final int baseOfCode;
  final int baseOfData;
  final int imageBase;
  final int sectionAlignment;
  final int fileAlignment;
  final int osVersionMajor;
  final int osVersionMinor;
  final int imageVersionMajor;
  final int imageVersionMinor;
  final int subsystemVersionMajor;
  final int subsystemVersionMinor;
  final int sizeOfImage;
  final int sizeOfHeaders;
  final int checksum;
  final int subsystem;
  final String subsystemName;
  final int dllCharacteristics;
  final int sizeOfStackReserve;
  final int sizeOfStackCommit;
  final int sizeOfHeapReserve;
  final int sizeOfHeapCommit;
  final int loaderFlags;
  final int numberOfRvaAndSizes;
  final List<PeDataDirectory> dataDirectories;
  final List<PeSection> sections;
  final List<String> warnings;

  String get optionalFormat => isPe32Plus ? 'PE32+' : 'PE32';
  String get machineLabel =>
      '$machineName (0x${machine.toRadixString(16).padLeft(4, '0')})';
  String get fileCharacteristicsText => _peFileCharacteristics(characteristics);
  String get dllCharacteristicsText =>
      _peDllCharacteristics(dllCharacteristics);
  int get presentDataDirectoryCount =>
      dataDirectories.where((directory) => directory.isPresent).length;
}

void _validatePeBytes(List<int> bytes) {
  if (bytes.isEmpty) {
    throw const FormatException('PE input is empty.');
  }
  if (bytes.length < 64) {
    throw const FormatException('PE input is too short for a DOS header.');
  }
  if (bytes.length > peMaxInputBytes) {
    throw ArgumentError('PE input must be at most $peMaxInputBytes bytes.');
  }
  for (final byte in bytes) {
    if (byte < 0 || byte > 255) {
      throw ArgumentError('PE bytes must be between 0 and 255.');
    }
  }
}

/// Parses a PE32 or PE32+ image, including COFF headers and sections.
PeInfo parsePeBytes(List<int> input) {
  _validatePeBytes(input);
  final reader = _PeReader(input);
  if (reader.bytes[0] != 0x4D || reader.bytes[1] != 0x5A) {
    throw const FormatException('Invalid DOS magic; expected MZ.');
  }
  final peOffset = reader.u32(0x3C);
  if (peOffset < 4 || peOffset > reader.bytes.length - 24) {
    throw const FormatException('PE header offset is out of range.');
  }
  if (reader.bytes[peOffset] != 0x50 ||
      reader.bytes[peOffset + 1] != 0x45 ||
      reader.bytes[peOffset + 2] != 0 ||
      reader.bytes[peOffset + 3] != 0) {
    throw const FormatException('Invalid PE signature; expected PE\\0\\0.');
  }
  final warnings = <String>[];
  final coff = peOffset + 4;
  final machine = reader.u16(coff);
  final sectionCount = reader.u16(coff + 2);
  final timestamp = reader.u32(coff + 4);
  final optionalHeaderSize = reader.u16(coff + 16);
  final characteristics = reader.u16(coff + 18);
  if (sectionCount == 0) {
    throw const FormatException('PE image contains no sections.');
  }
  if (sectionCount > _peMaxSections) {
    throw const FormatException('PE image contains too many sections.');
  }
  if (optionalHeaderSize < 2) {
    throw const FormatException('PE optional header is missing.');
  }
  final optionalStart = coff + 20;
  if (optionalStart + optionalHeaderSize > reader.bytes.length) {
    throw const FormatException('PE optional header exceeds file length.');
  }
  final magic = reader.u16(optionalStart);
  final isPe32Plus = magic == 0x20B;
  final isPe32 = magic == 0x10B;
  if (!isPe32Plus && !isPe32) {
    throw FormatException(
      'Unsupported PE optional header magic 0x${magic.toRadixString(16)}.',
    );
  }
  final minimumOptional = isPe32Plus ? 112 : 96;
  if (optionalHeaderSize < minimumOptional) {
    throw const FormatException('PE optional header is too short.');
  }
  final majorLinkerVersion = reader.bytes[optionalStart + 2];
  final minorLinkerVersion = reader.bytes[optionalStart + 3];
  final sizeOfCode = reader.u32(optionalStart + 4);
  final sizeOfInitializedData = reader.u32(optionalStart + 8);
  final sizeOfUninitializedData = reader.u32(optionalStart + 12);
  final addressOfEntryPoint = reader.u32(optionalStart + 16);
  final baseOfCode = reader.u32(optionalStart + 20);
  final baseOfData = isPe32 ? reader.u32(optionalStart + 24) : 0;
  final imageBase = isPe32Plus
      ? reader.u64(optionalStart + 24)
      : reader.u32(optionalStart + 28);
  final common = isPe32Plus ? optionalStart + 32 : optionalStart + 32;
  final sectionAlignment = reader.u32(common);
  final fileAlignment = reader.u32(common + 4);
  final osVersionMajor = reader.u16(optionalStart + 40);
  final osVersionMinor = reader.u16(optionalStart + 42);
  final imageVersionMajor = reader.u16(optionalStart + 44);
  final imageVersionMinor = reader.u16(optionalStart + 46);
  final subsystemVersionMajor = reader.u16(optionalStart + 48);
  final subsystemVersionMinor = reader.u16(optionalStart + 50);
  final sizeOfImage = reader.u32(optionalStart + 56);
  final sizeOfHeaders = reader.u32(optionalStart + 60);
  final checksum = reader.u32(optionalStart + 64);
  final subsystem = reader.u16(optionalStart + 68);
  final dllCharacteristics = reader.u16(optionalStart + 70);
  final stackOffset = isPe32Plus ? 72 : 72;
  final sizeOfStackReserve = isPe32Plus
      ? reader.u64(optionalStart + stackOffset)
      : reader.u32(optionalStart + stackOffset);
  final sizeOfStackCommit = isPe32Plus
      ? reader.u64(optionalStart + stackOffset + 8)
      : reader.u32(optionalStart + stackOffset + 4);
  final sizeOfHeapReserve = isPe32Plus
      ? reader.u64(optionalStart + stackOffset + 16)
      : reader.u32(optionalStart + stackOffset + 8);
  final sizeOfHeapCommit = isPe32Plus
      ? reader.u64(optionalStart + stackOffset + 24)
      : reader.u32(optionalStart + stackOffset + 12);
  final loaderFlags = reader.u32(
    isPe32Plus ? optionalStart + 104 : optionalStart + 88,
  );
  final numberOfRvaAndSizes = reader.u32(
    isPe32Plus ? optionalStart + 108 : optionalStart + 92,
  );
  final directoryStart = isPe32Plus ? optionalStart + 112 : optionalStart + 96;
  final availableDirectories =
      (optionalHeaderSize - (directoryStart - optionalStart)) ~/ 8;
  var directoryCount = numberOfRvaAndSizes;
  if (directoryCount > _peMaxDataDirectories) {
    warnings.add(
      'Optional header declares $numberOfRvaAndSizes data directories; only '
      'the first $_peMaxDataDirectories standard entries are parsed.',
    );
    directoryCount = _peMaxDataDirectories;
  }
  if (directoryCount > availableDirectories) {
    warnings.add(
      'Data directory count $directoryCount exceeds the $availableDirectories '
      'entries present in the optional header.',
    );
    directoryCount = availableDirectories < 0 ? 0 : availableDirectories;
  }
  final dataDirectories = <PeDataDirectory>[];
  for (var index = 0; index < directoryCount; index++) {
    final base = directoryStart + index * 8;
    dataDirectories.add(
      PeDataDirectory(
        index: index,
        name: index < _peDataDirectoryNames.length
            ? _peDataDirectoryNames[index]
            : 'Directory $index',
        virtualAddress: reader.u32(base),
        size: reader.u32(base + 4),
      ),
    );
  }
  final sectionTableStart = optionalStart + optionalHeaderSize;
  if (sectionTableStart + sectionCount * 40 > reader.bytes.length) {
    throw const FormatException('PE section table exceeds file length.');
  }
  final sections = <PeSection>[];
  for (var index = 0; index < sectionCount; index++) {
    final base = sectionTableStart + index * 40;
    final name = _peSectionName(reader.bytes, base);
    final virtualSize = reader.u32(base + 8);
    final virtualAddress = reader.u32(base + 12);
    final rawSize = reader.u32(base + 16);
    final rawPointer = reader.u32(base + 20);
    final sectionFlags = reader.u32(base + 36);
    if (rawSize > 0 &&
        (rawPointer > reader.bytes.length ||
            rawSize > reader.bytes.length - rawPointer)) {
      warnings.add(
        'Section "${name.isEmpty ? '#$index' : name}" raw data exceeds file '
        'length.',
      );
    }
    sections.add(
      PeSection(
        index: index,
        name: name,
        virtualSize: virtualSize,
        virtualAddress: virtualAddress,
        rawSize: rawSize,
        rawPointer: rawPointer,
        characteristics: sectionFlags,
      ),
    );
  }
  if (sizeOfHeaders > reader.bytes.length) {
    warnings.add('SizeOfHeaders exceeds the file length.');
  }
  return PeInfo(
    fileSize: reader.bytes.length,
    peOffset: peOffset,
    machine: machine,
    machineName: _peMachineNames[machine] ?? 'Machine $machine',
    sectionCount: sectionCount,
    timestamp: timestamp,
    timestampText: _peTimestamp(timestamp),
    characteristics: characteristics,
    optionalHeaderSize: optionalHeaderSize,
    isPe32Plus: isPe32Plus,
    majorLinkerVersion: majorLinkerVersion,
    minorLinkerVersion: minorLinkerVersion,
    sizeOfCode: sizeOfCode,
    sizeOfInitializedData: sizeOfInitializedData,
    sizeOfUninitializedData: sizeOfUninitializedData,
    addressOfEntryPoint: addressOfEntryPoint,
    baseOfCode: baseOfCode,
    baseOfData: baseOfData,
    imageBase: imageBase,
    sectionAlignment: sectionAlignment,
    fileAlignment: fileAlignment,
    osVersionMajor: osVersionMajor,
    osVersionMinor: osVersionMinor,
    imageVersionMajor: imageVersionMajor,
    imageVersionMinor: imageVersionMinor,
    subsystemVersionMajor: subsystemVersionMajor,
    subsystemVersionMinor: subsystemVersionMinor,
    sizeOfImage: sizeOfImage,
    sizeOfHeaders: sizeOfHeaders,
    checksum: checksum,
    subsystem: subsystem,
    subsystemName: _peSubsystemNames[subsystem] ?? 'Subsystem $subsystem',
    dllCharacteristics: dllCharacteristics,
    sizeOfStackReserve: sizeOfStackReserve,
    sizeOfStackCommit: sizeOfStackCommit,
    sizeOfHeapReserve: sizeOfHeapReserve,
    sizeOfHeapCommit: sizeOfHeapCommit,
    loaderFlags: loaderFlags,
    numberOfRvaAndSizes: numberOfRvaAndSizes,
    dataDirectories: List<PeDataDirectory>.unmodifiable(dataDirectories),
    sections: List<PeSection>.unmodifiable(sections),
    warnings: List<String>.unmodifiable(warnings),
  );
}

String _cleanPeBase64(String input) {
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

/// Decodes Base64 PE bytes, accepting whitespace and data URLs.
Uint8List decodePeBase64(String input) {
  if (input.length > peMaxBase64Characters) {
    throw ArgumentError(
      'PE Base64 input must be at most $peMaxBase64Characters characters.',
    );
  }
  final cleaned = _cleanPeBase64(input);
  if (cleaned.isEmpty) {
    throw const FormatException('PE Base64 input is required.');
  }
  List<int> decoded;
  try {
    decoded = base64Decode(cleaned);
  } on FormatException {
    throw const FormatException('Input is not valid Base64.');
  }
  return Uint8List.fromList(decoded);
}

/// Decodes Base64 PE data and parses its headers, directories, and sections.
PeInfo inspectPeBase64(String input) {
  return parsePeBytes(decodePeBase64(input));
}

class PeInspectorScreen extends StatefulWidget {
  const PeInspectorScreen({super.key});

  @override
  State<PeInspectorScreen> createState() => _PeInspectorScreenState();
}

class _PeInspectorScreenState extends State<PeInspectorScreen> {
  static const String _sampleBase64 =
      'TVqQAAMAAAAEAAAAAAAAAAAAAAAAAAAAQAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAgAAAAFRoaXMgcHJvZ3JhbSBjYW5ub3QgYmUgcnVuIGluIERPUyBtb2RlLg0KJAAAAAAAAAAAAAAAAAAAAAAAAAAAAABQRQAAZIYCAMOyoWUAAAAAAAAAAPAAIgALAg4AAAIAAAACAAAAAAAAABAAAAAQAAAAAABAAQAAAAAQAAAAAgAABgAAAAAAAAAGAAAAAAAAAABAAAAAAgAAAAAAAAMAYIEAABAAAAAAAAAQAAAAAAAAAAAQAAAAAAAAEAAAAAAAAAAAAAAQAAAAAAAAAAAAAAAAIAAAQAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAwAAAMAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAQCAAABAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAudGV4dAAAAAABAAAAEAAAAAIAAAACAAAAAAAAAAAAAAAAAAAgAABgLnJkYXRhAAAAAQAAACAAAAACAAAABAAAAAAAAAAAAAAAAAAAQAAAQAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAACQkMPMzMwAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAGRleG9yLXBlLWltcG9ydCEAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAA';

  final _controller = TextEditingController(text: _sampleBase64);

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    PeInfo? info;
    var error = '';
    try {
      info = inspectPeBase64(_controller.text);
    } on FormatException catch (caught) {
      error = caught.message;
    } on ArgumentError catch (caught) {
      error = '${caught.message}';
    }
    var summary = '';
    var sectionLines = '';
    var directoryLines = '';
    if (info != null) {
      summary =
          '${info.optionalFormat} · ${info.machineLabel} · '
          '${info.subsystemName} · PE header @${info.peOffset}\n'
          'Linker ${info.majorLinkerVersion}.${info.minorLinkerVersion} · '
          'Timestamp ${info.timestamp} (${info.timestampText})\n'
          'Image base 0x${info.imageBase.toRadixString(16)} · '
          'Entry RVA 0x${info.addressOfEntryPoint.toRadixString(16)} · '
          'Image size ${info.sizeOfImage} B\n'
          'Sections: ${info.sectionCount} · '
          'Data directories: ${info.presentDataDirectoryCount} present / '
          '${info.dataDirectories.length} parsed\n'
          'Characteristics 0x${info.characteristics.toRadixString(16)} '
          '(${info.fileCharacteristicsText}) · '
          'DLL characteristics 0x${info.dllCharacteristics.toRadixString(16)} '
          '(${info.dllCharacteristicsText})\n'
          'Alignment: section ${info.sectionAlignment} · '
          'file ${info.fileAlignment} · Headers ${info.sizeOfHeaders} B · '
          'Checksum 0x${info.checksum.toRadixString(16)} · '
          'File: ${info.fileSize} bytes'
          '${info.warnings.isEmpty ? '' : '\nWarnings: ${info.warnings.join(' ')}'}';
      final sections = <String>[];
      for (final section in info.sections) {
        final label = section.name.isEmpty ? '(unnamed)' : section.name;
        sections.add(
          '#${section.index} $label · VA 0x${section.virtualAddress.toRadixString(16)} · '
          'vsize ${section.virtualSize} B · '
          'raw @${section.rawPointer} (${section.rawSize} B) · '
          '${section.characteristicsText} · '
          'flags 0x${section.characteristics.toRadixString(16).padLeft(8, '0')}',
        );
      }
      sectionLines = sections.join('\n');
      final directories = <String>[];
      for (final directory in info.dataDirectories) {
        if (!directory.isPresent) continue;
        directories.add(
          '#${directory.index} ${directory.name} · '
          'RVA 0x${directory.virtualAddress.toRadixString(16)} · '
          '${directory.size} B',
        );
      }
      directoryLines = directories.join('\n');
    }
    final report = [
      summary,
      if (sectionLines.isNotEmpty) 'Sections\n$sectionLines',
      if (directoryLines.isNotEmpty) 'Data directories\n$directoryLines',
    ].join('\n\n');
    return Scaffold(
      appBar: AppBar(title: const Text('PE Executable Inspector')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text(
            'Inspect Windows PE32/PE32+ executables from Base64: DOS and COFF '
            'headers, optional header, image base, alignment, data '
            'directories, and section table.',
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
              labelText: 'PE Base64',
              helperText: 'Base64 of a .exe/.dll file (max 500 KB).',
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
                            'PE summary',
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
                      'Sections (${info.sections.length})',
                      style: theme.textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 8),
                    SelectableText(
                      sectionLines,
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
                      'Data directories (${info.presentDataDirectoryCount})',
                      style: theme.textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 8),
                    SelectableText(
                      directoryLines.isEmpty ? 'None present.' : directoryLines,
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
