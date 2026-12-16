import 'package:flutter/material.dart';

import '../../../core/widgets/shared_widgets.dart';
import '../../../core/theme/app_colors.dart';

class DiffScreen extends StatefulWidget {
  const DiffScreen({super.key});

  @override
  State<DiffScreen> createState() => _DiffScreenState();
}

class _DiffLine {
  const _DiffLine(this.type, this.text);
  // type: 0 = equal, 1 = added, -1 = removed.
  final int type;
  final String text;
}

class _DiffScreenState extends State<DiffScreen> {
  String _original = '';
  String _changed = '';
  List<_DiffLine> _diff = const [];

  void _compute() {
    final a = _original.split('\n');
    final b = _changed.split('\n');
    final n = a.length;
    final m = b.length;

    // LCS dynamic programming table.
    final dp = List.generate(n + 1, (_) => List.filled(m + 1, 0));
    for (var i = n - 1; i >= 0; i--) {
      for (var j = m - 1; j >= 0; j--) {
        dp[i][j] = a[i] == b[j]
            ? dp[i + 1][j + 1] + 1
            : (dp[i + 1][j] >= dp[i][j + 1] ? dp[i + 1][j] : dp[i][j + 1]);
      }
    }

    final result = <_DiffLine>[];
    var i = 0;
    var j = 0;
    while (i < n && j < m) {
      if (a[i] == b[j]) {
        result.add(_DiffLine(0, a[i]));
        i++;
        j++;
      } else if (dp[i + 1][j] >= dp[i][j + 1]) {
        result.add(_DiffLine(-1, a[i]));
        i++;
      } else {
        result.add(_DiffLine(1, b[j]));
        j++;
      }
    }
    while (i < n) {
      result.add(_DiffLine(-1, a[i]));
      i++;
    }
    while (j < m) {
      result.add(_DiffLine(1, b[j]));
      j++;
    }

    setState(() => _diff = result);
  }

  String _diffText() {
    final buf = StringBuffer();
    for (final line in _diff) {
      if (line.type == 1) {
        buf.writeln('+ ${line.text}');
      } else if (line.type == -1) {
        buf.writeln('- ${line.text}');
      } else {
        buf.writeln('  ${line.text}');
      }
    }
    return buf.toString();
  }

  Widget _paneTitle(String title) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 12, 12, 0),
      child: Text(
        title,
        style: const TextStyle(fontWeight: FontWeight.w700),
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
          if (_diff.isNotEmpty) CopyButton(text: _diffText(), label: 'Copy Diff'),
        ],
      ),
      body: Column(
        children: [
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
                          _compute();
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
                          _compute();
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
            child: _diff.isEmpty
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
                        child: Text(
                          '$prefix${line.text}',
                          style: TextStyle(
                            fontFamily: 'monospace',
                            color: color,
                          ),
                        ),
                      );
                    },
                  ),
          ),
          ToolStatusBar(info: [
            '+$added -$removed ~$equal',
            '$_diff.length lines',
          ]),
        ],
      ),
    );
  }
}
