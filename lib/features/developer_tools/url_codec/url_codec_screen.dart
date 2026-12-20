import 'package:flutter/material.dart';

import '../../../core/widgets/shared_widgets.dart';

enum UrlCodecMode { component, query, fullUri }

extension UrlCodecModeX on UrlCodecMode {
  String get label => switch (this) {
    UrlCodecMode.component => 'Component',
    UrlCodecMode.query => 'Query / form',
    UrlCodecMode.fullUri => 'Full URI',
  };
}

String urlEncodeText(
  String input, {
  UrlCodecMode mode = UrlCodecMode.component,
}) {
  return switch (mode) {
    UrlCodecMode.component => Uri.encodeComponent(input),
    UrlCodecMode.query => Uri.encodeQueryComponent(input),
    UrlCodecMode.fullUri => Uri.encodeFull(input),
  };
}

String urlDecodeText(
  String input, {
  UrlCodecMode mode = UrlCodecMode.component,
}) {
  try {
    return switch (mode) {
      UrlCodecMode.component => Uri.decodeComponent(input),
      UrlCodecMode.query => Uri.decodeQueryComponent(input),
      UrlCodecMode.fullUri => Uri.decodeFull(input),
    };
  } catch (error) {
    throw FormatException('Invalid percent-encoding in URL input: $error');
  }
}

class UrlCodecScreen extends StatefulWidget {
  const UrlCodecScreen({super.key});

  @override
  State<UrlCodecScreen> createState() => _UrlCodecScreenState();
}

class _UrlCodecScreenState extends State<UrlCodecScreen> {
  String _input = '';
  String _output = '';
  String _error = '';
  bool _isEncoding = true;
  UrlCodecMode _mode = UrlCodecMode.component;

  void _convert() {
    if (_input.isEmpty) {
      setState(() {
        _output = '';
        _error = '';
      });
      return;
    }
    try {
      final output = _isEncoding
          ? urlEncodeText(_input, mode: _mode)
          : urlDecodeText(_input, mode: _mode);
      setState(() {
        _output = output;
        _error = '';
      });
    } catch (error) {
      setState(() {
        _output = '';
        _error = error is FormatException ? error.message : 'Error: $error';
      });
    }
  }

  void _swap() {
    setState(() {
      _isEncoding = !_isEncoding;
      if (_output.isNotEmpty && _error.isEmpty) {
        final previous = _input;
        _input = _output;
        _output = previous;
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
        title: const Text('URL Encoder/Decoder'),
        actions: [
          IconButton(
            tooltip: _isEncoding ? 'Switch to decode' : 'Switch to encode',
            onPressed: _swap,
            icon: const Icon(Icons.swap_horiz),
          ),
          if (_output.isNotEmpty) CopyButton(text: _output, label: 'Copy'),
        ],
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(12, 10, 12, 0),
            child: Row(
              children: [
                Expanded(
                  child: DropdownButtonFormField<UrlCodecMode>(
                    initialValue: _mode,
                    isExpanded: true,
                    decoration: const InputDecoration(
                      labelText: 'Encoding mode',
                      border: OutlineInputBorder(),
                      isDense: true,
                    ),
                    items: [
                      for (final mode in UrlCodecMode.values)
                        DropdownMenuItem(value: mode, child: Text(mode.label)),
                    ],
                    onChanged: (value) {
                      setState(() => _mode = value ?? UrlCodecMode.component);
                      _convert();
                    },
                  ),
                ),
                const Spacer(),
                Text(
                  _isEncoding ? 'Encoding' : 'Decoding',
                  style: theme.textTheme.bodySmall,
                ),
              ],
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
                        _isEncoding ? 'Text input' : 'Encoded URL input',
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
                        hint: _isEncoding
                            ? 'https://example.com/search?q=hello world&lang=en'
                            : 'hello%20world',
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
                        _isEncoding ? 'Encoded output' : 'Decoded output',
                        style: theme.textTheme.titleSmall?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ),
                  if (_error.isNotEmpty)
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 12),
                      child: Align(
                        alignment: Alignment.centerLeft,
                        child: Text(
                          _error,
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: Colors.red,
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
                        hint: 'Converted URL text will appear here',
                        minLines: 5,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          ToolStatusBar(
            info: [
              _isEncoding ? 'Encode' : 'Decode',
              _mode.label,
              if (_error.isNotEmpty) 'Error',
              '${_input.length} chars',
            ],
          ),
        ],
      ),
    );
  }
}
