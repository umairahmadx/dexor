import 'dart:convert';

import 'package:flutter/material.dart';

import '../../../core/widgets/shared_widgets.dart';

enum StringEscapeMode { json, javascript, sql, xml, csv }

extension StringEscapeModeX on StringEscapeMode {
  String get label => switch (this) {
    StringEscapeMode.json => 'JSON',
    StringEscapeMode.javascript => 'JavaScript',
    StringEscapeMode.sql => 'SQL',
    StringEscapeMode.xml => 'XML',
    StringEscapeMode.csv => 'CSV',
  };
}

String _unescapeJsonLike(String input) {
  final trimmed = input.trim();
  if (trimmed.length >= 2 && trimmed.startsWith('"') && trimmed.endsWith('"')) {
    try {
      final decoded = jsonDecode(trimmed);
      if (decoded is String) return decoded;
    } catch (error) {
      throw FormatException('Invalid quoted string: $error');
    }
  }
  final buffer = StringBuffer();
  for (var index = 0; index < trimmed.length; index++) {
    final char = trimmed[index];
    if (char != r'\') {
      buffer.write(char);
      continue;
    }
    if (index + 1 >= trimmed.length) {
      throw const FormatException('Unterminated escape sequence.');
    }
    final next = trimmed[++index];
    switch (next) {
      case '"':
        buffer.write('"');
      case "'":
        buffer.write("'");
      case r'\':
        buffer.write(r'\');
      case '/':
        buffer.write('/');
      case 'b':
        buffer.write('\b');
      case 'f':
        buffer.write('\f');
      case 'n':
        buffer.write('\n');
      case 'r':
        buffer.write('\r');
      case 't':
        buffer.write('\t');
      case 'u':
        if (index + 4 >= trimmed.length) {
          throw const FormatException('Invalid unicode escape.');
        }
        final hex = trimmed.substring(index + 1, index + 5);
        final value = int.tryParse(hex, radix: 16);
        if (value == null) {
          throw FormatException('Invalid unicode escape "\\u$hex".');
        }
        buffer.writeCharCode(value);
        index += 4;
      default:
        throw FormatException('Invalid escape sequence "\\$next".');
    }
  }
  return buffer.toString();
}

String _unescapeXml(String input) {
  return input.replaceAllMapped(
    RegExp(r'&(#x[0-9a-fA-F]+|#[0-9]+|[A-Za-z]+);'),
    (match) {
      final entity = match.group(1)!;
      if (entity.startsWith('#x') || entity.startsWith('#X')) {
        final code = int.tryParse(entity.substring(2), radix: 16);
        return code == null ? match.group(0)! : String.fromCharCode(code);
      }
      if (entity.startsWith('#')) {
        final code = int.tryParse(entity.substring(1));
        return code == null ? match.group(0)! : String.fromCharCode(code);
      }
      return switch (entity) {
        'amp' => '&',
        'lt' => '<',
        'gt' => '>',
        'quot' => '"',
        'apos' => "'",
        _ => match.group(0)!,
      };
    },
  );
}

String escapeStringFor(String input, StringEscapeMode mode) {
  return switch (mode) {
    StringEscapeMode.json || StringEscapeMode.javascript => jsonEncode(input),
    StringEscapeMode.sql => "'${input.replaceAll("'", "''")}'",
    StringEscapeMode.xml =>
      input
          .replaceAll('&', '&amp;')
          .replaceAll('<', '&lt;')
          .replaceAll('>', '&gt;')
          .replaceAll('"', '&quot;')
          .replaceAll("'", '&apos;'),
    StringEscapeMode.csv =>
      input.contains(RegExp(r'[",\r\n]'))
          ? '"${input.replaceAll('"', '""')}"'
          : input,
  };
}

String unescapeStringFor(String input, StringEscapeMode mode) {
  return switch (mode) {
    StringEscapeMode.json ||
    StringEscapeMode.javascript => _unescapeJsonLike(input),
    StringEscapeMode.sql => () {
      var value = input.trim();
      if (value.length >= 2 && value.startsWith("'") && value.endsWith("'")) {
        value = value.substring(1, value.length - 1);
      }
      return value.replaceAll("''", "'");
    }(),
    StringEscapeMode.xml => _unescapeXml(input),
    StringEscapeMode.csv => () {
      final trimmed = input.trim();
      if (trimmed.length >= 2 &&
          trimmed.startsWith('"') &&
          trimmed.endsWith('"')) {
        return trimmed.substring(1, trimmed.length - 1).replaceAll('""', '"');
      }
      return input;
    }(),
  };
}

class StringEscaperScreen extends StatefulWidget {
  const StringEscaperScreen({super.key});

  @override
  State<StringEscaperScreen> createState() => _StringEscaperScreenState();
}

class _StringEscaperScreenState extends State<StringEscaperScreen> {
  String _input = '';
  String _output = '';
  String _error = '';
  bool _isEscaping = true;
  StringEscapeMode _mode = StringEscapeMode.json;

  void _convert() {
    if (_input.isEmpty) {
      setState(() {
        _output = '';
        _error = '';
      });
      return;
    }
    try {
      final output = _isEscaping
          ? escapeStringFor(_input, _mode)
          : unescapeStringFor(_input, _mode);
      setState(() {
        _output = output;
        _error = '';
      });
    } catch (error) {
      setState(() {
        _output = '';
        _error = error is FormatException ? error.message : 'Error: $error';
      });
    }
  }

  void _swap() {
    setState(() {
      _isEscaping = !_isEscaping;
      if (_output.isNotEmpty && _error.isEmpty) {
        final previous = _input;
        _input = _output;
        _output = previous;
      } else {
        _output = '';
      }
      _error = '';
    });
    _convert();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(
        title: const Text('String Escaper'),
        actions: [
          IconButton(
            tooltip: _isEscaping ? 'Switch to unescape' : 'Switch to escape',
            onPressed: _swap,
            icon: const Icon(Icons.swap_horiz),
          ),
          if (_output.isNotEmpty) CopyButton(text: _output, label: 'Copy'),
        ],
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(12, 10, 12, 0),
            child: Row(
              children: [
                Expanded(
                  child: DropdownButtonFormField<StringEscapeMode>(
                    initialValue: _mode,
                    isExpanded: true,
                    decoration: const InputDecoration(
                      labelText: 'Escape mode',
                      border: OutlineInputBorder(),
                      isDense: true,
                    ),
                    items: [
                      for (final mode in StringEscapeMode.values)
                        DropdownMenuItem(value: mode, child: Text(mode.label)),
                    ],
                    onChanged: (value) {
                      setState(() => _mode = value ?? StringEscapeMode.json);
                      _convert();
                    },
                  ),
                ),
                const Spacer(),
                Text(
                  _isEscaping ? 'Escaping' : 'Unescaping',
                  style: theme.textTheme.bodySmall,
                ),
              ],
            ),
          ),
          Expanded(
            child: SplitPane(
              left: Column(
                children: [
                  Padding(
                    padding: const EdgeInsets.all(12),
                    child: Align(
                      alignment: Alignment.centerLeft,
                      child: Text(
                        _isEscaping ? 'Raw input' : 'Escaped input',
                        style: theme.textTheme.titleSmall?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ),
                  Expanded(
                    child: Padding(
                      padding: const EdgeInsets.all(12),
                      child: ThemedCodeEditor(
                        initialValue: _input,
                        onChanged: (value) {
                          _input = value;
                          _convert();
                        },
                        hint: _isEscaping
                            ? 'He said "hello"\nnext line'
                            : r'"He said \"hello\"\nnext line"',
                        minLines: 5,
                      ),
                    ),
                  ),
                ],
              ),
              right: Column(
                children: [
                  Padding(
                    padding: const EdgeInsets.all(12),
                    child: Align(
                      alignment: Alignment.centerLeft,
                      child: Text(
                        _isEscaping ? 'Escaped output' : 'Unescaped output',
                        style: theme.textTheme.titleSmall?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ),
                  if (_error.isNotEmpty)
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 12),
                      child: Align(
                        alignment: Alignment.centerLeft,
                        child: Text(
                          _error,
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: Colors.red,
                          ),
                        ),
                      ),
                    ),
                  Expanded(
                    child: Padding(
                      padding: const EdgeInsets.all(12),
                      child: ThemedCodeEditor(
                        initialValue: _output,
                        onChanged: (_) {},
                        readOnly: true,
                        hint: 'Converted string will appear here',
                        minLines: 5,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          ToolStatusBar(
            info: [
              _isEscaping ? 'Escape' : 'Unescape',
              _mode.label,
              if (_error.isNotEmpty) 'Error',
              '${_input.length} chars',
            ],
          ),
        ],
      ),
    );
  }
}
