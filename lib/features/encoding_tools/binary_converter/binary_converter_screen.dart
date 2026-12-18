import 'dart:convert';

import 'package:flutter/material.dart';

import '../../../core/widgets/shared_widgets.dart';

class BinaryConverterScreen extends StatefulWidget {
  const BinaryConverterScreen({super.key});

  @override
  State<BinaryConverterScreen> createState() => _BinaryConverterScreenState();
}

class _BinaryConverterScreenState extends State<BinaryConverterScreen> {
  String _input = '';
  String _output = '';
  String _error = '';
  bool _toBinary = true;

  void _convert() {
    if (_input.isEmpty) {
      setState(() {
        _output = '';
        _error = '';
      });
      return;
    }
    try {
      if (_toBinary) {
        final bytes = utf8.encode(_input);
        setState(() {
          _output = bytes
              .map((b) => b.toRadixString(2).padLeft(8, '0'))
              .join(' ');
          _error = '';
        });
      } else {
        final cleaned = _input
            .replaceAll(RegExp(r'0[bB]'), '')
            .replaceAll(RegExp(r'[\s,_]'), '');
        if (cleaned.isEmpty) {
          setState(() {
            _output = '';
            _error = '';
          });
          return;
        }
        if (!RegExp(r'^[01]+$').hasMatch(cleaned)) {
          throw const FormatException(
            'Binary input may only contain 0 and 1 digits.',
          );
        }
        if (cleaned.length % 8 != 0) {
          throw const FormatException(
            'Binary input must be a multiple of 8 bits (whole bytes).',
          );
        }
        final bytes = <int>[];
        for (var i = 0; i < cleaned.length; i += 8) {
          bytes.add(int.parse(cleaned.substring(i, i + 8), radix: 2));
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
      _toBinary = !_toBinary;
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
        title: const Text('Binary Converter'),
        actions: [
          IconButton(
            tooltip: _toBinary
                ? 'Switch to binary → text'
                : 'Switch to text → binary',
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
                  hint: _toBinary ? 'Text...' : 'Binary...',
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
                        hint: _toBinary ? 'Binary output' : 'Text output',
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
              _toBinary ? 'Text → Binary' : 'Binary → Text',
            ],
          ),
        ],
      ),
    );
  }
}
