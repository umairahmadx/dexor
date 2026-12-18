import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

class CaseConverterScreen extends StatefulWidget {
  const CaseConverterScreen({super.key});

  @override
  State<CaseConverterScreen> createState() => _CaseConverterScreenState();
}

class _CaseConverterScreenState extends State<CaseConverterScreen> {
  final _controller = TextEditingController();
  String _input = '';

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  List<String> _words(String input) {
    final spaced = input
        .replaceAllMapped(
          RegExp(r'([a-z0-9])([A-Z])'),
          (m) => '${m.group(1)} ${m.group(2)}',
        )
        .replaceAllMapped(
          RegExp(r'([A-Z]+)([A-Z][a-z])'),
          (m) => '${m.group(1)} ${m.group(2)}',
        );
    return spaced
        .split(RegExp(r'[^A-Za-z0-9]+'))
        .where((w) => w.isNotEmpty)
        .toList(growable: false);
  }

  String _capitalize(String word) {
    if (word.isEmpty) return word;
    return word[0].toUpperCase() + word.substring(1).toLowerCase();
  }

  String _titleCase(String input) => _words(input).map(_capitalize).join(' ');

  String _sentenceCase(String input) {
    final lower = input.toLowerCase();
    final match = RegExp(r'[a-z]').firstMatch(lower);
    if (match == null) return lower;
    return lower.replaceRange(
      match.start,
      match.end,
      lower[match.start].toUpperCase(),
    );
  }

  String _camelCase(String input) {
    final words = _words(input);
    if (words.isEmpty) return '';
    return '${words.first.toLowerCase()}'
        '${words.skip(1).map(_capitalize).join()}';
  }

  String _pascalCase(String input) => _words(input).map(_capitalize).join();

  String _snakeCase(String input) =>
      _words(input).map((w) => w.toLowerCase()).join('_');

  String _kebabCase(String input) =>
      _words(input).map((w) => w.toLowerCase()).join('-');

  String _constantCase(String input) =>
      _words(input).map((w) => w.toUpperCase()).join('_');

  String _dotCase(String input) =>
      _words(input).map((w) => w.toLowerCase()).join('.');

  String _toggleCase(String input) {
    final buffer = StringBuffer();
    for (final rune in input.runes) {
      final char = String.fromCharCode(rune);
      final upper = char.toUpperCase();
      final lower = char.toLowerCase();
      if (char == upper && char != lower) {
        buffer.write(lower);
      } else if (char == lower && char != upper) {
        buffer.write(upper);
      } else {
        buffer.write(char);
      }
    }
    return buffer.toString();
  }

  String _alternatingCase(String input) {
    final buffer = StringBuffer();
    var letterIndex = 0;
    for (final rune in input.runes) {
      final char = String.fromCharCode(rune);
      final upper = char.toUpperCase();
      final lower = char.toLowerCase();
      if (upper != lower) {
        buffer.write(letterIndex.isEven ? lower : upper);
        letterIndex++;
      } else {
        buffer.write(char);
      }
    }
    return buffer.toString();
  }

  Map<String, String> _convert() {
    return {
      'lowercase': _input.toLowerCase(),
      'UPPERCASE': _input.toUpperCase(),
      'Title Case': _titleCase(_input),
      'Sentence case': _sentenceCase(_input),
      'camelCase': _camelCase(_input),
      'PascalCase': _pascalCase(_input),
      'snake_case': _snakeCase(_input),
      'kebab-case': _kebabCase(_input),
      'CONSTANT_CASE': _constantCase(_input),
      'dot.case': _dotCase(_input),
      'Toggle Case': _toggleCase(_input),
      'aLtErNaTiNg cAsE': _alternatingCase(_input),
    };
  }

  @override
  Widget build(BuildContext context) {
    final conversions = _convert();

    return Scaffold(
      appBar: AppBar(
        title: const Text('Case Converter'),
        actions: [
          IconButton(
            tooltip: 'Clear',
            onPressed: _input.isEmpty
                ? null
                : () {
                    _controller.clear();
                    setState(() => _input = '');
                  },
            icon: const Icon(Icons.clear_all),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          TextField(
            controller: _controller,
            onChanged: (value) => setState(() => _input = value),
            minLines: 2,
            maxLines: 5,
            decoration: InputDecoration(
              labelText: 'Input text',
              hintText: 'Enter text...',
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
              ),
              contentPadding: const EdgeInsets.all(12),
            ),
          ),
          const SizedBox(height: 16),
          ...conversions.entries.map(
            (e) => _ConversionCard(label: e.key, value: e.value),
          ),
        ],
      ),
    );
  }
}

class _ConversionCard extends StatelessWidget {
  const _ConversionCard({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Card(
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(label, style: Theme.of(context).textTheme.labelSmall),
                    const SizedBox(height: 4),
                    SelectableText(
                      value,
                      style: Theme.of(context).textTheme.bodySmall
                          ?.copyWith(fontFamily: 'monospace'),
                    ),
                  ],
                ),
              ),
              IconButton(
                tooltip: 'Copy $label',
                icon: const Icon(Icons.copy),
                onPressed: value.isEmpty
                    ? null
                    : () {
                        Clipboard.setData(ClipboardData(text: value));
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(content: Text('$label copied!')),
                        );
                      },
              ),
            ],
          ),
        ),
      ),
    );
  }
}
