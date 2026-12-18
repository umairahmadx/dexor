import 'dart:convert';
import 'dart:typed_data';

import 'package:file_picker/file_picker.dart';
import 'package:file_saver/file_saver.dart';
import 'package:flutter/material.dart';

import '../../../core/widgets/shared_widgets.dart';

class Base64Screen extends StatefulWidget {
  const Base64Screen({super.key});

  @override
  State<Base64Screen> createState() => _Base64ScreenState();
}

class _Base64ScreenState extends State<Base64Screen> {
  String _input = '';
  String _output = '';
  String _error = '';
  bool _isEncoding = true;
  bool _urlSafe = false;
  Uint8List? _fileBytes;
  String? _fileName;
  Uint8List? _outputBytes;
  bool _outputIsBinary = false;

  void _transform() {
    if (_isEncoding) {
      final bytes = _fileBytes ?? utf8.encode(_input);
      if (bytes.isEmpty && _input.isEmpty) {
        setState(() {
          _output = '';
          _outputBytes = null;
          _outputIsBinary = false;
          _error = '';
        });
        return;
      }
      var encoded = base64Encode(bytes);
      if (_urlSafe) {
        encoded = encoded
            .replaceAll('+', '-')
            .replaceAll('/', '_')
            .replaceAll('=', '');
      }
      setState(() {
        _output = encoded;
        _outputBytes = null;
        _outputIsBinary = false;
        _error = '';
      });
      return;
    }

    try {
      var clean = _input.replaceAll(RegExp(r'\s+'), '');
      if (clean.isEmpty) {
        setState(() {
          _output = '';
          _outputBytes = null;
          _outputIsBinary = false;
          _error = '';
        });
        return;
      }
      // Accept both standard and URL-safe alphabets, with or without padding.
      clean = clean.replaceAll('-', '+').replaceAll('_', '/');
      final remainder = clean.length % 4;
      if (remainder != 0) {
        clean = clean.padRight(clean.length + (4 - remainder), '=');
      }
      final bytes = base64Decode(clean);
      String text;
      var binary = false;
      try {
        text = utf8.decode(bytes);
        // Treat control-heavy payloads as binary for the preview.
        if (text.codeUnits.any((c) => c < 9 || (c > 13 && c < 32))) {
          binary = true;
        }
      } on FormatException {
        binary = true;
        text = '';
      }
      if (binary) {
        final preview = bytes
            .take(64)
            .map((b) => b.toRadixString(16).padLeft(2, '0'));
        text =
            'Binary data (${bytes.length} bytes)\n'
            'Hex preview: ${preview.join(' ')}${bytes.length > 64 ? ' …' : ''}';
      }
      setState(() {
        _output = text;
        _outputBytes = bytes;
        _outputIsBinary = binary;
        _error = '';
      });
    } catch (e) {
      setState(() {
        _output = '';
        _outputBytes = null;
        _outputIsBinary = false;
        _error = 'Invalid Base64: $e';
      });
    }
  }

  void _toggleMode() {
    setState(() {
      _isEncoding = !_isEncoding;
      if (_output.isNotEmpty && !_outputIsBinary) {
        final previousInput = _input;
        _input = _output;
        _output = previousInput;
      } else {
        _output = '';
      }
      _fileBytes = null;
      _fileName = null;
      _outputBytes = null;
      _outputIsBinary = false;
      _error = '';
    });
    _transform();
  }

  Future<void> _loadFile() async {
    try {
      final result = await FilePicker.pickFiles(withData: true);
      final file = result == null || result.files.isEmpty
          ? null
          : result.files.first;
      if (file == null) return;
      final bytes = file.bytes;
      if (bytes == null) {
        if (mounted) {
          setState(() => _error = 'Could not read the selected file.');
        }
        return;
      }
      if (!mounted) return;
      if (_isEncoding) {
        setState(() {
          _fileBytes = bytes;
          _fileName = file.name;
        });
        _transform();
      } else {
        try {
          final text = utf8.decode(bytes);
          setState(() {
            _input = text;
            _fileBytes = null;
            _fileName = file.name;
          });
          _transform();
        } on FormatException {
          if (mounted) {
            setState(() => _error = 'Selected file is not Base64 text.');
          }
        }
      }
    } catch (e) {
      if (mounted) setState(() => _error = 'File pick failed: $e');
    }
  }

  Future<void> _saveOutput() async {
    final bytes = _outputBytes ?? utf8.encode(_output);
    if (bytes.isEmpty) return;
    final baseName = _fileName != null
        ? _fileName!.replaceAll(RegExp(r'\.[^.]+$'), '')
        : 'dexor';
    final extension = _isEncoding
        ? 'txt'
        : _outputIsBinary
        ? 'bin'
        : 'txt';
    final name = _isEncoding
        ? '${baseName}_base64.txt'
        : '${baseName}_decoded.$extension';
    await FileSaver.instance.saveFile(
      name: name,
      bytes: Uint8List.fromList(bytes),
      mimeType: MimeType.text,
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Base64 Encoder/Decoder'),
        actions: [
          IconButton(
            tooltip: _isEncoding ? 'Load file to encode' : 'Load Base64 file',
            onPressed: _loadFile,
            icon: const Icon(Icons.folder_open),
          ),
          IconButton(
            tooltip: _isEncoding ? 'Switch to decode' : 'Switch to encode',
            icon: const Icon(Icons.swap_horiz),
            onPressed: _toggleMode,
          ),
          if (_output.isNotEmpty)
            IconButton(
              tooltip: 'Save output',
              onPressed: _saveOutput,
              icon: const Icon(Icons.save_alt),
            ),
          CopyButton(text: _output, label: 'Copy'),
        ],
      ),
      body: Column(
        children: [
          Expanded(
            child: SplitPane(
              left: Column(
                children: [
                  Padding(
                    padding: const EdgeInsets.all(12),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          _isEncoding ? 'Text or file' : 'Base64',
                          style: theme.textTheme.titleSmall?.copyWith(
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        if (_fileName != null)
                          Flexible(
                            child: Text(
                              _fileName!,
                              overflow: TextOverflow.ellipsis,
                              style: theme.textTheme.bodySmall,
                            ),
                          ),
                      ],
                    ),
                  ),
                  Expanded(
                    child: Padding(
                      padding: const EdgeInsets.all(12),
                      child: _isEncoding && _fileBytes != null
                          ? Center(
                              child: Text(
                                'File loaded: ${_fileName ?? 'file'}\n'
                                '${_fileBytes!.lengthInBytes} bytes',
                                textAlign: TextAlign.center,
                              ),
                            )
                          : ThemedCodeEditor(
                              initialValue: _input,
                              onChanged: (value) {
                                setState(() {
                                  _input = value;
                                  _fileBytes = null;
                                  _fileName = null;
                                });
                                _transform();
                              },
                              hint: _isEncoding
                                  ? 'Paste text...'
                                  : 'Paste base64...',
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
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          _isEncoding ? 'Base64' : 'Text',
                          style: theme.textTheme.titleSmall?.copyWith(
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Text('URL-safe'),
                            const SizedBox(width: 8),
                            Switch.adaptive(
                              value: _urlSafe,
                              onChanged: (value) {
                                setState(() => _urlSafe = value);
                                _transform();
                              },
                            ),
                          ],
                        ),
                      ],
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
              '${utf8.encode(_input).length} → ${_output.length} chars',
              _isEncoding ? 'Encoding' : 'Decoding',
            ],
          ),
        ],
      ),
    );
  }
}
