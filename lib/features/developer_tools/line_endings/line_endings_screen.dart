import 'package:flutter/material.dart';

import '../../../core/widgets/shared_widgets.dart';

enum LineEndingStyle { lf, crlf, cr }

extension LineEndingStyleInfo on LineEndingStyle {
  String get label => switch (this) {
    LineEndingStyle.lf => 'LF',
    LineEndingStyle.crlf => 'CRLF',
    LineEndingStyle.cr => 'CR',
  };

  String get sequence => switch (this) {
    LineEndingStyle.lf => '\n',
    LineEndingStyle.crlf => '\r\n',
    LineEndingStyle.cr => '\r',
  };
}

class LineEndingStats {
  const LineEndingStats({
    required this.crlfCount,
    required this.lfCount,
    required this.crCount,
  });

  final int crlfCount;
  final int lfCount;
  final int crCount;

  int get totalLineEndings => crlfCount + lfCount + crCount;

  int get distinctStyles =>
      (crlfCount > 0 ? 1 : 0) + (lfCount > 0 ? 1 : 0) + (crCount > 0 ? 1 : 0);

  bool get isMixed => distinctStyles > 1;

  String get styleLabel {
    if (totalLineEndings == 0) return 'None';
    if (isMixed) return 'Mixed';
    if (crlfCount > 0) return 'CRLF';
    if (lfCount > 0) return 'LF';
    return 'CR';
  }
}

LineEndingStats analyzeLineEndings(String input) {
  var crlf = 0;
  var lf = 0;
  var cr = 0;
  for (var i = 0; i < input.length; i++) {
    final code = input.codeUnitAt(i);
    if (code == 13) {
      if (i + 1 < input.length && input.codeUnitAt(i + 1) == 10) {
        crlf++;
        i++;
      } else {
        cr++;
      }
    } else if (code == 10) {
      lf++;
    }
  }
  return LineEndingStats(crlfCount: crlf, lfCount: lf, crCount: cr);
}

String convertLineEndings(String input, LineEndingStyle style) {
  final normalized = input.replaceAll('\r\n', '\n').replaceAll('\r', '\n');
  return normalized.replaceAll('\n', style.sequence);
}

class LineEndingConverterScreen extends StatefulWidget {
  const LineEndingConverterScreen({super.key});

  @override
  State<LineEndingConverterScreen> createState() =>
      _LineEndingConverterScreenState();
}

class _LineEndingConverterScreenState extends State<LineEndingConverterScreen> {
  final _inputController = TextEditingController();
  LineEndingStyle _target = LineEndingStyle.lf;

  @override
  void dispose() {
    _inputController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final input = _inputController.text;
    final stats = analyzeLineEndings(input);
    final converted = input.isEmpty ? '' : convertLineEndings(input, _target);
    final status = input.isEmpty
        ? 'Ready'
        : 'Detected ${stats.styleLabel} · ${stats.totalLineEndings} line ending(s)';
    return Scaffold(
      appBar: AppBar(title: const Text('Line Ending Converter')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text(
            'Detect mixed LF, CRLF, and CR line endings and normalise text to '
            'one consistent style.',
            style: theme.textTheme.bodyMedium,
          ),
          const SizedBox(height: 16),
          TextField(
            controller: _inputController,
            minLines: 6,
            maxLines: 12,
            onChanged: (_) => setState(() {}),
            style: const TextStyle(fontFamily: 'monospace'),
            decoration: const InputDecoration(
              labelText: 'Text input',
              hintText: 'Paste or type text with any line endings…',
              alignLabelWithHint: true,
              border: OutlineInputBorder(),
            ),
          ),
          const SizedBox(height: 12),
          DropdownButtonFormField<LineEndingStyle>(
            isExpanded: true,
            initialValue: _target,
            decoration: const InputDecoration(
              labelText: 'Convert to',
              border: OutlineInputBorder(),
            ),
            items: LineEndingStyle.values
                .map(
                  (style) =>
                      DropdownMenuItem(value: style, child: Text(style.label)),
                )
                .toList(),
            onChanged: (value) =>
                setState(() => _target = value ?? LineEndingStyle.lf),
          ),
          const SizedBox(height: 12),
          if (input.isNotEmpty)
            Card(
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Detected: ${stats.styleLabel}',
                      style: theme.textTheme.labelLarge,
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'CRLF: ${stats.crlfCount} · LF: ${stats.lfCount} · '
                      'CR: ${stats.crCount}',
                      style: theme.textTheme.bodySmall,
                    ),
                  ],
                ),
              ),
            ),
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
                          'Converted text',
                          style: theme.textTheme.titleSmall?.copyWith(
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                      CopyButton(text: converted),
                    ],
                  ),
                  const SizedBox(height: 8),
                  ThemedCodeEditor(
                    initialValue: converted,
                    onChanged: (_) {},
                    readOnly: true,
                    minLines: 6,
                    maxLines: 12,
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),
          ToolStatusBar(info: [status]),
        ],
      ),
    );
  }
}
