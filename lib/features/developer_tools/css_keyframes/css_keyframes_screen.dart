import 'package:flutter/material.dart';

import '../../../core/widgets/shared_widgets.dart';

class KeyframeOptions {
  const KeyframeOptions({
    this.name = 'fadeIn',
    this.durationSeconds = 1.0,
    this.timingFunction = 'ease',
    this.iterations = '1',
    this.direction = 'normal',
    this.fillMode = 'forwards',
    this.startOpacity = 0,
    this.endOpacity = 1,
    this.startTranslateX = 0,
    this.endTranslateX = 0,
    this.startTranslateY = 0,
    this.endTranslateY = 0,
    this.startScale = 1,
    this.endScale = 1,
    this.startRotate = 0,
    this.endRotate = 0,
  });

  final String name;
  final double durationSeconds;
  final String timingFunction;
  final String iterations;
  final String direction;
  final String fillMode;
  final double startOpacity;
  final double endOpacity;
  final double startTranslateX;
  final double endTranslateX;
  final double startTranslateY;
  final double endTranslateY;
  final double startScale;
  final double endScale;
  final double startRotate;
  final double endRotate;
}

class KeyframePreset {
  const KeyframePreset({
    required this.id,
    required this.name,
    required this.options,
  });

  final String id;
  final String name;
  final KeyframeOptions options;
}

const keyframeTimingFunctions = <String>[
  'linear',
  'ease',
  'ease-in',
  'ease-out',
  'ease-in-out',
  'step-start',
  'step-end',
];

const keyframeIterationOptions = <String>['1', '2', '3', 'infinite'];
const keyframeDirections = <String>[
  'normal',
  'reverse',
  'alternate',
  'alternate-reverse',
];
const keyframeFillModes = <String>['none', 'forwards', 'backwards', 'both'];

const keyframePresets = <KeyframePreset>[
  KeyframePreset(id: 'fade', name: 'Fade in', options: KeyframeOptions()),
  KeyframePreset(
    id: 'slide-up',
    name: 'Slide up',
    options: KeyframeOptions(
      name: 'slideUp',
      durationSeconds: 0.6,
      timingFunction: 'ease-out',
      startTranslateY: 24,
    ),
  ),
  KeyframePreset(
    id: 'slide-down',
    name: 'Slide down',
    options: KeyframeOptions(
      name: 'slideDown',
      durationSeconds: 0.6,
      timingFunction: 'ease-out',
      startTranslateY: -24,
    ),
  ),
  KeyframePreset(
    id: 'slide-left',
    name: 'Slide from right',
    options: KeyframeOptions(
      name: 'slideLeft',
      durationSeconds: 0.6,
      timingFunction: 'ease-out',
      startTranslateX: 24,
    ),
  ),
  KeyframePreset(
    id: 'slide-right',
    name: 'Slide from left',
    options: KeyframeOptions(
      name: 'slideRight',
      durationSeconds: 0.6,
      timingFunction: 'ease-out',
      startTranslateX: -24,
    ),
  ),
  KeyframePreset(
    id: 'scale-in',
    name: 'Scale in',
    options: KeyframeOptions(
      name: 'scaleIn',
      durationSeconds: 0.6,
      timingFunction: 'ease-out',
      startScale: 0.8,
    ),
  ),
  KeyframePreset(
    id: 'pop',
    name: 'Pop in',
    options: KeyframeOptions(
      name: 'popIn',
      durationSeconds: 0.4,
      timingFunction: 'ease-out',
      startScale: 0.5,
    ),
  ),
  KeyframePreset(
    id: 'spin',
    name: 'Spin loop',
    options: KeyframeOptions(
      name: 'spin',
      durationSeconds: 1,
      timingFunction: 'linear',
      iterations: 'infinite',
      fillMode: 'none',
      startOpacity: 1,
      endOpacity: 1,
      endRotate: 360,
    ),
  ),
  KeyframePreset(
    id: 'pulse',
    name: 'Pulse loop',
    options: KeyframeOptions(
      name: 'pulse',
      durationSeconds: 1,
      timingFunction: 'ease-in-out',
      iterations: 'infinite',
      direction: 'alternate',
      fillMode: 'none',
      startOpacity: 1,
      endOpacity: 1,
      endScale: 1.05,
    ),
  ),
];

String _formatKeyframeNumber(double value) {
  var text = value.toStringAsFixed(2);
  while (text.contains('.') && text.endsWith('0')) {
    text = text.substring(0, text.length - 1);
  }
  if (text.endsWith('.')) text = text.substring(0, text.length - 1);
  if (text == '-0') text = '0';
  return text;
}

void _validateKeyframeRange(
  String name,
  double value,
  double min,
  double max,
  String unit,
) {
  if (!value.isFinite || value < min || value > max) {
    throw ArgumentError(
      '$name must be between ${_formatKeyframeNumber(min)} and '
      '${_formatKeyframeNumber(max)} $unit.',
    );
  }
}

void validateKeyframeOptions(KeyframeOptions options) {
  final name = options.name.trim();
  if (name.isEmpty || !RegExp(r'^-?[A-Za-z_][A-Za-z0-9_-]*$').hasMatch(name)) {
    throw ArgumentError('Animation name must be a valid CSS identifier.');
  }
  if (!options.durationSeconds.isFinite ||
      options.durationSeconds < 0.05 ||
      options.durationSeconds > 60) {
    throw ArgumentError('Duration must be between 0.05 and 60 seconds.');
  }
  if (!keyframeTimingFunctions.contains(options.timingFunction)) {
    throw ArgumentError('Invalid timing function "${options.timingFunction}".');
  }
  if (options.iterations != 'infinite') {
    final parsed = int.tryParse(options.iterations);
    if (parsed == null || parsed < 1 || parsed > 100) {
      throw ArgumentError(
        'Iterations must be "infinite" or an integer from 1 to 100.',
      );
    }
  }
  if (!keyframeDirections.contains(options.direction)) {
    throw ArgumentError('Invalid direction "${options.direction}".');
  }
  if (!keyframeFillModes.contains(options.fillMode)) {
    throw ArgumentError('Invalid fill mode "${options.fillMode}".');
  }
  _validateKeyframeRange('Start opacity', options.startOpacity, 0, 1, '');
  _validateKeyframeRange('End opacity', options.endOpacity, 0, 1, '');
  _validateKeyframeRange(
    'Start translate X',
    options.startTranslateX,
    -1000,
    1000,
    'pixels',
  );
  _validateKeyframeRange(
    'End translate X',
    options.endTranslateX,
    -1000,
    1000,
    'pixels',
  );
  _validateKeyframeRange(
    'Start translate Y',
    options.startTranslateY,
    -1000,
    1000,
    'pixels',
  );
  _validateKeyframeRange(
    'End translate Y',
    options.endTranslateY,
    -1000,
    1000,
    'pixels',
  );
  _validateKeyframeRange('Start scale', options.startScale, 0.05, 5, '');
  _validateKeyframeRange('End scale', options.endScale, 0.05, 5, '');
  _validateKeyframeRange(
    'Start rotation',
    options.startRotate,
    -3600,
    3600,
    'degrees',
  );
  _validateKeyframeRange(
    'End rotation',
    options.endRotate,
    -3600,
    3600,
    'degrees',
  );
}

String _formatKeyframeTransform(
  KeyframeOptions options, {
  required bool start,
}) {
  final translateX = start ? options.startTranslateX : options.endTranslateX;
  final translateY = start ? options.startTranslateY : options.endTranslateY;
  final scale = start ? options.startScale : options.endScale;
  final rotate = start ? options.startRotate : options.endRotate;
  final parts = <String>[];
  if (translateX != 0 || translateY != 0) {
    parts.add(
      'translate(${_formatKeyframeNumber(translateX)}px, '
      '${_formatKeyframeNumber(translateY)}px)',
    );
  }
  if (scale != 1) {
    parts.add('scale(${_formatKeyframeNumber(scale)})');
  }
  if (rotate != 0) {
    parts.add('rotate(${_formatKeyframeNumber(rotate)}deg)');
  }
  return parts.join(' ');
}

String _keyframeStep(String label, double opacity, String transform) {
  final lines = <String>[
    '  $label {',
    '    opacity: ${_formatKeyframeNumber(opacity)};',
  ];
  if (transform.isNotEmpty) {
    lines.add('    transform: $transform;');
  }
  lines.add('  }');
  return lines.join('\n');
}

/// Builds an animation rule and matching `@keyframes` block.
String buildKeyframeCss(KeyframeOptions options) {
  validateKeyframeOptions(options);
  final name = options.name.trim();
  final duration = _formatKeyframeNumber(options.durationSeconds);
  final fromStep = _keyframeStep(
    'from',
    options.startOpacity,
    _formatKeyframeTransform(options, start: true),
  );
  final toStep = _keyframeStep(
    'to',
    options.endOpacity,
    _formatKeyframeTransform(options, start: false),
  );
  return [
    '.$name {',
    '  animation: $name ${duration}s ${options.timingFunction} '
        '${options.iterations} ${options.direction} ${options.fillMode};',
    '}',
    '',
    '@keyframes $name {',
    fromStep,
    toStep,
    '}',
  ].join('\n');
}

class CssKeyframesScreen extends StatefulWidget {
  const CssKeyframesScreen({super.key});

  @override
  State<CssKeyframesScreen> createState() => _CssKeyframesScreenState();
}

class _CssKeyframesScreenState extends State<CssKeyframesScreen> {
  final _nameController = TextEditingController(text: 'fadeIn');
  final _durationController = TextEditingController(text: '1');
  String _presetId = 'fade';
  String _timingFunction = 'ease';
  String _iterations = '1';
  String _direction = 'normal';
  String _fillMode = 'forwards';
  double _startOpacity = 0;
  double _endOpacity = 1;
  double _startTranslateX = 0;
  double _endTranslateX = 0;
  double _startTranslateY = 0;
  double _endTranslateY = 0;
  double _startScale = 1;
  double _endScale = 1;
  double _startRotate = 0;
  double _endRotate = 0;

  @override
  void dispose() {
    _nameController.dispose();
    _durationController.dispose();
    super.dispose();
  }

  void _applyPreset(String id) {
    if (id == 'custom') {
      setState(() => _presetId = 'custom');
      return;
    }
    final preset = keyframePresets.firstWhere((item) => item.id == id);
    final options = preset.options;
    setState(() {
      _presetId = id;
      _nameController.text = options.name;
      _durationController.text = _formatKeyframeNumber(options.durationSeconds);
      _timingFunction = options.timingFunction;
      _iterations = options.iterations;
      _direction = options.direction;
      _fillMode = options.fillMode;
      _startOpacity = options.startOpacity;
      _endOpacity = options.endOpacity;
      _startTranslateX = options.startTranslateX;
      _endTranslateX = options.endTranslateX;
      _startTranslateY = options.startTranslateY;
      _endTranslateY = options.endTranslateY;
      _startScale = options.startScale;
      _endScale = options.endScale;
      _startRotate = options.startRotate;
      _endRotate = options.endRotate;
    });
  }

  Widget _slider({
    required String label,
    required double value,
    required double min,
    required double max,
    required int divisions,
    required ValueChanged<double> onChanged,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(label, style: Theme.of(context).textTheme.labelLarge),
        Slider(
          value: value.clamp(min, max).toDouble(),
          min: min,
          max: max,
          divisions: divisions,
          label: _formatKeyframeNumber(value),
          onChanged: onChanged,
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final duration = double.tryParse(_durationController.text.trim());
    var css = '';
    var error = '';
    if (duration == null || !duration.isFinite) {
      error = 'Enter a valid duration in seconds.';
    } else {
      try {
        css = buildKeyframeCss(
          KeyframeOptions(
            name: _nameController.text,
            durationSeconds: duration,
            timingFunction: _timingFunction,
            iterations: _iterations,
            direction: _direction,
            fillMode: _fillMode,
            startOpacity: _startOpacity,
            endOpacity: _endOpacity,
            startTranslateX: _startTranslateX,
            endTranslateX: _endTranslateX,
            startTranslateY: _startTranslateY,
            endTranslateY: _endTranslateY,
            startScale: _startScale,
            endScale: _endScale,
            startRotate: _startRotate,
            endRotate: _endRotate,
          ),
        );
      } on ArgumentError catch (exception) {
        error = '${exception.message}';
      }
    }
    return Scaffold(
      appBar: AppBar(title: const Text('CSS Keyframes Generator')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text(
            'Build a CSS animation rule and @keyframes block with transform, '
            'opacity, timing, iteration, direction, and fill controls.',
            style: theme.textTheme.bodyMedium,
          ),
          const SizedBox(height: 16),
          DropdownButtonFormField<String>(
            isExpanded: true,
            initialValue: _presetId,
            decoration: const InputDecoration(
              labelText: 'Preset',
              border: OutlineInputBorder(),
            ),
            items: [
              for (final preset in keyframePresets)
                DropdownMenuItem(value: preset.id, child: Text(preset.name)),
              const DropdownMenuItem(value: 'custom', child: Text('Custom')),
            ],
            onChanged: (value) {
              if (value != null) _applyPreset(value);
            },
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _nameController,
            onChanged: (_) => setState(() => _presetId = 'custom'),
            decoration: const InputDecoration(
              labelText: 'Animation name',
              helperText: 'Used for both the class and @keyframes name.',
              border: OutlineInputBorder(),
            ),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _durationController,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            onChanged: (_) => setState(() => _presetId = 'custom'),
            decoration: const InputDecoration(
              labelText: 'Duration (seconds)',
              helperText: '0.05–60 seconds.',
              border: OutlineInputBorder(),
            ),
          ),
          const SizedBox(height: 12),
          DropdownButtonFormField<String>(
            isExpanded: true,
            initialValue: _timingFunction,
            decoration: const InputDecoration(
              labelText: 'Timing function',
              border: OutlineInputBorder(),
            ),
            items: keyframeTimingFunctions
                .map(
                  (value) => DropdownMenuItem(value: value, child: Text(value)),
                )
                .toList(),
            onChanged: (value) => setState(() {
              _timingFunction = value ?? 'ease';
              _presetId = 'custom';
            }),
          ),
          const SizedBox(height: 12),
          DropdownButtonFormField<String>(
            isExpanded: true,
            initialValue: _iterations,
            decoration: const InputDecoration(
              labelText: 'Iterations',
              border: OutlineInputBorder(),
            ),
            items: keyframeIterationOptions
                .map(
                  (value) => DropdownMenuItem(
                    value: value,
                    child: Text(value == 'infinite' ? 'Infinite' : value),
                  ),
                )
                .toList(),
            onChanged: (value) => setState(() {
              _iterations = value ?? '1';
              _presetId = 'custom';
            }),
          ),
          const SizedBox(height: 12),
          DropdownButtonFormField<String>(
            isExpanded: true,
            initialValue: _direction,
            decoration: const InputDecoration(
              labelText: 'Direction',
              border: OutlineInputBorder(),
            ),
            items: keyframeDirections
                .map(
                  (value) => DropdownMenuItem(value: value, child: Text(value)),
                )
                .toList(),
            onChanged: (value) => setState(() {
              _direction = value ?? 'normal';
              _presetId = 'custom';
            }),
          ),
          const SizedBox(height: 12),
          DropdownButtonFormField<String>(
            isExpanded: true,
            initialValue: _fillMode,
            decoration: const InputDecoration(
              labelText: 'Fill mode',
              border: OutlineInputBorder(),
            ),
            items: keyframeFillModes
                .map(
                  (value) => DropdownMenuItem(value: value, child: Text(value)),
                )
                .toList(),
            onChanged: (value) => setState(() {
              _fillMode = value ?? 'forwards';
              _presetId = 'custom';
            }),
          ),
          const SizedBox(height: 12),
          _slider(
            label: 'Start opacity: ${_formatKeyframeNumber(_startOpacity)}',
            value: _startOpacity,
            min: 0,
            max: 1,
            divisions: 20,
            onChanged: (value) => setState(() {
              _startOpacity = value;
              _presetId = 'custom';
            }),
          ),
          _slider(
            label: 'End opacity: ${_formatKeyframeNumber(_endOpacity)}',
            value: _endOpacity,
            min: 0,
            max: 1,
            divisions: 20,
            onChanged: (value) => setState(() {
              _endOpacity = value;
              _presetId = 'custom';
            }),
          ),
          _slider(
            label:
                'Start translate X: ${_formatKeyframeNumber(_startTranslateX)} px',
            value: _startTranslateX,
            min: -100,
            max: 100,
            divisions: 200,
            onChanged: (value) => setState(() {
              _startTranslateX = value;
              _presetId = 'custom';
            }),
          ),
          _slider(
            label:
                'End translate X: ${_formatKeyframeNumber(_endTranslateX)} px',
            value: _endTranslateX,
            min: -100,
            max: 100,
            divisions: 200,
            onChanged: (value) => setState(() {
              _endTranslateX = value;
              _presetId = 'custom';
            }),
          ),
          _slider(
            label:
                'Start translate Y: ${_formatKeyframeNumber(_startTranslateY)} px',
            value: _startTranslateY,
            min: -100,
            max: 100,
            divisions: 200,
            onChanged: (value) => setState(() {
              _startTranslateY = value;
              _presetId = 'custom';
            }),
          ),
          _slider(
            label:
                'End translate Y: ${_formatKeyframeNumber(_endTranslateY)} px',
            value: _endTranslateY,
            min: -100,
            max: 100,
            divisions: 200,
            onChanged: (value) => setState(() {
              _endTranslateY = value;
              _presetId = 'custom';
            }),
          ),
          _slider(
            label: 'Start scale: ${_formatKeyframeNumber(_startScale)}',
            value: _startScale,
            min: 0.1,
            max: 3,
            divisions: 58,
            onChanged: (value) => setState(() {
              _startScale = value;
              _presetId = 'custom';
            }),
          ),
          _slider(
            label: 'End scale: ${_formatKeyframeNumber(_endScale)}',
            value: _endScale,
            min: 0.1,
            max: 3,
            divisions: 58,
            onChanged: (value) => setState(() {
              _endScale = value;
              _presetId = 'custom';
            }),
          ),
          _slider(
            label: 'Start rotation: ${_formatKeyframeNumber(_startRotate)} deg',
            value: _startRotate,
            min: -360,
            max: 360,
            divisions: 144,
            onChanged: (value) => setState(() {
              _startRotate = value;
              _presetId = 'custom';
            }),
          ),
          _slider(
            label: 'End rotation: ${_formatKeyframeNumber(_endRotate)} deg',
            value: _endRotate,
            min: -360,
            max: 360,
            divisions: 144,
            onChanged: (value) => setState(() {
              _endRotate = value;
              _presetId = 'custom';
            }),
          ),
          if (error.isNotEmpty) ...[
            const SizedBox(height: 8),
            Text(
              error,
              style: theme.textTheme.bodySmall?.copyWith(
                color: theme.colorScheme.error,
              ),
            ),
          ],
          const SizedBox(height: 8),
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
                          'Keyframes CSS',
                          style: theme.textTheme.titleSmall?.copyWith(
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                      CopyButton(text: css),
                    ],
                  ),
                  const SizedBox(height: 8),
                  ThemedCodeEditor(
                    initialValue: css,
                    onChanged: (_) {},
                    readOnly: true,
                    minLines: 8,
                    maxLines: 18,
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),
          ToolStatusBar(
            info: [
              _nameController.text.trim().isEmpty
                  ? 'Unnamed animation'
                  : _nameController.text.trim(),
              duration != null && duration.isFinite
                  ? '${_formatKeyframeNumber(duration)}s'
                  : 'Invalid duration',
              _timingFunction,
            ],
          ),
        ],
      ),
    );
  }
}
