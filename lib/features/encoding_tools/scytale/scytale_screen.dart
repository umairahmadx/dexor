import 'package:flutter/material.dart';

import '../../../core/widgets/shared_widgets.dart';

int _validateScytaleDiameter(int diameter) {
  if (diameter < 2 || diameter > 1000) {
    throw ArgumentError('Diameter must be between 2 and 1000 columns.');
  }
  return diameter;
}

/// Encrypts text by writing characters in rows of [diameter] and reading down
/// columns (classic Scytale transposition).
String scytaleEncrypt(String plaintext, int diameter) {
  _validateScytaleDiameter(diameter);
  final chars = plaintext.runes.toList();
  if (chars.isEmpty) return '';
  final rows = (chars.length + diameter - 1) ~/ diameter;
  final output = <int>[];
  for (var column = 0; column < diameter; column++) {
    for (var row = 0; row < rows; row++) {
      final index = row * diameter + column;
      if (index < chars.length) output.add(chars[index]);
    }
  }
  return String.fromCharCodes(output);
}

/// Decrypts text produced by [scytaleEncrypt] with the same [diameter].
String scytaleDecrypt(String ciphertext, int diameter) {
  _validateScytaleDiameter(diameter);
  final chars = ciphertext.runes.toList();
  if (chars.isEmpty) return '';
  final rows = (chars.length + diameter - 1) ~/ diameter;
  final fullRows = chars.length ~/ diameter;
  final remainder = chars.length % diameter;
  final columnLengths = [
    for (var column = 0; column < diameter; column++)
      remainder == 0
          ? fullRows
          : (column < remainder ? fullRows + 1 : fullRows),
  ];
  final columns = <List<int>>[];
  var offset = 0;
  for (final length in columnLengths) {
    columns.add(chars.sublist(offset, offset + length));
    offset += length;
  }
  final output = <int>[];
  for (var row = 0; row < rows; row++) {
    for (var column = 0; column < diameter; column++) {
      if (row < columns[column].length) output.add(columns[column][row]);
    }
  }
  return String.fromCharCodes(output);
}

class ScytaleCipherScreen extends StatefulWidget {
  const ScytaleCipherScreen({super.key});

  @override
  State<ScytaleCipherScreen> createState() => _ScytaleCipherScreenState();
}

class _ScytaleCipherScreenState extends State<ScytaleCipherScreen> {
  final _inputController = TextEditingController(text: 'HELLO WORLD');
  final _diameterController = TextEditingController(text: '4');
  String _mode = 'encrypt';

  @override
  void dispose() {
    _inputController.dispose();
    _diameterController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    var output = '';
    var error = '';
    try {
      final diameter = int.tryParse(_diameterController.text.trim());
      if (diameter == null) {
        throw const FormatException('Enter an integer diameter.');
      }
      output = _mode == 'encrypt'
          ? scytaleEncrypt(_inputController.text, diameter)
          : scytaleDecrypt(_inputController.text, diameter);
    } on FormatException catch (caught) {
      error = caught.message;
    } on ArgumentError catch (caught) {
      error = '${caught.message}';
    }
    return Scaffold(
      appBar: AppBar(title: const Text('Scytale Cipher')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text(
            'Encrypt or decrypt text with the Scytale columnar transposition '
            'cipher. Characters are written in rows of the chosen diameter '
            'and read down columns.',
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
            controller: _diameterController,
            onChanged: (_) => setState(() {}),
            keyboardType: TextInputType.number,
            style: const TextStyle(fontFamily: 'monospace'),
            decoration: const InputDecoration(
              labelText: 'Diameter (columns)',
              helperText: 'Number of columns, between 2 and 1000.',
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
                    maxLines: 12,
                    hint: 'Scytale cipher output will appear here',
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
