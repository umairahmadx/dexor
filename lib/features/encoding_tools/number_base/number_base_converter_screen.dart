import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../core/widgets/shared_widgets.dart';

String _cleanNumberInput(String input, int fromBase) {
  var value = input.trim().replaceAll(RegExp(r'[\s_,]'), '');
  if (value.isEmpty) {
    throw const FormatException('Enter a number to convert.');
  }
  final lower = value.toLowerCase();
  if (fromBase == 16 && (lower.startsWith('0x') || lower.startsWith('-0x'))) {
    value = lower.startsWith('-')
        ? '-${value.substring(3)}'
        : value.substring(2);
  } else if (fromBase == 2 &&
      (lower.startsWith('0b') || lower.startsWith('-0b'))) {
    value = lower.startsWith('-')
        ? '-${value.substring(3)}'
        : value.substring(2);
  } else if (fromBase == 8 &&
      (lower.startsWith('0o') || lower.startsWith('-0o'))) {
    value = lower.startsWith('-')
        ? '-${value.substring(3)}'
        : value.substring(2);
  }
  return value;
}

/// Converts a number string between bases 2 and 36 using arbitrary precision.
String convertBase(String input, {required int fromBase, required int toBase}) {
  if (fromBase < 2 || fromBase > 36) {
    throw ArgumentError.value(
      fromBase,
      'fromBase',
      'Must be between 2 and 36.',
    );
  }
  if (toBase < 2 || toBase > 36) {
    throw ArgumentError.value(toBase, 'toBase', 'Must be between 2 and 36.');
  }
  final cleaned = _cleanNumberInput(input, fromBase);
  final BigInt value;
  try {
    value = BigInt.parse(cleaned, radix: fromBase);
  } catch (_) {
    throw FormatException('Invalid base-$fromBase number: $input');
  }
  return value.toRadixString(toBase).toUpperCase();
}

/// Converts an input value to binary, octal, decimal, and hexadecimal.
Map<int, String> convertToCommonBases(String input, {required int fromBase}) {
  return {
    for (final base in const [2, 8, 10, 16])
      base: convertBase(input, fromBase: fromBase, toBase: base),
  };
}

class NumberBaseConverterScreen extends StatefulWidget {
  const NumberBaseConverterScreen({super.key});

  @override
  State<NumberBaseConverterScreen> createState() =>
      _NumberBaseConverterScreenState();
}

class _NumberBaseConverterScreenState extends State<NumberBaseConverterScreen> {
  final _inputController = TextEditingController(text: '255');
  int _fromBase = 10;
  int _toBase = 16;

  @override
  void dispose() {
    _inputController.dispose();
    super.dispose();
  }

  String _baseLabel(int base) {
    return switch (base) {
      2 => 'Base 2 (Binary)',
      8 => 'Base 8 (Octal)',
      10 => 'Base 10 (Decimal)',
      16 => 'Base 16 (Hexadecimal)',
      _ => 'Base $base',
    };
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final input = _inputController.text;
    String? error;
    String? result;
    Map<int, String> common = const {};
    if (input.trim().isNotEmpty) {
      try {
        common = convertToCommonBases(input, fromBase: _fromBase);
        result = convertBase(input, fromBase: _fromBase, toBase: _toBase);
      } catch (e) {
        error = e.toString();
      }
    }
    return Scaffold(
      appBar: AppBar(title: const Text('Number Base Converter')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          TextField(
            controller: _inputController,
            onChanged: (_) => setState(() {}),
            inputFormatters: [
              FilteringTextInputFormatter.allow(
                RegExp(r'[0-9a-zA-ZxXoObB\s_,\-]'),
              ),
            ],
            decoration: const InputDecoration(
              labelText: 'Number',
              helperText:
                  'Supports negative values and arbitrary-size integers',
              border: OutlineInputBorder(),
            ),
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(
                child: DropdownButtonFormField<int>(
                  initialValue: _fromBase,
                  isExpanded: true,
                  decoration: const InputDecoration(
                    labelText: 'From base',
                    border: OutlineInputBorder(),
                  ),
                  items: [
                    for (var base = 2; base <= 36; base++)
                      DropdownMenuItem(
                        value: base,
                        child: Text(_baseLabel(base)),
                      ),
                  ],
                  onChanged: (value) => setState(() => _fromBase = value ?? 10),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: DropdownButtonFormField<int>(
                  initialValue: _toBase,
                  isExpanded: true,
                  decoration: const InputDecoration(
                    labelText: 'To base',
                    border: OutlineInputBorder(),
                  ),
                  items: [
                    for (var base = 2; base <= 36; base++)
                      DropdownMenuItem(
                        value: base,
                        child: Text(_baseLabel(base)),
                      ),
                  ],
                  onChanged: (value) => setState(() => _toBase = value ?? 16),
                ),
              ),
            ],
          ),
          const SizedBox(height: 20),
          if (error != null)
            Text(
              error,
              style: theme.textTheme.bodyMedium?.copyWith(color: Colors.red),
            ),
          if (result != null) ...[
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text(
                      'Base $_toBase result',
                      style: theme.textTheme.labelMedium,
                    ),
                    const SizedBox(height: 8),
                    SelectableText(
                      result,
                      style: theme.textTheme.headlineSmall?.copyWith(
                        fontFamily: 'monospace',
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Align(
                      alignment: Alignment.centerRight,
                      child: CopyButton(text: result, label: 'Copy result'),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 16),
            Text('Common bases', style: theme.textTheme.titleMedium),
            const SizedBox(height: 8),
            for (final entry in common.entries)
              Card(
                child: ListTile(
                  title: Text(_baseLabel(entry.key)),
                  subtitle: SelectableText(
                    entry.value,
                    style: const TextStyle(fontFamily: 'monospace'),
                  ),
                  trailing: IconButton(
                    tooltip: 'Copy',
                    icon: const Icon(Icons.copy),
                    onPressed: () {
                      Clipboard.setData(ClipboardData(text: entry.value));
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content: Text('${_baseLabel(entry.key)} copied.'),
                        ),
                      );
                    },
                  ),
                ),
              ),
          ],
        ],
      ),
    );
  }
}
