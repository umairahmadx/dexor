import 'dart:convert';

import 'package:flutter/material.dart';

import '../../../core/widgets/shared_widgets.dart';

class _CsType {
  _CsType(this.kind, {this.nullable = false, this.className, this.element});

  final String kind;
  final bool nullable;
  String? className;
  Map<String, _CsType> fields = <String, _CsType>{};
  _CsType? element;

  _CsType copy({bool? nullable, String? className, _CsType? element}) {
    final copy = _CsType(
      kind,
      nullable: nullable ?? this.nullable,
      className: className ?? this.className,
      element: element ?? this.element,
    );
    copy.fields = Map<String, _CsType>.from(fields);
    return copy;
  }
}

_CsType _inferCsType(Object? value) {
  if (value == null) return _CsType('null', nullable: true);
  if (value is bool) return _CsType('bool');
  if (value is int) return _CsType('int');
  if (value is double) return _CsType('double');
  if (value is String) return _CsType('string');
  if (value is List) {
    var element = _CsType('unknown');
    for (final item in value) {
      element = _mergeCsTypes(element, _inferCsType(item));
    }
    return _CsType('list', element: element);
  }
  if (value is Map<String, dynamic>) {
    final type = _CsType('object');
    for (final entry in value.entries) {
      type.fields[entry.key] = _inferCsType(entry.value);
    }
    return type;
  }
  return _CsType('any');
}

_CsType _mergeCsTypes(_CsType first, _CsType second) {
  if (first.kind == 'unknown') return second.copy();
  if (second.kind == 'unknown') return first.copy();
  final nullable = first.nullable || second.nullable;
  if (first.kind == 'null') {
    if (second.kind == 'null') return _CsType('null', nullable: true);
    return second.copy(nullable: true);
  }
  if (second.kind == 'null') return first.copy(nullable: true);
  if (first.kind == 'any' || second.kind == 'any') {
    return _CsType('any', nullable: nullable);
  }
  if (first.kind == 'object' && second.kind == 'object') {
    final merged = _CsType('object', nullable: nullable);
    for (final key in {...first.fields.keys, ...second.fields.keys}) {
      final left = first.fields[key];
      final right = second.fields[key];
      if (left != null && right != null) {
        merged.fields[key] = _mergeCsTypes(left, right);
      } else if (left != null) {
        merged.fields[key] = left.copy(nullable: true);
      } else if (right != null) {
        merged.fields[key] = right.copy(nullable: true);
      }
    }
    return merged;
  }
  if (first.kind == 'list' && second.kind == 'list') {
    return _CsType(
      'list',
      nullable: nullable,
      element: _mergeCsTypes(
        first.element ?? _CsType('unknown'),
        second.element ?? _CsType('unknown'),
      ),
    );
  }
  if ((first.kind == 'int' && second.kind == 'double') ||
      (first.kind == 'double' && second.kind == 'int')) {
    return _CsType('double', nullable: nullable);
  }
  if (first.kind == second.kind) {
    return _CsType(first.kind, nullable: nullable);
  }
  return _CsType('any', nullable: nullable);
}

String _csPascal(String input) {
  final words = input
      .replaceAllMapped(
        RegExp(r'([a-z0-9])([A-Z])'),
        (match) => '${match.group(1)}_${match.group(2)}',
      )
      .split(RegExp(r'[^A-Za-z0-9]+'))
      .where((word) => word.isNotEmpty)
      .toList();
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

String _csPropertyName(String input) {
  final words = input
      .replaceAllMapped(
        RegExp(r'([a-z0-9])([A-Z])'),
        (match) => '${match.group(1)}_${match.group(2)}',
      )
      .split(RegExp(r'[^A-Za-z0-9]+'))
      .where((word) => word.isNotEmpty)
      .toList();
  if (words.isEmpty) return 'Field';
  final buffer = StringBuffer();
  for (final word in words) {
    buffer.write(word[0].toUpperCase());
    if (word.length > 1) buffer.write(word.substring(1).toLowerCase());
  }
  var result = buffer.toString();
  if (RegExp(r'^\d').hasMatch(result)) result = 'Field$result';
  return result;
}

String _csSingularize(String input) {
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

String _csStringLiteral(String input) {
  final buffer = StringBuffer('"');
  for (final rune in input.runes) {
    final char = String.fromCharCode(rune);
    switch (char) {
      case '\\':
        buffer.write(r'\\');
      case '"':
        buffer.write(r'\"');
      case '\n':
        buffer.write(r'\n');
      case '\r':
        buffer.write(r'\r');
      case '\t':
        buffer.write(r'\t');
      default:
        buffer.write(char);
    }
  }
  buffer.write('"');
  return buffer.toString();
}

String _csPlainType(_CsType type) {
  switch (type.kind) {
    case 'bool':
      return 'bool';
    case 'int':
      return 'long';
    case 'double':
      return 'double';
    case 'string':
      return 'string';
    case 'object':
      return type.className ?? 'Root';
    case 'list':
      return 'List<${_csTypeLabel(type.element ?? _CsType('unknown'))}>';
    default:
      return 'object';
  }
}

String _csTypeLabel(_CsType type) {
  if (type.kind == 'any' || type.kind == 'null' || type.kind == 'unknown') {
    return 'object?';
  }
  final base = _csPlainType(type);
  return type.nullable ? '$base?' : base;
}

class _CsGenerator {
  _CsGenerator(this.rootName);

  final String rootName;
  final List<_CsType> _classes = [];
  final Set<String> _usedNames = {};

  String _uniqueName(String suggestion) {
    final base = _csPascal(suggestion);
    var candidate = base;
    var suffix = 2;
    while (!_usedNames.add(candidate)) {
      candidate = '$base$suffix';
      suffix++;
    }
    return candidate;
  }

  void _assignNested(_CsType type, String suggestion) {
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
        _assignNested(element, _csSingularize(suggestion));
      }
    }
  }

  String _renderRecord(_CsType type) {
    if (type.fields.isEmpty) {
      return 'public sealed record ${type.className};';
    }
    final lines = <String>['public sealed record ${type.className}('];
    final usedProperties = <String>{};
    final entries = type.fields.entries.toList();
    for (var index = 0; index < entries.length; index++) {
      final entry = entries[index];
      final original = entry.key;
      var baseName = _csPropertyName(original);
      if (baseName == type.className) baseName = '${baseName}Value';
      var propertyName = baseName;
      var suffix = 2;
      while (!usedProperties.add(propertyName)) {
        propertyName = '$baseName$suffix';
        suffix++;
      }
      final annotation =
          '[property: JsonPropertyName(${_csStringLiteral(original)})]';
      final typeLabel = _csTypeLabel(entry.value);
      final comma = index == entries.length - 1 ? '' : ',';
      lines.add('    $annotation $typeLabel $propertyName$comma');
    }
    lines.add(');');
    return lines.join('\n');
  }

  String generate(_CsType root) {
    String? aliasLine;
    if (root.kind == 'object') {
      root.className = _uniqueName(rootName);
      _classes.add(root);
      for (final entry in root.fields.entries) {
        _assignNested(entry.value, entry.key);
      }
    } else if (root.kind == 'list') {
      final element = root.element ?? _CsType('unknown');
      _assignNested(element, '${rootName}Item');
      aliasLine =
          'using ${_csPascal(rootName)} = '
          'System.Collections.Generic.List<${_csTypeLabel(element)}>;';
    } else {
      throw const FormatException(
        'Root JSON value must be an object or array.',
      );
    }
    final blocks = [for (final type in _classes) _renderRecord(type)];
    final lines = <String>[
      'using System.Collections.Generic;',
      'using System.Text.Json.Serialization;',
      '',
    ];
    if (aliasLine != null) {
      lines
        ..add(aliasLine)
        ..add('');
    }
    for (final block in blocks) {
      lines
        ..add(block)
        ..add('');
    }
    return '${lines.join('\n').trimRight()}\n';
  }
}

/// Generates C# sealed record classes from a JSON object or array.
String buildCSharpClasses(String jsonText, {String rootName = 'Root'}) {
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
  return _CsGenerator(rootName).generate(_inferCsType(decoded));
}

class JsonToCSharpScreen extends StatefulWidget {
  const JsonToCSharpScreen({super.key});

  @override
  State<JsonToCSharpScreen> createState() => _JsonToCSharpScreenState();
}

class _JsonToCSharpScreenState extends State<JsonToCSharpScreen> {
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
      output = buildCSharpClasses(_controller.text);
    } on FormatException catch (caught) {
      error = caught.message;
    } on ArgumentError catch (caught) {
      error = '${caught.message}';
    }
    return Scaffold(
      appBar: AppBar(title: const Text('JSON to C# Class')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text(
            'Generate C# sealed record classes from a JSON object or array, '
            'with nested types, lists, nullability, and JsonPropertyName mappings.',
            style: theme.textTheme.bodyMedium,
          ),
          const SizedBox(height: 16),
          TextField(
            controller: _controller,
            minLines: 10,
            maxLines: 20,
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
                          'C# classes',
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
