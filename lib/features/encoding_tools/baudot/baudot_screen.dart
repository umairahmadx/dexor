import 'package:flutter/material.dart';

const _baudotLetters = <String?>[
  null, // 00000 NUL
  'E',
  '\n',
  'A',
  ' ',
  'S',
  'I',
  'U',
  null,
  'D',
  'R',
  'J',
  'N',
  'F',
  'C',
  'K',
  'T',
  'Z',
  'L',
  'W',
  'H',
  'Y',
  'P',
  'Q',
  'O',
  'B',
  'G',
  null, // 11011 FIGS
  'M',
  'X',
  'V',
  null, // 11111 LTRS
];

const _baudotFigures = <String?>[
  null, // 00000 NUL
  '3',
  '\n',
  '-',
  ' ',
  "'",
  '8',
  '7',
  null,
  r'$',
  '4',
  null,
  ',',
  '!',
  ':',
  '(',
  '5',
  '"',
  ')',
  '2',
  '#',
  '6',
  '0',
  '1',
  '9',
  '?',
  '&',
  null, // 11011 FIGS
  '.',
  '/',
  ';',
  null, // 11111 LTRS
];

String _bits(int code) => code.toRadixString(2).padLeft(5, '0');

int _letterCode(String char) {
  for (var i = 0; i < _baudotLetters.length; i++) {
    if (_baudotLetters[i] == char) return i;
  }
  return -1;
}

int _figureCode(String char) {
  for (var i = 0; i < _baudotFigures.length; i++) {
    if (_baudotFigures[i] == char) return i;
  }
  return -1;
}

/// Encodes text into ITA2 Baudot 5-bit binary groups separated by spaces.
/// Inserts FIGS (11011) and LTRS (11111) shifts when switching character sets.
String encodeBaudotText(String input) {
  if (input.length > 200000) {
    throw ArgumentError('Baudot input must be at most 200000 characters.');
  }
  if (input.isEmpty) return '';
  final normalized = input.replaceAll('\r\n', '\n').replaceAll('\r', '\n');
  final groups = <String>[];
  var figures = false;
  for (final rune in normalized.runes) {
    final char = String.fromCharCode(rune);
    if (char == '\n' || char == ' ') {
      final code = char == '\n' ? _letterCode('\n') : _letterCode(' ');
      groups.add(_bits(code));
      continue;
    }
    final upper = char.toUpperCase();
    final letterCode = _letterCode(upper);
    final figureCode = _figureCode(char);
    if (letterCode >= 0 && (upper == char || figureCode < 0)) {
      if (figures) {
        groups.add(_bits(31));
        figures = false;
      }
      groups.add(_bits(letterCode));
      continue;
    }
    if (figureCode >= 0) {
      if (!figures) {
        groups.add(_bits(27));
        figures = true;
      }
      groups.add(_bits(figureCode));
      continue;
    }
    throw FormatException('Unsupported Baudot character "$char".');
  }
  return groups.join(' ');
}

/// Decodes ITA2 Baudot 5-bit binary groups back into text.
String decodeBaudotText(String input) {
  if (input.length > 500000) {
    throw ArgumentError(
      'Baudot binary input must be at most 500000 characters.',
    );
  }
  final cleaned = input.replaceAll(RegExp(r'\s+'), '');
  if (cleaned.isEmpty) return '';
  if (!RegExp(r'^[01]+$').hasMatch(cleaned)) {
    throw const FormatException(
      'Input must contain only 0, 1, and whitespace.',
    );
  }
  if (cleaned.length % 5 != 0) {
    throw const FormatException(
      'Binary input length must be a multiple of 5 bits.',
    );
  }
  final buffer = StringBuffer();
  var figures = false;
  for (var i = 0; i < cleaned.length; i += 5) {
    final code = int.parse(cleaned.substring(i, i + 5), radix: 2);
    if (code == 27) {
      figures = true;
      continue;
    }
    if (code == 31) {
      figures = false;
      continue;
    }
    final char = figures ? _baudotFigures[code] : _baudotLetters[code];
    if (char != null) buffer.write(char);
  }
  return buffer.toString();
}

class BaudotScreen extends StatefulWidget {
  const BaudotScreen({super.key});

  @override
  State<BaudotScreen> createState() => _BaudotScreenState();
}

class _BaudotScreenState extends State<BaudotScreen> {
  final _controller = TextEditingController(text: 'HELLO 2026');
  bool _encode = true;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _setMode(bool encode) {
    setState(() {
      _encode = encode;
      _controller.text = encode
          ? 'HELLO 2026'
          : '10100 00001 10010 10010 11000 00100 11011 10011 10110 10011 10101';
    });
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final text = _controller.text;
    String? output;
    String? error;
    if (text.isEmpty) {
      output = '';
    } else {
      try {
        output = _encode ? encodeBaudotText(text) : decodeBaudotText(text);
      } on FormatException catch (caught) {
        error = caught.message;
      } on ArgumentError catch (caught) {
        error = '${caught.message}';
      }
    }
    return Scaffold(
      appBar: AppBar(title: const Text('Baudot Codec')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text(
            'Encode text to ITA2 Baudot 5-bit binary groups or decode binary '
            'groups back to text using letters and figures shifts.',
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
          TextField(
            controller: _controller,
            maxLines: 4,
            onChanged: (_) => setState(() {}),
            decoration: InputDecoration(
              labelText: _encode ? 'Text input' : 'Binary input',
              helperText: _encode
                  ? 'Letters A–Z, digits, common punctuation, space, newline.'
                  : '5-bit groups separated by spaces, e.g. 10100 00001',
              border: const OutlineInputBorder(),
            ),
          ),
          const SizedBox(height: 16),
          if (error != null)
            Text(
              error,
              style: theme.textTheme.bodySmall?.copyWith(
                color: theme.colorScheme.error,
              ),
            ),
          if (output != null && error == null)
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text(
                      _encode ? 'Baudot binary' : 'Decoded text',
                      style: theme.textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 8),
                    SelectableText(output),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }
}
