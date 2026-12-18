import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../core/widgets/shared_widgets.dart';

class RegexTesterScreen extends StatefulWidget {
  const RegexTesterScreen({super.key});

  @override
  State<RegexTesterScreen> createState() => _RegexTesterScreenState();
}

class _RegexMatchInfo {
  const _RegexMatchInfo({
    required this.index,
    required this.start,
    required this.end,
    required this.text,
    required this.groups,
  });

  final int index;
  final int start;
  final int end;
  final String text;
  final List<String?> groups;
}

class _RegexTesterScreenState extends State<RegexTesterScreen> {
  final _patternController = TextEditingController();
  final _replacementController = TextEditingController();
  String _input = '';
  String _error = '';
  String _replacementResult = '';
  bool _caseInsensitive = false;
  bool _multiline = false;
  bool _dotAll = false;
  bool _unicode = false;
  List<_RegexMatchInfo> _matches = [];

  @override
  void dispose() {
    _patternController.dispose();
    _replacementController.dispose();
    super.dispose();
  }

  RegExp? _buildRegExp() {
    if (_patternController.text.isEmpty) return null;
    return RegExp(
      _patternController.text,
      caseSensitive: !_caseInsensitive,
      multiLine: _multiline,
      dotAll: _dotAll,
      unicode: _unicode,
    );
  }

  void _test() {
    if (_patternController.text.isEmpty) {
      setState(() {
        _matches = [];
        _error = '';
        _replacementResult = '';
      });
      return;
    }
    try {
      final regexp = _buildRegExp()!;
      final matches = regexp.allMatches(_input).toList(growable: false);
      final infos = <_RegexMatchInfo>[];
      for (var i = 0; i < matches.length; i++) {
        final m = matches[i];
        infos.add(
          _RegexMatchInfo(
            index: i,
            start: m.start,
            end: m.end,
            text: m.group(0) ?? '',
            groups: [for (var g = 1; g <= m.groupCount; g++) m.group(g)],
          ),
        );
      }
      final template = _replacementController.text;
      final replaced = template.isEmpty
          ? ''
          : _input.replaceAllMapped(
              regexp,
              (match) => _expandReplacement(template, match),
            );
      setState(() {
        _matches = infos;
        _error = '';
        _replacementResult = replaced;
      });
    } catch (e) {
      setState(() {
        _matches = [];
        _replacementResult = '';
        _error = 'Invalid pattern: $e';
      });
    }
  }

  String _expandReplacement(String template, Match match) {
    final buffer = StringBuffer();
    var i = 0;
    while (i < template.length) {
      final char = template[i];
      if (char == '\\' && i + 1 < template.length) {
        buffer.write(template[i + 1]);
        i += 2;
        continue;
      }
      if (char == r'$' && i + 1 < template.length) {
        final next = template[i + 1];
        if (next == r'$') {
          buffer.write(r'$');
          i += 2;
          continue;
        }
        if (next == '&') {
          buffer.write(match.group(0) ?? '');
          i += 2;
          continue;
        }
        if (RegExp(r'\d').hasMatch(next)) {
          var end = i + 1;
          while (end < template.length && end < i + 3) {
            if (!RegExp(r'\d').hasMatch(template[end])) break;
            end++;
          }
          final groupNumber = int.tryParse(template.substring(i + 1, end));
          if (groupNumber != null && groupNumber <= match.groupCount) {
            buffer.write(match.group(groupNumber) ?? '');
            i = end;
            continue;
          }
        }
      }
      buffer.write(char);
      i++;
    }
    return buffer.toString();
  }

  String _matchesReport() {
    final buffer = StringBuffer();
    for (final m in _matches) {
      buffer.writeln('[${m.index + 1}] "${m.text}" @ ${m.start}..${m.end}');
      if (m.groups.isNotEmpty) {
        buffer.writeln(
          '    groups: ${m.groups.map((g) => g ?? 'null').join(' | ')}',
        );
      }
    }
    return buffer.toString().trimRight();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final matchCount = _matches.length;
    final status = _error.isNotEmpty
        ? _error
        : _patternController.text.isEmpty
        ? 'Enter a pattern'
        : 'Found $matchCount match${matchCount == 1 ? '' : 'es'}';

    return Scaffold(
      appBar: AppBar(
        title: const Text('Regex Tester'),
        actions: [
          if (_matches.isNotEmpty)
            CopyButton(text: _matchesReport(), label: 'Copy matches'),
        ],
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(12, 12, 12, 6),
            child: TextField(
              controller: _patternController,
              onChanged: (_) => _test(),
              style: const TextStyle(fontFamily: 'monospace'),
              decoration: InputDecoration(
                labelText: 'Pattern',
                hintText: r'e.g. (\w+)@([\w.]+)',
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
                contentPadding: const EdgeInsets.all(12),
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(12, 6, 12, 6),
            child: TextField(
              controller: _replacementController,
              onChanged: (_) => _test(),
              style: const TextStyle(fontFamily: 'monospace'),
              decoration: InputDecoration(
                labelText: 'Replacement (optional; supports \$1, \$&, \$\$)',
                hintText: 'e.g. \$2',
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
                contentPadding: const EdgeInsets.all(12),
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12),
            child: Wrap(
              spacing: 8,
              children: [
                FilterChip(
                  label: const Text('Ignore case (i)'),
                  selected: _caseInsensitive,
                  onSelected: (v) {
                    setState(() => _caseInsensitive = v);
                    _test();
                  },
                ),
                FilterChip(
                  label: const Text('Multiline (m)'),
                  selected: _multiline,
                  onSelected: (v) {
                    setState(() => _multiline = v);
                    _test();
                  },
                ),
                FilterChip(
                  label: const Text('Dot all (s)'),
                  selected: _dotAll,
                  onSelected: (v) {
                    setState(() => _dotAll = v);
                    _test();
                  },
                ),
                FilterChip(
                  label: const Text('Unicode (u)'),
                  selected: _unicode,
                  onSelected: (v) {
                    setState(() => _unicode = v);
                    _test();
                  },
                ),
              ],
            ),
          ),
          if (_error.isNotEmpty)
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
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
                    child: Text(
                      'Test string',
                      style: theme.textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.w700,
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
                          _test();
                        },
                        hint: 'Test string...',
                        minLines: 5,
                      ),
                    ),
                  ),
                  if (_replacementController.text.isNotEmpty) ...[
                    const Divider(height: 1),
                    Padding(
                      padding: const EdgeInsets.all(12),
                      child: Row(
                        children: [
                          Expanded(
                            child: Text(
                              'Replaced preview',
                              style: theme.textTheme.titleSmall?.copyWith(
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                          IconButton(
                            tooltip: 'Copy replaced text',
                            icon: const Icon(Icons.copy),
                            onPressed: () {
                              Clipboard.setData(
                                ClipboardData(text: _replacementResult),
                              );
                              ScaffoldMessenger.of(context).showSnackBar(
                                const SnackBar(content: Text('Copied!')),
                              );
                            },
                          ),
                        ],
                      ),
                    ),
                    Expanded(
                      child: Padding(
                        padding: const EdgeInsets.fromLTRB(12, 0, 12, 12),
                        child: ThemedCodeEditor(
                          initialValue: _replacementResult,
                          onChanged: (_) {},
                          readOnly: true,
                          minLines: 3,
                          maxLines: 4,
                        ),
                      ),
                    ),
                  ],
                ],
              ),
              right: Column(
                children: [
                  Padding(
                    padding: const EdgeInsets.all(12),
                    child: Align(
                      alignment: Alignment.centerLeft,
                      child: Text(
                        'Matches ($matchCount)',
                        style: theme.textTheme.titleSmall?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ),
                  Expanded(
                    child: _matches.isEmpty
                        ? Center(child: Text(status))
                        : ListView.builder(
                            padding: const EdgeInsets.symmetric(horizontal: 12),
                            itemCount: _matches.length,
                            itemBuilder: (_, i) {
                              final m = _matches[i];
                              return Card(
                                child: Padding(
                                  padding: const EdgeInsets.all(10),
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        '[${m.index + 1}] ${m.text}',
                                        style: const TextStyle(
                                          fontFamily: 'monospace',
                                        ),
                                      ),
                                      Text(
                                        'offset ${m.start}..${m.end}',
                                        style: theme.textTheme.labelSmall,
                                      ),
                                      for (var g = 0; g < m.groups.length; g++)
                                        Text(
                                          'group ${g + 1}: ${m.groups[g] ?? '(unmatched)'}',
                                          style: theme.textTheme.bodySmall,
                                        ),
                                    ],
                                  ),
                                ),
                              );
                            },
                          ),
                  ),
                ],
              ),
            ),
          ),
          ToolStatusBar(info: [status]),
        ],
      ),
    );
  }
}
