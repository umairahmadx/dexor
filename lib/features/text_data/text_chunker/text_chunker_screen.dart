import 'package:flutter/material.dart';

import '../../../core/widgets/shared_widgets.dart';

enum TextChunkUnit { characters, words, lines }

extension TextChunkUnitX on TextChunkUnit {
  String get label => switch (this) {
    TextChunkUnit.characters => 'Characters',
    TextChunkUnit.words => 'Words',
    TextChunkUnit.lines => 'Lines',
  };
}

/// Splits text into chunks by characters, words, or lines with optional overlap.
List<String> chunkText(
  String input, {
  required int chunkSize,
  int overlap = 0,
  TextChunkUnit unit = TextChunkUnit.characters,
}) {
  if (chunkSize < 1) {
    throw ArgumentError('Chunk size must be at least 1.');
  }
  if (overlap < 0) {
    throw ArgumentError('Overlap cannot be negative.');
  }
  if (overlap >= chunkSize) {
    throw ArgumentError('Overlap must be smaller than chunk size.');
  }
  if (input.isEmpty) return const [];
  final step = chunkSize - overlap;
  switch (unit) {
    case TextChunkUnit.characters:
      final runes = input.runes.toList();
      final chunks = <String>[];
      for (var start = 0; start < runes.length; start += step) {
        final end = (start + chunkSize).clamp(0, runes.length).toInt();
        chunks.add(String.fromCharCodes(runes.sublist(start, end)));
        if (end == runes.length) break;
      }
      return chunks;
    case TextChunkUnit.words:
      final trimmed = input.trim();
      if (trimmed.isEmpty) return const [];
      final words = trimmed.split(RegExp(r'\s+'));
      final chunks = <String>[];
      for (var start = 0; start < words.length; start += step) {
        final end = (start + chunkSize).clamp(0, words.length).toInt();
        chunks.add(words.sublist(start, end).join(' '));
        if (end == words.length) break;
      }
      return chunks;
    case TextChunkUnit.lines:
      final normalized = input.replaceAll('\r\n', '\n').replaceAll('\r', '\n');
      if (normalized.trim().isEmpty) return const [];
      final lines = normalized.split('\n');
      if (normalized.endsWith('\n')) lines.removeLast();
      final chunks = <String>[];
      for (var start = 0; start < lines.length; start += step) {
        final end = (start + chunkSize).clamp(0, lines.length).toInt();
        chunks.add(lines.sublist(start, end).join('\n'));
        if (end == lines.length) break;
      }
      return chunks;
  }
}

/// Formats chunks with numbered headers showing their character counts.
String formatTextChunks(List<String> chunks) {
  if (chunks.isEmpty) return '';
  final buffer = StringBuffer();
  for (var index = 0; index < chunks.length; index++) {
    final chunk = chunks[index];
    buffer.writeln(
      '--- Chunk ${index + 1}/${chunks.length} (${chunk.runes.length} chars) ---',
    );
    buffer.writeln(chunk);
    if (index < chunks.length - 1) buffer.writeln();
  }
  return buffer.toString().trimRight();
}

class TextChunkerScreen extends StatefulWidget {
  const TextChunkerScreen({super.key});

  @override
  State<TextChunkerScreen> createState() => _TextChunkerScreenState();
}

class _TextChunkerScreenState extends State<TextChunkerScreen> {
  final _sizeController = TextEditingController(text: '1000');
  final _overlapController = TextEditingController(text: '0');
  String _input = '';
  List<String> _chunks = const [];
  String _error = '';
  TextChunkUnit _unit = TextChunkUnit.characters;

  @override
  void dispose() {
    _sizeController.dispose();
    _overlapController.dispose();
    super.dispose();
  }

  void _chunk() {
    if (_input.isEmpty) {
      setState(() {
        _chunks = const [];
        _error = '';
      });
      return;
    }
    final size = int.tryParse(_sizeController.text.trim());
    final overlap = int.tryParse(_overlapController.text.trim()) ?? 0;
    if (size == null || size < 1) {
      setState(() {
        _chunks = const [];
        _error = 'Chunk size must be a positive whole number.';
      });
      return;
    }
    try {
      final chunks = chunkText(
        _input,
        chunkSize: size,
        overlap: overlap,
        unit: _unit,
      );
      setState(() {
        _chunks = chunks;
        _error = '';
      });
    } on ArgumentError catch (error) {
      setState(() {
        _chunks = const [];
        _error = '${error.message}';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final output = _error.isEmpty ? formatTextChunks(_chunks) : '';
    return Scaffold(
      appBar: AppBar(
        title: const Text('Text Chunker'),
        actions: [
          if (output.isNotEmpty) CopyButton(text: output, label: 'Copy chunks'),
        ],
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(12, 12, 12, 0),
            child: Wrap(
              spacing: 12,
              runSpacing: 8,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                SizedBox(
                  width: 160,
                  child: DropdownButtonFormField<TextChunkUnit>(
                    initialValue: _unit,
                    isExpanded: true,
                    decoration: const InputDecoration(
                      labelText: 'Split by',
                      border: OutlineInputBorder(),
                      isDense: true,
                    ),
                    items: [
                      for (final unit in TextChunkUnit.values)
                        DropdownMenuItem(value: unit, child: Text(unit.label)),
                    ],
                    onChanged: (value) {
                      if (value == null) return;
                      setState(() => _unit = value);
                      _chunk();
                    },
                  ),
                ),
                SizedBox(
                  width: 150,
                  child: TextField(
                    controller: _sizeController,
                    keyboardType: TextInputType.number,
                    onChanged: (_) => _chunk(),
                    decoration: const InputDecoration(
                      labelText: 'Chunk size',
                      border: OutlineInputBorder(),
                      isDense: true,
                    ),
                  ),
                ),
                SizedBox(
                  width: 150,
                  child: TextField(
                    controller: _overlapController,
                    keyboardType: TextInputType.number,
                    onChanged: (_) => _chunk(),
                    decoration: const InputDecoration(
                      labelText: 'Overlap',
                      border: OutlineInputBorder(),
                      isDense: true,
                    ),
                  ),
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
                        'Text input',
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
                          _chunk();
                        },
                        hint:
                            'Paste long text to split into fixed-size chunks for prompts, notes, or messages.',
                        minLines: 6,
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
                        'Chunks',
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
                        initialValue: output,
                        onChanged: (_) {},
                        readOnly: true,
                        hint: 'Numbered chunks will appear here',
                        minLines: 6,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          ToolStatusBar(
            info: [
              '${_chunks.length} chunk(s)',
              '${_input.runes.length} chars',
              _unit.label,
            ],
          ),
        ],
      ),
    );
  }
}
