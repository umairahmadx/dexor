import 'package:flutter/material.dart';

class CardValidationResult {
  const CardValidationResult({
    required this.valid,
    required this.brand,
    required this.digits,
    required this.formatted,
    required this.masked,
    this.error,
  });

  final bool valid;
  final String brand;
  final String digits;
  final String formatted;
  final String masked;
  final String? error;
}

String _cardDigits(String input) => input.replaceAll(RegExp(r'[\s-]'), '');

/// Detects a payment network from the leading digits of a card number.
String detectCardBrand(String digits) {
  if (!RegExp(r'^\d+$').hasMatch(digits) || digits.isEmpty) return 'Unknown';
  final first = digits[0];
  if (first == '4') return 'Visa';
  final firstTwo = digits.length >= 2 ? int.parse(digits.substring(0, 2)) : 0;
  final firstThree = digits.length >= 3 ? int.parse(digits.substring(0, 3)) : 0;
  final firstFour = digits.length >= 4 ? int.parse(digits.substring(0, 4)) : 0;
  if ((firstTwo >= 51 && firstTwo <= 55) ||
      (firstFour >= 2221 && firstFour <= 2720)) {
    return 'Mastercard';
  }
  if (firstTwo == 34 || firstTwo == 37) return 'American Express';
  if (firstTwo == 36 || firstTwo == 38 || firstTwo == 39) {
    return 'Diners Club';
  }
  if (firstThree >= 300 && firstThree <= 305) return 'Diners Club';
  if (firstFour >= 3528 && firstFour <= 3589) return 'JCB';
  if (firstFour == 6011 ||
      firstTwo == 65 ||
      (firstThree >= 644 && firstThree <= 649)) {
    return 'Discover';
  }
  if (firstTwo == 62) return 'UnionPay';
  return 'Unknown';
}

/// Returns true when [digits] passes the Luhn checksum.
bool passesLuhn(String digits) {
  if (!RegExp(r'^\d+$').hasMatch(digits) || digits.isEmpty) return false;
  var sum = 0;
  var doubleDigit = false;
  for (var index = digits.length - 1; index >= 0; index--) {
    var value = digits.codeUnitAt(index) - 48;
    if (doubleDigit) {
      value *= 2;
      if (value > 9) value -= 9;
    }
    sum += value;
    doubleDigit = !doubleDigit;
  }
  return sum % 10 == 0;
}

bool _validLengthForBrand(String brand, int length) => switch (brand) {
  'Visa' => length == 13 || length == 16 || length == 19,
  'Mastercard' => length == 16,
  'American Express' => length == 15,
  'Diners Club' => length >= 14 && length <= 19,
  'Discover' => length >= 16 && length <= 19,
  'JCB' => length >= 16 && length <= 19,
  'UnionPay' => length >= 16 && length <= 19,
  _ => false,
};

String _groupDigits(String digits, String brand) {
  if (brand == 'American Express' && digits.length == 15) {
    return '${digits.substring(0, 4)} ${digits.substring(4, 10)} '
        '${digits.substring(10)}';
  }
  if (brand == 'Diners Club' && digits.length == 14) {
    return '${digits.substring(0, 4)} ${digits.substring(4, 10)} '
        '${digits.substring(10)}';
  }
  final groups = <String>[];
  for (var index = 0; index < digits.length; index += 4) {
    final end = index + 4 < digits.length ? index + 4 : digits.length;
    groups.add(digits.substring(index, end));
  }
  return groups.join(' ');
}

String _maskFormatted(String formatted) {
  final chars = formatted.split('');
  var visible = 4;
  for (var index = chars.length - 1; index >= 0; index--) {
    if (RegExp(r'\d').hasMatch(chars[index])) {
      if (visible > 0) {
        visible--;
      } else {
        chars[index] = '•';
      }
    }
  }
  return chars.join();
}

/// Validates a payment card number, detects its network, and formats/masks it.
CardValidationResult validatePaymentCard(String input) {
  if (input.length > 100) {
    throw ArgumentError('Card input must be at most 100 characters.');
  }
  final compact = _cardDigits(input).toUpperCase();
  final brand = compact.isEmpty ? 'Unknown' : detectCardBrand(compact);
  final formatted = compact.isEmpty ? '' : _groupDigits(compact, brand);
  final masked = formatted.isEmpty ? '' : _maskFormatted(formatted);
  CardValidationResult invalid(String message) => CardValidationResult(
    valid: false,
    brand: brand,
    digits: compact,
    formatted: formatted,
    masked: masked,
    error: message,
  );
  if (compact.isEmpty) return invalid('Enter a card number.');
  if (!RegExp(r'^\d+$').hasMatch(compact)) {
    return invalid('Card number may contain digits, spaces, and hyphens only.');
  }
  if (compact.length < 12 || compact.length > 19) {
    return invalid('Card number must contain 12 to 19 digits.');
  }
  if (brand == 'Unknown') return invalid('Unknown card brand.');
  if (!_validLengthForBrand(brand, compact.length)) {
    return invalid('$brand card numbers have an unexpected length.');
  }
  if (!passesLuhn(compact)) {
    return invalid('Card number failed the Luhn checksum.');
  }
  return CardValidationResult(
    valid: true,
    brand: brand,
    digits: compact,
    formatted: formatted,
    masked: masked,
  );
}

class CardValidatorScreen extends StatefulWidget {
  const CardValidatorScreen({super.key});

  @override
  State<CardValidatorScreen> createState() => _CardValidatorScreenState();
}

class _CardValidatorScreenState extends State<CardValidatorScreen> {
  final _controller = TextEditingController(text: '4111 1111 1111 1111');

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    var result = const CardValidationResult(
      valid: false,
      brand: 'Unknown',
      digits: '',
      formatted: '',
      masked: '',
    );
    var error = '';
    try {
      result = validatePaymentCard(_controller.text);
    } on ArgumentError catch (caught) {
      error = '${caught.message}';
    }
    final errorText = error.isNotEmpty ? error : result.error ?? '';
    return Scaffold(
      appBar: AppBar(title: const Text('Payment Card Validator')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text(
            'Validate a payment card number with the Luhn checksum, detect its '
            'network, format it in readable groups, and create a masked version.',
            style: theme.textTheme.bodyMedium,
          ),
          const SizedBox(height: 16),
          TextField(
            controller: _controller,
            onChanged: (_) => setState(() {}),
            style: const TextStyle(fontFamily: 'monospace'),
            decoration: const InputDecoration(
              labelText: 'Card number',
              helperText: 'Digits, spaces, and hyphens are accepted.',
              border: OutlineInputBorder(),
            ),
          ),
          const SizedBox(height: 16),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    children: [
                      Icon(
                        result.valid && errorText.isEmpty
                            ? Icons.verified_outlined
                            : Icons.error_outline,
                        color: result.valid && errorText.isEmpty
                            ? theme.colorScheme.primary
                            : theme.colorScheme.error,
                      ),
                      const SizedBox(width: 8),
                      Text(
                        'Card validation',
                        style: theme.textTheme.titleSmall?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  if (errorText.isNotEmpty)
                    Text(
                      errorText,
                      style: theme.textTheme.bodyMedium?.copyWith(
                        color: theme.colorScheme.error,
                      ),
                    )
                  else ...[
                    Text(
                      'Valid card',
                      style: theme.textTheme.bodyMedium?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text('Brand: ${result.brand}'),
                    SelectableText(
                      'Formatted: ${result.formatted}',
                      style: const TextStyle(fontFamily: 'monospace'),
                    ),
                    SelectableText(
                      'Masked: ${result.masked}',
                      style: const TextStyle(fontFamily: 'monospace'),
                    ),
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
