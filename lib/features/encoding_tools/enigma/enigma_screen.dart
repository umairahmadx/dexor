import 'package:flutter/material.dart';

import '../../../core/widgets/shared_widgets.dart';

const _enigmaWirings = <String, String>{
  'I': 'EKMFLGDQVZNTOWYHXUSPAIBRCJ',
  'II': 'AJDKSIRUXBLHWTMCQGZNPYFVOE',
  'III': 'BDFHJLCPRTXVZNYEIWGAKMUSQO',
  'IV': 'ESOVPZJAYQUIRHXLNFTGKDCMWB',
  'V': 'VZBRGITYUPSDNHLXAWMJQOFECK',
};

const _enigmaNotches = <String, String>{
  'I': 'Q',
  'II': 'E',
  'III': 'V',
  'IV': 'J',
  'V': 'Z',
};

const _enigmaReflectors = <String, String>{
  'B': 'YRUHQSLDPXNGOKMIEBFZCWVJAT',
  'C': 'FVPJIAOYEDRZXWGCTKUQSBNMHL',
};

class _EnigmaRotor {
  _EnigmaRotor(String name, this.position, this.ringOffset)
    : wiring = _enigmaWirings[name]!,
      notch = _enigmaNotches[name]!.codeUnitAt(0) - 65 {
    inverse = List<int>.filled(26, 0);
    for (var index = 0; index < 26; index++) {
      inverse[wiring.codeUnitAt(index) - 65] = index;
    }
  }

  final String wiring;
  final int notch;
  late final List<int> inverse;
  int position;
  int ringOffset;

  bool get atNotch => position == notch;

  void advance() => position = (position + 1) % 26;

  int forward(int signal) {
    final offset = (signal + position - ringOffset) % 26;
    final mapped = wiring.codeUnitAt(offset) - 65;
    return (mapped - position + ringOffset) % 26;
  }

  int reverse(int signal) {
    final offset = (signal + position - ringOffset) % 26;
    final mapped = inverse[offset];
    return (mapped - position + ringOffset) % 26;
  }
}

String _parseEnigmaSetting(String value, String label) {
  final normalized = value.trim().toUpperCase();
  if (!RegExp(r'^[A-Z]{3}$').hasMatch(normalized)) {
    throw FormatException('$label must be exactly three letters A–Z.');
  }
  return normalized;
}

/// Transforms text through a 3-rotor Enigma I machine. Encryption and
/// decryption use the same operation with matching settings.
String transformEnigma(
  String input, {
  String rotors = 'I-II-III',
  String reflector = 'B',
  String ringSettings = 'AAA',
  String startPositions = 'AAA',
  String plugboard = '',
}) {
  if (input.length > 100000) {
    throw ArgumentError('Enigma input must be at most 100000 characters.');
  }
  final rotorNames = rotors
      .trim()
      .toUpperCase()
      .split('-')
      .map((part) => part.trim())
      .toList();
  if (rotorNames.length != 3 ||
      rotorNames.any((name) => !_enigmaWirings.containsKey(name))) {
    throw const FormatException(
      'Rotors must be three comma-free codes such as I-II-III.',
    );
  }
  final reflectorName = reflector.trim().toUpperCase();
  final reflectorWiring = _enigmaReflectors[reflectorName];
  if (reflectorWiring == null) {
    throw const FormatException('Reflector must be B or C.');
  }
  final rings = _parseEnigmaSetting(ringSettings, 'Ring settings');
  final starts = _parseEnigmaSetting(startPositions, 'Rotor positions');
  final plug = <int, int>{};
  final pairs = plugboard
      .trim()
      .toUpperCase()
      .split(RegExp(r'\s+'))
      .where((pair) => pair.isNotEmpty)
      .toList();
  for (final pair in pairs) {
    if (!RegExp(r'^[A-Z]{2}$').hasMatch(pair)) {
      throw FormatException('Plugboard pair "$pair" must be two letters.');
    }
    final first = pair.codeUnitAt(0) - 65;
    final second = pair.codeUnitAt(1) - 65;
    if (first == second) {
      throw FormatException(
        'Plugboard pair "$pair" cannot connect a letter to itself.',
      );
    }
    if (plug.containsKey(first) || plug.containsKey(second)) {
      throw FormatException('Plugboard letter in "$pair" is already paired.');
    }
    plug[first] = second;
    plug[second] = first;
  }
  final left = _EnigmaRotor(
    rotorNames[0],
    starts.codeUnitAt(0) - 65,
    rings.codeUnitAt(0) - 65,
  );
  final middle = _EnigmaRotor(
    rotorNames[1],
    starts.codeUnitAt(1) - 65,
    rings.codeUnitAt(1) - 65,
  );
  final right = _EnigmaRotor(
    rotorNames[2],
    starts.codeUnitAt(2) - 65,
    rings.codeUnitAt(2) - 65,
  );
  void step() {
    final middleAtNotch = middle.atNotch;
    final rightAtNotch = right.atNotch;
    if (middleAtNotch) left.advance();
    if (middleAtNotch || rightAtNotch) middle.advance();
    right.advance();
  }

  final output = StringBuffer();
  for (final rune in input.runes) {
    final char = String.fromCharCode(rune);
    final upper = char.toUpperCase();
    final code = upper.codeUnitAt(0);
    if (code < 65 || code > 90) {
      output.write(char);
      continue;
    }
    step();
    var signal = code - 65;
    signal = plug[signal] ?? signal;
    signal = right.forward(signal);
    signal = middle.forward(signal);
    signal = left.forward(signal);
    signal = reflectorWiring.codeUnitAt(signal) - 65;
    signal = left.reverse(signal);
    signal = middle.reverse(signal);
    signal = right.reverse(signal);
    signal = plug[signal] ?? signal;
    output.writeCharCode(signal + 65);
  }
  return output.toString();
}

class EnigmaScreen extends StatefulWidget {
  const EnigmaScreen({super.key});

  @override
  State<EnigmaScreen> createState() => _EnigmaScreenState();
}

class _EnigmaScreenState extends State<EnigmaScreen> {
  final _inputController = TextEditingController(text: 'HELLO WORLD');
  final _ringController = TextEditingController(text: 'AAA');
  final _positionController = TextEditingController(text: 'AAA');
  final _plugboardController = TextEditingController();
  String _rotors = 'I-II-III';
  String _reflector = 'B';

  @override
  void dispose() {
    _inputController.dispose();
    _ringController.dispose();
    _positionController.dispose();
    _plugboardController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    var output = '';
    var error = '';
    try {
      output = transformEnigma(
        _inputController.text,
        rotors: _rotors,
        reflector: _reflector,
        ringSettings: _ringController.text,
        startPositions: _positionController.text,
        plugboard: _plugboardController.text,
      );
    } on FormatException catch (caught) {
      error = caught.message;
    } on ArgumentError catch (caught) {
      error = '${caught.message}';
    }
    return Scaffold(
      appBar: AppBar(title: const Text('Enigma Machine')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text(
            'Encrypt or decrypt letters with a historically styled 3-rotor '
            'Enigma I machine, reflector, ring settings, and plugboard.',
            style: theme.textTheme.bodyMedium,
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(
                flex: 2,
                child: DropdownButtonFormField<String>(
                  isExpanded: true,
                  initialValue: _rotors,
                  decoration: const InputDecoration(
                    labelText: 'Rotors',
                    border: OutlineInputBorder(),
                    isDense: true,
                  ),
                  items: const [
                    DropdownMenuItem(
                      value: 'I-II-III',
                      child: Text('I – II – III'),
                    ),
                    DropdownMenuItem(
                      value: 'I-II-IV',
                      child: Text('I – II – IV'),
                    ),
                    DropdownMenuItem(
                      value: 'I-IV-V',
                      child: Text('I – IV – V'),
                    ),
                    DropdownMenuItem(
                      value: 'II-IV-V',
                      child: Text('II – IV – V'),
                    ),
                    DropdownMenuItem(
                      value: 'III-II-I',
                      child: Text('III – II – I'),
                    ),
                  ],
                  onChanged: (value) => setState(() {
                    _rotors = value ?? 'I-II-III';
                  }),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: DropdownButtonFormField<String>(
                  isExpanded: true,
                  initialValue: _reflector,
                  decoration: const InputDecoration(
                    labelText: 'Reflector',
                    border: OutlineInputBorder(),
                    isDense: true,
                  ),
                  items: const [
                    DropdownMenuItem(value: 'B', child: Text('B')),
                    DropdownMenuItem(value: 'C', child: Text('C')),
                  ],
                  onChanged: (value) => setState(() {
                    _reflector = value ?? 'B';
                  }),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: TextField(
                  controller: _positionController,
                  maxLength: 3,
                  onChanged: (_) => setState(() {}),
                  decoration: const InputDecoration(
                    labelText: 'Rotor positions',
                    helperText: 'e.g. AAA',
                    border: OutlineInputBorder(),
                    isDense: true,
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: TextField(
                  controller: _ringController,
                  maxLength: 3,
                  onChanged: (_) => setState(() {}),
                  decoration: const InputDecoration(
                    labelText: 'Ring settings',
                    helperText: 'e.g. AAA',
                    border: OutlineInputBorder(),
                    isDense: true,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          TextField(
            controller: _plugboardController,
            onChanged: (_) => setState(() {}),
            decoration: const InputDecoration(
              labelText: 'Plugboard',
              helperText: 'Optional pairs such as AB CD EF.',
              border: OutlineInputBorder(),
            ),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _inputController,
            minLines: 4,
            maxLines: 10,
            onChanged: (_) => setState(() {}),
            style: const TextStyle(fontFamily: 'monospace'),
            decoration: const InputDecoration(
              labelText: 'Text input',
              alignLabelWithHint: true,
              border: OutlineInputBorder(),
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
                          'Enigma output',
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
                    minLines: 4,
                    maxLines: 12,
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),
          ToolStatusBar(
            info: [
              _rotors,
              'Reflector $_reflector',
              _plugboardController.text.trim().isEmpty
                  ? 'no plugboard'
                  : _plugboardController.text.trim(),
            ],
          ),
        ],
      ),
    );
  }
}
