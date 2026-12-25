import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter/material.dart';

import '../../../core/widgets/shared_widgets.dart';

const int machOMaxInputBytes = 500000;
const int machOMaxBase64Characters = 1000000;
const int _machOMaxCommands = 2048;
const int _machOMaxSections = 4096;
const int _machOMaxSymbols = 20000;

const Map<int, String> _machOCpuNames = {
  7: 'x86',
  0x01000007: 'x86-64',
  12: 'ARM',
  0x0100000C: 'ARM64',
  0x0200000C: 'ARM64_32',
  18: 'PowerPC',
  0x01000012: 'PowerPC64',
};

const Map<int, String> _machOFileTypes = {
  1: 'MH_OBJECT',
  2: 'MH_EXECUTE',
  3: 'MH_FVMLIB',
  4: 'MH_CORE',
  5: 'MH_PRELOAD',
  6: 'MH_DYLIB',
  7: 'MH_DYLINKER',
  8: 'MH_BUNDLE',
  9: 'MH_DYLIB_STUB',
  10: 'MH_DSYM',
  11: 'MH_KEXT_BUNDLE',
  12: 'MH_FILESET',
};

const Map<int, String> _machOCommandNames = {
  0x1: 'LC_SEGMENT',
  0x2: 'LC_SYMTAB',
  0x3: 'LC_SYMSEG',
  0x4: 'LC_THREAD',
  0x5: 'LC_UNIXTHREAD',
  0x6: 'LC_LOADFVMLIB',
  0x7: 'LC_IDFVMLIB',
  0x8: 'LC_IDENT',
  0x9: 'LC_FVMFILE',
  0xA: 'LC_PREPAGE',
  0xB: 'LC_DYSYMTAB',
  0xC: 'LC_LOAD_DYLIB',
  0xD: 'LC_ID_DYLIB',
  0xE: 'LC_LOAD_DYLINKER',
  0xF: 'LC_ID_DYLINKER',
  0x10: 'LC_PREBOUND_DYLIB',
  0x11: 'LC_ROUTINES',
  0x12: 'LC_SUB_FRAMEWORK',
  0x13: 'LC_SUB_UMBRELLA',
  0x14: 'LC_SUB_CLIENT',
  0x15: 'LC_SUB_LIBRARY',
  0x16: 'LC_TWOLEVEL_HINTS',
  0x17: 'LC_PREBIND_CKSUM',
  0x80000018: 'LC_LOAD_WEAK_DYLIB',
  0x19: 'LC_SEGMENT_64',
  0x1A: 'LC_ROUTINES_64',
  0x1B: 'LC_UUID',
  0x8000001C: 'LC_RPATH',
  0x1D: 'LC_CODE_SIGNATURE',
  0x1E: 'LC_SEGMENT_SPLIT_INFO',
  0x8000001F: 'LC_REEXPORT_DYLIB',
  0x20: 'LC_LAZY_LOAD_DYLIB',
  0x21: 'LC_ENCRYPTION_INFO',
  0x22: 'LC_DYLD_INFO',
  0x80000022: 'LC_DYLD_INFO_ONLY',
  0x80000023: 'LC_LOAD_UPWARD_DYLIB',
  0x24: 'LC_VERSION_MIN_MACOSX',
  0x25: 'LC_VERSION_MIN_IPHONEOS',
  0x26: 'LC_FUNCTION_STARTS',
  0x27: 'LC_DYLD_ENVIRONMENT',
  0x2F: 'LC_VERSION_MIN_TVOS',
  0x30: 'LC_VERSION_MIN_WATCHOS',
  0x80000028: 'LC_MAIN',
  0x29: 'LC_DATA_IN_CODE',
  0x2A: 'LC_SOURCE_VERSION',
  0x2B: 'LC_DYLIB_CODE_SIGN_DRS',
  0x2C: 'LC_ENCRYPTION_INFO_64',
  0x2D: 'LC_LINKER_OPTION',
  0x2E: 'LC_LINKER_OPTIMIZATION_HINT',
  0x32: 'LC_BUILD_VERSION',
  0x33: 'LC_DYLD_EXPORTS_TRIE',
  0x80000034: 'LC_DYLD_CHAINED_FIXUPS',
};

const Map<int, String> _machOPlatforms = {
  1: 'macOS',
  2: 'iOS',
  3: 'tvOS',
  4: 'watchOS',
  5: 'bridgeOS',
  6: 'Mac Catalyst',
  7: 'iOS Simulator',
  8: 'tvOS Simulator',
  9: 'watchOS Simulator',
  10: 'DriverKit',
  11: 'visionOS',
  12: 'visionOS Simulator',
};

const Map<int, String> _machOSectionTypes = {
  0x0: 'S_REGULAR',
  0x1: 'S_ZEROFILL',
  0x2: 'S_CSTRING_LITERALS',
  0x3: 'S_4BYTE_LITERALS',
  0x4: 'S_8BYTE_LITERALS',
  0x5: 'S_LITERAL_POINTERS',
  0x6: 'S_NON_LAZY_SYMBOL_POINTERS',
  0x7: 'S_LAZY_SYMBOL_POINTERS',
  0x8: 'S_SYMBOL_STUBS',
  0x9: 'S_MOD_INIT_FUNC_POINTERS',
  0xA: 'S_MOD_TERM_FUNC_POINTERS',
  0xB: 'S_COALESCED',
  0xC: 'S_GB_ZEROFILL',
  0xD: 'S_INTERPOSING',
  0xE: 'S_16BYTE_LITERALS',
  0xF: 'S_DTRACE_DOF',
  0x10: 'S_LAZY_DYLIB_SYMBOL_POINTERS',
  0x11: 'S_THREAD_LOCAL_REGULAR',
  0x12: 'S_THREAD_LOCAL_ZEROFILL',
  0x13: 'S_THREAD_LOCAL_VARIABLES',
  0x14: 'S_THREAD_LOCAL_VARIABLE_POINTERS',
  0x15: 'S_THREAD_LOCAL_INIT_FUNCTION_POINTERS',
};

class _MachOReader {
  _MachOReader(this.bytes, this.endian) : data = ByteData.sublistView(bytes);

  final Uint8List bytes;
  final Endian endian;
  final ByteData data;

  void check(int offset, int length, String context) {
    if (offset < 0 || length < 0 || offset + length > bytes.length) {
      throw FormatException('Mach-O $context is truncated or out of bounds.');
    }
  }

  int u8(int offset) {
    check(offset, 1, 'byte');
    return bytes[offset];
  }

  int u16(int offset) {
    check(offset, 2, 'field');
    return data.getUint16(offset, endian);
  }

  int u32(int offset) {
    check(offset, 4, 'field');
    return data.getUint32(offset, endian);
  }

  int u64(int offset) {
    check(offset, 8, 'field');
    final value = data.getUint64(offset, endian);
    if (value < 0) {
      throw const FormatException('Mach-O 64-bit value is out of range.');
    }
    return value;
  }
}

String _machOCString(List<int> table, int offset) {
  if (offset < 0 || offset >= table.length) return '';
  var end = offset;
  while (end < table.length && table[end] != 0) {
    end++;
  }
  return utf8.decode(table.sublist(offset, end), allowMalformed: true);
}

String _machOFixedName(List<int> bytes, int offset, int length) {
  var end = offset;
  final limit = offset + length;
  while (end < limit && end < bytes.length && bytes[end] != 0) {
    end++;
  }
  return utf8.decode(bytes.sublist(offset, end), allowMalformed: true);
}

String _machOVersion(int value) {
  final major = (value >> 16) & 0xFFFF;
  final minor = (value >> 8) & 0xFF;
  final patch = value & 0xFF;
  return '$major.$minor.$patch';
}

String _machOFlags(int flags) {
  final names = <String>[];
  const mapping = {
    0x00000001: 'NOUNDEFS',
    0x00000002: 'INCRLINK',
    0x00000004: 'DYLDLINK',
    0x00000008: 'BINDATLOAD',
    0x00000010: 'PREBOUND',
    0x00000020: 'SPLIT_SEGS',
    0x00000040: 'LAZY_INIT',
    0x00000080: 'TWOLEVEL',
    0x00000100: 'FORCE_FLAT',
    0x00000200: 'NOMULTIDEFS',
    0x00000400: 'NOFIXPREBINDING',
    0x00000800: 'PREBINDABLE',
    0x00001000: 'ALLMODSBOUND',
    0x00002000: 'SUBSECTIONS_VIA_SYMBOLS',
    0x00004000: 'CANONICAL',
    0x00008000: 'WEAK_DEFINES',
    0x00010000: 'BINDS_TO_WEAK',
    0x00020000: 'ALLOW_STACK_EXECUTION',
    0x00040000: 'ROOT_SAFE',
    0x00080000: 'SETUID_SAFE',
    0x00100000: 'NO_REEXPORTED_DYLIBS',
    0x00200000: 'PIE',
    0x00400000: 'DEAD_STRIPPABLE_DYLIB',
    0x00800000: 'HAS_TLV_DESCRIPTORS',
    0x01000000: 'NO_HEAP_EXECUTION',
    0x02000000: 'APP_EXTENSION_SAFE',
    0x04000000: 'NLIST_OUTOFSYNC_WITH_DYLDINFO',
    0x08000000: 'SIM_SUPPORT',
    0x10000000: 'DYLIB_IN_CACHE',
  };
  for (final entry in mapping.entries) {
    if (flags & entry.key != 0) names.add(entry.value);
  }
  return names.isEmpty ? 'none' : names.join(' | ');
}

String _machOProtection(int value) {
  final buffer = StringBuffer();
  buffer.write(value & 1 != 0 ? 'r' : '-');
  buffer.write(value & 2 != 0 ? 'w' : '-');
  buffer.write(value & 4 != 0 ? 'x' : '-');
  return buffer.toString();
}

String _machOSectionFlags(int flags) {
  final type = flags & 0xFF;
  final typeName = _machOSectionTypes[type] ?? 'S_TYPE_$type';
  final attrs = <String>[];
  if (flags & 0x80000000 != 0) attrs.add('PURE_INSTRUCTIONS');
  if (flags & 0x00000400 != 0) attrs.add('SOME_INSTRUCTIONS');
  if (flags & 0x02000000 != 0) attrs.add('DEBUG');
  if (flags & 0x04000000 != 0) attrs.add('SELF_MODIFYING_CODE');
  if (flags & 0x00000100 != 0) attrs.add('LOC_RELOC');
  if (flags & 0x00000200 != 0) attrs.add('EXT_RELOC');
  if (flags & 0x20000000 != 0) attrs.add('STRIP_STATIC_SYMS');
  if (flags & 0x10000000 != 0) attrs.add('NO_DEAD_STRIP');
  if (flags & 0x08000000 != 0) attrs.add('LIVE_SUPPORT');
  if (attrs.isEmpty) return typeName;
  return '$typeName | ${attrs.join(' | ')}';
}

class MachOSection {
  const MachOSection({
    required this.index,
    required this.sectionName,
    required this.segmentName,
    required this.address,
    required this.size,
    required this.offset,
    required this.align,
    required this.relocationOffset,
    required this.relocationCount,
    required this.flags,
    required this.reserved1,
    required this.reserved2,
    required this.reserved3,
  });

  final int index;
  final String sectionName;
  final String segmentName;
  final int address;
  final int size;
  final int offset;
  final int align;
  final int relocationOffset;
  final int relocationCount;
  final int flags;
  final int reserved1;
  final int reserved2;
  final int reserved3;

  String get flagsText => _machOSectionFlags(flags);
}

class MachOSegment {
  const MachOSegment({
    required this.index,
    required this.name,
    required this.vmAddress,
    required this.vmSize,
    required this.fileOffset,
    required this.fileSize,
    required this.maxProtection,
    required this.initialProtection,
    required this.flagCount,
    required this.sections,
  });

  final int index;
  final String name;
  final int vmAddress;
  final int vmSize;
  final int fileOffset;
  final int fileSize;
  final int maxProtection;
  final int initialProtection;
  final int flagCount;
  final List<MachOSection> sections;

  String get maxProtectionText => _machOProtection(maxProtection);
  String get initialProtectionText => _machOProtection(initialProtection);
}

class MachOLoadCommand {
  const MachOLoadCommand({
    required this.index,
    required this.cmd,
    required this.name,
    required this.size,
    required this.detail,
  });

  final int index;
  final int cmd;
  final String name;
  final int size;
  final String detail;
}

class MachOSymbol {
  const MachOSymbol({
    required this.index,
    required this.name,
    required this.stringIndex,
    required this.typeFlags,
    required this.typeName,
    required this.sectionIndex,
    required this.description,
    required this.value,
    required this.isExternal,
    required this.isDebug,
  });

  final int index;
  final String name;
  final int stringIndex;
  final int typeFlags;
  final String typeName;
  final int sectionIndex;
  final int description;
  final int value;
  final bool isExternal;
  final bool isDebug;
}

class MachOInfo {
  const MachOInfo({
    required this.fileSize,
    required this.is64Bit,
    required this.littleEndian,
    required this.cpuType,
    required this.cpuSubtype,
    required this.fileType,
    required this.commandCount,
    required this.sizeOfCommands,
    required this.flags,
    required this.commands,
    required this.segments,
    required this.sections,
    required this.symbols,
    required this.entryPointOffset,
    required this.uuid,
    required this.warnings,
  });

  final int fileSize;
  final bool is64Bit;
  final bool littleEndian;
  final int cpuType;
  final int cpuSubtype;
  final int fileType;
  final int commandCount;
  final int sizeOfCommands;
  final int flags;
  final List<MachOLoadCommand> commands;
  final List<MachOSegment> segments;
  final List<MachOSection> sections;
  final List<MachOSymbol> symbols;
  final int? entryPointOffset;
  final String? uuid;
  final List<String> warnings;

  String get magicName => is64Bit ? 'Mach-O 64-bit' : 'Mach-O 32-bit';
  String get byteOrderName => littleEndian ? 'little-endian' : 'big-endian';
  String get cpuName =>
      _machOCpuNames[cpuType] ?? 'CPU 0x${cpuType.toRadixString(16)}';
  String get fileTypeName => _machOFileTypes[fileType] ?? 'File type $fileType';
  String get flagsText => _machOFlags(flags);
}

void _validateMachOBytes(List<int> bytes) {
  if (bytes.isEmpty) {
    throw const FormatException('Mach-O input is empty.');
  }
  if (bytes.length < 28) {
    throw const FormatException('Mach-O input is too short for its header.');
  }
  if (bytes.length > machOMaxInputBytes) {
    throw ArgumentError(
      'Mach-O input must be at most $machOMaxInputBytes bytes.',
    );
  }
  for (final byte in bytes) {
    if (byte < 0 || byte > 255) {
      throw ArgumentError('Mach-O bytes must be between 0 and 255.');
    }
  }
}

/// Parses thin Mach-O 32/64 images in either byte order.
MachOInfo parseMachOBytes(List<int> input) {
  _validateMachOBytes(input);
  final bytes = Uint8List.fromList(input);
  bool is64;
  bool littleEndian;
  if (bytes[0] == 0xCF &&
      bytes[1] == 0xFA &&
      bytes[2] == 0xED &&
      bytes[3] == 0xFE) {
    is64 = true;
    littleEndian = true;
  } else if (bytes[0] == 0xCE &&
      bytes[1] == 0xFA &&
      bytes[2] == 0xED &&
      bytes[3] == 0xFE) {
    is64 = false;
    littleEndian = true;
  } else if (bytes[0] == 0xFE &&
      bytes[1] == 0xED &&
      bytes[2] == 0xFA &&
      bytes[3] == 0xCF) {
    is64 = true;
    littleEndian = false;
  } else if (bytes[0] == 0xFE &&
      bytes[1] == 0xED &&
      bytes[2] == 0xFA &&
      bytes[3] == 0xCE) {
    is64 = false;
    littleEndian = false;
  } else if (bytes[0] == 0xCA && bytes[1] == 0xFE) {
    throw const FormatException(
      'Fat/universal Mach-O binaries are not supported; extract a thin slice.',
    );
  } else {
    throw const FormatException('Invalid Mach-O magic.');
  }
  final reader = _MachOReader(bytes, littleEndian ? Endian.little : Endian.big);
  final headerSize = is64 ? 32 : 28;
  final cpuType = reader.u32(4);
  final cpuSubtype = reader.u32(8);
  final fileType = reader.u32(12);
  final commandCount = reader.u32(16);
  final sizeOfCommands = reader.u32(20);
  final flags = reader.u32(24);
  if (commandCount > _machOMaxCommands) {
    throw const FormatException('Mach-O has too many load commands.');
  }
  if (headerSize + sizeOfCommands > bytes.length) {
    throw const FormatException('Mach-O load commands exceed file length.');
  }
  final commandRegionEnd = headerSize + sizeOfCommands;
  final warnings = <String>[];
  final commands = <MachOLoadCommand>[];
  final segments = <MachOSegment>[];
  final sections = <MachOSection>[];
  int? entryPointOffset;
  String? uuid;
  int? symtabOffset;
  int? symbolCount;
  int? stringTableOffset;
  int? stringTableSize;
  var offset = headerSize;
  for (var index = 0; index < commandCount; index++) {
    if (offset + 8 > commandRegionEnd) {
      throw const FormatException('Mach-O load command is truncated.');
    }
    final cmd = reader.u32(offset);
    final cmdSize = reader.u32(offset + 4);
    if (cmdSize < 8 || offset + cmdSize > commandRegionEnd) {
      throw FormatException('Mach-O load command #$index has invalid size.');
    }
    final commandEnd = offset + cmdSize;
    var detail = '$cmdSize bytes';
    if (cmd == 0x1 || cmd == 0x19) {
      final segment64 = cmd == 0x19;
      final minimum = segment64 ? 72 : 56;
      if (cmdSize < minimum) {
        throw FormatException('Mach-O segment command #$index is too small.');
      }
      final segmentName = _machOFixedName(reader.bytes, offset + 8, 16);
      final vmAddress = segment64
          ? reader.u64(offset + 24)
          : reader.u32(offset + 24);
      final vmSize = segment64
          ? reader.u64(offset + 32)
          : reader.u32(offset + 28);
      final fileOffset = segment64
          ? reader.u64(offset + 40)
          : reader.u32(offset + 32);
      final fileSize = segment64
          ? reader.u64(offset + 48)
          : reader.u32(offset + 36);
      final maxProtection = reader.u32(offset + (segment64 ? 56 : 40));
      final initialProtection = reader.u32(offset + (segment64 ? 60 : 44));
      final sectionCount = reader.u32(offset + (segment64 ? 64 : 48));
      final flagCount = reader.u32(offset + (segment64 ? 68 : 52));
      final sectionEntrySize = segment64 ? 80 : 68;
      if (sectionCount > _machOMaxSections ||
          minimum + sectionCount * sectionEntrySize > cmdSize) {
        throw FormatException(
          'Mach-O segment command #$index has invalid section count.',
        );
      }
      if (fileSize > bytes.length - fileOffset) {
        throw FormatException(
          'Mach-O segment "$segmentName" exceeds file length.',
        );
      }
      final segmentSections = <MachOSection>[];
      for (
        var sectionOffsetIndex = 0;
        sectionOffsetIndex < sectionCount;
        sectionOffsetIndex++
      ) {
        final base = offset + minimum + sectionOffsetIndex * sectionEntrySize;
        final sectionName = _machOFixedName(reader.bytes, base, 16);
        final sectionSegment = _machOFixedName(reader.bytes, base + 16, 16);
        int address;
        int size;
        int sectionOffset;
        int align;
        int relocationOffset;
        int relocationCount;
        int sectionFlags;
        int reserved1;
        int reserved2;
        int reserved3;
        if (segment64) {
          address = reader.u64(base + 32);
          size = reader.u64(base + 40);
          sectionOffset = reader.u32(base + 48);
          align = reader.u32(base + 52);
          relocationOffset = reader.u32(base + 56);
          relocationCount = reader.u32(base + 60);
          sectionFlags = reader.u32(base + 64);
          reserved1 = reader.u32(base + 68);
          reserved2 = reader.u32(base + 72);
          reserved3 = reader.u32(base + 76);
        } else {
          address = reader.u32(base + 32);
          size = reader.u32(base + 36);
          sectionOffset = reader.u32(base + 40);
          align = reader.u32(base + 44);
          relocationOffset = reader.u32(base + 48);
          relocationCount = reader.u32(base + 52);
          sectionFlags = reader.u32(base + 56);
          reserved1 = reader.u32(base + 60);
          reserved2 = reader.u32(base + 64);
          reserved3 = 0;
        }
        final sectionType = sectionFlags & 0xFF;
        final isZeroFill =
            sectionType == 0x1 || sectionType == 0xC || sectionType == 0x12;
        if (!isZeroFill &&
            size > 0 &&
            (sectionOffset > bytes.length ||
                size > bytes.length - sectionOffset)) {
          throw FormatException(
            'Mach-O section "$sectionName" exceeds file length.',
          );
        }
        final section = MachOSection(
          index: sections.length + 1,
          sectionName: sectionName,
          segmentName: sectionSegment.isEmpty ? segmentName : sectionSegment,
          address: address,
          size: size,
          offset: sectionOffset,
          align: align,
          relocationOffset: relocationOffset,
          relocationCount: relocationCount,
          flags: sectionFlags,
          reserved1: reserved1,
          reserved2: reserved2,
          reserved3: reserved3,
        );
        sections.add(section);
        segmentSections.add(section);
      }
      segments.add(
        MachOSegment(
          index: segments.length + 1,
          name: segmentName,
          vmAddress: vmAddress,
          vmSize: vmSize,
          fileOffset: fileOffset,
          fileSize: fileSize,
          maxProtection: maxProtection,
          initialProtection: initialProtection,
          flagCount: flagCount,
          sections: List<MachOSection>.unmodifiable(segmentSections),
        ),
      );
      detail =
          '$segmentName · vmaddr 0x${vmAddress.toRadixString(16)} · '
          'vmsize 0x${vmSize.toRadixString(16)} · '
          'fileoff $fileOffset · filesize $fileSize B · '
          'prot ${_machOProtection(initialProtection)} / '
          '${_machOProtection(maxProtection)} · '
          '$sectionCount section(s) · flags $flagCount';
    } else if (cmd == 0x2) {
      if (cmdSize < 24) {
        throw FormatException('Mach-O LC_SYMTAB command #$index is too small.');
      }
      final parsedSymoff = reader.u32(offset + 8);
      final parsedNsyms = reader.u32(offset + 12);
      final parsedStroff = reader.u32(offset + 16);
      final parsedStrsize = reader.u32(offset + 20);
      if (parsedNsyms > _machOMaxSymbols) {
        throw const FormatException('Mach-O symbol table is too large.');
      }
      if (parsedNsyms > 0 &&
          (parsedSymoff > bytes.length ||
              parsedNsyms * (is64 ? 16 : 12) > bytes.length - parsedSymoff)) {
        throw const FormatException('Mach-O symbol table exceeds file length.');
      }
      if (parsedStroff > bytes.length ||
          parsedStrsize > bytes.length - parsedStroff) {
        throw const FormatException('Mach-O string table exceeds file length.');
      }
      symtabOffset ??= parsedSymoff;
      symbolCount ??= parsedNsyms;
      stringTableOffset ??= parsedStroff;
      stringTableSize ??= parsedStrsize;
      detail =
          'symoff 0x${parsedSymoff.toRadixString(16)} · '
          '$parsedNsyms symbol(s) · stroff 0x${parsedStroff.toRadixString(16)} · '
          '$parsedStrsize B string table';
    } else if (cmd == 0x1B) {
      if (cmdSize < 24) {
        throw FormatException('Mach-O LC_UUID command #$index is too small.');
      }
      final hex = <String>[];
      for (var byteIndex = 0; byteIndex < 16; byteIndex++) {
        hex.add(
          reader
              .u8(offset + 8 + byteIndex)
              .toRadixString(16)
              .padLeft(2, '0')
              .toUpperCase(),
        );
      }
      final value =
          '${hex.sublist(0, 4).join()}-${hex.sublist(4, 6).join()}-'
          '${hex.sublist(6, 8).join()}-${hex.sublist(8, 10).join()}-'
          '${hex.sublist(10, 16).join()}';
      uuid ??= value;
      detail = value;
    } else if (cmd == 0x80000028) {
      if (cmdSize < 24) {
        throw FormatException('Mach-O LC_MAIN command #$index is too small.');
      }
      final parsedEntry = reader.u64(offset + 8);
      final stackSize = reader.u64(offset + 16);
      entryPointOffset ??= parsedEntry;
      detail =
          'entryoff 0x${parsedEntry.toRadixString(16)} · '
          'stacksize $stackSize B';
    } else if (cmd == 0x32) {
      if (cmdSize < 24) {
        throw FormatException(
          'Mach-O LC_BUILD_VERSION command #$index is too small.',
        );
      }
      final platform = reader.u32(offset + 8);
      final minos = reader.u32(offset + 12);
      final sdk = reader.u32(offset + 16);
      final toolCount = reader.u32(offset + 20);
      if (toolCount > 128 || 24 + toolCount * 8 > cmdSize) {
        throw const FormatException('Mach-O build tools exceed command size.');
      }
      detail =
          '${_machOPlatforms[platform] ?? 'Platform $platform'} · '
          'minos ${_machOVersion(minos)} · sdk ${_machOVersion(sdk)} · '
          '$toolCount tool(s)';
    } else if (cmd == 0xC ||
        cmd == 0xD ||
        cmd == 0x80000018 ||
        cmd == 0x8000001F ||
        cmd == 0x20 ||
        cmd == 0x80000023) {
      if (cmdSize < 24) {
        throw FormatException('Mach-O dylib command #$index is too small.');
      }
      final nameOffset = reader.u32(offset + 8);
      if (nameOffset >= cmdSize) {
        throw FormatException(
          'Mach-O dylib command #$index name offset is out of range.',
        );
      }
      final name = _machOCString(
        reader.bytes.sublist(offset, commandEnd),
        nameOffset,
      );
      final timestamp = reader.u32(offset + 12);
      final currentVersion = reader.u32(offset + 16);
      final compatibilityVersion = reader.u32(offset + 20);
      detail =
          '"$name" · timestamp $timestamp · '
          'version ${_machOVersion(currentVersion)} · '
          'compat ${_machOVersion(compatibilityVersion)}';
    } else if (cmd == 0xE || cmd == 0xF || cmd == 0x8000001C || cmd == 0x27) {
      if (cmdSize < 12) {
        throw FormatException('Mach-O path command #$index is too small.');
      }
      final nameOffset = reader.u32(offset + 8);
      if (nameOffset >= cmdSize) {
        throw FormatException(
          'Mach-O path command #$index name offset is out of range.',
        );
      }
      detail =
          '"${_machOCString(reader.bytes.sublist(offset, commandEnd), nameOffset)}"';
    } else if (cmd == 0x24 || cmd == 0x25 || cmd == 0x2F || cmd == 0x30) {
      if (cmdSize < 16) {
        throw FormatException(
          'Mach-O min version command #$index is too small.',
        );
      }
      detail =
          'version ${_machOVersion(reader.u32(offset + 8))} · '
          'sdk ${_machOVersion(reader.u32(offset + 12))}';
    } else if (cmd == 0x1D ||
        cmd == 0x1E ||
        cmd == 0x26 ||
        cmd == 0x29 ||
        cmd == 0x2B ||
        cmd == 0x2E ||
        cmd == 0x33 ||
        cmd == 0x80000034) {
      if (cmdSize < 16) {
        throw FormatException('Mach-O linkedit command #$index is too small.');
      }
      final dataOffset = reader.u32(offset + 8);
      final dataSize = reader.u32(offset + 12);
      detail =
          'dataoff 0x${dataOffset.toRadixString(16)} · '
          'datasize $dataSize B';
    } else if (cmd == 0x2A) {
      if (cmdSize < 16) {
        throw FormatException(
          'Mach-O LC_SOURCE_VERSION command #$index is too small.',
        );
      }
      final version = reader.u64(offset + 8);
      detail = 'source version 0x${version.toRadixString(16)}';
    }
    commands.add(
      MachOLoadCommand(
        index: index + 1,
        cmd: cmd,
        name: _machOCommandNames[cmd] ?? 'LC_0x${cmd.toRadixString(16)}',
        size: cmdSize,
        detail: detail,
      ),
    );
    offset = commandEnd;
  }
  if (offset != commandRegionEnd) {
    warnings.add(
      '${commandRegionEnd - offset} unused byte(s) at the end of load commands.',
    );
  }
  final symbols = <MachOSymbol>[];
  if (symtabOffset != null &&
      symbolCount != null &&
      stringTableOffset != null &&
      stringTableSize != null) {
    final stringTable = reader.bytes.sublist(
      stringTableOffset,
      stringTableOffset + stringTableSize,
    );
    final entrySize = is64 ? 16 : 12;
    for (var index = 0; index < symbolCount; index++) {
      final base = symtabOffset + index * entrySize;
      final strIndex = reader.u32(base);
      final typeFlags = reader.u8(base + 4);
      final sectionIndex = reader.u8(base + 5);
      final description = reader.u16(base + 6);
      final value = is64 ? reader.u64(base + 8) : reader.u32(base + 8);
      final isDebug = typeFlags & 0xE0 != 0;
      final isExternal = typeFlags & 0x01 != 0;
      final typeCode = typeFlags & 0x0E;
      final typeName = isDebug
          ? 'DEBUG'
          : switch (typeCode) {
              0x0 => 'UNDEFINED',
              0x2 => 'ABSOLUTE',
              0xA => 'INDR',
              0xC => 'PBUD',
              0xE => 'SECTION',
              _ => 'TYPE_0x${typeCode.toRadixString(16)}',
            };
      symbols.add(
        MachOSymbol(
          index: index,
          name: _machOCString(stringTable, strIndex),
          stringIndex: strIndex,
          typeFlags: typeFlags,
          typeName: typeName,
          sectionIndex: sectionIndex,
          description: description,
          value: value,
          isExternal: isExternal,
          isDebug: isDebug,
        ),
      );
    }
  }
  return MachOInfo(
    fileSize: bytes.length,
    is64Bit: is64,
    littleEndian: littleEndian,
    cpuType: cpuType,
    cpuSubtype: cpuSubtype,
    fileType: fileType,
    commandCount: commandCount,
    sizeOfCommands: sizeOfCommands,
    flags: flags,
    commands: List<MachOLoadCommand>.unmodifiable(commands),
    segments: List<MachOSegment>.unmodifiable(segments),
    sections: List<MachOSection>.unmodifiable(sections),
    symbols: List<MachOSymbol>.unmodifiable(symbols),
    entryPointOffset: entryPointOffset,
    uuid: uuid,
    warnings: List<String>.unmodifiable(warnings),
  );
}

String _cleanMachOBase64(String input) {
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

/// Decodes Base64 Mach-O bytes, accepting whitespace and data URLs.
Uint8List decodeMachOBase64(String input) {
  if (input.length > machOMaxBase64Characters) {
    throw ArgumentError(
      'Mach-O Base64 input must be at most $machOMaxBase64Characters characters.',
    );
  }
  final cleaned = _cleanMachOBase64(input);
  if (cleaned.isEmpty) {
    throw const FormatException('Mach-O Base64 input is required.');
  }
  List<int> decoded;
  try {
    decoded = base64Decode(cleaned);
  } on FormatException {
    throw const FormatException('Input is not valid Base64.');
  }
  return Uint8List.fromList(decoded);
}

/// Decodes Base64 Mach-O data and inspects headers, commands, and symbols.
MachOInfo inspectMachOBase64(String input) {
  return parseMachOBytes(decodeMachOBase64(input));
}

class MachOInspectorScreen extends StatefulWidget {
  const MachOInspectorScreen({super.key});

  @override
  State<MachOInspectorScreen> createState() => _MachOInspectorScreenState();
}

class _MachOInspectorScreenState extends State<MachOInspectorScreen> {
  static const String _sampleBase64 =
      'z/rt/gcAAAEDAAAAAgAAAAcAAADIAQAAhQAgAAAAAAAZAAAA6AAAAF9fVEVYVAAAAAAAAAAAAAAAAAAAAQAAAAAQAAAAAAAAAAAAAAAAAABAAgAAAAAAAAcAAAAFAAAAAgAAAAAAAABfX3RleHQAAAAAAAAAAAAAX19URVhUAAAAAAAAAAAAAAACAAABAAAAIAAAAAAAAAAAAgAABAAAAAAAAAAAAAAAAAQAgAAAAAAAAAAAAAAAAF9fY3N0cmluZwAAAAAAAABfX1RFWFQAAAAAAAAAAAAAIAIAAAEAAAAMAAAAAAAAACACAAAAAAAAAAAAAAAAAAACAAAAAAAAAAAAAAAAAAAAGQAAAEgAAABfX0xJTktFRElUAAAAAAAAABAAAAEAAAAAEAAAAAAAAEACAAAAAAAAQAAAAAAAAAAHAAAAAQAAAAAAAAAAAAAAAgAAABgAAABAAgAAAgAAAGACAAAQAAAAGwAAABgAAAAAESIzRFVmd4iZqrvM3e7/DAAAADgAAAAYAAAAAgAAAAAADQAAAAEAL3Vzci9saWIvbGliU3lzdGVtLkIuZHlsaWIAAAAAAAAyAAAAGAAAAAEAAAAAAAwAAAMNAAAAAAAoAACAGAAAAAACAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAABVSInluCoAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAEhlbGxvIGRleG9yAAAAAAAAAAAAAAAAAAAAAAAAAAAAAQAAAA8BAAAAAgAAAQAAAAcAAAAOAQAAEAIAAAEAAAAAX21haW4AX2hlbHBlcgAAAAAAAAAAAAAAAAAAAAAAAA==';

  final _controller = TextEditingController(text: _sampleBase64);

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    MachOInfo? info;
    var error = '';
    try {
      info = inspectMachOBase64(_controller.text);
    } on FormatException catch (caught) {
      error = caught.message;
    } on ArgumentError catch (caught) {
      error = '${caught.message}';
    }
    var summary = '';
    var segmentLines = '';
    var sectionLines = '';
    var commandLines = '';
    var symbolLines = '';
    if (info != null) {
      summary =
          '${info.magicName} · ${info.byteOrderName} · '
          '${info.cpuName} (0x${info.cpuType.toRadixString(16)}) · '
          '${info.fileTypeName}\n'
          'CPU subtype ${info.cpuSubtype} · Commands: ${info.commandCount} '
          '(${info.sizeOfCommands} B) · Segments: ${info.segments.length} · '
          'Sections: ${info.sections.length} · Symbols: ${info.symbols.length}\n'
          'Flags 0x${info.flags.toRadixString(16)} (${info.flagsText}) · '
          'Entry offset: ${info.entryPointOffset == null ? 'n/a' : '0x${info.entryPointOffset!.toRadixString(16)}'} · '
          'UUID: ${info.uuid ?? 'n/a'}\n'
          'File: ${info.fileSize} bytes'
          '${info.warnings.isEmpty ? '' : '\nWarnings: ${info.warnings.join(' ')}'}';
      segmentLines = info.segments
          .map(
            (segment) =>
                '#${segment.index} ${segment.name} · '
                'vmaddr 0x${segment.vmAddress.toRadixString(16)} · '
                'vmsize 0x${segment.vmSize.toRadixString(16)} · '
                'fileoff ${segment.fileOffset} · '
                'filesize ${segment.fileSize} B · '
                'prot ${segment.initialProtectionText}/'
                '${segment.maxProtectionText} · '
                '${segment.sections.length} section(s) · flags ${segment.flagCount}',
          )
          .join('\n');
      sectionLines = info.sections
          .map(
            (section) =>
                '#${section.index} ${section.segmentName},${section.sectionName} · '
                'addr 0x${section.address.toRadixString(16)} · '
                'size ${section.size} B · offset ${section.offset} · '
                'align ${section.align} · ${section.flagsText} · '
                'flags 0x${section.flags.toRadixString(16)}'
                '${section.relocationCount == 0 ? '' : ' · relocs ${section.relocationCount} @${section.relocationOffset}'}',
          )
          .join('\n');
      commandLines = info.commands
          .map(
            (command) =>
                '#${command.index} ${command.name} (${command.size} B) · '
                '${command.detail}',
          )
          .join('\n');
      symbolLines = info.symbols
          .map(
            (symbol) =>
                '#${symbol.index} ${symbol.name.isEmpty ? '(null)' : symbol.name} · '
                '${symbol.typeName} · section ${symbol.sectionIndex} · '
                'value 0x${symbol.value.toRadixString(16)} · '
                'flags 0x${symbol.typeFlags.toRadixString(16).padLeft(2, '0')}'
                '${symbol.isExternal ? ' · external' : ''}'
                '${symbol.isDebug ? ' · debug' : ''}',
          )
          .join('\n');
    }
    final report = [
      summary,
      if (segmentLines.isNotEmpty) 'Segments\n$segmentLines',
      if (sectionLines.isNotEmpty) 'Sections\n$sectionLines',
      if (commandLines.isNotEmpty) 'Load commands\n$commandLines',
      if (symbolLines.isNotEmpty) 'Symbols\n$symbolLines',
    ].join('\n\n');
    return Scaffold(
      appBar: AppBar(title: const Text('Mach-O Binary Inspector')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text(
            'Inspect thin Mach-O 32/64-bit binaries from Base64: byte order, '
            'CPU type, load commands, segments, sections, dylibs, UUID, entry '
            'point, and symbol tables.',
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
              labelText: 'Mach-O Base64',
              helperText: 'Base64 of a thin Mach-O binary (max 500 KB).',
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
                            'Mach-O summary',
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
                      'Segments (${info.segments.length})',
                      style: theme.textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 8),
                    SelectableText(
                      segmentLines.isEmpty ? 'No segments.' : segmentLines,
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
                      'Sections (${info.sections.length})',
                      style: theme.textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 8),
                    SelectableText(
                      sectionLines.isEmpty ? 'No sections.' : sectionLines,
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
                      'Load commands (${info.commands.length})',
                      style: theme.textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 8),
                    SelectableText(
                      commandLines.isEmpty ? 'No load commands.' : commandLines,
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
                      'Symbols (${info.symbols.length})',
                      style: theme.textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 8),
                    SelectableText(
                      symbolLines.isEmpty ? 'No symbols.' : symbolLines,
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
