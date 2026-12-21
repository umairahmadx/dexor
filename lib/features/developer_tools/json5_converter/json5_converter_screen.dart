import 'dart:convert';

import 'package:flutter/material.dart';

import '../../../core/widgets/shared_widgets.dart';

bool _isDigit(String character) {
  final code = character.codeUnitAt(0);
  return code >= 48 && code <= 57;
}

bool _isIdentifierStart(String character) {
  final code = character.codeUnitAt(0);
  return character == r'$' ||
      character == '_' ||
      (code >= 65 && code <= 90) ||
      (code >= 97 && code <= 122) ||
      code >= 128;
}

bool _isIdentifierPart(String character) =>
    _isIdentifierStart(character) || _isDigit(character);

class _Json5Parser {
  _Json5Parser(this.input);

  final String input;
  int index = 0;

  bool get _atEnd => index >= input.length;

  void _skipTrivia() {
    while (!_atEnd) {
      final character = input[index];
      if (character == ' ' ||
          character == '\t' ||
          character == '\n' ||
          character == '\r' ||
          character == '\v' ||
          character == '\f' ||
          character == '\u00A0' ||
          character == '\uFEFF' ||
          character == '\u2028' ||
          character == '\u2029') {
        index++;
        continue;
      }
      if (character == '/' && index + 1 < input.length) {
        final next = input[index + 1];
        if (next == '/') {
          index += 2;
          while (!_atEnd) {
            final current = input[index];
            if (current == '\n' ||
                current == '\r' ||
                current == '\u2028' ||
                current == '\u2029') {
              break;
            }
            index++;
          }
          continue;
        }
        if (next == '*') {
          index += 2;
          final end = input.indexOf('*/', index);
          if (end < 0) {
            throw const FormatException('Unterminated block comment.');
          }
          index = end + 2;
          continue;
        }
      }
      break;
    }
  }

  String _readHexDigits(int length, String label) {
    if (index + length > input.length) {
      throw FormatException('Invalid $label escape.');
    }
    final hex = input.substring(index, index + length);
    if (!RegExp(r'^[0-9a-fA-F]+$').hasMatch(hex)) {
      throw FormatException('Invalid $label escape.');
    }
    index += length;
    return hex;
  }

  String _readString() {
    final quote = input[index];
    index++;
    final buffer = StringBuffer();
    while (!_atEnd) {
      final character = input[index];
      if (character == quote) {
        index++;
        return buffer.toString();
      }
      if (character == '\n' ||
          character == '\r' ||
          character == '\u2028' ||
          character == '\u2029') {
        throw const FormatException('Unterminated string literal.');
      }
      if (character == r'\') {
        index++;
        if (_atEnd) {
          throw const FormatException('Unterminated string escape.');
        }
        final escape = input[index];
        index++;
        if (escape == 'n') {
          buffer.write('\n');
        } else if (escape == 'r') {
          buffer.write('\r');
        } else if (escape == 't') {
          buffer.write('\t');
        } else if (escape == 'b') {
          buffer.write('\b');
        } else if (escape == 'f') {
          buffer.write('\f');
        } else if (escape == 'v') {
          buffer.write('\v');
        } else if (escape == '0') {
          buffer.write('\u0000');
        } else if (escape == '"') {
          buffer.write('"');
        } else if (escape == "'") {
          buffer.write("'");
        } else if (escape == r'\') {
          buffer.write(r'\');
        } else if (escape == '/') {
          buffer.write('/');
        } else if (escape == 'x') {
          final hex = _readHexDigits(2, 'hexadecimal');
          buffer.write(String.fromCharCode(int.parse(hex, radix: 16)));
        } else if (escape == 'u') {
          final hex = _readHexDigits(4, 'Unicode');
          buffer.write(String.fromCharCode(int.parse(hex, radix: 16)));
        } else if (escape == '\n' || escape == '\u2028' || escape == '\u2029') {
          // Line continuation: ignore the escaped line break.
        } else if (escape == '\r') {
          if (!_atEnd && input[index] == '\n') index++;
        } else {
          buffer.write(escape);
        }
        continue;
      }
      buffer.write(character);
      index++;
    }
    throw const FormatException('Unterminated string literal.');
  }

  num _readNumber() {
    final start = index;
    var negative = false;
    if (!_atEnd && (input[index] == '+' || input[index] == '-')) {
      negative = input[index] == '-';
      index++;
    }
    if (input.startsWith('Infinity', index) || input.startsWith('NaN', index)) {
      throw const FormatException(
        'JSON5 Infinity and NaN values cannot be represented in JSON.',
      );
    }
    if (index + 1 < input.length &&
        input[index] == '0' &&
        (input[index + 1] == 'x' || input[index + 1] == 'X')) {
      index += 2;
      final digitsStart = index;
      while (!_atEnd && RegExp(r'[0-9a-fA-F]').hasMatch(input[index])) {
        index++;
      }
      if (index == digitsStart) {
        throw const FormatException('Invalid hexadecimal number.');
      }
      final hex = input.substring(digitsStart, index);
      final value = int.tryParse(hex, radix: 16);
      if (value == null) {
        throw const FormatException('Hexadecimal number is out of range.');
      }
      return negative ? -value : value;
    }
    var hasDigits = false;
    while (!_atEnd && _isDigit(input[index])) {
      hasDigits = true;
      index++;
    }
    var hasFraction = false;
    if (!_atEnd && input[index] == '.') {
      hasFraction = true;
      index++;
      while (!_atEnd && _isDigit(input[index])) {
        hasDigits = true;
        index++;
      }
    }
    if (!hasDigits) {
      throw FormatException(
        'Invalid number near "${input.substring(start, index)}".',
      );
    }
    var hasExponent = false;
    if (!_atEnd && (input[index] == 'e' || input[index] == 'E')) {
      hasExponent = true;
      index++;
      if (!_atEnd && (input[index] == '+' || input[index] == '-')) {
        index++;
      }
      final exponentStart = index;
      while (!_atEnd && _isDigit(input[index])) {
        index++;
      }
      if (index == exponentStart) {
        throw const FormatException('Invalid number exponent.');
      }
    }
    final raw = input.substring(start, index);
    if (!hasFraction && !hasExponent) {
      final normalized = raw.startsWith('+') ? raw.substring(1) : raw;
      final parsed = int.tryParse(normalized);
      if (parsed != null) return parsed;
    }
    final parsed = double.tryParse(raw);
    if (parsed == null || !parsed.isFinite) {
      throw FormatException('Number "$raw" is out of range for JSON.');
    }
    return parsed;
  }

  String _readIdentifier() {
    final start = index;
    if (_atEnd || !_isIdentifierStart(input[index])) {
      throw const FormatException('Expected an object key.');
    }
    index++;
    while (!_atEnd && _isIdentifierPart(input[index])) {
      index++;
    }
    return input.substring(start, index);
  }

  bool _consumeLiteral(String literal, Object? value) {
    if (!input.startsWith(literal, index)) return false;
    final end = index + literal.length;
    if (end < input.length && _isIdentifierPart(input[end])) {
      throw FormatException('Invalid literal starting with "$literal".');
    }
    index = end;
    return true;
  }

  Object? _parseValue() {
    _skipTrivia();
    if (_atEnd) {
      throw const FormatException('Unexpected end of JSON5 input.');
    }
    final character = input[index];
    if (character == '{') return _parseObject();
    if (character == '[') return _parseArray();
    if (character == '"' || character == "'") return _readString();
    if (character == 't' && _consumeLiteral('true', true)) return true;
    if (character == 'f' && _consumeLiteral('false', false)) return false;
    if (character == 'n' && _consumeLiteral('null', null)) return null;
    if (character == '-' ||
        character == '+' ||
        character == '.' ||
        _isDigit(character)) {
      return _readNumber();
    }
    throw FormatException('Unexpected character "$character" in JSON5 input.');
  }

  Map<String, dynamic> _parseObject() {
    index++;
    final map = <String, dynamic>{};
    _skipTrivia();
    if (!_atEnd && input[index] == '}') {
      index++;
      return map;
    }
    while (true) {
      _skipTrivia();
      if (_atEnd) {
        throw const FormatException('Unterminated object.');
      }
      final character = input[index];
      final String key;
      if (character == '"' || character == "'") {
        key = _readString();
      } else {
        key = _readIdentifier();
      }
      _skipTrivia();
      if (_atEnd || input[index] != ':') {
        throw const FormatException('Expected ":" after object key.');
      }
      index++;
      map[key] = _parseValue();
      _skipTrivia();
      if (_atEnd) {
        throw const FormatException('Unterminated object.');
      }
      if (input[index] == ',') {
        index++;
        _skipTrivia();
        if (!_atEnd && input[index] == '}') {
          index++;
          return map;
        }
        continue;
      }
      if (input[index] == '}') {
        index++;
        return map;
      }
      throw const FormatException('Expected "," or "}" in object.');
    }
  }

  List<dynamic> _parseArray() {
    index++;
    final list = <dynamic>[];
    _skipTrivia();
    if (!_atEnd && input[index] == ']') {
      index++;
      return list;
    }
    while (true) {
      list.add(_parseValue());
      _skipTrivia();
      if (_atEnd) {
        throw const FormatException('Unterminated array.');
      }
      if (input[index] == ',') {
        index++;
        _skipTrivia();
        if (!_atEnd && input[index] == ']') {
          index++;
          return list;
        }
        continue;
      }
      if (input[index] == ']') {
        index++;
        return list;
      }
      throw const FormatException('Expected "," or "]" in array.');
    }
  }

  Object? parseDocument() {
    _skipTrivia();
    if (_atEnd) {
      throw const FormatException('Unexpected end of JSON5 input.');
    }
    final value = _parseValue();
    _skipTrivia();
    if (!_atEnd) {
      throw FormatException(
        'Unexpected trailing characters near "${input.substring(index, index + 1)}".',
      );
    }
    return value;
  }
}

/// Parses JSON5 text (comments, unquoted keys, single quotes, trailing commas,
/// hexadecimal numbers) into JSON-compatible Dart values.
Object? parseJson5(String input) {
  return _Json5Parser(input).parseDocument();
}

/// Converts JSON5 text into pretty-printed JSON.
String json5ToJsonText(String input) {
  return const JsonEncoder.withIndent('  ').convert(parseJson5(input));
}

class Json5ConverterScreen extends StatefulWidget {
  const Json5ConverterScreen({super.key});

  @override
  State<Json5ConverterScreen> createState() => _Json5ConverterScreenState();
}

class _Json5ConverterScreenState extends State<Json5ConverterScreen> {
  String _input = '';
  String _output = '';
  String _error = '';
  String _status = '';

  void _convert() {
    if (_input.trim().isEmpty) {
      setState(() {
        _output = '';
        _error = '';
        _status = '';
      });
      return;
    }
    try {
      final output = json5ToJsonText(_input);
      setState(() {
        _output = output;
        _error = '';
        _status = 'JSON5 → JSON';
      });
    } catch (error) {
      setState(() {
        _output = '';
        _error = 'Conversion failed: $error';
        _status = 'Error';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(
        title: const Text('JSON5 to JSON'),
        actions: [
          if (_output.isNotEmpty) CopyButton(text: _output, label: 'Copy'),
        ],
      ),
      body: Column(
        children: [
          Expanded(
            child: SplitPane(
              left: Column(
                children: [
                  Padding(
                    padding: const EdgeInsets.all(12),
                    child: Align(
                      alignment: Alignment.centerLeft,
                      child: Text(
                        'JSON5',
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
                          _convert();
                        },
                        hint:
                            'Paste JSON5 with comments, unquoted keys, or '
                            'trailing commas...',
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
                        'JSON',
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
                        hint: 'Converted JSON will appear here',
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
              _status.isEmpty ? 'Ready' : _status,
              '${_input.split('\n').length} input lines',
            ],
          ),
        ],
      ),
    );
  }
}
