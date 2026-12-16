import 'dart:convert';

import 'package:crypto/crypto.dart';
import 'package:flutter/material.dart';

import '../../../core/widgets/shared_widgets.dart';

class CryptoHasherScreen extends StatefulWidget {
  const CryptoHasherScreen({super.key});

  @override
  State<CryptoHasherScreen> createState() => _CryptoHasherScreenState();
}

class _CryptoHasherScreenState extends State<CryptoHasherScreen> {
  String _input = '';
  final Set<String> _selected = {'SHA-256'};

  static const List<String> _algorithms = [
    'MD5',
    'SHA-1',
    'SHA-256',
    'SHA-512',
  ];

  Digest _digest(String algo, List<int> bytes) {
    switch (algo) {
      case 'MD5':
        return md5.convert(bytes);
      case 'SHA-1':
        return sha1.convert(bytes);
      case 'SHA-256':
        return sha256.convert(bytes);
      case 'SHA-512':
        return sha512.convert(bytes);
      default:
        return sha256.convert(bytes);
    }
  }

  String get _output {
    final bytes = utf8.encode(_input);
    final buf = StringBuffer();
    for (final algo in _algorithms) {
      if (_selected.contains(algo)) {
        buf.writeln('$algo: ${_digest(algo, bytes)}');
      }
    }
    return buf.toString().trim();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Crypto Hasher'),
        actions: [
          if (_output.isNotEmpty)
            CopyButton(text: _output, label: 'Copy'),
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
                    child: Text(
                      'Input',
                      style: theme.textTheme.titleSmall
                          ?.copyWith(fontWeight: FontWeight.w700),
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
                    child: Wrap(
                      spacing: 8,
                      children: [
                        for (final algo in _algorithms)
                          FilterChip(
                            label: Text(algo),
                            selected: _selected.contains(algo),
                            onSelected: (value) => setState(() {
                              if (value) {
                                _selected.add(algo);
                              } else if (_selected.length > 1) {
                                _selected.remove(algo);
                              }
                            }),
                          ),
                      ],
                    ),
                  ),
                  Expanded(
                    child: Padding(
                      padding: const EdgeInsets.all(12),
                      child: ThemedCodeEditor(
                        initialValue: _output,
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
          ToolStatusBar(info: [
            '${_input.length} bytes',
            _selected.join(', '),
          ]),
        ],
      ),
    );
  }
}
