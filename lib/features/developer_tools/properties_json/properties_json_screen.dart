import 'dart:convert';

import 'package:flutter/material.dart';

import '../../../core/widgets/shared_widgets.dart';

bool _isPropertyWhitespace(int unit) =>
    unit == 0x20 || unit == 0x09 || unit == 0x0C;

({int codeUnit, int next}) _decodePropertyEscape(String line, int index) {
  if (index + 1 >= line.length) {
    throw const FormatException('Trailing backslash in Java properties line.');
  }
  final nextUnit = line.codeUnitAt(index + 1);
  if (nextUnit == 0x75) {
    if (index + 6 > line.length) {
      throw const FormatException('Incomplete Unicode escape in properties.');
    }
    final hex = line.substring(index + 2, index + 6);
    final codeUnit = int.tryParse(hex, radix: 16);
    if (codeUnit == null) {
      throw FormatException('Invalid Unicode escape "\\u$hex".');
    }
    return (codeUnit: codeUnit, next: index + 6);
  }
  final decoded = switch (nextUnit) {
    0x74 => 0x09,
    0x6E => 0x0A,
    0x72 => 0x0D,
    0x66 => 0x0C,
    _ => nextUnit,
  };
  return (codeUnit: decoded, next: index + 2);
}

List<String> _logicalPropertyLines(String normalized) {
  final physical = normalized.split('\n');
  final logical = <String>[];
  var buffer = StringBuffer();
  var continuing = false;
  for (var lineIndex = 0; lineIndex < physical.length; lineIndex++) {
    var part = physical[lineIndex];
    if (continuing) {
      var start = 0;
      while (start < part.length &&
          _isPropertyWhitespace(part.codeUnitAt(start))) {
        start++;
      }
      part = part.substring(start);
    } else {
      final trimmed = part.replaceFirst(RegExp(r'^[ \t\f]+'), '');
      if (trimmed.startsWith('#') || trimmed.startsWith('!')) {
        logical.add(part);
        continue;
      }
    }
    buffer.write(part);
    var text = buffer.toString();
    var trailingBackslashes = 0;
    for (
      var index = text.length - 1;
      index >= 0 && text.codeUnitAt(index) == 0x5C;
      index--
    ) {
      trailingBackslashes++;
    }
    if (trailingBackslashes.isOdd) {
      text = text.substring(0, text.length - 1);
      buffer = StringBuffer(text);
      if (lineIndex < physical.length - 1) {
        continuing = true;
        continue;
      }
    }
    logical.add(text);
    buffer = StringBuffer();
    continuing = false;
  }
  if (buffer.isNotEmpty) logical.add(buffer.toString());
  return logical;
}

/// Parses Java `.properties` content into an ordered key/value map.
Map<String, String> parseJavaProperties(String input) {
  if (input.length > 500000) {
    throw ArgumentError('Properties input must be at most 500000 characters.');
  }
  final normalized = input
      .replaceFirst('\uFEFF', '')
      .replaceAll('\r\n', '\n')
      .replaceAll('\r', '\n');
  final result = <String, String>{};
  for (final line in _logicalPropertyLines(normalized)) {
    var index = 0;
    final length = line.length;
    while (index < length && _isPropertyWhitespace(line.codeUnitAt(index))) {
      index++;
    }
    if (index >= length) continue;
    final first = line.codeUnitAt(index);
    if (first == 0x23 || first == 0x21) continue;
    final key = StringBuffer();
    while (index < length) {
      final unit = line.codeUnitAt(index);
      if (unit == 0x5C) {
        final decoded = _decodePropertyEscape(line, index);
        key.writeCharCode(decoded.codeUnit);
        index = decoded.next;
        continue;
      }
      if (unit == 0x3D || unit == 0x3A || _isPropertyWhitespace(unit)) break;
      key.writeCharCode(unit);
      index++;
    }
    while (index < length && _isPropertyWhitespace(line.codeUnitAt(index))) {
      index++;
    }
    if (index < length) {
      final separator = line.codeUnitAt(index);
      if (separator == 0x3D || separator == 0x3A) {
        index++;
        while (index < length &&
            _isPropertyWhitespace(line.codeUnitAt(index))) {
          index++;
        }
      }
    }
    final value = StringBuffer();
    while (index < length) {
      final unit = line.codeUnitAt(index);
      if (unit == 0x5C) {
        final decoded = _decodePropertyEscape(line, index);
        value.writeCharCode(decoded.codeUnit);
        index = decoded.next;
        continue;
      }
      value.writeCharCode(unit);
      index++;
    }
    result[key.toString()] = value.toString();
  }
  return result;
}

String _unicodeEscape(int codeUnit) =>
    '\\u${codeUnit.toRadixString(16).padLeft(4, '0')}';

String _escapePropertyKey(String value) {
  final output = StringBuffer();
  for (final unit in value.codeUnits) {
    switch (unit) {
      case 0x5C:
        output.write(r'\\');
      case 0x0A:
        output.write(r'\n');
      case 0x0D:
        output.write(r'\r');
      case 0x09:
        output.write(r'\t');
      case 0x0C:
        output.write(r'\f');
      case 0x20:
        output.write(r'\ ');
      case 0x3D:
        output.write(r'\=');
      case 0x3A:
        output.write(r'\:');
      case 0x23:
        output.write(r'\#');
      case 0x21:
        output.write(r'\!');
      default:
        if (unit < 0x20 || unit == 0x7F || unit > 0x7E) {
          output.write(_unicodeEscape(unit));
        } else {
          output.writeCharCode(unit);
        }
    }
  }
  return output.toString();
}

String _escapePropertyValue(String value) {
  final output = StringBuffer();
  var atStart = true;
  for (final unit in value.codeUnits) {
    if (atStart && unit == 0x20) {
      output.write(r'\ ');
      continue;
    }
    atStart = false;
    switch (unit) {
      case 0x5C:
        output.write(r'\\');
      case 0x0A:
        output.write(r'\n');
      case 0x0D:
        output.write(r'\r');
      case 0x09:
        output.write(r'\t');
      case 0x0C:
        output.write(r'\f');
      default:
        if (unit < 0x20 || unit == 0x7F || unit > 0x7E) {
          output.write(_unicodeEscape(unit));
        } else {
          output.writeCharCode(unit);
        }
    }
  }
  return output.toString();
}

/// Converts Java `.properties` text into formatted JSON.
String javaPropertiesToJson(String input, {bool pretty = true}) {
  if (input.length > 500000) {
    throw ArgumentError('Properties input must be at most 500000 characters.');
  }
  final map = parseJavaProperties(input);
  if (!pretty) return jsonEncode(map);
  return JsonEncoder.withIndent('  ').convert(map);
}

/// Converts a JSON object into Java `.properties` text, flattening nested
/// objects and lists into dotted paths.
String jsonToJavaProperties(String jsonText) {
  if (jsonText.length > 500000) {
    throw ArgumentError('JSON input must be at most 500000 characters.');
  }
  final Object? decoded;
  try {
    decoded = jsonDecode(jsonText);
  } on FormatException catch (caught) {
    throw FormatException('Invalid JSON: ${caught.message}');
  }
  if (decoded is! Map<String, dynamic>) {
    throw const FormatException('JSON input must be an object.');
  }
  final lines = <String>[];
  void visit(String path, Object? value) {
    if (value is Map<String, dynamic>) {
      if (value.isEmpty) {
        lines.add('${_escapePropertyKey(path)}=${_escapePropertyValue('{}')}');
        return;
      }
      for (final entry in value.entries) {
        final child = path.isEmpty ? entry.key : '$path.${entry.key}';
        visit(child, entry.value);
      }
      return;
    }
    if (value is List) {
      if (value.isEmpty) {
        lines.add('${_escapePropertyKey(path)}=${_escapePropertyValue('[]')}');
        return;
      }
      for (var index = 0; index < value.length; index++) {
        final child = path.isEmpty ? '$index' : '$path.$index';
        visit(child, value[index]);
      }
      return;
    }
    final text = value == null ? '' : value.toString();
    lines.add('${_escapePropertyKey(path)}=${_escapePropertyValue(text)}');
  }

  for (final entry in decoded.entries) {
    visit(entry.key, entry.value);
  }
  return lines.join('\n');
}

const String _defaultProperties =
    '# Application settings\n'
    'app.name=Demo App\n'
    'app.description=Hello\\ World\n'
    'server.port=8080\n'
    'feature.enabled=true\n'
    'greeting=Welcome\\nTo\\ Java\n';

const String _defaultJsonObject =
    '{\n'
    '  "app": {"name": "Demo App", "port": 8080},\n'
    '  "features": ["search", "export"],\n'
    '  "enabled": true,\n'
    '  "greeting": "Welcome to Java"\n'
    '}';

class PropertiesJsonScreen extends StatefulWidget {
  const PropertiesJsonScreen({super.key});

  @override
  State<PropertiesJsonScreen> createState() => _PropertiesJsonScreenState();
}

class _PropertiesJsonScreenState extends State<PropertiesJsonScreen> {
  final _controller = TextEditingController(text: _defaultProperties);
  String _mode = 'properties';

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _switchMode(String mode) {
    if (mode == _mode) return;
    setState(() {
      _mode = mode;
      _controller.text = mode == 'properties'
          ? _defaultProperties
          : _defaultJsonObject;
    });
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    var output = '';
    var error = '';
    if (_controller.text.trim().isNotEmpty) {
      try {
        output = _mode == 'properties'
            ? javaPropertiesToJson(_controller.text)
            : jsonToJavaProperties(_controller.text);
      } on FormatException catch (caught) {
        error = caught.message;
      } on ArgumentError catch (caught) {
        error = '${caught.message}';
      }
    }
    final isPropertiesInput = _mode == 'properties';
    return Scaffold(
      appBar: AppBar(title: const Text('Java Properties ↔ JSON')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text(
            'Convert Java .properties files to JSON and JSON objects back to '
            'properties, handling escapes, continuations, comments, and nested '
            'keys.',
            style: theme.textTheme.bodyMedium,
          ),
          const SizedBox(height: 16),
          SegmentedButton<String>(
            segments: const [
              ButtonSegment(
                value: 'properties',
                label: Text('Properties → JSON'),
              ),
              ButtonSegment(value: 'json', label: Text('JSON → Properties')),
            ],
            selected: {_mode},
            onSelectionChanged: (selection) => _switchMode(selection.first),
          ),
          const SizedBox(height: 16),
          TextField(
            controller: _controller,
            minLines: 10,
            maxLines: 16,
            onChanged: (_) => setState(() {}),
            style: const TextStyle(fontFamily: 'monospace', fontSize: 12),
            decoration: InputDecoration(
              labelText: isPropertiesInput
                  ? 'Java properties input'
                  : 'JSON input',
              alignLabelWithHint: true,
              border: const OutlineInputBorder(),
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
                          isPropertiesInput
                              ? 'JSON output'
                              : 'Properties output',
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
                    hint: isPropertiesInput
                        ? 'Converted JSON will appear here'
                        : 'Converted properties will appear here',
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
