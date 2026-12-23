import 'package:flutter/material.dart';

import '../../../core/widgets/shared_widgets.dart';

const _reservedWindowsNames = <String>{
  'CON',
  'PRN',
  'AUX',
  'NUL',
  'COM1',
  'COM2',
  'COM3',
  'COM4',
  'COM5',
  'COM6',
  'COM7',
  'COM8',
  'COM9',
  'LPT1',
  'LPT2',
  'LPT3',
  'LPT4',
  'LPT5',
  'LPT6',
  'LPT7',
  'LPT8',
  'LPT9',
};

void _validateReplacement(String value, String label) {
  if (value.length > 8) {
    throw ArgumentError('$label must be at most 8 characters.');
  }
  if (RegExp(r'[<>:"/\\|?*\x00-\x1F\x7F]').hasMatch(value)) {
    throw ArgumentError('$label cannot contain path or reserved characters.');
  }
}

String _trimSegmentEdges(
  String value,
  String spaceReplacement,
  String otherReplacement,
) {
  var result = value;
  final tokens = <String>[
    if (spaceReplacement.isNotEmpty) spaceReplacement,
    if (otherReplacement.isNotEmpty && otherReplacement != spaceReplacement)
      otherReplacement,
  ];
  var changed = true;
  while (changed && result.isNotEmpty) {
    changed = false;
    for (final token in tokens) {
      if (result.startsWith(token)) {
        result = result.substring(token.length);
        changed = true;
      }
      if (result.isNotEmpty && result.endsWith(token)) {
        result = result.substring(0, result.length - token.length);
        changed = true;
      }
    }
    final dotsAndSpace = result
        .replaceAll(RegExp(r'^[.\s]+'), '')
        .replaceAll(RegExp(r'[.\s]+$'), '');
    if (dotsAndSpace != result) {
      result = dotsAndSpace;
      changed = true;
    }
  }
  return result;
}

String _sanitizeSegment(
  String value, {
  required String spaceReplacement,
  required String otherReplacement,
  required bool collapseRepeats,
}) {
  var result = value.replaceAll(RegExp(r'\s+'), spaceReplacement);
  result = result.replaceAll(
    RegExp(r'[<>:"/\\|?*\x00-\x1F\x7F]'),
    otherReplacement,
  );
  if (collapseRepeats) {
    if (spaceReplacement.isNotEmpty) {
      result = result.replaceAll(
        RegExp('${RegExp.escape(spaceReplacement)}+'),
        spaceReplacement,
      );
    }
    if (otherReplacement.isNotEmpty && otherReplacement != spaceReplacement) {
      result = result.replaceAll(
        RegExp('${RegExp.escape(otherReplacement)}+'),
        otherReplacement,
      );
    }
  }
  return _trimSegmentEdges(result, spaceReplacement, otherReplacement);
}

/// Sanitizes a filename or path into a portable single filename.
String sanitizeFilename(
  String input, {
  bool lowercase = true,
  String spaceReplacement = '-',
  String otherReplacement = '_',
  int maxLength = 120,
  bool preserveExtension = true,
  bool collapseRepeats = true,
}) {
  if (input.length > 10000) {
    throw ArgumentError('Filename input must be 10,000 characters or fewer.');
  }
  if (maxLength < 1 || maxLength > 255) {
    throw ArgumentError('Max length must be between 1 and 255.');
  }
  _validateReplacement(spaceReplacement, 'Space replacement');
  _validateReplacement(otherReplacement, 'Other replacement');
  final trimmed = input.trim();
  if (trimmed.isEmpty) {
    throw const FormatException('Filename cannot be empty.');
  }
  final baseName = trimmed.replaceAll(RegExp(r'^.*[\\/]'), '');
  if (baseName.isEmpty) {
    throw const FormatException('Filename cannot be empty.');
  }
  var stem = baseName;
  var extension = '';
  if (preserveExtension) {
    final dot = baseName.lastIndexOf('.');
    if (dot > 0 && dot < baseName.length - 1) {
      final candidate = baseName.substring(dot + 1);
      if (candidate.length <= 10) {
        stem = baseName.substring(0, dot);
        extension = candidate;
      }
    }
  }
  var sanitizedStem = _sanitizeSegment(
    stem,
    spaceReplacement: spaceReplacement,
    otherReplacement: otherReplacement,
    collapseRepeats: collapseRepeats,
  );
  var sanitizedExt = _sanitizeSegment(
    extension,
    spaceReplacement: spaceReplacement,
    otherReplacement: otherReplacement,
    collapseRepeats: collapseRepeats,
  );
  if (sanitizedStem.isEmpty) sanitizedStem = 'file';
  if (_reservedWindowsNames.contains(sanitizedStem.toUpperCase())) {
    sanitizedStem = '_$sanitizedStem';
  }
  if (lowercase) {
    sanitizedStem = sanitizedStem.toLowerCase();
    sanitizedExt = sanitizedExt.toLowerCase();
  }
  var name = sanitizedExt.isEmpty
      ? sanitizedStem
      : '$sanitizedStem.$sanitizedExt';
  if (name.length > maxLength) {
    if (sanitizedExt.isNotEmpty && maxLength > sanitizedExt.length + 1) {
      final allowedStem = maxLength - sanitizedExt.length - 1;
      var truncated = sanitizedStem.substring(0, allowedStem);
      truncated = _trimSegmentEdges(
        truncated,
        spaceReplacement,
        otherReplacement,
      );
      name = truncated.isEmpty
          ? sanitizedExt.substring(0, maxLength)
          : '$truncated.$sanitizedExt';
    } else {
      name = name.substring(0, maxLength);
      name = name.replaceAll(RegExp(r'[.\s]+$'), '');
    }
  }
  return name.isEmpty ? 'file' : name;
}

class FilenameSanitizerScreen extends StatefulWidget {
  const FilenameSanitizerScreen({super.key});

  @override
  State<FilenameSanitizerScreen> createState() =>
      _FilenameSanitizerScreenState();
}

class _FilenameSanitizerScreenState extends State<FilenameSanitizerScreen> {
  final _filenameController = TextEditingController(
    text: 'Folder/My Report: Q1 <Final>.PDF',
  );
  final _spaceController = TextEditingController(text: '-');
  final _otherController = TextEditingController(text: '_');
  final _maxLengthController = TextEditingController(text: '120');
  bool _lowercase = true;
  bool _preserveExtension = true;
  bool _collapseRepeats = true;

  @override
  void dispose() {
    _filenameController.dispose();
    _spaceController.dispose();
    _otherController.dispose();
    _maxLengthController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    var output = '';
    var error = '';
    var maxLength = 120;
    try {
      final parsedMax = int.tryParse(_maxLengthController.text.trim());
      if (parsedMax == null) {
        throw const FormatException('Max length must be a whole number.');
      }
      maxLength = parsedMax;
      output = sanitizeFilename(
        _filenameController.text,
        lowercase: _lowercase,
        spaceReplacement: _spaceController.text,
        otherReplacement: _otherController.text,
        maxLength: parsedMax,
        preserveExtension: _preserveExtension,
        collapseRepeats: _collapseRepeats,
      );
    } on FormatException catch (exception) {
      error = exception.message;
    } on ArgumentError catch (exception) {
      error = '${exception.message}';
    }
    final dot = output.lastIndexOf('.');
    final extensionLabel = dot > 0 && dot < output.length - 1
        ? output.substring(dot + 1)
        : 'none';
    return Scaffold(
      appBar: AppBar(title: const Text('Filename Sanitizer')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text(
            'Turn messy names or paths into safe, portable filenames with '
            'configurable replacements, extension handling, and length limits.',
            style: theme.textTheme.bodyMedium,
          ),
          const SizedBox(height: 16),
          TextField(
            controller: _filenameController,
            onChanged: (_) => setState(() {}),
            style: const TextStyle(fontFamily: 'monospace'),
            decoration: const InputDecoration(
              labelText: 'Filename or path',
              hintText: 'Folder/My Report: Q1.PDF',
              helperText: 'Directory paths are stripped automatically.',
              border: OutlineInputBorder(),
            ),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: TextField(
                  controller: _spaceController,
                  onChanged: (_) => setState(() {}),
                  style: const TextStyle(fontFamily: 'monospace'),
                  decoration: const InputDecoration(
                    labelText: 'Spaces become',
                    border: OutlineInputBorder(),
                    isDense: true,
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: TextField(
                  controller: _otherController,
                  onChanged: (_) => setState(() {}),
                  style: const TextStyle(fontFamily: 'monospace'),
                  decoration: const InputDecoration(
                    labelText: 'Illegal become',
                    border: OutlineInputBorder(),
                    isDense: true,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            title: const Text('Lowercase'),
            subtitle: const Text('Convert stem and extension to lowercase.'),
            value: _lowercase,
            onChanged: (value) => setState(() => _lowercase = value),
          ),
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            title: const Text('Preserve extension'),
            subtitle: const Text('Keep a short trailing extension intact.'),
            value: _preserveExtension,
            onChanged: (value) => setState(() => _preserveExtension = value),
          ),
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            title: const Text('Collapse repeated replacements'),
            subtitle: const Text('Squash runs of replacements into one.'),
            value: _collapseRepeats,
            onChanged: (value) => setState(() => _collapseRepeats = value),
          ),
          const SizedBox(height: 8),
          TextField(
            controller: _maxLengthController,
            keyboardType: TextInputType.number,
            onChanged: (_) => setState(() {}),
            decoration: const InputDecoration(
              labelText: 'Max length',
              helperText: '1–255 characters.',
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
                          'Sanitized filename',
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
                    minLines: 1,
                    maxLines: 3,
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),
          ToolStatusBar(
            info: [
              '${output.length} char(s)',
              'limit $maxLength',
              'ext: $extensionLabel',
            ],
          ),
        ],
      ),
    );
  }
}
