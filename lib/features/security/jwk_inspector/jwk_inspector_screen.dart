import 'dart:convert';

import 'package:crypto/crypto.dart';
import 'package:flutter/material.dart';

import '../../../core/widgets/shared_widgets.dart';

class JwkInspection {
  const JwkInspection({
    required this.kty,
    required this.kid,
    required this.use,
    required this.alg,
    required this.crv,
    required this.keyBits,
    required this.hasPrivateMaterial,
    required this.keyOps,
    required this.canonicalJson,
    required this.thumbprint,
  });

  final String kty;
  final String? kid;
  final String? use;
  final String? alg;
  final String? crv;
  final int keyBits;
  final bool hasPrivateMaterial;
  final List<String> keyOps;
  final String canonicalJson;
  final String thumbprint;

  String get keySizeLabel => '$keyBits bits';
}

String _requireString(Map<String, dynamic> json, String member, String kty) {
  final value = json[member];
  if (value is! String || value.isEmpty) {
    throw FormatException(
      'JWK $kty key is missing required string member "$member".',
    );
  }
  return value;
}

String? _optionalString(Map<String, dynamic> json, String member) {
  final value = json[member];
  if (value == null) return null;
  if (value is! String) {
    throw FormatException('JWK member "$member" must be a string.');
  }
  return value.isEmpty ? null : value;
}

List<int> _decodeBase64UrlMember(
  Map<String, dynamic> json,
  String member,
  String kty,
) {
  final value = _requireString(json, member, kty);
  final List<int> bytes;
  try {
    bytes = base64Url.decode(base64Url.normalize(value));
  } on FormatException {
    throw FormatException('JWK member "$member" is not valid base64url.');
  }
  if (bytes.isEmpty) {
    throw FormatException('JWK member "$member" must not be empty.');
  }
  return bytes;
}

int _modulusBits(List<int> bytes) {
  var start = 0;
  while (start < bytes.length && bytes[start] == 0) {
    start++;
  }
  if (start == bytes.length) {
    throw const FormatException('JWK RSA modulus "n" must not be zero.');
  }
  return (bytes.length - start - 1) * 8 + bytes[start].bitLength;
}

/// Inspects a JSON Web Key and computes its RFC 7638 SHA-256 thumbprint.
JwkInspection inspectJwk(String jsonText) {
  if (jsonText.length > 500000) {
    throw ArgumentError('JWK input must be at most 500000 characters.');
  }
  final Object? decoded;
  try {
    decoded = jsonDecode(jsonText);
  } on FormatException catch (caught) {
    throw FormatException('Invalid JSON: ${caught.message}');
  }
  if (decoded is! Map<String, dynamic>) {
    throw const FormatException('JWK must be a JSON object.');
  }
  final Map<String, dynamic> jwk = decoded;
  final ktyRaw = jwk['kty'];
  if (ktyRaw is! String || ktyRaw.isEmpty) {
    throw const FormatException('JWK is missing required string member "kty".');
  }
  final kty = ktyRaw;
  var canonicalMembers = const <String>[];
  var keyBits = 0;
  var hasPrivateMaterial = false;
  String? crv;
  switch (kty) {
    case 'RSA':
      canonicalMembers = const ['e', 'kty', 'n'];
      final nBytes = _decodeBase64UrlMember(jwk, 'n', kty);
      _decodeBase64UrlMember(jwk, 'e', kty);
      keyBits = _modulusBits(nBytes);
      hasPrivateMaterial = const [
        'd',
        'p',
        'q',
        'dp',
        'dq',
        'qi',
      ].any((member) => jwk[member] != null);
    case 'EC':
      canonicalMembers = const ['crv', 'kty', 'x', 'y'];
      crv = _requireString(jwk, 'crv', kty);
      final xBytes = _decodeBase64UrlMember(jwk, 'x', kty);
      _decodeBase64UrlMember(jwk, 'y', kty);
      keyBits = switch (crv) {
        'P-256' || 'secp256k1' => 256,
        'P-384' => 384,
        'P-521' => 521,
        _ => xBytes.length * 8,
      };
      hasPrivateMaterial = jwk['d'] != null;
    case 'OKP':
      canonicalMembers = const ['crv', 'kty', 'x'];
      crv = _requireString(jwk, 'crv', kty);
      final xBytes = _decodeBase64UrlMember(jwk, 'x', kty);
      keyBits = switch (crv) {
        'Ed25519' || 'X25519' => 256,
        'Ed448' => 456,
        'X448' => 448,
        _ => xBytes.length * 8,
      };
      hasPrivateMaterial = jwk['d'] != null;
    case 'oct':
      canonicalMembers = const ['k', 'kty'];
      final keyBytes = _decodeBase64UrlMember(jwk, 'k', kty);
      keyBits = keyBytes.length * 8;
      hasPrivateMaterial = true;
    default:
      throw FormatException(
        'Unsupported JWK key type "$kty". Supported: RSA, EC, OKP, oct.',
      );
  }
  final canonical = <String, String>{};
  for (final member in canonicalMembers) {
    canonical[member] = member == 'kty'
        ? kty
        : _requireString(jwk, member, kty);
  }
  final canonicalJson = jsonEncode(canonical);
  final digest = sha256.convert(utf8.encode(canonicalJson)).bytes;
  final thumbprint = base64Url.encode(digest).replaceAll('=', '');
  final opsRaw = jwk['key_ops'];
  var keyOps = const <String>[];
  if (opsRaw != null) {
    if (opsRaw is! List) {
      throw const FormatException(
        'JWK member "key_ops" must be an array of strings.',
      );
    }
    keyOps = [
      for (final operation in opsRaw)
        if (operation is String)
          operation
        else
          throw const FormatException(
            'JWK member "key_ops" must be an array of strings.',
          ),
    ];
  }
  return JwkInspection(
    kty: kty,
    kid: _optionalString(jwk, 'kid'),
    use: _optionalString(jwk, 'use'),
    alg: _optionalString(jwk, 'alg'),
    crv: crv,
    keyBits: keyBits,
    hasPrivateMaterial: hasPrivateMaterial,
    keyOps: keyOps,
    canonicalJson: canonicalJson,
    thumbprint: thumbprint,
  );
}

const String _defaultJwk = r'''{
  "kty": "RSA",
  "n": "0vx7agoebGcQSuuPiLJXZptN9nndrQmbXEps2aiAFbWhM78LhWx4cbbfAAtVT86zwu1RK7aPFFxuhDR1L6tSoc_BJECPebWKRXjBZCiFV4n3oknjhMstn64tZ_2W-5JsGY4Hc5n9yBXArwl93lqt7_RN5w6Cf0h4QyQ5v-65YGjQR0_FDW2QvzqY368QQMicAtaSqzs8KJZgnYb9c7d0zgdAZHzu6qMQvRL5hajrn1n91CbOpbISD08qNLyrdkt-bFTWhAI4vMQFh6WeZu0fM4lFd2NcRwr3XPksINHaQ-G_xBniIqbw0Ls1jF44-csFCur-kEgU8awapJzKnqDKgw",
  "e": "AQAB",
  "alg": "RS256",
  "kid": "2011-04-29"
}''';

class JwkInspectorScreen extends StatefulWidget {
  const JwkInspectorScreen({super.key});

  @override
  State<JwkInspectorScreen> createState() => _JwkInspectorScreenState();
}

class _JwkInspectorScreenState extends State<JwkInspectorScreen> {
  final _controller = TextEditingController(text: _defaultJwk);

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    JwkInspection? inspection;
    var error = '';
    if (_controller.text.trim().isNotEmpty) {
      try {
        inspection = inspectJwk(_controller.text);
      } on FormatException catch (caught) {
        error = caught.message;
      } on ArgumentError catch (caught) {
        error = '${caught.message}';
      }
    }
    final info = inspection;
    return Scaffold(
      appBar: AppBar(title: const Text('JWK Inspector')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text(
            'Inspect JSON Web Key metadata, validate key material, and '
            'compute the RFC 7638 SHA-256 thumbprint.',
            style: theme.textTheme.bodyMedium,
          ),
          const SizedBox(height: 16),
          TextField(
            controller: _controller,
            minLines: 8,
            maxLines: 12,
            onChanged: (_) => setState(() {}),
            style: const TextStyle(fontFamily: 'monospace', fontSize: 12),
            decoration: const InputDecoration(
              labelText: 'JWK JSON input',
              helperText: 'Supports RSA, EC, OKP, and symmetric oct keys.',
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
                          'JWK details',
                          style: theme.textTheme.titleSmall?.copyWith(
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                      CopyButton(text: info?.thumbprint ?? ''),
                    ],
                  ),
                  const SizedBox(height: 8),
                  if (info != null) ...[
                    _detailRow(theme, 'Key type', info.kty),
                    if (info.kid != null)
                      _detailRow(theme, 'Key ID', info.kid!),
                    if (info.use != null) _detailRow(theme, 'Use', info.use!),
                    if (info.alg != null)
                      _detailRow(theme, 'Algorithm', info.alg!),
                    if (info.crv != null) _detailRow(theme, 'Curve', info.crv!),
                    _detailRow(theme, 'Key size', info.keySizeLabel),
                    _detailRow(
                      theme,
                      'Private / secret material',
                      info.hasPrivateMaterial ? 'Yes' : 'No',
                    ),
                    if (info.keyOps.isNotEmpty)
                      _detailRow(
                        theme,
                        'Key operations',
                        info.keyOps.join(', '),
                      ),
                    _detailRow(
                      theme,
                      'JWK thumbprint (SHA-256)',
                      info.thumbprint,
                    ),
                  ] else
                    Text(
                      'Enter a JWK JSON object to inspect.',
                      style: theme.textTheme.bodyMedium,
                    ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _detailRow(ThemeData theme, String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 150,
            child: Text(
              label,
              style: theme.textTheme.bodySmall?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
          ),
          Expanded(
            child: Text(
              value,
              style: theme.textTheme.bodyMedium?.copyWith(
                fontFamily: 'monospace',
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
