import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_tokens.dart';
import '../../../core/widgets/shared_widgets.dart';

class TextDiffScreen extends StatefulWidget {
  const TextDiffScreen({super.key});

  @override
  State<TextDiffScreen> createState() => _TextDiffScreenState();
}

enum _Op { equal, insert, delete }

class _DiffOp {
  const _DiffOp(this.op, this.text);
  final _Op op;
  final String text;
}

class _TextDiffScreenState extends State<TextDiffScreen> {
  String _old = '';
  String _new = '';
  bool _wordLevel = true;

  List<String> _tokenize(String s) {
    if (_wordLevel) {
      return RegExp(r'\s+|\S+').allMatches(s).map((m) => m.group(0)!).toList();
    }
    return s.runes.map((r) => String.fromCharCode(r)).toList();
  }

  List<_DiffOp> _diff(List<String> a, List<String> b) {
    final n = a.length;
    final m = b.length;
    final dp = List.generate(n + 1, (_) => List.filled(m + 1, 0));
    for (var i = n - 1; i >= 0; i--) {
      for (var j = m - 1; j >= 0; j--) {
        if (a[i] == b[j]) {
          dp[i][j] = dp[i + 1][j + 1] + 1;
        } else {
          dp[i][j] = math.max(dp[i + 1][j], dp[i][j + 1]);
        }
      }
    }
    final ops = <_DiffOp>[];
    var i = 0;
    var j = 0;
    while (i < n && j < m) {
      if (a[i] == b[j]) {
        ops.add(_DiffOp(_Op.equal, a[i]));
        i++;
        j++;
      } else if (dp[i + 1][j] >= dp[i][j + 1]) {
        ops.add(_DiffOp(_Op.delete, a[i]));
        i++;
      } else {
        ops.add(_DiffOp(_Op.insert, b[j]));
        j++;
      }
    }
    while (i < n) {
      ops.add(_DiffOp(_Op.delete, a[i]));
      i++;
    }
    while (j < m) {
      ops.add(_DiffOp(_Op.insert, b[j]));
      j++;
    }
    return ops;
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final base = theme.textTheme.bodyMedium ?? const TextStyle();

    final ops = _diff(_tokenize(_old), _tokenize(_new));
    var inserts = 0;
    var deletes = 0;
    final spans = <TextSpan>[];
    for (final op in ops) {
      switch (op.op) {
        case _Op.equal:
          spans.add(TextSpan(text: op.text, style: base));
        case _Op.insert:
          inserts++;
          spans.add(
            TextSpan(
              text: op.text,
              style: base.copyWith(
                color: AppColors.green,
                decoration: TextDecoration.underline,
              ),
            ),
          );
        case _Op.delete:
          deletes++;
          spans.add(
            TextSpan(
              text: op.text,
              style: base.copyWith(
                color: AppColors.red,
                decoration: TextDecoration.lineThrough,
              ),
            ),
          );
      }
    }

    return Scaffold(
      appBar: AppBar(
        title: const Text('Text Diff'),
        actions: [
          Row(
            children: [
              const Text('Char'),
              Switch(
                value: _wordLevel,
                onChanged: (v) => setState(() => _wordLevel = v),
              ),
              const Text('Word'),
            ],
          ),
          CopyButton(text: _new, label: 'Copy'),
        ],
      ),
      body: Column(
        children: [
          Expanded(
            flex: 2,
            child: SplitPane(
              left: Padding(
                padding: const EdgeInsets.all(AppTokens.spacingMd),
                child: ThemedCodeEditor(
                  initialValue: _old,
                  onChanged: (v) => setState(() => _old = v),
                  hint: 'Original text…',
                  minLines: 6,
                  maxLines: 30,
                ),
              ),
              right: Padding(
                padding: const EdgeInsets.all(AppTokens.spacingMd),
                child: ThemedCodeEditor(
                  initialValue: _new,
                  onChanged: (v) => setState(() => _new = v),
                  hint: 'Changed text…',
                  minLines: 6,
                  maxLines: 30,
                ),
              ),
            ),
          ),
          Expanded(
            flex: 3,
            child: Container(
              width: double.infinity,
              padding: const EdgeInsets.all(AppTokens.spacingMd),
              child: SingleChildScrollView(
                child: SelectableText.rich(TextSpan(children: spans)),
              ),
            ),
          ),
          ToolStatusBar(
            info: [
              '+$inserts -$deletes',
              _wordLevel ? 'word-level' : 'char-level',
            ],
          ),
        ],
      ),
    );
  }
}
