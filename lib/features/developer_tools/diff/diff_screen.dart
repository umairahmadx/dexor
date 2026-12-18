import 'dart:async';

import 'package:flutter/material.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/widgets/shared_widgets.dart';

class DiffScreen extends StatefulWidget {
  const DiffScreen({super.key});

  @override
  State<DiffScreen> createState() => _DiffScreenState();
}

class _DiffLine {
  const _DiffLine(this.type, this.text, {this.oldLine, this.newLine});

  // type: 0 = equal, 1 = added, -1 = removed.
  final int type;
  final String text;
  final int? oldLine;
  final int? newLine;
}

class _DiffScreenState extends State<DiffScreen> {
  String _original = '';
  String _changed = '';
  bool _ignoreWhitespace = false;
  bool _ignoreCase = false;
  String _notice = '';
  List<_DiffLine> _diff = const [];
  Timer? _debounce;

  @override
  void dispose() {
    _debounce?.cancel();
    super.dispose();
  }

  void _scheduleCompute() {
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 160), _compute);
  }

  String _normalize(String line) {
    var value = line;
    if (_ignoreWhitespace) {
      value = value.trim().replaceAll(RegExp(r'\s+'), ' ');
    }
    if (_ignoreCase) value = value.toLowerCase();
    return value;
  }

  List<String> _lines(String text) =>
      text.isEmpty ? const <String>[] : text.split('\n');

  void _compute() {
    if (!mounted) return;
    final a = _lines(_original);
    final b = _lines(_changed);
    final n = a.length;
    final m = b.length;
    if (n == 0 && m == 0) {
      setState(() {
        _diff = const [];
        _notice = '';
      });
      return;
    }
    final normA = a.map(_normalize).toList(growable: false);
    final normB = b.map(_normalize).toList(growable: false);
    final cells = (n + 1) * (m + 1);
    if (cells > 1500000) {
      setState(() {
        _diff = const [];
        _notice = 'Input is too large for an inline diff. Reduce the text size or split it.';
      });
      return;
    }

    // LCS dynamic programming table (flat for memory efficiency).
    final width = m + 1;
    final dp = List<int>.filled(cells, 0);
    for (var i = n - 1; i >= 0; i--) {
      for (var j = m - 1; j >= 0; j--) {
        final index = i * width + j;
        if (normA[i] == normB[j]) {
          dp[index] = dp[(i + 1) * width + j + 1] + 1;
        } else {
          final down = dp[(i + 1) * width + j];
          final right = dp[i * width + j + 1];
          dp[index] = down >= right ? down : right;
        }
      }
    }

    final result = <_DiffLine>[];
    var i = 0;
    var j = 0;
    while (i < n && j < m) {
      if (normA[i] == normB[j]) {
        result.add(_DiffLine(0, a[i], oldLine: i + 1, newLine: j + 1));
        i++;
        j++;
      } else if (dp[(i + 1) * width + j] >= dp[i * width + j + 1]) {
        result.add(_DiffLine(-1, a[i], oldLine: i + 1));
        i++;
      } else {
        result.add(_DiffLine(1, b[j], newLine: j + 1));
        j++;
      }
    }
    while (i < n) {
      result.add(_DiffLine(-1, a[i], oldLine: i + 1));
      i++;
    }
    while (j < m) {
      result.add(_DiffLine(1, b[j], newLine: j + 1));
      j++;
    }

    setState(() {
      _diff = result;
      _notice = '';
    });
  }

  String _diffText() {
    final buffer = StringBuffer();
    for (final line in _diff) {
      if (line.type == 1) {
        buffer.writeln('+ ${line.text}');
      } else if (line.type == -1) {
        buffer.writeln('- ${line.text}');
      } else {
        buffer.writeln('  ${line.text}');
      }
    }
    return buffer.toString().trimRight();
  }

  void _swapSides() {
    setState(() {
      final temp = _original;
      _original = _changed;
      _changed = temp;
    });
    _scheduleCompute();
  }

  Widget _paneTitle(String title) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 12, 12, 0),
      child: Align(
        alignment: Alignment.centerLeft,
        child: Text(title, style: const TextStyle(fontWeight: FontWeight.w700)),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    var added = 0;
    var removed = 0;
    var equal = 0;
    for (final d in _diff) {
      if (d.type == 1) {
        added++;
      } else if (d.type == -1) {
        removed++;
      } else {
        equal++;
      }
    }

    return Scaffold(
      appBar: AppBar(
        title: const Text('Diff Viewer'),
        actions: [
          IconButton(
            tooltip: 'Swap sides',
            onPressed: _swapSides,
            icon: const Icon(Icons.swap_horiz),
          ),
          if (_diff.isNotEmpty)
            CopyButton(text: _diffText(), label: 'Copy Diff'),
        ],
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
            child: Wrap(
              spacing: 8,
              children: [
                FilterChip(
                  label: const Text('Ignore whitespace'),
                  selected: _ignoreWhitespace,
                  onSelected: (value) {
                    setState(() => _ignoreWhitespace = value);
                    _scheduleCompute();
                  },
                ),
                FilterChip(
                  label: const Text('Ignore case'),
                  selected: _ignoreCase,
                  onSelected: (value) {
                    setState(() => _ignoreCase = value);
                    _scheduleCompute();
                  },
                ),
              ],
            ),
          ),
          Expanded(
            flex: 3,
            child: SplitPane(
              left: Column(
                children: [
                  _paneTitle('Original'),
                  Expanded(
                    child: Padding(
                      padding: const EdgeInsets.all(12),
                      child: ThemedCodeEditor(
                        initialValue: _original,
                        onChanged: (value) {
                          _original = value;
                          _scheduleCompute();
                        },
                        hint: 'Original text...',
                        minLines: 5,
                      ),
                    ),
                  ),
                ],
              ),
              right: Column(
                children: [
                  _paneTitle('Changed'),
                  Expanded(
                    child: Padding(
                      padding: const EdgeInsets.all(12),
                      child: ThemedCodeEditor(
                        initialValue: _changed,
                        onChanged: (value) {
                          _changed = value;
                          _scheduleCompute();
                        },
                        hint: 'Changed text...',
                        minLines: 5,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          const Divider(height: 1),
          Expanded(
            flex: 2,
            child: _notice.isNotEmpty
                ? Center(
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Text(_notice, textAlign: TextAlign.center),
                    ),
                  )
                : _diff.isEmpty
                ? const Center(
                    child: Text('Edit both sides to compute a diff.'),
                  )
                : ListView.separated(
                    padding: const EdgeInsets.all(8),
                    itemCount: _diff.length,
                    separatorBuilder: (_, _) => const SizedBox(height: 2),
                    itemBuilder: (context, index) {
                      final line = _diff[index];
                      final color = line.type == 1
                          ? AppColors.valid
                          : line.type == -1
                          ? AppColors.invalid
                          : null;
                      final prefix = line.type == 1
                          ? '+ '
                          : line.type == -1
                          ? '- '
                          : '  ';
                      final oldNum = line.oldLine?.toString() ?? '';
                      final newNum = line.newLine?.toString() ?? '';
                      return Container(
                        decoration: BoxDecoration(
                          border: Border(
                            left: BorderSide(
                              color: color ?? Colors.transparent,
                              width: 3,
                            ),
                          ),
                        ),
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 2,
                        ),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            SizedBox(
                              width: 32,
                              child: Text(
                                oldNum,
                                textAlign: TextAlign.right,
                                style: const TextStyle(
                                  fontFamily: 'monospace',
                                  fontSize: 12,
                                  color: Colors.grey,
                                ),
                              ),
                            ),
                            SizedBox(
                              width: 32,
                              child: Text(
                                newNum,
                                textAlign: TextAlign.right,
                                style: const TextStyle(
                                  fontFamily: 'monospace',
                                  fontSize: 12,
                                  color: Colors.grey,
                                ),
                              ),
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                '$prefix${line.text}',
                                style: TextStyle(
                                  fontFamily: 'monospace',
                                  color: color,
                                ),
                              ),
                            ),
                          ],
                        ),
                      );
                    },
                  ),
          ),
          ToolStatusBar(
            info: [
              '+$added -$removed ~$equal',
              '$_diff.length lines',
              if (_notice.isNotEmpty) _notice,
            ],
          ),
        ],
      ),
    );
  }
}
