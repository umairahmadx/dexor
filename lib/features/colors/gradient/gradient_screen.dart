import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../../core/theme/app_tokens.dart';
import '../../../core/widgets/shared_widgets.dart';

class GradientScreen extends StatefulWidget {
  const GradientScreen({super.key});

  @override
  State<GradientScreen> createState() => _GradientScreenState();
}

class _GradientScreenState extends State<GradientScreen> {
  final List<Color> _colors = [
    const Color(0xFF000000),
    const Color(0xFFFFFFFF),
  ];
  final List<TextEditingController> _controllers = [
    TextEditingController(text: '000000'),
    TextEditingController(text: 'FFFFFF'),
  ];
  double _angle = 90;

  @override
  void dispose() {
    for (final c in _controllers) {
      c.dispose();
    }
    super.dispose();
  }

  static Color? _parseHex(String hex) {
    final clean = hex.replaceAll('#', '').trim();
    if (clean.length != 6) return null;
    final value = int.tryParse(clean, radix: 16);
    if (value == null) return null;
    return Color(0xFF000000 | value);
  }

  static String _toHex(Color color) {
    final r = (color.r * 255).round().toRadixString(16).padLeft(2, '0');
    final g = (color.g * 255).round().toRadixString(16).padLeft(2, '0');
    final b = (color.b * 255).round().toRadixString(16).padLeft(2, '0');
    return '$r$g$b'.toUpperCase();
  }

  void _onHexChanged(int index, String value) {
    final color = _parseHex(value);
    // Only complain on a clearly-finished but invalid entry to avoid noise while typing.
    if (color == null) {
      if (value.replaceAll('#', '').trim().isNotEmpty) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Invalid hex. Use 6 hex digits (e.g. FF8800).'),
          ),
        );
      }
      return;
    }
    setState(() => _colors[index] = color);
  }

  void _addStop() {
    setState(() {
      final last = _colors.last;
      _colors.add(last);
      _controllers.add(TextEditingController(text: _toHex(last)));
    });
  }

  void _removeStop(int index) {
    if (_colors.length <= 2) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('At least 2 color stops are required.')),
      );
      return;
    }
    setState(() {
      _colors.removeAt(index);
      _controllers.removeAt(index).dispose();
    });
  }

  Alignment _begin(double angleDeg) {
    final rad = angleDeg * math.pi / 180;
    return Alignment(-math.sin(rad), math.cos(rad));
  }

  Alignment _end(double angleDeg) {
    final rad = angleDeg * math.pi / 180;
    return Alignment(math.sin(rad), -math.cos(rad));
  }

  String _css() {
    final stops = <String>[];
    for (var i = 0; i < _colors.length; i++) {
      final pct = _colors.length == 1 ? 0 : (i / (_colors.length - 1) * 100);
      stops.add('#${_toHex(_colors[i])} ${pct.round()}%');
    }
    return 'linear-gradient(${_angle.round()}deg, ${stops.join(', ')})';
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final css = _css();

    return Scaffold(
      appBar: AppBar(
        title: const Text('Gradient Builder'),
        actions: [CopyButton(text: css)],
      ),
      body: ListView(
        padding: const EdgeInsets.all(AppTokens.spacingLg),
        children: [
          // Live preview
          Container(
            height: 140,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(AppTokens.radiusMd),
              gradient: LinearGradient(
                begin: _begin(_angle),
                end: _end(_angle),
                colors: List<Color>.from(_colors),
              ),
            ),
          ),
          const SizedBox(height: AppTokens.spacingLg),

          // Angle slider
          Text('Angle: ${_angle.round()}°', style: theme.textTheme.titleSmall),
          Slider(
            value: _angle,
            min: 0,
            max: 360,
            divisions: 360,
            label: '${_angle.round()}°',
            onChanged: (value) => setState(() => _angle = value),
          ),
          const SizedBox(height: AppTokens.spacingMd),

          // Color stops
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text('Color Stops', style: theme.textTheme.titleMedium),
              TextButton.icon(
                onPressed: _addStop,
                icon: const Icon(Icons.add),
                label: const Text('Add'),
              ),
            ],
          ),
          const SizedBox(height: AppTokens.spacingSm),
          for (var i = 0; i < _colors.length; i++)
            Padding(
              padding: const EdgeInsets.only(bottom: AppTokens.spacingSm),
              child: Row(
                children: [
                  Container(
                    width: 36,
                    height: 36,
                    decoration: BoxDecoration(
                      color: _colors[i],
                      borderRadius: BorderRadius.circular(AppTokens.radiusSm),
                      border: Border.all(
                        color: theme.colorScheme.outlineVariant,
                      ),
                    ),
                  ),
                  const SizedBox(width: AppTokens.spacingSm),
                  Expanded(
                    child: TextField(
                      controller: _controllers[i],
                      onChanged: (value) => _onHexChanged(i, value),
                      decoration: InputDecoration(
                        labelText: 'Stop ${i + 1}',
                        prefixText: '#',
                        hintText: 'RRGGBB',
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(
                            AppTokens.radiusSm,
                          ),
                        ),
                        contentPadding: const EdgeInsets.all(12),
                      ),
                    ),
                  ),
                  const SizedBox(width: AppTokens.spacingSm),
                  IconButton(
                    onPressed: () => _removeStop(i),
                    icon: const Icon(Icons.remove_circle_outline),
                    tooltip: 'Remove stop',
                  ),
                ],
              ),
            ),

          const SizedBox(height: AppTokens.spacingLg),

          // CSS output
          Text('CSS', style: theme.textTheme.titleSmall),
          const SizedBox(height: AppTokens.spacingSm),
          ThemedCodeEditor(
            initialValue: css,
            onChanged: (_) {},
            readOnly: true,
            minLines: 2,
            maxLines: 4,
          ),
        ],
      ),
      bottomNavigationBar: ToolStatusBar(
        info: ['Angle: ${_angle.round()}°', 'Stops: ${_colors.length}'],
      ),
    );
  }
}
