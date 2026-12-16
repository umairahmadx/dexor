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
    '!': '-.-.--',
  };

  static final Map<String, String> _reverse = {
    for (final e in _morse.entries) e.value: e.key,
  };

  void _convert() {
    try {
      if (_toMorse) {
        _output = _input
            .toUpperCase()
            .split(' ')
            .map((word) {
              return word.runes
                  .map((r) => _morse[String.fromCharCode(r)] ?? '')
                  .where((m) => m.isNotEmpty)
                  .join(' ');
            })
            .join(' / ');
      } else {
        _output = _input
            .trim()
            .split(' / ')
            .map((word) {
              return word
                  .trim()
                  .split(' ')
                  .map((m) {
                    final code = m.trim();
                    return code.isEmpty ? '' : (_reverse[code] ?? '');
                  })
                  .join('');
            })
            .join(' ');
      }
      setState(() {});
    } catch (e) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Error: $e')));
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Morse Code'),
        actions: [
          IconButton(
            icon: const Icon(Icons.swap_horiz),
            onPressed: () => setState(() => _toMorse = !_toMorse),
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
                    _input = value;
                    _convert();
                  },
                  hint: _toMorse ? 'Text...' : '.- / -...',
                  minLines: 5,
                ),
              ),
              right: Padding(
                padding: const EdgeInsets.all(12),
                child: ThemedCodeEditor(
                  initialValue: _output,
                  onChanged: (_) {},
                  readOnly: true,
                  hint: _toMorse ? 'Morse output' : 'Text output',
                  minLines: 5,
                ),
              ),
            ),
          ),
          ToolStatusBar(info: ['${_input.length} → ${_output.length}']),
        ],
      ),
    );
  }
}
