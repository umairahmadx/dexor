import 'dart:convert';

import 'package:crypto/crypto.dart';
import 'package:flutter/material.dart';

import '../../../core/widgets/shared_widgets.dart';

enum JwtBuilderAlgorithm { hs256, hs384, hs512 }

extension JwtBuilderAlgorithmX on JwtBuilderAlgorithm {
  String get label => switch (this) {
    JwtBuilderAlgorithm.hs256 => 'HS256',
    JwtBuilderAlgorithm.hs384 => 'HS384',
    JwtBuilderAlgorithm.hs512 => 'HS512',
  };
}

String _base64UrlNoPadding(List<int> bytes) =>
    base64Url.encode(bytes).replaceAll('=', '');

/// Creates a compact HS-signed JWT from [payload] and [secret].
String buildJwt({
  required Map<String, dynamic> payload,
  required String secret,
  JwtBuilderAlgorithm algorithm = JwtBuilderAlgorithm.hs256,
  Map<String, dynamic>? header,
}) {
  if (secret.isEmpty) {
    throw ArgumentError.value(secret, 'secret', 'Secret must not be empty.');
  }
  final headerMap = <String, dynamic>{'alg': algorithm.label, 'typ': 'JWT'};
  if (header != null) {
    for (final entry in header.entries) {
      headerMap[entry.key] = entry.value;
    }
  }
  headerMap['alg'] = algorithm.label;
  final headerPart = _base64UrlNoPadding(utf8.encode(jsonEncode(headerMap)));
  final payloadPart = _base64UrlNoPadding(utf8.encode(jsonEncode(payload)));
  final signingInput = '$headerPart.$payloadPart';
  final digest = switch (algorithm) {
    JwtBuilderAlgorithm.hs256 => Hmac(sha256, utf8.encode(secret)),
    JwtBuilderAlgorithm.hs384 => Hmac(sha384, utf8.encode(secret)),
    JwtBuilderAlgorithm.hs512 => Hmac(sha512, utf8.encode(secret)),
  };
  final signature = _base64UrlNoPadding(
    digest.convert(utf8.encode(signingInput)).bytes,
  );
  return '$signingInput.$signature';
}

class JwtBuilderScreen extends StatefulWidget {
  const JwtBuilderScreen({super.key});

  @override
  State<JwtBuilderScreen> createState() => _JwtBuilderScreenState();
}

class _JwtBuilderScreenState extends State<JwtBuilderScreen> {
  final _payloadController = TextEditingController(
    text: '{\n  "sub": "1234567890",\n  "name": "Dexor Demo"\n}',
  );
  final _secretController = TextEditingController(text: 'dexor-demo-secret');
  JwtBuilderAlgorithm _algorithm = JwtBuilderAlgorithm.hs256;
  String _token = '';
  String _error = '';

  @override
  void initState() {
    super.initState();
    _build(update: false);
  }

  @override
  void dispose() {
    _payloadController.dispose();
    _secretController.dispose();
    super.dispose();
  }

  void _build({bool update = true}) {
    String token;
    String error;
    try {
      final dynamic decoded = jsonDecode(_payloadController.text);
      if (decoded is! Map) {
        throw const FormatException('Payload must be a JSON object.');
      }
      final payload = Map<String, dynamic>.from(decoded);
      token = buildJwt(
        payload: payload,
        secret: _secretController.text,
        algorithm: _algorithm,
      );
      error = '';
    } on FormatException catch (exception) {
      token = '';
      error = exception.message;
    } on ArgumentError catch (exception) {
      token = '';
      error = '${exception.message}';
    } catch (exception) {
      token = '';
      error = 'Invalid JSON payload: $exception';
    }
    if (update) {
      setState(() {
        _token = token;
        _error = error;
      });
    } else {
      _token = token;
      _error = error;
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(
        title: const Text('JWT Builder'),
        actions: [
          if (_token.isNotEmpty) CopyButton(text: _token, label: 'Copy'),
        ],
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(12, 10, 12, 0),
            child: Row(
              children: [
                Expanded(
                  child: DropdownButtonFormField<JwtBuilderAlgorithm>(
                    initialValue: _algorithm,
                    isExpanded: true,
                    decoration: const InputDecoration(
                      labelText: 'Algorithm',
                      border: OutlineInputBorder(),
                      isDense: true,
                    ),
                    items: [
                      for (final algorithm in JwtBuilderAlgorithm.values)
                        DropdownMenuItem(
                          value: algorithm,
                          child: Text(algorithm.label),
                        ),
                    ],
                    onChanged: (value) {
                      setState(
                        () => _algorithm = value ?? JwtBuilderAlgorithm.hs256,
                      );
                      _build();
                    },
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  flex: 2,
                  child: TextField(
                    controller: _secretController,
                    decoration: const InputDecoration(
                      labelText: 'Secret',
                      hintText: 'HMAC signing secret',
                      border: OutlineInputBorder(),
                      isDense: true,
                    ),
                    autocorrect: false,
                    enableSuggestions: false,
                    onChanged: (_) => _build(),
                  ),
                ),
              ],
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
                        'Payload (JSON)',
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
                        initialValue: _payloadController.text,
                        onChanged: (value) {
                          _payloadController.text = value;
                          _build();
                        },
                        hint: '{"sub":"1234567890","name":"Ada"}',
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
                        'Signed JWT',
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
                        initialValue: _token,
                        onChanged: (_) {},
                        readOnly: true,
                        hint: 'Signed token will appear here',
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
              _algorithm.label,
              if (_error.isNotEmpty) 'Error',
              if (_token.isNotEmpty) '${_token.length} chars',
            ],
          ),
        ],
      ),
    );
  }
}
