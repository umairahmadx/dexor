import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter/material.dart';

import '../../../core/widgets/shared_widgets.dart';
import '../../security/blake2/blake2_screen.dart';

const int argon2MaxPasses = 32;
const int argon2MaxMemoryKib = 4096;
const int argon2MaxParallelism = 8;
const int argon2MaxTagLength = 1024;
const int argon2MaxPasswordBytes = 100000;
const int argon2MinSaltBytes = 8;
const int argon2MaxSaltBytes = 1024;
const int argon2MaxSecretBytes = 1024;
const int argon2MaxAssociatedDataBytes = 1024;

List<int> _argon2Le32(int value) => [
  value & 0xFF,
  (value >> 8) & 0xFF,
  (value >> 16) & 0xFF,
  (value >> 24) & 0xFF,
];

int _argon2Rotr64(int value, int shift) =>
    (value >>> shift) | (value << (64 - shift));

int _argon2BlaMka(int x, int y) {
  const mask = 0xFFFFFFFF;
  final product = (x & mask) * (y & mask);
  return x + y + (product << 1);
}

void _argon2G(List<int> v, int a, int b, int c, int d) {
  v[a] = _argon2BlaMka(v[a], v[b]);
  v[d] = _argon2Rotr64(v[d] ^ v[a], 32);
  v[c] = _argon2BlaMka(v[c], v[d]);
  v[b] = _argon2Rotr64(v[b] ^ v[c], 24);
  v[a] = _argon2BlaMka(v[a], v[b]);
  v[d] = _argon2Rotr64(v[d] ^ v[a], 16);
  v[c] = _argon2BlaMka(v[c], v[d]);
  v[b] = _argon2Rotr64(v[b] ^ v[c], 63);
}

final List<List<int>> _argon2RowIndices = List.generate(
  8,
  (row) => List.generate(16, (column) => row * 16 + column),
);

final List<List<int>> _argon2ColumnIndices = List.generate(8, (column) {
  final indices = <int>[];
  for (var pair = 0; pair < 8; pair++) {
    indices.add(column * 2 + pair * 16);
    indices.add(column * 2 + pair * 16 + 1);
  }
  return indices;
});

void _argon2Round(List<int> v, List<int> index) {
  _argon2G(v, index[0], index[4], index[8], index[12]);
  _argon2G(v, index[1], index[5], index[9], index[13]);
  _argon2G(v, index[2], index[6], index[10], index[14]);
  _argon2G(v, index[3], index[7], index[11], index[15]);
  _argon2G(v, index[0], index[5], index[10], index[15]);
  _argon2G(v, index[1], index[6], index[11], index[12]);
  _argon2G(v, index[2], index[7], index[8], index[13]);
  _argon2G(v, index[3], index[4], index[9], index[14]);
}

void _argon2FillBlock(
  List<int> previous,
  List<int> reference,
  List<int> next, {
  required bool withXor,
}) {
  final blockR = List<int>.filled(128, 0);
  final blockTmp = List<int>.filled(128, 0);
  for (var i = 0; i < 128; i++) {
    final value = previous[i] ^ reference[i];
    blockR[i] = value;
    blockTmp[i] = withXor ? value ^ next[i] : value;
  }
  for (final indices in _argon2RowIndices) {
    _argon2Round(blockR, indices);
  }
  for (final indices in _argon2ColumnIndices) {
    _argon2Round(blockR, indices);
  }
  for (var i = 0; i < 128; i++) {
    next[i] = blockTmp[i] ^ blockR[i];
  }
}

List<int> _argon2WordsFromBytes(List<int> bytes) {
  final words = List<int>.filled(128, 0);
  for (var i = 0; i < 128; i++) {
    var value = 0;
    for (var j = 0; j < 8; j++) {
      value |= bytes[i * 8 + j] << (8 * j);
    }
    words[i] = value;
  }
  return words;
}

Uint8List _argon2BytesFromWords(List<int> words) {
  final bytes = Uint8List(1024);
  for (var i = 0; i < 128; i++) {
    final word = words[i];
    for (var j = 0; j < 8; j++) {
      bytes[i * 8 + j] = (word >>> (8 * j)) & 0xFF;
    }
  }
  return bytes;
}

Uint8List _argon2HPrime(int outputLength, List<int> input) {
  if (outputLength <= 64) {
    return blake2bBytes([
      ..._argon2Le32(outputLength),
      ...input,
    ], digestLength: outputLength);
  }
  final rounds = (outputLength + 31) ~/ 32 - 2;
  final out = BytesBuilder(copy: false);
  var previous = blake2bBytes([
    ..._argon2Le32(outputLength),
    ...input,
  ], digestLength: 64);
  for (var i = 0; i < rounds; i++) {
    if (i > 0) {
      previous = blake2bBytes(previous, digestLength: 64);
    }
    out.add(previous.sublist(0, 32));
  }
  final remaining = outputLength - 32 * rounds;
  out.add(blake2bBytes(previous, digestLength: remaining));
  return out.toBytes();
}

List<int> _argon2NextAddresses(List<int> inputBlock, List<int> zeroBlock) {
  inputBlock[6] = inputBlock[6] + 1;
  final addressBlock = List<int>.filled(128, 0);
  _argon2FillBlock(zeroBlock, inputBlock, addressBlock, withXor: false);
  _argon2FillBlock(zeroBlock, addressBlock, addressBlock, withXor: false);
  return addressBlock;
}

int _argon2IndexAlpha({
  required int pass,
  required int slice,
  required int index,
  required bool sameLane,
  required int pseudoRand,
  required int laneLength,
  required int segmentLength,
}) {
  int referenceAreaSize;
  if (pass == 0) {
    if (slice == 0) {
      referenceAreaSize = index - 1;
    } else if (sameLane) {
      referenceAreaSize = slice * segmentLength + index - 1;
    } else {
      referenceAreaSize = slice * segmentLength + (index == 0 ? -1 : 0);
    }
  } else {
    if (sameLane) {
      referenceAreaSize = laneLength - segmentLength + index - 1;
    } else {
      referenceAreaSize = laneLength - segmentLength + (index == 0 ? -1 : 0);
    }
  }
  final j1 = BigInt.from(pseudoRand & 0xFFFFFFFF);
  var relative = (j1 * j1) >> 32;
  final area = BigInt.from(referenceAreaSize);
  relative = area - BigInt.one - ((area * relative) >> 32);
  var startPosition = 0;
  if (pass != 0) {
    startPosition = slice == 3 ? 0 : (slice + 1) * segmentLength;
  }
  final absolute =
      (BigInt.from(startPosition) + relative) % BigInt.from(laneLength);
  return absolute.toInt();
}

void _argon2ValidateBytes(
  List<int> bytes, {
  required String label,
  int? minLength,
  required int maxLength,
}) {
  if (minLength != null && bytes.length < minLength) {
    throw ArgumentError(
      '$label must be at least $minLength bytes (got ${bytes.length}).',
    );
  }
  if (bytes.length > maxLength) {
    throw ArgumentError('$label must be at most $maxLength bytes.');
  }
  for (final byte in bytes) {
    if (byte < 0 || byte > 255) {
      throw ArgumentError('$label bytes must be between 0 and 255.');
    }
  }
}

void _argon2ValidateParameters({
  required List<int> password,
  required List<int> salt,
  required int passes,
  required int memoryKib,
  required int parallelism,
  required int tagLength,
  required List<int> secret,
  required List<int> associatedData,
}) {
  if (parallelism < 1 || parallelism > argon2MaxParallelism) {
    throw ArgumentError(
      'Parallelism must be between 1 and $argon2MaxParallelism lanes.',
    );
  }
  if (passes < 1 || passes > argon2MaxPasses) {
    throw ArgumentError('Iterations must be between 1 and $argon2MaxPasses.');
  }
  if (memoryKib < 8 * parallelism) {
    throw ArgumentError(
      'Memory must be at least ${8 * parallelism} KiB for '
      '$parallelism lane(s).',
    );
  }
  if (memoryKib > argon2MaxMemoryKib) {
    throw ArgumentError('Memory must be at most $argon2MaxMemoryKib KiB.');
  }
  if (tagLength < 4 || tagLength > argon2MaxTagLength) {
    throw ArgumentError(
      'Tag length must be between 4 and $argon2MaxTagLength bytes.',
    );
  }
  _argon2ValidateBytes(
    password,
    label: 'Password',
    maxLength: argon2MaxPasswordBytes,
  );
  _argon2ValidateBytes(
    salt,
    label: 'Salt',
    minLength: argon2MinSaltBytes,
    maxLength: argon2MaxSaltBytes,
  );
  _argon2ValidateBytes(
    secret,
    label: 'Secret',
    maxLength: argon2MaxSecretBytes,
  );
  _argon2ValidateBytes(
    associatedData,
    label: 'Associated data',
    maxLength: argon2MaxAssociatedDataBytes,
  );
}

String _argon2Base64NoPad(List<int> bytes) =>
    base64Encode(bytes).replaceAll('=', '');

class Argon2idResult {
  const Argon2idResult({
    required this.tag,
    required this.hex,
    required this.phc,
    required this.memoryKib,
    required this.adjustedMemoryKib,
    required this.passes,
    required this.parallelism,
    required this.tagLength,
  });

  final Uint8List tag;
  final String hex;
  final String phc;
  final int memoryKib;
  final int adjustedMemoryKib;
  final int passes;
  final int parallelism;
  final int tagLength;
}

Argon2idResult computeArgon2id({
  required List<int> password,
  required List<int> salt,
  int passes = 3,
  int memoryKib = 64,
  int parallelism = 1,
  int tagLength = 32,
  List<int> secret = const [],
  List<int> associatedData = const [],
}) {
  _argon2ValidateParameters(
    password: password,
    salt: salt,
    passes: passes,
    memoryKib: memoryKib,
    parallelism: parallelism,
    tagLength: tagLength,
    secret: secret,
    associatedData: associatedData,
  );
  final adjustedBlocks = 4 * parallelism * (memoryKib ~/ (4 * parallelism));
  final adjustedMemoryKib = adjustedBlocks;
  final laneLength = adjustedBlocks ~/ parallelism;
  final segmentLength = laneLength ~/ 4;

  final h0Input = <int>[
    ..._argon2Le32(parallelism),
    ..._argon2Le32(tagLength),
    ..._argon2Le32(memoryKib),
    ..._argon2Le32(passes),
    ..._argon2Le32(0x13),
    ..._argon2Le32(2),
    ..._argon2Le32(password.length),
    ...password,
    ..._argon2Le32(salt.length),
    ...salt,
    ..._argon2Le32(secret.length),
    ...secret,
    ..._argon2Le32(associatedData.length),
    ...associatedData,
  ];
  final h0 = blake2bBytes(h0Input, digestLength: 64);

  final memory = List<List<int>>.generate(
    adjustedBlocks,
    (_) => List<int>.filled(128, 0),
  );
  for (var lane = 0; lane < parallelism; lane++) {
    final base = lane * laneLength;
    memory[base] = _argon2WordsFromBytes(
      _argon2HPrime(1024, [...h0, ..._argon2Le32(0), ..._argon2Le32(lane)]),
    );
    memory[base + 1] = _argon2WordsFromBytes(
      _argon2HPrime(1024, [...h0, ..._argon2Le32(1), ..._argon2Le32(lane)]),
    );
  }

  for (var pass = 0; pass < passes; pass++) {
    for (var slice = 0; slice < 4; slice++) {
      for (var lane = 0; lane < parallelism; lane++) {
        final dataIndependent = pass == 0 && slice < 2;
        late List<int> zeroBlock;
        late List<int> inputBlock;
        List<int>? addressBlock;
        if (dataIndependent) {
          zeroBlock = List<int>.filled(128, 0);
          inputBlock = List<int>.filled(128, 0);
          inputBlock[0] = pass;
          inputBlock[1] = lane;
          inputBlock[2] = slice;
          inputBlock[3] = adjustedBlocks;
          inputBlock[4] = passes;
          inputBlock[5] = 2;
          if (pass == 0 && slice == 0) {
            addressBlock = _argon2NextAddresses(inputBlock, zeroBlock);
          }
        }
        var startingIndex = 0;
        if (pass == 0 && slice == 0) startingIndex = 2;
        var currOffset =
            lane * laneLength + slice * segmentLength + startingIndex;
        var prevOffset = currOffset % laneLength == 0
            ? currOffset + laneLength - 1
            : currOffset - 1;
        for (var i = startingIndex; i < segmentLength; i++) {
          if (currOffset % laneLength == 1) {
            prevOffset = currOffset - 1;
          }
          int pseudoRand;
          if (dataIndependent) {
            if (i % 128 == 0) {
              addressBlock = _argon2NextAddresses(inputBlock, zeroBlock);
            }
            pseudoRand = addressBlock![i % 128];
          } else {
            pseudoRand = memory[prevOffset][0];
          }
          var referenceLane = (pseudoRand >>> 32) % parallelism;
          if (pass == 0 && slice == 0) {
            referenceLane = lane;
          }
          final referenceIndex = _argon2IndexAlpha(
            pass: pass,
            slice: slice,
            index: i,
            sameLane: referenceLane == lane,
            pseudoRand: pseudoRand & 0xFFFFFFFF,
            laneLength: laneLength,
            segmentLength: segmentLength,
          );
          final referenceOffset = referenceLane * laneLength + referenceIndex;
          _argon2FillBlock(
            memory[prevOffset],
            memory[referenceOffset],
            memory[currOffset],
            withXor: pass != 0,
          );
          currOffset++;
          prevOffset++;
        }
      }
    }
  }

  final finalBlock = List<int>.filled(128, 0);
  for (var lane = 0; lane < parallelism; lane++) {
    final lastBlock = memory[lane * laneLength + laneLength - 1];
    for (var i = 0; i < 128; i++) {
      finalBlock[i] ^= lastBlock[i];
    }
  }
  final tag = _argon2HPrime(tagLength, _argon2BytesFromWords(finalBlock));
  final hex = tag.map((byte) => byte.toRadixString(16).padLeft(2, '0')).join();
  final phc =
      '\$argon2id\$v=19\$m=$memoryKib,t=$passes,p=$parallelism'
      '\$${_argon2Base64NoPad(salt)}\$${_argon2Base64NoPad(tag)}';
  return Argon2idResult(
    tag: tag,
    hex: hex,
    phc: phc,
    memoryKib: memoryKib,
    adjustedMemoryKib: adjustedMemoryKib,
    passes: passes,
    parallelism: parallelism,
    tagLength: tagLength,
  );
}

Uint8List argon2idTag({
  required List<int> password,
  required List<int> salt,
  int passes = 3,
  int memoryKib = 64,
  int parallelism = 1,
  int tagLength = 32,
  List<int> secret = const [],
  List<int> associatedData = const [],
}) => computeArgon2id(
  password: password,
  salt: salt,
  passes: passes,
  memoryKib: memoryKib,
  parallelism: parallelism,
  tagLength: tagLength,
  secret: secret,
  associatedData: associatedData,
).tag;

String argon2idHex({
  required List<int> password,
  required List<int> salt,
  int passes = 3,
  int memoryKib = 64,
  int parallelism = 1,
  int tagLength = 32,
  List<int> secret = const [],
  List<int> associatedData = const [],
}) => computeArgon2id(
  password: password,
  salt: salt,
  passes: passes,
  memoryKib: memoryKib,
  parallelism: parallelism,
  tagLength: tagLength,
  secret: secret,
  associatedData: associatedData,
).hex;

String argon2idPhcString({
  required List<int> password,
  required List<int> salt,
  int passes = 3,
  int memoryKib = 64,
  int parallelism = 1,
  int tagLength = 32,
  List<int> secret = const [],
  List<int> associatedData = const [],
}) => computeArgon2id(
  password: password,
  salt: salt,
  passes: passes,
  memoryKib: memoryKib,
  parallelism: parallelism,
  tagLength: tagLength,
  secret: secret,
  associatedData: associatedData,
).phc;

class Argon2idScreen extends StatefulWidget {
  const Argon2idScreen({super.key});

  @override
  State<Argon2idScreen> createState() => _Argon2idScreenState();
}

class _Argon2idScreenState extends State<Argon2idScreen> {
  final _passwordController = TextEditingController(
    text: 'correct horse battery staple',
  );
  final _saltController = TextEditingController(text: 'dexor-offline-salt');
  final _memoryController = TextEditingController(text: '64');
  final _passesController = TextEditingController(text: '3');
  final _parallelismController = TextEditingController(text: '1');
  final _tagLengthController = TextEditingController(text: '32');
  Argon2idResult? _result;
  String _error = '';

  @override
  void initState() {
    super.initState();
    _derive();
  }

  @override
  void dispose() {
    _passwordController.dispose();
    _saltController.dispose();
    _memoryController.dispose();
    _passesController.dispose();
    _parallelismController.dispose();
    _tagLengthController.dispose();
    super.dispose();
  }

  int _parseNumber(TextEditingController controller, String label) {
    final value = int.tryParse(controller.text.trim());
    if (value == null) {
      throw FormatException('$label must be a whole number.');
    }
    return value;
  }

  void _derive() {
    Argon2idResult? result;
    var error = '';
    try {
      result = computeArgon2id(
        password: utf8.encode(_passwordController.text),
        salt: utf8.encode(_saltController.text.trim()),
        passes: _parseNumber(_passesController, 'Iterations'),
        memoryKib: _parseNumber(_memoryController, 'Memory'),
        parallelism: _parseNumber(_parallelismController, 'Parallelism'),
        tagLength: _parseNumber(_tagLengthController, 'Tag length'),
      );
    } on FormatException catch (caught) {
      error = caught.message;
    } on ArgumentError catch (caught) {
      error = '${caught.message}';
    }
    _result = result;
    _error = error;
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final result = _result;
    final details = result == null
        ? ''
        : 'Argon2id v1.3 · ${result.memoryKib} KiB requested '
              '(${result.adjustedMemoryKib} KiB used) · '
              '${result.passes} iteration(s) · '
              '${result.parallelism} lane(s) · '
              '${result.tagLength}-byte tag';
    final report = result == null
        ? ''
        : '${result.phc}\nHex: ${result.hex}\n$details';
    return Scaffold(
      appBar: AppBar(title: const Text('Argon2id Password Hasher')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text(
            'Derive Argon2id v1.3 memory-hard password hashes locally with '
            'configurable memory, iterations, lanes, and output length.',
            style: theme.textTheme.bodyMedium,
          ),
          const SizedBox(height: 16),
          TextField(
            controller: _passwordController,
            minLines: 2,
            maxLines: 6,
            decoration: const InputDecoration(
              labelText: 'Password',
              helperText: 'Hashed as UTF-8 bytes; never leaves this device.',
              alignLabelWithHint: true,
              border: OutlineInputBorder(),
            ),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _saltController,
            decoration: const InputDecoration(
              labelText: 'Salt (UTF-8)',
              helperText: 'At least 8 bytes. Use a unique random salt.',
              border: OutlineInputBorder(),
            ),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: TextField(
                  controller: _memoryController,
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(
                    labelText: 'Memory (KiB)',
                    helperText: '8–4096 KiB',
                    border: OutlineInputBorder(),
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: TextField(
                  controller: _passesController,
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(
                    labelText: 'Iterations',
                    helperText: '1–32 passes',
                    border: OutlineInputBorder(),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: TextField(
                  controller: _parallelismController,
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(
                    labelText: 'Parallelism',
                    helperText: '1–8 lanes',
                    border: OutlineInputBorder(),
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: TextField(
                  controller: _tagLengthController,
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(
                    labelText: 'Tag length (bytes)',
                    helperText: '4–1024 bytes',
                    border: OutlineInputBorder(),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          FilledButton.icon(
            onPressed: () => setState(_derive),
            icon: const Icon(Icons.key_outlined),
            label: const Text('Derive key'),
          ),
          if (_error.isNotEmpty) ...[
            const SizedBox(height: 12),
            Text(
              _error,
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
                          'Argon2id hash',
                          style: theme.textTheme.titleSmall?.copyWith(
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                      CopyButton(text: report),
                    ],
                  ),
                  const SizedBox(height: 8),
                  if (result == null)
                    Text(
                      'Enter valid parameters and tap Derive key.',
                      style: theme.textTheme.bodySmall,
                    )
                  else ...[
                    SelectableText(
                      result.phc,
                      style: const TextStyle(
                        fontFamily: 'monospace',
                        fontSize: 14,
                      ),
                    ),
                    const SizedBox(height: 8),
                    SelectableText(
                      result.hex,
                      style: const TextStyle(
                        fontFamily: 'monospace',
                        fontSize: 14,
                      ),
                    ),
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
