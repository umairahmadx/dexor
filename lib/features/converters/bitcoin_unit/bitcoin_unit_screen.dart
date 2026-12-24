import 'package:flutter/material.dart';

const _bitcoinUnitLabels = <String, String>{
  'btc': 'BTC',
  'mbtc': 'mBTC',
  'ubtc': 'µBTC',
  'bits': 'bits',
  'satoshi': 'satoshi',
};

const _bitcoinUnitDecimals = <String, int>{
  'btc': 8,
  'mbtc': 5,
  'ubtc': 2,
  'bits': 2,
  'satoshi': 0,
};

String _normalizeBitcoinUnit(String unit) {
  final raw = unit
      .trim()
      .toLowerCase()
      .replaceAll('µ', 'u')
      .replaceAll('μ', 'u')
      .replaceAll(' ', '');
  switch (raw) {
    case 'btc':
    case 'bitcoin':
    case 'bitcoins':
      return 'btc';
    case 'mbtc':
    case 'millibtc':
    case 'millibitcoin':
    case 'millibitcoins':
      return 'mbtc';
    case 'ubtc':
    case 'microbtc':
    case 'microbitcoin':
    case 'microbitcoins':
      return 'ubtc';
    case 'bit':
    case 'bits':
      return 'bits';
    case 'sat':
    case 'sats':
    case 'satoshi':
    case 'satoshis':
      return 'satoshi';
    default:
      throw ArgumentError('Unit must be btc, mbtc, ubtc, bits, or satoshi.');
  }
}

BigInt _bitcoinFactor(String unit) =>
    BigInt.from(10).pow(_bitcoinUnitDecimals[unit]!);

/// Parses a decimal Bitcoin amount into an exact integer satoshi value.
BigInt parseBitcoinAmount(String input, {String unit = 'btc'}) {
  final normalizedUnit = _normalizeBitcoinUnit(unit);
  final trimmed = input.trim();
  if (trimmed.isEmpty) {
    throw const FormatException('Amount is required.');
  }
  if (trimmed.length > 100) {
    throw const FormatException('Amount is too long.');
  }
  if (!RegExp(r'^(?:\d+(?:\.\d*)?|\.\d+)$').hasMatch(trimmed)) {
    throw const FormatException(
      'Amount must be a non-negative decimal number.',
    );
  }
  final parts = trimmed.split('.');
  final wholeText = parts.first.isEmpty ? '0' : parts.first;
  final fractionText = parts.length > 1 ? parts[1] : '';
  final scale = _bitcoinUnitDecimals[normalizedUnit]!;
  if (fractionText.length > scale) {
    final extra = fractionText.substring(scale);
    if (extra.contains(RegExp(r'[1-9]'))) {
      throw const FormatException(
        'Amount has more precision than one satoshi allows.',
      );
    }
  }
  final clippedFraction = fractionText.length > scale
      ? fractionText.substring(0, scale)
      : fractionText;
  final normalizedFraction = clippedFraction.padRight(scale, '0');
  final factor = _bitcoinFactor(normalizedUnit);
  final whole = BigInt.parse(wholeText);
  final fraction = normalizedFraction.isEmpty
      ? BigInt.zero
      : BigInt.parse(normalizedFraction);
  return whole * factor + fraction;
}

/// Formats an exact satoshi value in the requested Bitcoin unit.
String formatBitcoinAmount(BigInt satoshis, {String unit = 'btc'}) {
  final normalizedUnit = _normalizeBitcoinUnit(unit);
  final scale = _bitcoinUnitDecimals[normalizedUnit]!;
  final factor = _bitcoinFactor(normalizedUnit);
  final negative = satoshis.isNegative;
  final absolute = negative ? -satoshis : satoshis;
  final whole = absolute ~/ factor;
  final remainder = absolute % factor;
  String text;
  if (scale == 0 || remainder == BigInt.zero) {
    text = whole.toString();
  } else {
    final fraction = remainder
        .toString()
        .padLeft(scale, '0')
        .replaceFirst(RegExp(r'0+$'), '');
    text = '$whole.$fraction';
  }
  return negative ? '-$text' : text;
}

class BitcoinAmountResult {
  const BitcoinAmountResult({required this.satoshis});

  final BigInt satoshis;

  String get btc => formatBitcoinAmount(satoshis, unit: 'btc');
  String get mbtc => formatBitcoinAmount(satoshis, unit: 'mbtc');
  String get ubtc => formatBitcoinAmount(satoshis, unit: 'ubtc');
  String get bits => formatBitcoinAmount(satoshis, unit: 'bits');
  String get satoshi => formatBitcoinAmount(satoshis, unit: 'satoshi');
}

/// Converts an amount in one Bitcoin unit into all supported units.
BitcoinAmountResult convertBitcoinAmount(String input, {String unit = 'btc'}) {
  return BitcoinAmountResult(satoshis: parseBitcoinAmount(input, unit: unit));
}

class BitcoinUnitConverterScreen extends StatefulWidget {
  const BitcoinUnitConverterScreen({super.key});

  @override
  State<BitcoinUnitConverterScreen> createState() =>
      _BitcoinUnitConverterScreenState();
}

class _BitcoinUnitConverterScreenState
    extends State<BitcoinUnitConverterScreen> {
  final _amountController = TextEditingController(text: '0.5');
  String _unit = 'btc';

  @override
  void dispose() {
    _amountController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    BitcoinAmountResult? result;
    var error = '';
    try {
      result = convertBitcoinAmount(_amountController.text, unit: _unit);
    } on FormatException catch (caught) {
      error = caught.message;
    } on ArgumentError catch (caught) {
      error = '${caught.message}';
    }
    return Scaffold(
      appBar: AppBar(title: const Text('Bitcoin Unit Converter')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text(
            'Convert Bitcoin amounts between BTC, mBTC, µBTC, bits, and '
            'satoshi with exact integer satoshi arithmetic.',
            style: theme.textTheme.bodyMedium,
          ),
          const SizedBox(height: 16),
          TextField(
            controller: _amountController,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            onChanged: (_) => setState(() {}),
            style: const TextStyle(fontFamily: 'monospace'),
            decoration: const InputDecoration(
              labelText: 'Amount',
              border: OutlineInputBorder(),
            ),
          ),
          const SizedBox(height: 12),
          DropdownButtonFormField<String>(
            isExpanded: true,
            initialValue: _unit,
            decoration: const InputDecoration(
              labelText: 'Source unit',
              border: OutlineInputBorder(),
            ),
            items: const [
              DropdownMenuItem(value: 'btc', child: Text('BTC')),
              DropdownMenuItem(value: 'mbtc', child: Text('mBTC')),
              DropdownMenuItem(value: 'ubtc', child: Text('µBTC')),
              DropdownMenuItem(value: 'bits', child: Text('bits')),
              DropdownMenuItem(value: 'satoshi', child: Text('satoshi')),
            ],
            onChanged: (value) => setState(() => _unit = value ?? 'btc'),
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
                    'Bitcoin equivalents',
                    style: theme.textTheme.titleSmall?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 8),
                  if (result != null) ...[
                    _BitcoinRow(label: 'BTC', value: result.btc),
                    _BitcoinRow(label: 'mBTC', value: result.mbtc),
                    _BitcoinRow(label: 'µBTC', value: result.ubtc),
                    _BitcoinRow(label: 'bits', value: result.bits),
                    _BitcoinRow(label: 'satoshi', value: result.satoshi),
                  ],
                ],
              ),
            ),
          ),
          const SizedBox(height: 8),
          Text(
            '1 BTC = 100,000,000 satoshi = 1,000,000 bits',
            style: theme.textTheme.bodySmall,
          ),
        ],
      ),
    );
  }
}

class _BitcoinRow extends StatelessWidget {
  const _BitcoinRow({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 3),
      child: Row(
        children: [
          SizedBox(
            width: 72,
            child: Text(
              label,
              style: const TextStyle(fontWeight: FontWeight.w600),
            ),
          ),
          Expanded(
            child: SelectableText(
              value,
              style: const TextStyle(fontFamily: 'monospace'),
            ),
          ),
        ],
      ),
    );
  }
}

// Keeps the label map referenced for easier future unit additions.
String bitcoinUnitLabel(String unit) =>
    _bitcoinUnitLabels[_normalizeBitcoinUnit(unit)] ?? unit;
