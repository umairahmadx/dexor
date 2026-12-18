import 'dart:math';

import 'package:flutter/material.dart';

import '../../../core/widgets/shared_widgets.dart';

class PasswordGeneratorScreen extends StatefulWidget {
  const PasswordGeneratorScreen({super.key});

  @override
  State<PasswordGeneratorScreen> createState() =>
      _PasswordGeneratorScreenState();
}

class _PasswordGeneratorScreenState extends State<PasswordGeneratorScreen> {
  final _controller = TextEditingController();
  final Random _random = Random.secure();
  int _length = 16;
  bool _uppercase = true;
  bool _lowercase = true;
  bool _numbers = true;
  bool _symbols = true;
  bool _excludeAmbiguous = false;
  String _generated = '';
  String _strength = '—';

  static const String _upper = 'ABCDEFGHIJKLMNOPQRSTUVWXYZ';
  static const String _lower = 'abcdefghijklmnopqrstuvwxyz';
  static const String _digits = '0123456789';
  static const String _sym = '!@#\$%^&*()_+-=[]{}|;:,.<>?';
  static const String _ambiguous = '0OoIl1|`';

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  String _filter(String source) {
    if (!_excludeAmbiguous) return source;
    return source.split('').where((c) => !_ambiguous.contains(c)).join();
  }

  List<String> _enabledSets() {
    final sets = <String>[];
    if (_uppercase) sets.add(_filter(_upper));
    if (_lowercase) sets.add(_filter(_lower));
    if (_numbers) sets.add(_filter(_digits));
    if (_symbols) sets.add(_filter(_sym));
    return sets.where((s) => s.isNotEmpty).toList(growable: false);
  }

  void _generate() {
    final sets = _enabledSets();
    if (sets.isEmpty) {
      setState(() {
        _generated = '';
        _strength = '—';
        _controller.text = '';
      });
      return;
    }
    final pool = sets.join();
    final picks = <String>[];
    // Guarantee at least one char from each enabled group when possible.
    for (final set in sets) {
      if (picks.length >= _length) break;
      picks.add(set[_random.nextInt(set.length)]);
    }
    while (picks.length < _length) {
      picks.add(pool[_random.nextInt(pool.length)]);
    }
    // Fisher-Yates shuffle using the secure source.
    for (var i = picks.length - 1; i > 0; i--) {
      final j = _random.nextInt(i + 1);
      final tmp = picks[i];
      picks[i] = picks[j];
      picks[j] = tmp;
    }
    final password = picks.join();
    setState(() {
      _generated = password;
      _controller.text = password;
      _strength = _computeStrength(pool.length, password.length);
    });
  }

  String _computeStrength(int poolSize, int length) {
    if (poolSize == 0 || length == 0) return '—';
    final entropy = length * (log(poolSize) / ln2);
    if (entropy < 40) return 'Weak';
    if (entropy < 60) return 'Medium';
    if (entropy < 90) return 'Strong';
    return 'Very strong';
  }

  double _entropyBits() {
    final poolSize = _enabledSets().join().length;
    if (poolSize == 0 || _generated.isEmpty) return 0;
    return _generated.length * (log(poolSize) / ln2);
  }

  @override
  void initState() {
    super.initState();
    _generate();
  }

  @override
  Widget build(BuildContext context) {
    final setsEmpty = _enabledSets().isEmpty;
    return Scaffold(
      appBar: AppBar(
        title: const Text('Password Generator'),
        actions: [
          IconButton(
            tooltip: 'Regenerate',
            onPressed: _generate,
            icon: const Icon(Icons.refresh),
          ),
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
                  controller: _controller,
                  style: const TextStyle(fontFamily: 'monospace'),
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
                            max: 128,
                            divisions: 124,
                            label: '$_length',
                            onChanged: (value) => setState(() {
                              _length = value.round();
                              _generate();
                            }),
                          ),
                        ],
                      ),
                    ),
                    SizedBox(
                      width: 40,
                      child: Text(
                        '$_length',
                        textAlign: TextAlign.end,
                        style: Theme.of(context).textTheme.titleMedium,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                CheckboxListTile.adaptive(
                  title: const Text('Uppercase'),
                  value: _uppercase,
                  onChanged: (v) => setState(() {
                    _uppercase = v ?? false;
                    _generate();
                  }),
                ),
                CheckboxListTile.adaptive(
                  title: const Text('Lowercase'),
                  value: _lowercase,
                  onChanged: (v) => setState(() {
                    _lowercase = v ?? false;
                    _generate();
                  }),
                ),
                CheckboxListTile.adaptive(
                  title: const Text('Digits'),
                  value: _numbers,
                  onChanged: (v) => setState(() {
                    _numbers = v ?? false;
                    _generate();
                  }),
                ),
                CheckboxListTile.adaptive(
                  title: const Text('Symbols'),
                  value: _symbols,
                  onChanged: (v) => setState(() {
                    _symbols = v ?? false;
                    _generate();
                  }),
                ),
                CheckboxListTile.adaptive(
                  title: const Text('Exclude ambiguous (0 O o I l 1 |)'),
                  value: _excludeAmbiguous,
                  onChanged: (v) => setState(() {
                    _excludeAmbiguous = v ?? false;
                    _generate();
                  }),
                ),
                if (setsEmpty)
                  const Padding(
                    padding: EdgeInsets.only(top: 8),
                    child: Text(
                      'Enable at least one character set to generate a password.',
                      style: TextStyle(color: Colors.red),
                    ),
                  ),
                const SizedBox(height: 16),
                Row(
                  children: [
                    Expanded(
                      child: FilledButton(
                        onPressed: setsEmpty ? null : _generate,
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
          ToolStatusBar(
            info: [
              'Length: $_length',
              'Entropy: ${_entropyBits().toStringAsFixed(1)} bits',
              'Strength: $_strength',
            ],
          ),
        ],
      ),
    );
  }
}
