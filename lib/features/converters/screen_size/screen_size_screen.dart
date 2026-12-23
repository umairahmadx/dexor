import 'dart:math' as math;

import 'package:flutter/material.dart';

class ScreenDimensions {
  const ScreenDimensions({
    required this.diagonalInches,
    required this.aspectWidth,
    required this.aspectHeight,
    required this.resolutionWidth,
    required this.resolutionHeight,
    required this.widthInches,
    required this.heightInches,
    required this.widthCm,
    required this.heightCm,
    required this.areaSquareInches,
    required this.areaSquareCm,
    required this.pixelsPerInch,
    required this.dotPitchMm,
    required this.megapixels,
  });

  final double diagonalInches;
  final int aspectWidth;
  final int aspectHeight;
  final int resolutionWidth;
  final int resolutionHeight;
  final double widthInches;
  final double heightInches;
  final double widthCm;
  final double heightCm;
  final double areaSquareInches;
  final double areaSquareCm;
  final double pixelsPerInch;
  final double dotPitchMm;
  final double megapixels;

  double get aspectRatioDecimal => aspectWidth / aspectHeight;
  int get totalPixels => resolutionWidth * resolutionHeight;
}

/// Computes physical screen dimensions, area, pixel density, and dot pitch.
ScreenDimensions calculateScreenDimensions({
  required double diagonalInches,
  required int aspectWidth,
  required int aspectHeight,
  required int resolutionWidth,
  required int resolutionHeight,
}) {
  if (!diagonalInches.isFinite || diagonalInches < 1 || diagonalInches > 200) {
    throw ArgumentError(
      'Diagonal must be a finite value between 1 and 200 inches.',
    );
  }
  if (aspectWidth < 1 || aspectWidth > 1000) {
    throw ArgumentError('Aspect width must be between 1 and 1000.');
  }
  if (aspectHeight < 1 || aspectHeight > 1000) {
    throw ArgumentError('Aspect height must be between 1 and 1000.');
  }
  if (resolutionWidth < 16 || resolutionWidth > 32768) {
    throw ArgumentError('Resolution width must be between 16 and 32768.');
  }
  if (resolutionHeight < 16 || resolutionHeight > 32768) {
    throw ArgumentError('Resolution height must be between 16 and 32768.');
  }
  final ratioHypotenuse = math.sqrt(
    aspectWidth * aspectWidth + aspectHeight * aspectHeight,
  );
  final widthInches = diagonalInches * aspectWidth / ratioHypotenuse;
  final heightInches = diagonalInches * aspectHeight / ratioHypotenuse;
  final pixelDiagonal = math.sqrt(
    resolutionWidth * resolutionWidth + resolutionHeight * resolutionHeight,
  );
  final ppi = pixelDiagonal / diagonalInches;
  return ScreenDimensions(
    diagonalInches: diagonalInches,
    aspectWidth: aspectWidth,
    aspectHeight: aspectHeight,
    resolutionWidth: resolutionWidth,
    resolutionHeight: resolutionHeight,
    widthInches: widthInches,
    heightInches: heightInches,
    widthCm: widthInches * 2.54,
    heightCm: heightInches * 2.54,
    areaSquareInches: widthInches * heightInches,
    areaSquareCm: widthInches * 2.54 * heightInches * 2.54,
    pixelsPerInch: ppi,
    dotPitchMm: 25.4 / ppi,
    megapixels: resolutionWidth * resolutionHeight / 1000000,
  );
}

String _fmt(double value, {int decimals = 2}) =>
    value.toStringAsFixed(decimals);

class ScreenSizeCalculatorScreen extends StatefulWidget {
  const ScreenSizeCalculatorScreen({super.key});

  @override
  State<ScreenSizeCalculatorScreen> createState() =>
      _ScreenSizeCalculatorScreenState();
}

class _ScreenSizeCalculatorScreenState
    extends State<ScreenSizeCalculatorScreen> {
  final _diagonalController = TextEditingController(text: '27');
  final _aspectWidthController = TextEditingController(text: '16');
  final _aspectHeightController = TextEditingController(text: '9');
  final _resolutionWidthController = TextEditingController(text: '2560');
  final _resolutionHeightController = TextEditingController(text: '1440');

  @override
  void dispose() {
    _diagonalController.dispose();
    _aspectWidthController.dispose();
    _aspectHeightController.dispose();
    _resolutionWidthController.dispose();
    _resolutionHeightController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    ScreenDimensions? dimensions;
    var error = '';
    final diagonal = double.tryParse(
      _diagonalController.text.trim().replaceAll(',', ''),
    );
    final aspectWidth = int.tryParse(_aspectWidthController.text.trim());
    final aspectHeight = int.tryParse(_aspectHeightController.text.trim());
    final resolutionWidth = int.tryParse(
      _resolutionWidthController.text.trim(),
    );
    final resolutionHeight = int.tryParse(
      _resolutionHeightController.text.trim(),
    );
    if (diagonal == null ||
        aspectWidth == null ||
        aspectHeight == null ||
        resolutionWidth == null ||
        resolutionHeight == null) {
      error = 'Enter numeric values for all fields.';
    } else {
      try {
        dimensions = calculateScreenDimensions(
          diagonalInches: diagonal,
          aspectWidth: aspectWidth,
          aspectHeight: aspectHeight,
          resolutionWidth: resolutionWidth,
          resolutionHeight: resolutionHeight,
        );
      } on ArgumentError catch (caught) {
        error = '${caught.message}';
      }
    }
    return Scaffold(
      appBar: AppBar(title: const Text('Screen Size Calculator')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text(
            'Calculate physical screen width, height, area, pixel density, dot '
            'pitch, and megapixels from diagonal, aspect ratio, and resolution.',
            style: theme.textTheme.bodyMedium,
          ),
          const SizedBox(height: 16),
          TextField(
            controller: _diagonalController,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            onChanged: (_) => setState(() {}),
            decoration: const InputDecoration(
              labelText: 'Diagonal (inches)',
              border: OutlineInputBorder(),
            ),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: TextField(
                  controller: _aspectWidthController,
                  keyboardType: TextInputType.number,
                  onChanged: (_) => setState(() {}),
                  decoration: const InputDecoration(
                    labelText: 'Aspect width',
                    border: OutlineInputBorder(),
                    isDense: true,
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: TextField(
                  controller: _aspectHeightController,
                  keyboardType: TextInputType.number,
                  onChanged: (_) => setState(() {}),
                  decoration: const InputDecoration(
                    labelText: 'Aspect height',
                    border: OutlineInputBorder(),
                    isDense: true,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: TextField(
                  controller: _resolutionWidthController,
                  keyboardType: TextInputType.number,
                  onChanged: (_) => setState(() {}),
                  decoration: const InputDecoration(
                    labelText: 'Resolution width',
                    border: OutlineInputBorder(),
                    isDense: true,
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: TextField(
                  controller: _resolutionHeightController,
                  keyboardType: TextInputType.number,
                  onChanged: (_) => setState(() {}),
                  decoration: const InputDecoration(
                    labelText: 'Resolution height',
                    border: OutlineInputBorder(),
                    isDense: true,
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
                  Text(
                    'Screen dimensions',
                    style: theme.textTheme.titleSmall?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 8),
                  if (dimensions != null) ...[
                    Text(
                      '${_fmt(dimensions.widthInches)}" × '
                      '${_fmt(dimensions.heightInches)}" '
                      '(${_fmt(dimensions.widthCm, decimals: 1)} × '
                      '${_fmt(dimensions.heightCm, decimals: 1)} cm)',
                      style: theme.textTheme.titleMedium,
                    ),
                    const SizedBox(height: 6),
                    Text(
                      'Area: ${_fmt(dimensions.areaSquareInches)} in² '
                      '(${_fmt(dimensions.areaSquareCm, decimals: 1)} cm²)',
                    ),
                    Text(
                      'Resolution: ${dimensions.resolutionWidth} × '
                      '${dimensions.resolutionHeight} '
                      '(${_fmt(dimensions.megapixels, decimals: 2)} MP)',
                    ),
                    Text(
                      'Aspect ratio: ${dimensions.aspectWidth}:'
                      '${dimensions.aspectHeight} '
                      '(${_fmt(dimensions.aspectRatioDecimal, decimals: 3)})',
                    ),
                    Text(
                      'Pixel density: ${_fmt(dimensions.pixelsPerInch)} PPI',
                    ),
                    Text(
                      'Dot pitch: ${_fmt(dimensions.dotPitchMm, decimals: 3)} mm',
                    ),
                  ],
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
