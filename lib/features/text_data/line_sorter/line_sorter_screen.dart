import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../../core/widgets/shared_widgets.dart';

enum LineSortMode {
  original,
  ascending,
  descending,
  lengthAscending,
  lengthDescending,
}

extension LineSortModeX on LineSortMode {
  String get label => switch (this) {
    LineSortMode.original => 'Original order',
    LineSortMode.ascending => 'A → Z',
    LineSortMode.descending => 'Z → A',
    LineSortMode.lengthAscending => 'Shortest first',
    LineSortMode.lengthDescending => 'Longest first',
  };
}

/// Transforms text lines with sorting, deduplication, filtering, and options.
String transformLines(
  String input, {
  LineSortMode mode = LineSortMode.original,
  bool caseSensitive = false,
  bool dedupe = false,
  bool removeEmpty = false,
  bool trim = false,
  bool reverse = false,
  bool numericAware = false,
  bool numberLines = false,
}) {
  if (input.isEmpty) return '';
  var lines = input.split(RegExp(r'\r\n|\r|\n'));
  if (lines.length > 1 && lines.last.isEmpty) {
    lines = lines.sublist(0, lines.length - 1);
  }
  if (trim) {
    lines = lines.map((line) => line.trim()).toList();
  }
  if (removeEmpty) {
    lines = lines.where((line) => line.trim().isNotEmpty).toList();
  }
  if (dedupe) {
    final seen = <String>{};
    lines = [
      for (final line in lines)
        if (seen.add(caseSensitive ? line : line.toLowerCase())) line,
    ];
  }

  double? parseNumber(String line) {
    if (!numericAware) return null;
    return double.tryParse(line.trim());
  }

  int compareStrings(String a, String b) {
    final left = caseSensitive ? a : a.toLowerCase();
    final right = caseSensitive ? b : b.toLowerCase();
    final result = left.compareTo(right);
    if (result != 0) return result;
    return caseSensitive ? 0 : a.compareTo(b);
  }

  if (mode != LineSortMode.original) {
    lines.sort((a, b) {
      switch (mode) {
        case LineSortMode.ascending:
          final aNumber = parseNumber(a);
          final bNumber = parseNumber(b);
          if (aNumber != null && bNumber != null) {
            final numeric = aNumber.compareTo(bNumber);
            if (numeric != 0) return numeric;
          } else if (aNumber != null) {
            return -1;
          } else if (bNumber != null) {
            return 1;
          }
          return compareStrings(a, b);
        case LineSortMode.descending:
          final aNumber = parseNumber(a);
          final bNumber = parseNumber(b);
          if (aNumber != null && bNumber != null) {
            final numeric = bNumber.compareTo(aNumber);
            if (numeric != 0) return numeric;
          } else if (aNumber != null) {
            return -1;
          } else if (bNumber != null) {
            return 1;
          }
          return compareStrings(b, a);
        case LineSortMode.lengthAscending:
          final length = a.length.compareTo(b.length);
          return length != 0 ? length : compareStrings(a, b);
        case LineSortMode.lengthDescending:
          final length = b.length.compareTo(a.length);
          return length != 0 ? length : compareStrings(a, b);
        case LineSortMode.original:
          return 0;
      }
    });
  }
  if (reverse) {
    lines = lines.reversed.toList();
  }
  if (numberLines) {
    final width = math.max(1, '${lines.length}'.length);
    lines = [
      for (var index = 0; index < lines.length; index++)
        '${(index + 1).toString().padLeft(width)}. ${lines[index]}',
    ];
  }
  return lines.join('\n');
}

class LineSorterScreen extends StatefulWidget {
  const LineSorterScreen({super.key});

  @override
  State<LineSorterScreen> createState() => _LineSorterScreenState();
}

class _LineSorterScreenState extends State<LineSorterScreen> {
  String _input = '';
  String _output = '';
  LineSortMode _mode = LineSortMode.ascending;
  bool _caseSensitive = false;
  bool _dedupe = true;
  bool _removeEmpty = true;
  bool _trim = true;
  bool _reverse = false;
  bool _numericAware = true;
  bool _numberLines = false;

  void _apply() {
    setState(() {
      _output = transformLines(
        _input,
        mode: _mode,
        caseSensitive: _caseSensitive,
        dedupe: _dedupe,
        removeEmpty: _removeEmpty,
        trim: _trim,
        reverse: _reverse,
        numericAware: _numericAware,
        numberLines: _numberLines,
      );
    });
  }

  @override
  Widget build(BuildContext context) {
    final inputCount = _input.isEmpty ? 0 : _input.split('\n').length;
    final outputCount = _output.isEmpty ? 0 : _output.split('\n').length;
    return Scaffold(
      appBar: AppBar(
        title: const Text('Line Sorter'),
        actions: [
          if (_output.isNotEmpty) CopyButton(text: _output, label: 'Copy'),
          IconButton(
            tooltip: 'Clear',
            onPressed: _input.isEmpty
                ? null
                : () {
                    setState(() {
                      _input = '';
                      _output = '';
                    });
                  },
            icon: const Icon(Icons.clear_all),
          ),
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
                      child: DropdownButtonFormField<LineSortMode>(
                        initialValue: _mode,
                        decoration: const InputDecoration(
                          labelText: 'Sort order',
                          border: OutlineInputBorder(),
                          isDense: true,
                        ),
                        items: [
                          for (final mode in LineSortMode.values)
                            DropdownMenuItem(
                              value: mode,
                              child: Text(mode.label),
                            ),
                        ],
                        onChanged: (value) {
                          setState(
                            () => _mode = value ?? LineSortMode.original,
                          );
                          _apply();
                        },
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  runSpacing: 4,
                  children: [
                    _OptionChip(
                      label: 'Case sensitive',
                      value: _caseSensitive,
                      onChanged: (v) {
                        setState(() => _caseSensitive = v);
                        _apply();
                      },
                    ),
                    _OptionChip(
                      label: 'Remove duplicates',
                      value: _dedupe,
                      onChanged: (v) {
                        setState(() => _dedupe = v);
                        _apply();
                      },
                    ),
                    _OptionChip(
                      label: 'Remove empty',
                      value: _removeEmpty,
                      onChanged: (v) {
                        setState(() => _removeEmpty = v);
                        _apply();
                      },
                    ),
                    _OptionChip(
                      label: 'Trim whitespace',
                      value: _trim,
                      onChanged: (v) {
                        setState(() => _trim = v);
                        _apply();
                      },
                    ),
                    _OptionChip(
                      label: 'Numeric-aware',
                      value: _numericAware,
                      onChanged: (v) {
                        setState(() => _numericAware = v);
                        _apply();
                      },
                    ),
                    _OptionChip(
                      label: 'Reverse',
                      value: _reverse,
                      onChanged: (v) {
                        setState(() => _reverse = v);
                        _apply();
                      },
                    ),
                    _OptionChip(
                      label: 'Number lines',
                      value: _numberLines,
                      onChanged: (v) {
                        setState(() => _numberLines = v);
                        _apply();
                      },
                    ),
                  ],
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
                  hint: 'Paste lines here...',
                  minLines: 10,
                ),
              ),
              right: Padding(
                padding: const EdgeInsets.all(12),
                child: ThemedCodeEditor(
                  initialValue: _output,
                  onChanged: (_) {},
                  readOnly: true,
                  hint: 'Processed lines will appear here',
                  minLines: 10,
                ),
              ),
            ),
          ),
          ToolStatusBar(
            info: ['Input lines: $inputCount', 'Output lines: $outputCount'],
          ),
        ],
      ),
    );
  }
}

class _OptionChip extends StatelessWidget {
  const _OptionChip({
    required this.label,
    required this.value,
    required this.onChanged,
  });

  final String label;
  final bool value;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    return FilterChip(
      label: Text(label),
      selected: value,
      onSelected: onChanged,
    );
  }
}
