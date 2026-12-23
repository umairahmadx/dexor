import 'package:flutter/material.dart';

const _onesWords = <String, int>{
  'zero': 0,
  'one': 1,
  'two': 2,
  'three': 3,
  'four': 4,
  'five': 5,
  'six': 6,
  'seven': 7,
  'eight': 8,
  'nine': 9,
  'ten': 10,
  'eleven': 11,
  'twelve': 12,
  'thirteen': 13,
  'fourteen': 14,
  'fifteen': 15,
  'sixteen': 16,
  'seventeen': 17,
  'eighteen': 18,
  'nineteen': 19,
};

const _tensWords = <String, int>{
  'twenty': 20,
  'thirty': 30,
  'forty': 40,
  'fifty': 50,
  'sixty': 60,
  'seventy': 70,
  'eighty': 80,
  'ninety': 90,
};

final _scaleWords = <String, BigInt>{
  'thousand': BigInt.from(1000),
  'million': BigInt.from(1000000),
  'billion': BigInt.from(1000000000),
  'trillion': BigInt.from(1000000000000),
  'quadrillion': BigInt.from(1000000000000000),
  'quintillion': BigInt.from(1000000000000000000),
};

/// Parses English number words such as "two thousand twenty-six" into a
/// signed [BigInt]. Supports values from quintillions down to zero.
BigInt parseNumberWords(String input) {
  if (input.length > 1000) {
    throw ArgumentError('Number words input must be at most 1000 characters.');
  }
  var normalized = input.toLowerCase();
  normalized = normalized.replaceAll(RegExp(r'[-–—]'), ' ');
  normalized = normalized.replaceAll(',', ' ');
  final rawTokens = normalized
      .split(RegExp(r'\s+'))
      .where((token) => token.isNotEmpty)
      .toList();
  if (rawTokens.isEmpty) {
    throw const FormatException('Enter number words to parse.');
  }
  var tokens = rawTokens;
  var negative = false;
  if (tokens.first == 'minus' || tokens.first == 'negative') {
    negative = true;
    tokens = tokens.sublist(1);
    if (tokens.isEmpty) {
      throw const FormatException('Missing number after sign word.');
    }
  }
  tokens = tokens.where((token) => token != 'and').toList();
  if (tokens.isEmpty) {
    throw const FormatException('Enter number words to parse.');
  }

  var total = BigInt.zero;
  var groupValue = 0;
  var belowState = 0; // 0 empty, 1 after tens, 2 complete below-100 part
  var hundredUsed = false;
  var groupStarted = false;
  var started = false;
  BigInt? lastScale;
  var sawZero = false;

  void resetGroup() {
    groupValue = 0;
    belowState = 0;
    hundredUsed = false;
    groupStarted = false;
  }

  for (final token in tokens) {
    if (_onesWords.containsKey(token)) {
      final value = _onesWords[token]!;
      if (value == 0) {
        if (started || sawZero) {
          throw FormatException('Unexpected word "$token" in number.');
        }
        sawZero = true;
        started = true;
        continue;
      }
      if (sawZero) {
        throw FormatException('Unexpected word "$token" after zero.');
      }
      if (value >= 10) {
        if (belowState != 0) {
          throw FormatException('Unexpected word "$token" in number.');
        }
        groupValue += value;
        belowState = 2;
      } else {
        if (belowState == 2) {
          throw FormatException('Unexpected word "$token" in number.');
        }
        groupValue += value;
        belowState = 2;
      }
      groupStarted = true;
      started = true;
      continue;
    }
    if (_tensWords.containsKey(token)) {
      if (sawZero) {
        throw FormatException('Unexpected word "$token" after zero.');
      }
      if (belowState != 0) {
        throw FormatException('Unexpected word "$token" after another value.');
      }
      groupValue += _tensWords[token]!;
      belowState = 1;
      groupStarted = true;
      started = true;
      continue;
    }
    if (token == 'hundred') {
      if (sawZero) {
        throw FormatException('Unexpected word "$token" after zero.');
      }
      if (!groupStarted ||
          hundredUsed ||
          belowState != 2 ||
          groupValue < 1 ||
          groupValue > 9) {
        throw const FormatException('Hundred must follow a single digit 1–9.');
      }
      groupValue *= 100;
      hundredUsed = true;
      belowState = 0;
      started = true;
      continue;
    }
    if (_scaleWords.containsKey(token)) {
      if (sawZero) {
        throw FormatException('Unexpected word "$token" after zero.');
      }
      final scale = _scaleWords[token]!;
      if (!groupStarted || groupValue == 0) {
        throw FormatException('Unexpected scale word "$token" with no value.');
      }
      if (lastScale != null && scale >= lastScale) {
        throw FormatException('Scale word "$token" is out of order.');
      }
      total += BigInt.from(groupValue) * scale;
      lastScale = scale;
      resetGroup();
      started = true;
      continue;
    }
    throw FormatException('Unknown number word "$token".');
  }

  if (sawZero) {
    if (groupStarted || total != BigInt.zero) {
      throw const FormatException('Zero cannot be combined with other words.');
    }
    return BigInt.zero;
  }
  if (!started || (!groupStarted && total == BigInt.zero)) {
    throw const FormatException('Incomplete number.');
  }
  final result = total + BigInt.from(groupValue);
  return negative ? -result : result;
}

class WordsToNumberScreen extends StatefulWidget {
  const WordsToNumberScreen({super.key});

  @override
  State<WordsToNumberScreen> createState() => _WordsToNumberScreenState();
}

class _WordsToNumberScreenState extends State<WordsToNumberScreen> {
  final _controller = TextEditingController(text: 'two thousand twenty-six');

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final text = _controller.text.trim();
    String? result;
    String? error;
    if (text.isNotEmpty) {
      try {
        result = parseNumberWords(text).toString();
      } on FormatException catch (caught) {
        error = caught.message;
      } on ArgumentError catch (caught) {
        error = '${caught.message}';
      }
    }
    return Scaffold(
      appBar: AppBar(title: const Text('Words to Number Converter')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text(
            'Convert English number words into digits. Handles signs, '
            'hyphens, "and", and scales up to quintillion.',
            style: theme.textTheme.bodyMedium,
          ),
          const SizedBox(height: 16),
          TextField(
            controller: _controller,
            maxLines: 3,
            onChanged: (_) => setState(() {}),
            decoration: const InputDecoration(
              labelText: 'Number words',
              helperText: 'Example: one million two hundred thousand three',
              border: OutlineInputBorder(),
            ),
          ),
          const SizedBox(height: 16),
          if (error != null)
            Text(
              error,
              style: theme.textTheme.bodySmall?.copyWith(
                color: theme.colorScheme.error,
              ),
            ),
          if (result != null)
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Number',
                      style: theme.textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 8),
                    SelectableText(
                      result,
                      style: theme.textTheme.headlineSmall,
                    ),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }
}
