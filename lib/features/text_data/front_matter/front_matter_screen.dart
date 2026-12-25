import 'dart:convert';

import 'package:flutter/material.dart';

import '../../../core/widgets/shared_widgets.dart';
import '../../developer_tools/toml_json/toml_json_screen.dart';
import '../../developer_tools/yaml_to_json/yaml_to_json_screen.dart';

const int frontMatterMaxInputCharacters = 300000;

enum FrontMatterFormat { yaml, toml, json }

class FrontMatterDocument {
  const FrontMatterDocument({
    required this.format,
    required this.data,
    required this.body,
    required this.raw,
  });

  final FrontMatterFormat? format;
  final Map<String, dynamic> data;
  final String body;
  final String raw;
}

Map<String, dynamic> _normalizeFrontMatterMap(dynamic decoded) {
  if (decoded is! Map) {
    throw const FormatException('Front matter must be a mapping or object.');
  }
  return decoded.map(
    (key, value) => MapEntry(key.toString(), _normalizeFrontMatterValue(value)),
  );
}

dynamic _normalizeFrontMatterValue(dynamic value) {
  if (value is Map) {
    return value.map(
      (key, mapValue) =>
          MapEntry(key.toString(), _normalizeFrontMatterValue(mapValue)),
    );
  }
  if (value is List) {
    return value.map(_normalizeFrontMatterValue).toList();
  }
  return value;
}

Map<String, dynamic> _parseYamlFrontMatter(String raw) {
  if (raw.trim().isEmpty) return <String, dynamic>{};
  try {
    return _normalizeFrontMatterMap(parseYamlToJson(raw));
  } on FormatException catch (caught) {
    throw FormatException('Invalid YAML front matter: ${caught.message}');
  }
}

Map<String, dynamic> _parseTomlFrontMatter(String raw) {
  if (raw.trim().isEmpty) return <String, dynamic>{};
  try {
    final jsonText = tomlToJsonText(raw, pretty: false);
    return _normalizeFrontMatterMap(jsonDecode(jsonText));
  } on FormatException catch (caught) {
    throw FormatException('Invalid TOML front matter: ${caught.message}');
  }
}

int _findJsonObjectEnd(String text) {
  var depth = 0;
  var inString = false;
  var escaped = false;
  for (var index = 0; index < text.length; index++) {
    final char = text.codeUnitAt(index);
    if (inString) {
      if (escaped) {
        escaped = false;
      } else if (char == 0x5C) {
        escaped = true;
      } else if (char == 0x22) {
        inString = false;
      }
      continue;
    }
    if (char == 0x22) {
      inString = true;
    } else if (char == 0x7B) {
      depth++;
    } else if (char == 0x7D) {
      depth--;
      if (depth == 0) return index;
    }
  }
  return -1;
}

Map<String, dynamic> _parseJsonFrontMatter(String raw) {
  try {
    return _normalizeFrontMatterMap(jsonDecode(raw));
  } on FormatException catch (caught) {
    throw FormatException('Invalid JSON front matter: ${caught.message}');
  }
}

/// Detects and parses YAML (`---`), TOML (`+++`), or bare JSON front matter
/// at the start of a Markdown document.
FrontMatterDocument parseFrontMatter(String markdown) {
  if (markdown.length > frontMatterMaxInputCharacters) {
    throw ArgumentError(
      'Markdown input must be at most $frontMatterMaxInputCharacters '
      'characters.',
    );
  }
  final normalized = markdown
      .replaceFirst('\uFEFF', '')
      .replaceAll('\r\n', '\n')
      .replaceAll('\r', '\n');
  if (normalized.trim().isEmpty) {
    return FrontMatterDocument(
      format: null,
      data: const <String, dynamic>{},
      body: normalized,
      raw: '',
    );
  }
  final lines = normalized.split('\n');
  final firstLine = lines.first.trimRight();
  if (firstLine == '---' || firstLine == '+++') {
    var closingIndex = -1;
    for (var index = 1; index < lines.length; index++) {
      if (lines[index].trimRight() == firstLine) {
        closingIndex = index;
        break;
      }
    }
    if (closingIndex < 0) {
      throw const FormatException('Unterminated front matter block.');
    }
    final raw = lines.sublist(1, closingIndex).join('\n');
    final body = lines.sublist(closingIndex + 1).join('\n');
    if (firstLine == '---') {
      return FrontMatterDocument(
        format: FrontMatterFormat.yaml,
        data: _parseYamlFrontMatter(raw),
        body: body,
        raw: raw,
      );
    }
    return FrontMatterDocument(
      format: FrontMatterFormat.toml,
      data: _parseTomlFrontMatter(raw),
      body: body,
      raw: raw,
    );
  }
  if (normalized.startsWith('{')) {
    final end = _findJsonObjectEnd(normalized);
    if (end < 0) {
      throw const FormatException('Unterminated JSON front matter object.');
    }
    final raw = normalized.substring(0, end + 1);
    var body = normalized.substring(end + 1);
    if (body.isNotEmpty && !body.startsWith('\n')) {
      throw const FormatException(
        'JSON front matter must be followed by a newline.',
      );
    }
    if (body.startsWith('\n')) body = body.substring(1);
    return FrontMatterDocument(
      format: FrontMatterFormat.json,
      data: _parseJsonFrontMatter(raw),
      body: body,
      raw: raw,
    );
  }
  return FrontMatterDocument(
    format: null,
    data: const <String, dynamic>{},
    body: normalized,
    raw: '',
  );
}

String _serializeFrontMatter(
  Map<String, dynamic> data,
  FrontMatterFormat format,
) {
  switch (format) {
    case FrontMatterFormat.yaml:
      final yaml = jsonToYaml(data).trimRight();
      return yaml.isEmpty ? '{}' : yaml;
    case FrontMatterFormat.toml:
      return jsonToTomlText(jsonEncode(data)).trimRight();
    case FrontMatterFormat.json:
      return const JsonEncoder.withIndent('  ').convert(data);
  }
}

String _wrapDelimitedFrontMatter(
  String delimiter,
  String content,
  String body,
) {
  final header = content.isEmpty
      ? '$delimiter\n$delimiter'
      : '$delimiter\n$content\n$delimiter';
  return body.isEmpty ? header : '$header\n$body';
}

/// Converts front matter to [target] format while preserving the Markdown body.
String convertFrontMatter(String markdown, FrontMatterFormat target) {
  final document = parseFrontMatter(markdown);
  if (document.format == null) {
    throw const FormatException(
      'Input does not start with YAML, TOML, or JSON front matter.',
    );
  }
  final serialized = _serializeFrontMatter(document.data, target);
  switch (target) {
    case FrontMatterFormat.yaml:
      return _wrapDelimitedFrontMatter('---', serialized, document.body);
    case FrontMatterFormat.toml:
      return _wrapDelimitedFrontMatter('+++', serialized, document.body);
    case FrontMatterFormat.json:
      return document.body.isEmpty
          ? serialized
          : '$serialized\n${document.body}';
  }
}

/// Removes front matter from [markdown], returning only the body.
String stripFrontMatter(String markdown) {
  return parseFrontMatter(markdown).body;
}

enum _FrontMatterMode { yaml, toml, json, strip }

class FrontMatterScreen extends StatefulWidget {
  const FrontMatterScreen({super.key});

  @override
  State<FrontMatterScreen> createState() => _FrontMatterScreenState();
}

class _FrontMatterScreenState extends State<FrontMatterScreen> {
  final _controller = TextEditingController(
    text:
        '---\n'
        'title: Dexor Release Notes\n'
        'date: 2025-06-10\n'
        'draft: false\n'
        'tags:\n'
        '  - tools\n'
        '  - offline\n'
        '---\n'
        '\n'
        '# Batch 21\n'
        '\n'
        'This body stays untouched.\n',
  );
  _FrontMatterMode _mode = _FrontMatterMode.toml;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final input = _controller.text;
    var output = '';
    var details = '';
    var error = '';
    try {
      final document = parseFrontMatter(input);
      final source = document.format?.name.toUpperCase() ?? 'none';
      if (_mode == _FrontMatterMode.strip) {
        output = stripFrontMatter(input);
        details =
            'Source: $source · Body: ${document.body.length} chars · '
            '${document.data.length} key(s) removed';
      } else {
        final target = switch (_mode) {
          _FrontMatterMode.yaml => FrontMatterFormat.yaml,
          _FrontMatterMode.toml => FrontMatterFormat.toml,
          _FrontMatterMode.json => FrontMatterFormat.json,
          _FrontMatterMode.strip => FrontMatterFormat.yaml,
        };
        output = convertFrontMatter(input, target);
        details =
            'Source: $source · Target: ${target.name.toUpperCase()} · '
            '${document.data.length} top-level key(s) · '
            'Body: ${document.body.length} chars';
      }
    } on FormatException catch (caught) {
      error = caught.message;
    } on ArgumentError catch (caught) {
      error = '${caught.message}';
    }
    final report = '$output\n$details';
    final outputLabel = switch (_mode) {
      _FrontMatterMode.yaml => 'YAML front matter',
      _FrontMatterMode.toml => 'TOML front matter',
      _FrontMatterMode.json => 'JSON front matter',
      _FrontMatterMode.strip => 'Markdown body',
    };
    return Scaffold(
      appBar: AppBar(title: const Text('Markdown Front Matter Converter')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text(
            'Parse YAML (---), TOML (+++), or leading JSON front matter from '
            'Markdown and convert it to YAML, TOML, or JSON while preserving '
            'the document body, or strip front matter entirely.',
            style: theme.textTheme.bodyMedium,
          ),
          const SizedBox(height: 16),
          SegmentedButton<_FrontMatterMode>(
            segments: const [
              ButtonSegment(value: _FrontMatterMode.yaml, label: Text('YAML')),
              ButtonSegment(value: _FrontMatterMode.toml, label: Text('TOML')),
              ButtonSegment(value: _FrontMatterMode.json, label: Text('JSON')),
              ButtonSegment(
                value: _FrontMatterMode.strip,
                label: Text('Strip'),
              ),
            ],
            selected: {_mode},
            onSelectionChanged: (selection) {
              setState(() => _mode = selection.first);
            },
          ),
          const SizedBox(height: 16),
          TextField(
            controller: _controller,
            minLines: 8,
            maxLines: 16,
            onChanged: (_) => setState(() {}),
            style: const TextStyle(fontFamily: 'monospace', fontSize: 12),
            decoration: const InputDecoration(
              labelText: 'Markdown input',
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
                          outputLabel,
                          style: theme.textTheme.titleSmall?.copyWith(
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                      CopyButton(text: report),
                    ],
                  ),
                  if (details.isNotEmpty) ...[
                    const SizedBox(height: 6),
                    Text(details, style: theme.textTheme.bodySmall),
                  ],
                  const SizedBox(height: 8),
                  SelectableText(
                    output,
                    style: const TextStyle(
                      fontFamily: 'monospace',
                      fontSize: 12,
                    ),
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
