import 'dart:async';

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
  bool _ignoreWhitespace = false;
  bool _ignoreCase = false;
  String _notice = '';
  List<_DiffOp> _ops = const [];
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

  String _normalize(String token) {
    var value = token;
    if (_ignoreWhitespace) value = value.trim();
    if (_ignoreCase) value = value.toLowerCase();
    return value;
  }

  List<String> _tokenize(String s) {
    if (s.isEmpty) return const [];
    if (_wordLevel) {
      return RegExp(r'\s+|\S+').allMatches(s).map((m) => m.group(0)!).toList();
    }
    return s.runes.map((r) => String.fromCharCode(r)).toList();
  }

  List<_DiffOp> _diff(List<String> a, List<String> b) {
    final n = a.length;
    final m = b.length;
    final normA = a.map(_normalize).toList(growable: false);
    final normB = b.map(_normalize).toList(growable: false);
    final width = m + 1;
    final dp = List<int>.filled((n + 1) * width, 0);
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
    final ops = <_DiffOp>[];
    var i = 0;
    var j = 0;
    while (i < n && j < m) {
      if (normA[i] == normB[j]) {
        ops.add(_DiffOp(_Op.equal, a[i]));
        i++;
        j++;
      } else if (dp[(i + 1) * width + j] >= dp[i * width + j + 1]) {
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

  void _compute() {
    if (!mounted) return;
    final a = _tokenize(_old);
    final b = _tokenize(_new);
    final cells = (a.length + 1) * (b.length + 1);
    if (cells > 1200000) {
      setState(() {
        _ops = const [];
        _notice = 'Input is too large for this diff mode. Switch to word-level or shorten the text.';
      });
      return;
    }
    final ops = _diff(a, b);
    setState(() {
      _ops = ops;
      _notice = '';
    });
  }

  String _diffText() {
    final buffer = StringBuffer();
    for (final op in _ops) {
      switch (op.op) {
        case _Op.equal:
          buffer.write(op.text);
          break;
        case _Op.insert:
          buffer.write('{+${op.text}+}');
          break;
        case _Op.delete:
          buffer.write('[-${op.text}-]');
          break;
      }
    }
    return buffer.toString();
  }

  void _swap() {
    setState(() {
      final temp = _old;
      _old = _new;
      _new = temp;
    });
    _scheduleCompute();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final base = theme.textTheme.bodyMedium ?? const TextStyle();

    var inserts = 0;
    var deletes = 0;
    final spans = <TextSpan>[];
    for (final op in _ops) {
      switch (op.op) {
        case _Op.equal:
          spans.add(TextSpan(text: op.text, style: base));
          break;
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
          break;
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
          break;
      }
    }

    return Scaffold(
      appBar: AppBar(
        title: const Text('Text Diff'),
        actions: [
          IconButton(
            tooltip: 'Swap sides',
            onPressed: _swap,
            icon: const Icon(Icons.swap_horiz),
          ),
          CopyButton(text: _diffText(), label: 'Copy diff'),
        ],
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
            child: Wrap(
              spacing: 8,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                FilterChip(
                  label: const Text('Word level'),
                  selected: _wordLevel,
                  onSelected: (value) {
                    setState(() => _wordLevel = value);
                    _scheduleCompute();
                  },
                ),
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
            flex: 2,
            child: SplitPane(
              left: Padding(
                padding: const EdgeInsets.all(AppTokens.spacingMd),
                child: ThemedCodeEditor(
                  initialValue: _old,
                  onChanged: (v) {
                    _old = v;
                    _scheduleCompute();
                  },
                  hint: 'Original text…',
                  minLines: 6,
                  maxLines: 30,
                ),
              ),
              right: Padding(
                padding: const EdgeInsets.all(AppTokens.spacingMd),
                child: ThemedCodeEditor(
                  initialValue: _new,
                  onChanged: (v) {
                    _new = v;
                    _scheduleCompute();
                  },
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
                child: _notice.isNotEmpty
                    ? Text(_notice)
                    : SelectableText.rich(TextSpan(children: spans)),
              ),
            ),
          ),
          ToolStatusBar(
            info: [
              '+$inserts -$deletes',
              _wordLevel ? 'word-level' : 'char-level',
              if (_notice.isNotEmpty) _notice,
            ],
          ),
        ],
      ),
    );
  }
}
