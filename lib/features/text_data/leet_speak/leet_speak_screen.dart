import 'package:flutter/material.dart';

import '../../../core/widgets/shared_widgets.dart';

enum LeetSpeakLevel { light, heavy, extreme }

const _leetLight = <String, String>{
  'a': '4',
  'e': '3',
  'i': '1',
  'o': '0',
  's': '5',
  't': '7',
};

const _leetHeavy = <String, String>{
  ..._leetLight,
  'b': '8',
  'g': '9',
  'l': '1',
  'z': '2',
};

const _leetExtreme = <String, String>{
  'a': '@',
  'e': '3',
  'i': '!',
  'o': '0',
  's': r'$',
  't': '7',
  'b': '8',
  'g': '9',
  'l': '1',
  'z': '2',
  'c': '(',
};

const _leetDecode = <String, String>{
  '4': 'a',
  '@': 'a',
  '3': 'e',
  '1': 'l',
  '!': 'i',
  '0': 'o',
  '5': 's',
  r'$': 's',
  '7': 't',
  '8': 'b',
  '9': 'g',
  'l': 'l',
  '2': 'z',
  '(': 'c',
};

/// Translates text into leetspeak using the chosen substitution level.
String encodeLeetSpeak(
  String input, {
  LeetSpeakLevel level = LeetSpeakLevel.heavy,
}) {
  if (input.length > 200000) {
    throw ArgumentError('Leet input must be at most 200000 characters.');
  }
  final map = switch (level) {
    LeetSpeakLevel.light => _leetLight,
    LeetSpeakLevel.heavy => _leetHeavy,
    LeetSpeakLevel.extreme => _leetExtreme,
  };
  final output = StringBuffer();
  for (final rune in input.runes) {
    final char = String.fromCharCode(rune);
    final replacement = map[char.toLowerCase()];
    output.write(replacement ?? char);
  }
  return output.toString();
}

/// Decodes common leetspeak symbols back into readable text. Unmapped letters
/// are preserved as-is.
String decodeLeetSpeak(String input) {
  if (input.length > 200000) {
    throw ArgumentError('Leet input must be at most 200000 characters.');
  }
  final output = StringBuffer();
  for (final rune in input.runes) {
    final char = String.fromCharCode(rune);
    output.write(_leetDecode[char] ?? char);
  }
  return output.toString();
}

class LeetSpeakScreen extends StatefulWidget {
  const LeetSpeakScreen({super.key});

  @override
  State<LeetSpeakScreen> createState() => _LeetSpeakScreenState();
}

class _LeetSpeakScreenState extends State<LeetSpeakScreen> {
  final _inputController = TextEditingController(
    text: 'Hello World, leet speak!',
  );
  bool _encode = true;
  LeetSpeakLevel _level = LeetSpeakLevel.heavy;

  @override
  void dispose() {
    _inputController.dispose();
    super.dispose();
  }

  void _setMode(bool encode) {
    setState(() {
      _encode = encode;
      _inputController.text = encode
          ? 'Hello World, leet speak!'
          : 'H3110 W0rld, 1337 5p34k!';
    });
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    String? output;
    String? error;
    try {
      output = _encode
          ? encodeLeetSpeak(_inputController.text, level: _level)
          : decodeLeetSpeak(_inputController.text);
    } on ArgumentError catch (caught) {
      error = '${caught.message}';
      output = null;
    }
    return Scaffold(
      appBar: AppBar(title: const Text('Leet Speak Translator')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text(
            'Translate text into leetspeak with light, heavy, or extreme '
            'substitutions, or decode common leet symbols back to letters.',
            style: theme.textTheme.bodyMedium,
          ),
          const SizedBox(height: 16),
          SegmentedButton<bool>(
            segments: const [
              ButtonSegment(value: true, label: Text('Encode')),
              ButtonSegment(value: false, label: Text('Decode')),
            ],
            selected: {_encode},
            onSelectionChanged: (selection) => _setMode(selection.first),
          ),
          const SizedBox(height: 16),
          if (_encode) ...[
            DropdownButtonFormField<LeetSpeakLevel>(
              isExpanded: true,
              initialValue: _level,
              decoration: const InputDecoration(
                labelText: 'Intensity',
                border: OutlineInputBorder(),
              ),
              items: const [
                DropdownMenuItem(
                  value: LeetSpeakLevel.light,
                  child: Text('Light (aeiost)'),
                ),
                DropdownMenuItem(
                  value: LeetSpeakLevel.heavy,
                  child: Text('Heavy (aeiost + bglz)'),
                ),
                DropdownMenuItem(
                  value: LeetSpeakLevel.extreme,
                  child: Text('Extreme (full symbols)'),
                ),
              ],
              onChanged: (value) =>
                  setState(() => _level = value ?? LeetSpeakLevel.heavy),
            ),
            const SizedBox(height: 12),
          ],
          TextField(
            controller: _inputController,
            minLines: 4,
            maxLines: 10,
            onChanged: (_) => setState(() {}),
            style: const TextStyle(fontFamily: 'monospace'),
            decoration: InputDecoration(
              labelText: _encode ? 'Text input' : 'Leet input',
              alignLabelWithHint: true,
              border: const OutlineInputBorder(),
            ),
          ),
          if (error != null) ...[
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
                          _encode ? 'Leet output' : 'Decoded text',
                          style: theme.textTheme.titleSmall?.copyWith(
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                      CopyButton(text: output ?? ''),
                    ],
                  ),
                  const SizedBox(height: 8),
                  ThemedCodeEditor(
                    initialValue: output ?? '',
                    onChanged: (_) {},
                    readOnly: true,
                    minLines: 4,
                    maxLines: 10,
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
