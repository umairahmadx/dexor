import 'package:flutter/material.dart';

import '../../../core/widgets/shared_widgets.dart';

String _incrementDigits(String digits) {
  final characters = digits.split('');
  var index = characters.length - 1;
  while (index >= 0 && characters[index] == '9') {
    characters[index] = '0';
    index--;
  }
  if (index < 0) return '1${characters.join()}';
  characters[index] = String.fromCharCode(characters[index].codeUnitAt(0) + 1);
  return characters.join();
}

String _groupDigits(
  String digits,
  String separator, {
  required bool indianGrouping,
}) {
  if (separator.isEmpty || digits.length <= 3) return digits;
  if (indianGrouping) {
    final lastThree = digits.substring(digits.length - 3);
    var rest = digits.substring(0, digits.length - 3);
    final groups = <String>[];
    while (rest.length > 2) {
      groups.insert(0, rest.substring(rest.length - 2));
      rest = rest.substring(0, rest.length - 2);
    }
    if (rest.isNotEmpty) groups.insert(0, rest);
    return '${groups.join(separator)}$separator$lastThree';
  }
  final groups = <String>[];
  for (var end = digits.length; end > 0; end -= 3) {
    final start = end - 3 < 0 ? 0 : end - 3;
    groups.insert(0, digits.substring(start, end));
  }
  return groups.join(separator);
}

List<String> _roundDecimalParts(
  String integerPart,
  String fractionPart,
  int places,
) {
  if (fractionPart.length <= places) {
    return [integerPart, fractionPart.padRight(places, '0')];
  }
  final kept = fractionPart.substring(0, places);
  final nextDigit = fractionPart.codeUnitAt(places) - 48;
  if (nextDigit < 5) return [integerPart, kept];
  if (places == 0) {
    return [_incrementDigits(integerPart), ''];
  }
  final incremented = _incrementDigits(kept);
  if (incremented.length > places) {
    return [_incrementDigits(integerPart), incremented.substring(1)];
  }
  return [integerPart, incremented];
}

/// Formats a decimal string with custom separators, grouping, and precision.
String formatNumberString(
  String input, {
  String thousandsSeparator = ',',
  String decimalSeparator = '.',
  int? decimalPlaces,
  bool indianGrouping = false,
}) {
  if (input.length > 200) {
    throw ArgumentError('Number input must be 200 characters or fewer.');
  }
  if (decimalPlaces != null && (decimalPlaces < 0 || decimalPlaces > 12)) {
    throw ArgumentError('Decimal places must be between 0 and 12.');
  }
  if (thousandsSeparator.length > 3 || decimalSeparator.length > 3) {
    throw ArgumentError('Separators must be at most 3 characters.');
  }
  if (RegExp(r'\d').hasMatch(thousandsSeparator) ||
      RegExp(r'\d').hasMatch(decimalSeparator)) {
    throw ArgumentError('Separators cannot contain digits.');
  }
  if (RegExp(r'[\r\n]').hasMatch(thousandsSeparator) ||
      RegExp(r'[\r\n]').hasMatch(decimalSeparator)) {
    throw ArgumentError('Separators cannot contain line breaks.');
  }
  if (thousandsSeparator == decimalSeparator && thousandsSeparator.isNotEmpty) {
    throw ArgumentError('Thousands and decimal separators must differ.');
  }
  final trimmed = input.trim();
  if (trimmed.isEmpty) {
    throw const FormatException('Enter a decimal number such as 1234567.89.');
  }
  final match = RegExp(r'^([+-]?)(\d+)(?:\.(\d+))?$').firstMatch(trimmed);
  if (match == null) {
    throw FormatException(
      'Invalid number "$input". Use digits with an optional decimal point.',
    );
  }
  final sign = match.group(1) ?? '';
  var integerPart = match.group(2)!.replaceFirst(RegExp(r'^0+(?=\d)'), '');
  final fractionPart = match.group(3) ?? '';
  String formattedFraction;
  if (decimalPlaces == null) {
    formattedFraction = fractionPart;
  } else {
    final parts = _roundDecimalParts(integerPart, fractionPart, decimalPlaces);
    integerPart = parts[0];
    formattedFraction = parts[1];
  }
  final grouped = _groupDigits(
    integerPart,
    thousandsSeparator,
    indianGrouping: indianGrouping,
  );
  if (formattedFraction.isEmpty) return '$sign$grouped';
  return '$sign$grouped$decimalSeparator$formattedFraction';
}

class NumberFormatterScreen extends StatefulWidget {
  const NumberFormatterScreen({super.key});

  @override
  State<NumberFormatterScreen> createState() => _NumberFormatterScreenState();
}

class _NumberFormatterScreenState extends State<NumberFormatterScreen> {
  final _numberController = TextEditingController(text: '1234567.895');
  final _thousandsController = TextEditingController(text: ',');
  final _decimalController = TextEditingController(text: '.');
  final _placesController = TextEditingController(text: '2');
  bool _indianGrouping = false;

  @override
  void dispose() {
    _numberController.dispose();
    _thousandsController.dispose();
    _decimalController.dispose();
    _placesController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    var output = '';
    var error = '';
    try {
      final placesText = _placesController.text.trim();
      int? places;
      if (placesText.isNotEmpty) {
        places = int.tryParse(placesText);
        if (places == null) {
          throw const FormatException(
            'Decimal places must be a whole number or empty.',
          );
        }
      }
      output = formatNumberString(
        _numberController.text,
        thousandsSeparator: _thousandsController.text,
        decimalSeparator: _decimalController.text,
        decimalPlaces: places,
        indianGrouping: _indianGrouping,
      );
    } on FormatException catch (exception) {
      error = exception.message;
    } on ArgumentError catch (exception) {
      error = '${exception.message}';
    }
    return Scaffold(
      appBar: AppBar(title: const Text('Number Formatter')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text(
            'Format decimal numbers with custom thousands grouping, decimal '
            'separators, fixed rounding precision, and Indian grouping style.',
            style: theme.textTheme.bodyMedium,
          ),
          const SizedBox(height: 16),
          TextField(
            controller: _numberController,
            onChanged: (_) => setState(() {}),
            style: const TextStyle(fontFamily: 'monospace'),
            decoration: const InputDecoration(
              labelText: 'Number',
              hintText: '1234567.89',
              helperText: 'Digits with optional sign and decimal point.',
              border: OutlineInputBorder(),
            ),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: TextField(
                  controller: _thousandsController,
                  onChanged: (_) => setState(() {}),
                  style: const TextStyle(fontFamily: 'monospace'),
                  decoration: const InputDecoration(
                    labelText: 'Thousands separator',
                    helperText: ', . space _ or empty.',
                    border: OutlineInputBorder(),
                    isDense: true,
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: TextField(
                  controller: _decimalController,
                  onChanged: (_) => setState(() {}),
                  style: const TextStyle(fontFamily: 'monospace'),
                  decoration: const InputDecoration(
                    labelText: 'Decimal separator',
                    helperText: '. or , or custom.',
                    border: OutlineInputBorder(),
                    isDense: true,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _placesController,
            keyboardType: TextInputType.number,
            onChanged: (_) => setState(() {}),
            decoration: const InputDecoration(
              labelText: 'Decimal places',
              helperText: '0–12, or leave empty to keep input decimals.',
              border: OutlineInputBorder(),
            ),
          ),
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            title: const Text('Indian grouping'),
            subtitle: const Text('Use 12,34,567 style grouping.'),
            value: _indianGrouping,
            onChanged: (value) => setState(() => _indianGrouping = value),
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
                          'Formatted number',
                          style: theme.textTheme.titleSmall?.copyWith(
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                      CopyButton(text: output),
                    ],
                  ),
                  const SizedBox(height: 8),
                  ThemedCodeEditor(
                    initialValue: output,
                    onChanged: (_) {},
                    readOnly: true,
                    minLines: 1,
                    maxLines: 3,
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),
          ToolStatusBar(
            info: [
              _indianGrouping ? 'Indian grouping' : '3-digit grouping',
              '${output.length} char(s)',
            ],
          ),
        ],
      ),
    );
  }
}
