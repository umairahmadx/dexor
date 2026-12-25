import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter/material.dart';

import '../../../core/widgets/shared_widgets.dart';

const int elfMaxInputBytes = 500000;
const int elfMaxBase64Characters = 1000000;
const int _elfMaxSections = 4096;
const int _elfMaxSegments = 1024;
const int _elfMaxSymbols = 20000;

const Map<int, String> _elfTypeNames = {
  0: 'None',
  1: 'Relocatable file',
  2: 'Executable file',
  3: 'Shared object',
  4: 'Core file',
};

const Map<int, String> _elfMachineNames = {
  0: 'Unknown',
  2: 'SPARC',
  3: 'x86',
  8: 'MIPS',
  20: 'PowerPC',
  21: 'PowerPC64',
  40: 'ARM',
  42: 'SuperH',
  50: 'IA-64',
  62: 'x86-64',
  183: 'AArch64',
  243: 'RISC-V',
  247: 'BPF',
  258: 'LoongArch',
};

const Map<int, String> _elfOsAbiNames = {
  0: 'System V',
  1: 'HP-UX',
  2: 'NetBSD',
  3: 'Linux',
  6: 'Solaris',
  7: 'AIX',
  8: 'IRIX',
  9: 'FreeBSD',
  12: 'OpenBSD',
  64: 'ARM EABI',
  97: 'ARM',
  255: 'Standalone',
};

const Map<int, String> _elfSectionTypeNames = {
  0: 'NULL',
  1: 'PROGBITS',
  2: 'SYMTAB',
  3: 'STRTAB',
  4: 'RELA',
  5: 'HASH',
  6: 'DYNAMIC',
  7: 'NOTE',
  8: 'NOBITS',
  9: 'REL',
  10: 'SHLIB',
  11: 'DYNSYM',
  14: 'INIT_ARRAY',
  15: 'FINI_ARRAY',
  16: 'PREINIT_ARRAY',
  17: 'GROUP',
  18: 'SYMTAB_SHNDX',
  0x6FFFFFF6: 'GNU_HASH',
  0x6FFFFFFD: 'GNU_verdef',
  0x6FFFFFFE: 'GNU_verneed',
  0x6FFFFFFF: 'GNU_versym',
};

const Map<int, String> _elfSegmentTypeNames = {
  0: 'PT_NULL',
  1: 'PT_LOAD',
  2: 'PT_DYNAMIC',
  3: 'PT_INTERP',
  4: 'PT_NOTE',
  5: 'PT_SHLIB',
  6: 'PT_PHDR',
  7: 'PT_TLS',
  0x6474E550: 'PT_GNU_EH_FRAME',
  0x6474E551: 'PT_GNU_STACK',
  0x6474E552: 'PT_GNU_RELRO',
  0x6474E553: 'PT_GNU_PROPERTY',
};

const Map<int, String> _elfSymbolBindings = {
  0: 'LOCAL',
  1: 'GLOBAL',
  2: 'WEAK',
  10: 'GNU_UNIQUE',
};

const Map<int, String> _elfSymbolTypes = {
  0: 'NOTYPE',
  1: 'OBJECT',
  2: 'FUNC',
  3: 'SECTION',
  4: 'FILE',
  5: 'COMMON',
  6: 'TLS',
  10: 'GNU_IFUNC',
};

const Map<int, String> _elfSymbolVisibilities = {
  0: 'DEFAULT',
  1: 'INTERNAL',
  2: 'HIDDEN',
  3: 'PROTECTED',
};

class _ElfReader {
  _ElfReader(List<int> bytes, {required this.littleEndian})
    : bytes = Uint8List.fromList(bytes),
      data = ByteData.sublistView(Uint8List.fromList(bytes)),
      endian = littleEndian ? Endian.little : Endian.big;

  final Uint8List bytes;
  final ByteData data;
  final Endian endian;
  final bool littleEndian;

  void check(int offset, int length) {
    if (offset < 0 || length < 0 || offset + length > bytes.length) {
      throw const FormatException('ELF data is truncated or out of bounds.');
    }
  }

  int u8(int offset) {
    check(offset, 1);
    return bytes[offset];
  }

  int u16(int offset) {
    check(offset, 2);
    return data.getUint16(offset, endian);
  }

  int u32(int offset) {
    check(offset, 4);
    return data.getUint32(offset, endian);
  }

  int u64(int offset) {
    check(offset, 8);
    final value = data.getUint64(offset, endian);
    if (value < 0) {
      throw const FormatException('ELF 64-bit value exceeds supported range.');
    }
    return value;
  }

  int address(int offset, bool is64) => is64 ? u64(offset) : u32(offset);

  List<int> slice(int offset, int length) {
    check(offset, length);
    return Uint8List.sublistView(bytes, offset, offset + length);
  }
}

String _elfCString(List<int> table, int offset) {
  if (offset < 0 || offset >= table.length) return '';
  var end = offset;
  while (end < table.length && table[end] != 0) {
    end++;
  }
  return utf8.decode(table.sublist(offset, end), allowMalformed: true);
}

String _elfSectionFlags(int flags) {
  final names = <String>[];
  if (flags & 0x1 != 0) names.add('WRITE');
  if (flags & 0x2 != 0) names.add('ALLOC');
  if (flags & 0x4 != 0) names.add('EXECINSTR');
  if (flags & 0x10 != 0) names.add('MERGE');
  if (flags & 0x20 != 0) names.add('STRINGS');
  if (flags & 0x40 != 0) names.add('INFO_LINK');
  if (flags & 0x80 != 0) names.add('LINK_ORDER');
  if (flags & 0x100 != 0) names.add('OS_NONCONFORMING');
  if (flags & 0x200 != 0) names.add('GROUP');
  if (flags & 0x400 != 0) names.add('TLS');
  if (flags & 0x800 != 0) names.add('COMPRESSED');
  if (flags & 0x200000 != 0) names.add('GNU_RETAIN');
  if (names.isEmpty) return 'none';
  return names.join(' | ');
}

String _elfSegmentFlags(int flags) {
  final names = <String>[];
  if (flags & 0x4 != 0) names.add('R');
  if (flags & 0x2 != 0) names.add('W');
  if (flags & 0x1 != 0) names.add('X');
  return names.isEmpty ? '-' : names.join('');
}

class ElfSection {
  const ElfSection({
    required this.index,
    required this.name,
    required this.type,
    required this.typeName,
    required this.flags,
    required this.address,
    required this.offset,
    required this.size,
    required this.link,
    required this.info,
    required this.addressAlign,
    required this.entrySize,
  });

  final int index;
  final String name;
  final int type;
  final String typeName;
  final int flags;
  final int address;
  final int offset;
  final int size;
  final int link;
  final int info;
  final int addressAlign;
  final int entrySize;

  String get flagsText => _elfSectionFlags(flags);
}

class ElfSegment {
  const ElfSegment({
    required this.index,
    required this.type,
    required this.typeName,
    required this.flags,
    required this.offset,
    required this.virtualAddress,
    required this.physicalAddress,
    required this.fileSize,
    required this.memorySize,
    required this.align,
  });

  final int index;
  final int type;
  final String typeName;
  final int flags;
  final int offset;
  final int virtualAddress;
  final int physicalAddress;
  final int fileSize;
  final int memorySize;
  final int align;

  String get flagsText => _elfSegmentFlags(flags);
}

class ElfSymbol {
  const ElfSymbol({
    required this.index,
    required this.name,
    required this.value,
    required this.size,
    required this.binding,
    required this.type,
    required this.visibility,
    required this.sectionIndex,
    required this.sectionName,
    required this.isDynamic,
  });

  final int index;
  final String name;
  final int value;
  final int size;
  final String binding;
  final String type;
  final String visibility;
  final int sectionIndex;
  final String sectionName;
  final bool isDynamic;
}

class ElfInfo {
  const ElfInfo({
    required this.fileSize,
    required this.is64Bit,
    required this.littleEndian,
    required this.osAbi,
    required this.abiVersion,
    required this.type,
    required this.typeName,
    required this.machine,
    required this.machineName,
    required this.version,
    required this.entryPoint,
    required this.programHeaderOffset,
    required this.sectionHeaderOffset,
    required this.flags,
    required this.headerSize,
    required this.programHeaderEntrySize,
    required this.programHeaderCount,
    required this.sectionHeaderEntrySize,
    required this.sectionHeaderCount,
    required this.sectionNameTableIndex,
    required this.sections,
    required this.segments,
    required this.symbols,
    required this.warnings,
  });

  final int fileSize;
  final bool is64Bit;
  final bool littleEndian;
  final int osAbi;
  final int abiVersion;
  final int type;
  final String typeName;
  final int machine;
  final String machineName;
  final int version;
  final int entryPoint;
  final int programHeaderOffset;
  final int sectionHeaderOffset;
  final int flags;
  final int headerSize;
  final int programHeaderEntrySize;
  final int programHeaderCount;
  final int sectionHeaderEntrySize;
  final int sectionHeaderCount;
  final int sectionNameTableIndex;
  final List<ElfSection> sections;
  final List<ElfSegment> segments;
  final List<ElfSymbol> symbols;
  final List<String> warnings;

  String get className => is64Bit ? 'ELF64' : 'ELF32';
  String get byteOrderName => littleEndian ? 'little-endian' : 'big-endian';
  String get osAbiName => _elfOsAbiNames[osAbi] ?? 'ABI $osAbi';
  String get machineLabel =>
      '${_elfMachineNames[machine] ?? 'Machine $machine'} (0x${machine.toRadixString(16)})';
  String get typeLabel =>
      '${typeName.isEmpty ? 'Type $type' : typeName} '
      '($type)';
}

String _elfSectionTypeName(int type) =>
    _elfSectionTypeNames[type] ?? '0x${type.toRadixString(16)}';

String _elfSegmentTypeName(int type) =>
    _elfSegmentTypeNames[type] ?? '0x${type.toRadixString(16)}';

String _elfSymbolSectionName(int sectionIndex, List<ElfSection> sections) {
  if (sectionIndex == 0) return 'UNDEF';
  if (sectionIndex == 0xFFF1) return 'ABS';
  if (sectionIndex == 0xFFF2) return 'COMMON';
  if (sectionIndex == 0xFFFF) return 'XINDEX';
  if (sectionIndex < sections.length) {
    final name = sections[sectionIndex].name;
    return name.isEmpty ? 'section $sectionIndex' : name;
  }
  return 'section $sectionIndex';
}

void _validateElfBytes(List<int> bytes) {
  if (bytes.isEmpty) {
    throw const FormatException('ELF input is empty.');
  }
  if (bytes.length < 52) {
    throw const FormatException('ELF input is too short for an ELF header.');
  }
  if (bytes.length > elfMaxInputBytes) {
    throw ArgumentError('ELF input must be at most $elfMaxInputBytes bytes.');
  }
  for (final byte in bytes) {
    if (byte < 0 || byte > 255) {
      throw ArgumentError('ELF bytes must be between 0 and 255.');
    }
  }
}

/// Parses an ELF32 or ELF64 image, including section and program headers.
ElfInfo parseElfBytes(List<int> input) {
  _validateElfBytes(input);
  final bytes = Uint8List.fromList(input);
  if (bytes[0] != 0x7F ||
      bytes[1] != 0x45 ||
      bytes[2] != 0x4C ||
      bytes[3] != 0x46) {
    throw const FormatException('Invalid ELF magic; expected 7F 45 4C 46.');
  }
  final elfClass = bytes[4];
  if (elfClass != 1 && elfClass != 2) {
    throw FormatException('Unsupported ELF class $elfClass.');
  }
  final dataEncoding = bytes[5];
  if (dataEncoding != 1 && dataEncoding != 2) {
    throw FormatException('Unsupported ELF data encoding $dataEncoding.');
  }
  final is64 = elfClass == 2;
  final reader = _ElfReader(bytes, littleEndian: dataEncoding == 1);
  final warnings = <String>[];
  if (bytes[6] != 1) {
    throw FormatException('Unsupported ELF ident version ${bytes[6]}.');
  }
  final headerSize = is64 ? 64 : 52;
  if (bytes.length < headerSize) {
    throw const FormatException('ELF input is too short for its header.');
  }
  final osAbi = bytes[7];
  final abiVersion = bytes[8];
  final type = reader.u16(16);
  final machine = reader.u16(18);
  final version = reader.u32(20);
  final entryPoint = reader.address(24, is64);
  final programHeaderOffset = reader.address(is64 ? 32 : 28, is64);
  final sectionHeaderOffset = reader.address(is64 ? 40 : 32, is64);
  final flags = is64 ? reader.u32(48) : reader.u32(36);
  final declaredHeaderSize = reader.u16(is64 ? 52 : 40);
  final programHeaderEntrySize = reader.u16(is64 ? 54 : 42);
  final programHeaderCount = reader.u16(is64 ? 56 : 44);
  final sectionHeaderEntrySize = reader.u16(is64 ? 58 : 46);
  final sectionHeaderCount = reader.u16(is64 ? 60 : 48);
  final sectionNameTableIndex = reader.u16(is64 ? 62 : 50);
  if (declaredHeaderSize < headerSize) {
    warnings.add(
      'Header size $declaredHeaderSize is smaller than the $headerSize-byte '
      'structure.',
    );
  }
  if (programHeaderCount > _elfMaxSegments) {
    throw const FormatException('ELF has too many program headers.');
  }
  if (sectionHeaderCount > _elfMaxSections) {
    throw const FormatException('ELF has too many section headers.');
  }
  final expectedProgramEntry = is64 ? 56 : 32;
  final expectedSectionEntry = is64 ? 64 : 40;
  if (programHeaderCount > 0) {
    if (programHeaderEntrySize < expectedProgramEntry) {
      throw FormatException(
        'Program header entry size $programHeaderEntrySize is too small.',
      );
    }
    final total = programHeaderEntrySize * programHeaderCount;
    if (programHeaderOffset < 0 || programHeaderOffset + total > bytes.length) {
      throw const FormatException('Program header table exceeds file length.');
    }
  }
  if (sectionHeaderCount > 0) {
    if (sectionHeaderEntrySize < expectedSectionEntry) {
      throw FormatException(
        'Section header entry size $sectionHeaderEntrySize is too small.',
      );
    }
    final total = sectionHeaderEntrySize * sectionHeaderCount;
    if (sectionHeaderOffset < 0 ||
        sectionHeaderOffset > bytes.length ||
        total > bytes.length - sectionHeaderOffset) {
      throw const FormatException('Section header table exceeds file length.');
    }
  }
  final segments = <ElfSegment>[];
  for (var index = 0; index < programHeaderCount; index++) {
    final base = programHeaderOffset + index * programHeaderEntrySize;
    final segmentType = reader.u32(base);
    int segmentFlags;
    int offset;
    int virtualAddress;
    int physicalAddress;
    int fileSize;
    int memorySize;
    int align;
    if (is64) {
      segmentFlags = reader.u32(base + 4);
      offset = reader.u64(base + 8);
      virtualAddress = reader.u64(base + 16);
      physicalAddress = reader.u64(base + 24);
      fileSize = reader.u64(base + 32);
      memorySize = reader.u64(base + 40);
      align = reader.u64(base + 48);
    } else {
      offset = reader.u32(base + 4);
      virtualAddress = reader.u32(base + 8);
      physicalAddress = reader.u32(base + 12);
      fileSize = reader.u32(base + 16);
      memorySize = reader.u32(base + 20);
      segmentFlags = reader.u32(base + 24);
      align = reader.u32(base + 28);
    }
    if (fileSize > bytes.length - offset) {
      throw FormatException('Program header #$index data exceeds file length.');
    }
    segments.add(
      ElfSegment(
        index: index,
        type: segmentType,
        typeName: _elfSegmentTypeName(segmentType),
        flags: segmentFlags,
        offset: offset,
        virtualAddress: virtualAddress,
        physicalAddress: physicalAddress,
        fileSize: fileSize,
        memorySize: memorySize,
        align: align,
      ),
    );
  }
  final rawSections = <_ElfRawSection>[];
  for (var index = 0; index < sectionHeaderCount; index++) {
    final base = sectionHeaderOffset + index * sectionHeaderEntrySize;
    final nameOffset = reader.u32(base);
    final sectionType = reader.u32(base + 4);
    int sectionFlags;
    int address;
    int offset;
    int size;
    int link;
    int info;
    int align;
    int entrySize;
    if (is64) {
      sectionFlags = reader.u64(base + 8);
      address = reader.u64(base + 16);
      offset = reader.u64(base + 24);
      size = reader.u64(base + 32);
      link = reader.u32(base + 40);
      info = reader.u32(base + 44);
      align = reader.u64(base + 48);
      entrySize = reader.u64(base + 56);
    } else {
      sectionFlags = reader.u32(base + 8);
      address = reader.u32(base + 12);
      offset = reader.u32(base + 16);
      size = reader.u32(base + 20);
      link = reader.u32(base + 24);
      info = reader.u32(base + 28);
      align = reader.u32(base + 32);
      entrySize = reader.u32(base + 36);
    }
    if (sectionType != 8 && sectionType != 0 && size > 0) {
      if (offset > bytes.length || size > bytes.length - offset) {
        throw FormatException(
          'Section header #$index data exceeds file length.',
        );
      }
    }
    rawSections.add(
      _ElfRawSection(
        index: index,
        nameOffset: nameOffset,
        type: sectionType,
        flags: sectionFlags,
        address: address,
        offset: offset,
        size: size,
        link: link,
        info: info,
        align: align,
        entrySize: entrySize,
      ),
    );
  }
  List<int> sectionNameTable = const [];
  if (sectionNameTableIndex > 0 && sectionNameTableIndex < rawSections.length) {
    final table = rawSections[sectionNameTableIndex];
    if (table.type == 3 && table.size > 0) {
      sectionNameTable = reader.slice(table.offset, table.size);
    } else {
      warnings.add(
        'Section name table index $sectionNameTableIndex does not reference '
        'a STRTAB section.',
      );
    }
  } else if (sectionHeaderCount > 0) {
    warnings.add(
      'Section name table index $sectionNameTableIndex is out of range.',
    );
  }
  final sections = <ElfSection>[];
  for (final raw in rawSections) {
    final name = _elfCString(sectionNameTable, raw.nameOffset);
    sections.add(
      ElfSection(
        index: raw.index,
        name: name,
        type: raw.type,
        typeName: _elfSectionTypeName(raw.type),
        flags: raw.flags,
        address: raw.address,
        offset: raw.offset,
        size: raw.size,
        link: raw.link,
        info: raw.info,
        addressAlign: raw.align,
        entrySize: raw.entrySize,
      ),
    );
  }
  final symbols = <ElfSymbol>[];
  for (final section in sections) {
    final isSymtab = section.type == 2;
    final isDynsym = section.type == 11;
    if (!isSymtab && !isDynsym) continue;
    final entrySize = section.entrySize > 0
        ? section.entrySize
        : (is64 ? 24 : 16);
    final expected = is64 ? 24 : 16;
    if (entrySize < expected) {
      warnings.add(
        'Symbol table ${section.name.isEmpty ? '#${section.index}' : section.name} '
        'has an invalid entry size.',
      );
      continue;
    }
    if (section.link >= sections.length) {
      warnings.add(
        'Symbol table ${section.name.isEmpty ? '#${section.index}' : section.name} '
        'has an invalid string table link.',
      );
      continue;
    }
    final stringSection = sections[section.link];
    if (stringSection.size > 0 &&
        (stringSection.offset > bytes.length ||
            stringSection.size > bytes.length - stringSection.offset)) {
      warnings.add(
        'Symbol string table ${stringSection.name} is out of bounds.',
      );
      continue;
    }
    final stringTable = stringSection.size > 0
        ? reader.slice(stringSection.offset, stringSection.size)
        : const <int>[];
    var count = section.size ~/ entrySize;
    if (symbols.length + count > _elfMaxSymbols) {
      warnings.add('Symbol table limits truncated additional symbols.');
      count = _elfMaxSymbols - symbols.length;
      if (count < 0) count = 0;
    }
    for (var index = 0; index < count; index++) {
      final base = section.offset + index * entrySize;
      int nameOffset;
      int value;
      int symbolSize;
      int info;
      int other;
      int shndx;
      if (is64) {
        nameOffset = reader.u32(base);
        info = reader.u8(base + 4);
        other = reader.u8(base + 5);
        shndx = reader.u16(base + 6);
        value = reader.u64(base + 8);
        symbolSize = reader.u64(base + 16);
      } else {
        nameOffset = reader.u32(base);
        value = reader.u32(base + 4);
        symbolSize = reader.u32(base + 8);
        info = reader.u8(base + 12);
        other = reader.u8(base + 13);
        shndx = reader.u16(base + 14);
      }
      final binding = info >> 4;
      final symbolType = info & 0x0F;
      final visibility = other & 0x03;
      symbols.add(
        ElfSymbol(
          index: symbols.length,
          name: _elfCString(stringTable, nameOffset),
          value: value,
          size: symbolSize,
          binding: _elfSymbolBindings[binding] ?? 'BIND $binding',
          type: _elfSymbolTypes[symbolType] ?? 'TYPE $symbolType',
          visibility: _elfSymbolVisibilities[visibility] ?? 'VIS $visibility',
          sectionIndex: shndx,
          sectionName: _elfSymbolSectionName(shndx, sections),
          isDynamic: isDynsym,
        ),
      );
    }
  }
  return ElfInfo(
    fileSize: bytes.length,
    is64Bit: is64,
    littleEndian: reader.littleEndian,
    osAbi: osAbi,
    abiVersion: abiVersion,
    type: type,
    typeName: _elfTypeNames[type] ?? 'Type $type',
    machine: machine,
    machineName: _elfMachineNames[machine] ?? 'Machine $machine',
    version: version,
    entryPoint: entryPoint,
    programHeaderOffset: programHeaderOffset,
    sectionHeaderOffset: sectionHeaderOffset,
    flags: flags,
    headerSize: declaredHeaderSize,
    programHeaderEntrySize: programHeaderEntrySize,
    programHeaderCount: programHeaderCount,
    sectionHeaderEntrySize: sectionHeaderEntrySize,
    sectionHeaderCount: sectionHeaderCount,
    sectionNameTableIndex: sectionNameTableIndex,
    sections: List<ElfSection>.unmodifiable(sections),
    segments: List<ElfSegment>.unmodifiable(segments),
    symbols: List<ElfSymbol>.unmodifiable(symbols),
    warnings: List<String>.unmodifiable(warnings),
  );
}

class _ElfRawSection {
  const _ElfRawSection({
    required this.index,
    required this.nameOffset,
    required this.type,
    required this.flags,
    required this.address,
    required this.offset,
    required this.size,
    required this.link,
    required this.info,
    required this.align,
    required this.entrySize,
  });

  final int index;
  final int nameOffset;
  final int type;
  final int flags;
  final int address;
  final int offset;
  final int size;
  final int link;
  final int info;
  final int align;
  final int entrySize;
}

String _cleanElfBase64(String input) {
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

/// Decodes Base64 ELF bytes, accepting whitespace and data URLs.
Uint8List decodeElfBase64(String input) {
  if (input.length > elfMaxBase64Characters) {
    throw ArgumentError(
      'ELF Base64 input must be at most $elfMaxBase64Characters characters.',
    );
  }
  final cleaned = _cleanElfBase64(input);
  if (cleaned.isEmpty) {
    throw const FormatException('ELF Base64 input is required.');
  }
  List<int> decoded;
  try {
    decoded = base64Decode(cleaned);
  } on FormatException {
    throw const FormatException('Input is not valid Base64.');
  }
  return Uint8List.fromList(decoded);
}

/// Decodes Base64 ELF data and parses its headers, sections, and symbols.
ElfInfo inspectElfBase64(String input) {
  return parseElfBytes(decodeElfBase64(input));
}

class ElfInspectorScreen extends StatefulWidget {
  const ElfInspectorScreen({super.key});

  @override
  State<ElfInspectorScreen> createState() => _ElfInspectorScreenState();
}

class _ElfInspectorScreenState extends State<ElfInspectorScreen> {
  static const String _sampleBase64 =
      'f0VMRgIBAQAAAAAAAAAAAAEAPgABAAAAAAAAAAAAAAAAAAAAAAAAAPgBAAAAAAAAAAAAAEAAAAAAAEAADQAMAPMPHvpVSInliX38iXX4i1X8i0X4AcKLBQAAAAAB0F3DKgAAAGRleG9yAAAAAAAAAAAAAAAAAAAABAAAABAAAAAFAAAAR05VAAIAAMAEAAAAAwAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAABAAAABADx/wAAAAAAAAAAAAAAAAAAAAAAAAAAAwAFAAAAAAAAAAAAAAAAAAAAAAAOAAAAEQADAAAAAAAAAAAABAAAAAAAAAAZAAAAEQAGAAAAAAAAAAAACAAAAAAAAAAhAAAAEgABAAAAAAAAAAAAIAAAAAAAAAAAZWxmX3NhbXBsZS5jAGRhdGFfdmFsdWUAbWVzc2FnZQBhZGQAAAAAGAAAAAAAAAACAAAAAwAAAPz/////////AAAAAAAAAAABAAAAAgAAAAAAAAAAAAAAAC5zeW10YWIALnN0cnRhYgAuc2hzdHJ0YWIALnJlbGEudGV4dAAuZGF0YQAuYnNzAC5yb2RhdGEALnJlbGEuZGF0YS5yZWwubG9jYWwALm5vdGUuR05VLXN0YWNrAC5ub3RlLmdudS5wcm9wZXJ0eQAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAACAAAAABAAAABgAAAAAAAAAAAAAAAAAAAEAAAAAAAAAAIAAAAAAAAAAAAAAAAAAAAAEAAAAAAAAAAAAAAAAAAAAbAAAABAAAAEAAAAAAAAAAAAAAAAAAAABQAQAAAAAAABgAAAAAAAAACgAAAAEAAAAIAAAAAAAAABgAAAAAAAAAJgAAAAEAAAADAAAAAAAAAAAAAAAAAAAAYAAAAAAAAAAEAAAAAAAAAAAAAAAAAAAABAAAAAAAAAAAAAAAAAAAACwAAAAIAAAAAwAAAAAAAAAAAAAAAAAAAGQAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAEAAAAAAAAAAAAAAAAAAAAxAAAAAQAAAAIAAAAAAAAAAAAAAAAAAABkAAAAAAAAAAYAAAAAAAAAAAAAAAAAAAABAAAAAAAAAAAAAAAAAAAAPgAAAAEAAAADAAAAAAAAAAAAAAAAAAAAcAAAAAAAAAAIAAAAAAAAAAAAAAAAAAAACAAAAAAAAAAAAAAAAAAAADkAAAAEAAAAQAAAAAAAAAAAAAAAAAAAAGgBAAAAAAAAGAAAAAAAAAAKAAAABgAAAAgAAAAAAAAAGAAAAAAAAABOAAAAAQAAAAAAAAAAAAAAAAAAAAAAAAB4AAAAAAAAAAAAAAAAAAAAAAAAAAAAAAABAAAAAAAAAAAAAAAAAAAAXgAAAAcAAAACAAAAAAAAAAAAAAAAAAAAeAAAAAAAAAAgAAAAAAAAAAAAAAAAAAAACAAAAAAAAAAAAAAAAAAAAAEAAAACAAAAAAAAAAAAAAAAAAAAAAAAAJgAAAAAAAAAkAAAAAAAAAALAAAAAwAAAAgAAAAAAAAAGAAAAAAAAAAJAAAAAwAAAAAAAAAAAAAAAAAAAAAAAAAoAQAAAAAAACUAAAAAAAAAAAAAAAAAAAABAAAAAAAAAAAAAAAAAAAAEQAAAAMAAAAAAAAAAAAAAAAAAAAAAAAAgAEAAAAAAABxAAAAAAAAAAAAAAAAAAAAAQAAAAAAAAAAAAAAAAAAAA==';

  final _controller = TextEditingController(text: _sampleBase64);

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    ElfInfo? info;
    var error = '';
    try {
      info = inspectElfBase64(_controller.text);
    } on FormatException catch (caught) {
      error = caught.message;
    } on ArgumentError catch (caught) {
      error = '${caught.message}';
    }
    var summary = '';
    var sectionLines = '';
    var segmentLines = '';
    var symbolLines = '';
    if (info != null) {
      summary =
          '${info.className} · ${info.byteOrderName} · ${info.typeLabel} · '
          '${info.machineLabel}\n'
          'Entry: 0x${info.entryPoint.toRadixString(16)} · '
          'Sections: ${info.sectionHeaderCount} · '
          'Program headers: ${info.programHeaderCount} · '
          'Symbols: ${info.symbols.length}\n'
          'OS ABI: ${info.osAbiName} (${info.osAbi}) · '
          'ABI version: ${info.abiVersion} · '
          'ELF version: ${info.version} · '
          'Flags: 0x${info.flags.toRadixString(16)}\n'
          'Section headers @${info.sectionHeaderOffset} '
          '(${info.sectionHeaderCount} × ${info.sectionHeaderEntrySize} B) · '
          'Program headers @${info.programHeaderOffset} · '
          'Shstrtab #${info.sectionNameTableIndex} · '
          'File: ${info.fileSize} bytes'
          '${info.warnings.isEmpty ? '' : '\nWarnings: ${info.warnings.join(' ')}'}';
      final sections = <String>[];
      final sectionLimit = info.sections.length > 200
          ? 200
          : info.sections.length;
      for (var index = 0; index < sectionLimit; index++) {
        final section = info.sections[index];
        final label = section.name.isEmpty ? '(unnamed)' : section.name;
        sections.add(
          '#${section.index} $label · ${section.typeName} · '
          'flags ${section.flagsText} · addr 0x${section.address.toRadixString(16)} · '
          'offset ${section.offset} · size ${section.size} B · '
          'align ${section.addressAlign}'
          '${section.link == 0 ? '' : ' · link ${section.link}'}'
          '${section.info == 0 ? '' : ' · info ${section.info}'}'
          '${section.entrySize == 0 ? '' : ' · entsize ${section.entrySize}'}',
        );
      }
      if (info.sections.length > sectionLimit) {
        sections.add(
          '… ${info.sections.length - sectionLimit} additional section(s) omitted.',
        );
      }
      sectionLines = sections.join('\n');
      final segments = <String>[];
      final segmentLimit = info.segments.length > 100
          ? 100
          : info.segments.length;
      for (var index = 0; index < segmentLimit; index++) {
        final segment = info.segments[index];
        segments.add(
          '#${segment.index} ${segment.typeName} · flags ${segment.flagsText} · '
          'offset ${segment.offset} · vaddr 0x${segment.virtualAddress.toRadixString(16)} · '
          'paddr 0x${segment.physicalAddress.toRadixString(16)} · '
          'filesz ${segment.fileSize} B · memsz ${segment.memorySize} B · '
          'align ${segment.align}',
        );
      }
      if (info.segments.length > segmentLimit) {
        segments.add(
          '… ${info.segments.length - segmentLimit} additional segment(s) omitted.',
        );
      }
      segmentLines = segments.join('\n');
      final symbols = <String>[];
      final symbolLimit = info.symbols.length > 200 ? 200 : info.symbols.length;
      for (var index = 0; index < symbolLimit; index++) {
        final symbol = info.symbols[index];
        symbols.add(
          '#${symbol.index} ${symbol.name.isEmpty ? '(null)' : symbol.name} · '
          '${symbol.type} · ${symbol.binding} · ${symbol.visibility} · '
          'value 0x${symbol.value.toRadixString(16)} · '
          'size ${symbol.size} B · '
          'section ${symbol.sectionIndex} (${symbol.sectionName})'
          '${symbol.isDynamic ? ' · dynamic' : ''}',
        );
      }
      if (info.symbols.length > symbolLimit) {
        symbols.add(
          '… ${info.symbols.length - symbolLimit} additional symbol(s) omitted.',
        );
      }
      symbolLines = symbols.join('\n');
    }
    final report = [
      summary,
      if (sectionLines.isNotEmpty) 'Sections\n$sectionLines',
      if (segmentLines.isNotEmpty) 'Program headers\n$segmentLines',
      if (symbolLines.isNotEmpty) 'Symbols\n$symbolLines',
    ].join('\n\n');
    return Scaffold(
      appBar: AppBar(title: const Text('ELF Binary Inspector')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text(
            'Inspect ELF32/ELF64 objects and executables from Base64: byte '
            'order, machine, entry point, program headers, section headers, '
            'flags, and symbol tables.',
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
              labelText: 'ELF Base64',
              helperText: 'Base64 of an ELF file or object (max 500 KB).',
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
                            'ELF summary',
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
            if (info.segments.isNotEmpty) ...[
              const SizedBox(height: 12),
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(12),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Text(
                        'Program headers (${info.segments.length})',
                        style: theme.textTheme.titleSmall?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 8),
                      SelectableText(
                        segmentLines,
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
            const SizedBox(height: 12),
            Card(
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text(
                      'Symbols (${info.symbols.length})',
                      style: theme.textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 8),
                    SelectableText(
                      symbolLines,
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
