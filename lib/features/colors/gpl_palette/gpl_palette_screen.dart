import 'dart:convert';

import 'package:flutter/material.dart';

import '../../../core/widgets/shared_widgets.dart';

class GplPaletteEntry {
  const GplPaletteEntry({
    required this.name,
    required this.red,
    required this.green,
    required this.blue,
  });

  final String name;
  final int red;
  final int green;
  final int blue;

  String get hex {
    String channel(int value) => value.toRadixString(16).padLeft(2, '0');
    return '#${channel(red)}${channel(green)}${channel(blue)}'.toUpperCase();
  }
}

class GplPalette {
  const GplPalette({
    required this.name,
    required this.columns,
    required this.colors,
  });

  final String name;
  final int columns;
  final List<GplPaletteEntry> colors;
}

/// Parses a GIMP `.gpl` palette file.
GplPalette parseGplPalette(String input) {
  if (input.length > 500000) {
    throw ArgumentError('GPL palette input must be at most 500000 characters.');
  }
  final lines = input
      .replaceAll('\r\n', '\n')
      .replaceAll('\r', '\n')
      .split('\n');
  if (lines.isNotEmpty && lines.first.startsWith('\uFEFF')) {
    lines[0] = lines.first.substring(1);
  }
  var sawHeader = false;
  var name = 'Untitled';
  var columns = 0;
  final colors = <GplPaletteEntry>[];
  for (var index = 0; index < lines.length; index++) {
    final lineNumber = index + 1;
    final trimmed = lines[index].trim();
    if (trimmed.isEmpty || trimmed.startsWith('#')) continue;
    if (!sawHeader) {
      if (trimmed.toLowerCase() != 'gimp palette') {
        throw FormatException(
          'Missing "GIMP Palette" header at line $lineNumber.',
        );
      }
      sawHeader = true;
      continue;
    }
    final lower = trimmed.toLowerCase();
    if (lower.startsWith('name:')) {
      final value = trimmed.substring(5).trim();
      name = value.isEmpty ? 'Untitled' : value;
      continue;
    }
    if (lower.startsWith('columns:')) {
      final value = trimmed.substring(8).trim();
      final parsed = int.tryParse(value);
      if (parsed == null || parsed <= 0) {
        throw FormatException(
          'Invalid GPL Columns value at line $lineNumber: "$value".',
        );
      }
      columns = parsed;
      continue;
    }
    final match = RegExp(
      r'^(\d{1,3})\s+(\d{1,3})\s+(\d{1,3})(?:\s+(.*))?$',
    ).firstMatch(trimmed);
    if (match == null) {
      throw FormatException('Invalid GPL color line $lineNumber: "$trimmed".');
    }
    final red = int.parse(match.group(1)!);
    final green = int.parse(match.group(2)!);
    final blue = int.parse(match.group(3)!);
    if (red > 255 || green > 255 || blue > 255) {
      throw FormatException(
        'GPL color channels must be 0-255 at line $lineNumber.',
      );
    }
    final colorName = (match.group(4) ?? '').trim();
    colors.add(
      GplPaletteEntry(name: colorName, red: red, green: green, blue: blue),
    );
  }
  if (!sawHeader) {
    throw const FormatException('Missing "GIMP Palette" header.');
  }
  return GplPalette(name: name, columns: columns, colors: colors);
}

/// Parses hex color lines such as `#FF0000 Red` or `00FF00`.
GplPalette parseHexPalette(String input) {
  if (input.length > 500000) {
    throw ArgumentError('Palette input must be at most 500000 characters.');
  }
  final lines = input
      .replaceAll('\r\n', '\n')
      .replaceAll('\r', '\n')
      .split('\n');
  final colors = <GplPaletteEntry>[];
  for (var index = 0; index < lines.length; index++) {
    final lineNumber = index + 1;
    final trimmed = lines[index].trim();
    if (trimmed.isEmpty ||
        trimmed.startsWith('//') ||
        trimmed.startsWith(';') ||
        RegExp(r'^#\s').hasMatch(trimmed)) {
      continue;
    }
    final match = RegExp(
      r'^#?([0-9A-Fa-f]{6})(?:\s+(.*))?$',
    ).firstMatch(trimmed);
    if (match == null) {
      throw FormatException('Invalid hex color line $lineNumber: "$trimmed".');
    }
    final hex = match.group(1)!;
    final name = (match.group(2) ?? '').trim();
    colors.add(
      GplPaletteEntry(
        name: name.isEmpty ? 'Color ${colors.length + 1}' : name,
        red: int.parse(hex.substring(0, 2), radix: 16),
        green: int.parse(hex.substring(2, 4), radix: 16),
        blue: int.parse(hex.substring(4, 6), radix: 16),
      ),
    );
  }
  return GplPalette(name: 'Converted Palette', columns: 0, colors: colors);
}

String gplPaletteToJson(GplPalette palette) {
  final data = <String, dynamic>{
    'name': palette.name,
    'columns': palette.columns,
    'colors': [
      for (final entry in palette.colors)
        <String, dynamic>{
          'name': entry.name,
          'hex': entry.hex,
          'rgb': [entry.red, entry.green, entry.blue],
        },
    ],
  };
  return const JsonEncoder.withIndent('  ').convert(data);
}

String gplPaletteToCss(GplPalette palette) {
  final lines = <String>[':root {'];
  final used = <String>{};
  for (var index = 0; index < palette.colors.length; index++) {
    final entry = palette.colors[index];
    var slug = entry.name
        .toLowerCase()
        .replaceAll(RegExp(r'[^a-z0-9]+'), '-')
        .replaceAll(RegExp(r'^-+|-+$'), '');
    if (slug.isEmpty) slug = 'color-${index + 1}';
    if (RegExp(r'^\d').hasMatch(slug)) slug = 'color-$slug';
    var unique = slug;
    var suffix = 2;
    while (!used.add(unique)) {
      unique = '$slug-$suffix';
      suffix++;
    }
    final safeName = entry.name.replaceAll('*/', '* /');
    final comment = safeName.isEmpty ? '' : ' /* $safeName */';
    lines.add('  --$unique: ${entry.hex};$comment');
  }
  lines.add('}');
  return lines.join('\n');
}

String gplPaletteToHexList(GplPalette palette) {
  return palette.colors
      .map(
        (entry) => '${entry.hex}${entry.name.isEmpty ? '' : ' ${entry.name}'}',
      )
      .join('\n');
}

String gplPaletteToString(GplPalette palette) {
  final columns = palette.columns > 0 ? palette.columns : palette.colors.length;
  final lines = <String>[
    'GIMP Palette',
    'Name: ${palette.name}',
    'Columns: $columns',
  ];
  for (final entry in palette.colors) {
    final line =
        '${entry.red.toString().padLeft(3)} '
        '${entry.green.toString().padLeft(3)} '
        '${entry.blue.toString().padLeft(3)}'
        '${entry.name.isEmpty ? '' : ' ${entry.name}'}';
    lines.add(line);
  }
  return lines.join('\n');
}

/// Converts GPL or hex palette text according to [mode].
String convertGplPalette(String input, {String mode = 'gpl-json'}) {
  if (input.length > 500000) {
    throw ArgumentError('Palette input must be at most 500000 characters.');
  }
  return switch (mode) {
    'gpl-json' => gplPaletteToJson(parseGplPalette(input)),
    'gpl-css' => gplPaletteToCss(parseGplPalette(input)),
    'gpl-hex' => gplPaletteToHexList(parseGplPalette(input)),
    'hex-gpl' => gplPaletteToString(parseHexPalette(input)),
    _ => throw ArgumentError('Unknown palette conversion mode "$mode".'),
  };
}

const String _defaultGplPalette =
    'GIMP Palette\n'
    'Name: Demo\n'
    'Columns: 3\n'
    '255   0   0 Red\n'
    '  0 255   0 Green\n'
    '  0   0 255 Blue';

class GplPaletteConverterScreen extends StatefulWidget {
  const GplPaletteConverterScreen({super.key});

  @override
  State<GplPaletteConverterScreen> createState() =>
      _GplPaletteConverterScreenState();
}

class _GplPaletteConverterScreenState extends State<GplPaletteConverterScreen> {
  final _controller = TextEditingController(text: _defaultGplPalette);
  String _mode = 'gpl-json';

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    var output = '';
    var error = '';
    if (_controller.text.trim().isNotEmpty) {
      try {
        output = convertGplPalette(_controller.text, mode: _mode);
      } on FormatException catch (caught) {
        error = caught.message;
      } on ArgumentError catch (caught) {
        error = '${caught.message}';
      }
    }
    return Scaffold(
      appBar: AppBar(title: const Text('GPL Palette Converter')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text(
            'Convert GIMP .gpl palettes to JSON, CSS custom properties, or hex '
            'color lists, and turn hex color lists back into GPL palettes.',
            style: theme.textTheme.bodyMedium,
          ),
          const SizedBox(height: 16),
          DropdownButtonFormField<String>(
            initialValue: _mode,
            isExpanded: true,
            decoration: const InputDecoration(
              labelText: 'Conversion',
              border: OutlineInputBorder(),
            ),
            items: const [
              DropdownMenuItem(value: 'gpl-json', child: Text('GPL → JSON')),
              DropdownMenuItem(
                value: 'gpl-css',
                child: Text('GPL → CSS variables'),
              ),
              DropdownMenuItem(value: 'gpl-hex', child: Text('GPL → Hex list')),
              DropdownMenuItem(value: 'hex-gpl', child: Text('Hex list → GPL')),
            ],
            onChanged: (value) => setState(() => _mode = value ?? 'gpl-json'),
          ),
          const SizedBox(height: 16),
          TextField(
            controller: _controller,
            minLines: 7,
            maxLines: 14,
            onChanged: (_) => setState(() {}),
            style: const TextStyle(fontFamily: 'monospace', fontSize: 12),
            decoration: const InputDecoration(
              labelText: 'Palette input',
              helperText: 'GIMP .gpl palette text or one hex color per line.',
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
                          'Palette output',
                          style: theme.textTheme.titleSmall?.copyWith(
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                      CopyButton(text: output),
                    ],
                  ),
                  const SizedBox(height: 8),
                  ThemedCodeEditor(
                    initialValue: output,
                    onChanged: (_) {},
                    readOnly: true,
                    minLines: 6,
                    maxLines: 14,
                    hint: 'Converted palette output will appear here',
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
