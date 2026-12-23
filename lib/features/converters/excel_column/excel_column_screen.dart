import 'package:flutter/material.dart';

import '../../../core/widgets/shared_widgets.dart';

/// Converts an Excel-style column label (A, Z, AA, ...) to its 1-based number.
int excelColumnToNumber(String label) {
  final trimmed = label.trim().toUpperCase();
  if (trimmed.isEmpty) {
    throw const FormatException(
      'Enter an Excel column label such as A or XFD.',
    );
  }
  if (trimmed.length > 10) {
    throw ArgumentError('Column label must be at most 10 letters.');
  }
  var result = 0;
  for (final rune in trimmed.runes) {
    if (rune < 65 || rune > 90) {
      throw const FormatException(
        'Column labels may contain letters A–Z only.',
      );
    }
    result = result * 26 + (rune - 64);
  }
  return result;
}

/// Converts a positive 1-based column number into its Excel column label.
String numberToExcelColumn(int number) {
  if (number <= 0) {
    throw ArgumentError('Column number must be greater than 0.');
  }
  var current = number;
  final letters = <int>[];
  while (current > 0) {
    current -= 1;
    letters.add(65 + current % 26);
    current ~/= 26;
  }
  return String.fromCharCodes(letters.reversed);
}

class ExcelColumnScreen extends StatefulWidget {
  const ExcelColumnScreen({super.key});

  @override
  State<ExcelColumnScreen> createState() => _ExcelColumnScreenState();
}

class _ExcelColumnScreenState extends State<ExcelColumnScreen> {
  final _controller = TextEditingController(text: 'XFD');

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final input = _controller.text.trim();
    String? result;
    String? resultLabel;
    String? error;
    if (input.isNotEmpty) {
      try {
        if (RegExp(r'^\d+$').hasMatch(input)) {
          final number = int.tryParse(input);
          if (number == null) {
            error = 'Column number is too large.';
          } else {
            result = numberToExcelColumn(number);
            resultLabel = 'Column letters';
          }
        } else {
          result = excelColumnToNumber(input).toString();
          resultLabel = 'Column number';
        }
      } on FormatException catch (caught) {
        error = caught.message;
      } on ArgumentError catch (caught) {
        error = '${caught.message}';
      }
    }
    return Scaffold(
      appBar: AppBar(title: const Text('Excel Column Converter')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text(
            'Convert between Excel-style column letters (A, Z, AA, XFD) and '
            '1-based column numbers. Enter either letters or digits.',
            style: theme.textTheme.bodyMedium,
          ),
          const SizedBox(height: 16),
          TextField(
            controller: _controller,
            onChanged: (_) => setState(() {}),
            style: const TextStyle(fontFamily: 'monospace'),
            decoration: const InputDecoration(
              labelText: 'Column label or number',
              helperText: 'Examples: XFD → 16384, 27 → AA',
              border: OutlineInputBorder(),
            ),
          ),
          if (error != null) ...[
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
                          'Excel column result',
                          style: theme.textTheme.titleSmall?.copyWith(
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                      CopyButton(text: result ?? ''),
                    ],
                  ),
                  const SizedBox(height: 8),
                  if (result != null) ...[
                    Text(resultLabel!, style: theme.textTheme.labelMedium),
                    const SizedBox(height: 4),
                    SelectableText(
                      result,
                      style: theme.textTheme.headlineSmall,
                    ),
                  ] else
                    Text(
                      'Enter a column label or number to convert.',
                      style: theme.textTheme.bodySmall,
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
