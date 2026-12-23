import 'package:flutter/material.dart';

import '../../../core/widgets/shared_widgets.dart';

int _greatestCommonDivisor(int first, int second) {
  var a = first.abs();
  var b = second.abs();
  while (b != 0) {
    final remainder = a % b;
    a = b;
    b = remainder;
  }
  return a;
}

void _validateAffineKey(int a, int b) {
  if (a < 1 || a > 25) {
    throw ArgumentError('Multiplier (a) must be between 1 and 25.');
  }
  if (_greatestCommonDivisor(a, 26) != 1) {
    throw ArgumentError('Multiplier (a) must be coprime with 26.');
  }
  if (b < 0 || b > 25) {
    throw ArgumentError('Shift (b) must be between 0 and 25.');
  }
}

int _affineInverse(int a) {
  for (var candidate = 1; candidate < 26; candidate++) {
    if ((a * candidate) % 26 == 1) return candidate;
  }
  throw ArgumentError('Multiplier (a) has no modular inverse modulo 26.');
}

String _transformAffine(String input, int Function(int index) transform) {
  if (input.length > 200000) {
    throw ArgumentError('Input must be 200,000 characters or fewer.');
  }
  final buffer = StringBuffer();
  for (final rune in input.runes) {
    if (rune >= 65 && rune <= 90) {
      buffer.writeCharCode(65 + transform(rune - 65));
    } else if (rune >= 97 && rune <= 122) {
      buffer.writeCharCode(97 + transform(rune - 97));
    } else {
      buffer.writeCharCode(rune);
    }
  }
  return buffer.toString();
}

/// Encodes text with the affine cipher E(x) = (a*x + b) mod 26.
String encodeAffineText(String input, {int a = 5, int b = 8}) {
  _validateAffineKey(a, b);
  return _transformAffine(input, (index) => (a * index + b) % 26);
}

/// Decodes affine-cipher text using a modular inverse.
String decodeAffineText(String input, {int a = 5, int b = 8}) {
  _validateAffineKey(a, b);
  final inverse = _affineInverse(a);
  return _transformAffine(input, (index) => (inverse * (index - b + 26)) % 26);
}

class AffineCipherScreen extends StatefulWidget {
  const AffineCipherScreen({super.key});

  @override
  State<AffineCipherScreen> createState() => _AffineCipherScreenState();
}

class _AffineCipherScreenState extends State<AffineCipherScreen> {
  final _inputController = TextEditingController(text: 'Hello, World!');
  final _aController = TextEditingController(text: '5');
  final _bController = TextEditingController(text: '8');
  String _mode = 'encode';

  @override
  void dispose() {
    _inputController.dispose();
    _aController.dispose();
    _bController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    var output = '';
    var error = '';
    try {
      final a = int.tryParse(_aController.text.trim());
      final b = int.tryParse(_bController.text.trim());
      if (a == null) {
        throw const FormatException('Multiplier (a) must be a whole number.');
      }
      if (b == null) {
        throw const FormatException('Shift (b) must be a whole number.');
      }
      output = _mode == 'encode'
          ? encodeAffineText(_inputController.text, a: a, b: b)
          : decodeAffineText(_inputController.text, a: a, b: b);
    } on FormatException catch (exception) {
      error = exception.message;
    } on ArgumentError catch (exception) {
      error = '${exception.message}';
    }
    return Scaffold(
      appBar: AppBar(title: const Text('Affine Cipher')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text(
            'Encode or decode classical affine cipher text using a multiplier '
            'coprime with 26 and a shift value, preserving case and punctuation.',
            style: theme.textTheme.bodyMedium,
          ),
          const SizedBox(height: 16),
          DropdownButtonFormField<String>(
            initialValue: _mode,
            decoration: const InputDecoration(
              labelText: 'Mode',
              border: OutlineInputBorder(),
            ),
            items: const [
              DropdownMenuItem(value: 'encode', child: Text('Encode')),
              DropdownMenuItem(value: 'decode', child: Text('Decode')),
            ],
            onChanged: (value) => setState(() => _mode = value ?? 'encode'),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: TextField(
                  controller: _aController,
                  keyboardType: TextInputType.number,
                  onChanged: (_) => setState(() {}),
                  style: const TextStyle(fontFamily: 'monospace'),
                  decoration: const InputDecoration(
                    labelText: 'Multiplier (a)',
                    helperText: 'Odd and not divisible by 13.',
                    border: OutlineInputBorder(),
                    isDense: true,
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: TextField(
                  controller: _bController,
                  keyboardType: TextInputType.number,
                  onChanged: (_) => setState(() {}),
                  style: const TextStyle(fontFamily: 'monospace'),
                  decoration: const InputDecoration(
                    labelText: 'Shift (b)',
                    helperText: '0–25.',
                    border: OutlineInputBorder(),
                    isDense: true,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _inputController,
            minLines: 4,
            maxLines: 10,
            onChanged: (_) => setState(() {}),
            style: const TextStyle(fontFamily: 'monospace'),
            decoration: InputDecoration(
              labelText: 'Text input',
              hintText: _mode == 'encode'
                  ? 'Text to encrypt…'
                  : 'Ciphertext to decrypt…',
              alignLabelWithHint: true,
              border: const OutlineInputBorder(),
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
                          'Cipher result',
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
                    minLines: 4,
                    maxLines: 12,
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),
          ToolStatusBar(
            info: [
              _mode == 'encode' ? 'Encoded' : 'Decoded',
              'a=${_aController.text.trim()} · b=${_bController.text.trim()}',
              '${output.length} char(s)',
            ],
          ),
        ],
      ),
    );
  }
}
