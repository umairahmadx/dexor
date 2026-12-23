import 'dart:convert';

import 'package:flutter/material.dart';

import '../../../core/widgets/shared_widgets.dart';

class XorCrackResult {
  const XorCrackResult({
    required this.key,
    required this.score,
    required this.plaintext,
    required this.hex,
  });

  final int key;
  final double score;
  final String plaintext;
  final String hex;
}

const _letterWeights = <String, double>{
  ' ': 18.0,
  'e': 10.2,
  't': 7.5,
  'a': 6.5,
  'o': 6.1,
  'i': 5.7,
  'n': 5.7,
  's': 5.3,
  'h': 5.0,
  'r': 5.0,
  'd': 3.5,
  'l': 3.3,
  'u': 2.4,
  'c': 2.3,
  'm': 2.0,
  'w': 1.7,
  'f': 1.7,
  'g': 1.7,
  'y': 1.6,
  'p': 1.5,
  'b': 1.2,
  'v': 0.8,
  'k': 0.6,
  'j': 0.15,
  'x': 0.15,
  'q': 0.1,
  'z': 0.07,
};

const _commonWords = <String>{
  'the',
  'be',
  'to',
  'of',
  'and',
  'a',
  'in',
  'that',
  'have',
  'it',
  'for',
  'not',
  'on',
  'with',
  'he',
  'as',
  'you',
  'do',
  'at',
  'this',
  'but',
  'his',
  'by',
  'from',
  'they',
  'we',
  'say',
  'her',
  'she',
  'or',
  'an',
  'will',
  'my',
  'one',
  'all',
  'would',
  'there',
  'their',
  'what',
  'so',
  'up',
  'out',
  'if',
  'about',
  'who',
  'get',
  'which',
  'go',
  'me',
  'when',
  'make',
  'can',
  'like',
  'time',
  'no',
  'just',
  'him',
  'know',
  'take',
  'into',
  'your',
  'good',
  'some',
  'could',
  'them',
  'see',
  'other',
  'than',
  'then',
  'now',
  'look',
  'only',
  'come',
  'over',
  'think',
  'also',
  'back',
  'after',
  'use',
  'two',
  'how',
  'our',
  'work',
  'first',
  'well',
  'way',
  'even',
  'new',
  'want',
  'because',
  'any',
  'these',
  'give',
  'day',
  'most',
  'us',
  'is',
  'are',
  'was',
  'were',
  'been',
  'has',
  'had',
  'did',
  'does',
  'secret',
  'message',
  'hidden',
  'hello',
  'world',
  'attack',
  'meet',
  'quick',
  'brown',
  'fox',
  'jumps',
  'lazy',
  'dog',
};

/// Parses contiguous or whitespace-separated hex ciphertext into bytes.
List<int> parseHexCiphertext(String input) {
  if (input.length > 2000000) {
    throw ArgumentError('Hex ciphertext must be at most 2000000 characters.');
  }
  final cleaned = input
      .replaceAll(RegExp(r'\s+'), '')
      .replaceFirst(RegExp(r'^0[xX]'), '');
  if (cleaned.isEmpty) {
    throw const FormatException('Hex ciphertext is required.');
  }
  if (cleaned.length.isOdd) {
    throw const FormatException('Hex ciphertext must have an even length.');
  }
  if (!RegExp(r'^[0-9A-Fa-f]+$').hasMatch(cleaned)) {
    throw const FormatException('Hex ciphertext contains invalid characters.');
  }
  final bytes = <int>[
    for (var index = 0; index < cleaned.length; index += 2)
      int.parse(cleaned.substring(index, index + 2), radix: 16),
  ];
  if (bytes.length > 1000000) {
    throw ArgumentError('Ciphertext must be at most 1000000 bytes.');
  }
  return bytes;
}

/// XORs bytes with a single-byte key.
List<int> applySingleByteXor(List<int> bytes, int key) {
  if (key < 0 || key > 255) {
    throw ArgumentError('Key must be between 0 and 255.');
  }
  return [for (final byte in bytes) byte ^ key];
}

/// Encrypts UTF-8 plaintext with a single-byte XOR key and returns hex.
String xorHexCiphertext(String plaintext, int key) {
  if (key < 0 || key > 255) {
    throw ArgumentError('Key must be between 0 and 255.');
  }
  final encrypted = applySingleByteXor(utf8.encode(plaintext), key);
  return encrypted.map((byte) => byte.toRadixString(16).padLeft(2, '0')).join();
}

double _scorePlaintext(List<int> bytes) {
  var score = 0.0;
  final printable = StringBuffer();
  for (final byte in bytes) {
    if (byte == 0x0A || byte == 0x0D || byte == 0x09 || byte == 0x20) {
      score += 18.0;
      printable.write(' ');
    } else if (byte >= 32 && byte <= 126) {
      final char = String.fromCharCode(byte).toLowerCase();
      final weight = _letterWeights[char];
      if (weight != null) {
        score += weight;
      } else if (RegExp(r'[a-z]').hasMatch(char)) {
        score += 0.05;
      } else if (RegExp(r'[0-9]').hasMatch(char)) {
        score += 0.15;
      } else {
        score += 0.05;
      }
      printable.write(char);
    } else {
      score -= 40.0;
    }
  }
  final words = RegExp(
    r'[a-z]+',
  ).allMatches(printable.toString()).map((match) => match.group(0)!).toList();
  for (final word in words) {
    if (word.length > 1 && _commonWords.contains(word)) score += 4.0;
  }
  return score;
}

/// Ranks all 256 single-byte XOR keys by English-likelihood score.
List<XorCrackResult> crackSingleByteXor(
  String hexCiphertext, {
  int maxResults = 5,
}) {
  if (maxResults < 1 || maxResults > 256) {
    throw ArgumentError('maxResults must be between 1 and 256.');
  }
  final ciphertext = parseHexCiphertext(hexCiphertext);
  final candidates = <XorCrackResult>[];
  for (var key = 0; key < 256; key++) {
    final decrypted = applySingleByteXor(ciphertext, key);
    final plaintext = utf8.decode(decrypted, allowMalformed: true);
    candidates.add(
      XorCrackResult(
        key: key,
        score: _scorePlaintext(decrypted),
        plaintext: plaintext,
        hex: decrypted
            .map((byte) => byte.toRadixString(16).padLeft(2, '0'))
            .join(),
      ),
    );
  }
  candidates.sort((a, b) {
    final scoreComparison = b.score.compareTo(a.score);
    if (scoreComparison != 0) return scoreComparison;
    return a.key.compareTo(b.key);
  });
  return List<XorCrackResult>.unmodifiable(candidates.take(maxResults));
}

String _formatScore(double score) => score.toStringAsFixed(2);

class SingleByteXorCrackerScreen extends StatefulWidget {
  const SingleByteXorCrackerScreen({super.key});

  @override
  State<SingleByteXorCrackerScreen> createState() =>
      _SingleByteXorCrackerScreenState();
}

class _SingleByteXorCrackerScreenState
    extends State<SingleByteXorCrackerScreen> {
  final _controller = TextEditingController(
    text: xorHexCiphertext(
      'The quick brown fox jumps over the lazy dog and finds a secret message.',
      0x2A,
    ),
  );

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    var results = const <XorCrackResult>[];
    var error = '';
    var byteCount = 0;
    try {
      results = crackSingleByteXor(_controller.text);
      byteCount = parseHexCiphertext(_controller.text).length;
    } on FormatException catch (caught) {
      error = caught.message;
    } on ArgumentError catch (caught) {
      error = '${caught.message}';
    }
    return Scaffold(
      appBar: AppBar(title: const Text('Single-Byte XOR Cracker')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text(
            'Brute-force all 256 single-byte XOR keys and rank plaintext '
            'candidates using English letter frequencies and common words.',
            style: theme.textTheme.bodyMedium,
          ),
          const SizedBox(height: 16),
          TextField(
            controller: _controller,
            minLines: 4,
            maxLines: 8,
            onChanged: (_) => setState(() {}),
            style: const TextStyle(fontFamily: 'monospace'),
            decoration: const InputDecoration(
              labelText: 'Hex ciphertext',
              helperText: 'Contiguous or whitespace-separated hex bytes.',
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
                  Text(
                    'Crack results',
                    style: theme.textTheme.titleSmall?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 8),
                  if (results.isEmpty)
                    Text('No candidates yet.', style: theme.textTheme.bodySmall)
                  else
                    for (final result in results) ...[
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              'Key 0x${result.key.toRadixString(16).padLeft(2, '0').toUpperCase()} '
                              '(${result.key}) — score ${_formatScore(result.score)}',
                              style: theme.textTheme.bodySmall?.copyWith(
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                          CopyButton(text: result.plaintext),
                        ],
                      ),
                      const SizedBox(height: 4),
                      SelectableText(
                        result.plaintext,
                        style: const TextStyle(fontFamily: 'monospace'),
                      ),
                      const SizedBox(height: 12),
                    ],
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),
          ToolStatusBar(
            info: ['$byteCount byte(s)', '${results.length} candidate(s)'],
          ),
        ],
      ),
    );
  }
}
