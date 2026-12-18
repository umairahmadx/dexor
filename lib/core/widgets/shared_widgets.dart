import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../settings/app_settings.dart';
import '../theme/app_colors.dart';
import '../theme/app_tokens.dart';

class ThemedCodeEditor extends StatefulWidget {
  const ThemedCodeEditor({
    super.key,
    required this.initialValue,
    required this.onChanged,
    this.minLines = 3,
    this.maxLines = 10,
    this.hint = 'Enter content...',
    this.readOnly = false,
  });

  final String initialValue;
  final ValueChanged<String> onChanged;
  final int minLines;
  final int maxLines;
  final String hint;
  final bool readOnly;

  @override
  State<ThemedCodeEditor> createState() => _ThemedCodeEditorState();
}

class _ThemedCodeEditorState extends State<ThemedCodeEditor> {
  late TextEditingController _controller;
  int _lineCount = 1;

  @override
  void initState() {
    super.initState();
    _controller = TextEditingController(text: widget.initialValue);
    _lineCount = _countLines(widget.initialValue);
    _controller.addListener(_onTextChanged);
  }

  static int _countLines(String text) =>
      text.isEmpty ? 1 : '\n'.allMatches(text).length + 1;

  void _onTextChanged() {
    final count = _countLines(_controller.text);
    if (count != _lineCount) {
      setState(() => _lineCount = count);
    }
    widget.onChanged(_controller.text);
  }

  @override
  void didUpdateWidget(covariant ThemedCodeEditor oldWidget) {
    super.didUpdateWidget(oldWidget);
    // Sync programmatic changes from the parent (tool swaps, presets, etc.)
    // without disturbing normal user typing, where the values already match.
    if (widget.initialValue != _controller.text) {
      _controller.removeListener(_onTextChanged);
      _controller.value = TextEditingValue(
        text: widget.initialValue,
        selection: TextSelection.collapsed(offset: widget.initialValue.length),
      );
      _lineCount = _countLines(widget.initialValue);
      _controller.addListener(_onTextChanged);
    }
  }

  @override
  void dispose() {
    _controller.removeListener(_onTextChanged);
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final settings = AppSettings.instance;
    final fontSize = settings.editorFontSize;
    final style = theme.textTheme.bodyMedium?.copyWith(
      fontFamily: 'monospace',
      fontSize: fontSize,
    );

    final field = TextField(
      controller: _controller,
      minLines: widget.minLines,
      maxLines: settings.editorWordWrap ? widget.maxLines : null,
      readOnly: widget.readOnly,
      decoration: InputDecoration(
        hintText: widget.hint,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(AppTokens.radiusSm),
        ),
        contentPadding: const EdgeInsets.all(12),
      ),
      style: style,
    );

    final gutterLines = _lineCount < widget.minLines
        ? widget.minLines
        : _lineCount;
    final gutter = settings.editorLineNumbers
        ? SizedBox(
            width: 38,
            height: 24 + gutterLines * fontSize * 1.4,
            child: Container(
              padding: const EdgeInsets.only(top: 12, left: 4, right: 6),
              decoration: BoxDecoration(
                color: theme.colorScheme.surfaceContainerHighest.withValues(
                  alpha: 0.45,
                ),
                borderRadius: const BorderRadius.horizontal(
                  left: Radius.circular(AppTokens.radiusSm),
                ),
              ),
              child: Text(
                List.generate(_lineCount, (i) => '${i + 1}').join('\n'),
                textAlign: TextAlign.right,
                style: style?.copyWith(
                  color: theme.colorScheme.outline,
                  height: 1.4,
                ),
              ),
            ),
          )
        : null;

    Widget content = field;
    if (!settings.editorWordWrap) {
      content = SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: SizedBox(width: 2000, child: field),
      );
    }

    if (gutter != null) {
      content = Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          gutter,
          const SizedBox(width: 4),
          Expanded(child: content),
        ],
      );
    }

    return AnimatedContainer(
      duration: AppTokens.fast,
      curve: AppTokens.standardCurve,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(AppTokens.radiusSm),
        boxShadow: [
          BoxShadow(
            color: theme.colorScheme.primary.withValues(alpha: 0.06),
            blurRadius: 18,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: content,
    );
  }
}

class SplitPane extends StatefulWidget {
  const SplitPane({
    super.key,
    required this.left,
    required this.right,
    this.ratio = 0.5,
  });

  final Widget left;
  final Widget right;
  final double ratio;

  @override
  State<SplitPane> createState() => _SplitPaneState();
}

class _SplitPaneState extends State<SplitPane> {
  late double _ratio;

  @override
  void initState() {
    super.initState();
    _ratio = widget.ratio;
  }

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final totalWidth = constraints.maxWidth;
        const dividerWidth = 4.0;
        final leftWidth = (totalWidth - dividerWidth) * _ratio;

        return GestureDetector(
          onHorizontalDragUpdate: (details) {
            setState(() {
              _ratio += details.delta.dx / totalWidth;
              _ratio = _ratio.clamp(0.2, 0.8).toDouble();
            });
          },
          child: Row(
            children: [
              SizedBox(width: leftWidth, child: widget.left),
              MouseRegion(
                cursor: SystemMouseCursors.resizeColumn,
                child: Container(
                  width: dividerWidth,
                  color: Theme.of(context).colorScheme.outlineVariant,
                ),
              ),
              Expanded(child: widget.right),
            ],
          ),
        );
      },
    );
  }
}

class ToolStatusBar extends StatelessWidget {
  const ToolStatusBar({super.key, required this.info});

  final List<String> info;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: theme.colorScheme.surface,
        border: Border(
          top: BorderSide(color: theme.colorScheme.outlineVariant),
        ),
      ),
      child: Row(
        children: [
          const Icon(Icons.circle, size: 10, color: AppColors.valid),
          const SizedBox(width: 8),
          Expanded(
            child: Wrap(
              spacing: 16,
              children: [for (final text in info) Text(text)],
            ),
          ),
        ],
      ),
    );
  }
}

class CopyButton extends StatefulWidget {
  const CopyButton({super.key, required this.text, this.label = 'Copy'});

  final String text;
  final String label;

  @override
  State<CopyButton> createState() => _CopyButtonState();
}

class _CopyButtonState extends State<CopyButton> {
  bool _copied = false;

  @override
  Widget build(BuildContext context) {
    return FilledButton.tonalIcon(
      onPressed: () {
        Clipboard.setData(ClipboardData(text: widget.text));
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text('${widget.label} copied!')));
        setState(() => _copied = true);
        Future.delayed(const Duration(seconds: 2), () {
          if (mounted) setState(() => _copied = false);
        });
      },
      icon: Icon(_copied ? Icons.check : Icons.copy),
      label: Text(widget.label),
    );
  }
}
