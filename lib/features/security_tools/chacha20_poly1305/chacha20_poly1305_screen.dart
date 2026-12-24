import 'dart:convert';

import 'package:flutter/material.dart';

import '../../../core/widgets/shared_widgets.dart';
import '../../encoding_tools/chacha20/chacha20_screen.dart';
import '../poly1305/poly1305_screen.dart';

const int _aeadMaxFieldBytes = 40000;

class ChaCha20Poly1305Result {
  const ChaCha20Poly1305Result({required this.ciphertext, required this.tag});

  final List<int> ciphertext;
  final List<int> tag;
}

void _validateAeadBytes(List<int> bytes, String label) {
  for (final byte in bytes) {
    if (byte < 0 || byte > 255) {
      throw ArgumentError('$label bytes must be between 0 and 255.');
    }
  }
}

List<int> _pad16(List<int> bytes) {
  final remainder = bytes.length % 16;
  if (remainder == 0) return const [];
  return List<int>.filled(16 - remainder, 0);
}

List<int> _length64(int value) => [
  for (var index = 0; index < 8; index++) (value >> (8 * index)) & 0xFF,
];

List<int> _buildAeadMacData(List<int> aad, List<int> ciphertext) => [
  ...aad,
  ..._pad16(aad),
  ...ciphertext,
  ..._pad16(ciphertext),
  ..._length64(aad.length),
  ..._length64(ciphertext.length),
];

void _validateAeadInputs({
  required List<int> key,
  required List<int> nonce,
  required List<int> aad,
  required List<int> payload,
}) {
  if (key.length != 32) {
    throw ArgumentError('ChaCha20-Poly1305 key must be exactly 32 bytes.');
  }
  if (nonce.length != 12) {
    throw ArgumentError('ChaCha20-Poly1305 nonce must be exactly 12 bytes.');
  }
  _validateAeadBytes(key, 'Key');
  _validateAeadBytes(nonce, 'Nonce');
  _validateAeadBytes(aad, 'AAD');
  _validateAeadBytes(payload, 'Payload');
  if (aad.length > _aeadMaxFieldBytes) {
    throw ArgumentError('AAD must be at most $_aeadMaxFieldBytes bytes.');
  }
  if (payload.length > _aeadMaxFieldBytes) {
    throw ArgumentError('Payload must be at most $_aeadMaxFieldBytes bytes.');
  }
}

List<int> _aeadTag({
  required List<int> key,
  required List<int> nonce,
  required List<int> aad,
  required List<int> ciphertext,
}) {
  final polyKey = chacha20Block(
    key: key,
    nonce: nonce,
    counter: 0,
  ).sublist(0, 32);
  final macData = _buildAeadMacData(aad, ciphertext);
  return poly1305Tag(key: polyKey, message: macData);
}

/// Encrypts [plaintext] with ChaCha20-Poly1305 AEAD (RFC 8439).
ChaCha20Poly1305Result chacha20Poly1305Encrypt({
  required List<int> key,
  required List<int> nonce,
  required List<int> aad,
  required List<int> plaintext,
}) {
  _validateAeadInputs(key: key, nonce: nonce, aad: aad, payload: plaintext);
  final ciphertext = chacha20Xor(
    key: key,
    nonce: nonce,
    input: plaintext,
    counter: 1,
  );
  final tag = _aeadTag(
    key: key,
    nonce: nonce,
    aad: aad,
    ciphertext: ciphertext,
  );
  return ChaCha20Poly1305Result(ciphertext: ciphertext, tag: tag);
}

/// Verifies the tag and decrypts [ciphertext] with ChaCha20-Poly1305 AEAD.
List<int> chacha20Poly1305Decrypt({
  required List<int> key,
  required List<int> nonce,
  required List<int> aad,
  required List<int> ciphertext,
  required List<int> tag,
}) {
  _validateAeadInputs(key: key, nonce: nonce, aad: aad, payload: ciphertext);
  if (tag.length != 16) {
    throw ArgumentError('ChaCha20-Poly1305 tag must be exactly 16 bytes.');
  }
  _validateAeadBytes(tag, 'Tag');
  final expected = _aeadTag(
    key: key,
    nonce: nonce,
    aad: aad,
    ciphertext: ciphertext,
  );
  var difference = 0;
  for (var index = 0; index < 16; index++) {
    difference |= tag[index] ^ expected[index];
  }
  if (difference != 0) {
    throw const FormatException(
      'Authentication failed: ChaCha20-Poly1305 tag does not match.',
    );
  }
  return chacha20Xor(key: key, nonce: nonce, input: ciphertext, counter: 1);
}

String _chachaPolyHex(List<int> bytes) =>
    bytes.map((byte) => byte.toRadixString(16).padLeft(2, '0')).join();

class ChaCha20Poly1305Screen extends StatefulWidget {
  const ChaCha20Poly1305Screen({super.key});

  @override
  State<ChaCha20Poly1305Screen> createState() => _ChaCha20Poly1305ScreenState();
}

class _ChaCha20Poly1305ScreenState extends State<ChaCha20Poly1305Screen> {
  final _keyController = TextEditingController(
    text:
        '808182838485868788898a8b8c8d8e8f'
        '909192939495969798999a9b9c9d9e9f',
  );
  final _nonceController = TextEditingController(
    text: '070000004041424344454647',
  );
  final _aadController = TextEditingController(text: 'AEAD header');
  final _messageController = TextEditingController(
    text: 'Hello, ChaCha20-Poly1305!',
  );
  final _tagController = TextEditingController();
  bool _encrypt = true;

  @override
  void dispose() {
    _keyController.dispose();
    _nonceController.dispose();
    _aadController.dispose();
    _messageController.dispose();
    _tagController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    var output = '';
    var tagHex = '';
    var details = '';
    var error = '';
    try {
      final key = parseChaCha20Hex(_keyController.text, label: 'Key');
      if (key.length != 32) {
        throw const FormatException(
          'Key must be exactly 32 bytes (64 hex characters).',
        );
      }
      final nonce = parseChaCha20Hex(_nonceController.text, label: 'Nonce');
      if (nonce.length != 12) {
        throw const FormatException(
          'Nonce must be exactly 12 bytes (24 hex characters).',
        );
      }
      final aad = utf8.encode(_aadController.text);
      if (_encrypt) {
        final plaintext = utf8.encode(_messageController.text);
        final result = chacha20Poly1305Encrypt(
          key: key,
          nonce: nonce,
          aad: aad,
          plaintext: plaintext,
        );
        output = _chachaPolyHex(result.ciphertext);
        tagHex = _chachaPolyHex(result.tag);
        details =
            'Plaintext: ${plaintext.length} bytes · AAD: ${aad.length} bytes · '
            'Ciphertext: ${result.ciphertext.length} bytes';
      } else {
        final ciphertext = parseChaCha20Hex(
          _messageController.text,
          label: 'Ciphertext',
        );
        final tag = parseChaCha20Hex(_tagController.text, label: 'Tag');
        if (tag.length != 16) {
          throw const FormatException(
            'Tag must be exactly 16 bytes (32 hex characters).',
          );
        }
        final plaintext = chacha20Poly1305Decrypt(
          key: key,
          nonce: nonce,
          aad: aad,
          ciphertext: ciphertext,
          tag: tag,
        );
        output = utf8.decode(plaintext, allowMalformed: true);
        tagHex = _chachaPolyHex(tag);
        details =
            'Ciphertext: ${ciphertext.length} bytes · AAD: ${aad.length} bytes · '
            'Plaintext: ${plaintext.length} bytes · Tag verified';
      }
    } on FormatException catch (caught) {
      error = caught.message;
    } on ArgumentError catch (caught) {
      error = '${caught.message}';
    }
    final report =
        '${_encrypt ? 'Ciphertext' : 'Plaintext'}:\n$output\n'
        'Tag: $tagHex\n$details';
    return Scaffold(
      appBar: AppBar(title: const Text('ChaCha20-Poly1305 AEAD')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text(
            'Encrypt UTF-8 plaintext or decrypt hex ciphertext with the RFC '
            '8439 ChaCha20-Poly1305 authenticated encryption construction, '
            'including optional additional authenticated data (AAD).',
            style: theme.textTheme.bodyMedium,
          ),
          const SizedBox(height: 16),
          SegmentedButton<bool>(
            segments: const [
              ButtonSegment(value: true, label: Text('Encrypt')),
              ButtonSegment(value: false, label: Text('Decrypt')),
            ],
            selected: {_encrypt},
            onSelectionChanged: (selection) =>
                setState(() => _encrypt = selection.first),
          ),
          const SizedBox(height: 16),
          TextField(
            controller: _keyController,
            onChanged: (_) => setState(() {}),
            style: const TextStyle(fontFamily: 'monospace', fontSize: 12),
            decoration: const InputDecoration(
              labelText: 'Key (hex)',
              helperText: '32 bytes, e.g. 64 hex characters.',
              border: OutlineInputBorder(),
            ),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _nonceController,
            onChanged: (_) => setState(() {}),
            style: const TextStyle(fontFamily: 'monospace'),
            decoration: const InputDecoration(
              labelText: 'Nonce (hex)',
              helperText: '12 bytes, e.g. 24 hex characters.',
              border: OutlineInputBorder(),
            ),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _aadController,
            onChanged: (_) => setState(() {}),
            style: const TextStyle(fontFamily: 'monospace'),
            decoration: const InputDecoration(
              labelText: 'AAD',
              helperText: 'Additional authenticated data as UTF-8 text.',
              border: OutlineInputBorder(),
            ),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _messageController,
            minLines: 4,
            maxLines: 10,
            onChanged: (_) => setState(() {}),
            style: const TextStyle(fontFamily: 'monospace'),
            decoration: InputDecoration(
              labelText: _encrypt ? 'Plaintext' : 'Ciphertext (hex)',
              alignLabelWithHint: true,
              border: const OutlineInputBorder(),
            ),
          ),
          if (!_encrypt) ...[
            const SizedBox(height: 12),
            TextField(
              controller: _tagController,
              onChanged: (_) => setState(() {}),
              style: const TextStyle(fontFamily: 'monospace'),
              decoration: const InputDecoration(
                labelText: 'Tag (hex)',
                helperText: '16 bytes, e.g. 32 hex characters.',
                border: OutlineInputBorder(),
              ),
            ),
          ],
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
                          _encrypt ? 'Ciphertext (hex)' : 'Decrypted text',
                          style: theme.textTheme.titleSmall?.copyWith(
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                      CopyButton(text: report),
                    ],
                  ),
                  const SizedBox(height: 8),
                  SelectableText(
                    output,
                    style: const TextStyle(
                      fontFamily: 'monospace',
                      fontSize: 12,
                    ),
                  ),
                  if (tagHex.isNotEmpty) ...[
                    const SizedBox(height: 10),
                    Text('Tag (hex)', style: theme.textTheme.labelMedium),
                    const SizedBox(height: 4),
                    SelectableText(
                      tagHex,
                      style: const TextStyle(
                        fontFamily: 'monospace',
                        fontSize: 12,
                      ),
                    ),
                  ],
                  if (details.isNotEmpty) ...[
                    const SizedBox(height: 8),
                    Text(details, style: theme.textTheme.bodySmall),
                  ],
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
