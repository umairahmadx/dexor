import 'package:flutter/material.dart';

import '../../../core/widgets/shared_widgets.dart';

String _validateBitString(String input, String expected) {
  final trimmed = input.trim();
  if (trimmed.isEmpty) {
    throw FormatException('Enter a non-empty $expected string.');
  }
  if (!RegExp(r'^[01]+$').hasMatch(trimmed)) {
    throw FormatException('$expected input must contain only 0 and 1.');
  }
  return trimmed;
}

/// Converts an unsigned integer to its reflected binary Gray code.
int binaryToGrayInt(int value) {
  if (value < 0) {
    throw ArgumentError('Gray code conversion requires a non-negative value.');
  }
  return value ^ (value >> 1);
}

/// Converts a reflected binary Gray code integer back to standard binary.
int grayToBinaryInt(int gray) {
  if (gray < 0) {
    throw ArgumentError('Gray code conversion requires a non-negative value.');
  }
  var result = 0;
  var current = gray;
  while (current > 0) {
    result ^= current;
    current >>= 1;
  }
  return result;
}

/// Converts a binary bit string to Gray code, preserving its bit width.
String binaryToGray(String binary) {
  final bits = _validateBitString(binary, 'Binary');
  final buffer = StringBuffer(bits[0]);
  for (var i = 1; i < bits.length; i++) {
    final previous = bits.codeUnitAt(i - 1) - 48;
    final current = bits.codeUnitAt(i) - 48;
    buffer.write((previous ^ current) == 1 ? '1' : '0');
  }
  return buffer.toString();
}

/// Converts a Gray code bit string back to binary, preserving its bit width.
String grayToBinary(String gray) {
  final bits = _validateBitString(gray, 'Gray code');
  final buffer = StringBuffer(bits[0]);
  var previous = bits.codeUnitAt(0) - 48;
  for (var i = 1; i < bits.length; i++) {
    final current = bits.codeUnitAt(i) - 48;
    previous ^= current;
    buffer.write(previous == 1 ? '1' : '0');
  }
  return buffer.toString();
}

class GrayCodeScreen extends StatefulWidget {
  const GrayCodeScreen({super.key});

  @override
  State<GrayCodeScreen> createState() => _GrayCodeScreenState();
}

class _GrayCodeScreenState extends State<GrayCodeScreen> {
  final _inputController = TextEditingController(text: '1011');
  bool _binaryToGray = true;

  @override
  void dispose() {
    _inputController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final input = _inputController.text;
    String? output;
    String? decimal;
    var error = '';
    if (input.trim().isNotEmpty) {
      try {
        output = _binaryToGray ? binaryToGray(input) : grayToBinary(input);
        final decimalValue = int.parse(output, radix: 2);
        decimal = decimalValue.toString();
      } on FormatException catch (exception) {
        error = exception.message;
      }
    }
    return Scaffold(
      appBar: AppBar(title: const Text('Gray Code Converter')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text(
            'Convert between standard binary and reflected binary Gray code, '
            'preserving leading zeros and bit width.',
            style: theme.textTheme.bodyMedium,
          ),
          const SizedBox(height: 16),
          DropdownButtonFormField<bool>(
            isExpanded: true,
            initialValue: _binaryToGray,
            decoration: const InputDecoration(
              labelText: 'Mode',
              border: OutlineInputBorder(),
            ),
            items: const [
              DropdownMenuItem(value: true, child: Text('Binary → Gray code')),
              DropdownMenuItem(value: false, child: Text('Gray code → Binary')),
            ],
            onChanged: (value) => setState(() => _binaryToGray = value ?? true),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _inputController,
            onChanged: (_) => setState(() {}),
            style: const TextStyle(fontFamily: 'monospace'),
            decoration: InputDecoration(
              labelText: 'Bit string',
              hintText: _binaryToGray ? 'e.g. 1011' : 'e.g. 1110',
              border: const OutlineInputBorder(),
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
          if (output != null && decimal != null)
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
                            'Converted value',
                            style: theme.textTheme.titleSmall?.copyWith(
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                        CopyButton(text: output, label: 'Output'),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Text(
                      _binaryToGray ? 'Gray code' : 'Binary',
                      style: theme.textTheme.bodySmall,
                    ),
                    const SizedBox(height: 4),
                    SelectableText(
                      output,
                      style: theme.textTheme.titleMedium?.copyWith(
                        fontFamily: 'monospace',
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      'Decimal value: $decimal · ${output.length} bit(s)',
                      style: theme.textTheme.bodySmall,
                    ),
                  ],
                ),
              ),
            ),
          const SizedBox(height: 16),
          ToolStatusBar(
            info: [
              error.isNotEmpty
                  ? 'Invalid bit string'
                  : output == null
                  ? 'Enter a bit string to convert'
                  : '${input.trim().length} bits → ${output.length} bits',
            ],
          ),
        ],
      ),
    );
  }
}
