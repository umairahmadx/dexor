import 'package:flutter/material.dart';

import '../../../core/widgets/shared_widgets.dart';

const Map<int, String> _confusables = {
  // Cyrillic uppercase lookalikes.
  0x0410: 'A',
  0x0412: 'B',
  0x0415: 'E',
  0x041A: 'K',
  0x041C: 'M',
  0x041D: 'H',
  0x041E: 'O',
  0x0420: 'P',
  0x0421: 'C',
  0x0422: 'T',
  0x0423: 'Y',
  0x0425: 'X',
  0x0405: 'S',
  0x0406: 'I',
  0x0408: 'J',
  // Cyrillic lowercase lookalikes.
  0x0430: 'a',
  0x0432: 'b',
  0x0435: 'e',
  0x043A: 'k',
  0x043C: 'm',
  0x043D: 'h',
  0x043E: 'o',
  0x043F: 'n',
  0x0440: 'p',
  0x0441: 'c',
  0x0442: 't',
  0x0443: 'y',
  0x0445: 'x',
  0x0455: 's',
  0x0456: 'i',
  0x0458: 'j',
  // Greek uppercase lookalikes.
  0x0391: 'A',
  0x0392: 'B',
  0x0395: 'E',
  0x0396: 'Z',
  0x0397: 'H',
  0x0399: 'I',
  0x039A: 'K',
  0x039C: 'M',
  0x039D: 'N',
  0x039F: 'O',
  0x03A1: 'P',
  0x03A4: 'T',
  0x03A5: 'Y',
  0x03A7: 'X',
  // Greek lowercase lookalikes.
  0x03B1: 'a',
  0x03B9: 'i',
  0x03BA: 'k',
  0x03BD: 'v',
  0x03BF: 'o',
  0x03C1: 'p',
  0x03C5: 'u',
  0x03C7: 'x',
  // Latin letter lookalikes.
  0x0251: 'a',
  0x0261: 'g',
  0x026A: 'i',
  0x026F: 'w',
  0x0275: 'o',
};

String? _scriptOf(int rune) {
  if ((rune >= 0x41 && rune <= 0x5A) ||
      (rune >= 0x61 && rune <= 0x7A) ||
      (rune >= 0x00C0 && rune <= 0x02AF) ||
      (rune >= 0x1E00 && rune <= 0x1EFF)) {
    return 'Latin';
  }
  if (rune >= 0x0400 && rune <= 0x052F) return 'Cyrillic';
  if ((rune >= 0x0370 && rune <= 0x03FF) ||
      (rune >= 0x1F00 && rune <= 0x1FFF)) {
    return 'Greek';
  }
  if ((rune >= 0x0590 && rune <= 0x05FF) ||
      (rune >= 0x0600 && rune <= 0x06FF) ||
      (rune >= 0x0900 && rune <= 0x097F) ||
      (rune >= 0x0E00 && rune <= 0x0E7F) ||
      (rune >= 0x3040 && rune <= 0x30FF) ||
      (rune >= 0x4E00 && rune <= 0x9FFF) ||
      (rune >= 0xAC00 && rune <= 0xD7AF)) {
    return 'Other';
  }
  return null;
}

/// One character that resembles another script's letter.
class ConfusableFinding {
  const ConfusableFinding({
    required this.character,
    required this.codePoint,
    required this.index,
    required this.script,
    required this.lookalike,
  });

  final String character;
  final int codePoint;
  final int index;
  final String script;
  final String lookalike;

  String get codePointHex =>
      'U+${codePoint.toRadixString(16).padLeft(4, '0').toUpperCase()}';

  String get message =>
      '$script "$character" ($codePointHex) resembles "$lookalike".';
}

/// The result of inspecting text for homoglyphs and mixed scripts.
class ConfusableReport {
  const ConfusableReport({
    required this.text,
    required this.skeleton,
    required this.findings,
    required this.scripts,
  });

  final String text;
  final String skeleton;
  final List<ConfusableFinding> findings;
  final List<String> scripts;

  bool get hasMixedScripts =>
      scripts.contains('Latin') &&
      (scripts.contains('Cyrillic') || scripts.contains('Greek'));

  bool get isSuspicious => findings.isNotEmpty || hasMixedScripts;

  String get risk {
    if (findings.isNotEmpty) return hasMixedScripts ? 'high' : 'medium';
    if (hasMixedScripts) return 'medium';
    return 'low';
  }

  String get riskLabel => switch (risk) {
    'high' => 'High risk',
    'medium' => 'Medium risk',
    _ => 'Low risk',
  };
}

/// Analyzes text for confusable characters and mixed Latin/Cyrillic/Greek scripts.
ConfusableReport analyzeConfusables(String input) {
  if (input.length > 100000) {
    throw ArgumentError('Input must be at most 100000 characters.');
  }
  final skeleton = StringBuffer();
  final findings = <ConfusableFinding>[];
  final scriptSet = <String>{};
  final runes = input.runes.toList();
  for (var index = 0; index < runes.length; index++) {
    final rune = runes[index];
    final character = String.fromCharCode(rune);
    final script = _scriptOf(rune);
    if (script != null) scriptSet.add(script);
    final lookalike = _confusables[rune];
    if (lookalike != null) {
      findings.add(
        ConfusableFinding(
          character: character,
          codePoint: rune,
          index: index,
          script: script ?? 'Unknown',
          lookalike: lookalike,
        ),
      );
      skeleton.write(lookalike);
    } else {
      skeleton.write(character);
    }
  }
  final scripts = scriptSet.toList()..sort();
  return ConfusableReport(
    text: input,
    skeleton: skeleton.toString(),
    findings: List<ConfusableFinding>.unmodifiable(findings),
    scripts: List<String>.unmodifiable(scripts),
  );
}

class ConfusableDetectorScreen extends StatefulWidget {
  const ConfusableDetectorScreen({super.key});

  @override
  State<ConfusableDetectorScreen> createState() =>
      _ConfusableDetectorScreenState();
}

class _ConfusableDetectorScreenState extends State<ConfusableDetectorScreen> {
  final _controller = TextEditingController(text: 'p\u0430ypal.com');

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    ConfusableReport? report;
    var error = '';
    try {
      report = analyzeConfusables(_controller.text);
    } on ArgumentError catch (caught) {
      error = '${caught.message}';
    }
    final risk = report?.risk ?? 'low';
    final accent = switch (risk) {
      'high' => theme.colorScheme.error,
      'medium' => theme.colorScheme.tertiary,
      _ => theme.colorScheme.primary,
    };
    final details = report == null
        ? ''
        : [
            'Risk: ${report.riskLabel}',
            'Scripts: ${report.scripts.isEmpty ? 'None' : report.scripts.join(', ')}',
            'Mixed scripts: ${report.hasMixedScripts ? 'Yes' : 'No'}',
            'ASCII skeleton: ${report.skeleton.isEmpty ? '(empty)' : report.skeleton}',
            if (report.findings.isNotEmpty) ...[
              'Findings (${report.findings.length}):',
              for (final finding in report.findings)
                '  ${finding.message} (position ${finding.index})',
            ],
          ].join('\n');
    return Scaffold(
      appBar: AppBar(title: const Text('Unicode Confusable Detector')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text(
            'Detect homoglyph characters and mixed Latin, Cyrillic, or Greek '
            'scripts that can disguise domains and usernames.',
            style: theme.textTheme.bodyMedium,
          ),
          const SizedBox(height: 16),
          TextField(
            controller: _controller,
            minLines: 3,
            maxLines: 6,
            onChanged: (_) => setState(() {}),
            style: const TextStyle(fontFamily: 'monospace', fontSize: 14),
            decoration: const InputDecoration(
              labelText: 'Text or domain to inspect',
              alignLabelWithHint: true,
              border: OutlineInputBorder(),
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
                          'Confusable analysis',
                          style: theme.textTheme.titleSmall?.copyWith(
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                      CopyButton(text: details),
                    ],
                  ),
                  const SizedBox(height: 8),
                  if (report != null) ...[
                    Text(
                      report.riskLabel,
                      style: theme.textTheme.titleMedium?.copyWith(
                        color: accent,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 8),
                    SelectableText(
                      details,
                      style: const TextStyle(
                        fontFamily: 'monospace',
                        fontSize: 12,
                      ),
                    ),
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
