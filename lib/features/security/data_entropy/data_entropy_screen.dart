import 'dart:convert';
import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../../core/widgets/shared_widgets.dart';

class EntropyStats {
  const EntropyStats({
    required this.byteCount,
    required this.uniqueBytes,
    required this.entropy,
    required this.normalizedEntropy,
    required this.classification,
  });

  final int byteCount;
  final int uniqueBytes;
  final double entropy;
  final double normalizedEntropy;
  final String classification;
}

class EntropyChunk {
  const EntropyChunk({
    required this.index,
    required this.startByte,
    required this.length,
    required this.entropy,
    required this.classification,
  });

  final int index;
  final int startByte;
  final int length;
  final double entropy;
  final String classification;
}

String classifyEntropy(double entropy, int uniqueBytes) {
  if (uniqueBytes == 0) return 'Empty';
  if (uniqueBytes <= 1) return 'Constant';
  if (entropy < 2.0) return 'Very low';
  if (entropy < 4.0) return 'Low';
  if (entropy < 6.0) return 'Medium';
  if (entropy < 7.5) return 'High';
  return 'Very high (near random)';
}

double _shannonEntropy(List<int> bytes) {
  if (bytes.isEmpty) return 0;
  final counts = <int, int>{};
  for (final byte in bytes) {
    counts[byte] = (counts[byte] ?? 0) + 1;
  }
  final total = bytes.length;
  var entropy = 0.0;
  for (final count in counts.values) {
    final probability = count / total;
    entropy -= probability * (math.log(probability) / math.ln2);
  }
  return entropy;
}

void _validateBytes(List<int> bytes) {
  if (bytes.length > 2000000) {
    throw ArgumentError('Input must be at most 2000000 bytes.');
  }
  for (final byte in bytes) {
    if (byte < 0 || byte > 255) {
      throw ArgumentError('Byte values must be between 0 and 255.');
    }
  }
}

/// Computes Shannon entropy statistics for a list of bytes.
EntropyStats analyzeBytesEntropy(List<int> bytes) {
  _validateBytes(bytes);
  if (bytes.isEmpty) {
    return const EntropyStats(
      byteCount: 0,
      uniqueBytes: 0,
      entropy: 0,
      normalizedEntropy: 0,
      classification: 'Empty',
    );
  }
  final unique = bytes.toSet().length;
  final entropy = _shannonEntropy(bytes);
  return EntropyStats(
    byteCount: bytes.length,
    uniqueBytes: unique,
    entropy: entropy,
    normalizedEntropy: entropy / 8.0,
    classification: classifyEntropy(entropy, unique),
  );
}

/// Computes Shannon entropy statistics for UTF-8 encoded text.
EntropyStats analyzeTextEntropy(String text) {
  if (text.length > 2000000) {
    throw ArgumentError('Input must be at most 2000000 characters.');
  }
  return analyzeBytesEntropy(utf8.encode(text));
}

/// Splits bytes into fixed-size chunks and computes entropy per chunk.
List<EntropyChunk> analyzeEntropyChunks(
  List<int> bytes, {
  int chunkSize = 256,
}) {
  _validateBytes(bytes);
  if (chunkSize < 1 || chunkSize > 100000) {
    throw ArgumentError('Chunk size must be between 1 and 100000 bytes.');
  }
  final chunks = <EntropyChunk>[];
  var index = 0;
  for (var start = 0; start < bytes.length; start += chunkSize) {
    final end = start + chunkSize > bytes.length
        ? bytes.length
        : start + chunkSize;
    final slice = bytes.sublist(start, end);
    final unique = slice.toSet().length;
    final entropy = _shannonEntropy(slice);
    chunks.add(
      EntropyChunk(
        index: index++,
        startByte: start,
        length: slice.length,
        entropy: entropy,
        classification: classifyEntropy(entropy, unique),
      ),
    );
  }
  return List<EntropyChunk>.unmodifiable(chunks);
}

/// Parses text input as UTF-8, hex bytes, or Base64 bytes.
List<int> parseEntropyInput(String input, {String format = 'text'}) {
  if (input.length > 4000000) {
    throw ArgumentError('Input must be at most 4000000 characters.');
  }
  switch (format.toLowerCase()) {
    case 'text':
      return utf8.encode(input);
    case 'hex':
      final cleaned = input
          .replaceAll(RegExp(r'\s+'), '')
          .replaceAll(RegExp(r'^0[xX]'), '');
      if (cleaned.isEmpty) return const [];
      if (cleaned.length.isOdd) {
        throw const FormatException(
          'Hex input must have an even number of digits.',
        );
      }
      if (!RegExp(r'^[0-9A-Fa-f]+$').hasMatch(cleaned)) {
        throw const FormatException('Hex input contains invalid characters.');
      }
      return <int>[
        for (var index = 0; index < cleaned.length; index += 2)
          int.parse(cleaned.substring(index, index + 2), radix: 16),
      ];
    case 'base64':
      final cleaned = input.replaceAll(RegExp(r'\s+'), '');
      if (cleaned.isEmpty) return const [];
      try {
        return base64Decode(cleaned);
      } on FormatException {
        throw const FormatException('Base64 input is invalid.');
      }
    default:
      throw ArgumentError('Format must be "text", "hex", or "base64".');
  }
}

String _formatEntropy(double value) => value.toStringAsFixed(4);

class DataEntropyAnalyzerScreen extends StatefulWidget {
  const DataEntropyAnalyzerScreen({super.key});

  @override
  State<DataEntropyAnalyzerScreen> createState() =>
      _DataEntropyAnalyzerScreenState();
}

class _DataEntropyAnalyzerScreenState extends State<DataEntropyAnalyzerScreen> {
  final _inputController = TextEditingController(
    text: 'The quick brown fox jumps over the lazy dog. 0123456789',
  );
  final _chunkController = TextEditingController(text: '32');
  String _format = 'text';

  @override
  void dispose() {
    _inputController.dispose();
    _chunkController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    EntropyStats? stats;
    var chunks = const <EntropyChunk>[];
    var error = '';
    final chunkSize = int.tryParse(_chunkController.text.trim());
    if (chunkSize == null) {
      error = 'Chunk size must be a whole number.';
    } else {
      try {
        final bytes = parseEntropyInput(_inputController.text, format: _format);
        stats = analyzeBytesEntropy(bytes);
        chunks = analyzeEntropyChunks(bytes, chunkSize: chunkSize);
      } on FormatException catch (caught) {
        error = caught.message;
      } on ArgumentError catch (caught) {
        error = '${caught.message}';
      }
    }
    final visibleChunks = chunks.take(200).toList();
    return Scaffold(
      appBar: AppBar(title: const Text('Data Entropy Analyzer')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text(
            'Measure Shannon entropy for text, hexadecimal, or Base64 data, '
            'with per-chunk analysis to spot encrypted or compressed regions.',
            style: theme.textTheme.bodyMedium,
          ),
          const SizedBox(height: 16),
          SegmentedButton<String>(
            segments: const [
              ButtonSegment(value: 'text', label: Text('Text')),
              ButtonSegment(value: 'hex', label: Text('Hex')),
              ButtonSegment(value: 'base64', label: Text('Base64')),
            ],
            selected: {_format},
            onSelectionChanged: (selection) =>
                setState(() => _format = selection.first),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: TextField(
                  controller: _inputController,
                  minLines: 4,
                  maxLines: 10,
                  onChanged: (_) => setState(() {}),
                  style: const TextStyle(fontFamily: 'monospace'),
                  decoration: InputDecoration(
                    labelText: _format == 'text'
                        ? 'Text input'
                        : _format == 'hex'
                        ? 'Hex input'
                        : 'Base64 input',
                    alignLabelWithHint: true,
                    border: const OutlineInputBorder(),
                  ),
                ),
              ),
              const SizedBox(width: 12),
              SizedBox(
                width: 130,
                child: TextField(
                  controller: _chunkController,
                  keyboardType: TextInputType.number,
                  onChanged: (_) => setState(() {}),
                  decoration: const InputDecoration(
                    labelText: 'Chunk size',
                    helperText: 'bytes',
                    border: OutlineInputBorder(),
                    isDense: true,
                  ),
                ),
              ),
            ],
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
                  Text(
                    'Entropy analysis',
                    style: theme.textTheme.titleSmall?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 8),
                  if (stats != null) ...[
                    Text(
                      '${_formatEntropy(stats.entropy)} bits/byte',
                      style: theme.textTheme.headlineSmall,
                    ),
                    const SizedBox(height: 4),
                    Text('Classification: ${stats.classification}'),
                    Text(
                      'Normalized: ${(stats.normalizedEntropy * 100).toStringAsFixed(2)}%',
                    ),
                    Text(
                      'Bytes: ${stats.byteCount} | Unique bytes: ${stats.uniqueBytes}',
                    ),
                  ],
                ],
              ),
            ),
          ),
          const SizedBox(height: 12),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    'Chunk analysis',
                    style: theme.textTheme.titleSmall?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 8),
                  if (visibleChunks.isEmpty)
                    Text(
                      'No chunks available.',
                      style: theme.textTheme.bodySmall,
                    )
                  else ...[
                    for (final chunk in visibleChunks)
                      Padding(
                        padding: const EdgeInsets.symmetric(vertical: 2),
                        child: Text(
                          '#${chunk.index + 1} @${chunk.startByte} '
                          '(${chunk.length} B): '
                          '${_formatEntropy(chunk.entropy)} — '
                          '${chunk.classification}',
                          style: const TextStyle(fontFamily: 'monospace'),
                        ),
                      ),
                    if (chunks.length > visibleChunks.length)
                      Padding(
                        padding: const EdgeInsets.only(top: 6),
                        child: Text(
                          'Showing first ${visibleChunks.length} of ${chunks.length} chunks.',
                          style: theme.textTheme.bodySmall,
                        ),
                      ),
                  ],
                ],
              ),
            ),
          ),
          const SizedBox(height: 12),
          ToolStatusBar(
            info: [
              '${stats?.byteCount ?? 0} bytes',
              '${stats?.uniqueBytes ?? 0} unique',
              '${chunks.length} chunk(s)',
            ],
          ),
        ],
      ),
    );
  }
}
