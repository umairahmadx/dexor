import 'dart:convert';

import 'package:crypto/crypto.dart';
import 'package:flutter/material.dart';

import '../../../core/widgets/shared_widgets.dart';

enum HmacAlgorithm { sha1, sha256, sha384, sha512 }

extension HmacAlgorithmInfo on HmacAlgorithm {
  String get label => switch (this) {
    HmacAlgorithm.sha1 => 'SHA-1',
    HmacAlgorithm.sha256 => 'SHA-256',
    HmacAlgorithm.sha384 => 'SHA-384',
    HmacAlgorithm.sha512 => 'SHA-512',
  };

  Hash get hash => switch (this) {
    HmacAlgorithm.sha1 => sha1,
    HmacAlgorithm.sha256 => sha256,
    HmacAlgorithm.sha384 => sha384,
    HmacAlgorithm.sha512 => sha512,
  };
}

/// Computes HMAC bytes for [message] with [key].
List<int> computeHmacBytes({
  required List<int> key,
  required List<int> message,
  HmacAlgorithm algorithm = HmacAlgorithm.sha256,
}) {
  if (key.isEmpty) {
    throw ArgumentError('Key cannot be empty.');
  }
  return Hmac(algorithm.hash, key).convert(message).bytes;
}

String encodeBytesHex(List<int> bytes) =>
    bytes.map((byte) => byte.toRadixString(16).padLeft(2, '0')).join();

List<int> _parseHexKey(String input) {
  var value = input.trim();
  if (value.toLowerCase().startsWith('0x')) value = value.substring(2);
  value = value.replaceAll(RegExp(r'\s+'), '');
  if (value.isEmpty) {
    throw const FormatException('Key cannot be empty.');
  }
  if (value.length.isOdd || !RegExp(r'^[0-9a-fA-F]+$').hasMatch(value)) {
    throw const FormatException(
      'Hex key must contain an even number of hexadecimal characters.',
    );
  }
  return [
    for (var index = 0; index < value.length; index += 2)
      int.parse(value.substring(index, index + 2), radix: 16),
  ];
}

class HmacScreen extends StatefulWidget {
  const HmacScreen({super.key});

  @override
  State<HmacScreen> createState() => _HmacScreenState();
}

class _HmacScreenState extends State<HmacScreen> {
  final _messageController = TextEditingController();
  final _keyController = TextEditingController();
  HmacAlgorithm _algorithm = HmacAlgorithm.sha256;
  String _keyFormat = 'text';
  String _hex = '';
  String _base64 = '';
  String _error = '';

  @override
  void dispose() {
    _messageController.dispose();
    _keyController.dispose();
    super.dispose();
  }

  void _recompute() {
    final keyText = _keyController.text;
    if (keyText.isEmpty) {
      _hex = '';
      _base64 = '';
      _error = '';
      return;
    }
    try {
      final keyBytes = _keyFormat == 'hex'
          ? _parseHexKey(keyText)
          : utf8.encode(keyText);
      final digest = computeHmacBytes(
        key: keyBytes,
        message: utf8.encode(_messageController.text),
        algorithm: _algorithm,
      );
      _hex = encodeBytesHex(digest);
      _base64 = base64.encode(digest);
      _error = '';
    } on FormatException catch (error) {
      _hex = '';
      _base64 = '';
      _error = error.message;
    } on ArgumentError catch (error) {
      _hex = '';
      _base64 = '';
      _error = '${error.message}';
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(
        title: const Text('HMAC Calculator'),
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
                  'Compute keyed-hash message authentication codes (HMAC) for '
                  'UTF-8 text messages with a text or hexadecimal key using '
                  'SHA-1, SHA-256, SHA-384, or SHA-512.',
                  style: theme.textTheme.bodyMedium,
                ),
                const SizedBox(height: 16),
                TextField(
                  controller: _messageController,
                  minLines: 4,
                  maxLines: 8,
                  style: const TextStyle(fontFamily: 'monospace'),
                  onChanged: (_) => setState(_recompute),
                  decoration: const InputDecoration(
                    labelText: 'Message',
                    hintText: 'Enter message to authenticate...',
                    alignLabelWithHint: true,
                    border: OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: _keyController,
                  onChanged: (_) => setState(_recompute),
                  decoration: InputDecoration(
                    labelText: 'Key',
                    hintText: _keyFormat == 'hex'
                        ? '0b0b0b0b... or 0x-prefixed hex'
                        : 'Secret key text',
                    border: const OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: DropdownButtonFormField<HmacAlgorithm>(
                        initialValue: _algorithm,
                        isExpanded: true,
                        decoration: const InputDecoration(
                          labelText: 'Algorithm',
                          border: OutlineInputBorder(),
                        ),
                        items: [
                          for (final algorithm in HmacAlgorithm.values)
                            DropdownMenuItem(
                              value: algorithm,
                              child: Text(algorithm.label),
                            ),
                        ],
                        onChanged: (value) {
                          setState(() {
                            _algorithm = value ?? HmacAlgorithm.sha256;
                            _recompute();
                          });
                        },
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: DropdownButtonFormField<String>(
                        initialValue: _keyFormat,
                        isExpanded: true,
                        decoration: const InputDecoration(
                          labelText: 'Key format',
                          border: OutlineInputBorder(),
                        ),
                        items: const [
                          DropdownMenuItem(
                            value: 'text',
                            child: Text('UTF-8 text'),
                          ),
                          DropdownMenuItem(value: 'hex', child: Text('Hex')),
                        ],
                        onChanged: (value) {
                          setState(() {
                            _keyFormat = value ?? 'text';
                            _recompute();
                          });
                        },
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
                if (_hex.isNotEmpty) ...[
                  const SizedBox(height: 16),
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(12),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Text(
                            'HMAC',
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
              'HMAC-${_algorithm.label}',
              if (_hex.isNotEmpty) '${_hex.length ~/ 2} bytes' else 'Ready',
            ],
          ),
        ],
      ),
    );
  }
}
