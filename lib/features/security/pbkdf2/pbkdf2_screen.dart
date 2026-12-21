import 'dart:convert';
import 'dart:typed_data';

import 'package:crypto/crypto.dart';
import 'package:flutter/material.dart';

import '../../../core/widgets/shared_widgets.dart';

enum Pbkdf2Algorithm { sha1, sha256, sha512 }

extension Pbkdf2AlgorithmInfo on Pbkdf2Algorithm {
  String get label => switch (this) {
    Pbkdf2Algorithm.sha1 => 'SHA-1',
    Pbkdf2Algorithm.sha256 => 'SHA-256',
    Pbkdf2Algorithm.sha512 => 'SHA-512',
  };

  Hash get hash => switch (this) {
    Pbkdf2Algorithm.sha1 => sha1,
    Pbkdf2Algorithm.sha256 => sha256,
    Pbkdf2Algorithm.sha512 => sha512,
  };
}

void _validatePbkdf2Parameters({
  required List<int> password,
  required List<int> salt,
  required int iterations,
  required int keyLengthBytes,
}) {
  if (password.isEmpty) {
    throw ArgumentError('Password cannot be empty.');
  }
  if (salt.isEmpty) {
    throw ArgumentError('Salt cannot be empty.');
  }
  if (iterations < 1 || iterations > 10000000) {
    throw ArgumentError('Iterations must be between 1 and 10000000.');
  }
  if (keyLengthBytes < 1 || keyLengthBytes > 1024) {
    throw ArgumentError('Key length must be between 1 and 1024 bytes.');
  }
}

/// Derives a key with PBKDF2-HMAC from raw password and salt bytes.
List<int> derivePbkdf2KeyBytes({
  required List<int> password,
  required List<int> salt,
  int iterations = 100000,
  int keyLengthBytes = 32,
  Pbkdf2Algorithm algorithm = Pbkdf2Algorithm.sha256,
}) {
  _validatePbkdf2Parameters(
    password: password,
    salt: salt,
    iterations: iterations,
    keyLengthBytes: keyLengthBytes,
  );
  final hash = algorithm.hash;
  final hmac = Hmac(hash, password);
  final hashLength = hmac.convert(const []).bytes.length;
  final blockCount = (keyLengthBytes + hashLength - 1) ~/ hashLength;
  final output = <int>[];
  for (var block = 1; block <= blockCount; block++) {
    final blockIndex = Uint8List(4);
    blockIndex[0] = (block >> 24) & 0xFF;
    blockIndex[1] = (block >> 16) & 0xFF;
    blockIndex[2] = (block >> 8) & 0xFF;
    blockIndex[3] = block & 0xFF;
    var u = hmac.convert([...salt, ...blockIndex]).bytes;
    final combined = List<int>.from(u);
    for (var iteration = 1; iteration < iterations; iteration++) {
      u = hmac.convert(u).bytes;
      for (var index = 0; index < combined.length; index++) {
        combined[index] ^= u[index];
      }
    }
    output.addAll(combined);
  }
  return output.sublist(0, keyLengthBytes);
}

/// Derives a key with PBKDF2-HMAC from UTF-8 encoded password and salt.
List<int> derivePbkdf2Key({
  required String password,
  required String salt,
  int iterations = 100000,
  int keyLengthBytes = 32,
  Pbkdf2Algorithm algorithm = Pbkdf2Algorithm.sha256,
}) {
  return derivePbkdf2KeyBytes(
    password: utf8.encode(password),
    salt: utf8.encode(salt),
    iterations: iterations,
    keyLengthBytes: keyLengthBytes,
    algorithm: algorithm,
  );
}

String _toHex(List<int> bytes) =>
    bytes.map((byte) => byte.toRadixString(16).padLeft(2, '0')).join();

List<int> _parseHexSalt(String input) {
  var value = input.trim();
  if (value.toLowerCase().startsWith('0x')) value = value.substring(2);
  value = value.replaceAll(RegExp(r'\s+'), '');
  if (value.isEmpty) {
    throw const FormatException('Salt cannot be empty.');
  }
  if (value.length.isOdd || !RegExp(r'^[0-9a-fA-F]+$').hasMatch(value)) {
    throw const FormatException(
      'Hex salt must contain an even number of hexadecimal characters.',
    );
  }
  return [
    for (var index = 0; index < value.length; index += 2)
      int.parse(value.substring(index, index + 2), radix: 16),
  ];
}

class Pbkdf2Screen extends StatefulWidget {
  const Pbkdf2Screen({super.key});

  @override
  State<Pbkdf2Screen> createState() => _Pbkdf2ScreenState();
}

class _Pbkdf2ScreenState extends State<Pbkdf2Screen> {
  final _passwordController = TextEditingController();
  final _saltController = TextEditingController();
  final _iterationsController = TextEditingController(text: '100000');
  final _keyLengthController = TextEditingController(text: '32');
  Pbkdf2Algorithm _algorithm = Pbkdf2Algorithm.sha256;
  String _saltFormat = 'utf8';
  String _hex = '';
  String _base64 = '';
  int _keyLength = 0;
  bool _obscurePassword = true;
  bool _isProcessing = false;
  String _error = '';

  @override
  void dispose() {
    _passwordController.dispose();
    _saltController.dispose();
    _iterationsController.dispose();
    _keyLengthController.dispose();
    super.dispose();
  }

  void _clearError() {
    if (_error.isNotEmpty) setState(() => _error = '');
  }

  Future<void> _derive() async {
    if (_isProcessing) return;
    final password = _passwordController.text;
    final saltText = _saltController.text;
    final iterations = int.tryParse(_iterationsController.text.trim());
    final keyLength = int.tryParse(_keyLengthController.text.trim());
    if (password.isEmpty) {
      setState(() => _error = 'Enter a password.');
      return;
    }
    if (iterations == null) {
      setState(() => _error = 'Enter valid iteration count.');
      return;
    }
    if (keyLength == null) {
      setState(() => _error = 'Enter a valid key length in bytes.');
      return;
    }
    List<int> saltBytes;
    try {
      saltBytes = _saltFormat == 'hex'
          ? _parseHexSalt(saltText)
          : utf8.encode(saltText);
    } on FormatException catch (error) {
      setState(() => _error = error.message);
      return;
    }
    setState(() {
      _isProcessing = true;
      _error = '';
    });
    await Future<void>.delayed(Duration.zero);
    try {
      final derived = derivePbkdf2KeyBytes(
        password: utf8.encode(password),
        salt: saltBytes,
        iterations: iterations,
        keyLengthBytes: keyLength,
        algorithm: _algorithm,
      );
      if (!mounted) return;
      setState(() {
        _hex = _toHex(derived);
        _base64 = base64.encode(derived);
        _keyLength = derived.length;
      });
    } on ArgumentError catch (error) {
      if (mounted) setState(() => _error = '${error.message}');
    } catch (error) {
      if (mounted) setState(() => _error = 'Error: $error');
    } finally {
      if (mounted) setState(() => _isProcessing = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(
        title: const Text('PBKDF2 Key Derivation'),
        actions: [
          if (_hex.isNotEmpty) CopyButton(text: _hex, label: 'Copy Hex'),
        ],
      ),
      body: Column(
        children: [
          Expanded(
            child: ListView(
              padding: const EdgeInsets.all(16),
              children: [
                Text(
                  'Derive a cryptographic key from a password and salt using '
                  'PBKDF2-HMAC. Increase iterations for stronger resistance to '
                  'brute-force guessing.',
                  style: theme.textTheme.bodyMedium,
                ),
                const SizedBox(height: 16),
                TextField(
                  controller: _passwordController,
                  obscureText: _obscurePassword,
                  onChanged: (_) => _clearError(),
                  decoration: InputDecoration(
                    labelText: 'Password',
                    border: const OutlineInputBorder(),
                    suffixIcon: IconButton(
                      tooltip: _obscurePassword
                          ? 'Show password'
                          : 'Hide password',
                      icon: Icon(
                        _obscurePassword
                            ? Icons.visibility_outlined
                            : Icons.visibility_off_outlined,
                      ),
                      onPressed: () =>
                          setState(() => _obscurePassword = !_obscurePassword),
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: _saltController,
                  onChanged: (_) => _clearError(),
                  decoration: const InputDecoration(
                    labelText: 'Salt',
                    hintText: 'Salt text or hex bytes',
                    border: OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: DropdownButtonFormField<Pbkdf2Algorithm>(
                        initialValue: _algorithm,
                        isExpanded: true,
                        decoration: const InputDecoration(
                          labelText: 'Hash algorithm',
                          border: OutlineInputBorder(),
                        ),
                        items: [
                          for (final algorithm in Pbkdf2Algorithm.values)
                            DropdownMenuItem(
                              value: algorithm,
                              child: Text(algorithm.label),
                            ),
                        ],
                        onChanged: (value) => setState(() {
                          _algorithm = value ?? Pbkdf2Algorithm.sha256;
                          _error = '';
                        }),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: DropdownButtonFormField<String>(
                        initialValue: _saltFormat,
                        isExpanded: true,
                        decoration: const InputDecoration(
                          labelText: 'Salt encoding',
                          border: OutlineInputBorder(),
                        ),
                        items: const [
                          DropdownMenuItem(
                            value: 'utf8',
                            child: Text('UTF-8 text'),
                          ),
                          DropdownMenuItem(value: 'hex', child: Text('Hex')),
                        ],
                        onChanged: (value) => setState(() {
                          _saltFormat = value ?? 'utf8';
                          _error = '';
                        }),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: _iterationsController,
                        keyboardType: TextInputType.number,
                        onChanged: (_) => _clearError(),
                        decoration: const InputDecoration(
                          labelText: 'Iterations',
                          border: OutlineInputBorder(),
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: TextField(
                        controller: _keyLengthController,
                        keyboardType: TextInputType.number,
                        onChanged: (_) => _clearError(),
                        decoration: const InputDecoration(
                          labelText: 'Key length (bytes)',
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
                      color: Colors.red,
                    ),
                  ),
                ],
                const SizedBox(height: 16),
                FilledButton.icon(
                  onPressed: _isProcessing ? null : _derive,
                  icon: _isProcessing
                      ? const SizedBox(
                          width: 16,
                          height: 16,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Icon(Icons.lock_outline),
                  label: const Text('Derive Key'),
                ),
                if (_hex.isNotEmpty) ...[
                  const SizedBox(height: 16),
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(12),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Text(
                            'Derived key',
                            style: theme.textTheme.titleSmall?.copyWith(
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          const SizedBox(height: 8),
                          Text('Hex', style: theme.textTheme.labelMedium),
                          SelectableText(_hex),
                          const SizedBox(height: 10),
                          Text('Base64', style: theme.textTheme.labelMedium),
                          SelectableText(_base64),
                          const SizedBox(height: 12),
                          Wrap(
                            spacing: 8,
                            runSpacing: 8,
                            children: [
                              CopyButton(text: _hex, label: 'Copy Hex'),
                              CopyButton(text: _base64, label: 'Copy Base64'),
                            ],
                          ),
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
              'PBKDF2-${_algorithm.label}',
              if (_hex.isNotEmpty) '$_keyLength bytes derived' else 'Ready',
            ],
          ),
        ],
      ),
    );
  }
}
