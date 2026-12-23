import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../../core/widgets/shared_widgets.dart';

class LineRangeResult {
  const LineRangeResult({
    required this.output,
    required this.totalLines,
    required this.selectedLines,
    required this.startLine,
    required this.endLine,
  });

  final String output;
  final int totalLines;
  final int selectedLines;
  final int startLine;
  final int endLine;
}

List<String> _splitInputLines(String input) {
  if (input.isEmpty) return [];
  final normalized = input.replaceAll('\r\n', '\n').replaceAll('\r', '\n');
  final lines = normalized.split('\n');
  if (normalized.endsWith('\n')) lines.removeLast();
  return lines;
}

/// Extracts or removes 1-based lines in [startLine]..[endLine] with [step].
LineRangeResult extractLineRange(
  String input, {
  required int startLine,
  required int endLine,
  int step = 1,
  String mode = 'keep',
  bool numberLines = false,
}) {
  if (input.length > 500000) {
    throw ArgumentError('Input must be 500,000 characters or fewer.');
  }
  if (mode != 'keep' && mode != 'remove') {
    throw ArgumentError("Mode must be 'keep' or 'remove'.");
  }
  if (startLine < 1) {
    throw ArgumentError('Start line must be 1 or greater.');
  }
  if (endLine < startLine) {
    throw ArgumentError(
      'End line must be greater than or equal to start line.',
    );
  }
  if (step < 1 || step > 1000000) {
    throw ArgumentError('Step must be between 1 and 1,000,000.');
  }
  final lines = _splitInputLines(input);
  final clampedEnd = math.min(endLine, lines.length);
  final selectedIndexes = <int>{};
  if (startLine <= clampedEnd) {
    for (var line = startLine; line <= clampedEnd; line += step) {
      selectedIndexes.add(line - 1);
    }
  }
  final outputLines = <String>[];
  if (mode == 'keep') {
    final ordered = selectedIndexes.toList()..sort();
    for (final index in ordered) {
      outputLines.add(
        numberLines ? '${index + 1}: ${lines[index]}' : lines[index],
      );
    }
  } else {
    for (var index = 0; index < lines.length; index++) {
      if (selectedIndexes.contains(index)) continue;
      outputLines.add(
        numberLines ? '${index + 1}: ${lines[index]}' : lines[index],
      );
    }
  }
  return LineRangeResult(
    output: outputLines.join('\n'),
    totalLines: lines.length,
    selectedLines: selectedIndexes.length,
    startLine: startLine,
    endLine: endLine,
  );
}

class LineRangeExtractorScreen extends StatefulWidget {
  const LineRangeExtractorScreen({super.key});

  @override
  State<LineRangeExtractorScreen> createState() =>
      _LineRangeExtractorScreenState();
}

class _LineRangeExtractorScreenState extends State<LineRangeExtractorScreen> {
  final _inputController = TextEditingController(
    text: 'alpha\nbeta\ngamma\ndelta\nepsilon\nzeta',
  );
  final _startController = TextEditingController(text: '2');
  final _endController = TextEditingController(text: '4');
  final _stepController = TextEditingController(text: '1');
  String _mode = 'keep';
  bool _numberLines = false;

  @override
  void dispose() {
    _inputController.dispose();
    _startController.dispose();
    _endController.dispose();
    _stepController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    var result = const LineRangeResult(
      output: '',
      totalLines: 0,
      selectedLines: 0,
      startLine: 1,
      endLine: 1,
    );
    var error = '';
    try {
      final start = int.tryParse(_startController.text.trim());
      final end = int.tryParse(_endController.text.trim());
      final step = int.tryParse(_stepController.text.trim());
      if (start == null) {
        throw const FormatException('Start line must be a whole number.');
      }
      if (end == null) {
        throw const FormatException('End line must be a whole number.');
      }
      if (step == null) {
        throw const FormatException('Step must be a whole number.');
      }
      result = extractLineRange(
        _inputController.text,
        startLine: start,
        endLine: end,
        step: step,
        mode: _mode,
        numberLines: _numberLines,
      );
    } on FormatException catch (exception) {
      error = exception.message;
    } on ArgumentError catch (exception) {
      error = '${exception.message}';
    }
    return Scaffold(
      appBar: AppBar(title: const Text('Line Range Extractor')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text(
            'Extract or remove a 1-based range of lines with an optional step, '
            'and keep original line numbers when extracting.',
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
              DropdownMenuItem(value: 'keep', child: Text('Keep range')),
              DropdownMenuItem(value: 'remove', child: Text('Remove range')),
            ],
            onChanged: (value) => setState(() => _mode = value ?? 'keep'),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _inputController,
            minLines: 5,
            maxLines: 10,
            onChanged: (_) => setState(() {}),
            style: const TextStyle(fontFamily: 'monospace'),
            decoration: const InputDecoration(
              labelText: 'Text input',
              helperText: 'One item per line.',
              alignLabelWithHint: true,
              border: OutlineInputBorder(),
            ),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: TextField(
                  controller: _startController,
                  keyboardType: TextInputType.number,
                  onChanged: (_) => setState(() {}),
                  decoration: const InputDecoration(
                    labelText: 'Start line',
                    helperText: '1-based.',
                    border: OutlineInputBorder(),
                    isDense: true,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: TextField(
                  controller: _endController,
                  keyboardType: TextInputType.number,
                  onChanged: (_) => setState(() {}),
                  decoration: const InputDecoration(
                    labelText: 'End line',
                    border: OutlineInputBorder(),
                    isDense: true,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: TextField(
                  controller: _stepController,
                  keyboardType: TextInputType.number,
                  onChanged: (_) => setState(() {}),
                  decoration: const InputDecoration(
                    labelText: 'Step',
                    border: OutlineInputBorder(),
                    isDense: true,
                  ),
                ),
              ),
            ],
          ),
          if (_mode == 'keep')
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: const Text('Number extracted lines'),
              subtitle: const Text(
                'Prefix each line with its original number.',
              ),
              value: _numberLines,
              onChanged: (value) => setState(() => _numberLines = value),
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
                          _mode == 'keep'
                              ? 'Extracted lines'
                              : 'Remaining lines',
                          style: theme.textTheme.titleSmall?.copyWith(
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                      CopyButton(text: result.output),
                    ],
                  ),
                  const SizedBox(height: 8),
                  ThemedCodeEditor(
                    initialValue: result.output,
                    onChanged: (_) {},
                    readOnly: true,
                    minLines: 6,
                    maxLines: 16,
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),
          ToolStatusBar(
            info: [
              '${result.totalLines} total line(s)',
              '${result.selectedLines} matched',
              '${result.startLine}–${result.endLine}',
            ],
          ),
        ],
      ),
    );
  }
}
