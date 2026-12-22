import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../../core/widgets/shared_widgets.dart';

/// Splits newline-separated input into trimmed, non-empty picker items.
List<String> parsePickerItems(String input) => input
    .replaceAll('\r\n', '\n')
    .replaceAll('\r', '\n')
    .split('\n')
    .map((line) => line.trim())
    .where((line) => line.isNotEmpty)
    .toList(growable: false);

/// Picks [count] unique items from non-empty lines using a partial shuffle.
List<String> pickRandomItems(
  String input, {
  int count = 1,
  math.Random? random,
}) {
  if (count < 1) {
    throw ArgumentError('Pick count must be at least 1.');
  }
  final items = parsePickerItems(input);
  if (items.isEmpty) {
    throw ArgumentError('Add at least one item to pick from.');
  }
  if (count > items.length) {
    throw ArgumentError(
      'Pick count cannot exceed the number of available items.',
    );
  }
  final rng = random ?? math.Random.secure();
  final pool = List<String>.from(items);
  for (var index = 0; index < count; index++) {
    final swapIndex = index + rng.nextInt(pool.length - index);
    final temporary = pool[index];
    pool[index] = pool[swapIndex];
    pool[swapIndex] = temporary;
  }
  return List<String>.unmodifiable(pool.take(count));
}

String pickRandomItem(String input, {math.Random? random}) =>
    pickRandomItems(input, count: 1, random: random).single;

class RandomPickerScreen extends StatefulWidget {
  const RandomPickerScreen({super.key});

  @override
  State<RandomPickerScreen> createState() => _RandomPickerScreenState();
}

class _RandomPickerScreenState extends State<RandomPickerScreen> {
  final _itemsController = TextEditingController(
    text: 'Alice\nBob\nCharlie\nDiana',
  );
  final _countController = TextEditingController(text: '1');
  List<String> _picked = const [];
  String _error = '';

  @override
  void dispose() {
    _itemsController.dispose();
    _countController.dispose();
    super.dispose();
  }

  void _pick() {
    final count = int.tryParse(_countController.text.trim());
    if (count == null) {
      setState(() => _error = 'Enter a whole-number pick count.');
      return;
    }
    try {
      final picked = pickRandomItems(_itemsController.text, count: count);
      setState(() {
        _picked = picked;
        _error = '';
      });
    } on ArgumentError catch (exception) {
      setState(() => _error = '${exception.message}');
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final itemCount = parsePickerItems(_itemsController.text).length;
    final pickedText = _picked.join('\n');
    return Scaffold(
      appBar: AppBar(title: const Text('Random Picker')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text(
            'Pick random unique items from a list of lines for giveaways, '
            'standups, breakfast choices, or quick decisions.',
            style: theme.textTheme.bodyMedium,
          ),
          const SizedBox(height: 16),
          TextField(
            controller: _itemsController,
            minLines: 6,
            maxLines: 12,
            onChanged: (_) => setState(() {}),
            style: const TextStyle(fontFamily: 'monospace'),
            decoration: const InputDecoration(
              labelText: 'Items (one per line)',
              hintText: 'Alice\nBob\nCharlie',
              alignLabelWithHint: true,
              border: OutlineInputBorder(),
            ),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _countController,
            keyboardType: TextInputType.number,
            onChanged: (_) {
              if (_error.isNotEmpty) setState(() => _error = '');
            },
            decoration: const InputDecoration(
              labelText: 'Pick count',
              helperText: 'Number of unique items to choose.',
              border: OutlineInputBorder(),
            ),
          ),
          const SizedBox(height: 12),
          Align(
            alignment: Alignment.centerLeft,
            child: FilledButton.icon(
              onPressed: _pick,
              icon: const Icon(Icons.casino),
              label: const Text('Pick Random'),
            ),
          ),
          if (_error.isNotEmpty) ...[
            const SizedBox(height: 12),
            Text(
              _error,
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
                          'Picked items',
                          style: theme.textTheme.titleSmall?.copyWith(
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                      if (_picked.isNotEmpty)
                        CopyButton(text: pickedText, label: 'Picks'),
                    ],
                  ),
                  const SizedBox(height: 8),
                  if (_picked.isEmpty)
                    Text(
                      'Press Pick Random to choose from the list.',
                      style: theme.textTheme.bodySmall,
                    )
                  else
                    ThemedCodeEditor(
                      initialValue: pickedText,
                      onChanged: (_) {},
                      readOnly: true,
                      minLines: 2,
                      maxLines: 10,
                    ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),
          ToolStatusBar(
            info: [
              '$itemCount item(s)',
              _picked.isEmpty ? 'Ready' : '${_picked.length} picked',
            ],
          ),
        ],
      ),
    );
  }
}
