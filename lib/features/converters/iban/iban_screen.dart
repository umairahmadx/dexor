import 'package:flutter/material.dart';

const _ibanCountryLengths = <String, int>{
  'AD': 24,
  'AE': 23,
  'AL': 28,
  'AT': 20,
  'AZ': 28,
  'BA': 20,
  'BE': 16,
  'BG': 22,
  'BH': 22,
  'BR': 29,
  'BY': 28,
  'CH': 21,
  'CR': 22,
  'CY': 28,
  'CZ': 24,
  'DE': 22,
  'DK': 18,
  'DO': 28,
  'EE': 20,
  'EG': 29,
  'ES': 24,
  'FI': 18,
  'FO': 18,
  'FR': 27,
  'GB': 22,
  'GE': 22,
  'GI': 23,
  'GL': 18,
  'GR': 27,
  'GT': 28,
  'HR': 21,
  'HU': 28,
  'IE': 22,
  'IL': 23,
  'IQ': 23,
  'IS': 26,
  'IT': 27,
  'JO': 30,
  'KW': 30,
  'KZ': 20,
  'LB': 28,
  'LC': 32,
  'LI': 21,
  'LT': 20,
  'LU': 20,
  'LV': 21,
  'LY': 25,
  'MC': 27,
  'MD': 24,
  'ME': 22,
  'MK': 19,
  'MR': 27,
  'MT': 31,
  'MU': 30,
  'NL': 18,
  'NO': 15,
  'PK': 24,
  'PL': 28,
  'PS': 29,
  'PT': 25,
  'QA': 29,
  'RO': 24,
  'RS': 22,
  'SA': 24,
  'SC': 31,
  'SD': 18,
  'SE': 24,
  'SI': 19,
  'SK': 24,
  'SM': 27,
  'ST': 25,
  'SV': 28,
  'TL': 23,
  'TN': 24,
  'TR': 26,
  'UA': 29,
  'VA': 22,
  'VG': 24,
  'XK': 20,
};

class IbanResult {
  const IbanResult({
    required this.valid,
    required this.normalized,
    required this.formatted,
    this.countryCode,
    this.checkDigits,
    this.bban,
    this.error,
  });

  final bool valid;
  final String normalized;
  final String formatted;
  final String? countryCode;
  final String? checkDigits;
  final String? bban;
  final String? error;
}

String _formatIban(String compact) {
  final groups = <String>[];
  for (var index = 0; index < compact.length; index += 4) {
    final end = index + 4 < compact.length ? index + 4 : compact.length;
    groups.add(compact.substring(index, end));
  }
  return groups.join(' ');
}

int _ibanMod97(String compact) {
  final rearranged = compact.substring(4) + compact.substring(0, 4);
  var remainder = 0;
  for (final rune in rearranged.runes) {
    if (rune >= 48 && rune <= 57) {
      remainder = (remainder * 10 + (rune - 48)) % 97;
    } else {
      final value = rune - 55; // A = 10
      remainder = (remainder * 100 + value) % 97;
    }
  }
  return remainder;
}

/// Validates an IBAN and returns normalized, grouped, and component details.
IbanResult validateIban(String input) {
  if (input.length > 1000) {
    throw ArgumentError('IBAN input must be at most 1000 characters.');
  }
  final compact = input.replaceAll(RegExp(r'\s+'), '').toUpperCase();
  final formatted = _formatIban(compact);
  IbanResult invalid(String message) => IbanResult(
    valid: false,
    normalized: compact,
    formatted: formatted,
    error: message,
  );
  if (compact.isEmpty) return invalid('Enter an IBAN to validate.');
  if (!RegExp(r'^[A-Z]{2}[0-9]{2}[A-Z0-9]+$').hasMatch(compact)) {
    return invalid(
      'IBAN must start with a 2-letter country code and 2 check digits.',
    );
  }
  if (compact.length < 15 || compact.length > 34) {
    return invalid('IBAN length must be between 15 and 34 characters.');
  }
  final countryCode = compact.substring(0, 2);
  final expectedLength = _ibanCountryLengths[countryCode];
  if (expectedLength == null) {
    return invalid('Unsupported IBAN country code "$countryCode".');
  }
  if (compact.length != expectedLength) {
    return invalid(
      'IBAN for $countryCode must be $expectedLength characters long.',
    );
  }
  final checkDigits = compact.substring(2, 4);
  final checkValue = int.parse(checkDigits);
  if (checkValue < 2 || checkValue > 98) {
    return invalid('IBAN check digits must be between 02 and 98.');
  }
  if (_ibanMod97(compact) != 1) {
    return invalid('IBAN checksum failed: mod-97 check did not equal 1.');
  }
  return IbanResult(
    valid: true,
    normalized: compact,
    formatted: formatted,
    countryCode: countryCode,
    checkDigits: checkDigits,
    bban: compact.substring(4),
  );
}

class IbanScreen extends StatefulWidget {
  const IbanScreen({super.key});

  @override
  State<IbanScreen> createState() => _IbanScreenState();
}

class _IbanScreenState extends State<IbanScreen> {
  final _controller = TextEditingController(
    text: 'DE89 3704 0044 0532 0130 00',
  );

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    var result = const IbanResult(valid: false, normalized: '', formatted: '');
    var error = '';
    try {
      result = validateIban(_controller.text);
    } on ArgumentError catch (caught) {
      error = '${caught.message}';
    }
    final errorText = error.isNotEmpty ? error : result.error ?? '';
    return Scaffold(
      appBar: AppBar(title: const Text('IBAN Validator')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text(
            'Validate an International Bank Account Number with country '
            'length checks, check-digit rules, and ISO 13616 mod-97 checksum.',
            style: theme.textTheme.bodyMedium,
          ),
          const SizedBox(height: 16),
          TextField(
            controller: _controller,
            onChanged: (_) => setState(() {}),
            style: const TextStyle(fontFamily: 'monospace'),
            decoration: const InputDecoration(
              labelText: 'IBAN',
              helperText: 'Spaces are ignored; letters may be lowercase.',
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
                        'IBAN validation',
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
                      'Valid IBAN',
                      style: theme.textTheme.bodyMedium?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 8),
                    SelectableText(
                      'Formatted: ${result.formatted}',
                      style: const TextStyle(fontFamily: 'monospace'),
                    ),
                    SelectableText(
                      'Normalized: ${result.normalized}',
                      style: const TextStyle(fontFamily: 'monospace'),
                    ),
                    const SizedBox(height: 8),
                    Text('Country: ${result.countryCode}'),
                    Text('Check digits: ${result.checkDigits}'),
                    SelectableText(
                      'BBAN: ${result.bban}',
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
