import 'dart:convert';

import 'package:flutter/material.dart';

import '../../../core/widgets/shared_widgets.dart';

class _KtType {
  _KtType(this.kind, {this.nullable = false, this.className, this.element});

  final String kind;
  final bool nullable;
  String? className;
  Map<String, _KtType> fields = <String, _KtType>{};
  _KtType? element;

  _KtType copy({bool? nullable, String? className, _KtType? element}) {
    final copy = _KtType(
      kind,
      nullable: nullable ?? this.nullable,
      className: className ?? this.className,
      element: element ?? this.element,
    );
    copy.fields = Map<String, _KtType>.from(fields);
    return copy;
  }
}

_KtType _inferKtType(Object? value) {
  if (value == null) return _KtType('null', nullable: true);
  if (value is bool) return _KtType('bool');
  if (value is int) return _KtType('int');
  if (value is double) return _KtType('double');
  if (value is String) return _KtType('string');
  if (value is List) {
    var element = _KtType('unknown');
    for (final item in value) {
      element = _mergeKtTypes(element, _inferKtType(item));
    }
    return _KtType('list', element: element);
  }
  if (value is Map<String, dynamic>) {
    final type = _KtType('object');
    for (final entry in value.entries) {
      type.fields[entry.key] = _inferKtType(entry.value);
    }
    return type;
  }
  return _KtType('any');
}

_KtType _mergeKtTypes(_KtType first, _KtType second) {
  if (first.kind == 'unknown') return second.copy();
  if (second.kind == 'unknown') return first.copy();
  final nullable = first.nullable || second.nullable;
  if (first.kind == 'null') {
    if (second.kind == 'null') return _KtType('null', nullable: true);
    return second.copy(nullable: true);
  }
  if (second.kind == 'null') return first.copy(nullable: true);
  if (first.kind == 'any' || second.kind == 'any') {
    return _KtType('any', nullable: nullable);
  }
  if (first.kind == 'object' && second.kind == 'object') {
    final merged = _KtType('object', nullable: nullable);
    for (final key in {...first.fields.keys, ...second.fields.keys}) {
      final left = first.fields[key];
      final right = second.fields[key];
      if (left != null && right != null) {
        merged.fields[key] = _mergeKtTypes(left, right);
      } else if (left != null) {
        merged.fields[key] = left.copy(nullable: true);
      } else if (right != null) {
        merged.fields[key] = right.copy(nullable: true);
      }
    }
    return merged;
  }
  if (first.kind == 'list' && second.kind == 'list') {
    return _KtType(
      'list',
      nullable: nullable,
      element: _mergeKtTypes(
        first.element ?? _KtType('unknown'),
        second.element ?? _KtType('unknown'),
      ),
    );
  }
  if ((first.kind == 'int' && second.kind == 'double') ||
      (first.kind == 'double' && second.kind == 'int')) {
    return _KtType('double', nullable: nullable);
  }
  if (first.kind == second.kind) {
    return _KtType(first.kind, nullable: nullable);
  }
  return _KtType('any', nullable: nullable);
}

const _kotlinKeywords = <String>{
  'as',
  'break',
  'class',
  'continue',
  'do',
  'else',
  'false',
  'for',
  'fun',
  'if',
  'in',
  'interface',
  'is',
  'null',
  'object',
  'package',
  'return',
  'super',
  'this',
  'throw',
  'true',
  'try',
  'typealias',
  'typeof',
  'val',
  'var',
  'when',
  'while',
};

String _ktPascal(String input) {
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
  if (_kotlinKeywords.contains(result.toLowerCase())) {
    result = '${result}Model';
  }
  return result;
}

String _ktCamel(String input) {
  final words = input
      .replaceAllMapped(
        RegExp(r'([a-z0-9])([A-Z])'),
        (match) => '${match.group(1)}_${match.group(2)}',
      )
      .split(RegExp(r'[^A-Za-z0-9]+'))
      .where((word) => word.isNotEmpty)
      .toList();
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

String _ktSingularize(String input) {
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

String _ktStringLiteral(String input) {
  final buffer = StringBuffer('"');
  for (final rune in input.runes) {
    final char = String.fromCharCode(rune);
    switch (char) {
      case '\\':
        buffer.write(r'\\');
      case '"':
        buffer.write(r'\"');
      case r'$':
        buffer.write(r'\$');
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

String _ktPlainType(_KtType type) {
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
      return 'List<${_ktTypeLabel(type.element ?? _KtType('unknown'))}>';
    default:
      return 'Any';
  }
}

String _ktTypeLabel(_KtType type) {
  if (type.kind == 'any' || type.kind == 'null' || type.kind == 'unknown') {
    return 'Any?';
  }
  final base = _ktPlainType(type);
  return type.nullable ? '$base?' : base;
}

bool _ktNeedsDefault(_KtType type) =>
    type.nullable ||
    type.kind == 'any' ||
    type.kind == 'null' ||
    type.kind == 'unknown';

class _KtGenerator {
  _KtGenerator(this.rootName);

  final String rootName;
  final List<_KtType> _classes = [];
  final Set<String> _usedNames = {};
  bool _usesSerialName = false;

  String _uniqueName(String suggestion) {
    final base = _ktPascal(suggestion);
    var candidate = base;
    var suffix = 2;
    while (!_usedNames.add(candidate)) {
      candidate = '$base$suffix';
      suffix++;
    }
    return candidate;
  }

  void _assignNested(_KtType type, String suggestion) {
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
        _assignNested(element, _ktSingularize(suggestion));
      }
    }
  }

  List<String> _renderClass(_KtType type) {
    final lines = <String>['@Serializable'];
    if (type.fields.isEmpty) {
      lines.add('class ${type.className}');
      return lines;
    }
    lines.add('data class ${type.className}(');
    final usedFieldNames = <String>{};
    for (final entry in type.fields.entries) {
      final original = entry.key;
      final baseName = _ktCamel(original);
      var rawName = baseName;
      var suffix = 2;
      while (!usedFieldNames.add(rawName)) {
        rawName = '$baseName$suffix';
        suffix++;
      }
      final displayedName = _kotlinKeywords.contains(rawName)
          ? '`$rawName`'
          : rawName;
      final renamed = rawName != original;
      if (renamed) {
        _usesSerialName = true;
        lines.add('    @SerialName(${_ktStringLiteral(original)})');
      }
      final typeLabel = _ktTypeLabel(entry.value);
      final defaultSuffix = _ktNeedsDefault(entry.value) ? ' = null' : '';
      lines.add('    val $displayedName: $typeLabel$defaultSuffix,');
    }
    lines.add(')');
    return lines;
  }

  String generate(_KtType root) {
    String? aliasLine;
    if (root.kind == 'object') {
      root.className = _uniqueName(rootName);
      _classes.add(root);
      for (final entry in root.fields.entries) {
        _assignNested(entry.value, entry.key);
      }
    } else if (root.kind == 'list') {
      final element = root.element ?? _KtType('unknown');
      _assignNested(element, '${rootName}Item');
      aliasLine =
          'typealias ${_ktPascal(rootName)} = List<${_ktTypeLabel(element)}>';
    } else {
      throw const FormatException(
        'Root JSON value must be an object or array.',
      );
    }
    final classBlocks = <List<String>>[];
    for (final type in _classes) {
      classBlocks.add(_renderClass(type));
    }
    final lines = <String>[];
    if (_classes.isNotEmpty) {
      if (_usesSerialName) {
        lines.add('import kotlinx.serialization.SerialName');
      }
      lines.add('import kotlinx.serialization.Serializable');
      lines.add('');
    }
    for (final block in classBlocks) {
      lines.addAll(block);
      lines.add('');
    }
    if (aliasLine != null) {
      lines.add(aliasLine);
      lines.add('');
    }
    return '${lines.join('\n').trimRight()}\n';
  }
}

/// Generates Kotlin data classes from a JSON object or array.
String buildKotlinDataClasses(String jsonText, {String rootName = 'Root'}) {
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
  return _KtGenerator(rootName).generate(_inferKtType(decoded));
}

class JsonToKotlinScreen extends StatefulWidget {
  const JsonToKotlinScreen({super.key});

  @override
  State<JsonToKotlinScreen> createState() => _JsonToKotlinScreenState();
}

class _JsonToKotlinScreenState extends State<JsonToKotlinScreen> {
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
      output = buildKotlinDataClasses(_controller.text);
    } on FormatException catch (caught) {
      error = caught.message;
    } on ArgumentError catch (caught) {
      error = '${caught.message}';
    }
    return Scaffold(
      appBar: AppBar(title: const Text('JSON to Kotlin Data Class')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text(
            'Generate Kotlin data classes from a JSON object or array, with '
            'nested types, lists, nullable fields, and SerialName mappings.',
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
                          'Kotlin data classes',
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
