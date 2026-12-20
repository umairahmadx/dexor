import 'package:flutter/material.dart';

import '../../../core/widgets/shared_widgets.dart';

const _base = 36;
const _tMin = 1;
const _tMax = 26;
const _skew = 38;
const _damp = 700;
const _initialBias = 72;
const _initialN = 0x80;
const _maxInt = 0x7FFFFFFF;

int _adapt(int delta, int numPoints, bool firstTime) {
  delta = firstTime ? delta ~/ _damp : delta ~/ 2;
  delta += delta ~/ numPoints;
  var k = 0;
  while (delta > ((_base - _tMin) * _tMax) ~/ 2) {
    delta ~/= _base - _tMin;
    k += _base;
  }
  return k + ((_base - _tMin + 1) * delta) ~/ (delta + _skew);
}

int _encodeDigit(int digit) {
  if (digit < 26) return 97 + digit;
  if (digit < 36) return 48 + digit - 26;
  throw FormatException('Invalid Punycode digit $digit.');
}

int _decodeDigit(int codeUnit) {
  if (codeUnit >= 97 && codeUnit <= 122) return codeUnit - 97;
  if (codeUnit >= 65 && codeUnit <= 90) return codeUnit - 65;
  if (codeUnit >= 48 && codeUnit <= 57) return codeUnit - 48 + 26;
  throw FormatException(
    'Invalid Punycode character "${String.fromCharCode(codeUnit)}".',
  );
}

int _threshold(int k, int bias) {
  if (k <= bias) return _tMin;
  if (k >= bias + _tMax) return _tMax;
  return k - bias;
}

/// Encodes one Unicode label using RFC 3492 Punycode (without `xn--`).
String punycodeEncodeLabel(String input) {
  if (input.isEmpty) return '';
  final codePoints = input.runes.toList();
  final output = StringBuffer();
  var basicCount = 0;
  for (final codePoint in codePoints) {
    if (codePoint < 0x80) {
      output.writeCharCode(codePoint);
      basicCount++;
    }
  }
  if (basicCount > 0) output.write('-');
  var handled = basicCount;
  var n = _initialN;
  var delta = 0;
  var bias = _initialBias;
  while (handled < codePoints.length) {
    var m = _maxInt;
    for (final codePoint in codePoints) {
      if (codePoint >= n && codePoint < m) m = codePoint;
    }
    if (m == _maxInt) {
      throw const FormatException(
        'Punycode input contains an invalid code point.',
      );
    }
    if (m - n > (_maxInt - delta) ~/ (handled + 1)) {
      throw const FormatException('Punycode label is too long.');
    }
    delta += (m - n) * (handled + 1);
    n = m;
    for (final codePoint in codePoints) {
      if (codePoint < n) {
        delta++;
        if (delta > _maxInt) {
          throw const FormatException('Punycode label is too long.');
        }
      }
      if (codePoint == n) {
        var q = delta;
        for (var k = _base; ; k += _base) {
          final t = _threshold(k, bias);
          if (q < t) break;
          output.writeCharCode(_encodeDigit(t + (q - t) % (_base - t)));
          q = (q - t) ~/ (_base - t);
        }
        output.writeCharCode(_encodeDigit(q));
        bias = _adapt(delta, handled + 1, handled == basicCount);
        delta = 0;
        handled++;
      }
    }
    delta++;
    n++;
  }
  return output.toString();
}

/// Decodes one RFC 3492 Punycode label (without `xn--`) into Unicode.
String punycodeDecodeLabel(String input) {
  if (input.isEmpty) return '';
  final output = <int>[];
  var index = 0;
  final delimiter = input.lastIndexOf('-');
  if (delimiter >= 0) {
    for (var position = 0; position < delimiter; position++) {
      final codeUnit = input.codeUnitAt(position);
      if (codeUnit >= 0x80) {
        throw const FormatException('Basic Punycode characters must be ASCII.');
      }
      output.add(codeUnit);
    }
    index = delimiter + 1;
  }
  var n = _initialN;
  var i = 0;
  var bias = _initialBias;
  while (index < input.length) {
    final oldIndex = i;
    var weight = 1;
    for (var k = _base; ; k += _base) {
      if (index >= input.length) {
        throw const FormatException('Truncated Punycode input.');
      }
      final digit = _decodeDigit(input.codeUnitAt(index++));
      if (digit > (_maxInt - i) ~/ weight) {
        throw const FormatException('Punycode value overflow.');
      }
      i += digit * weight;
      final t = _threshold(k, bias);
      if (digit < t) break;
      if (weight > _maxInt ~/ (_base - t)) {
        throw const FormatException('Punycode value overflow.');
      }
      weight *= _base - t;
    }
    final outLength = output.length + 1;
    bias = _adapt(i - oldIndex, outLength, oldIndex == 0);
    if (i ~/ outLength > _maxInt - n) {
      throw const FormatException('Punycode value overflow.');
    }
    n += i ~/ outLength;
    i %= outLength;
    if (n > 0x10FFFF || (n >= 0xD800 && n <= 0xDFFF)) {
      throw const FormatException('Decoded Punycode code point is invalid.');
    }
    output.insert(i, n);
    i++;
  }
  return String.fromCharCodes(output);
}

bool _isAsciiLabel(String label) =>
    label.codeUnits.every((codeUnit) => codeUnit < 0x80);

List<String> _validateLabels(String input) {
  final trimmed = input.trim();
  if (trimmed.isEmpty) {
    throw const FormatException('Enter a domain or label.');
  }
  final labels = trimmed.split('.');
  for (var index = 0; index < labels.length; index++) {
    if (labels[index].isEmpty) {
      final trailingDot = index == labels.length - 1 && labels.length > 1;
      if (!trailingDot) {
        throw const FormatException('Domain labels cannot be empty.');
      }
    }
  }
  return labels;
}

/// Converts an internationalized domain name to its ASCII Punycode form.
String punycodeEncodeDomain(String input) {
  final labels = _validateLabels(input);
  final encoded = <String>[];
  for (final label in labels) {
    if (label.isEmpty) {
      encoded.add('');
    } else if (_isAsciiLabel(label)) {
      encoded.add(label.toLowerCase());
    } else {
      encoded.add('xn--${punycodeEncodeLabel(label)}');
    }
  }
  return encoded.join('.');
}

/// Converts an ASCII Punycode domain back to its Unicode form.
String punycodeDecodeDomain(String input) {
  final labels = _validateLabels(input);
  final decoded = <String>[];
  for (final label in labels) {
    if (label.isEmpty) {
      decoded.add('');
    } else if (label.toLowerCase().startsWith('xn--')) {
      final payload = label.substring(4);
      if (payload.isEmpty) {
        throw const FormatException('Punycode label has no payload.');
      }
      decoded.add(punycodeDecodeLabel(payload));
    } else {
      decoded.add(label);
    }
  }
  return decoded.join('.');
}

class PunycodeScreen extends StatefulWidget {
  const PunycodeScreen({super.key});

  @override
  State<PunycodeScreen> createState() => _PunycodeScreenState();
}

class _PunycodeScreenState extends State<PunycodeScreen> {
  String _input = '';
  String _output = '';
  String _error = '';
  bool _isEncoding = true;

  void _convert() {
    if (_input.trim().isEmpty) {
      setState(() {
        _output = '';
        _error = '';
      });
      return;
    }
    try {
      final output = _isEncoding
          ? punycodeEncodeDomain(_input)
          : punycodeDecodeDomain(_input);
      setState(() {
        _output = output;
        _error = '';
      });
    } catch (error) {
      setState(() {
        _output = '';
        _error = error is FormatException
            ? 'Invalid Punycode: ${error.message}'
            : 'Error: $error';
      });
    }
  }

  void _swap() {
    setState(() {
      _isEncoding = !_isEncoding;
      if (_output.isNotEmpty && _error.isEmpty) {
        final previous = _input;
        _input = _output;
        _output = previous;
      } else {
        _output = '';
      }
      _error = '';
    });
    _convert();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(
        title: const Text('Punycode Converter'),
        actions: [
          IconButton(
            tooltip: _isEncoding
                ? 'Switch to Punycode decode'
                : 'Switch to Punycode encode',
            onPressed: _swap,
            icon: const Icon(Icons.swap_horiz),
          ),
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
                        _isEncoding
                            ? 'Unicode domain or label'
                            : 'Punycode input',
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
                        hint: _isEncoding
                            ? 'münchen.de\n例子.测试'
                            : 'xn--mnchen-3ya.de\nxn--fsqu00a.xn--0zwm56d',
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
                        _isEncoding ? 'Punycode output' : 'Unicode output',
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
                        hint: _isEncoding
                            ? 'ASCII Punycode domain will appear here'
                            : 'Unicode domain will appear here',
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
              _isEncoding ? 'Encode' : 'Decode',
              if (_error.isNotEmpty) 'Error',
              '${_input.trim().length} chars',
            ],
          ),
        ],
      ),
    );
  }
}
