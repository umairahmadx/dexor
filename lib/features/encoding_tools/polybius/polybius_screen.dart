import 'package:flutter/material.dart';

import '../../../core/widgets/shared_widgets.dart';

const String _polybiusSeparators = ' \t\r\n,-|/';

const List<String> polybiusSquare = [
  'ABCDE',
  'FGHIK',
  'LMNOP',
  'QRSTU',
  'VWXYZ',
];

/// Encodes letters as Polybius square row/column digit pairs (I/J merged).
String encodePolybius(String input, {String separator = ' '}) {
  final codes = <String>[];
  for (final rune in input.runes) {
    var letter = String.fromCharCode(rune).toUpperCase();
    if (letter == 'J') letter = 'I';
    final code = letter.codeUnitAt(0);
    if (code < 65 || code > 90) continue;
    for (var row = 0; row < 5; row++) {
      final col = polybiusSquare[row].indexOf(letter);
      if (col >= 0) {
        codes.add('${row + 1}${col + 1}');
        break;
      }
    }
  }
  return codes.join(separator);
}

/// Decodes Polybius row/column digit pairs back into uppercase letters.
String decodePolybius(String input) {
  final digits = <int>[];
  for (final rune in input.runes) {
    final char = String.fromCharCode(rune);
    final code = rune;
    if (code >= 48 && code <= 57) {
      digits.add(code - 48);
    } else if (_polybiusSeparators.contains(char)) {
      continue;
    } else {
      throw const FormatException(
        'Polybius input must contain only digits and separators.',
      );
    }
  }
  if (digits.isEmpty) return '';
  if (digits.length.isOdd) {
    throw const FormatException('Polybius input must contain digit pairs.');
  }
  final output = StringBuffer();
  for (var i = 0; i < digits.length; i += 2) {
    final row = digits[i];
    final col = digits[i + 1];
    if (row < 1 || row > 5 || col < 1 || col > 5) {
      throw const FormatException(
        'Polybius coordinates must be between 1 and 5.',
      );
    }
    output.write(polybiusSquare[row - 1][col - 1]);
  }
  return output.toString();
}

class PolybiusScreen extends StatefulWidget {
  const PolybiusScreen({super.key});

  @override
  State<PolybiusScreen> createState() => _PolybiusScreenState();
}

class _PolybiusScreenState extends State<PolybiusScreen> {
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
    if (input.trim().isNotEmpty) {
      try {
        output = _encode ? encodePolybius(input) : decodePolybius(input);
      } on FormatException catch (exception) {
        error = exception.message;
      }
    }
    return Scaffold(
      appBar: AppBar(title: const Text('Polybius Square Cipher')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text(
            'Encode letters into row/column coordinates (11–55) of the classic '
            '5×5 Polybius square, or decode coordinate pairs back to text. '
            'The letters I and J share one square cell.',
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
              DropdownMenuItem(value: true, child: Text('Encode')),
              DropdownMenuItem(value: false, child: Text('Decode')),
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
                  ? 'Type letters to encode…'
                  : 'Paste coordinate pairs, e.g. 23 15 31 31 34',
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
