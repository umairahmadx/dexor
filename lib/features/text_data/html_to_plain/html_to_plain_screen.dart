import 'package:flutter/material.dart';

import '../../../core/widgets/shared_widgets.dart';

const _namedEntities = <String, String>{
  'amp': '&',
  'lt': '<',
  'gt': '>',
  'quot': '"',
  'apos': "'",
  'nbsp': ' ',
  'ndash': '–',
  'mdash': '—',
  'hellip': '…',
  'copy': '©',
  'reg': '®',
  'trade': '™',
  'bull': '•',
  'middot': '·',
  'laquo': '«',
  'raquo': '»',
  'lsquo': '‘',
  'rsquo': '’',
  'ldquo': '“',
  'rdquo': '”',
  'times': '×',
  'divide': '÷',
  'plusmn': '±',
  'deg': '°',
  'euro': '€',
  'pound': '£',
  'yen': '¥',
  'cent': '¢',
  'sect': '§',
  'para': '¶',
};

/// Decodes named and numeric HTML character references.
String decodeHtmlEntities(String input) {
  return input.replaceAllMapped(
    RegExp(r'&(#x[0-9a-fA-F]+|#[0-9]+|[a-zA-Z][a-zA-Z0-9]+);'),
    (match) {
      final token = match.group(1)!;
      if (token.startsWith('#')) {
        final hex = token.startsWith('#x') || token.startsWith('#X');
        final digits = hex ? token.substring(2) : token.substring(1);
        final codePoint = int.tryParse(digits, radix: hex ? 16 : 10);
        if (codePoint == null ||
            codePoint < 0 ||
            codePoint > 0x10FFFF ||
            (codePoint >= 0xD800 && codePoint <= 0xDFFF)) {
          return match.group(0)!;
        }
        return String.fromCharCode(codePoint);
      }
      return _namedEntities[token] ??
          _namedEntities[token.toLowerCase()] ??
          match.group(0)!;
    },
  );
}

String _decodeAttribute(String value) => decodeHtmlEntities(value).trim();

/// Converts HTML markup into clean readable plain text.
String htmlToPlainText(String html, {bool includeLinkUrls = false}) {
  if (html.length > 1000000) {
    throw ArgumentError('HTML input must be at most 1000000 characters.');
  }
  if (html.trim().isEmpty) return '';
  var text = html
      .replaceAll('\r\n', '\n')
      .replaceAll('\r', '\n')
      .replaceAll(RegExp(r'<!--.*?-->', dotAll: true), ' ')
      .replaceAll(
        RegExp(
          r'<(script|style|noscript|template)\b[^>]*>.*?</\1\s*>',
          caseSensitive: false,
          dotAll: true,
        ),
        ' ',
      )
      .replaceAllMapped(
        RegExp(
          r'''<a\b[^>]*?href\s*=\s*(?:"([^"]*)"|'([^']*)'|([^\s>]+))[^>]*>(.*?)</a\s*>''',
          caseSensitive: false,
          dotAll: true,
        ),
        (match) {
          final inner = (match.group(4) ?? '')
              .replaceAll(RegExp(r'<[^>]*>'), ' ')
              .replaceAll(RegExp(r'\s+'), ' ')
              .trim();
          if (!includeLinkUrls) return inner;
          final href = _decodeAttribute(
            match.group(1) ?? match.group(2) ?? match.group(3) ?? '',
          );
          if (href.isEmpty) return inner;
          if (inner.isEmpty) return href;
          return '$inner ($href)';
        },
      )
      .replaceAllMapped(
        RegExp(
          r'''<img\b[^>]*?alt\s*=\s*(?:"([^"]*)"|'([^']*)'|([^\s>]+))[^>]*>''',
          caseSensitive: false,
        ),
        (match) {
          final alt = _decodeAttribute(
            match.group(1) ?? match.group(2) ?? match.group(3) ?? '',
          );
          return alt.isEmpty ? ' ' : '[$alt]';
        },
      )
      .replaceAll(RegExp(r'<br\s*/?>', caseSensitive: false), '\n')
      .replaceAll(RegExp(r'<hr\s*/?>', caseSensitive: false), '\n\n')
      .replaceAll(RegExp(r'<li\b[^>]*>', caseSensitive: false), '- ')
      .replaceAll(RegExp(r'<(td|th)\b[^>]*>', caseSensitive: false), ' ')
      .replaceAll(
        RegExp(
          r'</(p|div|h[1-6]|blockquote|pre|section|article|header|footer|ul|ol|table)\s*>',
          caseSensitive: false,
        ),
        '\n\n',
      )
      .replaceAll(RegExp(r'</(li|tr)\s*>', caseSensitive: false), '\n')
      .replaceAll(
        RegExp(
          r'<(p|div|h[1-6]|blockquote|pre|section|article|header|footer|ul|ol|table)\b[^>]*>',
          caseSensitive: false,
        ),
        '\n\n',
      )
      .replaceAll(RegExp(r'<[^>]*>'), '');
  text = decodeHtmlEntities(text).replaceAll('\u00A0', ' ');
  final lines = <String>[];
  for (final rawLine in text.split('\n')) {
    final line = rawLine.replaceAll(RegExp(r'[ \t]+'), ' ').trim();
    lines.add(line);
  }
  var normalized = lines.join('\n');
  normalized = normalized.replaceAll(RegExp(r'\n{3,}'), '\n\n');
  return normalized.trim();
}

class HtmlToPlainTextScreen extends StatefulWidget {
  const HtmlToPlainTextScreen({super.key});

  @override
  State<HtmlToPlainTextScreen> createState() => _HtmlToPlainTextScreenState();
}

class _HtmlToPlainTextScreenState extends State<HtmlToPlainTextScreen> {
  final _controller = TextEditingController(
    text:
        '<h1>Dexor Notes</h1>\n'
        '<p>Hello <b>world</b> &amp; welcome to the <a href="https://example.com/docs">docs</a>.</p>\n'
        '<ul><li>Fast</li><li>Offline</li></ul>',
  );
  bool _includeLinks = false;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    var output = '';
    var error = '';
    try {
      output = htmlToPlainText(
        _controller.text,
        includeLinkUrls: _includeLinks,
      );
    } on FormatException catch (caught) {
      error = caught.message;
    } on ArgumentError catch (caught) {
      error = '${caught.message}';
    }
    return Scaffold(
      appBar: AppBar(title: const Text('HTML to Plain Text')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text(
            'Strip HTML tags, scripts, styles, comments, and decode entities '
            'into clean plain text with preserved paragraph and list structure.',
            style: theme.textTheme.bodyMedium,
          ),
          const SizedBox(height: 16),
          TextField(
            controller: _controller,
            minLines: 8,
            maxLines: 16,
            onChanged: (_) => setState(() {}),
            style: const TextStyle(fontFamily: 'monospace', fontSize: 12),
            decoration: const InputDecoration(
              labelText: 'HTML input',
              alignLabelWithHint: true,
              border: OutlineInputBorder(),
            ),
          ),
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            title: const Text('Include link URLs'),
            value: _includeLinks,
            onChanged: (value) => setState(() => _includeLinks = value),
          ),
          if (error.isNotEmpty) ...[
            const SizedBox(height: 8),
            Text(
              error,
              style: theme.textTheme.bodySmall?.copyWith(
                color: theme.colorScheme.error,
              ),
            ),
          ],
          const SizedBox(height: 8),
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
                          'Plain text',
                          style: theme.textTheme.titleSmall?.copyWith(
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                      CopyButton(text: output),
                    ],
                  ),
                  const SizedBox(height: 8),
                  SelectableText(output, style: theme.textTheme.bodyMedium),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
