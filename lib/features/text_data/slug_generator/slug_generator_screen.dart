import 'package:flutter/material.dart';

import '../../../core/widgets/shared_widgets.dart';

final Map<int, String> _transliterations = () {
  const groups = <String, String>{
    'A': 'ÀÁÂÃÄÅĀĂĄ',
    'a': 'àáâãäåāăą',
    'C': 'ĆĈĊČ',
    'c': 'ćĉċč',
    'D': 'ĎĐ',
    'd': 'ďđ',
    'E': 'ÈÉÊËĒĔĖĘĚ',
    'e': 'èéêëēĕėęě',
    'G': 'ĜĞĠĢ',
    'g': 'ĝğġģ',
    'H': 'ĤĦ',
    'h': 'ĥħ',
    'I': 'ÌÍÎÏĨĪĬĮİ',
    'i': 'ìíîïĩīĭįı',
    'J': 'Ĵ',
    'j': 'ĵ',
    'K': 'Ķ',
    'k': 'ķ',
    'L': 'ĹĻĽĿŁ',
    'l': 'ĺļľŀł',
    'N': 'ÑŃŅŇŊ',
    'n': 'ñńņňŉŋ',
    'O': 'ÒÓÔÕÖØŌŎŐ',
    'o': 'òóôõöøōŏő',
    'R': 'ŔŖŘ',
    'r': 'ŕŗř',
    'S': 'ŚŜŞŠ',
    's': 'śŝşš',
    'T': 'ŢŤŦ',
    't': 'ţťŧ',
    'U': 'ÙÚÛÜŨŪŬŮŰŲ',
    'u': 'ùúûüũūŭůűų',
    'W': 'Ŵ',
    'w': 'ŵ',
    'Y': 'ÝŸŶ',
    'y': 'ýÿŷ',
    'Z': 'ŹŻŽ',
    'z': 'źżž',
  };
  const special = <int, String>{
    0x00DF: 'ss', // ß
    0x1E9E: 'SS', // ẞ
    0x00C6: 'AE',
    0x00E6: 'ae',
    0x0152: 'OE',
    0x0153: 'oe',
    0x00D0: 'D',
    0x00F0: 'd',
    0x00DE: 'TH',
    0x00FE: 'th',
    0x0132: 'IJ',
    0x0133: 'ij',
    0x0138: 'k',
    0x017F: 's',
  };
  final map = <int, String>{...special};
  for (final group in groups.entries) {
    for (final rune in group.value.runes) {
      map[rune] = group.key;
    }
  }
  return map;
}();

String _transliterate(String input) {
  final buffer = StringBuffer();
  for (final rune in input.runes) {
    buffer.write(_transliterations[rune] ?? String.fromCharCode(rune));
  }
  return buffer.toString();
}

final _asciiSlugSeparator = RegExp(r'[^A-Za-z0-9]+');
final _unicodeSlugSeparator = RegExp(r'[^\p{L}\p{N}\p{M}]+', unicode: true);
final _invalidSeparator = RegExp(r'[\s\p{L}\p{N}]', unicode: true);

/// Converts text to a clean URL-friendly slug.
String slugify(
  String input, {
  String separator = '-',
  bool lowercase = true,
  bool asciiOnly = true,
  int maxLength = 0,
}) {
  if (_invalidSeparator.hasMatch(separator)) {
    throw ArgumentError(
      'Separator cannot contain letters, numbers, or spaces.',
    );
  }
  if (maxLength < 0) {
    throw ArgumentError('Max length cannot be negative.');
  }
  var working = asciiOnly ? _transliterate(input) : input;
  if (lowercase) working = working.toLowerCase();
  final pattern = asciiOnly ? _asciiSlugSeparator : _unicodeSlugSeparator;
  var slug = working.replaceAll(pattern, separator);
  if (separator.isNotEmpty) {
    while (slug.startsWith(separator)) {
      slug = slug.substring(separator.length);
    }
    while (slug.endsWith(separator)) {
      slug = slug.substring(0, slug.length - separator.length);
    }
  }
  if (maxLength > 0 && slug.runes.length > maxLength) {
    slug = String.fromCharCodes(slug.runes.take(maxLength));
    if (separator.isNotEmpty) {
      while (slug.endsWith(separator)) {
        slug = slug.substring(0, slug.length - separator.length);
      }
    }
  }
  return slug;
}

class SlugGeneratorScreen extends StatefulWidget {
  const SlugGeneratorScreen({super.key});

  @override
  State<SlugGeneratorScreen> createState() => _SlugGeneratorScreenState();
}

class _SlugGeneratorScreenState extends State<SlugGeneratorScreen> {
  final _maxLengthController = TextEditingController();
  String _input = '';
  String _output = '';
  String _separator = '-';
  bool _lowercase = true;
  bool _asciiOnly = true;

  @override
  void dispose() {
    _maxLengthController.dispose();
    super.dispose();
  }

  void _generate() {
    try {
      final maxLength = int.tryParse(_maxLengthController.text.trim()) ?? 0;
      final output = slugify(
        _input,
        separator: _separator,
        lowercase: _lowercase,
        asciiOnly: _asciiOnly,
        maxLength: maxLength < 0 ? 0 : maxLength,
      );
      setState(() => _output = output);
    } on ArgumentError {
      setState(() => _output = '');
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(
        title: const Text('Slug Generator'),
        actions: [
          if (_output.isNotEmpty) CopyButton(text: _output, label: 'Copy slug'),
        ],
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(12, 12, 12, 0),
            child: Wrap(
              spacing: 12,
              runSpacing: 8,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                SizedBox(
                  width: 170,
                  child: DropdownButtonFormField<String>(
                    initialValue: _separator,
                    isExpanded: true,
                    decoration: const InputDecoration(
                      labelText: 'Separator',
                      border: OutlineInputBorder(),
                      isDense: true,
                    ),
                    items: const [
                      DropdownMenuItem(value: '-', child: Text('Hyphen (-)')),
                      DropdownMenuItem(
                        value: '_',
                        child: Text('Underscore (_)'),
                      ),
                      DropdownMenuItem(value: '.', child: Text('Dot (.)')),
                      DropdownMenuItem(value: '', child: Text('None')),
                    ],
                    onChanged: (value) {
                      setState(() => _separator = value ?? '-');
                      _generate();
                    },
                  ),
                ),
                SizedBox(
                  width: 130,
                  child: TextField(
                    controller: _maxLengthController,
                    keyboardType: TextInputType.number,
                    onChanged: (_) => _generate(),
                    decoration: const InputDecoration(
                      labelText: 'Max length',
                      helperText: '0 = unlimited',
                      border: OutlineInputBorder(),
                      isDense: true,
                    ),
                  ),
                ),
                FilterChip(
                  label: const Text('Lowercase'),
                  selected: _lowercase,
                  onSelected: (value) {
                    setState(() => _lowercase = value);
                    _generate();
                  },
                ),
                FilterChip(
                  label: const Text('ASCII only'),
                  selected: _asciiOnly,
                  onSelected: (value) {
                    setState(() => _asciiOnly = value);
                    _generate();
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
                        'Text input',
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
                          _input = value;
                          _generate();
                        },
                        hint: 'Hello World! Café & Tea',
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
                        'Slug output',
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
                        hint: 'hello-world-cafe-tea',
                        minLines: 5,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          ToolStatusBar(
            info: [
              '${_output.length} slug chars',
              '${_input.trim().isEmpty ? 0 : _input.trim().split(RegExp(r'\s+')).length} words',
              _asciiOnly ? 'ASCII' : 'Unicode',
            ],
          ),
        ],
      ),
    );
  }
}
