import 'dart:math';

import 'package:flutter/material.dart';

import '../../../core/widgets/shared_widgets.dart';

class PasswordGeneratorScreen extends StatefulWidget {
  const PasswordGeneratorScreen({super.key});

  @override
  State<PasswordGeneratorScreen> createState() => _PasswordGeneratorScreenState();
}

class _PasswordGeneratorScreenState extends State<PasswordGeneratorScreen> {
  int _length = 16;
  bool _uppercase = true;
  bool _lowercase = true;
  bool _numbers = true;
  bool _symbols = true;
  String _generated = '';
  String _strength = '—';

  late final Random _random;

  static const String _upper = 'ABCDEFGHIJKLMNOPQRSTUVWXYZ';
  static const String _lower = 'abcdefghijklmnopqrstuvwxyz';
  static const String _digits = '0123456789';
  static const String _sym = '!@#\$%^&*()_+-=[]{}|;:,.<>?';

  @override
  void initState() {
    super.initState();
    _random = Random.secure();
    _generate();
  }

  List<String> _charset() {
    final chars = <String>[];
    if (_uppercase) chars.addAll(_upper.split(''));
    if (_lowercase) chars.addAll(_lower.split(''));
    if (_numbers) chars.addAll(_digits.split(''));
    if (_symbols) chars.addAll(_sym.split(''));
    return chars;
  }

  void _generate() {
    final chars = _charset();
    if (chars.isEmpty) {
      setState(() {
        _generated = '';
        _strength = '—';
      });
      return;
    }

    final picks = <String>[];
    // Guarantee at least one char from each enabled group when possible.
    if (_uppercase) picks.add(_upper[_random.nextInt(_upper.length)]);
    if (_lowercase) picks.add(_lower[_random.nextInt(_lower.length)]);
    if (_numbers) picks.add(_digits[_random.nextInt(_digits.length)]);
    if (_symbols) picks.add(_sym[_random.nextInt(_sym.length)]);

    while (picks.length < _length) {
      picks.add(chars[_random.nextInt(chars.length)]);
    }
    // Trim in case _length is smaller than the number of groups.
    while (picks.length > _length) {
      picks.removeLast();
    }

    // Fisher-Yates shuffle using the secure source.
    for (var i = picks.length - 1; i > 0; i--) {
      final j = _random.nextInt(i + 1);
      final tmp = picks[i];
      picks[i] = picks[j];
      picks[j] = tmp;
    }

    setState(() {
      _generated = picks.join();
      _strength = _computeStrength();
    });
  }

  String _computeStrength() {
    final pool = _charset().length;
    if (pool == 0 || _generated.isEmpty) return '—';
    final entropy = _length * (log(pool) / ln2);
    if (entropy < 40) return 'Weak';
    if (entropy < 60) return 'Medium';
    return 'Strong';
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Password Generator'),
        actions: [
          CopyButton(text: _generated, label: 'Copy'),
        ],
      ),
      body: Column(
        children: [
          Expanded(
            child: ListView(
              padding: const EdgeInsets.all(16),
              children: [
                TextField(
                  readOnly: true,
                  controller: TextEditingController(text: _generated),
                  decoration: InputDecoration(
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                    filled: true,
                    contentPadding: const EdgeInsets.all(12),
                  ),
                ),
                const SizedBox(height: 16),
                Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text('Length'),
                          Slider(
                            value: _length.toDouble(),
                            min: 4,
                            max: 64,
                            divisions: 60,
                            label: '$_length',
                            onChanged: (value) => setState(() {
                              _length = value.toInt();
                              _generate();
                            }),
                          ),
                        ],
                      ),
                    ),
                    Text(
                      '$_length',
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                CheckboxListTile.adaptive(
                  title: const Text('Uppercase'),
                  value: _uppercase,
                  onChanged: (v) => setState(() {
                    _uppercase = v!;
                    _generate();
                  }),
                ),
                CheckboxListTile.adaptive(
                  title: const Text('Lowercase'),
                  value: _lowercase,
                  onChanged: (v) => setState(() {
                    _lowercase = v!;
                    _generate();
                  }),
                ),
                CheckboxListTile.adaptive(
                  title: const Text('Digits'),
                  value: _numbers,
                  onChanged: (v) => setState(() {
                    _numbers = v!;
                    _generate();
                  }),
                ),
                CheckboxListTile.adaptive(
                  title: const Text('Symbols'),
                  value: _symbols,
                  onChanged: (v) => setState(() {
                    _symbols = v!;
                    _generate();
                  }),
                ),
                const SizedBox(height: 16),
                Row(
                  children: [
                    Expanded(
                      child: FilledButton(
                        onPressed: _generate,
                        child: const Text('Regenerate'),
                      ),
                    ),
                    const SizedBox(width: 16),
                    Chip(label: Text('Strength: $_strength')),
                  ],
                ),
              ],
            ),
          ),
          ToolStatusBar(info: [
            'Length: $_length',
            'Strength: $_strength',
          ]),
        ],
      ),
    );
  }
}
