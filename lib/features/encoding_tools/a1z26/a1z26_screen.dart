import 'package:flutter/material.dart';

import '../../../core/widgets/shared_widgets.dart';

const String _a1z26Separators = ' \t\r\n,-/|.;:';

/// Encodes A–Z letters as numbers 1–26, ignoring other characters.
String encodeA1Z26(String input, {String separator = ' '}) {
  final numbers = <String>[];
  for (final rune in input.runes) {
    final upper = String.fromCharCode(rune).toUpperCase().codeUnitAt(0);
    if (upper >= 65 && upper <= 90) {
      numbers.add('${upper - 64}');
    }
  }
  return numbers.join(separator);
}

/// Decodes numbers 1–26 into uppercase letters.
String decodeA1Z26(String input) {
  final output = StringBuffer();
  final token = StringBuffer();
  void finishToken() {
    if (token.isEmpty) return;
    final value = int.tryParse(token.toString());
    if (value == null || value < 1 || value > 26) {
      throw const FormatException('A1Z26 numbers must be between 1 and 26.');
    }
    output.write(String.fromCharCode(64 + value));
    token.clear();
  }

  for (final rune in input.runes) {
    final char = String.fromCharCode(rune);
    if (rune >= 48 && rune <= 57) {
      token.write(char);
    } else if (_a1z26Separators.contains(char)) {
      finishToken();
    } else {
      throw const FormatException(
        'A1Z26 input must contain only numbers and separators.',
      );
    }
  }
  finishToken();
  return output.toString();
}

class A1Z26Screen extends StatefulWidget {
  const A1Z26Screen({super.key});

  @override
  State<A1Z26Screen> createState() => _A1Z26ScreenState();
}

class _A1Z26ScreenState extends State<A1Z26Screen> {
  final _inputController = TextEditingController();
  bool _encode = true;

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
    if (input.isNotEmpty) {
      try {
        output = _encode ? encodeA1Z26(input) : decodeA1Z26(input);
      } on FormatException catch (exception) {
        error = exception.message;
      }
    }
    return Scaffold(
      appBar: AppBar(title: const Text('A1Z26 Converter')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text(
            'Convert letters A–Z to their alphabet positions (1–26) and decode '
            'numbers back to uppercase letters.',
            style: theme.textTheme.bodyMedium,
          ),
          const SizedBox(height: 16),
          DropdownButtonFormField<bool>(
            isExpanded: true,
            initialValue: _encode,
            decoration: const InputDecoration(
              labelText: 'Mode',
              border: OutlineInputBorder(),
            ),
            items: const [
              DropdownMenuItem(value: true, child: Text('Letters → Numbers')),
              DropdownMenuItem(value: false, child: Text('Numbers → Letters')),
            ],
            onChanged: (value) => setState(() => _encode = value ?? true),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _inputController,
            minLines: 4,
            maxLines: 8,
            onChanged: (_) => setState(() {}),
            style: const TextStyle(fontFamily: 'monospace'),
            decoration: InputDecoration(
              labelText: 'Text input',
              hintText: _encode
                  ? 'Type letters to convert…'
                  : 'Paste numbers separated by spaces, e.g. 8 5 12 12 15',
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
                          'Result',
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
                    minLines: 3,
                    maxLines: 8,
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),
          ToolStatusBar(
            info: [
              error.isNotEmpty
                  ? 'Invalid input'
                  : '${_encode ? 'Encoded' : 'Decoded'} · ${output.length} chars',
            ],
          ),
        ],
      ),
    );
  }
}
