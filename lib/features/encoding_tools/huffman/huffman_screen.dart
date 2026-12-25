import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter/material.dart';

import '../../../core/widgets/shared_widgets.dart';

const int huffmanMaxInputBytes = 100000;
const int huffmanMaxOutputBytes = 200000;
const int huffmanMaxCompressedBytes = 500000;
const List<int> _huffmanMagic = [0x48, 0x46, 0x4D, 0x31];

class _HuffmanNode {
  _HuffmanNode({
    required this.frequency,
    required this.order,
    this.symbol,
    this.left,
    this.right,
  });

  final int frequency;
  final int order;
  final int? symbol;
  final _HuffmanNode? left;
  final _HuffmanNode? right;
}

class _HuffmanBitWriter {
  final List<int> _bytes = <int>[];
  int _buffer = 0;
  int _bits = 0;

  void write(int value, int width) {
    for (var bit = width - 1; bit >= 0; bit--) {
      _buffer = (_buffer << 1) | ((value >> bit) & 1);
      _bits++;
      if (_bits == 8) {
        _bytes.add(_buffer & 0xFF);
        _buffer = 0;
        _bits = 0;
      }
    }
  }

  Uint8List finish() {
    if (_bits > 0) {
      _bytes.add((_buffer << (8 - _bits)) & 0xFF);
      _buffer = 0;
      _bits = 0;
    }
    return Uint8List.fromList(_bytes);
  }
}

class _HuffmanBitReader {
  _HuffmanBitReader(this.data);

  final List<int> data;
  int _bitOffset = 0;

  int? readBit() {
    if (_bitOffset >= data.length * 8) return null;
    final byte = data[_bitOffset >> 3];
    final bit = (byte >> (7 - (_bitOffset & 7))) & 1;
    _bitOffset++;
    return bit;
  }
}

void _validateHuffmanBytes(
  List<int> bytes, {
  required String label,
  required int maxLength,
}) {
  if (bytes.length > maxLength) {
    throw ArgumentError('$label must be at most $maxLength bytes.');
  }
  for (final byte in bytes) {
    if (byte < 0 || byte > 255) {
      throw ArgumentError('$label bytes must be between 0 and 255.');
    }
  }
}

int _readU32BigEndian(List<int> data, int offset) =>
    ((data[offset] & 0xFF) << 24) |
    ((data[offset + 1] & 0xFF) << 16) |
    ((data[offset + 2] & 0xFF) << 8) |
    (data[offset + 3] & 0xFF);

Map<int, int> _huffmanLengths(Map<int, int> frequencies) {
  final nodes = <_HuffmanNode>[
    for (var symbol = 0; symbol < 256; symbol++)
      if ((frequencies[symbol] ?? 0) > 0)
        _HuffmanNode(
          frequency: frequencies[symbol]!,
          order: symbol,
          symbol: symbol,
        ),
  ];
  if (nodes.isEmpty) return <int, int>{};
  var nextOrder = 256;
  while (nodes.length > 1) {
    nodes.sort((a, b) {
      final frequencyCompare = a.frequency.compareTo(b.frequency);
      if (frequencyCompare != 0) return frequencyCompare;
      return a.order.compareTo(b.order);
    });
    final left = nodes.removeAt(0);
    final right = nodes.removeAt(0);
    nodes.add(
      _HuffmanNode(
        frequency: left.frequency + right.frequency,
        order: nextOrder++,
        left: left,
        right: right,
      ),
    );
  }
  final lengths = <int, int>{};
  void walk(_HuffmanNode node, int depth) {
    if (node.symbol != null) {
      lengths[node.symbol!] = depth == 0 ? 1 : depth;
      return;
    }
    walk(node.left!, depth + 1);
    walk(node.right!, depth + 1);
  }

  walk(nodes.single, 0);
  return lengths;
}

Map<int, int> _huffmanCanonicalCodes(Map<int, int> lengths) {
  final symbols = lengths.keys.toList()
    ..sort((a, b) {
      final lengthCompare = lengths[a]!.compareTo(lengths[b]!);
      if (lengthCompare != 0) return lengthCompare;
      return a.compareTo(b);
    });
  final codes = <int, int>{};
  var code = 0;
  var previousLength = 0;
  for (final symbol in symbols) {
    final length = lengths[symbol]!;
    if (length < 1 || length > 32) {
      throw FormatException('Invalid Huffman code length $length.');
    }
    code <<= length - previousLength;
    if (code >= (1 << length)) {
      throw const FormatException(
        'Invalid or oversubscribed Huffman code lengths.',
      );
    }
    codes[symbol] = code;
    code++;
    previousLength = length;
  }
  return codes;
}

/// Compresses [input] bytes using canonical Huffman coding with an `HFM1`
/// header containing the original length and per-symbol code lengths.
Uint8List huffmanCompress(List<int> input) {
  _validateHuffmanBytes(
    input,
    label: 'Huffman input',
    maxLength: huffmanMaxInputBytes,
  );
  final header = BytesBuilder(copy: false)
    ..add(_huffmanMagic)
    ..addByte((input.length >> 24) & 0xFF)
    ..addByte((input.length >> 16) & 0xFF)
    ..addByte((input.length >> 8) & 0xFF)
    ..addByte(input.length & 0xFF);
  if (input.isEmpty) {
    header
      ..addByte(0)
      ..addByte(0);
    return header.toBytes();
  }
  final frequencies = List<int>.filled(256, 0);
  for (final byte in input) {
    frequencies[byte & 0xFF]++;
  }
  final lengths = _huffmanLengths({
    for (var symbol = 0; symbol < 256; symbol++)
      if (frequencies[symbol] > 0) symbol: frequencies[symbol],
  });
  final codes = _huffmanCanonicalCodes(lengths);
  final orderedSymbols = lengths.keys.toList()..sort();
  final symbolCount = orderedSymbols.length;
  header
    ..addByte((symbolCount >> 8) & 0xFF)
    ..addByte(symbolCount & 0xFF);
  for (final symbol in orderedSymbols) {
    header
      ..addByte(symbol)
      ..addByte(lengths[symbol]!);
  }
  final writer = _HuffmanBitWriter();
  for (final byte in input) {
    writer.write(codes[byte & 0xFF]!, lengths[byte & 0xFF]!);
  }
  final bits = writer.finish();
  header.add(bits);
  return header.toBytes();
}

/// Decompresses data produced by [huffmanCompress].
Uint8List huffmanDecompress(
  List<int> input, {
  int maxOutputBytes = huffmanMaxOutputBytes,
}) {
  _validateHuffmanBytes(
    input,
    label: 'Huffman compressed input',
    maxLength: huffmanMaxCompressedBytes,
  );
  if (maxOutputBytes < 0) {
    throw ArgumentError.value(
      maxOutputBytes,
      'maxOutputBytes',
      'Must be >= 0.',
    );
  }
  if (input.length < 10) {
    throw const FormatException('Huffman stream is too short.');
  }
  for (var index = 0; index < _huffmanMagic.length; index++) {
    if ((input[index] & 0xFF) != _huffmanMagic[index]) {
      throw const FormatException('Invalid Huffman stream magic.');
    }
  }
  final originalLength = _readU32BigEndian(input, 4);
  if (originalLength > maxOutputBytes) {
    throw ArgumentError(
      'Decompressed output would exceed $maxOutputBytes bytes.',
    );
  }
  final symbolCount = ((input[8] & 0xFF) << 8) | (input[9] & 0xFF);
  if (symbolCount > 256) {
    throw const FormatException('Huffman symbol table is too large.');
  }
  final headerLength = 10 + symbolCount * 2;
  if (headerLength > input.length) {
    throw const FormatException('Truncated Huffman symbol table.');
  }
  final lengths = <int, int>{};
  for (var index = 0; index < symbolCount; index++) {
    final symbol = input[10 + index * 2] & 0xFF;
    final length = input[11 + index * 2];
    if (length < 1 || length > 32) {
      throw FormatException('Invalid Huffman code length $length.');
    }
    if (lengths.containsKey(symbol)) {
      throw FormatException('Duplicate Huffman symbol $symbol in table.');
    }
    lengths[symbol] = length;
  }
  if (originalLength == 0) return Uint8List(0);
  if (lengths.isEmpty) {
    throw const FormatException('Huffman stream has no symbols.');
  }
  final codes = _huffmanCanonicalCodes(lengths);
  final decodeTables = List<Map<int, int>>.generate(33, (_) => <int, int>{});
  for (final entry in codes.entries) {
    final length = lengths[entry.key]!;
    final table = decodeTables[length];
    if (table.containsKey(entry.value)) {
      throw const FormatException('Duplicate Huffman code in symbol table.');
    }
    table[entry.value] = entry.key;
  }
  final reader = _HuffmanBitReader(input.sublist(headerLength));
  final output = BytesBuilder(copy: false);
  var code = 0;
  var length = 0;
  var remaining = originalLength;
  while (remaining > 0) {
    final bit = reader.readBit();
    if (bit == null) {
      throw const FormatException('Truncated Huffman bitstream.');
    }
    code = (code << 1) | bit;
    length++;
    final symbol = decodeTables[length][code];
    if (symbol != null) {
      output.addByte(symbol);
      remaining--;
      code = 0;
      length = 0;
    } else if (length >= 32) {
      throw const FormatException('Invalid Huffman code in bitstream.');
    }
  }
  return output.toBytes();
}

String huffmanCompressTextToBase64(String text) {
  final bytes = utf8.encode(text);
  return base64Encode(huffmanCompress(bytes));
}

String _cleanHuffmanBase64(String input) {
  var text = input.trim();
  if (text.toLowerCase().startsWith('data:')) {
    final comma = text.indexOf(',');
    if (comma > 0 &&
        text.substring(0, comma).toLowerCase().contains(';base64')) {
      text = text.substring(comma + 1);
    }
  }
  return text.replaceAll(RegExp(r'\s+'), '');
}

String huffmanDecompressBase64ToText(
  String input, {
  int maxOutputBytes = huffmanMaxOutputBytes,
}) {
  if (input.length > 1500000) {
    throw ArgumentError(
      'Base64 Huffman input must be at most 1500000 characters.',
    );
  }
  final cleaned = _cleanHuffmanBase64(input);
  if (cleaned.isEmpty) {
    throw const FormatException('Huffman Base64 input is required.');
  }
  List<int> compressed;
  try {
    compressed = base64Decode(cleaned);
  } on FormatException {
    throw const FormatException('Input is not valid Base64.');
  }
  final decoded = huffmanDecompress(compressed, maxOutputBytes: maxOutputBytes);
  try {
    return utf8.decode(decoded);
  } on FormatException {
    throw const FormatException('Decompressed data is not valid UTF-8 text.');
  }
}

class HuffmanScreen extends StatefulWidget {
  const HuffmanScreen({super.key});

  @override
  State<HuffmanScreen> createState() => _HuffmanScreenState();
}

class _HuffmanScreenState extends State<HuffmanScreen> {
  final _compressController = TextEditingController(
    text:
        'Huffman codes give shorter bit patterns to frequent bytes.\n'
        'Huffman codes give shorter bit patterns to frequent bytes.\n'
        'Huffman codes give shorter bit patterns to frequent bytes.\n',
  );
  final _decompressController = TextEditingController(
    text:
        'SEZNMQAAAB4AFAoFIAQuBUgFYQVjBWQFZQVmA2cFaQRrBWwFbQVuA28DcgVzBXUFdwSnwOVLWV3OWhd15kBtzicg',
  );
  bool _compress = true;

  @override
  void dispose() {
    _compressController.dispose();
    _decompressController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    var output = '';
    var details = '';
    var error = '';
    try {
      if (_compress) {
        final bytes = utf8.encode(_compressController.text);
        final compressed = huffmanCompress(bytes);
        output = base64Encode(compressed);
        final percentage = bytes.isEmpty
            ? 0
            : (compressed.length / bytes.length * 100).round();
        details =
            '${bytes.length} input byte(s) → ${compressed.length} '
            'compressed byte(s) · $percentage% of original · '
            '${bytes.toSet().length} distinct symbol(s)';
      } else {
        output = huffmanDecompressBase64ToText(_decompressController.text);
        details = '${utf8.encode(output).length} decompressed byte(s)';
      }
    } on FormatException catch (caught) {
      error = caught.message;
    } on ArgumentError catch (caught) {
      error = '${caught.message}';
    }
    final report = '$output\n$details';
    return Scaffold(
      appBar: AppBar(
        title: const Text('Huffman Coding Compressor & Decompressor'),
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text(
            'Compress UTF-8 text with canonical Huffman coding and a '
            'self-describing HFM1 header, or decompress Base64 Huffman data '
            'back to text, entirely offline.',
            style: theme.textTheme.bodyMedium,
          ),
          const SizedBox(height: 16),
          SegmentedButton<bool>(
            segments: const [
              ButtonSegment(
                value: true,
                label: Text('Compress'),
                icon: Icon(Icons.compress_outlined),
              ),
              ButtonSegment(
                value: false,
                label: Text('Decompress'),
                icon: Icon(Icons.expand_outlined),
              ),
            ],
            selected: {_compress},
            onSelectionChanged: (selection) {
              setState(() => _compress = selection.first);
            },
          ),
          const SizedBox(height: 16),
          if (_compress)
            TextField(
              controller: _compressController,
              minLines: 6,
              maxLines: 14,
              onChanged: (_) => setState(() {}),
              decoration: const InputDecoration(
                labelText: 'Input text',
                helperText: 'UTF-8 text to compress with Huffman coding.',
                alignLabelWithHint: true,
                border: OutlineInputBorder(),
              ),
            )
          else
            TextField(
              controller: _decompressController,
              minLines: 4,
              maxLines: 10,
              onChanged: (_) => setState(() {}),
              style: const TextStyle(fontFamily: 'monospace'),
              decoration: const InputDecoration(
                labelText: 'Huffman Base64',
                helperText: 'HFM1 Huffman stream encoded as Base64.',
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
                          _compress ? 'Huffman Base64' : 'Decompressed text',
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
                    style: TextStyle(
                      fontFamily: _compress ? 'monospace' : null,
                      fontSize: 15,
                    ),
                  ),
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
