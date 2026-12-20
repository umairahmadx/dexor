import 'package:flutter/material.dart';

import '../../../core/widgets/shared_widgets.dart';

class ReplaceResult {
  const ReplaceResult({required this.output, required this.replacements});

  final String output;
  final int replacements;
}

/// Finds and replaces text with literal, whole-word, or regex options.
ReplaceResult replaceText(
  String input,
  String find,
  String replacement, {
  bool caseSensitive = true,
  bool wholeWord = false,
  bool useRegex = false,
}) {
  if (find.isEmpty || input.isEmpty) {
    return ReplaceResult(output: input, replacements: 0);
  }
  final pattern = useRegex ? find : RegExp.escape(find);
  final wrapped = wholeWord ? '\\b(?:$pattern)\\b' : pattern;
  final regex = RegExp(wrapped, caseSensitive: caseSensitive);
  final matches = regex.allMatches(input).toList(growable: false);
  if (matches.isEmpty) {
    return ReplaceResult(output: input, replacements: 0);
  }
  final output = input.replaceAllMapped(
    regex,
    (match) => useRegex ? _expandReplacement(replacement, match) : replacement,
  );
  return ReplaceResult(output: output, replacements: matches.length);
}

String _expandReplacement(String template, Match match) {
  final buffer = StringBuffer();
  var index = 0;
  while (index < template.length) {
    final char = template[index];
    if (char == r'$' && index + 1 < template.length) {
      final next = template[index + 1];
      if (next == r'$') {
        buffer.write(r'$');
        index += 2;
        continue;
      }
      if (next == '&') {
        buffer.write(match.group(0) ?? '');
        index += 2;
        continue;
      }
      if (RegExp(r'\d').hasMatch(next)) {
        var end = index + 1;
        while (end < template.length && end < index + 3) {
          if (!RegExp(r'\d').hasMatch(template[end])) break;
          end++;
        }
        final groupNumber = int.tryParse(template.substring(index + 1, end));
        if (groupNumber != null && groupNumber <= match.groupCount) {
          buffer.write(match.group(groupNumber) ?? '');
          index = end;
          continue;
        }
      }
    }
    buffer.write(char);
    index++;
  }
  return buffer.toString();
}

class TextReplaceScreen extends StatefulWidget {
  const TextReplaceScreen({super.key});

  @override
  State<TextReplaceScreen> createState() => _TextReplaceScreenState();
}

class _TextReplaceScreenState extends State<TextReplaceScreen> {
  final _findController = TextEditingController();
  final _replaceController = TextEditingController();
  String _input = '';
  String _output = '';
  String _error = '';
  int _count = 0;
  bool _caseSensitive = false;
  bool _wholeWord = false;
  bool _useRegex = false;

  @override
  void dispose() {
    _findController.dispose();
    _replaceController.dispose();
    super.dispose();
  }

  void _apply() {
    try {
      final result = replaceText(
        _input,
        _findController.text,
        _replaceController.text,
        caseSensitive: _caseSensitive,
        wholeWord: _wholeWord,
        useRegex: _useRegex,
      );
      setState(() {
        _output = result.output;
        _count = result.replacements;
        _error = '';
      });
    } catch (error) {
      setState(() {
        _output = _input;
        _count = 0;
        _error = 'Invalid pattern: $error';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(
        title: const Text('Find & Replace'),
        actions: [
          if (_output.isNotEmpty) CopyButton(text: _output, label: 'Copy'),
        ],
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(12, 12, 12, 0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: _findController,
                        onChanged: (_) => _apply(),
                        decoration: const InputDecoration(
                          labelText: 'Find',
                          border: OutlineInputBorder(),
                          isDense: true,
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: TextField(
                        controller: _replaceController,
                        onChanged: (_) => _apply(),
                        decoration: const InputDecoration(
                          labelText: 'Replace with',
                          border: OutlineInputBorder(),
                          isDense: true,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  runSpacing: 4,
                  children: [
                    FilterChip(
                      label: const Text('Case sensitive'),
                      selected: _caseSensitive,
                      onSelected: (value) {
                        setState(() => _caseSensitive = value);
                        _apply();
                      },
                    ),
                    FilterChip(
                      label: const Text('Whole word'),
                      selected: _wholeWord,
                      onSelected: (value) {
                        setState(() => _wholeWord = value);
                        _apply();
                      },
                    ),
                    FilterChip(
                      label: const Text('Regular expression'),
                      selected: _useRegex,
                      onSelected: (value) {
                        setState(() => _useRegex = value);
                        _apply();
                      },
                    ),
                  ],
                ),
                if (_error.isNotEmpty)
                  Padding(
                    padding: const EdgeInsets.only(top: 8),
                    child: Text(
                      _error,
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: Colors.red,
                      ),
                    ),
                  ),
              ],
            ),
          ),
          Expanded(
            child: SplitPane(
              left: Padding(
                padding: const EdgeInsets.all(12),
                child: ThemedCodeEditor(
                  initialValue: _input,
                  onChanged: (value) {
                    _input = value;
                    _apply();
                  },
                  hint: 'Paste text to search...',
                  minLines: 10,
                ),
              ),
              right: Padding(
                padding: const EdgeInsets.all(12),
                child: ThemedCodeEditor(
                  initialValue: _output,
                  onChanged: (_) {},
                  readOnly: true,
                  hint: 'Replaced text will appear here',
                  minLines: 10,
                ),
              ),
            ),
          ),
          ToolStatusBar(
            info: [
              'Replacements: $_count',
              if (_error.isNotEmpty) 'Error',
            ],
          ),
        ],
      ),
    );
  }
}
