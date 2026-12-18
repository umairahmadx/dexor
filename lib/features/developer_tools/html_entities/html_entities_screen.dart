import 'package:flutter/material.dart';

import '../../../core/widgets/shared_widgets.dart';

class HtmlEntitiesScreen extends StatefulWidget {
  const HtmlEntitiesScreen({super.key});

  @override
  State<HtmlEntitiesScreen> createState() => _HtmlEntitiesScreenState();
}

class _HtmlEntitiesScreenState extends State<HtmlEntitiesScreen> {
  String _input = '';
  String _output = '';
  bool _isEscaping = true;
  bool _escapeNonAscii = false;

  static const Map<String, String> _namedToChar = {
    'amp': '&',
    'lt': '<',
    'gt': '>',
    'quot': '"',
    'apos': "'",
    'nbsp': '\u00A0',
    'copy': '©',
    'reg': '®',
    'trade': '™',
    'hellip': '…',
    'mdash': '—',
    'ndash': '–',
    'lsquo': '‘',
    'rsquo': '’',
    'ldquo': '“',
    'rdquo': '”',
    'laquo': '«',
    'raquo': '»',
    'bull': '•',
    'middot': '·',
    'deg': '°',
    'plusmn': '±',
    'times': '×',
    'divide': '÷',
    'euro': '€',
    'pound': '£',
    'yen': '¥',
    'cent': '¢',
    'sect': '§',
    'para': '¶',
    'larr': '←',
    'rarr': '→',
    'uarr': '↑',
    'darr': '↓',
    'hearts': '♥',
    'check': '✓',
  };

  String _escape(String input) {
    final buffer = StringBuffer();
    for (final rune in input.runes) {
      if (rune == 0x26) {
        buffer.write('&amp;');
      } else if (rune == 0x3C) {
        buffer.write('&lt;');
      } else if (rune == 0x3E) {
        buffer.write('&gt;');
      } else if (rune == 0x22) {
        buffer.write('&quot;');
      } else if (rune == 0x27) {
        buffer.write('&#39;');
      } else if (_escapeNonAscii && rune > 127) {
        buffer.write('&#x${rune.toRadixString(16).toUpperCase()};');
      } else {
        buffer.writeCharCode(rune);
      }
    }
    return buffer.toString();
  }

  String _unescape(String input) {
    return input.replaceAllMapped(
      RegExp(r'&(#x[0-9a-fA-F]+|#\d+|[a-zA-Z][a-zA-Z0-9]+);'),
      (match) {
        final body = match.group(1)!;
        if (body.startsWith('#x') || body.startsWith('#X')) {
          final code = int.tryParse(body.substring(2), radix: 16);
          return code == null || code < 0 || code > 0x10FFFF
              ? match.group(0)!
              : String.fromCharCode(code);
        }
        if (body.startsWith('#')) {
          final code = int.tryParse(body.substring(1));
          return code == null || code < 0 || code > 0x10FFFF
              ? match.group(0)!
              : String.fromCharCode(code);
        }
        return _namedToChar[body] ??
            _namedToChar[body.toLowerCase()] ??
            match.group(0)!;
      },
    );
  }

  void _transform() {
    setState(() {
      _output = _isEscaping ? _escape(_input) : _unescape(_input);
    });
  }

  void _toggleMode() {
    setState(() {
      _isEscaping = !_isEscaping;
      if (_output.isNotEmpty) {
        final previousInput = _input;
        _input = _output;
        _output = previousInput;
      }
    });
    _transform();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(
        title: const Text('HTML Entities'),
        actions: [
          IconButton(
            tooltip: _isEscaping ? 'Switch to unescape' : 'Switch to escape',
            icon: const Icon(Icons.swap_horiz),
            onPressed: _toggleMode,
          ),
          CopyButton(text: _output, label: 'Copy'),
        ],
      ),
      body: Column(
        children: [
          if (_isEscaping)
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
              child: Row(
                children: [
                  const Expanded(
                    child: Text('Encode non-ASCII as numeric entities'),
                  ),
                  Switch.adaptive(
                    value: _escapeNonAscii,
                    onChanged: (value) {
                      setState(() => _escapeNonAscii = value);
                      _transform();
                    },
                  ),
                ],
              ),
            ),
          Expanded(
            child: SplitPane(
              left: Column(
                children: [
                  Padding(
                    padding: const EdgeInsets.all(12),
                    child: Align(
                      alignment: Alignment.centerLeft,
                      child: Text(
                        _isEscaping ? 'Raw text / HTML' : 'Escaped HTML',
                        style: theme.textTheme.titleSmall?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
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
                          _transform();
                        },
                        hint: _isEscaping ? 'Raw HTML...' : 'HTML Entities...',
                        minLines: 5,
                      ),
                    ),
                  ),
                ],
              ),
              right: Column(
                children: [
                  Padding(
                    padding: const EdgeInsets.all(12),
                    child: Align(
                      alignment: Alignment.centerLeft,
                      child: Text(
                        _isEscaping ? 'Escaped HTML' : 'Raw text / HTML',
                        style: theme.textTheme.titleSmall?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ),
                  Expanded(
                    child: Padding(
                      padding: const EdgeInsets.all(12),
                      child: ThemedCodeEditor(
                        initialValue: _output,
                        onChanged: (_) {},
                        readOnly: true,
                        hint: _isEscaping ? 'Entities' : 'Raw HTML',
                        minLines: 5,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          ToolStatusBar(info: ['${_input.length} → ${_output.length} chars']),
        ],
      ),
    );
  }
}
