import 'package:flutter/material.dart';

import '../color_converter/color_converter_screen.dart'
    show ColorValue, colorToHex, parseColorValue;

enum PaletteVisionType { protanopia, deuteranopia, tritanopia, achromatopsia }

String paletteVisionLabel(PaletteVisionType type) => switch (type) {
  PaletteVisionType.protanopia => 'Protanopia',
  PaletteVisionType.deuteranopia => 'Deuteranopia',
  PaletteVisionType.tritanopia => 'Tritanopia',
  PaletteVisionType.achromatopsia => 'Achromatopsia',
};

const _paletteMatrices = <PaletteVisionType, List<List<double>>>{
  PaletteVisionType.protanopia: [
    [0.567, 0.433, 0.0],
    [0.558, 0.442, 0.0],
    [0.0, 0.242, 0.758],
  ],
  PaletteVisionType.deuteranopia: [
    [0.625, 0.375, 0.0],
    [0.7, 0.3, 0.0],
    [0.0, 0.3, 0.7],
  ],
  PaletteVisionType.tritanopia: [
    [0.95, 0.05, 0.0],
    [0.0, 0.433, 0.567],
    [0.0, 0.475, 0.525],
  ],
  PaletteVisionType.achromatopsia: [
    [0.2126, 0.7152, 0.0722],
    [0.2126, 0.7152, 0.0722],
    [0.2126, 0.7152, 0.0722],
  ],
};

ColorValue _simulateColor(ColorValue color, PaletteVisionType type) {
  final matrix = _paletteMatrices[type]!;
  int channel(int row) {
    final value =
        matrix[row][0] * color.r +
        matrix[row][1] * color.g +
        matrix[row][2] * color.b;
    return value.round().clamp(0, 255).toInt();
  }

  return ColorValue(channel(0), channel(1), channel(2));
}

/// Simulates how a single color appears under a color vision deficiency.
String simulateColorVisionHex(String colorInput, PaletteVisionType type) {
  final color = parseColorValue(colorInput);
  return colorToHex(_simulateColor(color, type));
}

class PaletteVisionRow {
  const PaletteVisionRow({required this.original, required this.simulated});

  final String original;
  final Map<PaletteVisionType, String> simulated;
}

List<String> _splitPaletteColors(String input) {
  final tokens = <String>[];
  final current = StringBuffer();
  var parens = 0;
  void flush() {
    final token = current.toString().trim();
    if (token.isNotEmpty) tokens.add(token);
    current.clear();
  }

  for (final rune in input.runes) {
    final char = String.fromCharCode(rune);
    if (char == '(') parens++;
    if (char == ')' && parens > 0) parens--;
    if (parens == 0 &&
        (char == '\n' || char == '\r' || char == ',' || char == ';')) {
      flush();
    } else {
      current.write(char);
    }
  }
  flush();
  return tokens;
}

/// Simulates every color in a palette under all supported vision deficiencies.
List<PaletteVisionRow> simulateColorPalette(String input) {
  if (input.length > 20000) {
    throw ArgumentError('Palette input must be at most 20000 characters.');
  }
  final tokens = _splitPaletteColors(input);
  if (tokens.length > 64) {
    throw ArgumentError('Palette may contain at most 64 colors.');
  }
  final rows = <PaletteVisionRow>[];
  for (final token in tokens) {
    final ColorValue color;
    try {
      color = parseColorValue(token);
    } on FormatException {
      throw FormatException('Invalid palette color "$token".');
    }
    final simulated = <PaletteVisionType, String>{};
    for (final type in PaletteVisionType.values) {
      simulated[type] = colorToHex(_simulateColor(color, type));
    }
    rows.add(
      PaletteVisionRow(original: colorToHex(color), simulated: simulated),
    );
  }
  return List<PaletteVisionRow>.unmodifiable(rows);
}

Color _swatchColor(String hex) {
  final value = int.parse(hex.substring(1), radix: 16);
  return Color.fromARGB(
    255,
    (value >> 16) & 0xFF,
    (value >> 8) & 0xFF,
    value & 0xFF,
  );
}

class ColorBlindPaletteScreen extends StatefulWidget {
  const ColorBlindPaletteScreen({super.key});

  @override
  State<ColorBlindPaletteScreen> createState() =>
      _ColorBlindPaletteScreenState();
}

class _ColorBlindPaletteScreenState extends State<ColorBlindPaletteScreen> {
  final _controller = TextEditingController(
    text: '#E63946\n#2A9D8F\n#F4A261\n#E9C46A',
  );

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    var rows = const <PaletteVisionRow>[];
    var error = '';
    try {
      rows = simulateColorPalette(_controller.text);
    } on FormatException catch (caught) {
      error = caught.message;
    } on ArgumentError catch (caught) {
      error = '${caught.message}';
    }
    return Scaffold(
      appBar: AppBar(title: const Text('Color Blindness Palette Simulator')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text(
            'Preview HEX/RGB/HSL/HSV palette colors under protanopia, '
            'deuteranopia, tritanopia, and achromatopsia simulations.',
            style: theme.textTheme.bodyMedium,
          ),
          const SizedBox(height: 16),
          TextField(
            controller: _controller,
            minLines: 5,
            maxLines: 12,
            onChanged: (_) => setState(() {}),
            style: const TextStyle(fontFamily: 'monospace'),
            decoration: const InputDecoration(
              labelText: 'Palette colors',
              helperText:
                  'Separate colors with newlines, commas, or semicolons. One color per item.',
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
                  Text(
                    'Color blindness simulation',
                    style: theme.textTheme.titleSmall?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 8),
                  if (rows.isEmpty)
                    Text(
                      'Enter palette colors to simulate.',
                      style: theme.textTheme.bodySmall,
                    )
                  else
                    for (final row in rows) ...[
                      const SizedBox(height: 8),
                      Row(
                        children: [
                          _Swatch(color: _swatchColor(row.original)),
                          const SizedBox(width: 8),
                          SelectableText(
                            row.original,
                            style: const TextStyle(fontFamily: 'monospace'),
                          ),
                        ],
                      ),
                      for (final type in PaletteVisionType.values)
                        Padding(
                          padding: const EdgeInsets.only(top: 4, left: 8),
                          child: Row(
                            children: [
                              _Swatch(
                                color: _swatchColor(row.simulated[type]!),
                                size: 16,
                              ),
                              const SizedBox(width: 8),
                              Expanded(
                                child: SelectableText(
                                  '${paletteVisionLabel(type)}: ${row.simulated[type]}',
                                  style: const TextStyle(
                                    fontFamily: 'monospace',
                                    fontSize: 12,
                                  ),
                                ),
                              ),
                            ],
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

class _Swatch extends StatelessWidget {
  const _Swatch({required this.color, this.size = 22});

  final Color color;
  final double size;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: color,
        border: Border.all(color: Theme.of(context).colorScheme.outline),
        borderRadius: BorderRadius.circular(4),
      ),
    );
  }
}
