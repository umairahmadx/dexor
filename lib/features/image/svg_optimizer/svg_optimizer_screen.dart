import 'dart:convert';
import 'dart:typed_data';

import 'package:file_picker/file_picker.dart';
import 'package:file_saver/file_saver.dart';
import 'package:flutter/material.dart';

import '../../../core/widgets/shared_widgets.dart';

class SvgOptimizerScreen extends StatefulWidget {
  const SvgOptimizerScreen({super.key});

  @override
  State<SvgOptimizerScreen> createState() => _SvgOptimizerScreenState();
}

class _SvgOptimizerScreenState extends State<SvgOptimizerScreen> {
  String _input = '';
  String _output = '';
  String _error = '';
  bool _roundNumbers = true;
  bool _minifyColors = true;

  void _optimize() {
    if (_input.trim().isEmpty) {
      setState(() {
        _output = '';
        _error = '';
      });
      return;
    }
    try {
      final optimized = optimizeSvg(
        _input,
        roundNumbers: _roundNumbers,
        minifyColors: _minifyColors,
      );
      setState(() {
        _output = optimized;
        _error = '';
      });
    } catch (e) {
      setState(() {
        _output = '';
        _error = 'Could not optimize SVG: $e';
      });
    }
  }

  Future<void> _openFile() async {
    try {
      final result = await FilePicker.pickFiles(
        type: FileType.custom,
        allowedExtensions: const ['svg'],
        withData: true,
      );
      final file = result == null || result.files.isEmpty
          ? null
          : result.files.first;
      if (file == null || file.bytes == null || !mounted) return;
      setState(() => _input = utf8.decode(file.bytes!));
      _optimize();
    } catch (e) {
      if (mounted) setState(() => _error = 'Could not open file: $e');
    }
  }

  Future<void> _saveOutput() async {
    if (_output.isEmpty) return;
    await FileSaver.instance.saveFile(
      name: 'optimized.svg',
      bytes: Uint8List.fromList(utf8.encode(_output)),
      mimeType: MimeType.text,
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final originalBytes = utf8.encode(_input).length;
    final optimizedBytes = utf8.encode(_output).length;
    final saved = originalBytes - optimizedBytes;
    final percent = originalBytes == 0
        ? 0.0
        : (saved / originalBytes * 100).clamp(0.0, 100.0).toDouble();
    final info = extractSvgInfo(_input);

    return Scaffold(
      appBar: AppBar(
        title: const Text('SVG Optimizer'),
        actions: [
          IconButton(
            tooltip: 'Open SVG file',
            onPressed: _openFile,
            icon: const Icon(Icons.folder_open),
          ),
          if (_output.isNotEmpty)
            IconButton(
              tooltip: 'Save optimized SVG',
              onPressed: _saveOutput,
              icon: const Icon(Icons.save_alt),
            ),
          CopyButton(text: _output, label: 'Copy'),
          IconButton(
            tooltip: 'Clear',
            onPressed: () {
              setState(() {
                _input = '';
                _output = '';
                _error = '';
              });
            },
            icon: const Icon(Icons.clear_all),
          ),
        ],
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(12, 12, 12, 4),
            child: Wrap(
              spacing: 8,
              runSpacing: 4,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                FilterChip(
                  label: const Text('Round numbers'),
                  selected: _roundNumbers,
                  onSelected: (value) {
                    setState(() => _roundNumbers = value);
                    _optimize();
                  },
                ),
                FilterChip(
                  label: const Text('Shorten colors'),
                  selected: _minifyColors,
                  onSelected: (value) {
                    setState(() => _minifyColors = value);
                    _optimize();
                  },
                ),
                FilledButton.tonalIcon(
                  onPressed: _input.trim().isEmpty ? null : _optimize,
                  icon: const Icon(Icons.auto_fix_high),
                  label: const Text('Optimize'),
                ),
              ],
            ),
          ),
          if (_error.isNotEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
              child: Align(
                alignment: Alignment.centerLeft,
                child: Text(
                  _error,
                  style: theme.textTheme.bodySmall?.copyWith(color: Colors.red),
                ),
              ),
            ),
          Expanded(
            child: SplitPane(
              left: Column(
                children: [
                  Padding(
                    padding: const EdgeInsets.all(12),
                    child: Align(
                      alignment: Alignment.centerLeft,
                      child: Text(
                        'Source SVG',
                        style: theme.textTheme.titleSmall?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ),
                  Expanded(
                    child: Padding(
                      padding: const EdgeInsets.all(12),
                      child: ThemedCodeEditor(
                        initialValue: _input,
                        onChanged: (value) {
                          setState(() => _input = value);
                          _optimize();
                        },
                        hint: '<svg xmlns="http://www.w3.org/2000/svg">…</svg>',
                        minLines: 8,
                      ),
                    ),
                  ),
                ],
              ),
              right: Column(
                children: [
                  Padding(
                    padding: const EdgeInsets.all(12),
                    child: Align(
                      alignment: Alignment.centerLeft,
                      child: Text(
                        'Optimized SVG',
                        style: theme.textTheme.titleSmall?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ),
                  Expanded(
                    child: Padding(
                      padding: const EdgeInsets.all(12),
                      child: ThemedCodeEditor(
                        initialValue: _output,
                        onChanged: (_) {},
                        readOnly: true,
                        hint: 'Optimized output appears here',
                        minLines: 8,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          ToolStatusBar(
            info: [
              '$originalBytes → $optimizedBytes bytes',
              'Saved ${saved > 0 ? saved : 0} B (${percent.toStringAsFixed(1)}%)',
              if (info.isNotEmpty) info,
            ],
          ),
        ],
      ),
    );
  }
}

/// Returns a short description of the SVG (dimensions and element count).
String extractSvgInfo(String source) {
  if (source.trim().isEmpty) return '';
  final viewBox = RegExp('viewBox\\s*=\\s*["\']([^"\']+)["\']')
      .firstMatch(source)
      ?.group(1);
  final width = RegExp('\\bwidth\\s*=\\s*["\']([^"\']+)["\']')
      .firstMatch(source)
      ?.group(1);
  final height = RegExp('\\bheight\\s*=\\s*["\']([^"\']+)["\']')
      .firstMatch(source)
      ?.group(1);
  final elements = RegExp(r'<[a-zA-Z][a-zA-Z0-9:-]*[\s/>]')
      .allMatches(source)
      .length;
  final parts = <String>[];
  if (width != null && height != null) parts.add('${width}×$height');
  if (viewBox != null) parts.add('viewBox $viewBox');
  parts.add('$elements elements');
  return parts.join(' · ');
}

String optimizeSvg(
  String source, {
  bool roundNumbers = true,
  bool minifyColors = true,
}) {
  var svg = source.replaceAll('\r\n', '\n');
  if (!RegExp(r'<svg\b', caseSensitive: false).hasMatch(svg)) {
    throw const FormatException(
      'Input does not contain an <svg> root element.',
    );
  }
  // Remove XML declaration, DOCTYPE and comments.
  svg = svg.replaceAll(RegExp(r'<\?xml[^>]*\?>'), '');
  svg = svg.replaceAll(RegExp(r'<!DOCTYPE[^>]*>', caseSensitive: false), '');
  svg = svg.replaceAll(RegExp(r'<!--[\s\S]*?-->'), '');
  // Remove editor metadata and descriptions.
  svg = svg.replaceAll(
    RegExp(r'<(metadata|desc|sodipodi:namedview)\b[\s\S]*?</\1>'),
    '',
  );
  // Drop empty groups.
  svg = svg.replaceAll(RegExp(r'<g\b[^>]*>\s*</g>'), '');

  if (minifyColors) {
    svg = svg.replaceAllMapped(RegExp(r'#([0-9a-fA-F]{6})(?![0-9a-fA-F])'), (
      match,
    ) {
      final hex = match.group(1)!.toLowerCase();
      final r = hex.substring(0, 2);
      final g = hex.substring(2, 4);
      final b = hex.substring(4, 6);
      return (r[0] == r[1] && g[0] == g[1] && b[0] == b[1])
          ? '#${r[0]}${g[0]}${b[0]}'
          : '#$hex';
    });
  }

  if (roundNumbers) {
    svg = svg.replaceAllMapped(RegExp(r'(-?\d+\.\d{3,})'), (match) {
      final value = double.tryParse(match.group(0)!);
      if (value == null) return match.group(0)!;
      var fixed = value.toStringAsFixed(2);
      fixed = fixed
          .replaceAll(RegExp(r'0+$'), '')
          .replaceAll(RegExp(r'\.$'), '');
      return fixed;
    });
  }

  // Normalize whitespace around = in attributes.
  svg = svg.replaceAll(RegExp(r'\s*=\s*'), '=');
  // Collapse whitespace between tags and trim.
  svg = svg.replaceAll(RegExp(r'>\s+<'), '><');
  svg = svg.replaceAll(RegExp(r'\n+'), '');
  svg = svg.trim();
  return svg;
}
