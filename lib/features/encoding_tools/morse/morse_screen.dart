import 'package:flutter/material.dart';

import '../../../core/widgets/shared_widgets.dart';

class MorseScreen extends StatefulWidget {
  const MorseScreen({super.key});

  @override
  State<MorseScreen> createState() => _MorseScreenState();
}

class _MorseScreenState extends State<MorseScreen> {
  String _input = '';
  String _output = '';
  String _warning = '';
  bool _toMorse = true;

  static const Map<String, String> _morse = {
    'A': '.-',
    'B': '-...',
    'C': '-.-.',
    'D': '-..',
    'E': '.',
    'F': '..-.',
    'G': '--.',
    'H': '....',
    'I': '..',
    'J': '.---',
    'K': '-.-',
    'L': '.-..',
    'M': '--',
    'N': '-.',
    'O': '---',
    'P': '.--.',
    'Q': '--.-',
    'R': '.-.',
    'S': '...',
    'T': '-',
    'U': '..-',
    'V': '...-',
    'W': '.--',
    'X': '-..-',
    'Y': '-.--',
    'Z': '--..',
    '0': '-----',
    '1': '.----',
    '2': '..---',
    '3': '...--',
    '4': '....-',
    '5': '.....',
    '6': '-....',
    '7': '--...',
    '8': '---..',
    '9': '----.',
    '.': '.-.-.-',
    ',': '--..--',
    '?': '..--..',
    "'": '.----.',
    '!': '-.-.--',
    '/': '-..-.',
    '(': '-.--.',
    ')': '-.--.-',
    '&': '.-...',
    ':': '---...',
    ';': '-.-.-.',
    '=': '-...-',
    '+': '.-.-.',
    '-': '-....-',
    '_': '..--.-',
    '"': '.-..-.',
    '\$': '...-..-',
    '@': '.--.-.',
  };

  static final Map<String, String> _reverse = {
    for (final e in _morse.entries) e.value: e.key,
  };

  void _convert() {
    if (_input.trim().isEmpty) {
      setState(() {
        _output = '';
        _warning = '';
      });
      return;
    }
    if (_toMorse) {
      final normalized = _input.toUpperCase().replaceAll(RegExp(r'\s+'), ' ');
      final words = normalized
          .trim()
          .split(' ')
          .where((word) => word.isNotEmpty);
      final unsupported = <String>{};
      final encodedWords = <String>[];
      for (final word in words) {
        final codes = <String>[];
        for (final rune in word.runes) {
          final char = String.fromCharCode(rune);
          final code = _morse[char];
          if (code == null) {
            unsupported.add(char);
          } else {
            codes.add(code);
          }
        }
        if (codes.isNotEmpty) encodedWords.add(codes.join(' '));
      }
      setState(() {
        _output = encodedWords.join(' / ');
        _warning = unsupported.isEmpty
            ? ''
            : 'Unsupported characters skipped: ${unsupported.join(' ')}';
      });
    } else {
      final unknown = <String>{};
      final normalized = _input.replaceAll(RegExp(r'[\r\n]+'), ' / ');
      final words = normalized.split(RegExp(r'\s*[/|]\s*'));
      final decodedWords = <String>[];
      for (final word in words) {
        final tokens = word.trim().split(RegExp(r'\s+'));
        final chars = <String>[];
        for (final token in tokens) {
          if (token.isEmpty) continue;
          final char = _reverse[token];
          if (char == null) {
            unknown.add(token);
            chars.add('?');
          } else {
            chars.add(char);
          }
        }
        if (chars.isNotEmpty) decodedWords.add(chars.join());
      }
      setState(() {
        _output = decodedWords.join(' ');
        _warning = unknown.isEmpty
            ? ''
            : 'Unknown Morse codes replaced with ?: ${unknown.join(' ')}';
      });
    }
  }

  void _toggleMode() {
    setState(() {
      _toMorse = !_toMorse;
      if (_output.isNotEmpty) {
        final previousInput = _input;
        _input = _output;
        _output = previousInput;
      } else {
        _output = '';
      }
      _warning = '';
    });
    _convert();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(
        title: const Text('Morse Code'),
        actions: [
          IconButton(
            tooltip: _toMorse ? 'Switch to decode' : 'Switch to encode',
            icon: const Icon(Icons.swap_horiz),
            onPressed: _toggleMode,
          ),
          CopyButton(text: _output, label: 'Copy'),
        ],
      ),
      body: Column(
        children: [
          Expanded(
            child: SplitPane(
              left: Padding(
                padding: const EdgeInsets.all(12),
                child: ThemedCodeEditor(
                  initialValue: _input,
                  onChanged: (value) {
                    setState(() => _input = value);
                    _convert();
                  },
                  hint: _toMorse ? 'Text...' : '.- / -...',
                  minLines: 5,
                ),
              ),
              right: Padding(
                padding: const EdgeInsets.all(12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    if (_warning.isNotEmpty)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 8),
                        child: Text(
                          _warning,
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: Colors.orange,
                          ),
                        ),
                      ),
                    Expanded(
                      child: ThemedCodeEditor(
                        initialValue: _output,
                        onChanged: (_) {},
                        readOnly: true,
                        hint: _toMorse ? 'Morse output' : 'Text output',
                        minLines: 5,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
          ToolStatusBar(
            info: [
              '${_input.length} → ${_output.length} chars',
              _toMorse ? 'Text → Morse' : 'Morse → Text',
              if (_warning.isNotEmpty) _warning,
            ],
          ),
        ],
      ),
    );
  }
}
