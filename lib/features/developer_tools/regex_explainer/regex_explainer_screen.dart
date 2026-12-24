import 'dart:convert';

import 'package:flutter/material.dart';

import '../../../core/widgets/shared_widgets.dart';

const String _regexSpecialChars = r'\^$.[]|()*+?{}';

/// One parsed piece of a regular expression with a human explanation.
class RegexToken {
  const RegexToken({
    required this.start,
    required this.end,
    required this.source,
    required this.title,
    required this.description,
  });

  final int start;
  final int end;
  final String source;
  final String title;
  final String description;
}

/// The complete token breakdown of a regular expression.
class RegexExplanation {
  const RegexExplanation({required this.pattern, required this.tokens});

  final String pattern;
  final List<RegexToken> tokens;
}

class _RegexParser {
  _RegexParser(this.pattern);

  final String pattern;
  final List<RegexToken> tokens = [];
  int index = 0;
  int captureCount = 0;
  int depth = 0;

  void _addToken(int start, int end, String title, String description) {
    tokens.add(
      RegexToken(
        start: start,
        end: end,
        source: pattern.substring(start, end),
        title: title,
        description: description,
      ),
    );
  }

  RegexExplanation parse() {
    while (index < pattern.length) {
      final character = pattern[index];
      if (character == '\\') {
        _parseEscape();
      } else if (character == '[') {
        _parseCharacterClass();
      } else if (character == '(') {
        _parseGroupStart();
      } else if (character == ')') {
        if (depth == 0) {
          throw const FormatException('Unmatched closing parenthesis.');
        }
        depth--;
        _addToken(
          index,
          index + 1,
          'Closing parenthesis',
          'Ends the current group.',
        );
        index++;
      } else if (character == '^') {
        _addToken(
          index,
          index + 1,
          'Start anchor',
          'Matches the start of the string or line.',
        );
        index++;
      } else if (character == r'$') {
        _addToken(
          index,
          index + 1,
          'End anchor',
          'Matches the end of the string or line.',
        );
        index++;
      } else if (character == '.') {
        _addToken(
          index,
          index + 1,
          'Any character',
          'Matches any character except a newline unless dotAll is enabled.',
        );
        index++;
      } else if (character == '|') {
        _addToken(
          index,
          index + 1,
          'Alternation',
          'Matches either the expression before or after this pipe.',
        );
        index++;
      } else if (character == '*' || character == '+' || character == '?') {
        _parseSimpleQuantifier();
      } else if (character == '{') {
        _parseBraceQuantifier();
      } else if (character == '}' || character == ']') {
        _addToken(
          index,
          index + 1,
          'Literal',
          'Matches the literal character ${jsonEncode(character)}.',
        );
        index++;
      } else {
        _parseLiteralRun();
      }
    }
    if (depth != 0) {
      throw const FormatException('Unclosed group in regular expression.');
    }
    return RegexExplanation(
      pattern: pattern,
      tokens: List<RegexToken>.unmodifiable(tokens),
    );
  }

  void _parseLiteralRun() {
    final start = index;
    while (index < pattern.length &&
        !_regexSpecialChars.contains(pattern[index])) {
      index++;
    }
    if (index == start) {
      index++;
    }
    final source = pattern.substring(start, index);
    final title = source.length == 1 ? 'Literal' : 'Literal text';
    final description = source.length == 1
        ? 'Matches the literal character ${jsonEncode(source)}.'
        : 'Matches the literal text ${jsonEncode(source)}.';
    _addToken(start, index, title, description);
  }

  void _parseSimpleQuantifier() {
    final start = index;
    final character = pattern[index];
    final lazy = index + 1 < pattern.length && pattern[index + 1] == '?';
    final end = lazy ? index + 2 : index + 1;
    final String title;
    final String description;
    switch (character) {
      case '*':
        title = lazy ? 'Zero or more (lazy)' : 'Zero or more';
        description = lazy
            ? 'Repeats the previous token zero or more times, as few as possible.'
            : 'Repeats the previous token zero or more times.';
      case '+':
        title = lazy ? 'One or more (lazy)' : 'One or more';
        description = lazy
            ? 'Repeats the previous token one or more times, as few as possible.'
            : 'Repeats the previous token one or more times.';
      default:
        title = lazy ? 'Optional (lazy)' : 'Optional';
        description = lazy
            ? 'Matches the previous token zero or one time, preferring zero.'
            : 'Matches the previous token zero or one time.';
    }
    _addToken(start, end, title, description);
    index = end;
  }

  void _parseBraceQuantifier() {
    final start = index;
    final match = RegExp(
      r'^\{(\d+)(?:,(\d*))?\}(\?)?',
    ).firstMatch(pattern.substring(index));
    if (match == null) {
      _addToken(
        start,
        start + 1,
        'Literal',
        'Matches the literal character "{".',
      );
      index++;
      return;
    }
    final raw = match.group(0)!;
    final hasComma = raw.contains(',');
    final minimum = int.parse(match.group(1)!);
    final maximumGroup = match.group(2);
    int? maximum;
    if (hasComma && maximumGroup != null && maximumGroup.isNotEmpty) {
      maximum = int.parse(maximumGroup);
    }
    if (maximum != null && minimum > maximum) {
      throw const FormatException('Quantifier minimum cannot exceed maximum.');
    }
    final lazy = raw.endsWith('?');
    final lazySuffix = lazy ? ', as few as possible' : '';
    final String title;
    final String description;
    if (!hasComma) {
      title = lazy ? 'Exact repetition (lazy)' : 'Exact repetition';
      description =
          'Repeats the previous token exactly $minimum time(s)$lazySuffix.';
    } else if (maximum == null) {
      title = lazy ? 'Minimum repetition (lazy)' : 'Minimum repetition';
      description =
          'Repeats the previous token at least $minimum time(s)$lazySuffix.';
    } else {
      title = lazy ? 'Bounded repetition (lazy)' : 'Bounded repetition';
      description =
          'Repeats the previous token between $minimum and $maximum times$lazySuffix.';
    }
    _addToken(start, start + raw.length, title, description);
    index += raw.length;
  }

  void _parseCharacterClass() {
    final start = index;
    var cursor = index + 1;
    if (cursor < pattern.length && pattern[cursor] == '^') cursor++;
    if (cursor < pattern.length && pattern[cursor] == ']') cursor++;
    var closed = false;
    while (cursor < pattern.length) {
      final character = pattern[cursor];
      if (character == '\\') {
        if (cursor + 1 >= pattern.length) {
          throw const FormatException('Trailing backslash in character class.');
        }
        cursor += 2;
        continue;
      }
      if (character == ']') {
        closed = true;
        break;
      }
      cursor++;
    }
    if (!closed) {
      throw const FormatException('Unterminated character class.');
    }
    final end = cursor + 1;
    final source = pattern.substring(start, end);
    final negated = source.startsWith('[^');
    _addToken(
      start,
      end,
      negated ? 'Negated character class' : 'Character class',
      negated
          ? 'Matches any single character not listed in the class.'
          : 'Matches any single character listed in the class.',
    );
    index = end;
  }

  void _parseGroupStart() {
    final start = index;
    if (pattern.startsWith('(?:', index)) {
      _addToken(
        start,
        start + 3,
        'Non-capturing group',
        'Groups the enclosed pattern without capturing text.',
      );
      index += 3;
      depth++;
      return;
    }
    if (pattern.startsWith('(?=', index)) {
      _addToken(
        start,
        start + 3,
        'Positive lookahead',
        'Asserts that the enclosed pattern follows at this position.',
      );
      index += 3;
      depth++;
      return;
    }
    if (pattern.startsWith('(?!', index)) {
      _addToken(
        start,
        start + 3,
        'Negative lookahead',
        'Asserts that the enclosed pattern does not follow at this position.',
      );
      index += 3;
      depth++;
      return;
    }
    if (pattern.startsWith('(?<=', index)) {
      _addToken(
        start,
        start + 4,
        'Positive lookbehind',
        'Asserts that the enclosed pattern precedes at this position.',
      );
      index += 4;
      depth++;
      return;
    }
    if (pattern.startsWith('(?<!', index)) {
      _addToken(
        start,
        start + 4,
        'Negative lookbehind',
        'Asserts that the enclosed pattern does not precede at this position.',
      );
      index += 4;
      depth++;
      return;
    }
    if (pattern.startsWith('(?>', index)) {
      _addToken(
        start,
        start + 3,
        'Atomic group',
        'Groups the enclosed pattern and prevents backtracking into it.',
      );
      index += 3;
      depth++;
      return;
    }
    if (pattern.startsWith('(?#', index)) {
      final close = pattern.indexOf(')', index + 3);
      if (close < 0) {
        throw const FormatException('Unterminated regex comment.');
      }
      _addToken(
        start,
        close + 1,
        'Comment',
        'Inline comment ignored by the regex engine.',
      );
      index = close + 1;
      return;
    }
    if (pattern.startsWith('(?P<', index)) {
      final close = pattern.indexOf('>', index + 4);
      if (close < 0) {
        throw const FormatException('Unterminated named group.');
      }
      final name = pattern.substring(index + 4, close);
      if (!RegExp(r'^[A-Za-z_][A-Za-z0-9_]*$').hasMatch(name)) {
        throw const FormatException('Named group has an invalid name.');
      }
      captureCount++;
      _addToken(
        start,
        close + 1,
        'Named capturing group $captureCount',
        'Starts named capture group ${jsonEncode(name)} (group $captureCount).',
      );
      index = close + 1;
      depth++;
      return;
    }
    if (pattern.startsWith('(?P=', index)) {
      final close = pattern.indexOf(')', index + 4);
      if (close < 0) {
        throw const FormatException('Unterminated named backreference.');
      }
      final name = pattern.substring(index + 4, close);
      if (!RegExp(r'^[A-Za-z_][A-Za-z0-9_]*$').hasMatch(name)) {
        throw const FormatException('Named backreference has an invalid name.');
      }
      _addToken(
        start,
        close + 1,
        'Named backreference',
        'Matches the text captured by named group ${jsonEncode(name)}.',
      );
      index = close + 1;
      return;
    }
    if (pattern.startsWith('(?<', index)) {
      final close = pattern.indexOf('>', index + 3);
      if (close < 0) {
        throw const FormatException('Unterminated named group.');
      }
      final name = pattern.substring(index + 3, close);
      if (!RegExp(r'^[A-Za-z_][A-Za-z0-9_]*$').hasMatch(name)) {
        throw const FormatException('Named group has an invalid name.');
      }
      captureCount++;
      _addToken(
        start,
        close + 1,
        'Named capturing group $captureCount',
        'Starts named capture group ${jsonEncode(name)} (group $captureCount).',
      );
      index = close + 1;
      depth++;
      return;
    }
    if (pattern.startsWith('(?', index)) {
      var cursor = index + 2;
      while (cursor < pattern.length) {
        final character = pattern[cursor];
        if (character == ':' || character == ')') break;
        if (!RegExp(r'^[imsxUu-]$').hasMatch(character)) {
          throw const FormatException('Unsupported group syntax.');
        }
        cursor++;
      }
      if (cursor >= pattern.length) {
        throw const FormatException('Unterminated group flags.');
      }
      final flags = pattern.substring(index + 2, cursor);
      if (flags.isEmpty) {
        throw const FormatException('Unsupported group syntax.');
      }
      if (pattern[cursor] == ')') {
        _addToken(
          start,
          cursor + 1,
          'Inline flags',
          'Enables or disables regex flags: $flags.',
        );
        index = cursor + 1;
        return;
      }
      _addToken(
        start,
        cursor + 1,
        'Flag-scoped group',
        'Applies regex flags $flags to the enclosed group.',
      );
      index = cursor + 1;
      depth++;
      return;
    }
    captureCount++;
    _addToken(
      start,
      start + 1,
      'Capturing group $captureCount',
      'Starts capture group $captureCount.',
    );
    index++;
    depth++;
  }

  void _parseEscape() {
    final start = index;
    if (index + 1 >= pattern.length) {
      throw const FormatException('Trailing backslash in regular expression.');
    }
    final next = pattern[index + 1];
    const simpleEscapes = <String, List<String>>{
      'd': ['Digit class', 'Matches any ASCII digit (0-9).'],
      'D': ['Non-digit class', 'Matches any character that is not a digit.'],
      'w': ['Word character class', 'Matches a letter, digit, or underscore.'],
      'W': [
        'Non-word class',
        'Matches any character that is not a word character.',
      ],
      's': ['Whitespace class', 'Matches whitespace characters.'],
      'S': [
        'Non-whitespace class',
        'Matches any character that is not whitespace.',
      ],
      'b': ['Word boundary', 'Matches a word boundary.'],
      'B': [
        'Non-word boundary',
        'Matches a position that is not a word boundary.',
      ],
      'A': ['Start anchor', 'Matches only at the start of the string.'],
      'Z': ['End anchor', 'Matches only at the end of the string.'],
      'z': ['End anchor', 'Matches only at the end of the string.'],
    };
    final simple = simpleEscapes[next];
    if (simple != null) {
      _addToken(start, start + 2, simple[0], simple[1]);
      index += 2;
      return;
    }
    if (next == 'Q') {
      final marker = pattern.indexOf(r'\E', index + 2);
      if (marker < 0) {
        _addToken(
          start,
          pattern.length,
          'Quoted literal',
          'Matches the remaining text literally.',
        );
        index = pattern.length;
      } else {
        _addToken(
          start,
          marker + 2,
          'Quoted literal',
          'Matches the enclosed text literally.',
        );
        index = marker + 2;
      }
      return;
    }
    if (next == 'p' || next == 'P') {
      final matches = next == 'p' ? 'Matches' : 'Does not match';
      if (index + 2 < pattern.length && pattern[index + 2] == '{') {
        final close = pattern.indexOf('}', index + 3);
        if (close < 0) {
          throw const FormatException('Unterminated Unicode property escape.');
        }
        final property = pattern.substring(index + 3, close);
        _addToken(
          start,
          close + 1,
          'Unicode property',
          '$matches Unicode property ${jsonEncode(property)}.',
        );
        index = close + 1;
        return;
      }
      if (index + 2 < pattern.length) {
        final property = pattern[index + 2];
        _addToken(
          start,
          index + 3,
          'Unicode property',
          '$matches Unicode property ${jsonEncode(property)}.',
        );
        index += 3;
        return;
      }
      throw const FormatException('Incomplete Unicode property escape.');
    }
    if (next == 'x') {
      if (index + 4 > pattern.length ||
          !RegExp(
            r'^[0-9A-Fa-f]{2}$',
          ).hasMatch(pattern.substring(index + 2, index + 4))) {
        throw const FormatException('Incomplete hex escape.');
      }
      final digits = pattern.substring(index + 2, index + 4);
      _addToken(
        start,
        index + 4,
        'Hex character escape',
        'Matches the character with code point U+00${digits.toUpperCase()}.',
      );
      index += 4;
      return;
    }
    if (next == 'u') {
      if (index + 2 < pattern.length && pattern[index + 2] == '{') {
        final close = pattern.indexOf('}', index + 3);
        if (close < 0) {
          throw const FormatException('Unterminated Unicode escape.');
        }
        final digits = pattern.substring(index + 3, close);
        if (!RegExp(r'^[0-9A-Fa-f]{1,6}$').hasMatch(digits)) {
          throw const FormatException('Invalid Unicode escape.');
        }
        _addToken(
          start,
          close + 1,
          'Unicode character escape',
          'Matches the character with code point '
              'U+${digits.toUpperCase()}.',
        );
        index = close + 1;
        return;
      }
      if (index + 6 > pattern.length ||
          !RegExp(
            r'^[0-9A-Fa-f]{4}$',
          ).hasMatch(pattern.substring(index + 2, index + 6))) {
        throw const FormatException('Incomplete Unicode escape.');
      }
      final digits = pattern.substring(index + 2, index + 6);
      _addToken(
        start,
        index + 6,
        'Unicode character escape',
        'Matches the character with code point U+${digits.toUpperCase()}.',
      );
      index += 6;
      return;
    }
    if (next == 'k') {
      if (index + 2 >= pattern.length) {
        throw const FormatException('Incomplete named backreference.');
      }
      final opener = pattern[index + 2];
      final closer = opener == '<'
          ? '>'
          : opener == "'"
          ? "'"
          : null;
      if (closer == null) {
        throw const FormatException('Invalid named backreference.');
      }
      final close = pattern.indexOf(closer, index + 3);
      if (close < 0) {
        throw const FormatException('Unterminated named backreference.');
      }
      final name = pattern.substring(index + 3, close);
      if (!RegExp(r'^[A-Za-z_][A-Za-z0-9_]*$').hasMatch(name)) {
        throw const FormatException('Named backreference has an invalid name.');
      }
      _addToken(
        start,
        close + 1,
        'Named backreference',
        'Matches the text captured by group ${jsonEncode(name)}.',
      );
      index = close + 1;
      return;
    }
    if (next == 'c') {
      if (index + 2 >= pattern.length ||
          !RegExp(r'^[A-Za-z]$').hasMatch(pattern[index + 2])) {
        throw const FormatException('Incomplete control escape.');
      }
      final letter = pattern[index + 2];
      _addToken(
        start,
        index + 3,
        'Control character escape',
        'Matches control character \\c$letter.',
      );
      index += 3;
      return;
    }
    if (RegExp(r'^[1-9]$').hasMatch(next)) {
      var end = index + 2;
      while (end < pattern.length &&
          RegExp(r'^[0-9]$').hasMatch(pattern[end])) {
        end++;
      }
      final group = pattern.substring(index + 1, end);
      _addToken(
        start,
        end,
        'Backreference',
        'Matches the same text as capturing group $group.',
      );
      index = end;
      return;
    }
    const controlCharacters = <String, String>{
      'n': 'newline (LF)',
      'r': 'carriage return (CR)',
      't': 'tab',
      'f': 'form feed',
      'v': 'vertical tab',
      '0': 'NUL',
    };
    final control = controlCharacters[next];
    if (control != null) {
      _addToken(
        start,
        start + 2,
        'Control character',
        'Matches the $control character.',
      );
      index += 2;
      return;
    }
    _addToken(
      start,
      start + 2,
      'Escaped literal',
      'Matches the literal character ${jsonEncode(next)}.',
    );
    index += 2;
  }
}

/// Breaks a regular expression into explained tokens.
RegexExplanation explainRegex(String pattern) {
  if (pattern.length > 10000) {
    throw ArgumentError('Regex pattern must be at most 10000 characters.');
  }
  if (pattern.isEmpty) {
    throw const FormatException('Regular expression input is required.');
  }
  return _RegexParser(pattern).parse();
}

/// Formats an explanation as aligned human-readable lines.
String formatRegexExplanation(RegexExplanation explanation) {
  var maxSourceLength = 1;
  for (final token in explanation.tokens) {
    if (token.source.length > maxSourceLength) {
      maxSourceLength = token.source.length;
    }
  }
  final width = maxSourceLength > 24 ? 24 : maxSourceLength;
  return explanation.tokens
      .map(
        (token) =>
            '${token.source.padRight(width)}  ${token.title}: ${token.description}',
      )
      .join('\n');
}

class RegexExplainerScreen extends StatefulWidget {
  const RegexExplainerScreen({super.key});

  @override
  State<RegexExplainerScreen> createState() => _RegexExplainerScreenState();
}

class _RegexExplainerScreenState extends State<RegexExplainerScreen> {
  final _controller = TextEditingController(text: r'^[A-Z][a-z]+\d{2,4}$');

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
      output = formatRegexExplanation(explainRegex(_controller.text));
    } on FormatException catch (caught) {
      error = caught.message;
    } on ArgumentError catch (caught) {
      error = '${caught.message}';
    }
    return Scaffold(
      appBar: AppBar(title: const Text('Regex Explainer')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text(
            'Break a regular expression into tokens with plain-English '
            'explanations for anchors, classes, groups, quantifiers, and '
            'escapes.',
            style: theme.textTheme.bodyMedium,
          ),
          const SizedBox(height: 16),
          TextField(
            controller: _controller,
            maxLines: 4,
            onChanged: (_) => setState(() {}),
            style: const TextStyle(fontFamily: 'monospace'),
            decoration: const InputDecoration(
              labelText: 'Regular expression',
              alignLabelWithHint: true,
              border: OutlineInputBorder(),
            ),
          ),
          if (error.isNotEmpty) ...[
            const SizedBox(height: 12),
            Text(
              error,
              style: theme.textTheme.bodySmall?.copyWith(
                color: theme.colorScheme.error,
              ),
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
                          'Regex explanation',
                          style: theme.textTheme.titleSmall?.copyWith(
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                      CopyButton(text: output),
                    ],
                  ),
                  const SizedBox(height: 8),
                  SelectableText(
                    output,
                    style: const TextStyle(
                      fontFamily: 'monospace',
                      fontSize: 12,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
