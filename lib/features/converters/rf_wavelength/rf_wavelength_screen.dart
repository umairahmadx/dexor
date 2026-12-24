import 'package:flutter/material.dart';

import '../../../core/widgets/shared_widgets.dart';

const double speedOfLightMetersPerSecond = 299792458;

const Map<String, double> rfFrequencyUnitFactors = {
  'Hz': 1,
  'kHz': 1000,
  'MHz': 1000000,
  'GHz': 1000000000,
};

String _trimFixed(double value, int decimals) {
  var text = value.toStringAsFixed(decimals);
  if (text.contains('.')) {
    while (text.endsWith('0')) {
      text = text.substring(0, text.length - 1);
    }
    if (text.endsWith('.')) {
      text = text.substring(0, text.length - 1);
    }
  }
  return text == '-0' ? '0' : text;
}

String formatRfFrequency(double frequencyHz) {
  if (!frequencyHz.isFinite || frequencyHz <= 0) return '—';
  if (frequencyHz >= 1e9) {
    return '${_trimFixed(frequencyHz / 1e9, 4)} GHz';
  }
  if (frequencyHz >= 1e6) {
    return '${_trimFixed(frequencyHz / 1e6, 4)} MHz';
  }
  if (frequencyHz >= 1e3) {
    return '${_trimFixed(frequencyHz / 1e3, 4)} kHz';
  }
  return '${_trimFixed(frequencyHz, 4)} Hz';
}

String formatRfLength(double meters) {
  if (!meters.isFinite || meters <= 0) return '—';
  if (meters >= 1000) return '${_trimFixed(meters / 1000, 4)} km';
  return '${_trimFixed(meters, 4)} m';
}

double rfFrequencyToHz(double value, String unit) {
  if (!value.isFinite || value <= 0) {
    throw ArgumentError('Frequency must be a positive finite number.');
  }
  final factor = rfFrequencyUnitFactors[unit];
  if (factor == null) {
    throw ArgumentError('Unknown frequency unit "$unit".');
  }
  return value * factor;
}

String rfBandName(double frequencyHz) {
  if (frequencyHz < 3) return 'Below ELF (<3 Hz)';
  if (frequencyHz < 30) return 'ELF (3–30 Hz)';
  if (frequencyHz < 300) return 'SLF (30–300 Hz)';
  if (frequencyHz < 3000) return 'ULF (300 Hz–3 kHz)';
  if (frequencyHz < 30000) return 'VLF (3–30 kHz)';
  if (frequencyHz < 300000) return 'LF (30–300 kHz)';
  if (frequencyHz < 3000000) return 'MF (300 kHz–3 MHz)';
  if (frequencyHz < 30000000) return 'HF (3–30 MHz)';
  if (frequencyHz < 300000000) return 'VHF (30–300 MHz)';
  if (frequencyHz < 3000000000) return 'UHF (300 MHz–3 GHz)';
  if (frequencyHz < 30000000000) return 'SHF (3–30 GHz)';
  if (frequencyHz < 300000000000) return 'EHF (30–300 GHz)';
  return 'Above 300 GHz (THz / sub-mm)';
}

class RfWavelengthResult {
  const RfWavelengthResult({
    required this.frequencyHz,
    required this.wavelengthMeters,
    required this.velocityFactor,
    required this.bandName,
  });

  final double frequencyHz;
  final double wavelengthMeters;
  final double velocityFactor;
  final String bandName;

  double get effectiveWavelengthMeters => wavelengthMeters * velocityFactor;
  double get fullWaveMeters => effectiveWavelengthMeters;
  double get halfWaveMeters => effectiveWavelengthMeters / 2;
  double get quarterWaveMeters => effectiveWavelengthMeters / 4;
  double get fiveEighthWaveMeters => effectiveWavelengthMeters * 0.625;

  String get frequencyLabel => formatRfFrequency(frequencyHz);
  String get wavelengthLabel => formatRfLength(wavelengthMeters);
  String get effectiveWavelengthLabel =>
      formatRfLength(effectiveWavelengthMeters);
  String get fullWaveLabel => formatRfLength(fullWaveMeters);
  String get halfWaveLabel => formatRfLength(halfWaveMeters);
  String get quarterWaveLabel => formatRfLength(quarterWaveMeters);
  String get fiveEighthWaveLabel => formatRfLength(fiveEighthWaveMeters);
}

/// Calculates wavelength and common antenna lengths for an RF frequency.
RfWavelengthResult calculateRfWavelength({
  required double value,
  String unit = 'Hz',
  double velocityFactor = 1.0,
}) {
  final frequencyHz = rfFrequencyToHz(value, unit);
  if (!velocityFactor.isFinite || velocityFactor <= 0 || velocityFactor > 1) {
    throw ArgumentError(
      'Velocity factor must be greater than 0 and at most 1.',
    );
  }
  return RfWavelengthResult(
    frequencyHz: frequencyHz,
    wavelengthMeters: speedOfLightMetersPerSecond / frequencyHz,
    velocityFactor: velocityFactor,
    bandName: rfBandName(frequencyHz),
  );
}

String formatRfWavelengthReport(RfWavelengthResult result) {
  return [
    'Frequency: ${result.frequencyLabel}',
    'Band: ${result.bandName}',
    'Wavelength (free space): ${result.wavelengthLabel}',
    'Velocity factor: ${_trimFixed(result.velocityFactor, 4)}',
    'Effective wavelength: ${result.effectiveWavelengthLabel}',
    'Full wave: ${result.fullWaveLabel}',
    '1/2 wave: ${result.halfWaveLabel}',
    '1/4 wave: ${result.quarterWaveLabel}',
    '5/8 wave: ${result.fiveEighthWaveLabel}',
  ].join('\n');
}

class RfWavelengthCalculatorScreen extends StatefulWidget {
  const RfWavelengthCalculatorScreen({super.key});

  @override
  State<RfWavelengthCalculatorScreen> createState() =>
      _RfWavelengthCalculatorScreenState();
}

class _RfWavelengthCalculatorScreenState
    extends State<RfWavelengthCalculatorScreen> {
  final _frequencyController = TextEditingController(text: '433.92');
  final _velocityFactorController = TextEditingController(text: '1.0');
  String _unit = 'MHz';

  @override
  void dispose() {
    _frequencyController.dispose();
    _velocityFactorController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    RfWavelengthResult? result;
    var error = '';
    final frequencyText = _frequencyController.text.trim();
    final velocityText = _velocityFactorController.text.trim();
    if (frequencyText.isNotEmpty && velocityText.isNotEmpty) {
      try {
        final value = double.tryParse(frequencyText);
        if (value == null) {
          throw const FormatException('Enter a valid frequency value.');
        }
        final velocityFactor = double.tryParse(velocityText);
        if (velocityFactor == null) {
          throw const FormatException(
            'Enter a valid velocity factor between 0 and 1.',
          );
        }
        result = calculateRfWavelength(
          value: value,
          unit: _unit,
          velocityFactor: velocityFactor,
        );
      } on FormatException catch (caught) {
        error = caught.message;
      } on ArgumentError catch (caught) {
        error = '${caught.message}';
      }
    }
    final info = result;
    return Scaffold(
      appBar: AppBar(title: const Text('RF Wavelength Calculator')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text(
            'Convert an RF frequency into free-space wavelength and practical '
            'full-wave, half-wave, quarter-wave, and 5/8-wave antenna lengths.',
            style: theme.textTheme.bodyMedium,
          ),
          const SizedBox(height: 16),
          TextField(
            controller: _frequencyController,
            onChanged: (_) => setState(() {}),
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            style: const TextStyle(fontFamily: 'monospace'),
            decoration: const InputDecoration(
              labelText: 'Frequency',
              helperText: 'Positive numeric value, e.g. 433.92 or 7.074.',
              border: OutlineInputBorder(),
            ),
          ),
          const SizedBox(height: 16),
          DropdownButtonFormField<String>(
            initialValue: _unit,
            isExpanded: true,
            decoration: const InputDecoration(
              labelText: 'Frequency unit',
              border: OutlineInputBorder(),
            ),
            items: const [
              DropdownMenuItem(value: 'Hz', child: Text('Hz')),
              DropdownMenuItem(value: 'kHz', child: Text('kHz')),
              DropdownMenuItem(value: 'MHz', child: Text('MHz')),
              DropdownMenuItem(value: 'GHz', child: Text('GHz')),
            ],
            onChanged: (value) => setState(() => _unit = value ?? 'MHz'),
          ),
          const SizedBox(height: 16),
          TextField(
            controller: _velocityFactorController,
            onChanged: (_) => setState(() {}),
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            style: const TextStyle(fontFamily: 'monospace'),
            decoration: const InputDecoration(
              labelText: 'Velocity factor',
              helperText: '0.1–1.0; use 1.0 for free space or 0.66 for coax.',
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
                          'Wavelength & antenna lengths',
                          style: theme.textTheme.titleSmall?.copyWith(
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                      CopyButton(
                        text: info == null
                            ? ''
                            : formatRfWavelengthReport(info),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  if (info != null) ...[
                    _detailRow(theme, 'Frequency', info.frequencyLabel),
                    _detailRow(theme, 'Band', info.bandName),
                    _detailRow(
                      theme,
                      'Wavelength (free space)',
                      info.wavelengthLabel,
                    ),
                    _detailRow(
                      theme,
                      'Velocity factor',
                      _trimFixed(info.velocityFactor, 4),
                    ),
                    _detailRow(
                      theme,
                      'Effective wavelength',
                      info.effectiveWavelengthLabel,
                    ),
                    _detailRow(theme, 'Full wave', info.fullWaveLabel),
                    _detailRow(theme, '1/2 wave', info.halfWaveLabel),
                    _detailRow(theme, '1/4 wave', info.quarterWaveLabel),
                    _detailRow(theme, '5/8 wave', info.fiveEighthWaveLabel),
                  ] else
                    Text(
                      'Enter a frequency to calculate wavelength.',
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
            width: 170,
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
