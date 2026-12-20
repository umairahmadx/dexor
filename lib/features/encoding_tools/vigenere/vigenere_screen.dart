import 'package:flutter/material.dart';

import '../../../core/widgets/shared_widgets.dart';

List<int> _keyShifts(String key) {
  final trimmed = key.trim();
  if (trimmed.isEmpty) {
    throw ArgumentError('Enter a keyword containing letters A-Z.');
  }
  final shifts = <int>[];
  for (final rune in trimmed.runes) {
    final upper = rune >= 97 && rune <= 122 ? rune - 32 : rune;
    if (upper < 65 || upper > 90) {
      throw ArgumentError('Keyword must contain only letters A-Z.');
    }
    shifts.add(upper - 65);
  }
  return shifts;
}

/// Applies the Vigenère cipher to ASCII letters, preserving case and symbols.
String vigenereTransform(String input, String key, {bool decrypt = false}) {
  final shifts = _keyShifts(key);
  final output = StringBuffer();
  var keyIndex = 0;
  for (final rune in input.runes) {
    final isUpper = rune >= 65 && rune <= 90;
    final isLower = rune >= 97 && rune <= 122;
    if (!isUpper && !isLower) {
      output.writeCharCode(rune);
      continue;
    }
    final base = isUpper ? 65 : 97;
    final shift = decrypt ? -shifts[keyIndex] : shifts[keyIndex];
    final shifted = (rune - base + shift) % 26;
    output.writeCharCode(base + (shifted < 0 ? shifted + 26 : shifted));
    keyIndex = (keyIndex + 1) % shifts.length;
  }
  return output.toString();
}

class VigenereScreen extends StatefulWidget {
  const VigenereScreen({super.key});

  @override
  State<VigenereScreen> createState() => _VigenereScreenState();
}

class _VigenereScreenState extends State<VigenereScreen> {
  final _keyController = TextEditingController(text: 'LEMON');
  String _input = '';
  String _output = '';
  String _error = '';
  bool _decrypt = false;

  @override
  void dispose() {
    _keyController.dispose();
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
    try {
      final output = vigenereTransform(
        _input,
        _keyController.text,
        decrypt: _decrypt,
      );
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
        title: const Text('Vigenère Cipher'),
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
                  width: 220,
                  child: TextField(
                    controller: _keyController,
                    onChanged: (_) => _convert(),
                    decoration: const InputDecoration(
                      labelText: 'Keyword',
                      hintText: 'LEMON',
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
                        hint: _decrypt ? 'LXFOPVEFRNHR' : 'ATTACKATDAWN',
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
