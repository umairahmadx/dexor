import 'dart:convert' show utf8;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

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

  static bool _isRegionalIndicator(int rune) =>
      rune >= 0x1F1E6 && rune <= 0x1F1FF;

  static bool _isExtend(int rune) {
    return (rune >= 0x0300 && rune <= 0x036F) ||
        (rune >= 0x1AB0 && rune <= 0x1AFF) ||
        (rune >= 0x1DC0 && rune <= 0x1DFF) ||
        (rune >= 0x20D0 && rune <= 0x20FF) ||
        (rune >= 0xFE20 && rune <= 0xFE2F) ||
        (rune >= 0xFE00 && rune <= 0xFE0F) ||
        (rune >= 0x1F3FB && rune <= 0x1F3FF) ||
        (rune >= 0xE0020 && rune <= 0xE007F) ||
        rune == 0x200D ||
        rune == 0x20E3;
  }

  static List<List<int>> _graphemes(String text) {
    final runes = text.runes.toList();
    final clusters = <List<int>>[];
    var i = 0;
    while (i < runes.length) {
      final cluster = <int>[runes[i]];
      i++;
      if (_isRegionalIndicator(cluster.first) &&
          i < runes.length &&
          _isRegionalIndicator(runes[i])) {
        cluster.add(runes[i]);
        i++;
      }
      while (i < runes.length) {
        final rune = runes[i];
        if (_isExtend(rune) || cluster.last == 0x200D) {
          cluster.add(rune);
          i++;
        } else {
          break;
        }
      }
      clusters.add(cluster);
    }
    return clusters;
  }

  static String _displayCluster(List<int> cluster) {
    final buffer = StringBuffer();
    for (final rune in cluster) {
      if (rune == 0x0A) {
        buffer.write(r'\n');
      } else if (rune == 0x0D) {
        buffer.write(r'\r');
      } else if (rune == 0x09) {
        buffer.write(r'\t');
      } else if (rune == 0x20) {
        buffer.write('␠');
      } else if (rune < 0x20 || (rune >= 0x7F && rune < 0xA0)) {
        buffer.write(_codePoint(rune));
      } else {
        buffer.writeCharCode(rune);
      }
    }
    return buffer.toString();
  }

  String _summary(List<List<int>> clusters) {
    final buffer = StringBuffer();
    for (final cluster in clusters) {
      final text = String.fromCharCodes(cluster);
      final utf8Bytes = utf8.encode(text);
      final utf16 = text.codeUnits
          .map((u) => u.toRadixString(16).toUpperCase().padLeft(4, '0'))
          .join(' ');
      final points = cluster.map(_codePoint).join(' ');
      buffer.writeln(
        '$points\t"${_displayCluster(cluster)}"\t'
        'utf8: ${_hexBytes(utf8Bytes)}\tutf16: $utf16',
      );
    }
    return buffer.toString();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final clusters = _graphemes(_text);
    final summary = _summary(clusters);
    final codePointCount = _text.runes.length;
    final utf8Length = utf8.encode(_text).length;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Unicode Inspector'),
        actions: [
          if (_text.isNotEmpty) CopyButton(text: summary, label: 'Copy'),
          IconButton(
            tooltip: 'Clear',
            onPressed: _text.isEmpty ? null : () => setState(() => _text = ''),
            icon: const Icon(Icons.clear_all),
          ),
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
                  initialValue: _text,
                  onChanged: (v) => setState(() => _text = v),
                  hint: 'Type or paste text to inspect…',
                  minLines: 6,
                  maxLines: 30,
                ),
              ),
              right: Container(
                padding: const EdgeInsets.all(AppTokens.spacingMd),
                child: clusters.isEmpty
                    ? Center(
                        child: Text(
                          'Grapheme breakdown will appear here.',
                          style: theme.textTheme.bodyMedium?.copyWith(
                            color: theme.colorScheme.outline,
                          ),
                        ),
                      )
                    : ListView.separated(
                        itemCount: clusters.length,
                        separatorBuilder: (_, _) => const Divider(height: 1),
                        itemBuilder: (context, index) {
                          final cluster = clusters[index];
                          final text = String.fromCharCodes(cluster);
                          final utf8Bytes = utf8.encode(text);
                          final utf16 = text.codeUnits
                              .map(
                                (u) =>
                                    'U+${u.toRadixString(16).toUpperCase().padLeft(4, '0')}',
                              )
                              .join(' ');
                          final display = _displayCluster(cluster);
                          final points = cluster.map(_codePoint).join(' ');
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
                                  child: Text(
                                    display,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(
                                      fontSize: 22,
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
                                      Wrap(
                                        spacing: 12,
                                        runSpacing: 4,
                                        children: [
                                          _cell(points, AppColors.cyan, theme),
                                          _cell(
                                            'UTF-16: $utf16',
                                            AppColors.amber,
                                            theme,
                                          ),
                                        ],
                                      ),
                                      const SizedBox(height: 4),
                                      _cell(
                                        'UTF-8 (${utf8Bytes.length} bytes): ${_hexBytes(utf8Bytes)}',
                                        AppColors.blue,
                                        theme,
                                      ),
                                      if (cluster.length > 1)
                                        Text(
                                          'Grapheme with ${cluster.length} code points',
                                          style: theme.textTheme.labelSmall,
                                        ),
                                    ],
                                  ),
                                ),
                                IconButton(
                                  tooltip: 'Copy code points',
                                  icon: const Icon(Icons.copy, size: 18),
                                  onPressed: () {
                                    Clipboard.setData(
                                      ClipboardData(text: points),
                                    );
                                    ScaffoldMessenger.of(context).showSnackBar(
                                      SnackBar(
                                        content: Text('$points copied!'),
                                      ),
                                    );
                                  },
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
            info: [
              '${clusters.length} graphemes',
              '$codePointCount code points',
              '${_text.length} UTF-16 units',
              '$utf8Length UTF-8 bytes',
            ],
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
