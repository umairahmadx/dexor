import 'dart:convert';
import 'dart:math';

import 'package:flutter/material.dart';

import '../../../core/widgets/shared_widgets.dart';

int _gfMul(int a, int b) {
  var result = 0;
  var x = a;
  var y = b;
  while (y > 0) {
    if ((y & 1) != 0) result ^= x;
    y >>= 1;
    x <<= 1;
    if ((x & 0x100) != 0) x ^= 0x11b;
  }
  return result & 0xff;
}

int _gfPow(int base, int exponent) {
  var result = 1;
  var b = base;
  var e = exponent;
  while (e > 0) {
    if ((e & 1) != 0) result = _gfMul(result, b);
    b = _gfMul(b, b);
    e >>= 1;
  }
  return result;
}

int _gfInverse(int value) {
  if (value == 0) throw ArgumentError('Cannot invert zero in GF(256).');
  return _gfPow(value, 254);
}

int _gfDivide(int a, int b) => _gfMul(a, _gfInverse(b));

int _evaluatePolynomial(List<int> coefficients, int x) {
  var value = coefficients.last;
  for (var i = coefficients.length - 2; i >= 0; i--) {
    value = _gfMul(value, x) ^ coefficients[i];
  }
  return value;
}

int _interpolateAtZero(List<int> xs, List<int> ys) {
  var result = 0;
  for (var i = 0; i < xs.length; i++) {
    var numerator = 1;
    var denominator = 1;
    for (var j = 0; j < xs.length; j++) {
      if (i == j) continue;
      numerator = _gfMul(numerator, xs[j]);
      denominator = _gfMul(denominator, xs[i] ^ xs[j]);
    }
    result ^= _gfMul(ys[i], _gfDivide(numerator, denominator));
  }
  return result;
}

String _bytesToHex(List<int> bytes) =>
    bytes.map((byte) => byte.toRadixString(16).padLeft(2, '0')).join();

class ShamirShare {
  ShamirShare(this.x, List<int> bytes) : bytes = List.unmodifiable(bytes) {
    if (x < 1 || x > 255) {
      throw ArgumentError('Share index must be between 1 and 255.');
    }
    if (this.bytes.isEmpty) {
      throw ArgumentError('Share data must not be empty.');
    }
    for (final byte in this.bytes) {
      if (byte < 0 || byte > 255) {
        throw ArgumentError('Share bytes must be between 0 and 255.');
      }
    }
  }

  final int x;
  final List<int> bytes;

  String encode() => '$x:${_bytesToHex(bytes)}';

  static ShamirShare decode(String line) {
    final trimmed = line.trim();
    final separator = trimmed.indexOf(':');
    if (separator <= 0 || separator == trimmed.length - 1) {
      throw const FormatException('Each share must use the format index:hex.');
    }
    final index = int.tryParse(trimmed.substring(0, separator).trim());
    if (index == null || index < 1 || index > 255) {
      throw const FormatException(
        'Share index must be an integer between 1 and 255.',
      );
    }
    final hex = trimmed.substring(separator + 1).trim();
    if (hex.isEmpty || hex.length.isOdd) {
      throw const FormatException(
        'Share data must contain a non-empty even number of hex digits.',
      );
    }
    if (!RegExp(r'^[0-9a-fA-F]+$').hasMatch(hex)) {
      throw const FormatException('Share data contains invalid hex digits.');
    }
    final bytes = <int>[
      for (var i = 0; i < hex.length; i += 2)
        int.parse(hex.substring(i, i + 2), radix: 16),
    ];
    return ShamirShare(index, bytes);
  }
}

/// Splits UTF-8 [secret] into [shares] shares requiring [threshold] to recover.
List<ShamirShare> splitSecret(
  String secret, {
  int shares = 5,
  int threshold = 3,
  Random? random,
}) {
  if (shares < 2 || shares > 20) {
    throw ArgumentError('Shares must be between 2 and 20.');
  }
  if (threshold < 2 || threshold > shares) {
    throw ArgumentError('Threshold must be between 2 and shares.');
  }
  if (secret.isEmpty) {
    throw ArgumentError('Secret must not be empty.');
  }
  final rng = random ?? Random.secure();
  final data = utf8.encode(secret);
  final coefficients = <List<int>>[
    for (final byte in data)
      [byte, for (var i = 1; i < threshold; i++) rng.nextInt(256)],
  ];
  return [
    for (var x = 1; x <= shares; x++)
      ShamirShare(x, [
        for (final coefficient in coefficients)
          _evaluatePolynomial(coefficient, x),
      ]),
  ];
}

/// Recombines [shares] and decodes the recovered UTF-8 secret.
String combineShares(List<ShamirShare> shares) {
  if (shares.length < 2) {
    throw ArgumentError('At least two shares are required.');
  }
  final seenIndexes = <int>{};
  for (final share in shares) {
    if (!seenIndexes.add(share.x)) {
      throw ArgumentError('Share indices must be unique.');
    }
  }
  final length = shares.first.bytes.length;
  if (shares.any((share) => share.bytes.length != length)) {
    throw ArgumentError('All shares must have the same length.');
  }
  final xs = [for (final share in shares) share.x];
  final recovered = <int>[
    for (var i = 0; i < length; i++)
      _interpolateAtZero(xs, [for (final share in shares) share.bytes[i]]),
  ];
  return utf8.decode(recovered);
}

/// Parses one share per line, ignoring blank lines.
List<ShamirShare> parseShamirShares(String input) {
  final lines = input
      .split(RegExp(r'\r?\n'))
      .map((line) => line.trim())
      .where((line) => line.isNotEmpty)
      .toList(growable: false);
  if (lines.isEmpty) {
    throw const FormatException('Enter at least one share.');
  }
  return lines.map(ShamirShare.decode).toList(growable: false);
}

class ShamirSecretSharingScreen extends StatefulWidget {
  const ShamirSecretSharingScreen({super.key});

  @override
  State<ShamirSecretSharingScreen> createState() =>
      _ShamirSecretSharingScreenState();
}

class _ShamirSecretSharingScreenState extends State<ShamirSecretSharingScreen> {
  final _secretController = TextEditingController();
  final _sharesController = TextEditingController(text: '5');
  final _thresholdController = TextEditingController(text: '3');
  final _combineController = TextEditingController();
  bool _splitMode = true;
  List<ShamirShare> _generated = const [];
  String _recovered = '';
  String _error = '';

  @override
  void dispose() {
    _secretController.dispose();
    _sharesController.dispose();
    _thresholdController.dispose();
    _combineController.dispose();
    super.dispose();
  }

  void _split() {
    final shares = int.tryParse(_sharesController.text.trim());
    final threshold = int.tryParse(_thresholdController.text.trim());
    if (shares == null || threshold == null) {
      setState(() => _error = 'Enter valid integer shares and threshold.');
      return;
    }
    try {
      final generated = splitSecret(
        _secretController.text,
        shares: shares,
        threshold: threshold,
      );
      setState(() {
        _generated = generated;
        _error = '';
      });
    } on ArgumentError catch (exception) {
      setState(() => _error = '${exception.message}');
    }
  }

  void _combine() {
    try {
      final shares = parseShamirShares(_combineController.text);
      final recovered = combineShares(shares);
      setState(() {
        _recovered = recovered;
        _error = '';
      });
    } on FormatException catch (exception) {
      setState(() => _error = exception.message);
    } on ArgumentError catch (exception) {
      setState(() => _error = '${exception.message}');
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final generatedText = _generated.map((share) => share.encode()).join('\n');
    return Scaffold(
      appBar: AppBar(title: const Text('Shamir Secret Sharing')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text(
            'Split a UTF-8 secret into threshold shares using Shamir Secret '
            'Sharing over GF(256). Any threshold shares reconstruct it; fewer '
            'shares reveal no secret information.',
            style: theme.textTheme.bodyMedium,
          ),
          const SizedBox(height: 16),
          DropdownButtonFormField<bool>(
            isExpanded: true,
            initialValue: _splitMode,
            decoration: const InputDecoration(
              labelText: 'Mode',
              border: OutlineInputBorder(),
            ),
            items: const [
              DropdownMenuItem(value: true, child: Text('Split secret')),
              DropdownMenuItem(value: false, child: Text('Combine shares')),
            ],
            onChanged: (value) => setState(() {
              _splitMode = value ?? true;
              _error = '';
            }),
          ),
          const SizedBox(height: 12),
          if (_splitMode) ...[
            TextField(
              controller: _secretController,
              minLines: 3,
              maxLines: 6,
              onChanged: (_) {
                if (_error.isNotEmpty) setState(() => _error = '');
              },
              decoration: const InputDecoration(
                labelText: 'Secret text',
                hintText: 'Text to split into shares…',
                alignLabelWithHint: true,
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _sharesController,
                    keyboardType: TextInputType.number,
                    onChanged: (_) {
                      if (_error.isNotEmpty) setState(() => _error = '');
                    },
                    decoration: const InputDecoration(
                      labelText: 'Shares',
                      helperText: '2–20',
                      border: OutlineInputBorder(),
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: TextField(
                    controller: _thresholdController,
                    keyboardType: TextInputType.number,
                    onChanged: (_) {
                      if (_error.isNotEmpty) setState(() => _error = '');
                    },
                    decoration: const InputDecoration(
                      labelText: 'Threshold',
                      helperText: 'Needed to recover',
                      border: OutlineInputBorder(),
                    ),
                  ),
                ),
              ],
            ),
            if (_error.isNotEmpty) ...[
              const SizedBox(height: 12),
              Text(
                _error,
                style: theme.textTheme.bodySmall?.copyWith(
                  color: theme.colorScheme.error,
                ),
              ),
            ],
            const SizedBox(height: 16),
            FilledButton.icon(
              onPressed: _split,
              icon: const Icon(Icons.call_split),
              label: const Text('Split Secret'),
            ),
            if (_generated.isNotEmpty) ...[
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
                              'Generated shares',
                              style: theme.textTheme.titleSmall?.copyWith(
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                          CopyButton(text: generatedText, label: 'Shares'),
                        ],
                      ),
                      const SizedBox(height: 4),
                      Text(
                        'Store each share separately. Any '
                        '${_thresholdController.text.trim()} of '
                        '${_generated.length} shares can recover the secret.',
                        style: theme.textTheme.bodySmall,
                      ),
                      const SizedBox(height: 8),
                      ThemedCodeEditor(
                        initialValue: generatedText,
                        onChanged: (_) {},
                        readOnly: true,
                        minLines: 4,
                        maxLines: 12,
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ] else ...[
            TextField(
              controller: _combineController,
              minLines: 4,
              maxLines: 8,
              onChanged: (_) {
                if (_error.isNotEmpty) setState(() => _error = '');
              },
              style: const TextStyle(fontFamily: 'monospace'),
              decoration: const InputDecoration(
                labelText: 'Shares',
                hintText: '1:hex\n2:hex',
                alignLabelWithHint: true,
                border: OutlineInputBorder(),
              ),
            ),
            if (_error.isNotEmpty) ...[
              const SizedBox(height: 12),
              Text(
                _error,
                style: theme.textTheme.bodySmall?.copyWith(
                  color: theme.colorScheme.error,
                ),
              ),
            ],
            const SizedBox(height: 16),
            FilledButton.icon(
              onPressed: _combine,
              icon: const Icon(Icons.merge_type),
              label: const Text('Combine Shares'),
            ),
            if (_recovered.isNotEmpty) ...[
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
                              'Recovered secret',
                              style: theme.textTheme.titleSmall?.copyWith(
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                          CopyButton(text: _recovered),
                        ],
                      ),
                      const SizedBox(height: 8),
                      SelectableText(
                        _recovered,
                        style: const TextStyle(fontFamily: 'monospace'),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ],
          const SizedBox(height: 16),
          ToolStatusBar(
            info: [
              _splitMode
                  ? _generated.isEmpty
                        ? 'Split mode · 2–20 shares'
                        : '${_generated.length} share(s) generated'
                  : _recovered.isEmpty
                  ? 'Combine mode · paste shares'
                  : 'Secret recovered',
            ],
          ),
        ],
      ),
    );
  }
}
