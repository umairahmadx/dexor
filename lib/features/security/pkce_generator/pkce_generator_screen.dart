import 'dart:convert';
import 'dart:math' as math;

import 'package:crypto/crypto.dart';
import 'package:flutter/material.dart';

import '../../../core/widgets/shared_widgets.dart';

const _pkceAlphabet =
    'ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789-._~';
final _pkceVerifierPattern = RegExp(r'^[A-Za-z0-9\-._~]+$');

class PkcePair {
  const PkcePair({
    required this.verifier,
    required this.challenge,
    required this.method,
    required this.state,
  });

  final String verifier;
  final String challenge;
  final String method;
  final String state;

  String get report => [
    'Code verifier: $verifier',
    'Code challenge: $challenge',
    'Challenge method: $method',
    'State: $state',
  ].join('\n');
}

void _validateVerifier(String verifier) {
  if (verifier.length < 43 ||
      verifier.length > 128 ||
      !_pkceVerifierPattern.hasMatch(verifier)) {
    throw ArgumentError(
      'Code verifier must be 43–128 unreserved characters '
      '(A-Z, a-z, 0-9, -, ., _, ~).',
    );
  }
}

/// Generates an RFC 7636 code verifier using [length] unreserved characters.
String generateCodeVerifier({int length = 64, math.Random? random}) {
  if (length < 43 || length > 128) {
    throw ArgumentError('Verifier length must be between 43 and 128.');
  }
  final rng = random ?? math.Random.secure();
  final buffer = StringBuffer();
  for (var index = 0; index < length; index++) {
    buffer.write(_pkceAlphabet[rng.nextInt(_pkceAlphabet.length)]);
  }
  return buffer.toString();
}

/// Generates an opaque OAuth state value using [byteLength] random bytes.
String generatePkceState({int byteLength = 32, math.Random? random}) {
  if (byteLength < 16 || byteLength > 128) {
    throw ArgumentError('State byte length must be between 16 and 128.');
  }
  final rng = random ?? math.Random.secure();
  final bytes = List<int>.generate(byteLength, (_) => rng.nextInt(256));
  return base64Url.encode(bytes).replaceAll('=', '');
}

/// Computes an S256 or plain PKCE code challenge for [verifier].
String pkceChallengeFor(String verifier, {String method = 'S256'}) {
  if (method != 'S256' && method != 'plain') {
    throw ArgumentError('Challenge method must be S256 or plain.');
  }
  _validateVerifier(verifier);
  if (method == 'plain') return verifier;
  final digest = sha256.convert(ascii.encode(verifier));
  return base64Url.encode(digest.bytes).replaceAll('=', '');
}

PkcePair generatePkce({
  int verifierLength = 64,
  String method = 'S256',
  math.Random? random,
}) {
  if (verifierLength < 43 || verifierLength > 128) {
    throw ArgumentError('Verifier length must be between 43 and 128.');
  }
  if (method != 'S256' && method != 'plain') {
    throw ArgumentError('Challenge method must be S256 or plain.');
  }
  final rng = random ?? math.Random.secure();
  final verifier = generateCodeVerifier(length: verifierLength, random: rng);
  final challenge = pkceChallengeFor(verifier, method: method);
  final state = generatePkceState(random: rng);
  return PkcePair(
    verifier: verifier,
    challenge: challenge,
    method: method,
    state: state,
  );
}

class PkceGeneratorScreen extends StatefulWidget {
  const PkceGeneratorScreen({super.key});

  @override
  State<PkceGeneratorScreen> createState() => _PkceGeneratorScreenState();
}

class _PkceGeneratorScreenState extends State<PkceGeneratorScreen> {
  final _lengthController = TextEditingController(text: '64');
  String _method = 'S256';
  late PkcePair _pair;
  String _error = '';

  @override
  void initState() {
    super.initState();
    _pair = generatePkce();
  }

  @override
  void dispose() {
    _lengthController.dispose();
    super.dispose();
  }

  void _generate() {
    final length = int.tryParse(_lengthController.text.trim());
    if (length == null || length < 43 || length > 128) {
      setState(() => _error = 'Enter a verifier length between 43 and 128.');
      return;
    }
    try {
      final pair = generatePkce(verifierLength: length, method: _method);
      setState(() {
        _pair = pair;
        _error = '';
      });
    } on ArgumentError catch (error) {
      setState(() => _error = '${error.message}');
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(
        title: const Text('OAuth PKCE Generator'),
        actions: [CopyButton(text: _pair.report, label: 'PKCE')],
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text(
            'Generate an RFC 7636 PKCE code verifier, S256/plain code '
            'challenge, and opaque OAuth state value locally.',
            style: theme.textTheme.bodyMedium,
          ),
          const SizedBox(height: 16),
          TextField(
            controller: _lengthController,
            keyboardType: TextInputType.number,
            onChanged: (_) {
              if (_error.isNotEmpty) setState(() => _error = '');
            },
            decoration: const InputDecoration(
              labelText: 'Verifier length',
              helperText: 'RFC 7636 allows 43–128 unreserved characters.',
              border: OutlineInputBorder(),
            ),
          ),
          const SizedBox(height: 12),
          DropdownButtonFormField<String>(
            initialValue: _method,
            decoration: const InputDecoration(
              labelText: 'Challenge method',
              border: OutlineInputBorder(),
            ),
            items: const [
              DropdownMenuItem(value: 'S256', child: Text('S256')),
              DropdownMenuItem(value: 'plain', child: Text('plain')),
            ],
            onChanged: (value) {
              setState(() => _method = value ?? 'S256');
              _generate();
            },
          ),
          const SizedBox(height: 16),
          if (_error.isNotEmpty)
            Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: Text(
                _error,
                style: theme.textTheme.bodySmall?.copyWith(color: Colors.red),
              ),
            ),
          FilledButton.icon(
            onPressed: _generate,
            icon: const Icon(Icons.refresh),
            label: const Text('Generate PKCE pair'),
          ),
          const SizedBox(height: 16),
          _PkceField(
            label: 'Code verifier',
            value: _pair.verifier,
            copyLabel: 'Copy verifier',
          ),
          _PkceField(
            label: 'Code challenge',
            value: _pair.challenge,
            copyLabel: 'Copy challenge',
          ),
          _PkceField(
            label: 'Challenge method',
            value: _pair.method,
            copyLabel: 'Copy method',
          ),
          _PkceField(
            label: 'State',
            value: _pair.state,
            copyLabel: 'Copy state',
          ),
        ],
      ),
    );
  }
}

class _PkceField extends StatelessWidget {
  const _PkceField({
    required this.label,
    required this.value,
    required this.copyLabel,
  });

  final String label;
  final String value;
  final String copyLabel;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  label,
                  style: theme.textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              CopyButton(text: value, label: copyLabel),
            ],
          ),
          const SizedBox(height: 6),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: theme.colorScheme.surfaceContainerHighest,
              borderRadius: BorderRadius.circular(8),
            ),
            child: SelectableText(
              value,
              style: const TextStyle(fontFamily: 'monospace', fontSize: 12),
            ),
          ),
        ],
      ),
    );
  }
}
