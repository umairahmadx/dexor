import 'dart:convert';

import 'package:flutter/material.dart';

import '../../../core/widgets/shared_widgets.dart';

/// Converts a JSON array document into newline-delimited JSON (one value per
/// non-empty line).
String jsonArrayToNdjson(String jsonText) {
  if (jsonText.trim().isEmpty) return '';
  final dynamic decoded;
  try {
    decoded = jsonDecode(jsonText);
  } catch (error) {
    throw FormatException('Invalid JSON: $error');
  }
  if (decoded is! List) {
    throw const FormatException('JSON input must be an array.');
  }
  if (decoded.isEmpty) return '';
  return decoded.map(jsonEncode).join('\n');
}

/// Converts newline-delimited JSON into a JSON array document.
String ndjsonToJsonArray(String ndjson, {bool pretty = true}) {
  if (ndjson.trim().isEmpty) return '';
  final values = <dynamic>[];
  final lines = ndjson.split(RegExp(r'\r?\n'));
  for (var index = 0; index < lines.length; index++) {
    final line = lines[index].trim();
    if (line.isEmpty) continue;
    try {
      values.add(jsonDecode(line));
    } on FormatException catch (error) {
      throw FormatException(
        'Invalid JSON on line ${index + 1}: ${error.message}',
      );
    }
  }
  final encoder = pretty
      ? const JsonEncoder.withIndent('  ')
      : const JsonEncoder();
  return encoder.convert(values);
}

class JsonLinesScreen extends StatefulWidget {
  const JsonLinesScreen({super.key});

  @override
  State<JsonLinesScreen> createState() => _JsonLinesScreenState();
}

class _JsonLinesScreenState extends State<JsonLinesScreen> {
  String _input = '';
  String _output = '';
  String _error = '';
  bool _toNdjson = true;

  void _convert() {
    if (_input.trim().isEmpty) {
      setState(() {
        _output = '';
        _error = '';
      });
      return;
    }
    try {
      final output = _toNdjson
          ? jsonArrayToNdjson(_input)
          : ndjsonToJsonArray(_input);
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
      _toNdjson = !_toNdjson;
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
        title: const Text('JSON Lines Converter'),
        actions: [
          IconButton(
            tooltip: _toNdjson
                ? 'Switch to JSON Lines → JSON array'
                : 'Switch to JSON array → JSON Lines',
            onPressed: _swap,
            icon: const Icon(Icons.swap_horiz),
          ),
          if (_output.isNotEmpty) CopyButton(text: _output, label: 'Copy'),
        ],
      ),
      body: Column(
        children: [
          Expanded(
            child: SplitPane(
              left: Column(
                children: [
                  Padding(
                    padding: const EdgeInsets.all(12),
                    child: Align(
                      alignment: Alignment.centerLeft,
                      child: Text(
                        _toNdjson ? 'JSON array input' : 'JSON Lines input',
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
                        hint: _toNdjson
                            ? '[{"id":1,"name":"Ada"},{"id":2,"name":"Grace"}]'
                            : '{"id":1,"name":"Ada"}\n{"id":2,"name":"Grace"}',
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
                        _toNdjson ? 'JSON Lines output' : 'JSON array output',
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
                        hint: 'Converted output will appear here',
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
              _toNdjson ? 'JSON → JSON Lines' : 'JSON Lines → JSON',
              if (_error.isNotEmpty) 'Error',
              '${_input.length} chars',
              if (_output.isNotEmpty) '${_output.split('\n').length} lines',
            ],
          ),
        ],
      ),
    );
  }
}
