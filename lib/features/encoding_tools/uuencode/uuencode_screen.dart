import 'dart:convert';
import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../../core/widgets/shared_widgets.dart';

class UuDecodedText {
  const UuDecodedText({
    required this.filename,
    required this.mode,
    required this.text,
  });

  final String filename;
  final String mode;
  final String text;
}

/// Encodes UTF-8 text into classic uuencode begin/data/end format.
String uuencodeText(String text, {String filename = 'message.txt'}) {
  if (text.length > 200000) {
    throw ArgumentError('Input must be 200,000 characters or fewer.');
  }
  final name = filename.trim();
  if (name.isEmpty) {
    throw ArgumentError('Filename is required.');
  }
  if (name.contains('\n') || name.contains('\r')) {
    throw ArgumentError('Filename must be a single line.');
  }
  final bytes = utf8.encode(text);
  final lines = <String>['begin 644 $name'];
  for (var offset = 0; offset < bytes.length; offset += 45) {
    final end = math.min(offset + 45, bytes.length);
    final chunk = bytes.sublist(offset, end);
    final line = StringBuffer()..writeCharCode(chunk.length + 32);
    for (var index = 0; index < chunk.length; index += 3) {
      final first = chunk[index];
      final second = index + 1 < chunk.length ? chunk[index + 1] : 0;
      final third = index + 2 < chunk.length ? chunk[index + 2] : 0;
      final c0 = first >> 2;
      final c1 = ((first & 0x03) << 4) | (second >> 4);
      final c2 = ((second & 0x0f) << 2) | (third >> 6);
      final c3 = third & 0x3f;
      line.writeCharCode(c0 + 32);
      line.writeCharCode(c1 + 32);
      if (index + 1 < chunk.length) line.writeCharCode(c2 + 32);
      if (index + 2 < chunk.length) line.writeCharCode(c3 + 32);
    }
    lines.add(line.toString());
  }
  lines.add('end');
  return '${lines.join('\n')}\n';
}

int _decodeUuChar(int codeUnit) {
  final value = codeUnit - 32;
  if (value < 0 || value > 63) {
    throw const FormatException('Invalid uuencode character.');
  }
  return value;
}

/// Decodes uuencode text and returns the filename, mode, and UTF-8 content.
UuDecodedText uudecodeText(String input) {
  if (input.length > 500000) {
    throw ArgumentError('Input must be 500,000 characters or fewer.');
  }
  final normalized = input.replaceAll('\r\n', '\n').replaceAll('\r', '\n');
  final lines = normalized.split('\n');
  RegExpMatch? header;
  var headerIndex = -1;
  for (var index = 0; index < lines.length; index++) {
    final trimmed = lines[index].trim();
    if (trimmed.isEmpty) continue;
    header = RegExp(r'^begin\s+([0-7]{3,4})\s+(.+)$').firstMatch(trimmed);
    if (header == null) {
      throw const FormatException('Missing uuencode begin header.');
    }
    headerIndex = index;
    break;
  }
  if (header == null || headerIndex < 0) {
    throw const FormatException('Missing uuencode begin header.');
  }
  final mode = header.group(1)!;
  final filename = header.group(2)!.trim();
  if (filename.isEmpty) {
    throw const FormatException('UUencode header is missing a filename.');
  }
  final bytes = <int>[];
  var foundEnd = false;
  for (var index = headerIndex + 1; index < lines.length; index++) {
    final rawLine = lines[index];
    if (rawLine.trim() == 'end') {
      foundEnd = true;
      break;
    }
    if (rawLine.isEmpty) continue;
    final declaredLength = rawLine.codeUnitAt(0) - 32;
    if (declaredLength < 0 || declaredLength > 45) {
      throw const FormatException('Invalid uuencode line length.');
    }
    if (declaredLength == 0) continue;
    final lineBytes = <int>[];
    var position = 1;
    while (position < rawLine.length && lineBytes.length < declaredLength) {
      final c0 = _decodeUuChar(rawLine.codeUnitAt(position));
      final c1 = position + 1 < rawLine.length
          ? _decodeUuChar(rawLine.codeUnitAt(position + 1))
          : 0;
      final c2 = position + 2 < rawLine.length
          ? _decodeUuChar(rawLine.codeUnitAt(position + 2))
          : 0;
      final c3 = position + 3 < rawLine.length
          ? _decodeUuChar(rawLine.codeUnitAt(position + 3))
          : 0;
      lineBytes.add(((c0 << 2) | (c1 >> 4)) & 0xFF);
      if (lineBytes.length < declaredLength) {
        lineBytes.add((((c1 & 0x0f) << 4) | (c2 >> 2)) & 0xFF);
      }
      if (lineBytes.length < declaredLength) {
        lineBytes.add((((c2 & 0x03) << 6) | c3) & 0xFF);
      }
      position += 4;
    }
    if (lineBytes.length < declaredLength) {
      throw const FormatException(
        'UUencode line is shorter than its declared length.',
      );
    }
    bytes.addAll(lineBytes);
  }
  if (!foundEnd) {
    throw const FormatException('Missing uuencode end marker.');
  }
  try {
    return UuDecodedText(
      filename: filename,
      mode: mode,
      text: utf8.decode(bytes),
    );
  } on FormatException {
    throw const FormatException('Decoded data is not valid UTF-8 text.');
  }
}

class UuencodeScreen extends StatefulWidget {
  const UuencodeScreen({super.key});

  @override
  State<UuencodeScreen> createState() => _UuencodeScreenState();
}

class _UuencodeScreenState extends State<UuencodeScreen> {
  final _inputController = TextEditingController(
    text: 'Dexor offline tools\nUUencode test',
  );
  final _filenameController = TextEditingController(text: 'message.txt');
  String _mode = 'encode';

  @override
  void dispose() {
    _inputController.dispose();
    _filenameController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    var output = '';
    var decodedFilename = '';
    var decodedMode = '';
    var error = '';
    try {
      if (_mode == 'encode') {
        output = uuencodeText(
          _inputController.text,
          filename: _filenameController.text,
        );
      } else {
        final decoded = uudecodeText(_inputController.text);
        output = decoded.text;
        decodedFilename = decoded.filename;
        decodedMode = decoded.mode;
      }
    } on FormatException catch (exception) {
      error = exception.message;
    } on ArgumentError catch (exception) {
      error = '${exception.message}';
    }
    final lineCount = output.isEmpty ? 0 : output.split('\n').length;
    return Scaffold(
      appBar: AppBar(title: const Text('UUencode / Uudecode')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text(
            'Encode UTF-8 text into classic Unix uuencode lines or decode '
            'uuencoded input back to readable text.',
            style: theme.textTheme.bodyMedium,
          ),
          const SizedBox(height: 16),
          DropdownButtonFormField<String>(
            initialValue: _mode,
            decoration: const InputDecoration(
              labelText: 'Mode',
              border: OutlineInputBorder(),
            ),
            items: const [
              DropdownMenuItem(value: 'encode', child: Text('Encode')),
              DropdownMenuItem(value: 'decode', child: Text('Decode')),
            ],
            onChanged: (value) => setState(() => _mode = value ?? 'encode'),
          ),
          if (_mode == 'encode') ...[
            const SizedBox(height: 12),
            TextField(
              controller: _filenameController,
              onChanged: (_) => setState(() {}),
              style: const TextStyle(fontFamily: 'monospace'),
              decoration: const InputDecoration(
                labelText: 'Filename',
                helperText: 'Written into the begin header.',
                border: OutlineInputBorder(),
              ),
            ),
          ],
          const SizedBox(height: 12),
          TextField(
            controller: _inputController,
            minLines: 6,
            maxLines: 12,
            onChanged: (_) => setState(() {}),
            style: const TextStyle(fontFamily: 'monospace'),
            decoration: InputDecoration(
              labelText: _mode == 'encode' ? 'Text input' : 'Uuencoded input',
              hintText: _mode == 'encode'
                  ? 'Text to encode…'
                  : 'begin 644 message.txt\n...\nend',
              alignLabelWithHint: true,
              border: const OutlineInputBorder(),
            ),
          ),
          if (error.isNotEmpty) ...[
            const SizedBox(height: 12),
            Text(
              error,
              style: theme.textTheme.bodySmall?.copyWith(
                color: theme.colorScheme.error,
              ),
            ),
          ],
          const SizedBox(height: 16),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          _mode == 'encode' ? 'UUencoded text' : 'Decoded text',
                          style: theme.textTheme.titleSmall?.copyWith(
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                      CopyButton(text: output),
                    ],
                  ),
                  if (_mode == 'decode' && error.isEmpty) ...[
                    const SizedBox(height: 4),
                    Text(
                      'File: $decodedFilename · mode $decodedMode',
                      style: theme.textTheme.bodySmall,
                    ),
                  ],
                  const SizedBox(height: 8),
                  ThemedCodeEditor(
                    initialValue: output,
                    onChanged: (_) {},
                    readOnly: true,
                    minLines: 7,
                    maxLines: 18,
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),
          ToolStatusBar(
            info: [
              _mode == 'encode' ? 'Encode' : 'Decode',
              '$lineCount line(s)',
              '${output.length} char(s)',
            ],
          ),
        ],
      ),
    );
  }
}
