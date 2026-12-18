import 'dart:convert';

import 'package:crypto/crypto.dart';
import 'package:flutter/material.dart';

import '../../../core/widgets/shared_widgets.dart';

class StringHasherScreen extends StatefulWidget {
  const StringHasherScreen({super.key});

  @override
  State<StringHasherScreen> createState() => _StringHasherScreenState();
}

class _StringHasherScreenState extends State<StringHasherScreen> {
  static const List<String> _algorithms = [
    'MD5',
    'SHA-1',
    'SHA-224',
    'SHA-256',
    'SHA-384',
    'SHA-512',
  ];

  String _input = '';
  String _selected = 'SHA-256';
  final _secretController = TextEditingController();
  final _compareController = TextEditingController();

  @override
  void dispose() {
    _secretController.dispose();
    _compareController.dispose();
    super.dispose();
  }

  Hash _hashFor(String algorithm) {
    switch (algorithm) {
      case 'MD5':
        return md5;
      case 'SHA-1':
        return sha1;
      case 'SHA-224':
        return sha224;
      case 'SHA-256':
        return sha256;
      case 'SHA-384':
        return sha384;
      case 'SHA-512':
        return sha512;
      default:
        return sha256;
    }
  }

  String _hash() {
    if (_input.isEmpty) return '';
    final hash = _hashFor(_selected);
    final bytes = utf8.encode(_input);
    final secret = _secretController.text;
    final digest = secret.isEmpty
        ? hash.convert(bytes)
        : Hmac(hash, utf8.encode(secret)).convert(bytes);
    return digest.toString();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final hash = _hash();
    final compare = _compareController.text.trim().toLowerCase();
    final matches = compare.isEmpty || hash.isEmpty
        ? null
        : compare == hash.toLowerCase();

    return Scaffold(
      appBar: AppBar(
        title: const Text('String Hasher'),
        actions: [
          if (hash.isNotEmpty) CopyButton(text: hash, label: 'Copy Hash'),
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
                        'Text',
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
                        onChanged: (value) => setState(() => _input = value),
                        hint: 'Enter text to hash...',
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
                    child: Column(
                      children: [
                        DropdownButtonFormField<String>(
                          initialValue: _selected,
                          isExpanded: true,
                          decoration: const InputDecoration(
                            labelText: 'Algorithm',
                            border: OutlineInputBorder(),
                            contentPadding: EdgeInsets.all(12),
                          ),
                          onChanged: (value) {
                            if (value == null) return;
                            setState(() => _selected = value);
                          },
                          items: [
                            for (final algorithm in _algorithms)
                              DropdownMenuItem(
                                value: algorithm,
                                child: Text(algorithm),
                              ),
                          ],
                        ),
                        const SizedBox(height: 12),
                        TextField(
                          controller: _secretController,
                          onChanged: (_) => setState(() {}),
                          decoration: const InputDecoration(
                            labelText: 'HMAC secret (optional)',
                            border: OutlineInputBorder(),
                            contentPadding: EdgeInsets.all(12),
                          ),
                        ),
                        const SizedBox(height: 12),
                        TextField(
                          controller: _compareController,
                          onChanged: (_) => setState(() {}),
                          style: const TextStyle(fontFamily: 'monospace'),
                          decoration: InputDecoration(
                            labelText: 'Compare digest (optional)',
                            border: const OutlineInputBorder(),
                            contentPadding: const EdgeInsets.all(12),
                            suffixIcon: matches == null
                                ? null
                                : Icon(
                                    matches ? Icons.check_circle : Icons.cancel,
                                    color: matches ? Colors.green : Colors.red,
                                  ),
                            helperText: matches == null
                                ? null
                                : matches
                                ? 'Digests match'
                                : 'Digests do not match',
                          ),
                        ),
                      ],
                    ),
                  ),
                  Expanded(
                    child: Padding(
                      padding: const EdgeInsets.all(12),
                      child: ThemedCodeEditor(
                        initialValue: hash,
                        onChanged: (_) {},
                        readOnly: true,
                        hint: 'Digest output',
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
              '${utf8.encode(_input).length} bytes',
              _selected,
              if (_secretController.text.isNotEmpty) 'HMAC enabled',
              if (matches != null)
                matches ? 'Digest matches' : 'Digest mismatch',
            ],
          ),
        ],
      ),
    );
  }
}
