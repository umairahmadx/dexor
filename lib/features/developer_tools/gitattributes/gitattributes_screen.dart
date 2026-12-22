import 'package:flutter/material.dart';

import '../../../core/widgets/shared_widgets.dart';

class GitattributesOptions {
  const GitattributesOptions({
    this.normalizeText = true,
    this.lineEnding = 'lf',
    this.markBinaries = true,
    this.scriptLineEndings = true,
    this.trackLfs = false,
    this.linguistHints = false,
  });

  final bool normalizeText;
  final String lineEnding;
  final bool markBinaries;
  final bool scriptLineEndings;
  final bool trackLfs;
  final bool linguistHints;
}

const gitattributesLineEndings = <String>['lf', 'crlf', 'native'];

const _gitattributesBinaryPatterns = <String>[
  '*.png',
  '*.jpg',
  '*.jpeg',
  '*.gif',
  '*.webp',
  '*.bmp',
  '*.ico',
  '*.tif',
  '*.tiff',
  '*.psd',
  '*.pdf',
  '*.zip',
  '*.gz',
  '*.tar',
  '*.7z',
  '*.rar',
  '*.mp3',
  '*.wav',
  '*.flac',
  '*.ogg',
  '*.mp4',
  '*.mov',
  '*.avi',
  '*.mkv',
  '*.webm',
  '*.woff',
  '*.woff2',
  '*.ttf',
  '*.otf',
  '*.eot',
  '*.jar',
  '*.war',
  '*.class',
  '*.apk',
  '*.aab',
  '*.so',
  '*.dll',
  '*.dylib',
  '*.exe',
  '*.bin',
  '*.wasm',
  '*.sqlite',
  '*.db',
];

const _gitattributesLfsPatterns = <String>[
  '*.png',
  '*.jpg',
  '*.jpeg',
  '*.gif',
  '*.webp',
  '*.psd',
  '*.mp4',
  '*.mov',
  '*.mkv',
  '*.wav',
  '*.flac',
  '*.mp3',
  '*.zip',
  '*.pdf',
];

/// Builds a `.gitattributes` file from the selected options.
String buildGitattributesContent(GitattributesOptions options) {
  if (!gitattributesLineEndings.contains(options.lineEnding)) {
    throw ArgumentError('Line ending must be lf, crlf, or native.');
  }
  final lines = <String>[];
  if (options.normalizeText) {
    final suffix = options.lineEnding == 'native'
        ? ''
        : ' eol=${options.lineEnding}';
    lines.add('# Auto-detect text files and normalize line endings');
    lines.add('* text=auto$suffix');
  }
  if (options.markBinaries) {
    final lfsSet = options.trackLfs
        ? _gitattributesLfsPatterns.toSet()
        : const <String>{};
    final binaryPatterns = _gitattributesBinaryPatterns
        .where((pattern) => !lfsSet.contains(pattern))
        .toList(growable: false);
    if (binaryPatterns.isNotEmpty) {
      lines.add('# Binary files');
      for (final pattern in binaryPatterns) {
        lines.add('$pattern binary');
      }
    }
  }
  if (options.trackLfs) {
    lines.add('# Git LFS tracked files');
    for (final pattern in _gitattributesLfsPatterns) {
      lines.add('$pattern filter=lfs diff=lfs merge=lfs -text');
    }
  }
  if (options.scriptLineEndings) {
    lines.add('# Script line endings');
    lines.add('*.sh text eol=lf');
    lines.add('*.bash text eol=lf');
    lines.add('*.bat text eol=crlf');
    lines.add('*.cmd text eol=crlf');
    lines.add('*.ps1 text eol=crlf');
  }
  if (options.linguistHints) {
    lines.add('# GitHub linguist hints');
    lines.add('docs/** linguist-documentation');
    lines.add('test/** linguist-generated');
    lines.add('tests/** linguist-generated');
    lines.add('vendor/** linguist-vendored');
    lines.add('dist/** linguist-generated');
    lines.add('build/** linguist-generated');
  }
  return lines.join('\n');
}

class GitattributesScreen extends StatefulWidget {
  const GitattributesScreen({super.key});

  @override
  State<GitattributesScreen> createState() => _GitattributesScreenState();
}

class _GitattributesScreenState extends State<GitattributesScreen> {
  bool _normalizeText = true;
  String _lineEnding = 'lf';
  bool _markBinaries = true;
  bool _scriptLineEndings = true;
  bool _trackLfs = false;
  bool _linguistHints = false;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    var content = '';
    var error = '';
    try {
      content = buildGitattributesContent(
        GitattributesOptions(
          normalizeText: _normalizeText,
          lineEnding: _lineEnding,
          markBinaries: _markBinaries,
          scriptLineEndings: _scriptLineEndings,
          trackLfs: _trackLfs,
          linguistHints: _linguistHints,
        ),
      );
    } on ArgumentError catch (exception) {
      error = '${exception.message}';
    }
    final lineCount = content.isEmpty ? 0 : content.split('\n').length;
    return Scaffold(
      appBar: AppBar(title: const Text('Gitattributes Generator')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text(
            'Generate a .gitattributes file with consistent line endings, '
            'binary markers, Git LFS patterns, and GitHub linguist hints.',
            style: theme.textTheme.bodyMedium,
          ),
          const SizedBox(height: 16),
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            title: const Text('Normalize text files'),
            subtitle: const Text('Adds * text=auto for consistent checkouts.'),
            value: _normalizeText,
            onChanged: (value) => setState(() => _normalizeText = value),
          ),
          DropdownButtonFormField<String>(
            isExpanded: true,
            initialValue: _lineEnding,
            decoration: const InputDecoration(
              labelText: 'Line endings',
              helperText: 'Applied to auto-detected text files.',
              border: OutlineInputBorder(),
            ),
            items: const [
              DropdownMenuItem(value: 'lf', child: Text('LF (Unix/macOS)')),
              DropdownMenuItem(value: 'crlf', child: Text('CRLF (Windows)')),
              DropdownMenuItem(value: 'native', child: Text('Native')),
            ],
            onChanged: _normalizeText
                ? (value) => setState(() => _lineEnding = value ?? 'lf')
                : null,
          ),
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            title: const Text('Mark binary files'),
            subtitle: const Text(
              'Prevents Git from diffing or merging common binary formats.',
            ),
            value: _markBinaries,
            onChanged: (value) => setState(() => _markBinaries = value),
          ),
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            title: const Text('Script line endings'),
            subtitle: const Text(
              'Uses LF for shell scripts and CRLF for Windows scripts.',
            ),
            value: _scriptLineEndings,
            onChanged: (value) => setState(() => _scriptLineEndings = value),
          ),
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            title: const Text('Track media with Git LFS'),
            subtitle: const Text(
              'Adds filter=lfs rules for large media files.',
            ),
            value: _trackLfs,
            onChanged: (value) => setState(() => _trackLfs = value),
          ),
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            title: const Text('GitHub linguist hints'),
            subtitle: const Text(
              'Marks docs, tests, vendor, and build folders for language stats.',
            ),
            value: _linguistHints,
            onChanged: (value) => setState(() => _linguistHints = value),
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
                          'Gitattributes file',
                          style: theme.textTheme.titleSmall?.copyWith(
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                      CopyButton(text: content),
                    ],
                  ),
                  const SizedBox(height: 8),
                  ThemedCodeEditor(
                    initialValue: content,
                    onChanged: (_) {},
                    readOnly: true,
                    minLines: 10,
                    maxLines: 22,
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),
          ToolStatusBar(
            info: [
              '$lineCount line(s)',
              _trackLfs ? 'Git LFS' : 'Standard',
              _normalizeText ? 'eol=$_lineEnding' : 'No text normalization',
            ],
          ),
        ],
      ),
    );
  }
}
