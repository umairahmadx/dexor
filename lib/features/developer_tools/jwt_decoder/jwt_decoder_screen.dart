import 'dart:convert';

import 'package:crypto/crypto.dart';
import 'package:flutter/material.dart';

import '../../../core/widgets/shared_widgets.dart';

class JwtDecoderScreen extends StatefulWidget {
  const JwtDecoderScreen({super.key});

  @override
  State<JwtDecoderScreen> createState() => _JwtDecoderScreenState();
}

class _JwtDecoderScreenState extends State<JwtDecoderScreen> {
  final _tokenController = TextEditingController();
  final _secretController = TextEditingController();

  String _header = '';
  String _payload = '';
  String _signature = '';
  String _signatureHex = '';
  String _error = '';
  String _alg = '';
  String _typ = '';
  String _verifyMessage = '';
  bool? _signatureValid;
  Map<String, dynamic> _payloadMap = const {};
  bool _isValid = false;

  @override
  void dispose() {
    _tokenController.dispose();
    _secretController.dispose();
    super.dispose();
  }

  void _reset({String error = ''}) {
    setState(() {
      _isValid = false;
      _error = error;
      _header = '';
      _payload = '';
      _signature = '';
      _signatureHex = '';
      _alg = '';
      _typ = '';
      _verifyMessage = '';
      _signatureValid = null;
      _payloadMap = const {};
    });
  }

  ({String message, bool? valid}) _verifyHsSignature(
    List<String> parts,
    String alg,
    String secret,
  ) {
    final Hash? hash = switch (alg) {
      'HS256' => sha256,
      'HS384' => sha384,
      'HS512' => sha512,
      _ => null,
    };
    if (hash == null) {
      return (
        message: 'Verification is only available for HS256, HS384 and HS512.',
        valid: null,
      );
    }
    final signingInput = '${parts[0]}.${parts[1]}';
    final expected = base64Url
        .encode(
          Hmac(
            hash,
            utf8.encode(secret),
          ).convert(utf8.encode(signingInput)).bytes,
        )
        .replaceAll('=', '');
    if (expected == parts[2].replaceAll('=', '')) {
      return (message: 'Signature verified with HS secret.', valid: true);
    }
    return (
      message: 'Signature does not match the provided secret.',
      valid: false,
    );
  }

  void _decode() {
    final trimmed = _tokenController.text.trim();
    if (trimmed.isEmpty) {
      _reset();
      return;
    }
    final parts = trimmed.split('.');
    if (parts.length != 3) {
      _reset(
        error:
            'JWT must have 3 dot-separated parts (header.payload.signature).',
      );
      return;
    }
    try {
      final headerJson = utf8.decode(
        base64Url.decode(base64Url.normalize(parts[0])),
      );
      final payloadJson = utf8.decode(
        base64Url.decode(base64Url.normalize(parts[1])),
      );
      final decodedHeader = jsonDecode(headerJson);
      final decodedPayload = jsonDecode(payloadJson);
      if (decodedHeader is! Map || decodedPayload is! Map) {
        throw const FormatException('Header and payload must be JSON objects.');
      }
      final headerMap = Map<String, dynamic>.from(decodedHeader);
      final payloadMap = Map<String, dynamic>.from(decodedPayload);
      const pretty = JsonEncoder.withIndent('  ');
      final signature = parts[2];
      var signatureHex = '';
      try {
        final sigBytes = base64Url.decode(base64Url.normalize(signature));
        signatureHex = sigBytes
            .map((b) => b.toRadixString(16).padLeft(2, '0'))
            .join(' ');
      } catch (_) {
        signatureHex = '';
      }
      final alg = headerMap['alg']?.toString() ?? '';
      String verifyMessage = '';
      bool? signatureValid;
      final secret = _secretController.text;
      if (secret.isNotEmpty) {
        final verified = _verifyHsSignature(parts, alg, secret);
        verifyMessage = verified.message;
        signatureValid = verified.valid;
      }
      setState(() {
        _isValid = true;
        _error = '';
        _header = pretty.convert(headerMap);
        _payload = pretty.convert(payloadMap);
        _signature = signature;
        _signatureHex = signatureHex;
        _alg = alg;
        _typ = headerMap['typ']?.toString() ?? '';
        _verifyMessage = verifyMessage;
        _signatureValid = signatureValid;
        _payloadMap = payloadMap;
      });
    } catch (e) {
      _reset(error: 'Invalid JWT: $e');
    }
  }

  void _loadSample() {
    const header = '{"alg":"HS256","typ":"JWT"}';
    final payload = jsonEncode({
      'sub': '1234567890',
      'name': 'Dexor Demo',
      'iat': DateTime.now().toUtc().millisecondsSinceEpoch ~/ 1000,
      'exp': DateTime.now().toUtc().millisecondsSinceEpoch ~/ 1000 + 3600,
    });
    final headerPart = base64Url
        .encode(utf8.encode(header))
        .replaceAll('=', '');
    final payloadPart = base64Url
        .encode(utf8.encode(payload))
        .replaceAll('=', '');
    const secret = 'dexor-demo-secret';
    final signature = base64Url
        .encode(
          Hmac(
            sha256,
            utf8.encode(secret),
          ).convert(utf8.encode('$headerPart.$payloadPart')).bytes,
        )
        .replaceAll('=', '');
    _tokenController.text = '$headerPart.$payloadPart.$signature';
    _secretController.text = secret;
    _decode();
  }

  String _formatEpoch(num value) {
    final millis = value.abs() >= 100000000000
        ? value.toInt()
        : (value * 1000).round();
    final dt = DateTime.fromMillisecondsSinceEpoch(millis, isUtc: true);
    return '${dt.toIso8601String()} UTC';
  }

  List<Widget> _claimRows(BuildContext context) {
    final theme = Theme.of(context);
    final rows = <Widget>[];
    final now = DateTime.now().toUtc();
    for (final claim in const ['iat', 'nbf', 'exp']) {
      final value = _payloadMap[claim];
      if (value is! num) continue;
      final millis = value.abs() >= 100000000000
          ? value.toInt()
          : (value * 1000).round();
      final dt = DateTime.fromMillisecondsSinceEpoch(millis, isUtc: true);
      var note = '';
      var color = theme.colorScheme.onSurface;
      if (claim == 'exp') {
        if (now.isAfter(dt)) {
          note = ' (expired)';
          color = Colors.red;
        } else {
          note = ' (valid)';
          color = Colors.green;
        }
      } else if (claim == 'nbf' && now.isBefore(dt)) {
        note = ' (not yet valid)';
        color = Colors.orange;
      }
      rows.add(
        Padding(
          padding: const EdgeInsets.only(bottom: 6),
          child: Text(
            '$claim: ${_formatEpoch(value)}$note',
            style: theme.textTheme.bodySmall?.copyWith(color: color),
          ),
        ),
      );
    }
    if (rows.isEmpty) {
      rows.add(const Text('No iat, nbf, or exp claims found.'));
    }
    return rows;
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(
        title: const Text('JWT Decoder'),
        actions: [
          IconButton(
            tooltip: 'Load sample token',
            onPressed: _loadSample,
            icon: const Icon(Icons.science_outlined),
          ),
          IconButton(
            tooltip: 'Clear',
            onPressed: () {
              _tokenController.clear();
              _secretController.clear();
              _reset();
            },
            icon: const Icon(Icons.clear_all),
          ),
          if (_isValid) CopyButton(text: _header, label: 'Copy header'),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          TextField(
            controller: _tokenController,
            onChanged: (_) => _decode(),
            minLines: 2,
            maxLines: 5,
            style: const TextStyle(fontFamily: 'monospace'),
            decoration: InputDecoration(
              labelText: 'JWT token',
              hintText: 'Paste JWT token...',
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
              ),
              contentPadding: const EdgeInsets.all(12),
            ),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _secretController,
            onChanged: (_) => _decode(),
            decoration: InputDecoration(
              labelText: 'HS secret (optional, for signature verification)',
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
              ),
              contentPadding: const EdgeInsets.all(12),
            ),
          ),
          const SizedBox(height: 16),
          if (_error.isNotEmpty)
            Card(
              color: Colors.red.withValues(alpha: 0.1),
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: Text(
                  _error,
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: Colors.red,
                  ),
                ),
              ),
            )
          else if (_isValid) ...[
            _JwtCard(title: 'Header', content: _header),
            _JwtCard(title: 'Payload', content: _payload),
            Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: Card(
                child: Padding(
                  padding: const EdgeInsets.all(12),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Claims',
                        style: theme.textTheme.titleSmall?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 8),
                      ..._claimRows(context),
                      if (_alg.isNotEmpty) ...[
                        const SizedBox(height: 6),
                        Text(
                          'Algorithm: $_alg${_typ.isNotEmpty ? ' · Type: $_typ' : ''}',
                          style: theme.textTheme.bodySmall,
                        ),
                      ],
                    ],
                  ),
                ),
              ),
            ),
            _JwtCard(
              title: 'Signature',
              content: _signatureHex.isEmpty
                  ? _signature
                  : 'base64url: $_signature\nhex: $_signatureHex',
            ),
            if (_secretController.text.isNotEmpty)
              Card(
                color: _signatureValid == true
                    ? Colors.green.withValues(alpha: 0.12)
                    : Colors.orange.withValues(alpha: 0.12),
                child: Padding(
                  padding: const EdgeInsets.all(12),
                  child: Row(
                    children: [
                      Icon(
                        _signatureValid == true
                            ? Icons.verified
                            : Icons.warning_amber_rounded,
                        color: _signatureValid == true
                            ? Colors.green
                            : Colors.orange,
                      ),
                      const SizedBox(width: 12),
                      Expanded(child: Text(_verifyMessage)),
                    ],
                  ),
                ),
              ),
          ] else
            Center(
              child: Text(
                'Enter a valid JWT token',
                style: theme.textTheme.bodyMedium,
              ),
            ),
        ],
      ),
    );
  }
}

class _JwtCard extends StatelessWidget {
  const _JwtCard({required this.title, required this.content});

  final String title;
  final String content;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Card(
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    title,
                    style: Theme.of(context).textTheme.titleSmall
                        ?.copyWith(fontWeight: FontWeight.w700),
                  ),
                  CopyButton(text: content, label: 'Copy'),
                ],
              ),
              const SizedBox(height: 8),
              SelectableText(
                content,
                style: Theme.of(context).textTheme.bodySmall
                    ?.copyWith(fontFamily: 'monospace'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
