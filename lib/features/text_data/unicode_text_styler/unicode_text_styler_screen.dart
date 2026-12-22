import 'package:flutter/material.dart';

import '../../../core/widgets/shared_widgets.dart';

const unicodeTextStyles = <String>[
  'bold',
  'italic',
  'boldItalic',
  'monospace',
  'script',
  'boldScript',
  'fraktur',
  'doubleStruck',
  'circled',
  'fullwidth',
  'smallCaps',
];

const unicodeTextStyleLabels = <String, String>{
  'bold': 'Bold',
  'italic': 'Italic',
  'boldItalic': 'Bold italic',
  'monospace': 'Monospace',
  'script': 'Script',
  'boldScript': 'Bold script',
  'fraktur': 'Fraktur',
  'doubleStruck': 'Double-struck',
  'circled': 'Circled',
  'fullwidth': 'Fullwidth',
  'smallCaps': 'Small caps',
};

const _scriptUpperExceptions = <int, int>{
  66: 0x212C, // B
  69: 0x2130, // E
  70: 0x2131, // F
  72: 0x210B, // H
  73: 0x2110, // I
  76: 0x2112, // L
  77: 0x2133, // M
  82: 0x211B, // R
};

const _scriptLowerExceptions = <int, int>{
  101: 0x212F, // e
  103: 0x210A, // g
  111: 0x2134, // o
};

const _frakturUpperExceptions = <int, int>{
  67: 0x212D, // C
  72: 0x210C, // H
  73: 0x2111, // I
  82: 0x211C, // R
  90: 0x2128, // Z
};

const _doubleStruckUpperExceptions = <int, int>{
  67: 0x2102, // C
  72: 0x210D, // H
  78: 0x2115, // N
  80: 0x2119, // P
  81: 0x211A, // Q
  82: 0x211D, // R
  90: 0x2124, // Z
};

const _smallCapsLower = <int, int>{
  97: 0x1D00, // a
  98: 0x0299, // b
  99: 0x1D04, // c
  100: 0x1D05, // d
  101: 0x1D07, // e
  102: 0xA730, // f
  103: 0x0262, // g
  104: 0x029C, // h
  105: 0x026A, // i
  106: 0x1D0A, // j
  107: 0x1D0B, // k
  108: 0x029F, // l
  109: 0x1D0D, // m
  110: 0x0274, // n
  111: 0x1D0F, // o
  112: 0x1D18, // p
  113: 0x01EB, // q
  114: 0x0280, // r
  115: 0xA731, // s
  116: 0x1D1B, // t
  117: 0x1D1C, // u
  118: 0x1D20, // v
  119: 0x1D21, // w
  120: 120, // x
  121: 0x028F, // y
  122: 0x1D22, // z
};

int _mapUnicodeRune(int rune, String style) {
  if (rune > 0x7E) return rune;
  if (style == 'smallCaps') {
    if (rune >= 65 && rune <= 90) return _smallCapsLower[rune + 32] ?? rune;
    if (rune >= 97 && rune <= 122) return _smallCapsLower[rune] ?? rune;
    return rune;
  }
  if (rune >= 65 && rune <= 90) {
    final index = rune - 65;
    switch (style) {
      case 'bold':
        return 0x1D400 + index;
      case 'italic':
        return 0x1D434 + index;
      case 'boldItalic':
        return 0x1D468 + index;
      case 'monospace':
        return 0x1D670 + index;
      case 'script':
        return _scriptUpperExceptions[rune] ?? 0x1D49C + index;
      case 'boldScript':
        return 0x1D4D0 + index;
      case 'fraktur':
        return _frakturUpperExceptions[rune] ?? 0x1D504 + index;
      case 'doubleStruck':
        return _doubleStruckUpperExceptions[rune] ?? 0x1D538 + index;
      case 'circled':
        return 0x24B6 + index;
      case 'fullwidth':
        return 0xFF21 + index;
    }
  }
  if (rune >= 97 && rune <= 122) {
    final index = rune - 97;
    switch (style) {
      case 'bold':
        return 0x1D41A + index;
      case 'italic':
        return rune == 104 ? 0x210E : 0x1D44E + index;
      case 'boldItalic':
        return 0x1D482 + index;
      case 'monospace':
        return 0x1D68A + index;
      case 'script':
        return _scriptLowerExceptions[rune] ?? 0x1D4B6 + index;
      case 'boldScript':
        return 0x1D4EA + index;
      case 'fraktur':
        return 0x1D51E + index;
      case 'doubleStruck':
        return 0x1D552 + index;
      case 'circled':
        return 0x24D0 + index;
      case 'fullwidth':
        return 0xFF41 + index;
    }
  }
  if (rune >= 48 && rune <= 57) {
    final digit = rune - 48;
    switch (style) {
      case 'bold':
        return 0x1D7CE + digit;
      case 'monospace':
        return 0x1D7F6 + digit;
      case 'doubleStruck':
        return 0x1D7D8 + digit;
      case 'circled':
        return digit == 0 ? 0x24EA : 0x2460 + digit - 1;
      case 'fullwidth':
        return 0xFF10 + digit;
    }
  }
  return rune;
}

/// Translates Basic Latin letters and digits into Unicode styled variants.
String stylifyText(String input, {String style = 'bold'}) {
  if (!unicodeTextStyles.contains(style)) {
    throw ArgumentError('Unknown text style "$style".');
  }
  final buffer = StringBuffer();
  for (final rune in input.runes) {
    buffer.write(String.fromCharCode(_mapUnicodeRune(rune, style)));
  }
  return buffer.toString();
}

class UnicodeTextStylerScreen extends StatefulWidget {
  const UnicodeTextStylerScreen({super.key});

  @override
  State<UnicodeTextStylerScreen> createState() =>
      _UnicodeTextStylerScreenState();
}

class _UnicodeTextStylerScreenState extends State<UnicodeTextStylerScreen> {
  final _inputController = TextEditingController(text: 'Hello World 123');
  String _style = 'bold';

  @override
  void dispose() {
    _inputController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final styled = stylifyText(_inputController.text, style: _style);
    return Scaffold(
      appBar: AppBar(title: const Text('Unicode Text Styler')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text(
            'Transform text into Unicode bold, italic, script, fraktur, '
            'circled, fullwidth, and other styled variants for bios, posts, '
            'and labels.',
            style: theme.textTheme.bodyMedium,
          ),
          const SizedBox(height: 16),
          TextField(
            controller: _inputController,
            minLines: 3,
            maxLines: 6,
            onChanged: (_) => setState(() {}),
            decoration: const InputDecoration(
              labelText: 'Text input',
              hintText: 'Type text to style…',
              alignLabelWithHint: true,
              border: OutlineInputBorder(),
            ),
          ),
          const SizedBox(height: 12),
          DropdownButtonFormField<String>(
            isExpanded: true,
            initialValue: _style,
            decoration: const InputDecoration(
              labelText: 'Style',
              border: OutlineInputBorder(),
            ),
            items: unicodeTextStyles
                .map(
                  (style) => DropdownMenuItem(
                    value: style,
                    child: Text(unicodeTextStyleLabels[style]!),
                  ),
                )
                .toList(),
            onChanged: (value) => setState(() => _style = value ?? 'bold'),
          ),
          const SizedBox(height: 16),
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
                          'Styled text',
                          style: theme.textTheme.titleSmall?.copyWith(
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                      CopyButton(text: styled),
                    ],
                  ),
                  const SizedBox(height: 8),
                  SelectableText(
                    styled.isEmpty ? '—' : styled,
                    style: theme.textTheme.titleLarge,
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),
          ToolStatusBar(
            info: [
              unicodeTextStyleLabels[_style]!,
              '${unicodeTextStyles.length} styles',
              '${_inputController.text.length} char(s)',
            ],
          ),
        ],
      ),
    );
  }
}
