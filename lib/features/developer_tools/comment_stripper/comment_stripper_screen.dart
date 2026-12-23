import 'package:flutter/material.dart';

import '../../../core/widgets/shared_widgets.dart';

const commentStripperModes = <String>['c', 'hash', 'sql', 'html'];

bool _isLineBreak(String character) => character == '\n' || character == '\r';

/// Removes programming or markup comments from [input] for the selected syntax.
String stripComments(
  String input, {
  String mode = 'c',
  bool preserveLineBreaks = true,
}) {
  if (input.length > 500000) {
    throw ArgumentError('Input must be 500,000 characters or fewer.');
  }
  if (!commentStripperModes.contains(mode)) {
    throw ArgumentError('Syntax must be c, hash, sql, or html.');
  }
  final buffer = StringBuffer();
  var index = 0;
  bool startsWith(String token) => input.startsWith(token, index);
  while (index < input.length) {
    if (mode == 'html') {
      if (startsWith('<!--')) {
        index += 4;
        while (index < input.length && !startsWith('-->')) {
          if (preserveLineBreaks && _isLineBreak(input[index])) {
            buffer.write(input[index]);
          }
          index++;
        }
        if (index < input.length) index += 3;
        continue;
      }
      buffer.write(input[index]);
      index++;
      continue;
    }
    final character = input[index];
    if (character == "'" || character == '"') {
      final quote = character;
      buffer.write(character);
      index++;
      while (index < input.length) {
        final current = input[index];
        buffer.write(current);
        index++;
        if (mode == 'sql') {
          if (current == quote) {
            if (index < input.length && input[index] == quote) {
              buffer.write(input[index]);
              index++;
            } else {
              break;
            }
          }
        } else {
          if (current == '\\' && index < input.length) {
            buffer.write(input[index]);
            index++;
          } else if (current == quote) {
            break;
          }
        }
      }
      continue;
    }
    if (mode == 'c' && startsWith('//')) {
      index += 2;
      while (index < input.length && !_isLineBreak(input[index])) {
        index++;
      }
      continue;
    }
    if (mode == 'hash' && character == '#') {
      while (index < input.length && !_isLineBreak(input[index])) {
        index++;
      }
      continue;
    }
    if (mode == 'sql' && startsWith('--')) {
      index += 2;
      while (index < input.length && !_isLineBreak(input[index])) {
        index++;
      }
      continue;
    }
    if ((mode == 'c' || mode == 'sql') && startsWith('/*')) {
      index += 2;
      while (index < input.length && !startsWith('*/')) {
        if (preserveLineBreaks && _isLineBreak(input[index])) {
          buffer.write(input[index]);
        }
        index++;
      }
      if (index < input.length) index += 2;
      continue;
    }
    buffer.write(character);
    index++;
  }
  return buffer.toString();
}

class CommentStripperScreen extends StatefulWidget {
  const CommentStripperScreen({super.key});

  @override
  State<CommentStripperScreen> createState() => _CommentStripperScreenState();
}

class _CommentStripperScreenState extends State<CommentStripperScreen> {
  final _sourceController = TextEditingController(
    text:
        "// Circle area helper\n"
        "const label = 'http://example.com'; /* keep URLs */\n"
        "double area(double r) => 3.14159 * r * r; // approximation",
  );
  String _mode = 'c';
  bool _preserveLineBreaks = true;

  @override
  void dispose() {
    _sourceController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    var output = '';
    var error = '';
    try {
      output = stripComments(
        _sourceController.text,
        mode: _mode,
        preserveLineBreaks: _preserveLineBreaks,
      );
    } on ArgumentError catch (exception) {
      error = '${exception.message}';
    }
    final removed = _sourceController.text.length - output.length;
    final lineCount = output.isEmpty ? 0 : output.split('\n').length;
    return Scaffold(
      appBar: AppBar(title: const Text('Comment Stripper')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text(
            'Strip line and block comments from source text while preserving '
            'comment markers inside string literals.',
            style: theme.textTheme.bodyMedium,
          ),
          const SizedBox(height: 16),
          DropdownButtonFormField<String>(
            initialValue: _mode,
            decoration: const InputDecoration(
              labelText: 'Syntax',
              border: OutlineInputBorder(),
            ),
            items: const [
              DropdownMenuItem(
                value: 'c',
                child: Text('C-style (// and /* */)'),
              ),
              DropdownMenuItem(value: 'hash', child: Text('Hash (#)')),
              DropdownMenuItem(value: 'sql', child: Text('SQL (-- and /* */)')),
              DropdownMenuItem(value: 'html', child: Text('HTML (<!-- -->)')),
            ],
            onChanged: (value) => setState(() => _mode = value ?? 'c'),
          ),
          const SizedBox(height: 8),
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            title: const Text('Preserve line breaks'),
            subtitle: const Text('Keep newlines inside block comments.'),
            value: _preserveLineBreaks,
            onChanged: (value) => setState(() => _preserveLineBreaks = value),
          ),
          const SizedBox(height: 8),
          TextField(
            controller: _sourceController,
            minLines: 6,
            maxLines: 12,
            onChanged: (_) => setState(() {}),
            style: const TextStyle(fontFamily: 'monospace'),
            decoration: const InputDecoration(
              labelText: 'Source text',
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
                          'Stripped text',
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
                    minLines: 6,
                    maxLines: 16,
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),
          ToolStatusBar(
            info: [
              _mode == 'c'
                  ? 'C-style'
                  : _mode == 'hash'
                  ? 'Hash'
                  : _mode == 'sql'
                  ? 'SQL'
                  : 'HTML',
              '$removed char(s) removed',
              '$lineCount line(s)',
            ],
          ),
        ],
      ),
    );
  }
}
