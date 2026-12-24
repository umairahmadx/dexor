import 'dart:convert';

import 'package:flutter/material.dart';

import '../../../core/widgets/shared_widgets.dart';

class _SwiftType {
  _SwiftType(this.kind, {this.nullable = false, this.className, this.element});

  final String kind;
  final bool nullable;
  String? className;
  Map<String, _SwiftType> fields = <String, _SwiftType>{};
  _SwiftType? element;

  _SwiftType copy({bool? nullable, String? className, _SwiftType? element}) {
    final copy = _SwiftType(
      kind,
      nullable: nullable ?? this.nullable,
      className: className ?? this.className,
      element: element ?? this.element,
    );
    copy.fields = Map<String, _SwiftType>.from(fields);
    return copy;
  }
}

_SwiftType _inferSwiftType(Object? value, {required int depth}) {
  if (depth > 100) {
    throw const FormatException('JSON nesting is too deep.');
  }
  if (value == null) return _SwiftType('null', nullable: true);
  if (value is bool) return _SwiftType('bool');
  if (value is int) return _SwiftType('int');
  if (value is double) return _SwiftType('double');
  if (value is String) return _SwiftType('string');
  if (value is List) {
    var element = _SwiftType('unknown');
    for (final item in value) {
      element = _mergeSwiftTypes(
        element,
        _inferSwiftType(item, depth: depth + 1),
      );
    }
    return _SwiftType('list', element: element);
  }
  if (value is Map<String, dynamic>) {
    final type = _SwiftType('object');
    for (final entry in value.entries) {
      type.fields[entry.key] = _inferSwiftType(entry.value, depth: depth + 1);
    }
    return type;
  }
  return _SwiftType('any');
}

_SwiftType _mergeSwiftTypes(_SwiftType first, _SwiftType second) {
  if (first.kind == 'unknown') return second.copy();
  if (second.kind == 'unknown') return first.copy();
  final nullable = first.nullable || second.nullable;
  if (first.kind == 'null') {
    if (second.kind == 'null') return _SwiftType('null', nullable: true);
    return second.copy(nullable: true);
  }
  if (second.kind == 'null') return first.copy(nullable: true);
  if (first.kind == 'any' || second.kind == 'any') {
    return _SwiftType('any', nullable: nullable);
  }
  if (first.kind == 'object' && second.kind == 'object') {
    final merged = _SwiftType('object', nullable: nullable);
    for (final key in {...first.fields.keys, ...second.fields.keys}) {
      final left = first.fields[key];
      final right = second.fields[key];
      if (left != null && right != null) {
        merged.fields[key] = _mergeSwiftTypes(left, right);
      } else if (left != null) {
        merged.fields[key] = left.copy(nullable: true);
      } else if (right != null) {
        merged.fields[key] = right.copy(nullable: true);
      }
    }
    return merged;
  }
  if (first.kind == 'list' && second.kind == 'list') {
    return _SwiftType(
      'list',
      nullable: nullable,
      element: _mergeSwiftTypes(
        first.element ?? _SwiftType('unknown'),
        second.element ?? _SwiftType('unknown'),
      ),
    );
  }
  if ((first.kind == 'int' && second.kind == 'double') ||
      (first.kind == 'double' && second.kind == 'int')) {
    return _SwiftType('double', nullable: nullable);
  }
  if (first.kind == second.kind) {
    return _SwiftType(first.kind, nullable: nullable);
  }
  return _SwiftType('any', nullable: nullable);
}

const _swiftKeywords = <String>{
  'Any',
  'Protocol',
  'Self',
  'Type',
  'actor',
  'any',
  'as',
  'associatedtype',
  'async',
  'await',
  'break',
  'case',
  'catch',
  'class',
  'continue',
  'convenience',
  'default',
  'defer',
  'deinit',
  'do',
  'dynamic',
  'else',
  'enum',
  'extension',
  'fallthrough',
  'false',
  'fileprivate',
  'final',
  'for',
  'func',
  'guard',
  'if',
  'import',
  'in',
  'indirect',
  'infix',
  'init',
  'inout',
  'internal',
  'is',
  'lazy',
  'let',
  'mutating',
  'nil',
  'nonmutating',
  'open',
  'operator',
  'optional',
  'override',
  'postfix',
  'precedencegroup',
  'prefix',
  'private',
  'protocol',
  'public',
  'repeat',
  'required',
  'rethrows',
  'return',
  'self',
  'some',
  'static',
  'struct',
  'subscript',
  'super',
  'switch',
  'throw',
  'throws',
  'true',
  'try',
  'typealias',
  'var',
  'where',
  'while',
};

List<String> _swiftWords(String input) {
  return input
      .replaceAllMapped(
        RegExp(r'([a-z0-9])([A-Z])'),
        (match) => '${match.group(1)}_${match.group(2)}',
      )
      .split(RegExp(r'[^A-Za-z0-9]+'))
      .where((word) => word.isNotEmpty)
      .toList();
}

String _swiftPascal(String input) {
  final words = _swiftWords(input);
  final buffer = StringBuffer();
  for (final word in words) {
    buffer.write(word[0].toUpperCase());
    if (word.length > 1) buffer.write(word.substring(1).toLowerCase());
  }
  var result = buffer.toString();
  if (result.isEmpty) result = 'Root';
  if (RegExp(r'^\d').hasMatch(result)) result = 'T$result';
  if (_swiftKeywords.contains(result)) result = '${result}Model';
  return result;
}

String _swiftCamel(String input) {
  final words = _swiftWords(input);
  if (words.isEmpty) return 'field';
  final buffer = StringBuffer(words.first.toLowerCase());
  for (final word in words.skip(1)) {
    buffer.write(word[0].toUpperCase());
    if (word.length > 1) buffer.write(word.substring(1).toLowerCase());
  }
  var result = buffer.toString();
  if (RegExp(r'^\d').hasMatch(result)) result = 'field$result';
  return result;
}

String _swiftSingularize(String input) {
  final lower = input.toLowerCase();
  if (lower.endsWith('ies') && input.length > 3) {
    return '${input.substring(0, input.length - 3)}y';
  }
  if (lower.endsWith('sses') ||
      lower.endsWith('shes') ||
      lower.endsWith('ches') ||
      lower.endsWith('xes') ||
      lower.endsWith('zes')) {
    return input.substring(0, input.length - 2);
  }
  if (lower.endsWith('s') &&
      !lower.endsWith('ss') &&
      !lower.endsWith('us') &&
      input.length > 3) {
    return input.substring(0, input.length - 1);
  }
  return input;
}

String _swiftStringLiteral(String input) {
  final buffer = StringBuffer('"');
  for (final rune in input.runes) {
    switch (rune) {
      case 0x5C:
        buffer.write(r'\\');
      case 0x22:
        buffer.write(r'\"');
      case 0x0A:
        buffer.write(r'\n');
      case 0x0D:
        buffer.write(r'\r');
      case 0x09:
        buffer.write(r'\t');
      default:
        if (rune < 0x20 || rune == 0x7F) {
          buffer.write('\\u{${rune.toRadixString(16)}}');
        } else {
          buffer.writeCharCode(rune);
        }
    }
  }
  buffer.write('"');
  return buffer.toString();
}

bool _swiftNeedsJSONValue(_SwiftType type) {
  if (type.kind == 'any' || type.kind == 'null' || type.kind == 'unknown') {
    return true;
  }
  if (type.kind == 'list') {
    return _swiftNeedsJSONValue(type.element ?? _SwiftType('unknown'));
  }
  return false;
}

String _swiftPlainType(_SwiftType type) {
  switch (type.kind) {
    case 'bool':
      return 'Bool';
    case 'int':
      return 'Int';
    case 'double':
      return 'Double';
    case 'string':
      return 'String';
    case 'object':
      return type.className ?? 'Root';
    case 'list':
      return '[${_swiftTypeLabel(type.element ?? _SwiftType('unknown'))}]';
    default:
      return 'JSONValue';
  }
}

String _swiftTypeLabel(_SwiftType type) {
  if (type.kind == 'null') return 'JSONValue?';
  final base = _swiftPlainType(type);
  return type.nullable ? '$base?' : base;
}

const String _jsonValueHelper = '''enum JSONValue: Codable {
  case string(String)
  case number(Double)
  case bool(Bool)
  case object([String: JSONValue])
  case array([JSONValue])
  case null

  init(from decoder: Decoder) throws {
    let container = try decoder.singleValueContainer()
    if container.decodeNil() {
      self = .null
    } else if let value = try? container.decode(Bool.self) {
      self = .bool(value)
    } else if let value = try? container.decode(Double.self) {
      self = .number(value)
    } else if let value = try? container.decode(String.self) {
      self = .string(value)
    } else if let value = try? container.decode([String: JSONValue].self) {
      self = .object(value)
    } else if let value = try? container.decode([JSONValue].self) {
      self = .array(value)
    } else {
      throw DecodingError.dataCorruptedError(
        in: container,
        debugDescription: "Unsupported JSON value"
      )
    }
  }

  func encode(to encoder: Encoder) throws {
    var container = encoder.singleValueContainer()
    switch self {
    case .string(let value):
      try container.encode(value)
    case .number(let value):
      try container.encode(value)
    case .bool(let value):
      try container.encode(value)
    case .object(let value):
      try container.encode(value)
    case .array(let value):
      try container.encode(value)
    case .null:
      try container.encodeNil()
    }
  }
}''';

class _SwiftGenerator {
  _SwiftGenerator(this.rootName);

  final String rootName;
  final List<_SwiftType> _classes = [];
  final Set<String> _usedNames = {};

  String _uniqueName(String suggestion) {
    final base = _swiftPascal(suggestion);
    var candidate = base;
    var suffix = 2;
    while (!_usedNames.add(candidate)) {
      candidate = '$base$suffix';
      suffix++;
    }
    return candidate;
  }

  void _assignNested(_SwiftType type, String suggestion) {
    if (type.kind == 'object') {
      if (type.className == null) {
        type.className = _uniqueName(suggestion);
        _classes.add(type);
        for (final entry in type.fields.entries) {
          _assignNested(entry.value, entry.key);
        }
      }
    } else if (type.kind == 'list') {
      final element = type.element;
      if (element != null) {
        _assignNested(element, _swiftSingularize(suggestion));
      }
    }
  }

  bool _usesJSONValue = false;

  String _label(_SwiftType type) {
    if (_swiftNeedsJSONValue(type)) _usesJSONValue = true;
    return _swiftTypeLabel(type);
  }

  List<String> _renderStruct(_SwiftType type) {
    final lines = <String>['struct ${type.className}: Codable {'];
    final fields = <({String original, String rawName, bool isKeyword})>[];
    final usedFieldNames = <String>{};
    for (final entry in type.fields.entries) {
      final original = entry.key;
      final baseName = _swiftCamel(original);
      var rawName = baseName;
      var suffix = 2;
      while (!usedFieldNames.add(rawName)) {
        rawName = '$baseName$suffix';
        suffix++;
      }
      final isKeyword = _swiftKeywords.contains(rawName);
      final displayed = isKeyword ? '`$rawName`' : rawName;
      lines.add('  let $displayed: ${_label(entry.value)}');
      fields.add((original: original, rawName: rawName, isKeyword: isKeyword));
    }
    final needsCodingKeys = fields.any(
      (field) => field.rawName != field.original || field.isKeyword,
    );
    if (needsCodingKeys && fields.isNotEmpty) {
      lines.add('');
      lines.add('  enum CodingKeys: String, CodingKey {');
      for (final field in fields) {
        final displayed = field.isKeyword
            ? '`${field.rawName}`'
            : field.rawName;
        final includeRaw = field.rawName != field.original || field.isKeyword;
        final suffix = includeRaw
            ? ' = ${_swiftStringLiteral(field.original)}'
            : '';
        lines.add('    case $displayed$suffix');
      }
      lines.add('  }');
    }
    lines.add('}');
    return lines;
  }

  String generate(_SwiftType root) {
    String? aliasLine;
    if (root.kind == 'object') {
      root.className = _uniqueName(rootName);
      _classes.add(root);
      for (final entry in root.fields.entries) {
        _assignNested(entry.value, entry.key);
      }
    } else if (root.kind == 'list') {
      final rootType = _swiftPascal(rootName);
      final element = root.element ?? _SwiftType('unknown');
      _assignNested(element, '${rootType}Item');
      aliasLine = 'typealias $rootType = [${_label(element)}]';
    } else {
      throw const FormatException(
        'Root JSON value must be an object or array.',
      );
    }
    final blocks = <String>[];
    for (final type in _classes) {
      blocks.add(_renderStruct(type).join('\n'));
    }
    if (aliasLine != null) blocks.add(aliasLine);
    if (_usesJSONValue) blocks.add(_jsonValueHelper);
    return '${blocks.join('\n\n')}\n';
  }
}

/// Generates Swift Codable structs from a JSON object or array sample.
String buildSwiftCodable(String jsonText, {String rootName = 'Root'}) {
  if (jsonText.length > 500000) {
    throw ArgumentError('JSON input must be at most 500000 characters.');
  }
  final Object? decoded;
  try {
    decoded = jsonDecode(jsonText);
  } on FormatException catch (caught) {
    throw FormatException('Invalid JSON: ${caught.message}');
  }
  if (decoded is! Map<String, dynamic> && decoded is! List) {
    throw const FormatException('Root JSON value must be an object or array.');
  }
  return _SwiftGenerator(rootName).generate(_inferSwiftType(decoded, depth: 0));
}

const String _defaultSwiftJson =
    '{\n'
    '  "name": "Ada Lovelace",\n'
    '  "age": 36,\n'
    '  "height": 1.68,\n'
    '  "active": true,\n'
    '  "first-name": "Ada",\n'
    '  "class": "VIP",\n'
    '  "address": {\n'
    '    "city": "London",\n'
    '    "zip": "SW1A"\n'
    '  },\n'
    '  "tags": ["math", "computing"],\n'
    '  "contacts": [\n'
    '    {"kind": "email", "value": "ada@example.com"}\n'
    '  ]\n'
    '}';

class JsonToSwiftScreen extends StatefulWidget {
  const JsonToSwiftScreen({super.key});

  @override
  State<JsonToSwiftScreen> createState() => _JsonToSwiftScreenState();
}

class _JsonToSwiftScreenState extends State<JsonToSwiftScreen> {
  final _controller = TextEditingController(text: _defaultSwiftJson);
  final _nameController = TextEditingController(text: 'Root');

  @override
  void dispose() {
    _controller.dispose();
    _nameController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    var output = '';
    var error = '';
    try {
      output = buildSwiftCodable(
        _controller.text,
        rootName: _nameController.text,
      );
    } on FormatException catch (caught) {
      error = caught.message;
    } on ArgumentError catch (caught) {
      error = '${caught.message}';
    }
    return Scaffold(
      appBar: AppBar(title: const Text('JSON to Swift Codable')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text(
            'Generate Swift Codable structs from a JSON object or array with '
            'nested types, lists, optionals, and CodingKeys mappings.',
            style: theme.textTheme.bodyMedium,
          ),
          const SizedBox(height: 16),
          TextField(
            controller: _nameController,
            onChanged: (_) => setState(() {}),
            style: const TextStyle(fontFamily: 'monospace'),
            decoration: const InputDecoration(
              labelText: 'Root struct name',
              helperText: 'Name for the root struct or typealias.',
              border: OutlineInputBorder(),
            ),
          ),
          const SizedBox(height: 16),
          TextField(
            controller: _controller,
            minLines: 10,
            maxLines: 16,
            onChanged: (_) => setState(() {}),
            style: const TextStyle(fontFamily: 'monospace', fontSize: 12),
            decoration: const InputDecoration(
              labelText: 'JSON input',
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
                          'Swift Codable output',
                          style: theme.textTheme.titleSmall?.copyWith(
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                      CopyButton(text: output),
                    ],
                  ),
                  const SizedBox(height: 8),
                  ThemedCodeEditor(
                    initialValue: output,
                    onChanged: (_) {},
                    readOnly: true,
                    minLines: 8,
                    maxLines: 20,
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
