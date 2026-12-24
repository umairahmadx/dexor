import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../../core/widgets/shared_widgets.dart';

class RoomMode {
  const RoomMode({
    required this.nx,
    required this.ny,
    required this.nz,
    required this.frequencyHz,
    required this.type,
  });

  final int nx;
  final int ny;
  final int nz;
  final double frequencyHz;
  final String type;

  String get orderLabel => '($nx, $ny, $nz)';
  String get frequencyLabel => '${frequencyHz.toStringAsFixed(2)} Hz';
}

/// Calculates axial, tangential, and oblique room modes up to a frequency.
List<RoomMode> calculateRoomModes({
  required double lengthMeters,
  required double widthMeters,
  required double heightMeters,
  double maxFrequencyHz = 200,
  double speedOfSound = 343,
}) {
  if (!lengthMeters.isFinite || lengthMeters <= 0) {
    throw ArgumentError('Room length must be a positive finite number.');
  }
  if (!widthMeters.isFinite || widthMeters <= 0) {
    throw ArgumentError('Room width must be a positive finite number.');
  }
  if (!heightMeters.isFinite || heightMeters <= 0) {
    throw ArgumentError('Room height must be a positive finite number.');
  }
  if (!maxFrequencyHz.isFinite ||
      maxFrequencyHz <= 0 ||
      maxFrequencyHz > 20000) {
    throw ArgumentError(
      'Maximum frequency must be greater than 0 and at most 20000 Hz.',
    );
  }
  if (!speedOfSound.isFinite || speedOfSound <= 0) {
    throw ArgumentError('Speed of sound must be a positive finite number.');
  }
  final maxNx = (2 * maxFrequencyHz * lengthMeters / speedOfSound).floor();
  final maxNy = (2 * maxFrequencyHz * widthMeters / speedOfSound).floor();
  final maxNz = (2 * maxFrequencyHz * heightMeters / speedOfSound).floor();
  if ((maxNx + 1) * (maxNy + 1) * (maxNz + 1) > 200000) {
    throw ArgumentError(
      'Room mode range is too large; lower the maximum frequency.',
    );
  }
  final factor = speedOfSound / 2;
  final modes = <RoomMode>[];
  for (var nx = 0; nx <= maxNx; nx++) {
    for (var ny = 0; ny <= maxNy; ny++) {
      for (var nz = 0; nz <= maxNz; nz++) {
        if (nx == 0 && ny == 0 && nz == 0) continue;
        final frequency =
            factor *
            math.sqrt(
              math.pow(nx / lengthMeters, 2) +
                  math.pow(ny / widthMeters, 2) +
                  math.pow(nz / heightMeters, 2),
            );
        if (frequency > maxFrequencyHz + 1e-9) continue;
        final nonZero = (nx > 0 ? 1 : 0) + (ny > 0 ? 1 : 0) + (nz > 0 ? 1 : 0);
        final String type;
        if (nonZero == 1) {
          if (nx > 0) {
            type = 'Axial (L)';
          } else if (ny > 0) {
            type = 'Axial (W)';
          } else {
            type = 'Axial (H)';
          }
        } else if (nonZero == 2) {
          type = 'Tangential';
        } else {
          type = 'Oblique';
        }
        modes.add(
          RoomMode(nx: nx, ny: ny, nz: nz, frequencyHz: frequency, type: type),
        );
      }
    }
  }
  modes.sort((a, b) {
    final byFrequency = a.frequencyHz.compareTo(b.frequencyHz);
    if (byFrequency != 0) return byFrequency;
    final byX = a.nx.compareTo(b.nx);
    if (byX != 0) return byX;
    final byY = a.ny.compareTo(b.ny);
    if (byY != 0) return byY;
    return a.nz.compareTo(b.nz);
  });
  if (modes.length > 1000) {
    throw ArgumentError('Too many room modes; lower the maximum frequency.');
  }
  return modes;
}

String formatRoomModeReport(List<RoomMode> modes) {
  return modes
      .map(
        (mode) =>
            '${mode.frequencyLabel.padLeft(10)}  '
            '${mode.orderLabel}  ${mode.type}',
      )
      .join('\n');
}

class RoomModeCalculatorScreen extends StatefulWidget {
  const RoomModeCalculatorScreen({super.key});

  @override
  State<RoomModeCalculatorScreen> createState() =>
      _RoomModeCalculatorScreenState();
}

class _RoomModeCalculatorScreenState extends State<RoomModeCalculatorScreen> {
  final _lengthController = TextEditingController(text: '4.0');
  final _widthController = TextEditingController(text: '3.0');
  final _heightController = TextEditingController(text: '2.5');
  final _maxFrequencyController = TextEditingController(text: '200');
  final _speedController = TextEditingController(text: '343');

  @override
  void dispose() {
    _lengthController.dispose();
    _widthController.dispose();
    _heightController.dispose();
    _maxFrequencyController.dispose();
    _speedController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    List<RoomMode>? modes;
    var error = '';
    final texts = [
      _lengthController.text.trim(),
      _widthController.text.trim(),
      _heightController.text.trim(),
      _maxFrequencyController.text.trim(),
      _speedController.text.trim(),
    ];
    if (texts.every((text) => text.isNotEmpty)) {
      try {
        final length = double.tryParse(texts[0]);
        final width = double.tryParse(texts[1]);
        final height = double.tryParse(texts[2]);
        final maxFrequency = double.tryParse(texts[3]);
        final speed = double.tryParse(texts[4]);
        if (length == null || width == null || height == null) {
          throw const FormatException('Enter valid room dimensions in metres.');
        }
        if (maxFrequency == null) {
          throw const FormatException('Enter a valid maximum frequency in Hz.');
        }
        if (speed == null) {
          throw const FormatException('Enter a valid speed of sound in m/s.');
        }
        modes = calculateRoomModes(
          lengthMeters: length,
          widthMeters: width,
          heightMeters: height,
          maxFrequencyHz: maxFrequency,
          speedOfSound: speed,
        );
      } on FormatException catch (caught) {
        error = caught.message;
      } on ArgumentError catch (caught) {
        error = '${caught.message}';
      }
    }
    final list = modes;
    final report = list == null ? '' : formatRoomModeReport(list);
    final axial = list == null
        ? 0
        : list.where((mode) => mode.type.startsWith('Axial')).length;
    final tangential = list == null
        ? 0
        : list.where((mode) => mode.type == 'Tangential').length;
    final oblique = list == null
        ? 0
        : list.where((mode) => mode.type == 'Oblique').length;
    return Scaffold(
      appBar: AppBar(title: const Text('Room Mode Calculator')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text(
            'Calculate axial, tangential, and oblique room modes for a '
            'rectangular listening room, sorted by frequency.',
            style: theme.textTheme.bodyMedium,
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(
                child: TextField(
                  controller: _lengthController,
                  onChanged: (_) => setState(() {}),
                  keyboardType: const TextInputType.numberWithOptions(
                    decimal: true,
                  ),
                  style: const TextStyle(fontFamily: 'monospace'),
                  decoration: const InputDecoration(
                    labelText: 'Length (m)',
                    border: OutlineInputBorder(),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: TextField(
                  controller: _widthController,
                  onChanged: (_) => setState(() {}),
                  keyboardType: const TextInputType.numberWithOptions(
                    decimal: true,
                  ),
                  style: const TextStyle(fontFamily: 'monospace'),
                  decoration: const InputDecoration(
                    labelText: 'Width (m)',
                    border: OutlineInputBorder(),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: TextField(
                  controller: _heightController,
                  onChanged: (_) => setState(() {}),
                  keyboardType: const TextInputType.numberWithOptions(
                    decimal: true,
                  ),
                  style: const TextStyle(fontFamily: 'monospace'),
                  decoration: const InputDecoration(
                    labelText: 'Height (m)',
                    border: OutlineInputBorder(),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(
                child: TextField(
                  controller: _maxFrequencyController,
                  onChanged: (_) => setState(() {}),
                  keyboardType: const TextInputType.numberWithOptions(
                    decimal: true,
                  ),
                  style: const TextStyle(fontFamily: 'monospace'),
                  decoration: const InputDecoration(
                    labelText: 'Max frequency (Hz)',
                    border: OutlineInputBorder(),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: TextField(
                  controller: _speedController,
                  onChanged: (_) => setState(() {}),
                  keyboardType: const TextInputType.numberWithOptions(
                    decimal: true,
                  ),
                  style: const TextStyle(fontFamily: 'monospace'),
                  decoration: const InputDecoration(
                    labelText: 'Speed of sound (m/s)',
                    border: OutlineInputBorder(),
                  ),
                ),
              ),
            ],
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
                          'Room modes',
                          style: theme.textTheme.titleSmall?.copyWith(
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                      CopyButton(text: report),
                    ],
                  ),
                  const SizedBox(height: 8),
                  if (list != null) ...[
                    _detailRow(theme, 'Total modes', '${list.length} modes'),
                    _detailRow(theme, 'Axial', '$axial axial'),
                    _detailRow(theme, 'Tangential', '$tangential tangential'),
                    _detailRow(theme, 'Oblique', '$oblique oblique'),
                    const SizedBox(height: 8),
                    ThemedCodeEditor(
                      initialValue: report,
                      onChanged: (_) {},
                      readOnly: true,
                      minLines: 8,
                      maxLines: 16,
                      hint: 'Room modes will appear here',
                    ),
                  ] else
                    Text(
                      'Enter room dimensions to calculate modes.',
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
          Expanded(
            child: Text(
              label,
              style: theme.textTheme.bodySmall?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
          ),
          Text(
            value,
            style: theme.textTheme.bodyMedium?.copyWith(
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}
