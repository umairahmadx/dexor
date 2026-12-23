import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../../core/widgets/shared_widgets.dart';

const _zhDigits = ['零', '一', '二', '三', '四', '五', '六', '七', '八', '九'];
const _zhFinancialDigits = ['零', '壹', '贰', '叁', '肆', '伍', '陆', '柒', '捌', '玖'];
const _zhSmallUnits = ['', '十', '百', '千'];
const _zhFinancialSmallUnits = ['', '拾', '佰', '仟'];
const _zhBigUnits = ['', '万', '亿'];

String _formatChineseSection(int section, bool financial) {
  final digits = financial ? _zhFinancialDigits : _zhDigits;
  final units = financial ? _zhFinancialSmallUnits : _zhSmallUnits;
  final buffer = StringBuffer();
  var started = false;
  var pendingZero = false;
  for (var position = 3; position >= 0; position--) {
    final divisor = math.pow(10, position).toInt();
    final digit = (section ~/ divisor) % 10;
    if (digit == 0) {
      if (started && section % divisor != 0) pendingZero = true;
    } else {
      if (pendingZero) {
        buffer.write(digits[0]);
        pendingZero = false;
      }
      buffer.write('${digits[digit]}${units[position]}');
      started = true;
    }
  }
  return buffer.toString();
}

/// Formats an integer from 0 to 999,999,999,999 as a Chinese numeral.
String formatChineseNumeral(int number, {bool financial = false}) {
  if (number < 0) {
    throw ArgumentError('Number must be non-negative.');
  }
  if (number > 999999999999) {
    throw ArgumentError('Number must be at most 999999999999.');
  }
  final digits = financial ? _zhFinancialDigits : _zhDigits;
  if (number == 0) return digits[0];
  final groups = <int>[];
  var remaining = number;
  while (remaining > 0) {
    groups.add(remaining % 10000);
    remaining ~/= 10000;
  }
  final parts = <String>[];
  var pendingZero = false;
  for (var index = groups.length - 1; index >= 0; index--) {
    final group = groups[index];
    if (group == 0) {
      if (parts.isNotEmpty) pendingZero = true;
      continue;
    }
    var section = _formatChineseSection(group, financial);
    if (parts.isEmpty && !financial && section.startsWith('一十')) {
      section = section.substring(1);
    }
    if (parts.isNotEmpty && (pendingZero || group < 1000)) {
      section = '${digits[0]}$section';
    }
    parts.add('$section${_zhBigUnits[index]}');
    pendingZero = false;
  }
  return parts.join();
}

const _chineseDigitValues = <String, int>{
  '零': 0,
  '〇': 0,
  '一': 1,
  '壹': 1,
  '二': 2,
  '贰': 2,
  '貳': 2,
  '两': 2,
  '兩': 2,
  '三': 3,
  '叁': 3,
  '參': 3,
  '四': 4,
  '肆': 4,
  '五': 5,
  '伍': 5,
  '六': 6,
  '陆': 6,
  '陸': 6,
  '七': 7,
  '柒': 7,
  '八': 8,
  '捌': 8,
  '九': 9,
  '玖': 9,
};

const _chineseSmallUnits = <String, int>{
  '十': 1,
  '拾': 1,
  '百': 2,
  '佰': 2,
  '千': 3,
  '仟': 3,
};

const _chineseBigUnits = <String, int>{'万': 4, '萬': 4, '亿': 8, '億': 8};

/// Parses simplified, traditional, or financial Chinese numerals.
BigInt parseChineseNumeral(String input) {
  final trimmed = input.trim();
  if (trimmed.isEmpty) {
    throw const FormatException('Chinese numeral is required.');
  }
  if (trimmed.length > 100) {
    throw ArgumentError('Chinese numeral must be at most 100 characters.');
  }
  final normalized = trimmed.replaceAll(RegExp(r'[\s,，]'), '');
  if (normalized.isEmpty) {
    throw const FormatException('Chinese numeral is required.');
  }
  if (normalized == '零' || normalized == '〇') return BigInt.zero;
  if (normalized.startsWith('零') || normalized.startsWith('〇')) {
    throw FormatException('Numeral cannot start with zero: "$input".');
  }

  BigInt total = BigInt.zero;
  BigInt sectionValue = BigInt.zero;
  int? pendingDigit;
  var lastUnitPosition = 4;
  var lastBigPosition = 9;
  var sawUnit = false;
  var zeroSeen = false;
  var zeroJustSeen = false;
  var waitingAfterZero = false;
  var sectionHasContent = false;
  var hasHigherGroup = false;

  void addPending() {
    final digit = pendingDigit;
    if (digit == null) return;
    sectionValue += BigInt.from(digit);
    pendingDigit = null;
  }

  for (final char in normalized.split('')) {
    final digit = _chineseDigitValues[char];
    if (digit != null) {
      if (digit == 0) {
        if (pendingDigit != null) {
          throw FormatException('Missing unit before zero in "$input".');
        }
        if (zeroSeen) {
          throw FormatException(
            'Consecutive zeros are not allowed in "$input".',
          );
        }
        if (!sectionHasContent) {
          if (!hasHigherGroup || waitingAfterZero) {
            throw FormatException('Unexpected zero in "$input".');
          }
          zeroSeen = true;
          zeroJustSeen = true;
          continue;
        }
        zeroSeen = true;
        zeroJustSeen = true;
        continue;
      }
      if (pendingDigit != null) {
        throw FormatException('Missing unit between digits in "$input".');
      }
      pendingDigit = digit;
      if (zeroJustSeen) {
        waitingAfterZero = true;
        zeroJustSeen = false;
      }
      sectionHasContent = true;
      continue;
    }
    final unitPosition = _chineseSmallUnits[char];
    if (unitPosition != null) {
      if (zeroJustSeen) {
        throw FormatException(
          'Zero cannot directly precede "$char" in "$input".',
        );
      }
      int value;
      if (pendingDigit != null) {
        value = pendingDigit!;
      } else if (unitPosition == 1 && !sectionHasContent) {
        value = 1;
      } else {
        throw FormatException('Missing digit before "$char" in "$input".');
      }
      if (unitPosition >= lastUnitPosition) {
        throw FormatException('Units out of order in "$input".');
      }
      if (waitingAfterZero && unitPosition >= lastUnitPosition - 1) {
        throw FormatException(
          'Invalid zero placement before "$char" in "$input".',
        );
      }
      sectionValue += BigInt.from(value) * BigInt.from(10).pow(unitPosition);
      pendingDigit = null;
      waitingAfterZero = false;
      zeroJustSeen = false;
      zeroSeen = false;
      lastUnitPosition = unitPosition;
      sawUnit = true;
      sectionHasContent = true;
      continue;
    }
    final bigPosition = _chineseBigUnits[char];
    if (bigPosition != null) {
      if (zeroJustSeen) {
        throw FormatException(
          'Zero cannot directly precede "$char" in "$input".',
        );
      }
      if (pendingDigit != null) {
        if (lastUnitPosition > 1 &&
            !waitingAfterZero &&
            lastUnitPosition != 4) {
          throw FormatException('Missing unit before "$char" in "$input".');
        }
        addPending();
      }
      if (!sectionHasContent || (sectionValue == BigInt.zero && !sawUnit)) {
        throw FormatException('Missing value before "$char" in "$input".');
      }
      if (bigPosition >= lastBigPosition) {
        throw FormatException('Big units out of order in "$input".');
      }
      total += sectionValue * BigInt.from(10).pow(bigPosition);
      lastBigPosition = bigPosition;
      hasHigherGroup = true;
      sectionValue = BigInt.zero;
      pendingDigit = null;
      lastUnitPosition = 4;
      sawUnit = false;
      zeroSeen = false;
      zeroJustSeen = false;
      waitingAfterZero = false;
      sectionHasContent = false;
      continue;
    }
    throw FormatException(
      'Unknown Chinese numeral character "$char" in "$input".',
    );
  }

  if (pendingDigit != null) {
    if (lastUnitPosition > 1 && lastUnitPosition != 4 && !waitingAfterZero) {
      throw FormatException('Missing unit after final digit in "$input".');
    }
    addPending();
  }
  if (zeroJustSeen) {
    throw FormatException('Numeral cannot end with zero in "$input".');
  }
  if (sectionHasContent || sectionValue > BigInt.zero) {
    total += sectionValue;
  } else if (!hasHigherGroup) {
    throw FormatException('No numeral value found in "$input".');
  }
  return total;
}

class ChineseNumeralConverterScreen extends StatefulWidget {
  const ChineseNumeralConverterScreen({super.key});

  @override
  State<ChineseNumeralConverterScreen> createState() =>
      _ChineseNumeralConverterScreenState();
}

class _ChineseNumeralConverterScreenState
    extends State<ChineseNumeralConverterScreen> {
  final _numberController = TextEditingController(text: '123456789');
  final _chineseController = TextEditingController(text: '一亿二千三百四十五万六千七百八十九');
  bool _financial = false;
  bool _numberToChinese = true;

  @override
  void dispose() {
    _numberController.dispose();
    _chineseController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    var output = '';
    var error = '';
    if (_numberToChinese) {
      try {
        final parsed = int.parse(_numberController.text.trim());
        output = formatChineseNumeral(parsed, financial: _financial);
      } on FormatException {
        error = 'Enter a whole number between 0 and 999999999999.';
      } on ArgumentError catch (caught) {
        error = '${caught.message}';
      }
    } else {
      try {
        output = parseChineseNumeral(_chineseController.text).toString();
      } on FormatException catch (caught) {
        error = caught.message;
      } on ArgumentError catch (caught) {
        error = '${caught.message}';
      }
    }
    return Scaffold(
      appBar: AppBar(title: const Text('Chinese Numeral Converter')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text(
            'Convert integers to and from simplified, traditional, and '
            'financial Chinese numerals up to 999,999,999,999.',
            style: theme.textTheme.bodyMedium,
          ),
          const SizedBox(height: 16),
          SegmentedButton<bool>(
            segments: const [
              ButtonSegment(value: true, label: Text('Number → Chinese')),
              ButtonSegment(value: false, label: Text('Chinese → Number')),
            ],
            selected: {_numberToChinese},
            onSelectionChanged: (selection) =>
                setState(() => _numberToChinese = selection.first),
          ),
          const SizedBox(height: 12),
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            title: const Text('Financial numerals'),
            subtitle: const Text('Use 壹贰叁… anti-fraud characters.'),
            value: _financial,
            onChanged: (value) => setState(() => _financial = value),
          ),
          const SizedBox(height: 8),
          if (_numberToChinese)
            TextField(
              controller: _numberController,
              keyboardType: TextInputType.number,
              onChanged: (_) => setState(() {}),
              decoration: const InputDecoration(
                labelText: 'Number',
                border: OutlineInputBorder(),
              ),
            )
          else
            TextField(
              controller: _chineseController,
              onChanged: (_) => setState(() {}),
              decoration: const InputDecoration(
                labelText: 'Chinese numeral',
                helperText: 'e.g. 一亿零一百万零一 / 壹万贰仟',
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
                          _numberToChinese ? 'Chinese numeral' : 'Number',
                          style: theme.textTheme.titleSmall?.copyWith(
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                      CopyButton(text: output),
                    ],
                  ),
                  const SizedBox(height: 8),
                  SelectableText(output, style: theme.textTheme.headlineSmall),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
