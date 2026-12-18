import 'package:flutter/material.dart';

import '../../../core/services/file_service.dart';
import '../../../core/widgets/shared_widgets.dart';
import '../core/tools/color_picker_tool.dart';

class ColorPickerScreen extends StatefulWidget {
  const ColorPickerScreen({super.key});

  @override
  State<ColorPickerScreen> createState() => _ColorPickerScreenState();
}

class _ColorPickerScreenState extends State<ColorPickerScreen> {
  Color _selectedColor = const Color(0xFFFF5733);
  late final TextEditingController _hexController;
  String _hexError = '';
  List<Color> _imagePalette = const [];
  String? _imageName;

  @override
  void initState() {
    super.initState();
    _hexController = TextEditingController(text: 'FF5733');
  }

  @override
  void dispose() {
    _hexController.dispose();
    super.dispose();
  }

  void _parseHex(String input) {
    final clean = input.replaceAll('#', '').trim().toUpperCase();
    if (clean.isEmpty) {
      setState(() => _hexError = '');
      return;
    }
    if (!RegExp(r'^[0-9A-F]+$').hasMatch(clean)) {
      setState(() => _hexError = 'Only 0-9 and A-F are valid hex digits.');
      return;
    }
    var expanded = clean;
    if (clean.length == 3) {
      expanded = clean.split('').map((c) => '$c$c').join();
    }
    if (expanded.length == 6) {
      expanded = 'FF$expanded';
    }
    if (expanded.length != 8) {
      setState(() => _hexError = 'Use 3, 6 or 8 hex digits (e.g. FF5733).');
      return;
    }
    final value = int.tryParse(expanded, radix: 16);
    if (value == null) {
      setState(() => _hexError = 'Invalid hex value.');
      return;
    }
    setState(() {
      _selectedColor = Color(value);
      _hexError = '';
    });
  }

  String _colorToHex(Color color) {
    final argb = color.toARGB32();
    final r = ((argb >> 16) & 0xFF).toRadixString(16).padLeft(2, '0');
    final g = ((argb >> 8) & 0xFF).toRadixString(16).padLeft(2, '0');
    final b = (argb & 0xFF).toRadixString(16).padLeft(2, '0');
    final a = (argb >> 24) & 0xFF;
    return a == 0xFF ? '$r$g$b'.toUpperCase() : '$a$r$g$b'.toUpperCase();
  }

  int _channel(Color color, String channel) {
    final argb = color.toARGB32();
    return switch (channel) {
      'r' => (argb >> 16) & 0xFF,
      'g' => (argb >> 8) & 0xFF,
      _ => argb & 0xFF,
    };
  }

  String _colorToRgb(Color color) {
    return 'rgb(${_channel(color, 'r')}, ${_channel(color, 'g')}, ${_channel(color, 'b')})';
  }

  String _colorToHsl(Color color) {
    final hsl = HSLColor.fromColor(color);
    return 'hsl(${hsl.hue.toStringAsFixed(1)}, '
        '${(hsl.saturation * 100).toStringAsFixed(1)}%, '
        '${(hsl.lightness * 100).toStringAsFixed(1)}%)';
  }

  void _onChannelChanged(String channel, double value) {
    final r = _channel(_selectedColor, 'r');
    final g = _channel(_selectedColor, 'g');
    final b = _channel(_selectedColor, 'b');
    final v = value.round().clamp(0, 255).toInt();
    final next = switch (channel) {
      'r' => Color.fromARGB(255, v, g, b),
      'g' => Color.fromARGB(255, r, v, b),
      _ => Color.fromARGB(255, r, g, v),
    };
    setState(() {
      _selectedColor = next;
      _hexController.text = _colorToHex(next);
      _hexError = '';
    });
  }

  Future<void> _sampleFromImage() async {
    try {
      final file = await FileService.pickImage();
      if (file == null || !mounted) return;
      final palette = await ColorPickerTool.dominantColors(file, count: 8);
      if (!mounted) return;
      setState(() {
        _imagePalette = palette;
        _imageName = file.uri.pathSegments.isEmpty
            ? file.path
            : file.uri.pathSegments.last;
      });
      if (palette.isEmpty) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('No palette colors found in image.')),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text('Could not read image: $e')));
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final hex = _colorToHex(_selectedColor);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Color Picker'),
        actions: [
          IconButton(
            tooltip: 'Sample palette from image',
            onPressed: _sampleFromImage,
            icon: const Icon(Icons.image_search),
          ),
          CopyButton(text: '#$hex', label: 'Copy'),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          // Color preview
          Container(
            height: 200,
            decoration: BoxDecoration(
              color: _selectedColor,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: theme.colorScheme.outlineVariant),
            ),
          ),
          const SizedBox(height: 24),

          // Hex input
          TextField(
            onChanged: _parseHex,
            decoration: InputDecoration(
              labelText: 'Hex Color',
              prefixText: '#',
              hintText: 'FF5733',
              errorText: _hexError.isEmpty ? null : _hexError,
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
              ),
              contentPadding: const EdgeInsets.all(12),
            ),
            controller: _hexController,
          ),
          const SizedBox(height: 16),

          // Color details
          _ColorInfoCard(label: 'HEX', value: '#$hex'),
          _ColorInfoCard(label: 'RGB', value: _colorToRgb(_selectedColor)),
          _ColorInfoCard(label: 'HSL', value: _colorToHsl(_selectedColor)),
          _ColorInfoCard(
            label: 'Decimal',
            value: _selectedColor.toARGB32().toString(),
          ),

          const SizedBox(height: 16),

          // Color sliders
          Text(
            'RGB Sliders',
            style: theme.textTheme.titleMedium?.copyWith(
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 12),
          for (final channel in const ['r', 'g', 'b'])
            _ColorSlider(
              label: channel.toUpperCase(),
              value: _channel(_selectedColor, channel),
              onChanged: (value) => _onChannelChanged(channel, value),
            ),

          if (_imageName != null) ...[
            const SizedBox(height: 16),
            Text(
              'Palette from $_imageName',
              style: theme.textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final color in _imagePalette)
                  Tooltip(
                    message: '#${_colorToHex(color)}',
                    child: InkWell(
                      customBorder: const CircleBorder(),
                      onTap: () {
                        setState(() {
                          _selectedColor = color;
                          _hexController.text = _colorToHex(color);
                          _hexError = '';
                        });
                      },
                      child: Container(
                        width: 44,
                        height: 44,
                        decoration: BoxDecoration(
                          color: color,
                          shape: BoxShape.circle,
                          border: Border.all(
                            color: theme.colorScheme.outlineVariant,
                          ),
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}

class _ColorInfoCard extends StatelessWidget {
  const _ColorInfoCard({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Card(
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(label, style: theme.textTheme.labelSmall),
              const SizedBox(height: 4),
              SelectableText(
                value,
                style: theme.textTheme.bodySmall?.copyWith(
                  fontFamily: 'monospace',
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ColorSlider extends StatelessWidget {
  const _ColorSlider({
    required this.label,
    required this.value,
    required this.onChanged,
  });

  final String label;
  final int value;
  final ValueChanged<double> onChanged;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Row(
        children: [
          SizedBox(width: 40, child: Text(label)),
          Expanded(
            child: Slider(
              value: value.toDouble(),
              min: 0,
              max: 255,
              divisions: 255,
              onChanged: onChanged,
            ),
          ),
          SizedBox(
            width: 50,
            child: Text(value.toString(), textAlign: TextAlign.right),
          ),
        ],
      ),
    );
  }
}
