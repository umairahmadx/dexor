import 'dart:math';

import 'package:flutter/material.dart';

import '../../../core/widgets/shared_widgets.dart';

const nanoIdUrlAlphabet =
    'useandom-26T198340PX75pxJACKVERYMINDBUSHWOLF_GQZbfghjklqvwyzrict';
const nanoIdAlphanumericAlphabet =
    'ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789';
const nanoIdUppercaseAlphabet = 'ABCDEFGHIJKLMNOPQRSTUVWXYZ';
const nanoIdLowercaseAlphabet = 'abcdefghijklmnopqrstuvwxyz';
const nanoIdNumbersAlphabet = '0123456789';
const nanoIdHexAlphabet = '0123456789abcdef';

enum NanoIdAlphabet {
  urlSafe,
  alphanumeric,
  uppercase,
  lowercase,
  numbers,
  hex,
  custom,
}

extension NanoIdAlphabetX on NanoIdAlphabet {
  String get label => switch (this) {
    NanoIdAlphabet.urlSafe => 'URL-safe (A-Z, a-z, 0-9, _-)',
    NanoIdAlphabet.alphanumeric => 'Alphanumeric',
    NanoIdAlphabet.uppercase => 'Uppercase letters',
    NanoIdAlphabet.lowercase => 'Lowercase letters',
    NanoIdAlphabet.numbers => 'Numbers',
    NanoIdAlphabet.hex => 'Hexadecimal lowercase',
    NanoIdAlphabet.custom => 'Custom alphabet',
  };

  String get characters => switch (this) {
    NanoIdAlphabet.urlSafe => nanoIdUrlAlphabet,
    NanoIdAlphabet.alphanumeric => nanoIdAlphanumericAlphabet,
    NanoIdAlphabet.uppercase => nanoIdUppercaseAlphabet,
    NanoIdAlphabet.lowercase => nanoIdLowercaseAlphabet,
    NanoIdAlphabet.numbers => nanoIdNumbersAlphabet,
    NanoIdAlphabet.hex => nanoIdHexAlphabet,
    NanoIdAlphabet.custom => '',
  };
}

/// Generates one NanoID using [size] symbols from [alphabet].
String generateNanoId({
  int size = 21,
  String alphabet = nanoIdUrlAlphabet,
  Random? random,
}) {
  if (size < 1 || size > 256) {
    throw ArgumentError('Size must be between 1 and 256.');
  }
  if (alphabet.isEmpty) {
    throw ArgumentError('Alphabet cannot be empty.');
  }
  final symbols = alphabet.runes
      .map(String.fromCharCode)
      .toList(growable: false);
  if (symbols.length > 256) {
    throw ArgumentError('Alphabet cannot exceed 256 symbols.');
  }
  final rng = random ?? Random.secure();
  final buffer = StringBuffer();
  for (var index = 0; index < size; index++) {
    buffer.write(symbols[rng.nextInt(symbols.length)]);
  }
  return buffer.toString();
}

/// Generates [count] NanoIDs sharing the same configuration and random source.
List<String> generateNanoIds({
  int count = 1,
  int size = 21,
  String alphabet = nanoIdUrlAlphabet,
  Random? random,
}) {
  if (count < 1 || count > 100) {
    throw ArgumentError('Count must be between 1 and 100.');
  }
  final rng = random ?? Random.secure();
  return [
    for (var index = 0; index < count; index++)
      generateNanoId(size: size, alphabet: alphabet, random: rng),
  ];
}

class NanoIdScreen extends StatefulWidget {
  const NanoIdScreen({super.key});

  @override
  State<NanoIdScreen> createState() => _NanoIdScreenState();
}

class _NanoIdScreenState extends State<NanoIdScreen> {
  final _sizeController = TextEditingController(text: '21');
  final _countController = TextEditingController(text: '1');
  final _customAlphabetController = TextEditingController();
  NanoIdAlphabet _preset = NanoIdAlphabet.urlSafe;
  String _output = '';
  String _error = '';

  @override
  void dispose() {
    _sizeController.dispose();
    _countController.dispose();
    _customAlphabetController.dispose();
    super.dispose();
  }

  void _generate() {
    final size = int.tryParse(_sizeController.text.trim());
    final count = int.tryParse(_countController.text.trim());
    if (size == null || size < 1 || size > 256) {
      setState(() => _error = 'Enter a size between 1 and 256.');
      return;
    }
    if (count == null || count < 1 || count > 100) {
      setState(() => _error = 'Enter a count between 1 and 100.');
      return;
    }
    final alphabet = _preset == NanoIdAlphabet.custom
        ? _customAlphabetController.text
        : _preset.characters;
    if (alphabet.isEmpty) {
      setState(() => _error = 'Enter at least one character for the alphabet.');
      return;
    }
    try {
      final ids = generateNanoIds(count: count, size: size, alphabet: alphabet);
      setState(() {
        _output = ids.join('\n');
        _error = '';
      });
    } on ArgumentError catch (error) {
      setState(() {
        _output = '';
        _error = '${error.message}';
      });
    } catch (error) {
      setState(() {
        _output = '';
        _error = 'Error: $error';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(
        title: const Text('NanoID Generator'),
        actions: [
          if (_output.isNotEmpty) CopyButton(text: _output, label: 'Copy'),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text(
            'Generate compact, URL-friendly unique IDs with a configurable '
            'size and alphabet.',
            style: theme.textTheme.bodyMedium,
          ),
          const SizedBox(height: 16),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: TextField(
                  controller: _sizeController,
                  keyboardType: TextInputType.number,
                  onChanged: (_) => setState(() => _error = ''),
                  decoration: const InputDecoration(
                    labelText: 'Size',
                    helperText: '1–256',
                    border: OutlineInputBorder(),
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: TextField(
                  controller: _countController,
                  keyboardType: TextInputType.number,
                  onChanged: (_) => setState(() => _error = ''),
                  decoration: const InputDecoration(
                    labelText: 'Count',
                    helperText: '1–100',
                    border: OutlineInputBorder(),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          DropdownButtonFormField<NanoIdAlphabet>(
            initialValue: _preset,
            isExpanded: true,
            decoration: const InputDecoration(
              labelText: 'Alphabet',
              border: OutlineInputBorder(),
            ),
            items: [
              for (final preset in NanoIdAlphabet.values)
                DropdownMenuItem(value: preset, child: Text(preset.label)),
            ],
            onChanged: (value) {
              setState(() {
                _preset = value ?? NanoIdAlphabet.urlSafe;
                _error = '';
                _output = '';
              });
            },
          ),
          if (_preset == NanoIdAlphabet.custom) ...[
            const SizedBox(height: 16),
            TextField(
              controller: _customAlphabetController,
              onChanged: (_) => setState(() => _error = ''),
              decoration: const InputDecoration(
                labelText: 'Custom alphabet',
                helperText: 'Characters to sample from (up to 256 symbols)',
                border: OutlineInputBorder(),
              ),
            ),
          ],
          const SizedBox(height: 16),
          if (_error.isNotEmpty)
            Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: Text(
                _error,
                style: theme.textTheme.bodySmall?.copyWith(color: Colors.red),
              ),
            ),
          FilledButton.icon(
            onPressed: _generate,
            icon: const Icon(Icons.auto_awesome),
            label: const Text('Generate NanoIDs'),
          ),
          if (_output.isNotEmpty) ...[
            const SizedBox(height: 16),
            Card(
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Generated IDs',
                      style: theme.textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 8),
                    SelectableText(
                      _output,
                      style: const TextStyle(fontFamily: 'monospace'),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}
