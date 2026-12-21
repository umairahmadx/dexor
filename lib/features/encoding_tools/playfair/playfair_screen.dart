import 'package:flutter/material.dart';

import '../../../core/widgets/shared_widgets.dart';

const _playfairAlphabet = 'ABCDEFGHIKLMNOPQRSTUVWXYZ';

List<String> buildPlayfairSquare(String key) {
  final square = <String>[];
  for (final character in key.toUpperCase().split('')) {
    if (character.codeUnitAt(0) < 65 || character.codeUnitAt(0) > 90) continue;
    final normalized = character == 'J' ? 'I' : character;
    if (!square.contains(normalized)) square.add(normalized);
  }
  for (final character in _playfairAlphabet.split('')) {
    if (!square.contains(character)) square.add(character);
  }
  return square;
}

List<String> _normalizedLetters(String text) {
  final letters = <String>[];
  for (final character in text.toUpperCase().split('')) {
    final code = character.codeUnitAt(0);
    if (code < 65 || code > 90) continue;
    letters.add(character == 'J' ? 'I' : character);
  }
  return letters;
}

List<String> _preparePlayfairPlaintext(String text) {
  final letters = _normalizedLetters(text);
  final prepared = <String>[];
  var index = 0;
  while (index < letters.length) {
    final current = letters[index];
    if (index + 1 < letters.length) {
      if (current == letters[index + 1]) {
        prepared.add(current);
        prepared.add('X');
        index++;
      } else {
        prepared.add(current);
        prepared.add(letters[index + 1]);
        index += 2;
      }
    } else {
      prepared.add(current);
      prepared.add('X');
      index++;
    }
  }
  return prepared;
}

String _transformPair(
  List<String> square,
  String first,
  String second, {
  required bool decrypt,
}) {
  final firstIndex = square.indexOf(first);
  final secondIndex = square.indexOf(second);
  if (firstIndex < 0 || secondIndex < 0) {
    throw const FormatException('Text contains unsupported characters.');
  }
  final firstRow = firstIndex ~/ 5;
  final firstCol = firstIndex % 5;
  final secondRow = secondIndex ~/ 5;
  final secondCol = secondIndex % 5;
  if (firstRow == secondRow) {
    final shift = decrypt ? -1 : 1;
    return square[firstRow * 5 + (firstCol + shift + 5) % 5] +
        square[secondRow * 5 + (secondCol + shift + 5) % 5];
  }
  if (firstCol == secondCol) {
    final shift = decrypt ? -1 : 1;
    return square[((firstRow + shift + 5) % 5) * 5 + firstCol] +
        square[((secondRow + shift + 5) % 5) * 5 + secondCol];
  }
  return square[firstRow * 5 + secondCol] + square[secondRow * 5 + firstCol];
}

/// Encrypts [text] with the Playfair cipher using [key].
/// Non-letter characters are ignored and J is merged with I.
String playfairEncrypt(String text, {String key = ''}) {
  final square = buildPlayfairSquare(key);
  final prepared = _preparePlayfairPlaintext(text);
  final buffer = StringBuffer();
  for (var index = 0; index < prepared.length; index += 2) {
    buffer.write(
      _transformPair(
        square,
        prepared[index],
        prepared[index + 1],
        decrypt: false,
      ),
    );
  }
  return buffer.toString();
}

/// Decrypts [ciphertext] with the Playfair cipher using [key].
String playfairDecrypt(String ciphertext, {String key = ''}) {
  final square = buildPlayfairSquare(key);
  final letters = _normalizedLetters(ciphertext);
  if (letters.length.isOdd) {
    throw const FormatException(
      'Ciphertext must contain an even number of letters.',
    );
  }
  final decrypted = <String>[];
  for (var index = 0; index < letters.length; index += 2) {
    final pair = _transformPair(
      square,
      letters[index],
      letters[index + 1],
      decrypt: true,
    );
    decrypted.add(pair[0]);
    decrypted.add(pair[1]);
  }
  if (decrypted.isNotEmpty && decrypted.last == 'X') {
    decrypted.removeLast();
  }
  var index = 1;
  while (index < decrypted.length - 1) {
    if (decrypted[index] == 'X' &&
        decrypted[index - 1] == decrypted[index + 1]) {
      decrypted.removeAt(index);
    } else {
      index++;
    }
  }
  return decrypted.join();
}

class PlayfairScreen extends StatefulWidget {
  const PlayfairScreen({super.key});

  @override
  State<PlayfairScreen> createState() => _PlayfairScreenState();
}

class _PlayfairScreenState extends State<PlayfairScreen> {
  final _keyController = TextEditingController(text: 'PLAYFAIR EXAMPLE');
  final _inputController = TextEditingController();
  bool _decrypt = false;
  String _output = '';
  String _error = '';

  @override
  void dispose() {
    _keyController.dispose();
    _inputController.dispose();
    super.dispose();
  }

  void _recompute() {
    final input = _inputController.text;
    if (input.trim().isEmpty) {
      _output = '';
      _error = '';
      return;
    }
    try {
      _output = _decrypt
          ? playfairDecrypt(input, key: _keyController.text)
          : playfairEncrypt(input, key: _keyController.text);
      _error = '';
    } on FormatException catch (error) {
      _output = '';
      _error = error.message;
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final square = buildPlayfairSquare(_keyController.text);
    return Scaffold(
      appBar: AppBar(
        title: const Text('Playfair Cipher'),
        actions: [
          if (_output.isNotEmpty) CopyButton(text: _output, label: 'Copy'),
        ],
      ),
      body: Column(
        children: [
          Expanded(
            child: ListView(
              padding: const EdgeInsets.all(16),
              children: [
                Text(
                  'Encrypt or decrypt uppercase Playfair digraph ciphertext '
                  'using a 5×5 key square. Non-letters are ignored and J is '
                  'treated as I.',
                  style: theme.textTheme.bodyMedium,
                ),
                const SizedBox(height: 16),
                TextField(
                  controller: _keyController,
                  onChanged: (_) => setState(_recompute),
                  decoration: const InputDecoration(
                    labelText: 'Key',
                    hintText: 'PLAYFAIR EXAMPLE',
                    border: OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: _inputController,
                  minLines: 4,
                  maxLines: 8,
                  style: const TextStyle(fontFamily: 'monospace'),
                  onChanged: (_) => setState(_recompute),
                  decoration: const InputDecoration(
                    labelText: 'Input',
                    hintText: 'Hide the gold in the tree stump',
                    alignLabelWithHint: true,
                    border: OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 12),
                SegmentedButton<bool>(
                  segments: const [
                    ButtonSegment(
                      value: false,
                      label: Text('Encrypt'),
                      icon: Icon(Icons.lock_outline),
                    ),
                    ButtonSegment(
                      value: true,
                      label: Text('Decrypt'),
                      icon: Icon(Icons.lock_open_outlined),
                    ),
                  ],
                  selected: {_decrypt},
                  onSelectionChanged: (selection) {
                    setState(() {
                      _decrypt = selection.first;
                      _recompute();
                    });
                  },
                ),
                if (_error.isNotEmpty) ...[
                  const SizedBox(height: 12),
                  Text(
                    _error,
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: Colors.red,
                    ),
                  ),
                ],
                const SizedBox(height: 16),
                Text(
                  'Output',
                  style: theme.textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 8),
                SizedBox(
                  height: 140,
                  child: ThemedCodeEditor(
                    initialValue: _output,
                    onChanged: (_) {},
                    readOnly: true,
                    hint: 'Cipher output will appear here',
                    minLines: 4,
                  ),
                ),
                const SizedBox(height: 12),
                Text(
                  'Key square: ${square.join(' ')}',
                  style: theme.textTheme.bodySmall?.copyWith(
                    fontFamily: 'monospace',
                  ),
                ),
              ],
            ),
          ),
          ToolStatusBar(
            info: [
              _decrypt ? 'Decrypt' : 'Encrypt',
              '${_keyController.text.length} key chars',
              '${_inputController.text.length} input chars',
            ],
          ),
        ],
      ),
    );
  }
}
