import 'package:flutter/material.dart';

import '../../../core/widgets/shared_widgets.dart';

class HammingDecodeResult {
  const HammingDecodeResult({
    required this.dataBits,
    required this.correctedBits,
    required this.errorsCorrected,
    required this.errorPositions,
  });

  final String dataBits;
  final String correctedBits;
  final int errorsCorrected;
  final List<int> errorPositions;
}

String _validateHammingBits(String input, String label) {
  final cleaned = input.replaceAll(RegExp(r'\s+'), '');
  if (cleaned.length > 1000000) {
    throw ArgumentError('$label must be at most 1000000 characters.');
  }
  if (cleaned.isNotEmpty && !RegExp(r'^[01]+$').hasMatch(cleaned)) {
    throw FormatException('$label may contain only 0 and 1.');
  }
  return cleaned;
}

/// Encodes a bit string into Hamming(7,4) codewords with even parity.
String encodeHamming74(String dataBits) {
  final bits = _validateHammingBits(dataBits, 'Data bits');
  if (bits.isEmpty) return '';
  if (bits.length % 4 != 0) {
    throw const FormatException(
      'Data bits must be a multiple of 4 for Hamming(7,4).',
    );
  }
  final output = StringBuffer();
  for (var offset = 0; offset < bits.length; offset += 4) {
    final d1 = bits.codeUnitAt(offset) - 48;
    final d2 = bits.codeUnitAt(offset + 1) - 48;
    final d3 = bits.codeUnitAt(offset + 2) - 48;
    final d4 = bits.codeUnitAt(offset + 3) - 48;
    final p1 = d1 ^ d2 ^ d4;
    final p2 = d1 ^ d3 ^ d4;
    final p4 = d2 ^ d3 ^ d4;
    output.write('$p1$p2$d1$p4$d2$d3$d4');
  }
  return output.toString();
}

/// Decodes Hamming(7,4) codewords, correcting single-bit errors per block.
HammingDecodeResult decodeHamming74(String codewordBits) {
  final bits = _validateHammingBits(codewordBits, 'Codeword bits');
  if (bits.isEmpty) {
    return const HammingDecodeResult(
      dataBits: '',
      correctedBits: '',
      errorsCorrected: 0,
      errorPositions: [],
    );
  }
  if (bits.length % 7 != 0) {
    throw const FormatException(
      'Codeword bits must be a multiple of 7 for Hamming(7,4).',
    );
  }
  final data = StringBuffer();
  final corrected = StringBuffer();
  final errorPositions = <int>[];
  for (var offset = 0; offset < bits.length; offset += 7) {
    final block = <int>[
      for (var index = 0; index < 7; index++)
        bits.codeUnitAt(offset + index) - 48,
    ];
    final s1 = block[0] ^ block[2] ^ block[4] ^ block[6];
    final s2 = block[1] ^ block[2] ^ block[5] ^ block[6];
    final s4 = block[3] ^ block[4] ^ block[5] ^ block[6];
    final errorPosition = s1 + 2 * s2 + 4 * s4;
    if (errorPosition != 0 && errorPosition <= 7) {
      block[errorPosition - 1] ^= 1;
      errorPositions.add(offset + errorPosition);
    }
    corrected.write(block.join());
    data.write('${block[2]}${block[4]}${block[5]}${block[6]}');
  }
  return HammingDecodeResult(
    dataBits: data.toString(),
    correctedBits: corrected.toString(),
    errorsCorrected: errorPositions.length,
    errorPositions: List<int>.unmodifiable(errorPositions),
  );
}

class HammingCodecScreen extends StatefulWidget {
  const HammingCodecScreen({super.key});

  @override
  State<HammingCodecScreen> createState() => _HammingCodecScreenState();
}

class _HammingCodecScreenState extends State<HammingCodecScreen> {
  final _controller = TextEditingController(text: '1011');
  bool _encode = true;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _setMode(bool encode) {
    setState(() {
      _encode = encode;
      _controller.text = encode ? '1011' : '0110011';
    });
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    var output = '';
    var correctionSummary = '';
    var error = '';
    if (_encode) {
      try {
        output = encodeHamming74(_controller.text);
      } on FormatException catch (caught) {
        error = caught.message;
      } on ArgumentError catch (caught) {
        error = '${caught.message}';
      }
    } else {
      try {
        final result = decodeHamming74(_controller.text);
        output = result.dataBits;
        correctionSummary =
            'Errors corrected: ${result.errorsCorrected}'
            '${result.errorPositions.isEmpty ? '' : ' (positions ${result.errorPositions.join(', ')})'}';
      } on FormatException catch (caught) {
        error = caught.message;
      } on ArgumentError catch (caught) {
        error = '${caught.message}';
      }
    }
    return Scaffold(
      appBar: AppBar(title: const Text('Hamming Codec')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text(
            'Encode binary data with Hamming(7,4) error-correcting code, or '
            'decode codewords and automatically correct single-bit errors.',
            style: theme.textTheme.bodyMedium,
          ),
          const SizedBox(height: 16),
          SegmentedButton<bool>(
            segments: const [
              ButtonSegment(value: true, label: Text('Encode')),
              ButtonSegment(value: false, label: Text('Decode')),
            ],
            selected: {_encode},
            onSelectionChanged: (selection) => _setMode(selection.first),
          ),
          const SizedBox(height: 16),
          TextField(
            controller: _controller,
            minLines: 3,
            maxLines: 8,
            onChanged: (_) => setState(() {}),
            style: const TextStyle(fontFamily: 'monospace'),
            decoration: InputDecoration(
              labelText: _encode ? 'Data bits' : 'Codeword bits',
              helperText: _encode
                  ? 'Groups of 4 bits -> 7-bit codewords.'
                  : 'Groups of 7 bits -> 4 data bits; single-bit errors are fixed.',
              alignLabelWithHint: true,
              border: const OutlineInputBorder(),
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
                          _encode ? 'Hamming codeword' : 'Decoded data',
                          style: theme.textTheme.titleSmall?.copyWith(
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                      CopyButton(text: output),
                    ],
                  ),
                  const SizedBox(height: 8),
                  SelectableText(
                    output,
                    style: theme.textTheme.titleMedium?.copyWith(
                      fontFamily: 'monospace',
                    ),
                  ),
                  if (correctionSummary.isNotEmpty) ...[
                    const SizedBox(height: 8),
                    Text(correctionSummary, style: theme.textTheme.bodySmall),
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
