import 'package:flutter/material.dart';

import '../../../core/widgets/shared_widgets.dart';

List<int> _parseAutokeyKey(String key) {
  final indexes = <int>[];
  for (final code in key.toUpperCase().codeUnits) {
    if (code >= 65 && code <= 90) indexes.add(code - 65);
  }
  if (indexes.isEmpty) {
    throw ArgumentError('Autokey key must contain at least one letter A-Z.');
  }
  return indexes;
}

String _autokeyTransform(String input, String key, {required bool decrypt}) {
  final stream = <int>[..._parseAutokeyKey(key)];
  var streamPosition = 0;
  final output = StringBuffer();
  for (final rune in input.runes) {
    final isUpper = rune >= 65 && rune <= 90;
    final isLower = rune >= 97 && rune <= 122;
    if (!isUpper && !isLower) {
      output.writeCharCode(rune);
      continue;
    }
    final base = isUpper ? 65 : 97;
    final letter = rune - base;
    final keyLetter = stream[streamPosition++];
    final result = decrypt
        ? (letter - keyLetter + 26) % 26
        : (letter + keyLetter) % 26;
    stream.add(decrypt ? result : letter);
    output.writeCharCode(base + result);
  }
  return output.toString();
}

/// Encrypts text with a plaintext-autokey Vigenère cipher, preserving case and
/// non-letter characters.
String autokeyEncrypt(String plaintext, String key) =>
    _autokeyTransform(plaintext, key, decrypt: false);

/// Decrypts text encrypted by [autokeyEncrypt] with the same key.
String autokeyDecrypt(String ciphertext, String key) =>
    _autokeyTransform(ciphertext, key, decrypt: true);

class AutokeyCipherScreen extends StatefulWidget {
  const AutokeyCipherScreen({super.key});

  @override
  State<AutokeyCipherScreen> createState() => _AutokeyCipherScreenState();
}

class _AutokeyCipherScreenState extends State<AutokeyCipherScreen> {
  final _inputController = TextEditingController(text: 'ATTACKATDAWN');
  final _keyController = TextEditingController(text: 'QUEENLY');
  String _mode = 'encrypt';

  @override
  void dispose() {
    _inputController.dispose();
    _keyController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    var output = '';
    var error = '';
    try {
      output = _mode == 'encrypt'
          ? autokeyEncrypt(_inputController.text, _keyController.text)
          : autokeyDecrypt(_inputController.text, _keyController.text);
    } on ArgumentError catch (caught) {
      error = '${caught.message}';
    }
    return Scaffold(
      appBar: AppBar(title: const Text('Autokey Cipher')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text(
            'Encrypt or decrypt letters with the plaintext-autokey cipher: a '
            'keyword seeds the keystream, then each plaintext letter extends '
            'it. Case and punctuation are preserved.',
            style: theme.textTheme.bodyMedium,
          ),
          const SizedBox(height: 16),
          SegmentedButton<String>(
            segments: const [
              ButtonSegment(value: 'encrypt', label: Text('Encrypt')),
              ButtonSegment(value: 'decrypt', label: Text('Decrypt')),
            ],
            selected: {_mode},
            onSelectionChanged: (selection) =>
                setState(() => _mode = selection.first),
          ),
          const SizedBox(height: 16),
          TextField(
            controller: _inputController,
            minLines: 3,
            maxLines: 8,
            onChanged: (_) => setState(() {}),
            style: const TextStyle(fontFamily: 'monospace'),
            decoration: InputDecoration(
              labelText: _mode == 'encrypt' ? 'Plaintext' : 'Ciphertext',
              alignLabelWithHint: true,
              border: const OutlineInputBorder(),
            ),
          ),
          const SizedBox(height: 16),
          TextField(
            controller: _keyController,
            onChanged: (_) => setState(() {}),
            style: const TextStyle(fontFamily: 'monospace'),
            decoration: const InputDecoration(
              labelText: 'Autokey key',
              helperText: 'Keyword letters A-Z seed the autokey keystream.',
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
                          'Cipher output',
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
                    hint: 'Autokey cipher output will appear here',
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
