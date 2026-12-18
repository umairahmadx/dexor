import 'dart:convert';

import 'package:flutter/material.dart';

import '../../../core/widgets/shared_widgets.dart';

class HexConverterScreen extends StatefulWidget {
  const HexConverterScreen({super.key});

  @override
  State<HexConverterScreen> createState() => _HexConverterScreenState();
}

class _HexConverterScreenState extends State<HexConverterScreen> {
  String _input = '';
  String _output = '';
  String _error = '';
  bool _toHex = true;
  bool _uppercase = false;

  void _convert() {
    if (_input.isEmpty) {
      setState(() {
        _output = '';
        _error = '';
      });
      return;
    }
    try {
      if (_toHex) {
        final bytes = utf8.encode(_input);
        final hex = bytes
            .map((b) => b.toRadixString(16).padLeft(2, '0'))
            .join(' ');
        setState(() {
          _output = _uppercase ? hex.toUpperCase() : hex;
          _error = '';
        });
      } else {
        final cleaned = _input
            .replaceAll(RegExp(r'0[xX]'), '')
            .replaceAll(RegExp(r'[\s,:\-]'), '');
        if (cleaned.isEmpty) {
          setState(() {
            _output = '';
            _error = '';
          });
          return;
        }
        if (!RegExp(r'^[0-9a-fA-F]+$').hasMatch(cleaned)) {
          throw const FormatException('Hex input contains non-hex characters.');
        }
        if (cleaned.length.isOdd) {
          throw const FormatException(
            'Hex input must have an even number of digits.',
          );
        }
        final bytes = <int>[];
        for (var i = 0; i < cleaned.length; i += 2) {
          bytes.add(int.parse(cleaned.substring(i, i + 2), radix: 16));
        }
        setState(() {
          _output = utf8.decode(bytes);
          _error = '';
        });
      }
    } on FormatException catch (e) {
      setState(() {
        _output = '';
        _error = e.message;
      });
    } catch (e) {
      setState(() {
        _output = '';
        _error = 'Could not decode bytes as UTF-8 text.';
      });
    }
  }

  void _toggleMode() {
    setState(() {
      _toHex = !_toHex;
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
        title: const Text('Hex Converter'),
        actions: [
          if (_toHex)
            IconButton(
              tooltip: _uppercase ? 'Use lowercase hex' : 'Use uppercase hex',
              icon: const Icon(Icons.text_format),
              onPressed: () {
                setState(() => _uppercase = !_uppercase);
                _convert();
              },
            ),
          IconButton(
            tooltip: _toHex ? 'Switch to hex → text' : 'Switch to text → hex',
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
                  hint: _toHex ? 'Text...' : 'Hex...',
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
                        hint: _toHex ? 'Hex output' : 'Text output',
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
              '${utf8.encode(_input).length} input bytes',
              '${_output.length} output chars',
              _toHex ? 'Text → Hex' : 'Hex → Text',
            ],
          ),
        ],
      ),
    );
  }
}
