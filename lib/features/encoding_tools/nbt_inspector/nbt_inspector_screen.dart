import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter/material.dart';

import '../../../core/widgets/shared_widgets.dart';

const int nbtMaxInputBytes = 2000000;
const int nbtMaxBase64Characters = 4000000;
const int _nbtMaxDepth = 64;
const int _nbtMaxListLength = 200000;
const int _nbtMaxArrayLength = 500000;

const Map<int, String> _nbtTypeNames = {
  0: 'End',
  1: 'Byte',
  2: 'Short',
  3: 'Int',
  4: 'Long',
  5: 'Float',
  6: 'Double',
  7: 'Byte Array',
  8: 'String',
  9: 'List',
  10: 'Compound',
  11: 'Int Array',
  12: 'Long Array',
};

String nbtTagTypeName(int type) => _nbtTypeNames[type] ?? 'Tag $type';

class NbtNode {
  const NbtNode({
    required this.name,
    required this.type,
    required this.typeName,
    required this.value,
    required this.children,
    this.elementType,
  });

  final String name;
  final int type;
  final String typeName;
  final Object? value;
  final List<NbtNode> children;
  final int? elementType;
}

class NbtInfo {
  const NbtInfo({
    required this.fileSize,
    required this.root,
    required this.tagCount,
    required this.maxDepth,
    required this.typeCounts,
    required this.warnings,
  });

  final int fileSize;
  final NbtNode root;
  final int tagCount;
  final int maxDepth;
  final Map<int, int> typeCounts;
  final List<String> warnings;
}

class _NbtParser {
  _NbtParser(this.bytes) : bd = ByteData.sublistView(bytes);

  final Uint8List bytes;
  final ByteData bd;
  int cursor = 0;
  int tagCount = 0;
  int maxDepth = 0;
  final Map<int, int> typeCounts = <int, int>{};
  final List<String> warnings = <String>[];

  void _need(int count, String context) {
    if (count < 0 || cursor + count > bytes.length) {
      throw FormatException(
        'NBT $context is truncated at offset $cursor (needs $count byte(s)).',
      );
    }
  }

  int _readU8(String context) {
    _need(1, context);
    return bytes[cursor++];
  }

  int _readI8(String context) {
    final value = _readU8(context);
    return value >= 128 ? value - 256 : value;
  }

  int _readI16(String context) {
    _need(2, context);
    final value = bd.getInt16(cursor, Endian.big);
    cursor += 2;
    return value;
  }

  int _readI32(String context) {
    _need(4, context);
    final value = bd.getInt32(cursor, Endian.big);
    cursor += 4;
    return value;
  }

  int _readI64(String context) {
    _need(8, context);
    final value = bd.getInt64(cursor, Endian.big);
    cursor += 8;
    return value;
  }

  double _readF32(String context) {
    _need(4, context);
    final value = bd.getFloat32(cursor, Endian.big);
    cursor += 4;
    return value;
  }

  double _readF64(String context) {
    _need(8, context);
    final value = bd.getFloat64(cursor, Endian.big);
    cursor += 8;
    return value;
  }

  String _readString(String context) {
    _need(2, context);
    final length = bd.getUint16(cursor, Endian.big);
    cursor += 2;
    if (length == 0) return '';
    _need(length, context);
    final raw = bytes.sublist(cursor, cursor + length);
    cursor += length;
    return utf8.decode(raw, allowMalformed: true);
  }

  NbtNode _parseValue(int type, String name, int depth) {
    if (depth > _nbtMaxDepth) {
      throw FormatException(
        'NBT nesting exceeds the maximum depth of $_nbtMaxDepth.',
      );
    }
    if (type < 1 || type > 12) {
      throw FormatException('Unknown or invalid NBT tag type $type.');
    }
    if (depth > maxDepth) maxDepth = depth;
    tagCount++;
    typeCounts[type] = (typeCounts[type] ?? 0) + 1;
    final typeName = nbtTagTypeName(type);
    switch (type) {
      case 1:
        return NbtNode(
          name: name,
          type: type,
          typeName: typeName,
          value: _readI8('Byte "$name"'),
          children: const <NbtNode>[],
        );
      case 2:
        return NbtNode(
          name: name,
          type: type,
          typeName: typeName,
          value: _readI16('Short "$name"'),
          children: const <NbtNode>[],
        );
      case 3:
        return NbtNode(
          name: name,
          type: type,
          typeName: typeName,
          value: _readI32('Int "$name"'),
          children: const <NbtNode>[],
        );
      case 4:
        return NbtNode(
          name: name,
          type: type,
          typeName: typeName,
          value: _readI64('Long "$name"'),
          children: const <NbtNode>[],
        );
      case 5:
        return NbtNode(
          name: name,
          type: type,
          typeName: typeName,
          value: _readF32('Float "$name"'),
          children: const <NbtNode>[],
        );
      case 6:
        return NbtNode(
          name: name,
          type: type,
          typeName: typeName,
          value: _readF64('Double "$name"'),
          children: const <NbtNode>[],
        );
      case 7:
        final length = _readI32('Byte Array "$name" length');
        if (length < 0 || length > _nbtMaxArrayLength) {
          throw FormatException(
            'Unsupported NBT Byte Array length $length for "$name".',
          );
        }
        _need(length, 'Byte Array "$name"');
        final values = List<int>.unmodifiable(
          List<int>.generate(length, (index) {
            final value = bytes[cursor + index];
            return value >= 128 ? value - 256 : value;
          }),
        );
        cursor += length;
        return NbtNode(
          name: name,
          type: type,
          typeName: typeName,
          value: values,
          children: const <NbtNode>[],
        );
      case 8:
        return NbtNode(
          name: name,
          type: type,
          typeName: typeName,
          value: _readString('String "$name"'),
          children: const <NbtNode>[],
        );
      case 9:
        final elementType = _readU8('List "$name" element type');
        if (elementType > 12) {
          throw FormatException(
            'Invalid NBT list element type $elementType in "$name".',
          );
        }
        final length = _readI32('List "$name" length');
        if (length < 0 || length > _nbtMaxListLength) {
          throw FormatException(
            'Unsupported NBT List length $length for "$name".',
          );
        }
        if (elementType == 0 && length != 0) {
          throw FormatException(
            'Non-empty NBT list "$name" uses TAG_End element type.',
          );
        }
        if (length > bytes.length - cursor) {
          throw FormatException('NBT List "$name" is truncated.');
        }
        final children = <NbtNode>[];
        for (var index = 0; index < length; index++) {
          children.add(_parseValue(elementType, '', depth + 1));
        }
        return NbtNode(
          name: name,
          type: type,
          typeName: typeName,
          value: null,
          children: List<NbtNode>.unmodifiable(children),
          elementType: elementType,
        );
      case 10:
        final children = <NbtNode>[];
        final seen = <String>{};
        while (true) {
          final childType = _readU8('Compound "$name" child tag');
          if (childType == 0) break;
          if (childType < 1 || childType > 12) {
            throw FormatException(
              'Unknown NBT tag type $childType inside compound "$name".',
            );
          }
          final childName = _readString('Compound "$name" child name');
          if (!seen.add(childName)) {
            warnings.add('Duplicate NBT key "$childName" in compound "$name".');
          }
          children.add(_parseValue(childType, childName, depth + 1));
        }
        return NbtNode(
          name: name,
          type: type,
          typeName: typeName,
          value: null,
          children: List<NbtNode>.unmodifiable(children),
        );
      case 11:
        final length = _readI32('Int Array "$name" length');
        if (length < 0 || length > _nbtMaxArrayLength) {
          throw FormatException(
            'Unsupported NBT Int Array length $length for "$name".',
          );
        }
        if (length > (bytes.length - cursor) ~/ 4) {
          throw FormatException('NBT Int Array "$name" is truncated.');
        }
        final values = List<int>.unmodifiable(
          List<int>.generate(
            length,
            (index) => bd.getInt32(cursor + index * 4, Endian.big),
          ),
        );
        cursor += length * 4;
        return NbtNode(
          name: name,
          type: type,
          typeName: typeName,
          value: values,
          children: const <NbtNode>[],
        );
      case 12:
        final length = _readI32('Long Array "$name" length');
        if (length < 0 || length > _nbtMaxArrayLength) {
          throw FormatException(
            'Unsupported NBT Long Array length $length for "$name".',
          );
        }
        if (length > (bytes.length - cursor) ~/ 8) {
          throw FormatException('NBT Long Array "$name" is truncated.');
        }
        final values = List<int>.unmodifiable(
          List<int>.generate(
            length,
            (index) => bd.getInt64(cursor + index * 8, Endian.big),
          ),
        );
        cursor += length * 8;
        return NbtNode(
          name: name,
          type: type,
          typeName: typeName,
          value: values,
          children: const <NbtNode>[],
        );
      default:
        throw FormatException('Unknown NBT tag type $type.');
    }
  }

  NbtInfo parse() {
    if (bytes.isEmpty) {
      throw const FormatException('NBT input is empty.');
    }
    if (bytes.length >= 2 && bytes[0] == 0x1F && bytes[1] == 0x8B) {
      throw const FormatException(
        'Gzip-compressed NBT is not supported; provide uncompressed NBT.',
      );
    }
    final rootType = _readU8('root tag type');
    if (rootType == 0) {
      throw const FormatException('NBT root tag cannot be TAG_End.');
    }
    if (rootType < 1 || rootType > 12) {
      throw FormatException('Unknown NBT root tag type $rootType.');
    }
    final rootName = _readString('root tag name');
    final root = _parseValue(rootType, rootName, 0);
    if (cursor < bytes.length) {
      warnings.add(
        '${bytes.length - cursor} trailing byte(s) after NBT root tag.',
      );
    }
    return NbtInfo(
      fileSize: bytes.length,
      root: root,
      tagCount: tagCount,
      maxDepth: maxDepth,
      typeCounts: Map<int, int>.unmodifiable(typeCounts),
      warnings: List<String>.unmodifiable(warnings),
    );
  }
}

String _nbtQuote(String value) => jsonEncode(value);

String _nbtKey(String value) {
  if (value.isNotEmpty && RegExp(r'^[A-Za-z0-9._+-]+$').hasMatch(value)) {
    return value;
  }
  return _nbtQuote(value);
}

String _nbtSnbtValue(NbtNode node) {
  final value = node.value;
  switch (node.type) {
    case 1:
      return '${value}b';
    case 2:
      return '${value}s';
    case 3:
      return '$value';
    case 4:
      return '${value}L';
    case 5:
      return '${value}f';
    case 6:
      return '${value}d';
    case 7:
      final values = value as List<int>;
      return '[B; ${values.map((item) => '${item}b').join(', ')}]';
    case 8:
      return _nbtQuote(value as String);
    case 9:
      return '[${node.children.map(_nbtSnbtValue).join(', ')}]';
    case 10:
      return '{${node.children.map((child) => '${_nbtKey(child.name)}: ${_nbtSnbtValue(child)}').join(', ')}}';
    case 11:
      final values = value as List<int>;
      return '[I; ${values.join(', ')}]';
    case 12:
      final values = value as List<int>;
      return '[L; ${values.map((item) => '${item}L').join(', ')}]';
    default:
      return value?.toString() ?? '';
  }
}

/// Renders an NBT tree as compact SNBT (stringified NBT).
String renderNbtSnbt(NbtNode root) => _nbtSnbtValue(root);

void _renderNbtTreeNode(NbtNode node, int depth, List<String> lines) {
  final prefix = '  ' * depth;
  final label = node.name.isEmpty ? '(element)' : node.name;
  if (node.type == 10) {
    lines.add('$prefix$label: Compound (${node.children.length})');
    for (final child in node.children) {
      _renderNbtTreeNode(child, depth + 1, lines);
    }
  } else if (node.type == 9) {
    final elementName = nbtTagTypeName(node.elementType ?? 0);
    lines.add('$prefix$label: List<$elementName> (${node.children.length})');
    for (final child in node.children) {
      _renderNbtTreeNode(child, depth + 1, lines);
    }
  } else {
    lines.add('$prefix$label: ${node.typeName} = ${_nbtSnbtValue(node)}');
  }
}

/// Renders the parsed NBT tree as indented readable lines.
String renderNbtTree(NbtInfo info) {
  final lines = <String>[];
  _renderNbtTreeNode(info.root, 0, lines);
  return lines.join('\n');
}

String _cleanNbtBase64(String input) {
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

/// Decodes Base64 NBT data, accepting whitespace and data URLs.
Uint8List decodeNbtBase64(String input) {
  if (input.length > nbtMaxBase64Characters) {
    throw ArgumentError(
      'NBT Base64 input must be at most $nbtMaxBase64Characters characters.',
    );
  }
  final cleaned = _cleanNbtBase64(input);
  if (cleaned.isEmpty) {
    throw const FormatException('NBT Base64 input is required.');
  }
  List<int> decoded;
  try {
    decoded = base64Decode(cleaned);
  } on FormatException {
    throw const FormatException('Input is not valid Base64.');
  }
  return Uint8List.fromList(decoded);
}

/// Parses uncompressed Minecraft NBT data.
NbtInfo parseNbtBytes(List<int> input) {
  if (input.isEmpty) {
    throw const FormatException('NBT input is empty.');
  }
  if (input.length > nbtMaxInputBytes) {
    throw ArgumentError('NBT input must be at most $nbtMaxInputBytes bytes.');
  }
  for (final byte in input) {
    if (byte < 0 || byte > 255) {
      throw ArgumentError('NBT bytes must be between 0 and 255.');
    }
  }
  return _NbtParser(Uint8List.fromList(input)).parse();
}

/// Decodes Base64 NBT bytes and inspects the tag tree.
NbtInfo inspectNbtBase64(String input) {
  return parseNbtBytes(decodeNbtBase64(input));
}

class NbtInspectorScreen extends StatefulWidget {
  const NbtInspectorScreen({super.key});

  @override
  State<NbtInspectorScreen> createState() => _NbtInspectorScreenState();
}

class _NbtInspectorScreenState extends State<NbtInspectorScreen> {
  static const String _sampleBase64 =
      'CgAEcm9vdAgABG5hbWUABURleG9yAwAHdmVyc2lvbgAAAAcGAAVyYXRpbz/4AAAAAAAAAQAHZW5hYmxlZAECAAVsZXZlbAEsBAADYmlnAAABH3H7BMsFAApzbWFsbEZsb2F0QCAAAAcABWJ5dGVzAAAAAwEC/wsABGludHMAAAADAAAAAQAAAAL////9DAAFbG9uZ3MAAAACAAAAAAAAAAUAAAAAAAAABgkABHRhZ3MIAAAAAgAFYWxwaGEABGJldGEKAAZuZXN0ZWQBAARmbGFnAAgABHRleHQABWNhZsOpAAkABWVtcHR5AAAAAAAA';

  final _controller = TextEditingController(text: _sampleBase64);

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    NbtInfo? info;
    var error = '';
    try {
      info = inspectNbtBase64(_controller.text);
    } on FormatException catch (caught) {
      error = caught.message;
    } on ArgumentError catch (caught) {
      error = '${caught.message}';
    }
    var summary = '';
    var treeLines = '';
    var snbt = '';
    if (info != null) {
      final types = info.typeCounts.entries
          .map((entry) => '${nbtTagTypeName(entry.key)} ${entry.value}')
          .join(' · ');
      summary =
          'NBT root "${info.root.name}" (${info.root.typeName}) · '
          '${info.fileSize} bytes\n'
          'Tags: ${info.tagCount} · max depth ${info.maxDepth} · '
          'root children ${info.root.children.length}\n'
          'Types: $types'
          '${info.warnings.isEmpty ? '' : '\nWarnings:\n${info.warnings.join('\n')}'}';
      treeLines = renderNbtTree(info);
      snbt = renderNbtSnbt(info.root);
    }
    final report =
        '$summary\n\nNBT tree (${info?.tagCount ?? 0})\n$treeLines\n\n'
        'SNBT output\n$snbt';
    return Scaffold(
      appBar: AppBar(title: const Text('NBT Binary Inspector')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text(
            'Inspect uncompressed Minecraft Named Binary Tag (NBT) data from '
            'Base64: typed tag tree, compounds, lists, arrays, signed values, '
            'duplicate-key warnings, and SNBT output.',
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
              labelText: 'NBT Base64',
              helperText: 'Base64 of raw uncompressed NBT (max 2 MB).',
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
                            'NBT summary',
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
                      'NBT tree (${info.tagCount})',
                      style: theme.textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 8),
                    SelectableText(
                      treeLines,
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
                      'SNBT output',
                      style: theme.textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 8),
                    SelectableText(
                      snbt,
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
