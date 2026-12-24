import 'dart:convert';

import 'package:flutter/material.dart';

import '../../../core/widgets/shared_widgets.dart';

class FnvMurmurResult {
  const FnvMurmurResult({
    required this.fnv1a32,
    required this.fnv1a64,
    required this.murmur3,
    required this.seed,
  });

  final int fnv1a32;
  final BigInt fnv1a64;
  final int murmur3;
  final int seed;

  String get fnv1a32Hex => '0x${fnv1a32.toRadixString(16).padLeft(8, '0')}';
  String get fnv1a64Hex => '0x${fnv1a64.toRadixString(16).padLeft(16, '0')}';
  String get murmur3Hex => '0x${murmur3.toRadixString(16).padLeft(8, '0')}';

  String get fnv1a32Display => '$fnv1a32Hex ($fnv1a32)';
  String get fnv1a64Display => '$fnv1a64Hex (${fnv1a64.toString()})';
  String get murmur3Display => '$murmur3Hex ($murmur3)';
}

/// Computes FNV-1a 32-bit over bytes.
int fnv1a32(List<int> bytes) {
  var hash = 0x811c9dc5;
  for (final byte in bytes) {
    hash = ((hash ^ (byte & 0xFF)) * 0x01000193) & 0xFFFFFFFF;
  }
  return hash;
}

final BigInt _fnv64Offset = BigInt.parse('14695981039346656037');
final BigInt _fnv64Prime = BigInt.parse('1099511628211');
final BigInt _uint64Mask = (BigInt.one << 64) - BigInt.one;

/// Computes FNV-1a 64-bit over bytes.
BigInt fnv1a64(List<int> bytes) {
  var hash = _fnv64Offset;
  for (final byte in bytes) {
    hash = ((hash ^ BigInt.from(byte & 0xFF)) * _fnv64Prime) & _uint64Mask;
  }
  return hash;
}

/// Computes MurmurHash3 x86_32 over bytes with an optional 32-bit seed.
int murmurHash3x86_32(List<int> bytes, {int seed = 0}) {
  if (seed < 0 || seed > 0xFFFFFFFF) {
    throw ArgumentError('Seed must be a 32-bit unsigned integer.');
  }
  final length = bytes.length;
  var hash = seed & 0xFFFFFFFF;
  var index = 0;
  while (length - index >= 4) {
    var block =
        (bytes[index] |
            (bytes[index + 1] << 8) |
            (bytes[index + 2] << 16) |
            (bytes[index + 3] << 24)) &
        0xFFFFFFFF;
    index += 4;
    block = (block * 0xCC9E2D51) & 0xFFFFFFFF;
    block = (((block << 15) & 0xFFFFFFFF) | (block >> 17)) & 0xFFFFFFFF;
    block = (block * 0x1B873593) & 0xFFFFFFFF;
    hash ^= block;
    hash = (((hash << 13) & 0xFFFFFFFF) | (hash >> 19)) & 0xFFFFFFFF;
    hash = ((hash * 5) + 0xE6546B64) & 0xFFFFFFFF;
  }
  var tail = 0;
  final remaining = length - index;
  if (remaining >= 3) tail ^= bytes[index + 2] << 16;
  if (remaining >= 2) tail ^= bytes[index + 1] << 8;
  if (remaining >= 1) {
    tail ^= bytes[index];
    tail = (tail * 0xCC9E2D51) & 0xFFFFFFFF;
    tail = (((tail << 15) & 0xFFFFFFFF) | (tail >> 17)) & 0xFFFFFFFF;
    tail = (tail * 0x1B873593) & 0xFFFFFFFF;
    hash ^= tail;
  }
  hash ^= length & 0xFFFFFFFF;
  hash ^= hash >> 16;
  hash = (hash * 0x85EBCA6B) & 0xFFFFFFFF;
  hash ^= hash >> 13;
  hash = (hash * 0xC2B2AE35) & 0xFFFFFFFF;
  hash ^= hash >> 16;
  return hash & 0xFFFFFFFF;
}

/// Computes all supported non-cryptographic hashes for [bytes].
FnvMurmurResult computeFnvMurmurHashes(List<int> bytes, {int seed = 0}) {
  if (seed < 0 || seed > 0xFFFFFFFF) {
    throw ArgumentError('Seed must be a 32-bit unsigned integer.');
  }
  return FnvMurmurResult(
    fnv1a32: fnv1a32(bytes),
    fnv1a64: fnv1a64(bytes),
    murmur3: murmurHash3x86_32(bytes, seed: seed),
    seed: seed,
  );
}

/// Parses whitespace-separated or contiguous hexadecimal bytes.
List<int> parseFnvMurmurHex(String input) {
  if (input.length > 1000000) {
    throw ArgumentError('Hex input must be at most 1000000 characters.');
  }
  final cleaned = input.replaceAll(RegExp(r'\s+'), '');
  if (cleaned.isEmpty) return const [];
  if (cleaned.length.isOdd) {
    throw const FormatException(
      'Hex input must contain an even number of digits.',
    );
  }
  if (!RegExp(r'^[0-9A-Fa-f]+$').hasMatch(cleaned)) {
    throw const FormatException(
      'Hex input contains non-hexadecimal characters.',
    );
  }
  final bytes = List<int>.filled(cleaned.length ~/ 2, 0);
  for (var index = 0; index < bytes.length; index++) {
    bytes[index] = int.parse(
      cleaned.substring(index * 2, index * 2 + 2),
      radix: 16,
    );
  }
  return bytes;
}

String formatFnvMurmurReport(FnvMurmurResult result) {
  return [
    'FNV-1a 32-bit: ${result.fnv1a32Display}',
    'FNV-1a 64-bit: ${result.fnv1a64Display}',
    'MurmurHash3 x86_32 (seed ${result.seed}): ${result.murmur3Display}',
  ].join('\n');
}

class FnvMurmurHashScreen extends StatefulWidget {
  const FnvMurmurHashScreen({super.key});

  @override
  State<FnvMurmurHashScreen> createState() => _FnvMurmurHashScreenState();
}

class _FnvMurmurHashScreenState extends State<FnvMurmurHashScreen> {
  final _inputController = TextEditingController(text: 'hello');
  final _seedController = TextEditingController(text: '0');
  String _mode = 'text';

  @override
  void dispose() {
    _inputController.dispose();
    _seedController.dispose();
    super.dispose();
  }

  void _switchMode(String mode) {
    if (mode == _mode) return;
    setState(() {
      _mode = mode;
      _inputController.text = mode == 'text' ? 'hello' : '68 65 6c 6c 6f';
    });
  }

  int? _parseSeed(String text) {
    final trimmed = text.trim();
    if (trimmed.isEmpty) return null;
    if (trimmed.toLowerCase().startsWith('0x')) {
      return int.tryParse(trimmed.substring(2), radix: 16);
    }
    return int.tryParse(trimmed);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    FnvMurmurResult? result;
    var error = '';
    try {
      final bytes = _mode == 'text'
          ? utf8.encode(_inputController.text)
          : parseFnvMurmurHex(_inputController.text);
      final seed = _parseSeed(_seedController.text);
      if (seed == null) {
        throw const FormatException(
          'Enter a valid 32-bit unsigned seed (decimal or 0x hex).',
        );
      }
      result = computeFnvMurmurHashes(bytes, seed: seed);
    } on FormatException catch (caught) {
      error = caught.message;
    } on ArgumentError catch (caught) {
      error = '${caught.message}';
    }
    final hashes = result;
    final report = hashes == null ? '' : formatFnvMurmurReport(hashes);
    return Scaffold(
      appBar: AppBar(title: const Text('FNV & MurmurHash Calculator')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text(
            'Compute FNV-1a 32-bit, FNV-1a 64-bit, and seeded MurmurHash3 '
            'x86_32 non-cryptographic hashes for text or hex bytes.',
            style: theme.textTheme.bodyMedium,
          ),
          const SizedBox(height: 16),
          SegmentedButton<String>(
            segments: const [
              ButtonSegment(value: 'text', label: Text('Text')),
              ButtonSegment(value: 'hex', label: Text('Hex')),
            ],
            selected: {_mode},
            onSelectionChanged: (selection) => _switchMode(selection.first),
          ),
          const SizedBox(height: 16),
          TextField(
            controller: _inputController,
            minLines: 3,
            maxLines: 8,
            onChanged: (_) => setState(() {}),
            style: const TextStyle(fontFamily: 'monospace'),
            decoration: InputDecoration(
              labelText: _mode == 'text' ? 'Text input' : 'Hex input',
              helperText: _mode == 'text'
                  ? 'UTF-8 bytes to hash.'
                  : 'Whitespace-separated or contiguous hex bytes.',
              alignLabelWithHint: true,
              border: const OutlineInputBorder(),
            ),
          ),
          const SizedBox(height: 16),
          TextField(
            controller: _seedController,
            onChanged: (_) => setState(() {}),
            style: const TextStyle(fontFamily: 'monospace'),
            decoration: const InputDecoration(
              labelText: 'MurmurHash3 seed',
              helperText: '32-bit unsigned decimal or 0x hex; default 0.',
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
                          'Hash results',
                          style: theme.textTheme.titleSmall?.copyWith(
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                      CopyButton(text: report),
                    ],
                  ),
                  const SizedBox(height: 8),
                  if (hashes != null) ...[
                    _detailRow(theme, 'FNV-1a 32-bit', hashes.fnv1a32Display),
                    _detailRow(theme, 'FNV-1a 64-bit', hashes.fnv1a64Display),
                    _detailRow(
                      theme,
                      'MurmurHash3 x86_32',
                      '${hashes.murmur3Display} (seed ${hashes.seed})',
                    ),
                  ] else
                    Text(
                      'Enter bytes to hash.',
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
            width: 155,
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
