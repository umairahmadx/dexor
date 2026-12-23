import 'package:flutter/material.dart';

import '../../../core/widgets/shared_widgets.dart';
import '../color_converter/color_converter_screen.dart'
    show ColorValue, colorToHex, colorToRgb, parseColorValue;

class ExtractedColor {
  const ExtractedColor({
    required this.hex,
    required this.rgb,
    required this.count,
  });

  final String hex;
  final String rgb;
  final int count;

  String get reportLine => '$hex  $rgb  x$count';
}

final _cssColorPattern = RegExp(
  r'#(?:[0-9a-fA-F]{3,4}|[0-9a-fA-F]{6}|[0-9a-fA-F]{8})\b'
  r'|\b(?:rgba?|hsla?|hsva?)\s*\([^)]*\)',
  caseSensitive: false,
);

/// Extracts unique HEX, RGB, HSL, and HSV colors from CSS or HTML text,
/// normalizes them to HEX, and counts occurrences.
List<ExtractedColor> extractCssColors(String input) {
  if (input.length > 200000) {
    throw ArgumentError('CSS input must be at most 200000 characters.');
  }
  final counts = <String, int>{};
  final values = <String, ColorValue>{};
  for (final match in _cssColorPattern.allMatches(input)) {
    try {
      final color = parseColorValue(match.group(0)!);
      final hex = colorToHex(color);
      if (counts.containsKey(hex)) {
        counts[hex] = counts[hex]! + 1;
      } else {
        counts[hex] = 1;
        values[hex] = color;
      }
    } on FormatException {
      continue;
    }
  }
  final colors = <ExtractedColor>[
    for (final entry in counts.entries)
      ExtractedColor(
        hex: entry.key,
        rgb: colorToRgb(values[entry.key]!),
        count: entry.value,
      ),
  ];
  colors.sort((a, b) {
    final countComparison = b.count.compareTo(a.count);
    if (countComparison != 0) return countComparison;
    return a.hex.compareTo(b.hex);
  });
  return List<ExtractedColor>.unmodifiable(colors);
}

class CssColorExtractorScreen extends StatefulWidget {
  const CssColorExtractorScreen({super.key});

  @override
  State<CssColorExtractorScreen> createState() =>
      _CssColorExtractorScreenState();
}

class _CssColorExtractorScreenState extends State<CssColorExtractorScreen> {
  final _controller = TextEditingController(
    text:
        'body {\n'
        '  color: #1E88E5;\n'
        '  background: #FFFFFF;\n'
        '  border-color: rgb(30, 136, 229);\n'
        '}',
  );

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    var colors = const <ExtractedColor>[];
    String? error;
    try {
      colors = extractCssColors(_controller.text);
    } on ArgumentError catch (caught) {
      error = '${caught.message}';
    }
    final total = colors.fold<int>(0, (sum, color) => sum + color.count);
    return Scaffold(
      appBar: AppBar(title: const Text('CSS Color Extractor')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text(
            'Extract every HEX, RGB/RGBA, HSL/HSLA, and HSV/HSVA color from CSS '
            'or HTML, normalize duplicates, and count usage.',
            style: theme.textTheme.bodyMedium,
          ),
          const SizedBox(height: 16),
          TextField(
            controller: _controller,
            minLines: 8,
            maxLines: 16,
            onChanged: (_) => setState(() {}),
            style: const TextStyle(fontFamily: 'monospace'),
            decoration: const InputDecoration(
              labelText: 'CSS / HTML input',
              alignLabelWithHint: true,
              border: OutlineInputBorder(),
            ),
          ),
          if (error != null) ...[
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
                    'Extracted colors',
                    style: theme.textTheme.titleSmall?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 8),
                  if (colors.isEmpty)
                    Text(
                      'No supported color values found.',
                      style: theme.textTheme.bodySmall,
                    )
                  else
                    for (final color in colors)
                      Padding(
                        padding: const EdgeInsets.symmetric(vertical: 4),
                        child: Row(
                          children: [
                            Container(
                              width: 20,
                              height: 20,
                              decoration: BoxDecoration(
                                color: Color.fromARGB(
                                  255,
                                  int.parse(
                                    color.hex.substring(1, 3),
                                    radix: 16,
                                  ),
                                  int.parse(
                                    color.hex.substring(3, 5),
                                    radix: 16,
                                  ),
                                  int.parse(
                                    color.hex.substring(5, 7),
                                    radix: 16,
                                  ),
                                ),
                                border: Border.all(
                                  color: theme.colorScheme.outline,
                                ),
                                borderRadius: BorderRadius.circular(4),
                              ),
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: SelectableText(
                                color.reportLine,
                                style: const TextStyle(fontFamily: 'monospace'),
                              ),
                            ),
                          ],
                        ),
                      ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),
          ToolStatusBar(
            info: ['${colors.length} unique color(s)', '$total occurrence(s)'],
          ),
        ],
      ),
    );
  }
}
