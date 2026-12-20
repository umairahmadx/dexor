import 'package:flutter/material.dart';

import '../../../core/widgets/shared_widgets.dart';

const _natoAlphabet = <String, String>{
  'A': 'Alfa',
  'B': 'Bravo',
  'C': 'Charlie',
  'D': 'Delta',
  'E': 'Echo',
  'F': 'Foxtrot',
  'G': 'Golf',
  'H': 'Hotel',
  'I': 'India',
  'J': 'Juliett',
  'K': 'Kilo',
  'L': 'Lima',
  'M': 'Mike',
  'N': 'November',
  'O': 'Oscar',
  'P': 'Papa',
  'Q': 'Quebec',
  'R': 'Romeo',
  'S': 'Sierra',
  'T': 'Tango',
  'U': 'Uniform',
  'V': 'Victor',
  'W': 'Whiskey',
  'X': 'X-ray',
  'Y': 'Yankee',
  'Z': 'Zulu',
  '0': 'Zero',
  '1': 'One',
  '2': 'Two',
  '3': 'Three',
  '4': 'Four',
  '5': 'Five',
  '6': 'Six',
  '7': 'Seven',
  '8': 'Eight',
  '9': 'Nine',
};

/// Converts text into NATO phonetic alphabet words, one line per input line
/// and ` / ` between words.
String textToNatoPhonetic(String input) {
  if (input.isEmpty) return '';
  final lines = input.split(RegExp(r'\r\n|\r|\n'));
  final encodedLines = <String>[];
  for (final line in lines) {
    final words = line
        .trim()
        .split(RegExp(r'\s+'))
        .where((word) => word.isNotEmpty);
    final convertedWords = <String>[];
    for (final word in words) {
      final tokens = <String>[];
      for (final rune in word.toUpperCase().runes) {
        final token = _natoAlphabet[String.fromCharCode(rune)];
        if (token != null) tokens.add(token);
      }
      if (tokens.isNotEmpty) convertedWords.add(tokens.join(' '));
    }
    encodedLines.add(convertedWords.join(' / '));
  }
  return encodedLines.join('\n');
}

class NatoPhoneticScreen extends StatefulWidget {
  const NatoPhoneticScreen({super.key});

  @override
  State<NatoPhoneticScreen> createState() => _NatoPhoneticScreenState();
}

class _NatoPhoneticScreenState extends State<NatoPhoneticScreen> {
  String _input = '';
  String _output = '';

  void _convert() {
    setState(() => _output = textToNatoPhonetic(_input));
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(
        title: const Text('NATO Phonetic Converter'),
        actions: [
          if (_output.isNotEmpty) CopyButton(text: _output, label: 'Copy'),
        ],
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(12, 10, 12, 0),
            child: Align(
              alignment: Alignment.centerLeft,
              child: Text(
                'Letters and digits are converted to NATO phonetic words; '
                'words are separated by " / ".',
                style: theme.textTheme.bodySmall,
              ),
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
                        'Text input',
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
                        hint: 'Hello World 42',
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
                        'Phonetic output',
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
                        initialValue: _output,
                        onChanged: (_) {},
                        readOnly: true,
                        hint: 'Phonetic spelling will appear here',
                        minLines: 5,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          ToolStatusBar(
            info: ['NATO phonetic', '${_input.runes.length} chars'],
          ),
        ],
      ),
    );
  }
}
