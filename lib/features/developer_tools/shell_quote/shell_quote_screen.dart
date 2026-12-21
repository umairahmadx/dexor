import 'dart:convert';

import 'package:flutter/material.dart';

import '../../../core/widgets/shared_widgets.dart';

final RegExp _safeShellToken = RegExp(r'^[A-Za-z0-9_@%+=:,./-]+$');

/// Escapes a single argument for POSIX shells using single quotes.
String shellQuote(String value) {
  if (value.isEmpty) return "''";
  if (_safeShellToken.hasMatch(value)) return value;
  return "'${value.replaceAll("'", "'\\''")}'";
}

/// Joins arguments into a single POSIX shell command string.
String shellJoin(List<String> arguments) => arguments.map(shellQuote).join(' ');

/// Splits shell-like text into words, handling single/double quotes and
/// backslash escapes without variable expansion or shell operators.
List<String> shellSplit(String input) {
  final tokens = <String>[];
  final buffer = StringBuffer();
  var inToken = false;
  var index = 0;
  while (index < input.length) {
    final char = input[index];
    if (char == ' ' || char == '\t' || char == '\n' || char == '\r') {
      if (inToken) {
        tokens.add(buffer.toString());
        buffer.clear();
        inToken = false;
      }
      index++;
      continue;
    }
    if (char == "'") {
      inToken = true;
      index++;
      final close = input.indexOf("'", index);
      if (close < 0) {
        throw const FormatException('Unterminated single quote.');
      }
      buffer.write(input.substring(index, close));
      index = close + 1;
      continue;
    }
    if (char == '"') {
      inToken = true;
      index++;
      var closed = false;
      while (index < input.length) {
        final current = input[index];
        if (current == '"') {
          closed = true;
          index++;
          break;
        }
        if (current == '\\') {
          if (index + 1 >= input.length) {
            throw const FormatException('Trailing backslash.');
          }
          final next = input[index + 1];
          if (next == '"' ||
              next == '\\' ||
              next == r'$' ||
              next == '`' ||
              next == '\n') {
            if (next != '\n') buffer.write(next);
            index += 2;
          } else {
            buffer.write('\\');
            index++;
          }
        } else {
          buffer.write(current);
          index++;
        }
      }
      if (!closed) {
        throw const FormatException('Unterminated double quote.');
      }
      continue;
    }
    if (char == '\\') {
      if (index + 1 >= input.length) {
        throw const FormatException('Trailing backslash.');
      }
      final next = input[index + 1];
      if (next == '\n') {
        index += 2;
      } else {
        inToken = true;
        buffer.write(next);
        index += 2;
      }
      continue;
    }
    inToken = true;
    buffer.write(char);
    index++;
  }
  if (inToken) tokens.add(buffer.toString());
  return tokens;
}

/// Splits shell-like input and returns indented JSON for display.
String formatShellSplit(String input) {
  const encoder = JsonEncoder.withIndent('  ');
  return encoder.convert(shellSplit(input));
}

class ShellQuoteScreen extends StatefulWidget {
  const ShellQuoteScreen({super.key});

  @override
  State<ShellQuoteScreen> createState() => _ShellQuoteScreenState();
}

class _ShellQuoteScreenState extends State<ShellQuoteScreen> {
  final _inputController = TextEditingController();
  bool _quoteMode = true;

  @override
  void dispose() {
    _inputController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final input = _inputController.text;
    var output = '';
    var error = '';
    var tokenCount = 0;
    if (input.isNotEmpty) {
      try {
        if (_quoteMode) {
          output = shellQuote(input);
        } else {
          final tokens = shellSplit(input);
          tokenCount = tokens.length;
          output = const JsonEncoder.withIndent('  ').convert(tokens);
        }
      } on FormatException catch (exception) {
        error = exception.message;
      }
    }
    return Scaffold(
      appBar: AppBar(title: const Text('Shell Quote Converter')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text(
            'Escape a value into a safe POSIX shell argument, or split a '
            'command line into tokens with quote and backslash handling.',
            style: theme.textTheme.bodyMedium,
          ),
          const SizedBox(height: 16),
          DropdownButtonFormField<bool>(
            isExpanded: true,
            initialValue: _quoteMode,
            decoration: const InputDecoration(
              labelText: 'Mode',
              border: OutlineInputBorder(),
            ),
            items: const [
              DropdownMenuItem(value: true, child: Text('Quote argument')),
              DropdownMenuItem(value: false, child: Text('Split shell words')),
            ],
            onChanged: (value) => setState(() => _quoteMode = value ?? true),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _inputController,
            minLines: 4,
            maxLines: 8,
            onChanged: (_) => setState(() {}),
            style: const TextStyle(fontFamily: 'monospace'),
            decoration: InputDecoration(
              labelText: 'Input',
              hintText: _quoteMode
                  ? 'it\'s a "test"'
                  : 'echo "hello world" \'quoted arg\'',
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
                          'Output',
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
                    minLines: 4,
                    maxLines: 10,
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),
          ToolStatusBar(
            info: [
              error.isNotEmpty
                  ? 'Invalid shell input'
                  : input.isEmpty
                  ? 'Enter a value or command line'
                  : _quoteMode
                  ? 'Quoted POSIX shell argument'
                  : '$tokenCount token(s) parsed',
            ],
          ),
        ],
      ),
    );
  }
}
