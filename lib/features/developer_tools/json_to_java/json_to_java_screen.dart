import 'dart:convert';

import 'package:flutter/material.dart';

import '../../../core/widgets/shared_widgets.dart';

class _JavaType {
  _JavaType(this.kind, {this.nullable = false, this.className, this.element});

  final String kind;
  final bool nullable;
  String? className;
  Map<String, _JavaType> fields = <String, _JavaType>{};
  _JavaType? element;

  _JavaType copy({bool? nullable, String? className, _JavaType? element}) {
    final copy = _JavaType(
      kind,
      nullable: nullable ?? this.nullable,
      className: className ?? this.className,
      element: element ?? this.element,
    );
    copy.fields = Map<String, _JavaType>.from(fields);
    return copy;
  }
}

_JavaType _inferJavaType(Object? value) {
  if (value == null) return _JavaType('null', nullable: true);
  if (value is bool) return _JavaType('bool');
  if (value is int) return _JavaType('int');
  if (value is double) return _JavaType('double');
  if (value is String) return _JavaType('string');
  if (value is List) {
    var element = _JavaType('unknown');
    for (final item in value) {
      element = _mergeJavaTypes(element, _inferJavaType(item));
    }
    return _JavaType('list', element: element);
  }
  if (value is Map<String, dynamic>) {
    final type = _JavaType('object');
    for (final entry in value.entries) {
      type.fields[entry.key] = _inferJavaType(entry.value);
    }
    return type;
  }
  return _JavaType('any');
}

_JavaType _mergeJavaTypes(_JavaType first, _JavaType second) {
  if (first.kind == 'unknown') return second.copy();
  if (second.kind == 'unknown') return first.copy();
  final nullable = first.nullable || second.nullable;
  if (first.kind == 'null') {
    if (second.kind == 'null') return _JavaType('null', nullable: true);
    return second.copy(nullable: true);
  }
  if (second.kind == 'null') return first.copy(nullable: true);
  if (first.kind == 'any' || second.kind == 'any') {
    return _JavaType('any', nullable: nullable);
  }
  if (first.kind == 'object' && second.kind == 'object') {
    final merged = _JavaType('object', nullable: nullable);
    for (final key in {...first.fields.keys, ...second.fields.keys}) {
      final left = first.fields[key];
      final right = second.fields[key];
      if (left != null && right != null) {
        merged.fields[key] = _mergeJavaTypes(left, right);
      } else if (left != null) {
        merged.fields[key] = left.copy(nullable: true);
      } else if (right != null) {
        merged.fields[key] = right.copy(nullable: true);
      }
    }
    return merged;
  }
  if (first.kind == 'list' && second.kind == 'list') {
    return _JavaType(
      'list',
      nullable: nullable,
      element: _mergeJavaTypes(
        first.element ?? _JavaType('unknown'),
        second.element ?? _JavaType('unknown'),
      ),
    );
  }
  if ((first.kind == 'int' && second.kind == 'double') ||
      (first.kind == 'double' && second.kind == 'int')) {
    return _JavaType('double', nullable: nullable);
  }
  if (first.kind == second.kind) {
    return _JavaType(first.kind, nullable: nullable);
  }
  return _JavaType('any', nullable: nullable);
}

const _javaKeywords = <String>{
  'abstract',
  'assert',
  'boolean',
  'break',
  'byte',
  'case',
  'catch',
  'char',
  'class',
  'const',
  'continue',
  'default',
  'do',
  'double',
  'else',
  'enum',
  'extends',
  'false',
  'final',
  'finally',
  'float',
  'for',
  'goto',
  'if',
  'implements',
  'import',
  'instanceof',
  'int',
  'interface',
  'long',
  'native',
  'new',
  'null',
  'package',
  'private',
  'protected',
  'public',
  'record',
  'return',
  'sealed',
  'short',
  'static',
  'strictfp',
  'super',
  'switch',
  'synchronized',
  'this',
  'throw',
  'throws',
  'transient',
  'true',
  'try',
  'var',
  'void',
  'volatile',
  'while',
  'yield',
};

String _javaWords(String input) {
  return input
      .replaceAllMapped(
        RegExp(r'([a-z0-9])([A-Z])'),
        (match) => '${match.group(1)}_${match.group(2)}',
      )
      .split(RegExp(r'[^A-Za-z0-9]+'))
      .where((word) => word.isNotEmpty)
      .toList()
      .join(' ');
}

String _javaPascal(String input) {
  final words = _javaWords(
    input,
  ).split(' ').where((w) => w.isNotEmpty).toList();
  final buffer = StringBuffer();
  for (final word in words) {
    buffer.write(word[0].toUpperCase());
    if (word.length > 1) buffer.write(word.substring(1).toLowerCase());
  }
  var result = buffer.toString();
  if (result.isEmpty) result = 'Root';
  if (RegExp(r'^\d').hasMatch(result)) result = 'T$result';
  return result;
}

String _javaCamel(String input) {
  final words = _javaWords(
    input,
  ).split(' ').where((w) => w.isNotEmpty).toList();
  if (words.isEmpty) return 'field';
  final buffer = StringBuffer(words.first.toLowerCase());
  for (final word in words.skip(1)) {
    buffer.write(word[0].toUpperCase());
    if (word.length > 1) buffer.write(word.substring(1).toLowerCase());
  }
  var result = buffer.toString();
  if (RegExp(r'^\d').hasMatch(result)) result = 'field$result';
  if (_javaKeywords.contains(result)) result = '${result}Value';
  return result;
}

String _javaSingularize(String input) {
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

String _javaStringLiteral(String input) {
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
          buffer.write('\\u${rune.toRadixString(16).padLeft(4, '0')}');
        } else {
          buffer.write(String.fromCharCode(rune));
        }
    }
  }
  buffer.write('"');
  return buffer.toString();
}

class _JavaGenerator {
  _JavaGenerator(this.rootName);

  final String rootName;
  final List<_JavaType> _records = [];
  final Set<String> _usedNames = {};
  bool _usesJsonProperty = false;
  bool _usesList = false;

  String _uniqueName(String suggestion) {
    final base = _javaPascal(suggestion);
    var candidate = base;
    var suffix = 2;
    while (!_usedNames.add(candidate)) {
      candidate = '$base$suffix';
      suffix++;
    }
    return candidate;
  }

  void _assignNested(_JavaType type, String suggestion) {
    if (type.kind == 'object') {
      if (type.className == null) {
        type.className = _uniqueName(suggestion);
        _records.add(type);
        for (final entry in type.fields.entries) {
          _assignNested(entry.value, entry.key);
        }
      }
    } else if (type.kind == 'list') {
      final element = type.element;
      if (element != null) {
        _assignNested(element, _javaSingularize(suggestion));
      }
    }
  }

  String _boxedType(_JavaType type) {
    switch (type.kind) {
      case 'bool':
        return 'Boolean';
      case 'int':
        return 'Long';
      case 'double':
        return 'Double';
      case 'string':
        return 'String';
      case 'object':
        return type.className ?? 'Root';
      case 'list':
        return 'List<${_boxedType(type.element ?? _JavaType('unknown'))}>';
      default:
        return 'Object';
    }
  }

  String _fieldType(_JavaType type) {
    switch (type.kind) {
      case 'bool':
        return type.nullable ? 'Boolean' : 'boolean';
      case 'int':
        return type.nullable ? 'Long' : 'long';
      case 'double':
        return type.nullable ? 'Double' : 'double';
      case 'string':
      case 'object':
      case 'list':
        return _boxedType(type);
      default:
        return 'Object';
    }
  }

  List<String> _renderRecord(_JavaType type) {
    final lines = <String>['@JsonIgnoreProperties(ignoreUnknown = true)'];
    if (type.fields.isEmpty) {
      lines.add('public record ${type.className}() {}');
      return lines;
    }
    lines.add('public record ${type.className}(');
    final usedFieldNames = <String>{};
    final entries = type.fields.entries.toList();
    for (var index = 0; index < entries.length; index++) {
      final entry = entries[index];
      final original = entry.key;
      final baseName = _javaCamel(original);
      var rawName = baseName;
      var suffix = 2;
      while (!usedFieldNames.add(rawName)) {
        rawName = '$baseName$suffix';
        suffix++;
      }
      if (rawName != original) {
        _usesJsonProperty = true;
        lines.add('    @JsonProperty(${_javaStringLiteral(original)})');
      }
      final typeLabel = _fieldType(entry.value);
      if (typeLabel.contains('List<')) _usesList = true;
      final comma = index == entries.length - 1 ? '' : ',';
      lines.add('    $typeLabel $rawName$comma');
    }
    lines.add(') {}');
    return lines;
  }

  String generate(_JavaType root) {
    if (root.kind == 'object') {
      root.className = _uniqueName(rootName);
      _records.add(root);
      for (final entry in root.fields.entries) {
        _assignNested(entry.value, entry.key);
      }
    } else if (root.kind == 'list') {
      final wrapper = _JavaType('object', className: _uniqueName(rootName));
      wrapper.fields['items'] = root;
      _records.add(wrapper);
      _assignNested(root, '${rootName}Item');
    } else {
      throw const FormatException(
        'Root JSON value must be an object or array.',
      );
    }
    final recordBlocks = <List<String>>[];
    for (final record in _records) {
      recordBlocks.add(_renderRecord(record));
    }
    final lines = <String>[
      'import com.fasterxml.jackson.annotation.JsonIgnoreProperties;',
    ];
    if (_usesJsonProperty) {
      lines.add('import com.fasterxml.jackson.annotation.JsonProperty;');
    }
    if (_usesList) lines.add('import java.util.List;');
    lines.add('');
    for (final block in recordBlocks) {
      lines.addAll(block);
      lines.add('');
    }
    return '${lines.join('\n').trimRight()}\n';
  }
}

/// Generates Java 17 record classes from a JSON object or array.
String buildJavaRecords(String jsonText, {String rootName = 'Root'}) {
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
  return _JavaGenerator(rootName).generate(_inferJavaType(decoded));
}

class JsonToJavaScreen extends StatefulWidget {
  const JsonToJavaScreen({super.key});

  @override
  State<JsonToJavaScreen> createState() => _JsonToJavaScreenState();
}

class _JsonToJavaScreenState extends State<JsonToJavaScreen> {
  final _controller = TextEditingController(
    text:
        '{\n'
        '  "name": "Ada Lovelace",\n'
        '  "age": 36,\n'
        '  "active": true,\n'
        '  "first-name": "Ada",\n'
        '  "address": {\n'
        '    "city": "London",\n'
        '    "zip": "SW1A"\n'
        '  },\n'
        '  "tags": ["math", "computing"]\n'
        '}',
  );

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    var output = '';
    var error = '';
    try {
      output = buildJavaRecords(_controller.text);
    } on FormatException catch (caught) {
      error = caught.message;
    } on ArgumentError catch (caught) {
      error = '${caught.message}';
    }
    return Scaffold(
      appBar: AppBar(title: const Text('JSON to Java Record')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text(
            'Generate Java 17 record classes from a JSON object or array, with '
            'nested types, lists, nullable fields, and Jackson JsonProperty '
            'mappings.',
            style: theme.textTheme.bodyMedium,
          ),
          const SizedBox(height: 16),
          TextField(
            controller: _controller,
            minLines: 10,
            maxLines: 18,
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
                          'Java records',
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
