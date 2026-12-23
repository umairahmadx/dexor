import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../../core/widgets/shared_widgets.dart';

class PaletteColor {
  const PaletteColor({
    required this.r,
    required this.g,
    required this.b,
    required this.hex,
  });

  final int r;
  final int g;
  final int b;
  final String hex;

  String get label => '#$hex';
}

class ContrastPair {
  const ContrastPair({
    required this.first,
    required this.second,
    required this.ratio,
  });

  final PaletteColor first;
  final PaletteColor second;
  final double ratio;

  bool get passesAaNormal => ratio >= 4.5;
  bool get passesAaLarge => ratio >= 3.0;
  bool get passesAaa => ratio >= 7.0;
}

PaletteColor parsePaletteColor(String input) {
  var clean = input.trim().replaceFirst(RegExp(r'^#'), '').toUpperCase();
  if (clean.length == 3) {
    clean = clean.split('').map((char) => '$char$char').join();
  }
  if (!RegExp(r'^[0-9A-F]{6}$').hasMatch(clean)) {
    throw FormatException('Invalid hex color "$input". Use #RGB or #RRGGBB.');
  }
  return PaletteColor(
    r: int.parse(clean.substring(0, 2), radix: 16),
    g: int.parse(clean.substring(2, 4), radix: 16),
    b: int.parse(clean.substring(4, 6), radix: 16),
    hex: clean,
  );
}

/// Parses newline- or comma-separated hex colors and removes duplicates.
List<PaletteColor> parsePalette(String input) {
  if (input.length > 20000) {
    throw ArgumentError('Palette input must be 20,000 characters or fewer.');
  }
  final rawTokens = input.split(RegExp(r'[\n,]+'));
  final colors = <PaletteColor>[];
  final seen = <String>{};
  for (final token in rawTokens) {
    final trimmed = token.trim();
    if (trimmed.isEmpty) continue;
    final color = parsePaletteColor(trimmed);
    if (seen.add(color.hex)) colors.add(color);
    if (colors.length > 64) {
      throw ArgumentError('Palette can contain at most 64 colors.');
    }
  }
  if (colors.length < 2) {
    throw const FormatException('Enter at least two distinct colors.');
  }
  return colors;
}

double _linearizeChannel(int channel) {
  final value = channel.clamp(0, 255) / 255;
  if (value <= 0.03928) return value / 12.92;
  return math.pow((value + 0.055) / 1.055, 2.4).toDouble();
}

double relativeLuminance(PaletteColor color) {
  return 0.2126 * _linearizeChannel(color.r) +
      0.7152 * _linearizeChannel(color.g) +
      0.0722 * _linearizeChannel(color.b);
}

double contrastRatio(PaletteColor first, PaletteColor second) {
  final firstLuminance = relativeLuminance(first);
  final secondLuminance = relativeLuminance(second);
  final lighter = math.max(firstLuminance, secondLuminance);
  final darker = math.min(firstLuminance, secondLuminance);
  return (lighter + 0.05) / (darker + 0.05);
}

/// Returns every unique color pair sorted by descending contrast ratio.
List<ContrastPair> auditPaletteContrast(List<PaletteColor> colors) {
  if (colors.length < 2) {
    throw ArgumentError('At least two colors are required.');
  }
  final pairs = <ContrastPair>[];
  for (var first = 0; first < colors.length; first++) {
    for (var second = first + 1; second < colors.length; second++) {
      pairs.add(
        ContrastPair(
          first: colors[first],
          second: colors[second],
          ratio: contrastRatio(colors[first], colors[second]),
        ),
      );
    }
  }
  pairs.sort((a, b) => b.ratio.compareTo(a.ratio));
  return pairs;
}

class PaletteContrastScreen extends StatefulWidget {
  const PaletteContrastScreen({super.key});

  @override
  State<PaletteContrastScreen> createState() => _PaletteContrastScreenState();
}

class _PaletteContrastScreenState extends State<PaletteContrastScreen> {
  final _paletteController = TextEditingController(
    text: '#FFFFFF\n#000000\n#1E40AF\n#F59E0B',
  );

  @override
  void dispose() {
    _paletteController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    var colors = const <PaletteColor>[];
    var pairs = const <ContrastPair>[];
    var error = '';
    try {
      colors = parsePalette(_paletteController.text);
      pairs = auditPaletteContrast(colors);
    } on FormatException catch (exception) {
      error = exception.message;
    } on ArgumentError catch (exception) {
      error = '${exception.message}';
    }
    final report = pairs
        .map(
          (pair) =>
              '${pair.first.label} vs ${pair.second.label}: '
              '${pair.ratio.toStringAsFixed(2)}:1 '
              'AA=${pair.passesAaNormal ? 'pass' : 'fail'} '
              'AAA=${pair.passesAaa ? 'pass' : 'fail'}',
        )
        .join('\n');
    final aaPass = pairs.where((pair) => pair.passesAaNormal).length;
    return Scaffold(
      appBar: AppBar(title: const Text('Palette Contrast Auditor')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text(
            'Audit every unique pair in a color palette for WCAG AA/AAA '
            'contrast compliance and find the safest foreground/background pairs.',
            style: theme.textTheme.bodyMedium,
          ),
          const SizedBox(height: 16),
          TextField(
            controller: _paletteController,
            minLines: 5,
            maxLines: 10,
            onChanged: (_) => setState(() {}),
            style: const TextStyle(fontFamily: 'monospace'),
            decoration: const InputDecoration(
              labelText: 'Palette colors',
              hintText: '#FFFFFF\n#000000',
              helperText:
                  'One #RGB or #RRGGBB color per line (or comma-separated).',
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
                          'Contrast pairs',
                          style: theme.textTheme.titleSmall?.copyWith(
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                      CopyButton(text: report),
                    ],
                  ),
                  const SizedBox(height: 8),
                  if (pairs.isEmpty)
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 12),
                      child: Text(
                        'Enter at least two valid colors to audit pairs.',
                        style: theme.textTheme.bodySmall,
                      ),
                    )
                  else
                    for (final pair in pairs) ...[
                      Padding(
                        padding: const EdgeInsets.symmetric(vertical: 6),
                        child: Row(
                          children: [
                            Container(
                              width: 28,
                              height: 28,
                              decoration: BoxDecoration(
                                color: Color.fromARGB(
                                  255,
                                  pair.first.r,
                                  pair.first.g,
                                  pair.first.b,
                                ),
                                borderRadius: BorderRadius.circular(6),
                              ),
                            ),
                            const SizedBox(width: 4),
                            Container(
                              width: 28,
                              height: 28,
                              decoration: BoxDecoration(
                                color: Color.fromARGB(
                                  255,
                                  pair.second.r,
                                  pair.second.g,
                                  pair.second.b,
                                ),
                                borderRadius: BorderRadius.circular(6),
                              ),
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                '${pair.first.hex} / ${pair.second.hex}',
                                style: const TextStyle(fontFamily: 'monospace'),
                              ),
                            ),
                            Column(
                              crossAxisAlignment: CrossAxisAlignment.end,
                              children: [
                                Text(
                                  '${pair.ratio.toStringAsFixed(2)}:1',
                                  style: theme.textTheme.labelLarge,
                                ),
                                Text(
                                  pair.passesAaa
                                      ? 'AAA'
                                      : pair.passesAaNormal
                                      ? 'AA'
                                      : pair.passesAaLarge
                                      ? 'AA Large'
                                      : 'Fail',
                                  style: theme.textTheme.bodySmall?.copyWith(
                                    color: pair.passesAaNormal
                                        ? Colors.green
                                        : theme.colorScheme.error,
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ],
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),
          ToolStatusBar(
            info: [
              '${colors.length} color(s)',
              '${pairs.length} pair(s)',
              '$aaPass AA pass',
            ],
          ),
        ],
      ),
    );
  }
}
