import 'package:flutter/material.dart';

import '../../../core/widgets/shared_widgets.dart';

int _findTomlEquals(String line) {
  var index = 0;
  while (index < line.length) {
    final char = line[index];
    if (char == '"' || char == "'") {
      index = _skipTomlQuoted(line, index);
      continue;
    }
    if (char == '=') return index;
    index++;
  }
  return -1;
}

int _skipTomlQuoted(String line, int start) {
  final quote = line[start];
  if (line.startsWith(quote * 3, start)) {
    final delimiter = quote * 3;
    var index = start + 3;
    while (index < line.length) {
      if (quote == '"' && line[index] == '\\') {
        index += 2;
        continue;
      }
      if (line.startsWith(delimiter, index)) return index + 3;
      index++;
    }
    return line.length;
  }
  var index = start + 1;
  while (index < line.length) {
    if (quote == '"' && line[index] == '\\') {
      index += 2;
      continue;
    }
    if (line[index] == quote) return index + 1;
    index++;
  }
  return line.length;
}

String? _scanTomlMultiline(String line, String? active) {
  var mode = active;
  var index = 0;
  while (index < line.length) {
    if (mode == null) {
      final char = line[index];
      if (char == '#') break;
      if (line.startsWith('"""', index)) {
        mode = '"""';
        index += 3;
        continue;
      }
      if (line.startsWith("'''", index)) {
        mode = "'''";
        index += 3;
        continue;
      }
      if (char == '"' || char == "'") {
        index = _skipTomlQuoted(line, index);
        continue;
      }
      index++;
      continue;
    }
    if (mode == '"""') {
      if (line[index] == '\\') {
        index += 2;
        continue;
      }
      if (line.startsWith('"""', index)) {
        mode = null;
        index += 3;
        continue;
      }
      index++;
      continue;
    }
    if (line.startsWith("'''", index)) {
      mode = null;
      index += 3;
      continue;
    }
    index++;
  }
  return mode;
}

String _trimTomlRight(String line) {
  var end = line.length;
  while (end > 0 && (line[end - 1] == ' ' || line[end - 1] == '\t')) {
    end--;
  }
  return line.substring(0, end);
}

String? _findTomlComment(String value) {
  var index = 0;
  while (index < value.length) {
    final char = value[index];
    if (char == '"' || char == "'") {
      index = _skipTomlQuoted(value, index);
      continue;
    }
    if (char == '#') return value.substring(index);
    index++;
  }
  return null;
}

String _normalizeTomlValueSpacing(String value) {
  final buffer = StringBuffer();
  var index = 0;
  while (index < value.length) {
    final char = value[index];
    if (char == '"' || char == "'") {
      final end = _skipTomlQuoted(value, index);
      buffer.write(value.substring(index, end));
      index = end;
      continue;
    }
    if (char == ',') {
      buffer.write(', ');
      index++;
      while (index < value.length &&
          (value[index] == ' ' || value[index] == '\t')) {
        index++;
      }
      continue;
    }
    buffer.write(char);
    index++;
  }
  return buffer.toString();
}

String _parseTomlHeader(String line, int lineNumber) {
  final isArray = line.startsWith('[[');
  final openLength = isArray ? 2 : 1;
  if (!isArray && !line.startsWith('[')) {
    throw FormatException('Invalid table header on line $lineNumber.');
  }
  var index = openLength;
  var quote = '';
  var closingStart = -1;
  while (index < line.length) {
    final char = line[index];
    if (quote.isNotEmpty) {
      if (quote == '"' && char == '\\') {
        index += 2;
        continue;
      }
      if (char == quote) quote = '';
      index++;
      continue;
    }
    if (char == '"' || char == "'") {
      quote = char;
      index++;
      continue;
    }
    final expected = isArray ? ']]' : ']';
    if (line.startsWith(expected, index)) {
      closingStart = index;
      break;
    }
    index++;
  }
  if (closingStart < 0) {
    throw FormatException('Unterminated table header on line $lineNumber.');
  }
  final inner = line.substring(openLength, closingStart).trim();
  if (inner.isEmpty) {
    throw FormatException('Empty table header on line $lineNumber.');
  }
  final suffix = line.substring(closingStart + openLength).trim();
  if (suffix.isNotEmpty && !suffix.startsWith('#')) {
    throw FormatException(
      'Unexpected text after table header on line $lineNumber.',
    );
  }
  final prefix = isArray ? '[[' : '[';
  final ending = isArray ? ']]' : ']';
  return suffix.isEmpty
      ? '$prefix$inner$ending'
      : '$prefix$inner$ending $suffix';
}

/// Formats TOML configuration text with normalized spacing and blank lines.
String formatToml(String input) {
  if (input.length > 500000) {
    throw ArgumentError('TOML input must be at most 500000 characters.');
  }
  final normalized = input
      .replaceFirst('\uFEFF', '')
      .replaceAll('\r\n', '\n')
      .replaceAll('\r', '\n');
  if (normalized.trim().isEmpty) return '';
  final lines = normalized.split('\n');
  final output = <String>[];
  String? activeMultiline;
  void addBlank() {
    if (output.isEmpty) return;
    if (output.last.trim().isEmpty) return;
    output.add('');
  }

  for (var lineIndex = 0; lineIndex < lines.length; lineIndex++) {
    final rawLine = _trimTomlRight(lines[lineIndex]);
    final lineNumber = lineIndex + 1;
    if (activeMultiline != null) {
      output.add(rawLine);
      activeMultiline = _scanTomlMultiline(rawLine, activeMultiline);
      continue;
    }
    final trimmed = rawLine.trim();
    if (trimmed.isEmpty) {
      addBlank();
      continue;
    }
    if (trimmed.startsWith('#')) {
      output.add(trimmed);
      continue;
    }
    if (trimmed.startsWith('[')) {
      final header = _parseTomlHeader(trimmed, lineNumber);
      if (output.isNotEmpty &&
          output.last.trim().isNotEmpty &&
          !output.last.trimLeft().startsWith('#')) {
        output.add('');
      }
      output.add(header);
      continue;
    }
    final equalsIndex = _findTomlEquals(rawLine);
    if (equalsIndex < 0) {
      throw FormatException('Expected key = value on line $lineNumber.');
    }
    final key = rawLine.substring(0, equalsIndex).trim();
    if (key.isEmpty) {
      throw FormatException('Key cannot be empty on line $lineNumber.');
    }
    final valueText = rawLine.substring(equalsIndex + 1);
    if (valueText.trim().isEmpty) {
      throw FormatException('Value cannot be empty on line $lineNumber.');
    }
    final nextMultiline = _scanTomlMultiline(rawLine, null);
    String valuePart;
    String? comment;
    if (nextMultiline != null) {
      valuePart = valueText.trim();
    } else {
      comment = _findTomlComment(valueText);
      if (comment != null) {
        valuePart = _trimTomlRight(
          valueText.substring(0, valueText.length - comment.length),
        ).trim();
      } else {
        valuePart = valueText.trim();
      }
    }
    if (valuePart.isEmpty) {
      throw FormatException('Value cannot be empty on line $lineNumber.');
    }
    final formattedValue = _normalizeTomlValueSpacing(valuePart);
    final buffer = StringBuffer('$key = $formattedValue');
    if (comment != null && comment.trim().isNotEmpty) {
      buffer.write(' ${comment.trim()}');
    }
    output.add(buffer.toString());
    activeMultiline = nextMultiline;
  }
  if (activeMultiline != null) {
    throw const FormatException('Unterminated multiline string in TOML.');
  }
  while (output.isNotEmpty && output.last.trim().isEmpty) {
    output.removeLast();
  }
  return output.isEmpty ? '' : '${output.join('\n')}\n';
}

class TomlFormatterScreen extends StatefulWidget {
  const TomlFormatterScreen({super.key});

  @override
  State<TomlFormatterScreen> createState() => _TomlFormatterScreenState();
}

class _TomlFormatterScreenState extends State<TomlFormatterScreen> {
  final _controller = TextEditingController(
    text:
        '# Project configuration\n'
        'title="Dexor"\n'
        '[server]\n'
        'host="localhost"\n'
        'port=8080\n'
        'enabled=true\n'
        'tags=["offline","tools"]\n',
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
      output = formatToml(_controller.text);
    } on FormatException catch (caught) {
      error = caught.message;
    } on ArgumentError catch (caught) {
      error = '${caught.message}';
    }
    return Scaffold(
      appBar: AppBar(title: const Text('TOML Formatter')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text(
            'Format TOML configuration with normalized key/value spacing, '
            'inline comma spacing, collapsed blank lines, and preserved '
            'comments, table headers, and multiline strings.',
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
              labelText: 'TOML input',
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
                          'Formatted TOML',
                          style: theme.textTheme.titleSmall?.copyWith(
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                      CopyButton(text: output),
                    ],
                  ),
                  const SizedBox(height: 8),
                  SelectableText(
                    output,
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
      ),
    );
  }
}
