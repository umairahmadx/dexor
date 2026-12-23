import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../../core/widgets/shared_widgets.dart';

double _requireFinite(double value, String label) {
  if (value.isNaN || value.isInfinite) {
    throw ArgumentError('$label must be a finite number.');
  }
  return value;
}

double _requirePositive(double value, String label) {
  _requireFinite(value, label);
  if (value <= 0) {
    throw ArgumentError('$label must be greater than zero.');
  }
  return value;
}

/// Converts a linear power or amplitude ratio to decibels.
double ratioToDecibels(double ratio, {bool amplitude = false}) {
  _requirePositive(ratio, 'Ratio');
  final factor = amplitude ? 20 : 10;
  return factor * (math.log(ratio) / math.ln10);
}

/// Converts decibels to a linear power or amplitude ratio.
double decibelsToRatio(double decibels, {bool amplitude = false}) {
  _requireFinite(decibels, 'Decibels');
  final factor = amplitude ? 20 : 10;
  final result = math.pow(10, decibels / factor).toDouble();
  if (!result.isFinite) {
    throw ArgumentError('Decibel value is too large.');
  }
  return result;
}

/// Converts dBm to milliwatts.
double dbmToMilliwatts(double dbm) {
  return decibelsToRatio(dbm);
}

/// Converts milliwatts to dBm.
double milliwattsToDbm(double milliwatts) {
  return ratioToDecibels(milliwatts);
}

/// Converts dBW to watts.
double dbwToWatts(double dbw) => decibelsToRatio(dbw);

/// Converts watts to dBW.
double wattsToDbw(double watts) => ratioToDecibels(watts);

/// Converts dBV to volts RMS.
double dbvToVolts(double dbv) {
  return decibelsToRatio(dbv, amplitude: true);
}

/// Converts volts RMS to dBV.
double voltsToDbv(double volts) {
  return ratioToDecibels(volts, amplitude: true);
}

/// Converts dBu (0.775 V reference) to volts RMS.
double dbuToVolts(double dbu) {
  return 0.775 * decibelsToRatio(dbu, amplitude: true);
}

/// Converts volts RMS to dBu.
double voltsToDbu(double volts) {
  _requirePositive(volts, 'Voltage');
  return ratioToDecibels(volts / 0.775, amplitude: true);
}

const _conversionOptions = <String, String>{
  'powerRatio': 'Power ratio (× ↔ dB)',
  'voltageRatio': 'Voltage ratio (× ↔ dB)',
  'dbm': 'Power level (mW ↔ dBm)',
  'dbw': 'Power level (W ↔ dBW)',
  'dbv': 'Voltage level (V ↔ dBV)',
  'dbu': 'Voltage level (V ↔ dBu)',
};

String _formatValue(double value) {
  if (value == 0) return '0';
  final abs = value.abs();
  if (abs >= 1e9 || abs < 1e-6) {
    return value.toStringAsExponential(4);
  }
  var text = value.toStringAsFixed(4);
  text = text.replaceFirst(RegExp(r'0+$'), '');
  text = text.replaceFirst(RegExp(r'\.$'), '');
  return text;
}

class DecibelConverterScreen extends StatefulWidget {
  const DecibelConverterScreen({super.key});

  @override
  State<DecibelConverterScreen> createState() => _DecibelConverterScreenState();
}

class _DecibelConverterScreenState extends State<DecibelConverterScreen> {
  final _valueController = TextEditingController(text: '10');
  String _conversion = 'powerRatio';
  bool _toDecibels = true;

  @override
  void dispose() {
    _valueController.dispose();
    super.dispose();
  }

  String get _inputLabel {
    final linear = _toDecibels;
    switch (_conversion) {
      case 'powerRatio':
      case 'voltageRatio':
        return linear ? 'Ratio' : 'Decibels (dB)';
      case 'dbm':
        return linear ? 'Power (mW)' : 'Level (dBm)';
      case 'dbw':
        return linear ? 'Power (W)' : 'Level (dBW)';
      case 'dbv':
        return linear ? 'Voltage (V)' : 'Level (dBV)';
      case 'dbu':
        return linear ? 'Voltage (V)' : 'Level (dBu)';
    }
    return 'Input value';
  }

  String get _outputLabel {
    final linear = _toDecibels;
    switch (_conversion) {
      case 'powerRatio':
      case 'voltageRatio':
        return linear ? 'Decibels (dB)' : 'Ratio';
      case 'dbm':
        return linear ? 'Level (dBm)' : 'Power (mW)';
      case 'dbw':
        return linear ? 'Level (dBW)' : 'Power (W)';
      case 'dbv':
        return linear ? 'Level (dBV)' : 'Voltage (V)';
      case 'dbu':
        return linear ? 'Level (dBu)' : 'Voltage (V)';
    }
    return 'Result';
  }

  String get _formula {
    switch (_conversion) {
      case 'powerRatio':
        return _toDecibels ? 'dB = 10 × log10(ratio)' : 'ratio = 10^(dB / 10)';
      case 'voltageRatio':
        return _toDecibels ? 'dB = 20 × log10(ratio)' : 'ratio = 10^(dB / 20)';
      case 'dbm':
        return _toDecibels ? 'dBm = 10 × log10(mW)' : 'mW = 10^(dBm / 10)';
      case 'dbw':
        return _toDecibels ? 'dBW = 10 × log10(W)' : 'W = 10^(dBW / 10)';
      case 'dbv':
        return _toDecibels ? 'dBV = 20 × log10(V)' : 'V = 10^(dBV / 20)';
      case 'dbu':
        return _toDecibels
            ? 'dBu = 20 × log10(V / 0.775)'
            : 'V = 0.775 × 10^(dBu / 20)';
    }
    return '';
  }

  double _convert(double value) {
    switch (_conversion) {
      case 'powerRatio':
        return _toDecibels ? ratioToDecibels(value) : decibelsToRatio(value);
      case 'voltageRatio':
        return _toDecibels
            ? ratioToDecibels(value, amplitude: true)
            : decibelsToRatio(value, amplitude: true);
      case 'dbm':
        return _toDecibels ? milliwattsToDbm(value) : dbmToMilliwatts(value);
      case 'dbw':
        return _toDecibels ? wattsToDbw(value) : dbwToWatts(value);
      case 'dbv':
        return _toDecibels ? voltsToDbv(value) : dbvToVolts(value);
      case 'dbu':
        return _toDecibels ? voltsToDbu(value) : dbuToVolts(value);
    }
    return double.nan;
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    var output = '';
    var error = '';
    final parsed = double.tryParse(
      _valueController.text.trim().replaceAll(',', ''),
    );
    if (parsed == null) {
      error = 'Enter a numeric value.';
    } else {
      try {
        output = _formatValue(_convert(parsed));
      } on ArgumentError catch (caught) {
        error = '${caught.message}';
      }
    }
    return Scaffold(
      appBar: AppBar(title: const Text('Decibel Converter')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text(
            'Convert power and voltage ratios to and from decibels, and convert '
            'common power and voltage levels (dBm, dBW, dBV, dBu).',
            style: theme.textTheme.bodyMedium,
          ),
          const SizedBox(height: 16),
          DropdownButtonFormField<String>(
            isExpanded: true,
            initialValue: _conversion,
            decoration: const InputDecoration(
              labelText: 'Conversion',
              border: OutlineInputBorder(),
            ),
            items: [
              for (final entry in _conversionOptions.entries)
                DropdownMenuItem(value: entry.key, child: Text(entry.value)),
            ],
            onChanged: (value) =>
                setState(() => _conversion = value ?? 'powerRatio'),
          ),
          const SizedBox(height: 12),
          SegmentedButton<bool>(
            segments: const [
              ButtonSegment(value: true, label: Text('To dB')),
              ButtonSegment(value: false, label: Text('From dB')),
            ],
            selected: {_toDecibels},
            onSelectionChanged: (selection) =>
                setState(() => _toDecibels = selection.first),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _valueController,
            keyboardType: const TextInputType.numberWithOptions(
              decimal: true,
              signed: true,
            ),
            onChanged: (_) => setState(() {}),
            decoration: InputDecoration(
              labelText: _inputLabel,
              border: const OutlineInputBorder(),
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
                          'Result',
                          style: theme.textTheme.titleSmall?.copyWith(
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                      CopyButton(text: output),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Text(_outputLabel, style: theme.textTheme.bodySmall),
                  const SizedBox(height: 4),
                  SelectableText(output, style: theme.textTheme.headlineSmall),
                  const SizedBox(height: 8),
                  Text(
                    _formula,
                    style: theme.textTheme.bodySmall?.copyWith(
                      fontFamily: 'monospace',
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
