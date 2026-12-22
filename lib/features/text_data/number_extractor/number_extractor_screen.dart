import 'package:flutter/material.dart';

import '../../../core/widgets/shared_widgets.dart';

const numberExtractionSorts = <String>['none', 'ascending', 'descending'];

const numberExtractionSortLabels = <String, String>{
  'none': 'Original order',
  'ascending': 'Ascending',
  'descending': 'Descending',
};

final _numberPattern = RegExp(r'-?\d+(?:\.\d+)?');

class NumberSummary {
  const NumberSummary({
    required this.count,
    required this.sum,
    required this.average,
    required this.minimum,
    required this.maximum,
  });

  final int count;
  final double sum;
  final double average;
  final double minimum;
  final double maximum;
}

/// Extracts signed integers and decimal numbers from [input].
List<double> extractNumbers(String input) => [
  for (final match in _numberPattern.allMatches(input))
    double.parse(match.group(0)!),
];

String formatNumberValue(double value) {
  if (value == 0) return '0';
  if (value == value.truncateToDouble()) return value.toInt().toString();
  return value.toString();
}

/// Deduplicates and/or sorts extracted numbers.
List<double> processNumbers(
  String input, {
  bool unique = false,
  String sort = 'none',
}) {
  if (!numberExtractionSorts.contains(sort)) {
    throw ArgumentError('Sort order must be none, ascending, or descending.');
  }
  var numbers = extractNumbers(input);
  if (unique) {
    final seen = <double>{};
    numbers = [
      for (final number in numbers)
        if (seen.add(number)) number,
    ];
  }
  if (sort == 'ascending') {
    numbers = [...numbers]..sort();
  } else if (sort == 'descending') {
    numbers = [...numbers]..sort((a, b) => b.compareTo(a));
  }
  return numbers;
}

NumberSummary summarizeNumbers(List<double> numbers) {
  if (numbers.isEmpty) {
    return const NumberSummary(
      count: 0,
      sum: 0,
      average: 0,
      minimum: 0,
      maximum: 0,
    );
  }
  var sum = 0.0;
  var minimum = numbers.first;
  var maximum = numbers.first;
  for (final number in numbers) {
    sum += number;
    if (number < minimum) minimum = number;
    if (number > maximum) maximum = number;
  }
  return NumberSummary(
    count: numbers.length,
    sum: sum,
    average: sum / numbers.length,
    minimum: minimum,
    maximum: maximum,
  );
}

class NumberExtractorScreen extends StatefulWidget {
  const NumberExtractorScreen({super.key});

  @override
  State<NumberExtractorScreen> createState() => _NumberExtractorScreenState();
}

class _NumberExtractorScreenState extends State<NumberExtractorScreen> {
  final _inputController = TextEditingController(
    text: 'Order #1024 total \$59.99, discount -5.50, qty 3, ref 2048',
  );
  bool _unique = false;
  String _sort = 'none';

  @override
  void dispose() {
    _inputController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    var numbers = <double>[];
    var error = '';
    try {
      numbers = processNumbers(
        _inputController.text,
        unique: _unique,
        sort: _sort,
      );
    } on ArgumentError catch (exception) {
      error = '${exception.message}';
    }
    final summary = summarizeNumbers(numbers);
    final output = numbers.map(formatNumberValue).join('\n');
    return Scaffold(
      appBar: AppBar(title: const Text('Number Extractor')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text(
            'Extract signed integers and decimal numbers from text with '
            'optional deduplication, sorting, and summary statistics.',
            style: theme.textTheme.bodyMedium,
          ),
          const SizedBox(height: 16),
          TextField(
            controller: _inputController,
            minLines: 5,
            maxLines: 10,
            onChanged: (_) => setState(() {}),
            decoration: const InputDecoration(
              labelText: 'Text input',
              hintText: 'Paste text containing numbers…',
              alignLabelWithHint: true,
              border: OutlineInputBorder(),
            ),
          ),
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            title: const Text('Unique values'),
            subtitle: const Text(
              'Keeps only the first occurrence of each number.',
            ),
            value: _unique,
            onChanged: (value) => setState(() => _unique = value),
          ),
          DropdownButtonFormField<String>(
            isExpanded: true,
            initialValue: _sort,
            decoration: const InputDecoration(
              labelText: 'Sort order',
              border: OutlineInputBorder(),
            ),
            items: numberExtractionSorts
                .map(
                  (sort) => DropdownMenuItem(
                    value: sort,
                    child: Text(numberExtractionSortLabels[sort]!),
                  ),
                )
                .toList(),
            onChanged: (value) => setState(() => _sort = value ?? 'none'),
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
                          'Extracted numbers',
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
                    minLines: 6,
                    maxLines: 14,
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    'Summary',
                    style: theme.textTheme.titleSmall?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 8),
                  _NumberSummaryRow(label: 'Count', value: '${summary.count}'),
                  _NumberSummaryRow(
                    label: 'Sum',
                    value: formatNumberValue(summary.sum),
                  ),
                  _NumberSummaryRow(
                    label: 'Average',
                    value: formatNumberValue(summary.average),
                  ),
                  _NumberSummaryRow(
                    label: 'Minimum',
                    value: formatNumberValue(summary.minimum),
                  ),
                  _NumberSummaryRow(
                    label: 'Maximum',
                    value: formatNumberValue(summary.maximum),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),
          ToolStatusBar(
            info: [
              '${summary.count} value(s)',
              numberExtractionSortLabels[_sort]!,
              _unique ? 'Unique' : 'All occurrences',
            ],
          ),
        ],
      ),
    );
  }
}

class _NumberSummaryRow extends StatelessWidget {
  const _NumberSummaryRow({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        children: [
          Expanded(child: Text(label, style: theme.textTheme.bodyMedium)),
          Text(value, style: theme.textTheme.bodyMedium),
        ],
      ),
    );
  }
}
