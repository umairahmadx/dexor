import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../../core/widgets/shared_widgets.dart';

class NamedColor {
  const NamedColor(this.name, this.value);

  final String name;
  final int value;

  int get r => (value >> 16) & 0xFF;
  int get g => (value >> 8) & 0xFF;
  int get b => value & 0xFF;

  String get hex => '#${value.toRadixString(16).padLeft(6, '0').toUpperCase()}';
}

const namedColors = <NamedColor>[
  NamedColor('aliceblue', 0xF0F8FF),
  NamedColor('antiquewhite', 0xFAEBD7),
  NamedColor('aqua', 0x00FFFF),
  NamedColor('aquamarine', 0x7FFFD4),
  NamedColor('azure', 0xF0FFFF),
  NamedColor('beige', 0xF5F5DC),
  NamedColor('bisque', 0xFFE4C4),
  NamedColor('black', 0x000000),
  NamedColor('blanchedalmond', 0xFFEBCD),
  NamedColor('blue', 0x0000FF),
  NamedColor('blueviolet', 0x8A2BE2),
  NamedColor('brown', 0xA52A2A),
  NamedColor('burlywood', 0xDEB887),
  NamedColor('cadetblue', 0x5F9EA0),
  NamedColor('chartreuse', 0x7FFF00),
  NamedColor('chocolate', 0xD2691E),
  NamedColor('coral', 0xFF7F50),
  NamedColor('cornflowerblue', 0x6495ED),
  NamedColor('cornsilk', 0xFFF8DC),
  NamedColor('crimson', 0xDC143C),
  NamedColor('cyan', 0x00FFFF),
  NamedColor('darkblue', 0x00008B),
  NamedColor('darkcyan', 0x008B8B),
  NamedColor('darkgoldenrod', 0xB8860B),
  NamedColor('darkgray', 0xA9A9A9),
  NamedColor('darkgreen', 0x006400),
  NamedColor('darkgrey', 0xA9A9A9),
  NamedColor('darkkhaki', 0xBDB76B),
  NamedColor('darkmagenta', 0x8B008B),
  NamedColor('darkolivegreen', 0x556B2F),
  NamedColor('darkorange', 0xFF8C00),
  NamedColor('darkorchid', 0x9932CC),
  NamedColor('darkred', 0x8B0000),
  NamedColor('darksalmon', 0xE9967A),
  NamedColor('darkseagreen', 0x8FBC8F),
  NamedColor('darkslateblue', 0x483D8B),
  NamedColor('darkslategray', 0x2F4F4F),
  NamedColor('darkslategrey', 0x2F4F4F),
  NamedColor('darkturquoise', 0x00CED1),
  NamedColor('darkviolet', 0x9400D3),
  NamedColor('deeppink', 0xFF1493),
  NamedColor('deepskyblue', 0x00BFFF),
  NamedColor('dimgray', 0x696969),
  NamedColor('dimgrey', 0x696969),
  NamedColor('dodgerblue', 0x1E90FF),
  NamedColor('firebrick', 0xB22222),
  NamedColor('floralwhite', 0xFFFAF0),
  NamedColor('forestgreen', 0x228B22),
  NamedColor('fuchsia', 0xFF00FF),
  NamedColor('gainsboro', 0xDCDCDC),
  NamedColor('ghostwhite', 0xF8F8FF),
  NamedColor('gold', 0xFFD700),
  NamedColor('goldenrod', 0xDAA520),
  NamedColor('gray', 0x808080),
  NamedColor('green', 0x008000),
  NamedColor('greenyellow', 0xADFF2F),
  NamedColor('grey', 0x808080),
  NamedColor('honeydew', 0xF0FFF0),
  NamedColor('hotpink', 0xFF69B4),
  NamedColor('indianred', 0xCD5C5C),
  NamedColor('indigo', 0x4B0082),
  NamedColor('ivory', 0xFFFFF0),
  NamedColor('khaki', 0xF0E68C),
  NamedColor('lavender', 0xE6E6FA),
  NamedColor('lavenderblush', 0xFFF0F5),
  NamedColor('lawngreen', 0x7CFC00),
  NamedColor('lemonchiffon', 0xFFFACD),
  NamedColor('lightblue', 0xADD8E6),
  NamedColor('lightcoral', 0xF08080),
  NamedColor('lightcyan', 0xE0FFFF),
  NamedColor('lightgoldenrodyellow', 0xFAFAD2),
  NamedColor('lightgray', 0xD3D3D3),
  NamedColor('lightgreen', 0x90EE90),
  NamedColor('lightgrey', 0xD3D3D3),
  NamedColor('lightpink', 0xFFB6C1),
  NamedColor('lightsalmon', 0xFFA07A),
  NamedColor('lightseagreen', 0x20B2AA),
  NamedColor('lightskyblue', 0x87CEFA),
  NamedColor('lightslategray', 0x778899),
  NamedColor('lightslategrey', 0x778899),
  NamedColor('lightsteelblue', 0xB0C4DE),
  NamedColor('lightyellow', 0xFFFFE0),
  NamedColor('lime', 0x00FF00),
  NamedColor('limegreen', 0x32CD32),
  NamedColor('linen', 0xFAF0E6),
  NamedColor('magenta', 0xFF00FF),
  NamedColor('maroon', 0x800000),
  NamedColor('mediumaquamarine', 0x66CDAA),
  NamedColor('mediumblue', 0x0000CD),
  NamedColor('mediumorchid', 0xBA55D3),
  NamedColor('mediumpurple', 0x9370DB),
  NamedColor('mediumseagreen', 0x3CB371),
  NamedColor('mediumslateblue', 0x7B68EE),
  NamedColor('mediumspringgreen', 0x00FA9A),
  NamedColor('mediumturquoise', 0x48D1CC),
  NamedColor('mediumvioletred', 0xC71585),
  NamedColor('midnightblue', 0x191970),
  NamedColor('mintcream', 0xF5FFFA),
  NamedColor('mistyrose', 0xFFE4E1),
  NamedColor('moccasin', 0xFFE4B5),
  NamedColor('navajowhite', 0xFFDEAD),
  NamedColor('navy', 0x000080),
  NamedColor('oldlace', 0xFDF5E6),
  NamedColor('olive', 0x808000),
  NamedColor('olivedrab', 0x6B8E23),
  NamedColor('orange', 0xFFA500),
  NamedColor('orangered', 0xFF4500),
  NamedColor('orchid', 0xDA70D6),
  NamedColor('palegoldenrod', 0xEEE8AA),
  NamedColor('palegreen', 0x98FB98),
  NamedColor('paleturquoise', 0xAFEEEE),
  NamedColor('palevioletred', 0xDB7093),
  NamedColor('papayawhip', 0xFFEFD5),
  NamedColor('peachpuff', 0xFFDAB9),
  NamedColor('peru', 0xCD853F),
  NamedColor('pink', 0xFFC0CB),
  NamedColor('plum', 0xDDA0DD),
  NamedColor('powderblue', 0xB0E0E6),
  NamedColor('purple', 0x800080),
  NamedColor('rebeccapurple', 0x663399),
  NamedColor('red', 0xFF0000),
  NamedColor('rosybrown', 0xBC8F8F),
  NamedColor('royalblue', 0x4169E1),
  NamedColor('saddlebrown', 0x8B4513),
  NamedColor('salmon', 0xFA8072),
  NamedColor('sandybrown', 0xF4A460),
  NamedColor('seagreen', 0x2E8B57),
  NamedColor('seashell', 0xFFF5EE),
  NamedColor('sienna', 0xA0522D),
  NamedColor('silver', 0xC0C0C0),
  NamedColor('skyblue', 0x87CEEB),
  NamedColor('slateblue', 0x6A5ACD),
  NamedColor('slategray', 0x708090),
  NamedColor('slategrey', 0x708090),
  NamedColor('snow', 0xFFFAFA),
  NamedColor('springgreen', 0x00FF7F),
  NamedColor('steelblue', 0x4682B4),
  NamedColor('tan', 0xD2B48C),
  NamedColor('teal', 0x008080),
  NamedColor('thistle', 0xD8BFD8),
  NamedColor('tomato', 0xFF6347),
  NamedColor('turquoise', 0x40E0D0),
  NamedColor('violet', 0xEE82EE),
  NamedColor('wheat', 0xF5DEB3),
  NamedColor('white', 0xFFFFFF),
  NamedColor('whitesmoke', 0xF5F5F5),
  NamedColor('yellow', 0xFFFF00),
  NamedColor('yellowgreen', 0x9ACD32),
];

class ColorRgb {
  const ColorRgb(this.r, this.g, this.b);

  final int r;
  final int g;
  final int b;

  String get hex =>
      '#${((r << 16) | (g << 8) | b).toRadixString(16).padLeft(6, '0').toUpperCase()}';

  String get rgbLabel => 'rgb($r, $g, $b)';
}

final _rgbPattern = RegExp(
  r'^rgba?\(\s*(\d{1,3})\s*,\s*(\d{1,3})\s*,\s*(\d{1,3})(?:\s*,\s*(?:0|1|0?\.\d+))?\s*\)$',
  caseSensitive: false,
);

/// Parses hex (`#RGB`, `#RRGGBB`, `#RRGGBBAA`) or `rgb(...)`/`rgba(...)` input.
ColorRgb? parseColorInput(String input) {
  final trimmed = input.trim();
  if (trimmed.isEmpty) return null;
  final rgbMatch = _rgbPattern.firstMatch(trimmed);
  if (rgbMatch != null) {
    final r = int.parse(rgbMatch.group(1)!);
    final g = int.parse(rgbMatch.group(2)!);
    final b = int.parse(rgbMatch.group(3)!);
    if (r > 255 || g > 255 || b > 255) return null;
    return ColorRgb(r, g, b);
  }
  var hex = trimmed.startsWith('#') ? trimmed.substring(1) : trimmed;
  if (!RegExp(r'^[0-9a-fA-F]+$').hasMatch(hex)) return null;
  if (hex.length == 3) {
    hex = hex.split('').map((char) => '$char$char').join();
  } else if (hex.length == 8) {
    hex = hex.substring(0, 6);
  } else if (hex.length != 6) {
    return null;
  }
  final value = int.parse(hex, radix: 16);
  return ColorRgb((value >> 16) & 0xFF, (value >> 8) & 0xFF, value & 0xFF);
}

class ColorMatch {
  const ColorMatch({required this.color, required this.distance});

  final NamedColor color;
  final double distance;

  bool get isExact => distance == 0;

  double get similarity =>
      (100 - (distance / 441.6729559300637) * 100).clamp(0, 100).toDouble();
}

/// Returns the closest CSS named colors to an RGB value, nearest first.
List<ColorMatch> nearestNamedColors(int r, int g, int b, {int limit = 5}) {
  if (r < 0 || r > 255 || g < 0 || g > 255 || b < 0 || b > 255) {
    throw RangeError('RGB channels must be between 0 and 255.');
  }
  if (limit < 1) {
    throw ArgumentError('Limit must be at least 1.');
  }
  final matches = [
    for (final color in namedColors)
      ColorMatch(
        color: color,
        distance: math.sqrt(
          math.pow(color.r - r, 2) +
              math.pow(color.g - g, 2) +
              math.pow(color.b - b, 2),
        ),
      ),
  ];
  matches.sort((a, b) => a.distance.compareTo(b.distance));
  return matches.take(limit).toList();
}

NamedColor findNearestColorName(int r, int g, int b) =>
    nearestNamedColors(r, g, b, limit: 1).first.color;

/// Searches CSS named colors by name or hex substring.
List<NamedColor> searchNamedColors(String query) {
  final clean = query.trim().toLowerCase().replaceFirst('#', '');
  if (clean.isEmpty) return List<NamedColor>.of(namedColors);
  return namedColors
      .where(
        (color) =>
            color.name.contains(clean) ||
            color.hex.substring(1).toLowerCase().contains(clean),
      )
      .toList();
}

class ColorNameScreen extends StatefulWidget {
  const ColorNameScreen({super.key});

  @override
  State<ColorNameScreen> createState() => _ColorNameScreenState();
}

class _ColorNameScreenState extends State<ColorNameScreen> {
  final _controller = TextEditingController();
  String _input = '';

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _setInput(String value) {
    _controller.value = TextEditingValue(
      text: value,
      selection: TextSelection.collapsed(offset: value.length),
    );
    setState(() => _input = value);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final parsed = parseColorInput(_input);
    final trimmed = _input.trim();
    final closest = parsed == null
        ? const <ColorMatch>[]
        : nearestNamedColors(parsed.r, parsed.g, parsed.b, limit: 10);
    final nameMatches = parsed == null && trimmed.isNotEmpty
        ? searchNamedColors(trimmed)
        : const <NamedColor>[];
    final catalog = parsed != null
        ? const <NamedColor>[]
        : (trimmed.isEmpty ? namedColors : nameMatches);
    final top = closest.isEmpty ? null : closest.first;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Color Name Finder'),
        actions: [
          if (top != null) CopyButton(text: top.color.name, label: 'Copy name'),
        ],
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(12, 12, 12, 8),
            child: TextField(
              controller: _controller,
              onChanged: (value) => setState(() => _input = value),
              decoration: InputDecoration(
                labelText: 'Hex, RGB, or color name',
                hintText: '#ff7f50 or rgb(255, 127, 80)',
                prefixIcon: parsed != null
                    ? Padding(
                        padding: const EdgeInsets.all(10),
                        child: Container(
                          width: 24,
                          height: 24,
                          decoration: BoxDecoration(
                            color: Color.fromARGB(
                              255,
                              parsed.r,
                              parsed.g,
                              parsed.b,
                            ),
                            borderRadius: BorderRadius.circular(4),
                            border: Border.all(
                              color: theme.colorScheme.outlineVariant,
                            ),
                          ),
                        ),
                      )
                    : const Icon(Icons.colorize),
                border: const OutlineInputBorder(),
              ),
            ),
          ),
          if (parsed != null && top != null)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12),
              child: Card(
                child: Padding(
                  padding: const EdgeInsets.all(12),
                  child: Row(
                    children: [
                      Container(
                        width: 54,
                        height: 54,
                        decoration: BoxDecoration(
                          color: Color.fromARGB(
                            255,
                            parsed.r,
                            parsed.g,
                            parsed.b,
                          ),
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(
                            color: theme.colorScheme.outlineVariant,
                          ),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              top.color.name,
                              style: theme.textTheme.titleMedium?.copyWith(
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text('${top.color.hex} · ${parsed.rgbLabel}'),
                            Text(
                              top.isExact
                                  ? 'Exact match'
                                  : 'Closest match · Δ ${top.distance.toStringAsFixed(1)}',
                              style: theme.textTheme.bodySmall,
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 4),
            child: Align(
              alignment: Alignment.centerLeft,
              child: Text(
                parsed != null
                    ? 'Closest named colors'
                    : trimmed.isEmpty
                    ? 'CSS named colors (${namedColors.length})'
                    : 'Matches (${nameMatches.length})',
                style: theme.textTheme.titleSmall?.copyWith(
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ),
          Expanded(
            child: parsed != null
                ? ListView.builder(
                    itemCount: closest.length,
                    itemBuilder: (context, index) {
                      final match = closest[index];
                      return ListTile(
                        dense: true,
                        leading: _swatch(match.color),
                        title: Text(match.color.name),
                        subtitle: Text(
                          '${match.color.hex} · rgb(${match.color.r}, ${match.color.g}, ${match.color.b})',
                        ),
                        trailing: Text(
                          match.isExact
                              ? '0'
                              : match.distance.toStringAsFixed(1),
                          style: theme.textTheme.bodySmall,
                        ),
                        onTap: () => _setInput(match.color.hex),
                      );
                    },
                  )
                : catalog.isEmpty
                ? Center(
                    child: Text(
                      'No named colors match "$trimmed".',
                      style: theme.textTheme.bodyMedium,
                    ),
                  )
                : ListView.builder(
                    itemCount: catalog.length,
                    itemBuilder: (context, index) {
                      final color = catalog[index];
                      return ListTile(
                        dense: true,
                        leading: _swatch(color),
                        title: Text(color.name),
                        subtitle: Text(
                          '${color.hex} · rgb(${color.r}, ${color.g}, ${color.b})',
                        ),
                        onTap: () => _setInput(color.hex),
                      );
                    },
                  ),
          ),
          ToolStatusBar(
            info: [
              if (parsed != null) 'Color parsed',
              if (parsed != null) parsed.hex,
              if (parsed == null && trimmed.isNotEmpty)
                '${nameMatches.length} color(s)',
              if (parsed == null && trimmed.isEmpty)
                '${namedColors.length} CSS colors',
            ],
          ),
        ],
      ),
    );
  }

  Widget _swatch(NamedColor color) {
    return Container(
      width: 32,
      height: 32,
      decoration: BoxDecoration(
        color: Color.fromARGB(255, color.r, color.g, color.b),
        borderRadius: BorderRadius.circular(6),
        border: Border.all(color: Theme.of(context).colorScheme.outlineVariant),
      ),
    );
  }
}
