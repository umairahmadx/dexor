import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../../core/widgets/shared_widgets.dart';

const ulidAlphabet = '0123456789ABCDEFGHJKMNPQRSTVWXYZ';
const _maxTimestampMs = 0xFFFFFFFFFFFF;

String _encodeBase32Value(BigInt value, int length) {
  final alphabetSize = BigInt.from(32);
  final mask = BigInt.from(31);
  final chars = List<String>.filled(length, '0');
  var remaining = value;
  for (var index = length - 1; index >= 0; index--) {
    chars[index] = ulidAlphabet[(remaining & mask).toInt()];
    remaining ~/= alphabetSize;
  }
  if (remaining > BigInt.zero) {
    throw RangeError('Value does not fit in $length Base32 characters.');
  }
  return chars.join();
}

BigInt _decodeBase32Value(String chars) {
  final radix = BigInt.from(32);
  var value = BigInt.zero;
  for (final rune in chars.runes) {
    final char = String.fromCharCode(rune);
    final digit = ulidAlphabet.indexOf(char);
    if (digit < 0) {
      throw FormatException('Invalid ULID character "$char".');
    }
    value = value * radix + BigInt.from(digit);
  }
  return value;
}

/// Generates a canonical 26-character Crockford Base32 ULID.
String generateUlid({DateTime? timestamp, math.Random? random}) {
  final moment = (timestamp ?? DateTime.now()).toUtc();
  final milliseconds = moment.millisecondsSinceEpoch;
  if (milliseconds < 0 || milliseconds > _maxTimestampMs) {
    throw RangeError('ULID timestamp must be between 1970 and year 10889.');
  }
  final rng = random ?? math.Random.secure();
  var randomValue = BigInt.zero;
  for (var index = 0; index < 10; index++) {
    randomValue = (randomValue << 8) + BigInt.from(rng.nextInt(256));
  }
  final timePart = _encodeBase32Value(BigInt.from(milliseconds), 10);
  final randomPart = _encodeBase32Value(randomValue, 16);
  return '$timePart$randomPart';
}

class UlidInfo {
  const UlidInfo({
    required this.ulid,
    required this.timestamp,
    required this.timestampMs,
    required this.randomness,
  });

  final String ulid;
  final DateTime timestamp;
  final int timestampMs;
  final String randomness;

  String get report {
    final buffer = StringBuffer()
      ..writeln('ULID: $ulid')
      ..writeln('Timestamp: ${timestamp.toIso8601String()}')
      ..writeln('Timestamp (ms): $timestampMs')
      ..writeln('Randomness: $randomness');
    return buffer.toString().trimRight();
  }
}

/// Parses a ULID, validates its alphabet/range, and extracts its timestamp.
UlidInfo parseUlid(String input) {
  final raw = input.trim().toUpperCase();
  if (raw.isEmpty) {
    throw const FormatException('Enter a ULID.');
  }
  if (raw.length != 26) {
    throw FormatException('ULID must be 26 characters (got ${raw.length}).');
  }
  for (final rune in raw.runes) {
    final char = String.fromCharCode(rune);
    if (!ulidAlphabet.contains(char)) {
      throw FormatException('Invalid ULID character "$char".');
    }
  }
  final timePart = raw.substring(0, 10);
  final randomPart = raw.substring(10);
  final timestampValue = _decodeBase32Value(timePart);
  if (timestampValue > BigInt.from(_maxTimestampMs)) {
    throw const FormatException('ULID timestamp overflows 48 bits.');
  }
  _decodeBase32Value(randomPart);
  final milliseconds = timestampValue.toInt();
  return UlidInfo(
    ulid: raw,
    timestamp: DateTime.fromMillisecondsSinceEpoch(milliseconds, isUtc: true),
    timestampMs: milliseconds,
    randomness: randomPart,
  );
}

class UlidScreen extends StatefulWidget {
  const UlidScreen({super.key});

  @override
  State<UlidScreen> createState() => _UlidScreenState();
}

class _UlidScreenState extends State<UlidScreen> {
  final _countController = TextEditingController(text: '5');
  final _inspectController = TextEditingController();
  late String _output;
  String _error = '';

  @override
  void initState() {
    super.initState();
    _output = _buildUlids(5);
  }

  @override
  void dispose() {
    _countController.dispose();
    _inspectController.dispose();
    super.dispose();
  }

  String _buildUlids(int count) {
    final moment = DateTime.now().toUtc();
    return List.generate(
      count,
      (_) => generateUlid(timestamp: moment),
    ).join('\n');
  }

  void _generate() {
    final count = int.tryParse(_countController.text.trim());
    if (count == null || count < 1 || count > 1000) {
      setState(() {
        _output = '';
        _error = 'Count must be a whole number from 1 to 1000.';
      });
      return;
    }
    setState(() {
      _output = _buildUlids(count);
      _error = '';
    });
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    UlidInfo? info;
    var inspectError = '';
    final inspectText = _inspectController.text.trim();
    if (inspectText.isNotEmpty) {
      try {
        info = parseUlid(inspectText);
      } on FormatException catch (exception) {
        inspectError = exception.message;
      }
    }
    final combinedOutput = _error.isEmpty ? _output : '';
    final inspectReport = info?.report ?? '';
    return Scaffold(
      appBar: AppBar(
        title: const Text('ULID Generator'),
        actions: [
          if (combinedOutput.isNotEmpty)
            CopyButton(text: combinedOutput, label: 'Copy ULIDs'),
        ],
      ),
      body: Column(
        children: [
          Expanded(
            child: SplitPane(
              left: Column(
                children: [
                  Padding(
                    padding: const EdgeInsets.fromLTRB(12, 12, 12, 0),
                    child: Row(
                      children: [
                        SizedBox(
                          width: 130,
                          child: TextField(
                            controller: _countController,
                            keyboardType: TextInputType.number,
                            onSubmitted: (_) => _generate(),
                            decoration: const InputDecoration(
                              labelText: 'Count',
                              border: OutlineInputBorder(),
                              isDense: true,
                            ),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: FilledButton.tonalIcon(
                            onPressed: _generate,
                            icon: const Icon(Icons.refresh),
                            label: const Text('Generate ULIDs'),
                          ),
                        ),
                      ],
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.all(12),
                    child: Align(
                      alignment: Alignment.centerLeft,
                      child: Text(
                        'Generated ULIDs',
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
                      padding: const EdgeInsets.fromLTRB(12, 0, 12, 12),
                      child: ThemedCodeEditor(
                        initialValue: combinedOutput,
                        onChanged: (_) {},
                        readOnly: true,
                        hint: 'ULIDs will appear here',
                        minLines: 6,
                      ),
                    ),
                  ),
                ],
              ),
              right: Column(
                children: [
                  Padding(
                    padding: const EdgeInsets.all(12),
                    child: TextField(
                      controller: _inspectController,
                      onChanged: (_) => setState(() {}),
                      decoration: const InputDecoration(
                        labelText: 'Inspect ULID',
                        hintText: '01ARZ3NDEKTSV4RRFFQ69G5FAV',
                        border: OutlineInputBorder(),
                      ),
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 12),
                    child: Align(
                      alignment: Alignment.centerLeft,
                      child: Text(
                        'ULID details',
                        style: theme.textTheme.titleSmall?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ),
                  if (inspectError.isNotEmpty)
                    Padding(
                      padding: const EdgeInsets.fromLTRB(12, 8, 12, 0),
                      child: Align(
                        alignment: Alignment.centerLeft,
                        child: Text(
                          inspectError,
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
                        initialValue: inspectReport,
                        onChanged: (_) {},
                        readOnly: true,
                        hint:
                            'Paste a ULID to inspect its timestamp and randomness',
                        minLines: 6,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          ToolStatusBar(
            info: [
              if (_error.isNotEmpty) 'Error',
              if (combinedOutput.isNotEmpty)
                '${combinedOutput.split('\n').length} ULID(s)',
              if (info != null) 'Valid ULID',
              if (inspectError.isNotEmpty) 'Invalid ULID',
            ],
          ),
        ],
      ),
    );
  }
}
