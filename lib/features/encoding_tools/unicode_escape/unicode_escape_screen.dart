import 'package:flutter/material.dart';

import '../../../core/widgets/shared_widgets.dart';

class UnicodeEscapeScreen extends StatefulWidget {
  const UnicodeEscapeScreen({super.key});

  @override
  State<UnicodeEscapeScreen> createState() => _UnicodeEscapeScreenState();
}

class _UnicodeEscapeScreenState extends State<UnicodeEscapeScreen> {
  String _input = '';
  String _output = '';
  bool _toEscape = true;

  void _convert() {
    try {
      if (_toEscape) {
        _output = _input.runes.map((r) {
          if (r > 0xFFFF) {
            return '\\u{${r.toRadixString(16).toUpperCase()}}';
          }
          return '\\u${r.toRadixString(16).toUpperCase().padLeft(4, '0')}';
        }).join();
      } else {
        final s = _input.replaceAll(RegExp(r'\s+'), '');
        final buffer = StringBuffer();
        var i = 0;
        while (i < s.length) {
          if (s[i] == '\\' && i + 1 < s.length && s[i + 1] == 'u') {
            i += 2;
            if (i < s.length && s[i] == '{') {
              final end = s.indexOf('}', i);
              if (end == -1) {
                throw const FormatException('Unterminated \\u{...} escape');
              }
              final hex = s.substring(i + 1, end);
              if (hex.isEmpty) {
                throw const FormatException('Empty \\u{...} escape');
              }
              buffer.writeCharCode(int.parse(hex, radix: 16));
              i = end + 1;
            } else {
              if (i + 4 > s.length) {
                throw const FormatException('Truncated \\uXXXX escape');
              }
              final hex = s.substring(i, i + 4);
              buffer.writeCharCode(int.parse(hex, radix: 16));
              i += 4;
            }
          } else {
            buffer.write(s[i]);
            i += 1;
          }
        }
        _output = buffer.toString();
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
        title: const Text('Unicode Escape'),
        actions: [
          IconButton(
            icon: const Icon(Icons.swap_horiz),
            onPressed: () => setState(() => _toEscape = !_toEscape),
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
                  hint: _toEscape ? 'Text...' : r'\uXXXX...',
                  minLines: 5,
                ),
              ),
              right: Padding(
                padding: const EdgeInsets.all(12),
                child: ThemedCodeEditor(
                  initialValue: _output,
                  onChanged: (_) {},
                  readOnly: true,
                  hint: _toEscape ? r'\uXXXX output' : 'Text output',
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
