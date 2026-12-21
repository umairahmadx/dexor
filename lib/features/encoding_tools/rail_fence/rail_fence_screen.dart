import 'package:flutter/material.dart';

import '../../../core/widgets/shared_widgets.dart';

bool _isLetter(String character) {
  if (character.length != 1) return false;
  final code = character.codeUnitAt(0);
  return (code >= 65 && code <= 90) || (code >= 97 && code <= 122);
}

List<String> _splitRunes(String input) => [
  for (final rune in input.runes) String.fromCharCode(rune),
];

List<int> _railSequence(int length, int railCount) {
  final sequence = List<int>.filled(length, 0);
  var rail = 0;
  var direction = 1;
  for (var index = 0; index < length; index++) {
    sequence[index] = rail;
    if (railCount == 1) continue;
    if (rail == 0) {
      direction = 1;
    } else if (rail == railCount - 1) {
      direction = -1;
    }
    rail += direction;
  }
  return sequence;
}

void _validateRails(int rails) {
  if (rails < 2 || rails > 100) {
    throw ArgumentError('Rails must be between 2 and 100.');
  }
}

/// Encrypts ASCII letters in [input] with a rail fence transposition cipher.
/// Non-letter characters and their positions are preserved.
String railFenceEncrypt(String input, {required int rails}) {
  _validateRails(rails);
  final characters = _splitRunes(input);
  final letters = [
    for (final character in characters)
      if (_isLetter(character)) character,
  ];
  if (letters.isEmpty) return input;
  final railCount = rails < letters.length ? rails : letters.length;
  final sequence = _railSequence(letters.length, railCount);
  final rows = List.generate(railCount, (_) => StringBuffer());
  for (var index = 0; index < letters.length; index++) {
    rows[sequence[index]].write(letters[index]);
  }
  final cipherLetters = rows.map((row) => row.toString()).join();
  var cipherIndex = 0;
  for (var index = 0; index < characters.length; index++) {
    if (_isLetter(characters[index])) {
      characters[index] = cipherLetters[cipherIndex++];
    }
  }
  return characters.join();
}

/// Decrypts text produced by [railFenceEncrypt].
String railFenceDecrypt(String input, {required int rails}) {
  _validateRails(rails);
  final characters = _splitRunes(input);
  final letters = [
    for (final character in characters)
      if (_isLetter(character)) character,
  ];
  if (letters.isEmpty) return input;
  final railCount = rails < letters.length ? rails : letters.length;
  final sequence = _railSequence(letters.length, railCount);
  final counts = List<int>.filled(railCount, 0);
  for (final rail in sequence) {
    counts[rail]++;
  }
  final rows = <List<String>>[];
  var position = 0;
  for (var rail = 0; rail < railCount; rail++) {
    rows.add(letters.sublist(position, position + counts[rail]));
    position += counts[rail];
  }
  final railIndices = List<int>.filled(railCount, 0);
  final plainLetters = <String>[];
  for (final rail in sequence) {
    plainLetters.add(rows[rail][railIndices[rail]++]);
  }
  var letterIndex = 0;
  for (var index = 0; index < characters.length; index++) {
    if (_isLetter(characters[index])) {
      characters[index] = plainLetters[letterIndex++];
    }
  }
  return characters.join();
}

class RailFenceScreen extends StatefulWidget {
  const RailFenceScreen({super.key});

  @override
  State<RailFenceScreen> createState() => _RailFenceScreenState();
}

class _RailFenceScreenState extends State<RailFenceScreen> {
  final _railsController = TextEditingController(text: '3');
  String _input = '';
  String _output = '';
  String _error = '';
  bool _decrypt = false;

  @override
  void dispose() {
    _railsController.dispose();
    super.dispose();
  }

  void _convert() {
    if (_input.isEmpty) {
      setState(() {
        _output = '';
        _error = '';
      });
      return;
    }
    final rails = int.tryParse(_railsController.text.trim());
    if (rails == null || rails < 2 || rails > 100) {
      setState(() {
        _output = '';
        _error = 'Enter a number of rails between 2 and 100.';
      });
      return;
    }
    try {
      final output = _decrypt
          ? railFenceDecrypt(_input, rails: rails)
          : railFenceEncrypt(_input, rails: rails);
      setState(() {
        _output = output;
        _error = '';
      });
    } on ArgumentError catch (error) {
      setState(() {
        _output = '';
        _error = '${error.message}';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(
        title: const Text('Rail Fence Cipher'),
        actions: [
          if (_output.isNotEmpty) CopyButton(text: _output, label: 'Copy'),
        ],
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(12, 12, 12, 0),
            child: Wrap(
              spacing: 12,
              runSpacing: 8,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                SizedBox(
                  width: 150,
                  child: TextField(
                    controller: _railsController,
                    keyboardType: TextInputType.number,
                    onChanged: (_) => _convert(),
                    decoration: const InputDecoration(
                      labelText: 'Rails',
                      hintText: '3',
                      border: OutlineInputBorder(),
                      isDense: true,
                    ),
                  ),
                ),
                FilterChip(
                  label: const Text('Decrypt'),
                  selected: _decrypt,
                  onSelected: (value) {
                    setState(() => _decrypt = value);
                    _convert();
                  },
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
                        _decrypt ? 'Ciphertext' : 'Plaintext',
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
                        hint: _decrypt ? 'HOLEL WRDLO' : 'HELLO WORLD',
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
                        _decrypt ? 'Plaintext' : 'Ciphertext',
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
                        hint: _decrypt
                            ? 'Decoded plaintext will appear here'
                            : 'Encoded ciphertext will appear here',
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
              _decrypt ? 'Decrypt' : 'Encrypt',
              if (_error.isNotEmpty) 'Error',
              '${_input.length} chars',
            ],
          ),
        ],
      ),
    );
  }
}
