import 'dart:math' as math;
import 'dart:typed_data';

import 'package:crypto/crypto.dart';
import 'package:flutter/material.dart';

import '../../../core/widgets/shared_widgets.dart';
import '../../encoding_tools/base32/base32_screen.dart';

enum HotpAlgorithm { sha1, sha256, sha512 }

extension HotpAlgorithmInfo on HotpAlgorithm {
  String get label => switch (this) {
    HotpAlgorithm.sha1 => 'SHA-1',
    HotpAlgorithm.sha256 => 'SHA-256',
    HotpAlgorithm.sha512 => 'SHA-512',
  };

  Hash get hash => switch (this) {
    HotpAlgorithm.sha1 => sha1,
    HotpAlgorithm.sha256 => sha256,
    HotpAlgorithm.sha512 => sha512,
  };
}

Uint8List _counterBytes(int counter) {
  final bytes = Uint8List(8);
  var value = counter;
  for (var index = 7; index >= 0; index--) {
    bytes[index] = value & 0xFF;
    value >>= 8;
  }
  return bytes;
}

/// Generates an RFC 4226 HOTP code from a Base32 secret and counter.
String generateHotp({
  required String secret,
  required int counter,
  int digits = 6,
  HotpAlgorithm algorithm = HotpAlgorithm.sha1,
}) {
  if (counter < 0) {
    throw ArgumentError('Counter cannot be negative.');
  }
  if (digits < 6 || digits > 10) {
    throw ArgumentError('Digits must be between 6 and 10.');
  }
  final secretBytes = base32Decode(secret);
  if (secretBytes.isEmpty) {
    throw const FormatException('Secret is empty.');
  }
  final hmac = Hmac(algorithm.hash, secretBytes);
  final digest = hmac.convert(_counterBytes(counter)).bytes;
  final offset = digest.last & 0x0F;
  final binary =
      ((digest[offset] & 0x7F) << 24) |
      ((digest[offset + 1] & 0xFF) << 16) |
      ((digest[offset + 2] & 0xFF) << 8) |
      (digest[offset + 3] & 0xFF);
  final modulo = math.pow(10, digits).toInt();
  return (binary % modulo).toString().padLeft(digits, '0');
}

class HotpScreen extends StatefulWidget {
  const HotpScreen({super.key});

  @override
  State<HotpScreen> createState() => _HotpScreenState();
}

class _HotpScreenState extends State<HotpScreen> {
  final _secretController = TextEditingController(
    text: 'GEZDGNBVGY3TQOJQGEZDGNBVGY3TQOJQ',
  );
  final _counterController = TextEditingController(text: '0');
  int _digits = 6;
  HotpAlgorithm _algorithm = HotpAlgorithm.sha1;
  String _code = '';
  List<(int, String)> _nextCodes = [];
  String _error = '';

  @override
  void initState() {
    super.initState();
    _recompute();
  }

  @override
  void dispose() {
    _secretController.dispose();
    _counterController.dispose();
    super.dispose();
  }

  void _recompute() {
    final secret = _secretController.text.trim();
    if (secret.isEmpty) {
      _code = '';
      _nextCodes = [];
      _error = '';
      return;
    }
    final counter = int.tryParse(_counterController.text.trim());
    if (counter == null) {
      _code = '';
      _nextCodes = [];
      _error = 'Counter must be a non-negative integer.';
      return;
    }
    try {
      final code = generateHotp(
        secret: secret,
        counter: counter,
        digits: _digits,
        algorithm: _algorithm,
      );
      final next = <(int, String)>[];
      for (var offset = 1; offset <= 5; offset++) {
        next.add((
          counter + offset,
          generateHotp(
            secret: secret,
            counter: counter + offset,
            digits: _digits,
            algorithm: _algorithm,
          ),
        ));
      }
      _code = code;
      _nextCodes = next;
      _error = '';
    } on FormatException catch (error) {
      _code = '';
      _nextCodes = [];
      _error = 'Invalid secret: ${error.message}';
    } on ArgumentError catch (error) {
      _code = '';
      _nextCodes = [];
      _error = 'Invalid option: ${error.message}';
    } catch (error) {
      _code = '';
      _nextCodes = [];
      _error = 'Error: $error';
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final report = _code.isEmpty
        ? ''
        : [
            'HOTP: $_code',
            for (final entry in _nextCodes) 'Counter ${entry.$1}: ${entry.$2}',
          ].join('\n');
    return Scaffold(
      appBar: AppBar(
        title: const Text('HOTP Generator'),
        actions: [
          if (report.isNotEmpty) CopyButton(text: report, label: 'Codes'),
        ],
      ),
      body: Column(
        children: [
          Expanded(
            child: ListView(
              padding: const EdgeInsets.all(16),
              children: [
                Text(
                  'Generate RFC 4226 HMAC-based one-time passwords from a '
                  'Base32 secret and event counter. Codes change only when the '
                  'counter increments.',
                  style: theme.textTheme.bodyMedium,
                ),
                const SizedBox(height: 16),
                TextField(
                  controller: _secretController,
                  onChanged: (_) => setState(_recompute),
                  style: const TextStyle(fontFamily: 'monospace'),
                  decoration: const InputDecoration(
                    labelText: 'Base32 secret',
                    hintText: 'GEZDGNBVGY3TQOJQGEZDGNBVGY3TQOJQ',
                    border: OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: _counterController,
                        keyboardType: TextInputType.number,
                        onChanged: (_) => setState(_recompute),
                        decoration: const InputDecoration(
                          labelText: 'Counter',
                          border: OutlineInputBorder(),
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: DropdownButtonFormField<int>(
                        initialValue: _digits,
                        isExpanded: true,
                        decoration: const InputDecoration(
                          labelText: 'Digits',
                          border: OutlineInputBorder(),
                        ),
                        items: [
                          for (final digits in const [6, 7, 8, 9, 10])
                            DropdownMenuItem(
                              value: digits,
                              child: Text('$digits'),
                            ),
                        ],
                        onChanged: (value) => setState(() {
                          _digits = value ?? 6;
                          _recompute();
                        }),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                DropdownButtonFormField<HotpAlgorithm>(
                  initialValue: _algorithm,
                  isExpanded: true,
                  decoration: const InputDecoration(
                    labelText: 'Algorithm',
                    border: OutlineInputBorder(),
                  ),
                  items: [
                    for (final algorithm in HotpAlgorithm.values)
                      DropdownMenuItem(
                        value: algorithm,
                        child: Text(algorithm.label),
                      ),
                  ],
                  onChanged: (value) => setState(() {
                    _algorithm = value ?? HotpAlgorithm.sha1;
                    _recompute();
                  }),
                ),
                if (_error.isNotEmpty) ...[
                  const SizedBox(height: 12),
                  Text(
                    _error,
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: Colors.red,
                    ),
                  ),
                ],
                if (_code.isNotEmpty) ...[
                  const SizedBox(height: 16),
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(12),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Text(
                            'HOTP code',
                            style: theme.textTheme.titleSmall?.copyWith(
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          const SizedBox(height: 8),
                          SelectableText(
                            _code,
                            style: theme.textTheme.headlineMedium?.copyWith(
                              fontFamily: 'monospace',
                              fontWeight: FontWeight.w700,
                              letterSpacing: 4,
                            ),
                          ),
                          const SizedBox(height: 14),
                          Text(
                            'Next codes',
                            style: theme.textTheme.labelMedium,
                          ),
                          const SizedBox(height: 4),
                          for (final entry in _nextCodes)
                            _HotpRow(counter: entry.$1, code: entry.$2),
                        ],
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),
          ToolStatusBar(
            info: [
              _algorithm.label,
              _code.isEmpty ? 'Ready' : '$_digits digits',
            ],
          ),
        ],
      ),
    );
  }
}

class _HotpRow extends StatelessWidget {
  const _HotpRow({required this.counter, required this.code});

  final int counter;
  final String code;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 2),
      child: Row(
        children: [
          Expanded(
            child: Text(
              'Counter $counter',
              style: theme.textTheme.bodySmall?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
          ),
          SelectableText(
            code,
            style: theme.textTheme.bodyMedium?.copyWith(
              fontFamily: 'monospace',
            ),
          ),
        ],
      ),
    );
  }
}
