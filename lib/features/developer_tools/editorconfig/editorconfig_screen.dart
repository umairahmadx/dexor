import 'package:flutter/material.dart';

import '../../../core/widgets/shared_widgets.dart';

class EditorConfigOptions {
  const EditorConfigOptions({
    this.root = true,
    this.indentStyle = 'space',
    this.indentSize = 2,
    this.endOfLine = 'lf',
    this.charset = 'utf-8',
    this.trimTrailingWhitespace = true,
    this.insertFinalNewline = true,
    this.maxLineLength,
    this.overrides = const {},
  });

  final bool root;
  final String indentStyle;
  final int indentSize;
  final String endOfLine;
  final String charset;
  final bool trimTrailingWhitespace;
  final bool insertFinalNewline;
  final int? maxLineLength;
  final Map<String, Map<String, String>> overrides;
}

const _validIndentStyles = {'space', 'tab'};
const _validEndOfLines = {'lf', 'crlf', 'cr'};
const _validCharsets = {'latin1', 'utf-8', 'utf-8-bom', 'utf-16be', 'utf-16le'};

/// Builds an .editorconfig file from structured options and section overrides.
String buildEditorConfig(EditorConfigOptions options) {
  if (!_validIndentStyles.contains(options.indentStyle)) {
    throw ArgumentError("Indent style must be 'space' or 'tab'.");
  }
  if (options.indentSize < 1 || options.indentSize > 16) {
    throw ArgumentError('Indent size must be between 1 and 16.');
  }
  if (!_validEndOfLines.contains(options.endOfLine)) {
    throw ArgumentError("End of line must be 'lf', 'crlf', or 'cr'.");
  }
  if (!_validCharsets.contains(options.charset)) {
    throw ArgumentError(
      'Charset must be latin1, utf-8, utf-8-bom, utf-16be, or utf-16le.',
    );
  }
  if (options.maxLineLength != null && options.maxLineLength! < 1) {
    throw ArgumentError('Max line length must be at least 1.');
  }
  final sections = <String>[];
  if (options.root) sections.add('root = true');
  final globalLines = <String>[
    '[*]',
    'indent_style = ${options.indentStyle}',
    'indent_size = ${options.indentSize}',
    'end_of_line = ${options.endOfLine}',
    'charset = ${options.charset}',
    'trim_trailing_whitespace = ${options.trimTrailingWhitespace}',
    'insert_final_newline = ${options.insertFinalNewline}',
    if (options.maxLineLength != null)
      'max_line_length = ${options.maxLineLength}',
  ];
  sections.add(globalLines.join('\n'));
  final namePattern = RegExp(r'^[a-z][a-z0-9_.-]*$');
  options.overrides.forEach((sectionName, properties) {
    final cleanedSection = sectionName.trim();
    if (cleanedSection.isEmpty ||
        cleanedSection.contains('[') ||
        cleanedSection.contains(']') ||
        cleanedSection.contains('\n') ||
        cleanedSection.contains('\r')) {
      throw ArgumentError(
        'Override section names must be non-empty without brackets or line breaks.',
      );
    }
    if (properties.isEmpty) return;
    final lines = <String>['[$cleanedSection]'];
    properties.forEach((key, value) {
      final name = key.trim();
      if (!namePattern.hasMatch(name)) {
        throw ArgumentError('Invalid EditorConfig property name: "$key".');
      }
      final cleanedValue = value.trim();
      if (cleanedValue.isEmpty) {
        throw ArgumentError('Property values must not be empty.');
      }
      if (cleanedValue.contains('\n') || cleanedValue.contains('\r')) {
        throw ArgumentError('Property values must not contain line breaks.');
      }
      lines.add('$name = $cleanedValue');
    });
    sections.add(lines.join('\n'));
  });
  return sections.join('\n\n');
}

class EditorConfigScreen extends StatefulWidget {
  const EditorConfigScreen({super.key});

  @override
  State<EditorConfigScreen> createState() => _EditorConfigScreenState();
}

class _EditorConfigScreenState extends State<EditorConfigScreen> {
  final _maxLineLengthController = TextEditingController();
  bool _root = true;
  String _indentStyle = 'space';
  int _indentSize = 2;
  String _endOfLine = 'lf';
  String _charset = 'utf-8';
  bool _trimTrailingWhitespace = true;
  bool _insertFinalNewline = true;
  bool _markdownOverride = true;

  @override
  void dispose() {
    _maxLineLengthController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    var output = '';
    var error = '';
    final rawMaxLength = _maxLineLengthController.text.trim();
    int? maxLineLength;
    if (rawMaxLength.isNotEmpty) {
      maxLineLength = int.tryParse(rawMaxLength);
      if (maxLineLength == null) {
        error = 'Max line length must be a positive integer.';
      }
    }
    if (error.isEmpty) {
      try {
        output = buildEditorConfig(
          EditorConfigOptions(
            root: _root,
            indentStyle: _indentStyle,
            indentSize: _indentSize,
            endOfLine: _endOfLine,
            charset: _charset,
            trimTrailingWhitespace: _trimTrailingWhitespace,
            insertFinalNewline: _insertFinalNewline,
            maxLineLength: maxLineLength,
            overrides: _markdownOverride
                ? const {
                    '*.md': {'trim_trailing_whitespace': 'false'},
                  }
                : const {},
          ),
        );
      } on ArgumentError catch (exception) {
        error = '${exception.message}';
      }
    }
    return Scaffold(
      appBar: AppBar(title: const Text('EditorConfig Generator')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text(
            'Generate a shared .editorconfig file with root settings, global '
            'indentation rules, and per-file overrides.',
            style: theme.textTheme.bodyMedium,
          ),
          const SizedBox(height: 16),
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            title: const Text('Root configuration'),
            subtitle: const Text('Adds root = true at the top.'),
            value: _root,
            onChanged: (value) => setState(() => _root = value),
          ),
          const SizedBox(height: 8),
          DropdownButtonFormField<String>(
            isExpanded: true,
            initialValue: _indentStyle,
            decoration: const InputDecoration(
              labelText: 'Indent style',
              border: OutlineInputBorder(),
            ),
            items: const [
              DropdownMenuItem(value: 'space', child: Text('space')),
              DropdownMenuItem(value: 'tab', child: Text('tab')),
            ],
            onChanged: (value) =>
                setState(() => _indentStyle = value ?? 'space'),
          ),
          const SizedBox(height: 12),
          DropdownButtonFormField<int>(
            isExpanded: true,
            initialValue: _indentSize,
            decoration: const InputDecoration(
              labelText: 'Indent size',
              border: OutlineInputBorder(),
            ),
            items: const [
              DropdownMenuItem(value: 2, child: Text('2')),
              DropdownMenuItem(value: 4, child: Text('4')),
              DropdownMenuItem(value: 8, child: Text('8')),
            ],
            onChanged: (value) => setState(() => _indentSize = value ?? 2),
          ),
          const SizedBox(height: 12),
          DropdownButtonFormField<String>(
            isExpanded: true,
            initialValue: _endOfLine,
            decoration: const InputDecoration(
              labelText: 'End of line',
              border: OutlineInputBorder(),
            ),
            items: const [
              DropdownMenuItem(value: 'lf', child: Text('lf')),
              DropdownMenuItem(value: 'crlf', child: Text('crlf')),
              DropdownMenuItem(value: 'cr', child: Text('cr')),
            ],
            onChanged: (value) => setState(() => _endOfLine = value ?? 'lf'),
          ),
          const SizedBox(height: 12),
          DropdownButtonFormField<String>(
            isExpanded: true,
            initialValue: _charset,
            decoration: const InputDecoration(
              labelText: 'Charset',
              border: OutlineInputBorder(),
            ),
            items: const [
              DropdownMenuItem(value: 'utf-8', child: Text('utf-8')),
              DropdownMenuItem(value: 'latin1', child: Text('latin1')),
              DropdownMenuItem(value: 'utf-8-bom', child: Text('utf-8-bom')),
              DropdownMenuItem(value: 'utf-16be', child: Text('utf-16be')),
              DropdownMenuItem(value: 'utf-16le', child: Text('utf-16le')),
            ],
            onChanged: (value) => setState(() => _charset = value ?? 'utf-8'),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _maxLineLengthController,
            keyboardType: TextInputType.number,
            onChanged: (_) => setState(() {}),
            decoration: const InputDecoration(
              labelText: 'Max line length (optional)',
              helperText: 'Leave empty to omit max_line_length.',
              border: OutlineInputBorder(),
            ),
          ),
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            title: const Text('Trim trailing whitespace'),
            value: _trimTrailingWhitespace,
            onChanged: (value) =>
                setState(() => _trimTrailingWhitespace = value),
          ),
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            title: const Text('Insert final newline'),
            value: _insertFinalNewline,
            onChanged: (value) => setState(() => _insertFinalNewline = value),
          ),
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            title: const Text('Markdown override'),
            subtitle: const Text(
              'Adds [*.md] trim_trailing_whitespace = false.',
            ),
            value: _markdownOverride,
            onChanged: (value) => setState(() => _markdownOverride = value),
          ),
          if (error.isNotEmpty) ...[
            const SizedBox(height: 8),
            Text(
              error,
              style: theme.textTheme.bodySmall?.copyWith(
                color: theme.colorScheme.error,
              ),
            ),
            const SizedBox(height: 8),
          ],
          const SizedBox(height: 8),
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
                          'EditorConfig output',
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
                    minLines: 8,
                    maxLines: 16,
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),
          ToolStatusBar(
            info: [
              _root ? 'Root config' : 'Nested config',
              '${output.split('\n').length} line(s)',
            ],
          ),
        ],
      ),
    );
  }
}
