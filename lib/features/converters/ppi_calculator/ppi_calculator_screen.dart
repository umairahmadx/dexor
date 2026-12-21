import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../../core/widgets/shared_widgets.dart';

int _gcd(int a, int b) => b == 0 ? a : _gcd(b, a % b);

String aspectRatioLabel(int widthPx, int heightPx) {
  if (widthPx <= 0 || heightPx <= 0) {
    throw ArgumentError('Dimensions must be greater than zero.');
  }
  final divisor = _gcd(widthPx, heightPx);
  return '${widthPx ~/ divisor}:${heightPx ~/ divisor}';
}

class PpiInfo {
  const PpiInfo({
    required this.widthPx,
    required this.heightPx,
    required this.diagonalInches,
    required this.ppi,
    required this.widthInches,
    required this.heightInches,
    required this.widthCm,
    required this.heightCm,
    required this.megapixels,
  });

  final int widthPx;
  final int heightPx;
  final double diagonalInches;
  final double ppi;
  final double widthInches;
  final double heightInches;
  final double widthCm;
  final double heightCm;
  final double megapixels;

  String get aspectRatio => aspectRatioLabel(widthPx, heightPx);
}

class PrintSizeInfo {
  const PrintSizeInfo({
    required this.widthPx,
    required this.heightPx,
    required this.ppi,
    required this.widthInches,
    required this.heightInches,
    required this.widthCm,
    required this.heightCm,
    required this.megapixels,
  });

  final int widthPx;
  final int heightPx;
  final double ppi;
  final double widthInches;
  final double heightInches;
  final double widthCm;
  final double heightCm;
  final double megapixels;

  String get aspectRatio => aspectRatioLabel(widthPx, heightPx);
}

/// Computes screen pixel density, physical size, and megapixels.
PpiInfo calculatePpi({
  required int widthPx,
  required int heightPx,
  required double diagonalInches,
}) {
  if (widthPx <= 0 || heightPx <= 0) {
    throw ArgumentError('Width and height must be greater than zero.');
  }
  if (!diagonalInches.isFinite || diagonalInches <= 0) {
    throw ArgumentError('Diagonal size must be greater than zero.');
  }
  final diagonalPixels = math.sqrt(widthPx * widthPx + heightPx * heightPx);
  final ppi = diagonalPixels / diagonalInches;
  final widthInches = widthPx / ppi;
  final heightInches = heightPx / ppi;
  return PpiInfo(
    widthPx: widthPx,
    heightPx: heightPx,
    diagonalInches: diagonalInches,
    ppi: ppi,
    widthInches: widthInches,
    heightInches: heightInches,
    widthCm: widthInches * 2.54,
    heightCm: heightInches * 2.54,
    megapixels: widthPx * heightPx / 1000000,
  );
}

/// Computes physical print dimensions from pixel dimensions and PPI.
PrintSizeInfo calculatePrintSize({
  required int widthPx,
  required int heightPx,
  required double ppi,
}) {
  if (widthPx <= 0 || heightPx <= 0) {
    throw ArgumentError('Width and height must be greater than zero.');
  }
  if (!ppi.isFinite || ppi <= 0) {
    throw ArgumentError('PPI must be greater than zero.');
  }
  final widthInches = widthPx / ppi;
  final heightInches = heightPx / ppi;
  return PrintSizeInfo(
    widthPx: widthPx,
    heightPx: heightPx,
    ppi: ppi,
    widthInches: widthInches,
    heightInches: heightInches,
    widthCm: widthInches * 2.54,
    heightCm: heightInches * 2.54,
    megapixels: widthPx * heightPx / 1000000,
  );
}

class PpiCalculatorScreen extends StatefulWidget {
  const PpiCalculatorScreen({super.key});

  @override
  State<PpiCalculatorScreen> createState() => _PpiCalculatorScreenState();
}

class _PpiCalculatorScreenState extends State<PpiCalculatorScreen> {
  final _widthController = TextEditingController(text: '1920');
  final _heightController = TextEditingController(text: '1080');
  final _diagonalController = TextEditingController(text: '24');
  final _ppiController = TextEditingController(text: '300');
  String _mode = 'screen';

  @override
  void dispose() {
    _widthController.dispose();
    _heightController.dispose();
    _diagonalController.dispose();
    _ppiController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final width = int.tryParse(_widthController.text.trim());
    final height = int.tryParse(_heightController.text.trim());
    PpiInfo? ppiInfo;
    PrintSizeInfo? printInfo;
    var error = '';
    if (width == null || height == null) {
      error = 'Enter valid pixel width and height.';
    } else if (_mode == 'screen') {
      final diagonal = double.tryParse(_diagonalController.text.trim());
      if (diagonal == null) {
        error = 'Enter a valid diagonal size in inches.';
      } else {
        try {
          ppiInfo = calculatePpi(
            widthPx: width,
            heightPx: height,
            diagonalInches: diagonal,
          );
        } on ArgumentError catch (exception) {
          error = '${exception.message}';
        }
      }
    } else {
      final ppi = double.tryParse(_ppiController.text.trim());
      if (ppi == null) {
        error = 'Enter a valid PPI value.';
      } else {
        try {
          printInfo = calculatePrintSize(
            widthPx: width,
            heightPx: height,
            ppi: ppi,
          );
        } on ArgumentError catch (exception) {
          error = '${exception.message}';
        }
      }
    }
    final report = ppiInfo != null
        ? [
            'Pixels: ${ppiInfo.widthPx} × ${ppiInfo.heightPx}',
            'Pixel density: ${ppiInfo.ppi.toStringAsFixed(1)} PPI',
            'Physical size: ${ppiInfo.widthInches.toStringAsFixed(2)} × '
                '${ppiInfo.heightInches.toStringAsFixed(2)} in',
            'Centimeters: ${ppiInfo.widthCm.toStringAsFixed(2)} × '
                '${ppiInfo.heightCm.toStringAsFixed(2)} cm',
            'Megapixels: ${ppiInfo.megapixels.toStringAsFixed(2)} MP',
            'Aspect ratio: ${ppiInfo.aspectRatio}',
          ].join('\n')
        : printInfo != null
        ? [
            'Pixels: ${printInfo.widthPx} × ${printInfo.heightPx}',
            'PPI: ${printInfo.ppi.toStringAsFixed(1)}',
            'Print width: ${printInfo.widthInches.toStringAsFixed(2)} in '
                '(${printInfo.widthCm.toStringAsFixed(2)} cm)',
            'Print height: ${printInfo.heightInches.toStringAsFixed(2)} in '
                '(${printInfo.heightCm.toStringAsFixed(2)} cm)',
            'Megapixels: ${printInfo.megapixels.toStringAsFixed(2)} MP',
            'Aspect ratio: ${printInfo.aspectRatio}',
          ].join('\n')
        : '';
    return Scaffold(
      appBar: AppBar(
        title: const Text('PPI Calculator'),
        actions: [
          if (report.isNotEmpty) CopyButton(text: report, label: 'Result'),
        ],
      ),
      body: Column(
        children: [
          Expanded(
            child: ListView(
              padding: const EdgeInsets.all(16),
              children: [
                Text(
                  'Calculate screen pixel density from resolution and diagonal '
                  'size, or calculate physical print dimensions from pixels '
                  'and PPI.',
                  style: theme.textTheme.bodyMedium,
                ),
                const SizedBox(height: 16),
                DropdownButtonFormField<String>(
                  initialValue: _mode,
                  isExpanded: true,
                  decoration: const InputDecoration(
                    labelText: 'Mode',
                    border: OutlineInputBorder(),
                  ),
                  items: const [
                    DropdownMenuItem(
                      value: 'screen',
                      child: Text('Screen PPI (resolution + diagonal)'),
                    ),
                    DropdownMenuItem(
                      value: 'print',
                      child: Text('Print size (resolution + PPI)'),
                    ),
                  ],
                  onChanged: (value) =>
                      setState(() => _mode = value ?? 'screen'),
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: _widthController,
                        keyboardType: TextInputType.number,
                        onChanged: (_) => setState(() {}),
                        decoration: const InputDecoration(
                          labelText: 'Width (pixels)',
                          border: OutlineInputBorder(),
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: TextField(
                        controller: _heightController,
                        keyboardType: TextInputType.number,
                        onChanged: (_) => setState(() {}),
                        decoration: const InputDecoration(
                          labelText: 'Height (pixels)',
                          border: OutlineInputBorder(),
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                if (_mode == 'screen')
                  TextField(
                    controller: _diagonalController,
                    keyboardType: const TextInputType.numberWithOptions(
                      decimal: true,
                    ),
                    onChanged: (_) => setState(() {}),
                    decoration: const InputDecoration(
                      labelText: 'Diagonal (inches)',
                      border: OutlineInputBorder(),
                    ),
                  )
                else
                  TextField(
                    controller: _ppiController,
                    keyboardType: const TextInputType.numberWithOptions(
                      decimal: true,
                    ),
                    onChanged: (_) => setState(() {}),
                    decoration: const InputDecoration(
                      labelText: 'PPI',
                      border: OutlineInputBorder(),
                    ),
                  ),
                if (error.isNotEmpty) ...[
                  const SizedBox(height: 12),
                  Text(
                    error,
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: Colors.red,
                    ),
                  ),
                ],
                if (ppiInfo != null) ...[
                  const SizedBox(height: 16),
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(12),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Text(
                            'Screen information',
                            style: theme.textTheme.titleSmall?.copyWith(
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          const SizedBox(height: 8),
                          _PpiRow(
                            label: 'Pixel density',
                            value: '${ppiInfo.ppi.toStringAsFixed(1)} PPI',
                          ),
                          _PpiRow(
                            label: 'Physical size',
                            value:
                                '${ppiInfo.widthInches.toStringAsFixed(2)} × '
                                '${ppiInfo.heightInches.toStringAsFixed(2)} in',
                          ),
                          _PpiRow(
                            label: 'Centimeters',
                            value:
                                '${ppiInfo.widthCm.toStringAsFixed(2)} × '
                                '${ppiInfo.heightCm.toStringAsFixed(2)} cm',
                          ),
                          _PpiRow(
                            label: 'Megapixels',
                            value:
                                '${ppiInfo.megapixels.toStringAsFixed(2)} MP',
                          ),
                          _PpiRow(
                            label: 'Aspect ratio',
                            value: ppiInfo.aspectRatio,
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
                if (printInfo != null) ...[
                  const SizedBox(height: 16),
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(12),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Text(
                            'Print size',
                            style: theme.textTheme.titleSmall?.copyWith(
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          const SizedBox(height: 8),
                          _PpiRow(
                            label: 'Print width',
                            value:
                                '${printInfo.widthInches.toStringAsFixed(2)} in '
                                '(${printInfo.widthCm.toStringAsFixed(2)} cm)',
                          ),
                          _PpiRow(
                            label: 'Print height',
                            value:
                                '${printInfo.heightInches.toStringAsFixed(2)} in '
                                '(${printInfo.heightCm.toStringAsFixed(2)} cm)',
                          ),
                          _PpiRow(
                            label: 'Megapixels',
                            value:
                                '${printInfo.megapixels.toStringAsFixed(2)} MP',
                          ),
                          _PpiRow(
                            label: 'Aspect ratio',
                            value: printInfo.aspectRatio,
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),
          ToolStatusBar(
            info: [
              _mode == 'screen' ? 'Screen PPI' : 'Print size',
              if (ppiInfo != null) '${ppiInfo.ppi.toStringAsFixed(1)} PPI',
              if (printInfo != null) '${printInfo.ppi.toStringAsFixed(1)} PPI',
            ],
          ),
        ],
      ),
    );
  }
}

class _PpiRow extends StatelessWidget {
  const _PpiRow({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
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
          Text(value, style: theme.textTheme.bodyMedium),
        ],
      ),
    );
  }
}
