import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../../core/widgets/shared_widgets.dart';

class WavelengthColorResult {
  const WavelengthColorResult({
    required this.wavelengthNm,
    required this.red,
    required this.green,
    required this.blue,
    required this.hex,
    required this.frequencyThz,
    required this.photonEnergyEv,
    required this.colorName,
  });

  final double wavelengthNm;
  final int red;
  final int green;
  final int blue;
  final String hex;
  final double frequencyThz;
  final double photonEnergyEv;
  final String colorName;

  String get rgbLabel => 'rgb($red, $green, $blue)';
  String get frequencyLabel => '${frequencyThz.toStringAsFixed(2)} THz';
  String get energyLabel => '${photonEnergyEv.toStringAsFixed(3)} eV';
}

String spectralColorName(double wavelengthNm) {
  if (wavelengthNm < 450) return 'Violet';
  if (wavelengthNm < 485) return 'Blue';
  if (wavelengthNm < 500) return 'Cyan';
  if (wavelengthNm < 565) return 'Green';
  if (wavelengthNm < 590) return 'Yellow';
  if (wavelengthNm < 625) return 'Orange';
  return 'Red';
}

int _channel(double value, double factor) {
  if (value <= 0) return 0;
  final adjusted = math.pow(value * factor, 0.8).toDouble();
  return (adjusted * 255).round().clamp(0, 255);
}

/// Approximates a visible-spectrum RGB color for a wavelength in nanometres.
WavelengthColorResult wavelengthToColor(double wavelengthNm) {
  if (!wavelengthNm.isFinite || wavelengthNm < 380 || wavelengthNm > 780) {
    throw ArgumentError(
      'Wavelength must be a finite value between 380 and 780 nm.',
    );
  }
  double red;
  double green;
  double blue;
  if (wavelengthNm < 440) {
    red = -(wavelengthNm - 440) / (440 - 380);
    green = 0;
    blue = 1;
  } else if (wavelengthNm < 490) {
    red = 0;
    green = (wavelengthNm - 440) / (490 - 440);
    blue = 1;
  } else if (wavelengthNm < 510) {
    red = 0;
    green = 1;
    blue = -(wavelengthNm - 510) / (510 - 490);
  } else if (wavelengthNm < 580) {
    red = (wavelengthNm - 510) / (580 - 510);
    green = 1;
    blue = 0;
  } else if (wavelengthNm < 645) {
    red = 1;
    green = -(wavelengthNm - 645) / (645 - 580);
    blue = 0;
  } else {
    red = 1;
    green = 0;
    blue = 0;
  }
  double factor;
  if (wavelengthNm < 420) {
    factor = 0.3 + 0.7 * (wavelengthNm - 380) / (420 - 380);
  } else if (wavelengthNm > 700) {
    factor = 0.3 + 0.7 * (780 - wavelengthNm) / (780 - 700);
  } else {
    factor = 1;
  }
  final redValue = _channel(red, factor);
  final greenValue = _channel(green, factor);
  final blueValue = _channel(blue, factor);
  final hex =
      ('#${redValue.toRadixString(16).padLeft(2, '0')}'
              '${greenValue.toRadixString(16).padLeft(2, '0')}'
              '${blueValue.toRadixString(16).padLeft(2, '0')}')
          .toUpperCase();
  final frequencyThz = 299792.458 / wavelengthNm;
  final photonEnergyEv = 1239.841984 / wavelengthNm;
  return WavelengthColorResult(
    wavelengthNm: wavelengthNm,
    red: redValue,
    green: greenValue,
    blue: blueValue,
    hex: hex,
    frequencyThz: frequencyThz,
    photonEnergyEv: photonEnergyEv,
    colorName: spectralColorName(wavelengthNm),
  );
}

String formatWavelengthColorReport(WavelengthColorResult result) {
  return [
    'Wavelength: ${result.wavelengthNm.toStringAsFixed(1)} nm',
    'Color name: ${result.colorName}',
    'HEX: ${result.hex}',
    'RGB: ${result.rgbLabel}',
    'Frequency: ${result.frequencyLabel}',
    'Photon energy: ${result.energyLabel}',
  ].join('\n');
}

class WavelengthColorConverterScreen extends StatefulWidget {
  const WavelengthColorConverterScreen({super.key});

  @override
  State<WavelengthColorConverterScreen> createState() =>
      _WavelengthColorConverterScreenState();
}

class _WavelengthColorConverterScreenState
    extends State<WavelengthColorConverterScreen> {
  final _controller = TextEditingController(text: '480');

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    WavelengthColorResult? result;
    var error = '';
    if (_controller.text.trim().isNotEmpty) {
      try {
        final wavelength = double.tryParse(_controller.text.trim());
        if (wavelength == null) {
          throw const FormatException(
            'Enter a valid wavelength in nanometres.',
          );
        }
        result = wavelengthToColor(wavelength);
      } on FormatException catch (caught) {
        error = caught.message;
      } on ArgumentError catch (caught) {
        error = '${caught.message}';
      }
    }
    final info = result;
    return Scaffold(
      appBar: AppBar(title: const Text('Wavelength to Color Converter')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text(
            'Approximate the visible-spectrum color for a wavelength in '
            'nanometres, with HEX, RGB, frequency, and photon energy.',
            style: theme.textTheme.bodyMedium,
          ),
          const SizedBox(height: 16),
          TextField(
            controller: _controller,
            onChanged: (_) => setState(() {}),
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            style: const TextStyle(fontFamily: 'monospace'),
            decoration: const InputDecoration(
              labelText: 'Wavelength (nm)',
              helperText: 'Visible light wavelength between 380 and 780 nm.',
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
                          'Spectral color',
                          style: theme.textTheme.titleSmall?.copyWith(
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                      CopyButton(
                        text: info == null
                            ? ''
                            : formatWavelengthColorReport(info),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  if (info != null) ...[
                    Container(
                      height: 56,
                      decoration: BoxDecoration(
                        color: Color.fromARGB(
                          255,
                          info.red,
                          info.green,
                          info.blue,
                        ),
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(
                          color: theme.colorScheme.outlineVariant,
                        ),
                      ),
                    ),
                    const SizedBox(height: 10),
                    _detailRow(theme, 'Color name', info.colorName),
                    _detailRow(theme, 'HEX', info.hex),
                    _detailRow(theme, 'RGB', info.rgbLabel),
                    _detailRow(
                      theme,
                      'Wavelength',
                      '${info.wavelengthNm.toStringAsFixed(2)} nm',
                    ),
                    _detailRow(theme, 'Frequency', info.frequencyLabel),
                    _detailRow(theme, 'Photon energy', info.energyLabel),
                  ] else
                    Text(
                      'Enter a wavelength to estimate its color.',
                      style: theme.textTheme.bodyMedium,
                    ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _detailRow(ThemeData theme, String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 3),
      child: Row(
        children: [
          SizedBox(
            width: 135,
            child: Text(
              label,
              style: theme.textTheme.bodySmall?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
          ),
          Expanded(
            child: Text(
              value,
              style: theme.textTheme.bodyMedium?.copyWith(
                fontFamily: 'monospace',
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
