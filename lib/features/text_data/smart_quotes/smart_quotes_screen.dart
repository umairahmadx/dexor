import 'package:flutter/material.dart';

import '../../../core/widgets/shared_widgets.dart';

bool _isSmartQuoteWordChar(String? value) =>
    value != null && RegExp(r'[A-Za-z0-9]').hasMatch(value);

bool _isSmartQuoteWhitespace(String? value) =>
    value == null || RegExp(r'\s').hasMatch(value);

bool _isSmartQuoteDigit(String? value) =>
    value != null && RegExp(r'[0-9]').hasMatch(value);

bool _isSmartQuoteOpeningContext(String? previous) {
  if (previous == null) return true;
  if (_isSmartQuoteWhitespace(previous)) return true;
  return '([{—–-'.contains(previous);
}

String _replaceSmartQuotes(String input) {
  final chars = input.runes.map(String.fromCharCode).toList(growable: false);
  final output = StringBuffer();
  for (var index = 0; index < chars.length; index++) {
    final char = chars[index];
    final previous = index > 0 ? chars[index - 1] : null;
    final next = index + 1 < chars.length ? chars[index + 1] : null;
    if (char == '"') {
      final opening =
          _isSmartQuoteOpeningContext(previous) &&
          next != null &&
          !_isSmartQuoteWhitespace(next);
      output.write(opening ? '“' : '”');
    } else if (char == "'") {
      if (_isSmartQuoteWordChar(previous)) {
        output.write('’');
      } else if (_isSmartQuoteOpeningContext(previous) &&
          next != null &&
          !_isSmartQuoteWhitespace(next) &&
          !_isSmartQuoteDigit(next)) {
        output.write('‘');
      } else if (_isSmartQuoteOpeningContext(previous) &&
          _isSmartQuoteDigit(next)) {
        output.write('’');
      } else {
        output.write('’');
      }
    } else {
      output.write(char);
    }
  }
  return output.toString();
}

/// Converts straight quotes, dashes, and ellipses into typographic punctuation.
String smartenTypography(
  String input, {
  bool smartQuotes = true,
  bool smartDashes = true,
  bool ellipsis = true,
}) {
  var result = input;
  if (ellipsis) {
    result = result.replaceAll('...', '…');
  }
  if (smartDashes) {
    result = result.replaceAll('---', '—').replaceAll('--', '–');
  }
  if (smartQuotes) {
    result = _replaceSmartQuotes(result);
  }
  return result;
}

/// Converts typographic quotes, dashes, and ellipses back to ASCII.
String straightenTypography(String input) {
  return input
      .replaceAll('‘', "'")
      .replaceAll('’', "'")
      .replaceAll('‚', "'")
      .replaceAll('‛', "'")
      .replaceAll('“', '"')
      .replaceAll('”', '"')
      .replaceAll('„', '"')
      .replaceAll('‟', '"')
      .replaceAll('—', '---')
      .replaceAll('–', '--')
      .replaceAll('…', '...');
}

class SmartQuotesScreen extends StatefulWidget {
  const SmartQuotesScreen({super.key});

  @override
  State<SmartQuotesScreen> createState() => _SmartQuotesScreenState();
}

class _SmartQuotesScreenState extends State<SmartQuotesScreen> {
  final _inputController = TextEditingController(
    text: '"Hello," she said -- it\'s a fine day... isn\'t it?',
  );
  String _mode = 'smart';
  bool _smartQuotes = true;
  bool _smartDashes = true;
  bool _ellipsis = true;

  @override
  void dispose() {
    _inputController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final input = _inputController.text;
    final output = _mode == 'smart'
        ? smartenTypography(
            input,
            smartQuotes: _smartQuotes,
            smartDashes: _smartDashes,
            ellipsis: _ellipsis,
          )
        : straightenTypography(input);
    return Scaffold(
      appBar: AppBar(title: const Text('Smart Quotes Converter')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text(
            'Convert straight quotes, apostrophes, dashes, and ellipses into '
            'curly typographic punctuation, or convert them back to ASCII.',
            style: theme.textTheme.bodyMedium,
          ),
          const SizedBox(height: 16),
          TextField(
            controller: _inputController,
            minLines: 5,
            maxLines: 10,
            onChanged: (_) => setState(() {}),
            decoration: const InputDecoration(
              labelText: 'Text input',
              hintText: 'Paste or type text to convert…',
              alignLabelWithHint: true,
              border: OutlineInputBorder(),
            ),
          ),
          const SizedBox(height: 16),
          Text('Mode', style: theme.textTheme.labelLarge),
          const SizedBox(height: 8),
          SegmentedButton<String>(
            segments: const [
              ButtonSegment(
                value: 'smart',
                label: Text('Smart punctuation'),
                icon: Icon(Icons.auto_awesome),
              ),
              ButtonSegment(
                value: 'straight',
                label: Text('Straight'),
                icon: Icon(Icons.text_fields),
              ),
            ],
            selected: {_mode},
            onSelectionChanged: (selection) =>
                setState(() => _mode = selection.first),
          ),
          if (_mode == 'smart') ...[
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: const Text('Smart quotes'),
              subtitle: const Text('Curly double and single quotes.'),
              value: _smartQuotes,
              onChanged: (value) => setState(() => _smartQuotes = value),
            ),
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: const Text('Smart dashes'),
              subtitle: const Text('-- becomes – and --- becomes —.'),
              value: _smartDashes,
              onChanged: (value) => setState(() => _smartDashes = value),
            ),
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: const Text('Ellipsis'),
              subtitle: const Text('Three dots become a single … character.'),
              value: _ellipsis,
              onChanged: (value) => setState(() => _ellipsis = value),
            ),
          ],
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
                          'Converted text',
                          style: theme.textTheme.titleSmall?.copyWith(
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                      CopyButton(text: output),
                    ],
                  ),
                  const SizedBox(height: 8),
                  ThemedCodeEditor(
                    initialValue: output,
                    onChanged: (_) {},
                    readOnly: true,
                    minLines: 5,
                    maxLines: 12,
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),
          ToolStatusBar(
            info: [
              _mode == 'smart' ? 'Smart punctuation' : 'Straight ASCII',
              '${input.runes.length} character(s)',
            ],
          ),
        ],
      ),
    );
  }
}
