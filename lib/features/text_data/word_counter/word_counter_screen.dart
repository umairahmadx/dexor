import 'dart:convert';

import 'package:flutter/material.dart';

import '../../../core/widgets/shared_widgets.dart';

class WordCounterScreen extends StatefulWidget {
  const WordCounterScreen({super.key});

  @override
  State<WordCounterScreen> createState() => _WordCounterScreenState();
}

class _WordCounterScreenState extends State<WordCounterScreen> {
  String _text = '';

  Map<String, String> _count() {
    final trimmed = _text.trim();
    if (trimmed.isEmpty) {
      return const {
        'Characters': '0',
        'Characters (no spaces)': '0',
        'Words': '0',
        'Lines': '0',
        'Sentences': '0',
        'Paragraphs': '0',
        'UTF-8 bytes': '0',
        'Reading time': '0 sec',
      };
    }
    final words = RegExp(r'\S+').allMatches(_text).length;
    final lines = _text.split('\n').length;
    final sentences = _text
        .split(RegExp(r'[.!?]+'))
        .where((s) => s.trim().isNotEmpty)
        .length;
    final paragraphs = _text
        .trim()
        .split(RegExp(r'\n\s*\n'))
        .where((p) => p.trim().isNotEmpty)
        .length;
    final runes = _text.runes.length;
    final noSpaces = _text.runes
        .where((r) => !RegExp(r'\s').hasMatch(String.fromCharCode(r)))
        .length;
    final utf8Bytes = utf8.encode(_text).length;
    final seconds = (words / 200 * 60).round();
    final reading = seconds < 60
        ? '$seconds sec'
        : '${(seconds / 60).toStringAsFixed(1)} min';

    return {
      'Characters': '$runes',
      'Characters (no spaces)': '$noSpaces',
      'Words': '$words',
      'Lines': '$lines',
      'Sentences': '$sentences',
      'Paragraphs': '$paragraphs',
      'UTF-8 bytes': '$utf8Bytes',
      'Reading time': reading,
    };
  }

  String _summary(Map<String, String> stats) {
    return stats.entries.map((e) => '${e.key}: ${e.value}').join('\n');
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final stats = _count();

    return Scaffold(
      appBar: AppBar(
        title: const Text('Word Counter'),
        actions: [
          CopyButton(text: _summary(stats), label: 'Copy stats'),
          IconButton(
            tooltip: 'Clear',
            onPressed: _text.isEmpty ? null : () => setState(() => _text = ''),
            icon: const Icon(Icons.clear_all),
          ),
        ],
      ),
      body: Column(
        children: [
          Expanded(
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: ThemedCodeEditor(
                initialValue: _text,
                onChanged: (value) => setState(() => _text = value),
                hint: 'Paste text here...',
                minLines: 10,
              ),
            ),
          ),
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: theme.colorScheme.surface,
              border: Border(
                top: BorderSide(color: theme.colorScheme.outlineVariant),
              ),
            ),
            child: Wrap(
              spacing: 24,
              runSpacing: 12,
              children: [
                for (final entry in stats.entries)
                  _StatBit(label: entry.key, value: entry.value),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _StatBit extends StatelessWidget {
  const _StatBit({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: Theme.of(context).textTheme.labelSmall),
        Text(value, style: Theme.of(context).textTheme.headlineSmall),
      ],
    );
  }
}
