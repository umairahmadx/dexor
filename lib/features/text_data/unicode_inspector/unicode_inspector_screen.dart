import 'dart:convert' show utf8;

import 'package:flutter/material.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_tokens.dart';
import '../../../core/widgets/shared_widgets.dart';

class UnicodeInspectorScreen extends StatefulWidget {
  const UnicodeInspectorScreen({super.key});

  @override
  State<UnicodeInspectorScreen> createState() => _UnicodeInspectorScreenState();
}

class _UnicodeInspectorScreenState extends State<UnicodeInspectorScreen> {
  String _text = '';

  static String _codePoint(int cp) =>
      'U+${cp.toRadixString(16).toUpperCase().padLeft(4, '0')}';

  static String _hexBytes(List<int> bytes) => bytes
      .map((b) => b.toRadixString(16).toUpperCase().padLeft(2, '0'))
      .join(' ');

  String _summary() {
    final buf = StringBuffer();
    for (final cp in _text.runes) {
      final char = String.fromCharCode(cp);
      final utf8Bytes = utf8.encode(char);
      final utf16 = char.codeUnits
          .map((u) => u.toRadixString(16).toUpperCase().padLeft(4, '0'))
          .join(' ');
      buf.writeln(
        '${_codePoint(cp)}\t$char\tutf8: ${_hexBytes(utf8Bytes)}\tutf16: $utf16',
      );
    }
    return buf.toString();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final runes = _text.runes.toList();
    final summary = _summary();

    return Scaffold(
      appBar: AppBar(
        title: const Text('Unicode Inspector'),
        actions: [CopyButton(text: summary, label: 'Copy')],
      ),
      body: Column(
        children: [
          Expanded(
            flex: 2,
            child: SplitPane(
              left: Padding(
                padding: const EdgeInsets.all(AppTokens.spacingMd),
                child: ThemedCodeEditor(
                  initialValue: _text,
                  onChanged: (v) => setState(() => _text = v),
                  hint: 'Type or paste text to inspect…',
                  minLines: 6,
                  maxLines: 30,
                ),
              ),
              right: Container(
                padding: const EdgeInsets.all(AppTokens.spacingMd),
                child: runes.isEmpty
                    ? Center(
                        child: Text(
                          'Rune breakdown will appear here.',
                          style: theme.textTheme.bodyMedium?.copyWith(
                            color: theme.colorScheme.outline,
                          ),
                        ),
                      )
                    : ListView.separated(
                        itemCount: runes.length,
                        separatorBuilder: (_, _) => const Divider(height: 1),
                        itemBuilder: (context, index) {
                          final cp = runes[index];
                          final char = String.fromCharCode(cp);
                          final utf8Bytes = utf8.encode(char);
                          final utf16 = char.codeUnits
                              .map(
                                (u) =>
                                    'U+${u.toRadixString(16).toUpperCase().padLeft(4, '0')}',
                              )
                              .join(' ');
                          return Padding(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 10,
                            ),
                            child: Row(
                              crossAxisAlignment: CrossAxisAlignment.center,
                              children: [
                                Container(
                                  width: 56,
                                  height: 56,
                                  alignment: Alignment.center,
                                  decoration: BoxDecoration(
                                    color: theme.colorScheme.primary.withValues(
                                      alpha: 0.12,
                                    ),
                                    borderRadius: BorderRadius.circular(
                                      AppTokens.radiusSm,
                                    ),
                                  ),
                                  child: SelectableText(
                                    char,
                                    style: const TextStyle(
                                      fontSize: 26,
                                      fontFamily: 'monospace',
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Row(
                                        children: [
                                          _cell(
                                            _codePoint(cp),
                                            AppColors.cyan,
                                            theme,
                                          ),
                                          const SizedBox(width: 12),
                                          _cell(
                                            'UTF-16: $utf16',
                                            AppColors.amber,
                                            theme,
                                          ),
                                        ],
                                      ),
                                      const SizedBox(height: 4),
                                      _cell(
                                        'UTF-8: ${_hexBytes(utf8Bytes)}',
                                        AppColors.blue,
                                        theme,
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                          );
                        },
                      ),
              ),
            ),
          ),
          ToolStatusBar(
            info: ['${runes.length} runes', '${_text.length} chars'],
          ),
        ],
      ),
    );
  }

  Widget _cell(String text, Color color, ThemeData theme) {
    return SelectableText(
      text,
      style: theme.textTheme.bodySmall?.copyWith(
        fontFamily: 'monospace',
        color: color,
      ),
    );
  }
}
