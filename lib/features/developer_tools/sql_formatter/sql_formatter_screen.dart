import 'package:flutter/material.dart';

import '../../../core/widgets/shared_widgets.dart';

class _SqlToken {
  const _SqlToken(this.type, this.text);

  final String type;
  final String text;

  String get upper => text.toUpperCase();
}

const _sqlKeywords = <String>{
  'SELECT',
  'DISTINCT',
  'FROM',
  'WHERE',
  'GROUP',
  'BY',
  'ORDER',
  'HAVING',
  'LIMIT',
  'OFFSET',
  'INSERT',
  'INTO',
  'VALUES',
  'UPDATE',
  'SET',
  'DELETE',
  'CREATE',
  'ALTER',
  'DROP',
  'TABLE',
  'INDEX',
  'VIEW',
  'JOIN',
  'INNER',
  'LEFT',
  'RIGHT',
  'FULL',
  'OUTER',
  'CROSS',
  'ON',
  'AND',
  'OR',
  'NOT',
  'IN',
  'IS',
  'NULL',
  'LIKE',
  'ILIKE',
  'BETWEEN',
  'CASE',
  'WHEN',
  'THEN',
  'ELSE',
  'END',
  'AS',
  'UNION',
  'ALL',
  'EXISTS',
  'PRIMARY',
  'KEY',
  'FOREIGN',
  'REFERENCES',
  'DEFAULT',
  'CONSTRAINT',
  'UNIQUE',
  'CHECK',
  'WITH',
  'RETURNING',
  'ASC',
  'DESC',
  'IF',
  'REPLACE',
  'TRUNCATE',
  'BEGIN',
  'COMMIT',
  'ROLLBACK',
  'TRANSACTION',
  'GRANT',
  'REVOKE',
  'TRUE',
  'FALSE',
  'COUNT',
  'SUM',
  'AVG',
  'MIN',
  'MAX',
  'COALESCE',
  'CAST',
  'OVER',
  'PARTITION',
  'WINDOW',
  'FILTER',
};

const _ownLinePhrases = <String>[
  'GROUP BY',
  'ORDER BY',
  'UNION ALL',
  'SELECT DISTINCT',
  'SELECT',
  'FROM',
  'WHERE',
  'HAVING',
  'LIMIT',
  'OFFSET',
  'VALUES',
  'SET',
  'RETURNING',
  'UNION',
];

const _inlineClauses = <String>[
  'INSERT INTO',
  'DELETE FROM',
  'CREATE TABLE',
  'ALTER TABLE',
  'DROP TABLE',
  'CREATE INDEX',
  'CREATE VIEW',
  'UPDATE',
];

const _joinPhrases = <String>[
  'LEFT OUTER JOIN',
  'RIGHT OUTER JOIN',
  'FULL OUTER JOIN',
  'INNER JOIN',
  'LEFT JOIN',
  'RIGHT JOIN',
  'FULL JOIN',
  'CROSS JOIN',
  'JOIN',
];

const _sqlOperators = <String>{
  '=',
  '<',
  '>',
  '<=',
  '>=',
  '<>',
  '!=',
  '+',
  '-',
  '*',
  '/',
  '%',
  '||',
  '::',
};

const _spaceBeforeParenKeywords = <String>{
  'IN',
  'EXISTS',
  'VALUES',
  'AS',
  'ON',
  'AND',
  'OR',
  'WHERE',
  'SELECT',
  'FROM',
  'SET',
  'RETURNING',
};

List<_SqlToken> _tokenizeSql(String input) {
  final tokens = <_SqlToken>[];
  var index = 0;
  while (index < input.length) {
    final char = input[index];
    if (char.trim().isEmpty) {
      index++;
      continue;
    }
    if (input.startsWith('--', index)) {
      final end = input.indexOf('\n', index);
      final stop = end < 0 ? input.length : end;
      tokens.add(_SqlToken('comment', input.substring(index, stop)));
      index = stop;
      continue;
    }
    if (input.startsWith('/*', index)) {
      final end = input.indexOf('*/', index + 2);
      if (end < 0) {
        throw const FormatException('Unterminated block comment.');
      }
      tokens.add(_SqlToken('comment', input.substring(index, end + 2)));
      index = end + 2;
      continue;
    }
    if (char == "'" || char == '"' || char == '`') {
      final quote = char;
      final start = index;
      index++;
      var closed = false;
      while (index < input.length) {
        if (input[index] == '\\' && index + 1 < input.length) {
          index += 2;
          continue;
        }
        if (input[index] == quote) {
          if (index + 1 < input.length && input[index + 1] == quote) {
            index += 2;
            continue;
          }
          index++;
          closed = true;
          break;
        }
        index++;
      }
      if (!closed) {
        throw const FormatException('Unterminated string literal.');
      }
      tokens.add(_SqlToken('string', input.substring(start, index)));
      continue;
    }
    if (RegExp(r'[A-Za-z_]').hasMatch(char)) {
      final start = index;
      index++;
      while (index < input.length &&
          RegExp(r'[A-Za-z0-9_$]').hasMatch(input[index])) {
        index++;
      }
      tokens.add(_SqlToken('word', input.substring(start, index)));
      continue;
    }
    if (RegExp(r'[0-9]').hasMatch(char)) {
      final start = index;
      index++;
      while (index < input.length && RegExp(r'[0-9.]').hasMatch(input[index])) {
        index++;
      }
      tokens.add(_SqlToken('number', input.substring(start, index)));
      continue;
    }
    final two = index + 1 < input.length
        ? input.substring(index, index + 2)
        : '';
    if (const {'<=', '>=', '<>', '!=', '||', '::'}.contains(two)) {
      tokens.add(_SqlToken('symbol', two));
      index += 2;
      continue;
    }
    tokens.add(_SqlToken('symbol', char));
    index++;
  }
  return tokens;
}

({String phrase, int length})? _matchPhrase(
  List<_SqlToken> tokens,
  int index,
  List<String> phrases,
) {
  for (final phrase in phrases) {
    final words = phrase.split(' ');
    if (index + words.length > tokens.length) continue;
    var matches = true;
    for (var offset = 0; offset < words.length; offset++) {
      final token = tokens[index + offset];
      if (token.type != 'word' || token.upper != words[offset]) {
        matches = false;
        break;
      }
    }
    if (matches) return (phrase: phrase, length: words.length);
  }
  return null;
}

/// Formats SQL with line breaks, indentation, and keyword casing.
String formatSql(
  String sql, {
  String indent = '  ',
  bool uppercaseKeywords = true,
}) {
  final trimmed = sql.trim();
  if (trimmed.isEmpty) return '';
  final tokens = _tokenizeSql(trimmed);
  final lines = <String>[];
  final current = StringBuffer();
  var lineIndent = 0;
  var pendingIndent = 0;
  var indentLevel = 0;
  var parenDepth = 0;
  var currentClause = '';
  String? lastToken;
  var lastWasWord = false;
  var lastWasOperator = false;

  void flush() {
    final text = current.toString().trimRight();
    if (text.isNotEmpty) {
      lines.add('${indent * lineIndent}$text');
    }
    current.clear();
    lastToken = null;
    lastWasWord = false;
    lastWasOperator = false;
  }

  void append(String token, {required bool isWord}) {
    if (current.isEmpty) {
      lineIndent = pendingIndent;
    } else {
      final isOperator = _sqlOperators.contains(token);
      bool space;
      if (lastToken == '.' ||
          token == '.' ||
          token == ',' ||
          token == ')' ||
          token == ';') {
        space = false;
      } else if (lastToken == '(') {
        space = false;
      } else if (token == '(') {
        space =
            lastWasWord &&
            _spaceBeforeParenKeywords.contains(lastToken?.toUpperCase());
      } else if (lastToken == ',') {
        space = true;
      } else if (lastWasOperator || isOperator) {
        space = true;
      } else {
        space = true;
      }
      if (space) current.write(' ');
    }
    current.write(token);
    lastToken = token;
    lastWasWord = isWord;
    lastWasOperator = _sqlOperators.contains(token);
  }

  String phraseText(String phrase, int index, int length) {
    if (uppercaseKeywords) return phrase;
    return tokens
        .sublist(index, index + length)
        .map((token) => token.text)
        .join(' ');
  }

  var index = 0;
  while (index < tokens.length) {
    final token = tokens[index];
    if (token.type == 'comment') {
      flush();
      final commentLines = token.text.trim().split('\n');
      for (final line in commentLines) {
        lines.add('${indent * indentLevel}${line.trimRight()}');
      }
      index++;
      continue;
    }
    if (token.type == 'word') {
      final own = _matchPhrase(tokens, index, _ownLinePhrases);
      if (own != null) {
        flush();
        pendingIndent = 0;
        append(phraseText(own.phrase, index, own.length), isWord: false);
        flush();
        indentLevel = 1;
        pendingIndent = 1;
        currentClause = own.phrase;
        index += own.length;
        continue;
      }
      final inline = _matchPhrase(tokens, index, _inlineClauses);
      if (inline != null) {
        flush();
        pendingIndent = 0;
        indentLevel = 0;
        append(phraseText(inline.phrase, index, inline.length), isWord: false);
        currentClause = inline.phrase;
        index += inline.length;
        continue;
      }
      final join = _matchPhrase(tokens, index, _joinPhrases);
      if (join != null) {
        flush();
        pendingIndent = 0;
        indentLevel = 0;
        append(phraseText(join.phrase, index, join.length), isWord: false);
        currentClause = 'JOIN';
        index += join.length;
        continue;
      }
      final upper = token.upper;
      if (upper == 'ON' && parenDepth == 0) {
        currentClause = 'ON';
      }
      if ((upper == 'AND' || upper == 'OR') &&
          parenDepth == 0 &&
          const {'WHERE', 'HAVING', 'ON'}.contains(currentClause)) {
        flush();
        pendingIndent = indentLevel == 0 ? 1 : indentLevel;
        append(
          uppercaseKeywords && _sqlKeywords.contains(upper)
              ? upper
              : token.text,
          isWord: true,
        );
        index++;
        continue;
      }
      final text = uppercaseKeywords && _sqlKeywords.contains(upper)
          ? upper
          : token.text;
      append(text, isWord: true);
      index++;
      continue;
    }
    if (token.type == 'symbol') {
      if (token.text == '(') {
        append(token.text, isWord: false);
        parenDepth++;
        index++;
        continue;
      }
      if (token.text == ')') {
        parenDepth = parenDepth > 0 ? parenDepth - 1 : 0;
        append(token.text, isWord: false);
        index++;
        continue;
      }
      if (token.text == ',' && parenDepth == 0) {
        append(token.text, isWord: false);
        flush();
        pendingIndent = indentLevel;
        index++;
        continue;
      }
      if (token.text == ';') {
        append(token.text, isWord: false);
        flush();
        indentLevel = 0;
        pendingIndent = 0;
        currentClause = '';
        index++;
        continue;
      }
      append(token.text, isWord: false);
      index++;
      continue;
    }
    append(token.text, isWord: false);
    index++;
  }
  flush();
  return lines.join('\n').trimRight();
}

/// Removes comments and collapses SQL to a compact single line.
String minifySql(String sql, {bool uppercaseKeywords = true}) {
  final trimmed = sql.trim();
  if (trimmed.isEmpty) return '';
  final tokens = _tokenizeSql(trimmed);
  final buffer = StringBuffer();
  String? lastToken;
  for (final token in tokens) {
    if (token.type == 'comment') continue;
    final text =
        uppercaseKeywords &&
            token.type == 'word' &&
            _sqlKeywords.contains(token.upper)
        ? token.upper
        : token.text;
    if (buffer.isNotEmpty) {
      final noSpace =
          text == ',' ||
          text == ')' ||
          text == ';' ||
          text == '.' ||
          text == '(' ||
          lastToken == '(' ||
          lastToken == '.';
      if (!noSpace) buffer.write(' ');
    }
    buffer.write(text);
    lastToken = text;
  }
  return buffer.toString();
}

class SqlFormatterScreen extends StatefulWidget {
  const SqlFormatterScreen({super.key});

  @override
  State<SqlFormatterScreen> createState() => _SqlFormatterScreenState();
}

class _SqlFormatterScreenState extends State<SqlFormatterScreen> {
  String _input = '';
  String _output = '';
  String _error = '';
  bool _format = true;

  void _convert() {
    final trimmed = _input.trim();
    if (trimmed.isEmpty) {
      setState(() {
        _output = '';
        _error = '';
      });
      return;
    }
    try {
      final result = _format ? formatSql(_input) : minifySql(_input);
      setState(() {
        _output = result;
        _error = '';
      });
    } catch (error) {
      setState(() {
        _output = '';
        _error = 'Error: $error';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(
        title: const Text('SQL Formatter'),
        actions: [
          if (_output.isNotEmpty) CopyButton(text: _output, label: 'Copy'),
          IconButton(
            tooltip: 'Clear',
            onPressed: _input.isEmpty
                ? null
                : () {
                    setState(() {
                      _input = '';
                      _output = '';
                      _error = '';
                    });
                  },
            icon: const Icon(Icons.clear_all),
          ),
        ],
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(12, 12, 12, 0),
            child: Align(
              alignment: Alignment.centerLeft,
              child: SegmentedButton<bool>(
                segments: const [
                  ButtonSegment(value: true, label: Text('Format')),
                  ButtonSegment(value: false, label: Text('Minify')),
                ],
                selected: {_format},
                onSelectionChanged: (selection) {
                  setState(() => _format = selection.first);
                  _convert();
                },
              ),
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
                        'SQL',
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
                          _convert();
                        },
                        hint: 'SELECT id, name FROM users WHERE active = true;',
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
                        _format ? 'Formatted SQL' : 'Minified SQL',
                        style: theme.textTheme.titleSmall?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ),
                  if (_error.isNotEmpty)
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 12),
                      child: Align(
                        alignment: Alignment.centerLeft,
                        child: Text(
                          _error,
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: Colors.red,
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
                        hint: 'Output SQL will appear here',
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
              _format ? 'Format' : 'Minify',
              if (_error.isNotEmpty) 'Error',
              '${_input.trim().isEmpty ? 0 : _input.split('\n').length} input lines',
            ],
          ),
        ],
      ),
    );
  }
}
