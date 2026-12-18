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
  String _error = '';
  bool _toEscape = true;
  bool _escapeAll = false;

  String _escape(String input) {
    final buffer = StringBuffer();
    for (final rune in input.runes) {
      if (rune == 0x5C) {
        buffer.write('\\\\');
      } else if (rune == 0x0A) {
        buffer.write('\\n');
      } else if (rune == 0x0D) {
        buffer.write('\\r');
      } else if (rune == 0x09) {
        buffer.write('\\t');
      } else if (_escapeAll || rune < 0x20 || rune > 0x7E) {
        if (rune > 0xFFFF) {
          buffer.write('\\u{${rune.toRadixString(16).toUpperCase()}}');
        } else {
          buffer.write(
            '\\u${rune.toRadixString(16).toUpperCase().padLeft(4, '0')}',
          );
        }
      } else {
        buffer.writeCharCode(rune);
      }
    }
    return buffer.toString();
  }

  String _unescape(String input) {
    final buffer = StringBuffer();
    var i = 0;
    while (i < input.length) {
      if (input[i] != '\\' || i + 1 >= input.length) {
        buffer.write(input[i]);
        i++;
        continue;
      }
      final next = input[i + 1];
      switch (next) {
        case 'n':
          buffer.write('\n');
          i += 2;
          break;
        case 'r':
          buffer.write('\r');
          i += 2;
          break;
        case 't':
          buffer.write('\t');
          i += 2;
          break;
        case '\\':
          buffer.write('\\');
          i += 2;
          break;
        case '"':
          buffer.write('"');
          i += 2;
          break;
        case "'":
          buffer.write("'");
          i += 2;
          break;
        case 'u':
          var cursor = i + 2;
          if (cursor < input.length && input[cursor] == '{') {
            final end = input.indexOf('}', cursor);
            if (end == -1) {
              throw const FormatException('Unterminated \\u{...} escape');
            }
            final hex = input.substring(cursor + 1, end);
            if (hex.isEmpty) {
              throw const FormatException('Empty \\u{...} escape');
            }
            final code = int.tryParse(hex, radix: 16);
            if (code == null || code < 0 || code > 0x10FFFF) {
              throw FormatException('Invalid code point: \\u{$hex}');
            }
            buffer.writeCharCode(code);
            i = end + 1;
          } else {
            if (cursor + 4 > input.length) {
              throw const FormatException('Truncated \\uXXXX escape');
            }
            final hex = input.substring(cursor, cursor + 4);
            final code = int.tryParse(hex, radix: 16);
            if (code == null) {
              throw FormatException('Invalid \\uXXXX escape: \\u$hex');
            }
            buffer.writeCharCode(code);
            i = cursor + 4;
          }
          break;
        case 'x':
          if (i + 4 > input.length) {
            throw const FormatException('Truncated \\xXX escape');
          }
          final hex = input.substring(i + 2, i + 4);
          final code = int.tryParse(hex, radix: 16);
          if (code == null) {
            throw FormatException('Invalid \\xXX escape: \\x$hex');
          }
          buffer.writeCharCode(code);
          i += 4;
          break;
        default:
          // Unknown escape: preserve the escaped character.
          buffer.write(next);
          i += 2;
          break;
      }
    }
    return buffer.toString();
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
      setState(() {
        _output = _toEscape ? _escape(_input) : _unescape(_input);
        _error = '';
      });
    } catch (e) {
      setState(() {
        _output = '';
        _error = 'Error: $e';
      });
    }
  }

  void _toggleMode() {
    setState(() {
      _toEscape = !_toEscape;
      if (_error.isEmpty && _output.isNotEmpty) {
        final previousInput = _input;
        _input = _output;
        _output = previousInput;
      } else {
        _output = '';
      }
      _error = '';
    });
    _convert();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(
        title: const Text('Unicode Escape'),
        actions: [
          IconButton(
            tooltip: _toEscape ? 'Switch to unescape' : 'Switch to escape',
            icon: const Icon(Icons.swap_horiz),
            onPressed: _toggleMode,
          ),
          CopyButton(text: _output, label: 'Copy'),
        ],
      ),
      body: Column(
        children: [
          if (_toEscape)
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
              child: Row(
                children: [
                  const Expanded(
                    child: Text('Escape every ASCII character as well'),
                  ),
                  Switch.adaptive(
                    value: _escapeAll,
                    onChanged: (value) {
                      setState(() => _escapeAll = value);
                      _convert();
                    },
                  ),
                ],
              ),
            ),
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
                  hint: _toEscape ? 'Text...' : r'\uXXXX...',
                  minLines: 5,
                ),
              ),
              right: Padding(
                padding: const EdgeInsets.all(12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    if (_error.isNotEmpty)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 8),
                        child: Text(
                          _error,
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: Colors.red,
                          ),
                        ),
                      ),
                    Expanded(
                      child: ThemedCodeEditor(
                        initialValue: _output,
                        onChanged: (_) {},
                        readOnly: true,
                        hint: _toEscape ? r'\uXXXX output' : 'Text output',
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
              '${_input.runes.length} code points in',
              '${_output.runes.length} code points out',
              _toEscape ? 'Text → escapes' : 'Escapes → text',
            ],
          ),
        ],
      ),
    );
  }
}
