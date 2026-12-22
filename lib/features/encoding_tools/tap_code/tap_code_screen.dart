import 'package:flutter/material.dart';

import '../../../core/widgets/shared_widgets.dart';

const _tapGrid = 'ABCDEFGHIJLMNOPQRSTUVWXYZ';

/// Encodes letters A-Z and word spaces using row/column tap coordinates.
String tapCodeEncode(String input) {
  final normalized = input.trim().toUpperCase();
  if (normalized.isEmpty) return '';
  final words = normalized.split(RegExp(r'\s+'));
  final encodedWords = <String>[];
  for (final word in words) {
    if (word.isEmpty) continue;
    final codes = <String>[];
    for (final char in word.split('')) {
      final mapped = char == 'K' ? 'C' : char;
      final index = _tapGrid.indexOf(mapped);
      if (index < 0) {
        throw FormatException(
          'Tap code supports letters A–Z and spaces only (unsupported "$char").',
        );
      }
      final row = index ~/ 5 + 1;
      final column = index % 5 + 1;
      codes.add('$row$column');
    }
    encodedWords.add(codes.join(' '));
  }
  return encodedWords.join(' / ');
}

/// Decodes tap-code coordinate pairs back into uppercase text.
String tapCodeDecode(String input) {
  final normalized = input.trim();
  if (normalized.isEmpty) return '';
  final words = normalized.split(RegExp(r'\s*[/|]\s*'));
  final decodedWords = <String>[];
  for (final word in words) {
    final digits = <int>[];
    for (final char in word.split('')) {
      if (char.trim().isEmpty || char == ',' || char == '-' || char == '.') {
        continue;
      }
      if (RegExp(r'[0-9]').hasMatch(char)) {
        final digit = int.parse(char);
        if (digit < 1 || digit > 5) {
          throw const FormatException(
            'Tap code digits must be between 1 and 5.',
          );
        }
        digits.add(digit);
      } else {
        throw FormatException('Invalid tap code character "$char".');
      }
    }
    if (digits.length.isOdd) {
      throw const FormatException(
        'Tap code must contain complete coordinate pairs.',
      );
    }
    if (digits.isEmpty) continue;
    final letters = <String>[];
    for (var index = 0; index < digits.length; index += 2) {
      final row = digits[index];
      final column = digits[index + 1];
      letters.add(_tapGrid[(row - 1) * 5 + (column - 1)]);
    }
    decodedWords.add(letters.join());
  }
  return decodedWords.join(' ');
}

class TapCodeScreen extends StatefulWidget {
  const TapCodeScreen({super.key});

  @override
  State<TapCodeScreen> createState() => _TapCodeScreenState();
}

class _TapCodeScreenState extends State<TapCodeScreen> {
  String _input = 'HELLO WORLD';
  String _mode = 'encode';

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    var output = '';
    var error = '';
    try {
      output = _mode == 'encode'
          ? tapCodeEncode(_input)
          : tapCodeDecode(_input);
    } on FormatException catch (exception) {
      error = exception.message;
    }
    return Scaffold(
      appBar: AppBar(title: const Text('Tap Code')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text(
            'Encode or decode tap code (Polybius knock code) using 1–5 row and '
            'column coordinates, with "/" separating words.',
            style: theme.textTheme.bodyMedium,
          ),
          const SizedBox(height: 16),
          DropdownButtonFormField<String>(
            isExpanded: true,
            initialValue: _mode,
            decoration: const InputDecoration(
              labelText: 'Mode',
              border: OutlineInputBorder(),
            ),
            items: const [
              DropdownMenuItem(value: 'encode', child: Text('Text → Tap Code')),
              DropdownMenuItem(value: 'decode', child: Text('Tap Code → Text')),
            ],
            onChanged: (value) => setState(() {
              _mode = value ?? 'encode';
              _input = _mode == 'encode' ? 'HELLO WORLD' : '23 15 31 31 34';
            }),
          ),
          const SizedBox(height: 16),
          Text('Input', style: theme.textTheme.labelLarge),
          const SizedBox(height: 6),
          ThemedCodeEditor(
            initialValue: _input,
            onChanged: (value) => setState(() => _input = value),
            minLines: 6,
            maxLines: 12,
            hint: _mode == 'encode'
                ? 'Enter letters and spaces…'
                : '23 15 / 52 34',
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
              _mode == 'encode' ? 'Encoded' : 'Decoded',
              '${_input.length} → ${output.length} chars',
            ],
          ),
        ],
      ),
    );
  }
}
