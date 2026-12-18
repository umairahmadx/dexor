import 'dart:convert';

import 'package:flutter/material.dart';

import '../../../core/widgets/shared_widgets.dart';

class JsonFormatterScreen extends StatefulWidget {
  const JsonFormatterScreen({super.key});

  @override
  State<JsonFormatterScreen> createState() => _JsonFormatterScreenState();
}

class _JsonFormatterScreenState extends State<JsonFormatterScreen> {
  String _input = '';
  String _output = '';
  String _error = '';
  bool _isValid = false;
  bool _sortKeys = false;
  int _indent = 2;

  dynamic _sorted(dynamic value) {
    if (value is Map) {
      final entries = value.entries.toList()
        ..sort((a, b) => a.key.toString().compareTo(b.key.toString()));
      return <String, dynamic>{
        for (final entry in entries) entry.key.toString(): _sorted(entry.value),
      };
    }
    if (value is List) {
      return value.map(_sorted).toList();
    }
    return value;
  }

  void _apply({bool minify = false, bool showSnackBar = false}) {
    final trimmed = _input.trim();
    if (trimmed.isEmpty) {
      setState(() {
        _output = '';
        _error = '';
        _isValid = false;
      });
      return;
    }
    try {
      final decoded = jsonDecode(trimmed);
      final value = _sortKeys ? _sorted(decoded) : decoded;
      final formatted = minify
          ? jsonEncode(value)
          : JsonEncoder.withIndent(' ' * _indent).convert(value);
      setState(() {
        _output = formatted;
        _error = '';
        _isValid = true;
      });
    } catch (e) {
      setState(() {
        _output = '';
        _isValid = false;
        _error = e.toString();
      });
      if (showSnackBar) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text('Invalid JSON: $e')));
      }
    }
  }

  void _clear() {
    setState(() {
      _input = '';
      _output = '';
      _error = '';
      _isValid = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final utf8Bytes = utf8.encode(_input).length;
    final statusInfo = _isValid
        ? [
            '✓ Valid JSON',
            '$utf8Bytes bytes',
            '${_output.split('\n').length} lines',
          ]
        : _error.isNotEmpty
        ? ['✗ Invalid JSON', _error]
        : ['Enter JSON to format'];

    return Scaffold(
      appBar: AppBar(
        title: const Text('JSON Formatter'),
        actions: [
          IconButton(
            tooltip: 'Format',
            onPressed: () => _apply(showSnackBar: true),
            icon: const Icon(Icons.format_shapes),
          ),
          IconButton(
            tooltip: 'Minify',
            onPressed: () => _apply(minify: true, showSnackBar: true),
            icon: const Icon(Icons.compress),
          ),
          CopyButton(text: _output, label: 'Copy'),
          IconButton(
            tooltip: 'Clear',
            onPressed: _clear,
            icon: const Icon(Icons.clear_all),
          ),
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
                    child: Text(
                      'Input',
                      style: theme.textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                  Expanded(
                    child: Padding(
                      padding: const EdgeInsets.all(12),
                      child: ThemedCodeEditor(
                        initialValue: _input,
                        onChanged: (value) {
                          setState(() => _input = value);
                          _apply();
                        },
                        hint: 'Paste JSON here...',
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
                    child: Wrap(
                      alignment: WrapAlignment.spaceBetween,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      spacing: 8,
                      runSpacing: 4,
                      children: [
                        Text(
                          'Output',
                          style: theme.textTheme.titleSmall?.copyWith(
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Text('Sort keys'),
                            Switch.adaptive(
                              value: _sortKeys,
                              onChanged: (value) {
                                setState(() => _sortKeys = value);
                                _apply();
                              },
                            ),
                            DropdownButton<int>(
                              value: _indent,
                              onChanged: (value) {
                                if (value == null) return;
                                setState(() => _indent = value);
                                _apply();
                              },
                              items: const [
                                DropdownMenuItem(
                                  value: 2,
                                  child: Text('2 spaces'),
                                ),
                                DropdownMenuItem(
                                  value: 4,
                                  child: Text('4 spaces'),
                                ),
                                DropdownMenuItem(
                                  value: 8,
                                  child: Text('8 spaces'),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ],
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
                        hint: 'Formatted JSON will appear here',
                        minLines: 5,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          ToolStatusBar(info: statusInfo),
        ],
      ),
    );
  }
}
