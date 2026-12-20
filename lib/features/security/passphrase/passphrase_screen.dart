import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../../core/widgets/shared_widgets.dart';

const passphraseWordList = <String>[
  'apple',
  'amber',
  'anchor',
  'arrow',
  'autumn',
  'bamboo',
  'beacon',
  'berry',
  'blossom',
  'breeze',
  'bridge',
  'bronze',
  'button',
  'cactus',
  'candle',
  'canyon',
  'carbon',
  'castle',
  'cedar',
  'cherry',
  'cipher',
  'clover',
  'cobalt',
  'comet',
  'copper',
  'coral',
  'cosmos',
  'cotton',
  'crystal',
  'daisy',
  'dawn',
  'delta',
  'desert',
  'diamond',
  'dolphin',
  'dragon',
  'ember',
  'emerald',
  'falcon',
  'feather',
  'field',
  'flame',
  'flint',
  'forest',
  'fossil',
  'fountain',
  'frost',
  'galaxy',
  'garden',
  'garnet',
  'glacier',
  'globe',
  'granite',
  'grape',
  'harbor',
  'hazel',
  'helium',
  'honey',
  'horizon',
  'island',
  'ivory',
  'jade',
  'jasmine',
  'jungle',
  'kernel',
  'lantern',
  'leaf',
  'legacy',
  'lemon',
  'lily',
  'linen',
  'lotus',
  'lunar',
  'magnet',
  'maple',
  'marble',
  'meadow',
  'melon',
  'meteor',
  'mint',
  'mirror',
  'mist',
  'mosaic',
  'nectar',
  'nickel',
  'night',
  'north',
  'oasis',
  'ocean',
  'olive',
  'onyx',
  'opal',
  'orbit',
  'orchid',
  'otter',
  'panda',
  'paper',
  'pebble',
  'pepper',
  'phoenix',
  'pine',
  'pixel',
  'planet',
  'plum',
  'pocket',
  'polar',
  'poppy',
  'prism',
  'pulse',
  'quartz',
  'quill',
  'radar',
  'rain',
  'raven',
  'reef',
  'river',
  'robin',
  'rocket',
  'ruby',
  'saddle',
  'saffron',
  'sage',
  'sailor',
  'sand',
  'sapphire',
  'scarlet',
  'shadow',
  'shell',
  'silver',
  'sky',
  'slate',
  'snow',
  'solar',
  'spark',
  'spice',
  'spring',
  'spruce',
  'star',
  'stone',
  'storm',
  'sugar',
  'summer',
  'sunset',
  'swift',
  'timber',
  'topaz',
  'trail',
  'tulip',
  'turtle',
  'valley',
  'velvet',
  'violet',
  'walnut',
  'water',
  'willow',
  'winter',
  'wolf',
];

double passphraseEntropyBits({
  int wordCount = 5,
  int? wordListSize,
  bool includeNumber = false,
}) {
  if (wordCount < 1 || wordCount > 20) {
    throw ArgumentError.value(
      wordCount,
      'wordCount',
      'Must be between 1 and 20.',
    );
  }
  final size = wordListSize ?? passphraseWordList.length;
  if (size < 2) {
    throw ArgumentError.value(size, 'wordListSize', 'Must be at least 2.');
  }
  var bits = wordCount * (math.log(size) / math.ln2);
  if (includeNumber) {
    bits += math.log(100) / math.ln2;
  }
  return bits;
}

String passphraseStrengthLabel(double bits) {
  if (bits < 50) return 'Weak';
  if (bits < 70) return 'Fair';
  if (bits < 90) return 'Strong';
  return 'Very strong';
}

String generatePassphrase({
  int wordCount = 5,
  String separator = '-',
  bool capitalize = false,
  bool includeNumber = false,
  List<String>? wordList,
  math.Random? random,
}) {
  if (wordCount < 1 || wordCount > 20) {
    throw ArgumentError.value(
      wordCount,
      'wordCount',
      'Must be between 1 and 20.',
    );
  }
  final words = wordList ?? passphraseWordList;
  if (words.isEmpty) {
    throw ArgumentError.value(wordList, 'wordList', 'Must not be empty.');
  }
  final rng = random ?? math.Random.secure();
  final parts = <String>[];
  for (var index = 0; index < wordCount; index++) {
    var word = words[rng.nextInt(words.length)];
    if (capitalize && word.isNotEmpty) {
      word = '${word[0].toUpperCase()}${word.substring(1)}';
    }
    parts.add(word);
  }
  if (includeNumber) {
    parts.add(rng.nextInt(100).toString().padLeft(2, '0'));
  }
  return parts.join(separator);
}

class PassphraseScreen extends StatefulWidget {
  const PassphraseScreen({super.key});

  @override
  State<PassphraseScreen> createState() => _PassphraseScreenState();
}

class _PassphraseScreenState extends State<PassphraseScreen> {
  final _separatorController = TextEditingController(text: '-');
  int _wordCount = 5;
  bool _capitalize = false;
  bool _includeNumber = false;
  String _passphrase = '';
  double _entropy = 0;

  @override
  void initState() {
    super.initState();
    _generate(update: false);
  }

  @override
  void dispose() {
    _separatorController.dispose();
    super.dispose();
  }

  void _generate({bool update = true}) {
    final passphrase = generatePassphrase(
      wordCount: _wordCount,
      separator: _separatorController.text,
      capitalize: _capitalize,
      includeNumber: _includeNumber,
    );
    final entropy = passphraseEntropyBits(
      wordCount: _wordCount,
      includeNumber: _includeNumber,
    );
    if (update) {
      setState(() {
        _passphrase = passphrase;
        _entropy = entropy;
      });
    } else {
      _passphrase = passphrase;
      _entropy = entropy;
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(
        title: const Text('Passphrase Generator'),
        actions: [
          if (_passphrase.isNotEmpty)
            CopyButton(text: _passphrase, label: 'Copy'),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Card(
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    'Generated passphrase',
                    style: theme.textTheme.labelLarge,
                  ),
                  const SizedBox(height: 12),
                  SelectableText(
                    _passphrase,
                    style: theme.textTheme.headlineSmall?.copyWith(
                      fontFamily: 'monospace',
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 12),
                  Text(
                    'Entropy: ${_entropy.toStringAsFixed(1)} bits · '
                    '${passphraseStrengthLabel(_entropy)}',
                    style: theme.textTheme.bodyMedium,
                  ),
                  const SizedBox(height: 12),
                  Align(
                    alignment: Alignment.centerLeft,
                    child: FilledButton.icon(
                      onPressed: _generate,
                      icon: const Icon(Icons.refresh),
                      label: const Text('Generate New'),
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),
          Text('Word count: $_wordCount', style: theme.textTheme.titleSmall),
          Slider(
            value: _wordCount.toDouble(),
            min: 3,
            max: 10,
            divisions: 7,
            label: '$_wordCount words',
            onChanged: (value) {
              setState(() => _wordCount = value.round());
              _generate();
            },
          ),
          TextField(
            controller: _separatorController,
            decoration: const InputDecoration(
              labelText: 'Separator',
              hintText: '-',
              helperText: 'Used between words and the optional number.',
              border: OutlineInputBorder(),
            ),
            onChanged: (_) => _generate(),
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 8,
            children: [
              FilterChip(
                label: const Text('Capitalize words'),
                selected: _capitalize,
                onSelected: (value) {
                  setState(() => _capitalize = value);
                  _generate();
                },
              ),
              FilterChip(
                label: const Text('Include number'),
                selected: _includeNumber,
                onSelected: (value) {
                  setState(() => _includeNumber = value);
                  _generate();
                },
              ),
            ],
          ),
          const SizedBox(height: 16),
          Text(
            'Uses a built-in ${passphraseWordList.length}-word dictionary and '
            'secure randomness. Every word is chosen locally.',
            style: theme.textTheme.bodySmall,
          ),
        ],
      ),
    );
  }
}
