import 'package:flutter/material.dart';

import '../../../core/widgets/shared_widgets.dart';

List<int> _markRange(int start, int end) => [
  for (var code = start; code <= end; code++) code,
];

final List<int> _zalgoAbove = <int>[
  ..._markRange(0x0300, 0x0315),
  ..._markRange(0x033D, 0x0344),
];

final List<int> _zalgoBelow = _markRange(0x0316, 0x033C);

final List<int> _zalgoMiddle = <int>[..._markRange(0x0345, 0x036F)];

/// Adds stacked Unicode combining marks (zalgo text) to non-whitespace
/// characters. Output is deterministic for a given [seed].
String zalgoifyText(
  String input, {
  int intensity = 3,
  bool above = true,
  bool below = true,
  bool middle = true,
  int seed = 42,
}) {
  if (input.length > 5000) {
    throw ArgumentError('Zalgo input must be at most 5000 characters.');
  }
  if (intensity < 0 || intensity > 10) {
    throw ArgumentError('Intensity must be between 0 and 10.');
  }
  if (intensity == 0 || (!above && !below && !middle)) return input;
  var state = (seed & 0x7fffffff) + 1;
  int nextIndex(int bound) {
    state = (state * 1103515245 + 12345) & 0x7fffffff;
    return state % bound;
  }

  final sources = <List<int>>[
    if (above) _zalgoAbove,
    if (below) _zalgoBelow,
    if (middle) _zalgoMiddle,
  ];
  final output = StringBuffer();
  for (final rune in input.runes) {
    final char = String.fromCharCode(rune);
    output.write(char);
    if (char.trim().isEmpty) continue;
    for (final source in sources) {
      for (var count = 0; count < intensity; count++) {
        output.writeCharCode(source[nextIndex(source.length)]);
      }
    }
  }
  return output.toString();
}

/// Removes combining diacritical marks added by [zalgoifyText].
String stripZalgo(String input) {
  if (input.length > 200000) {
    throw ArgumentError('Zalgo input must be at most 200000 characters.');
  }
  final buffer = StringBuffer();
  for (final rune in input.runes) {
    if (rune >= 0x0300 && rune <= 0x036F) continue;
    buffer.writeCharCode(rune);
  }
  return buffer.toString();
}

class ZalgoTextScreen extends StatefulWidget {
  const ZalgoTextScreen({super.key});

  @override
  State<ZalgoTextScreen> createState() => _ZalgoTextScreenState();
}

class _ZalgoTextScreenState extends State<ZalgoTextScreen> {
  final _inputController = TextEditingController(text: 'Hello World');
  final _seedController = TextEditingController(text: '42');
  int _intensity = 3;
  bool _above = true;
  bool _below = true;
  bool _middle = true;

  @override
  void dispose() {
    _inputController.dispose();
    _seedController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final seed = int.tryParse(_seedController.text.trim());
    String? output;
    String? error;
    if (seed == null) {
      error = 'Seed must be a whole number.';
    } else {
      try {
        output = zalgoifyText(
          _inputController.text,
          intensity: _intensity,
          above: _above,
          below: _below,
          middle: _middle,
          seed: seed,
        );
      } on ArgumentError catch (caught) {
        error = '${caught.message}';
      }
    }
    return Scaffold(
      appBar: AppBar(title: const Text('Zalgo Text Generator')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text(
            'Add chaotic stacked combining marks above, below, and across text '
            'for glitch-style zalgo output with reproducible seeding.',
            style: theme.textTheme.bodyMedium,
          ),
          const SizedBox(height: 16),
          TextField(
            controller: _inputController,
            minLines: 3,
            maxLines: 8,
            onChanged: (_) => setState(() {}),
            decoration: const InputDecoration(
              labelText: 'Text input',
              alignLabelWithHint: true,
              border: OutlineInputBorder(),
            ),
          ),
          const SizedBox(height: 12),
          Text(
            'Intensity: $_intensity mark(s) per layer',
            style: theme.textTheme.labelLarge,
          ),
          Slider(
            value: _intensity.toDouble(),
            min: 0,
            max: 10,
            divisions: 10,
            label: '$_intensity',
            onChanged: (value) =>
                setState(() => _intensity = value.round().clamp(0, 10)),
          ),
          TextField(
            controller: _seedController,
            keyboardType: TextInputType.number,
            onChanged: (_) => setState(() {}),
            decoration: const InputDecoration(
              labelText: 'Seed',
              helperText: 'Same seed and settings produce the same output.',
              border: OutlineInputBorder(),
            ),
          ),
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            title: const Text('Above'),
            subtitle: const Text('Add marks above characters.'),
            value: _above,
            onChanged: (value) => setState(() => _above = value),
          ),
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            title: const Text('Below'),
            subtitle: const Text('Add marks below characters.'),
            value: _below,
            onChanged: (value) => setState(() => _below = value),
          ),
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            title: const Text('Middle'),
            subtitle: const Text('Add marks through characters.'),
            value: _middle,
            onChanged: (value) => setState(() => _middle = value),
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
                          'Zalgo text',
                          style: theme.textTheme.titleSmall?.copyWith(
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                      CopyButton(text: output ?? ''),
                    ],
                  ),
                  const SizedBox(height: 8),
                  SelectableText(output ?? ''),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),
          ToolStatusBar(
            info: [
              '${_inputController.text.length} base char(s)',
              '${output?.length ?? 0} output char(s)',
            ],
          ),
        ],
      ),
    );
  }
}
