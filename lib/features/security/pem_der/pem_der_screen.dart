import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter/material.dart';

import '../../../core/widgets/shared_widgets.dart';

class PemBlock {
  const PemBlock({required this.label, required this.derBytes});

  final String label;
  final Uint8List derBytes;
}

final _pemBeginPattern = RegExp(
  r'^-----BEGIN ([A-Za-z0-9][A-Za-z0-9 ._-]*)-----$',
);
final _pemEndPattern = RegExp(r'^-----END ([A-Za-z0-9][A-Za-z0-9 ._-]*)-----$');

/// Parses one or more PEM blocks and decodes their Base64 payloads to DER bytes.
List<PemBlock> parsePemBlocks(String input) {
  if (input.length > 500000) {
    throw ArgumentError('PEM input must be at most 500000 characters.');
  }
  final normalized = input
      .replaceFirst('\uFEFF', '')
      .replaceAll('\r\n', '\n')
      .replaceAll('\r', '\n');
  if (normalized.trim().isEmpty) {
    throw const FormatException('PEM input is required.');
  }
  final lines = normalized.split('\n');
  final blocks = <PemBlock>[];
  String? currentLabel;
  final base64Lines = <String>[];
  var foundBegin = false;

  for (final rawLine in lines) {
    final line = rawLine.trim();
    if (currentLabel == null) {
      if (line.isEmpty) continue;
      final begin = _pemBeginPattern.firstMatch(line);
      if (begin != null) {
        currentLabel = begin.group(1);
        base64Lines.clear();
        foundBegin = true;
      }
      continue;
    }
    final end = _pemEndPattern.firstMatch(line);
    if (end != null) {
      if (end.group(1) != currentLabel) {
        throw FormatException(
          'Mismatched PEM END label "${end.group(1)}" for "$currentLabel".',
        );
      }
      final data = base64Lines.join();
      if (data.isEmpty) {
        throw FormatException('PEM block "$currentLabel" has no base64 data.');
      }
      List<int> der;
      try {
        der = base64Decode(data);
      } on FormatException {
        throw FormatException(
          'Invalid Base64 data in PEM block "$currentLabel".',
        );
      }
      blocks.add(
        PemBlock(label: currentLabel, derBytes: Uint8List.fromList(der)),
      );
      currentLabel = null;
      base64Lines.clear();
      continue;
    }
    if (line.startsWith('-----BEGIN ')) {
      throw FormatException(
        'Nested PEM BEGIN block found inside "$currentLabel".',
      );
    }
    if (line.isEmpty || line.contains(':')) continue;
    base64Lines.add(line.replaceAll(RegExp(r'\s+'), ''));
  }
  if (currentLabel != null) {
    throw FormatException('Unclosed PEM block "$currentLabel".');
  }
  if (!foundBegin || blocks.isEmpty) {
    throw const FormatException('No PEM block found.');
  }
  return blocks;
}

/// Encodes DER bytes as a PEM block with the given label.
String encodePemBlock(String label, List<int> derBytes, {int lineLength = 64}) {
  final normalizedLabel = label.trim().toUpperCase();
  if (normalizedLabel.isEmpty ||
      normalizedLabel.length > 64 ||
      !RegExp(r'^[A-Z0-9][A-Z0-9 ._-]*$').hasMatch(normalizedLabel)) {
    throw ArgumentError(
      'PEM label must be 1-64 characters of letters, digits, spaces, dots, underscores, or hyphens.',
    );
  }
  if (lineLength < 4 || lineLength > 128) {
    throw ArgumentError('PEM line length must be between 4 and 128.');
  }
  for (final byte in derBytes) {
    if (byte < 0 || byte > 255) {
      throw ArgumentError('DER bytes must be between 0 and 255.');
    }
  }
  final encoded = base64Encode(derBytes);
  final lines = <String>[];
  for (var index = 0; index < encoded.length; index += lineLength) {
    final end = index + lineLength < encoded.length
        ? index + lineLength
        : encoded.length;
    lines.add(encoded.substring(index, end));
  }
  final body = lines.isEmpty ? '' : '${lines.join('\n')}\n';
  return '-----BEGIN $normalizedLabel-----\n'
      '$body-----END $normalizedLabel-----\n';
}

/// Converts DER bytes into a PEM block.
String derToPem(
  List<int> derBytes, {
  String label = 'CERTIFICATE',
  int lineLength = 64,
}) => encodePemBlock(label, derBytes, lineLength: lineLength);

/// Decodes the selected PEM block to raw DER bytes.
Uint8List pemToDerBytes(String input, {int blockIndex = 0}) {
  final blocks = parsePemBlocks(input);
  if (blockIndex < 0 || blockIndex >= blocks.length) {
    throw ArgumentError(
      'PEM block index $blockIndex is out of range (found ${blocks.length}).',
    );
  }
  return blocks[blockIndex].derBytes;
}

String formatDerHex(List<int> bytes) {
  final buffer = StringBuffer();
  for (var index = 0; index < bytes.length; index++) {
    final byte = bytes[index];
    if (byte < 0 || byte > 255) {
      throw ArgumentError('DER bytes must be between 0 and 255.');
    }
    if (index > 0) buffer.write(' ');
    buffer.write(byte.toRadixString(16).padLeft(2, '0').toUpperCase());
  }
  return buffer.toString();
}

/// Parses DER bytes supplied as hexadecimal or Base64 text.
Uint8List parseDerBytes(String input, {String format = 'hex'}) {
  final normalizedFormat = format.trim().toLowerCase();
  final trimmed = input.trim();
  if (trimmed.isEmpty) {
    throw const FormatException('DER input is required.');
  }
  if (normalizedFormat == 'hex') {
    var cleaned = trimmed
        .replaceAll(RegExp(r'\s+'), '')
        .replaceAll(':', '')
        .replaceAll(RegExp(r'0[xX]'), '');
    if (cleaned.isEmpty) {
      throw const FormatException('DER hex input is required.');
    }
    if (cleaned.length.isOdd) {
      throw const FormatException(
        'DER hex input must have an even number of digits.',
      );
    }
    if (!RegExp(r'^[0-9A-Fa-f]+$').hasMatch(cleaned)) {
      throw const FormatException('DER hex input contains invalid characters.');
    }
    return Uint8List.fromList([
      for (var index = 0; index < cleaned.length; index += 2)
        int.parse(cleaned.substring(index, index + 2), radix: 16),
    ]);
  }
  if (normalizedFormat == 'base64') {
    final cleaned = trimmed.replaceAll(RegExp(r'\s+'), '');
    if (cleaned.isEmpty) {
      throw const FormatException('DER Base64 input is required.');
    }
    try {
      return Uint8List.fromList(base64Decode(cleaned));
    } on FormatException {
      throw const FormatException('Invalid Base64 DER input.');
    }
  }
  throw ArgumentError("DER input format must be 'hex' or 'base64'.");
}

class PemDerConverterScreen extends StatefulWidget {
  const PemDerConverterScreen({super.key});

  @override
  State<PemDerConverterScreen> createState() => _PemDerConverterScreenState();
}

class _PemDerConverterScreenState extends State<PemDerConverterScreen> {
  final _pemController = TextEditingController(
    text:
        '-----BEGIN CERTIFICATE-----\n'
        'MAMCAQA=\n'
        '-----END CERTIFICATE-----\n',
  );
  final _derController = TextEditingController(text: '30 03 02 01 00');
  final _labelController = TextEditingController(text: 'CERTIFICATE');
  bool _pemToDer = true;
  String _derOutputFormat = 'hex';
  String _derInputFormat = 'hex';

  @override
  void dispose() {
    _pemController.dispose();
    _derController.dispose();
    _labelController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    var output = '';
    var details = '';
    var error = '';
    if (_pemToDer) {
      try {
        final blocks = parsePemBlocks(_pemController.text);
        final first = blocks.first;
        output = _derOutputFormat == 'hex'
            ? formatDerHex(first.derBytes)
            : base64Encode(first.derBytes);
        details =
            'Label: ${first.label} | ${first.derBytes.length} byte(s) | '
            '${blocks.length} PEM block(s)';
      } on FormatException catch (caught) {
        error = caught.message;
      } on ArgumentError catch (caught) {
        error = '${caught.message}';
      }
    } else {
      try {
        final bytes = parseDerBytes(
          _derController.text,
          format: _derInputFormat,
        );
        output = encodePemBlock(_labelController.text, bytes);
        details = '${bytes.length} byte(s)';
      } on FormatException catch (caught) {
        error = caught.message;
      } on ArgumentError catch (caught) {
        error = '${caught.message}';
      }
    }
    return Scaffold(
      appBar: AppBar(title: const Text('PEM/DER Converter')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text(
            'Convert PEM blocks to DER hex or Base64 and wrap raw DER bytes '
            'back into PEM blocks with a chosen label.',
            style: theme.textTheme.bodyMedium,
          ),
          const SizedBox(height: 16),
          SegmentedButton<bool>(
            segments: const [
              ButtonSegment(value: true, label: Text('PEM → DER')),
              ButtonSegment(value: false, label: Text('DER → PEM')),
            ],
            selected: {_pemToDer},
            onSelectionChanged: (selection) =>
                setState(() => _pemToDer = selection.first),
          ),
          const SizedBox(height: 12),
          if (_pemToDer) ...[
            TextField(
              controller: _pemController,
              minLines: 8,
              maxLines: 14,
              onChanged: (_) => setState(() {}),
              style: const TextStyle(fontFamily: 'monospace', fontSize: 12),
              decoration: const InputDecoration(
                labelText: 'PEM input',
                alignLabelWithHint: true,
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 12),
            DropdownButtonFormField<String>(
              isExpanded: true,
              initialValue: _derOutputFormat,
              decoration: const InputDecoration(
                labelText: 'DER output format',
                border: OutlineInputBorder(),
              ),
              items: const [
                DropdownMenuItem(value: 'hex', child: Text('Hex')),
                DropdownMenuItem(value: 'base64', child: Text('Base64')),
              ],
              onChanged: (value) =>
                  setState(() => _derOutputFormat = value ?? 'hex'),
            ),
          ] else ...[
            DropdownButtonFormField<String>(
              isExpanded: true,
              initialValue: _derInputFormat,
              decoration: const InputDecoration(
                labelText: 'DER input format',
                border: OutlineInputBorder(),
              ),
              items: const [
                DropdownMenuItem(value: 'hex', child: Text('Hex')),
                DropdownMenuItem(value: 'base64', child: Text('Base64')),
              ],
              onChanged: (value) =>
                  setState(() => _derInputFormat = value ?? 'hex'),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _derController,
              minLines: 4,
              maxLines: 8,
              onChanged: (_) => setState(() {}),
              style: const TextStyle(fontFamily: 'monospace', fontSize: 12),
              decoration: const InputDecoration(
                labelText: 'DER input',
                alignLabelWithHint: true,
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _labelController,
              onChanged: (_) => setState(() {}),
              decoration: const InputDecoration(
                labelText: 'PEM label',
                border: OutlineInputBorder(),
              ),
            ),
          ],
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
                          _pemToDer ? 'DER output' : 'PEM output',
                          style: theme.textTheme.titleSmall?.copyWith(
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                      CopyButton(text: output),
                    ],
                  ),
                  const SizedBox(height: 8),
                  SelectableText(
                    output,
                    style: const TextStyle(fontFamily: 'monospace'),
                  ),
                  if (details.isNotEmpty) ...[
                    const SizedBox(height: 8),
                    Text(details, style: theme.textTheme.bodySmall),
                  ],
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
