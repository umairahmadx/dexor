import 'package:flutter/material.dart';

import '../../../core/widgets/shared_widgets.dart';

class PaperSize {
  const PaperSize(this.id, this.name, this.widthMm, this.heightMm);

  final String id;
  final String name;
  final double widthMm;
  final double heightMm;

  String get label =>
      '$name (${formatPaperValue(widthMm, decimals: 0)} × '
      '${formatPaperValue(heightMm, decimals: 0)} mm)';
}

class PaperDimensions {
  const PaperDimensions(this.width, this.height);

  final double width;
  final double height;
}

const paperSizeCatalog = <PaperSize>[
  PaperSize('a0', 'A0', 841, 1189),
  PaperSize('a1', 'A1', 594, 841),
  PaperSize('a2', 'A2', 420, 594),
  PaperSize('a3', 'A3', 297, 420),
  PaperSize('a4', 'A4', 210, 297),
  PaperSize('a5', 'A5', 148, 210),
  PaperSize('a6', 'A6', 105, 148),
  PaperSize('a7', 'A7', 74, 105),
  PaperSize('a8', 'A8', 52, 74),
  PaperSize('a9', 'A9', 37, 52),
  PaperSize('a10', 'A10', 26, 37),
  PaperSize('b0', 'B0', 1000, 1414),
  PaperSize('b1', 'B1', 707, 1000),
  PaperSize('b2', 'B2', 500, 707),
  PaperSize('b3', 'B3', 353, 500),
  PaperSize('b4', 'B4', 250, 353),
  PaperSize('b5', 'B5', 176, 250),
  PaperSize('b6', 'B6', 125, 176),
  PaperSize('b7', 'B7', 88, 125),
  PaperSize('b8', 'B8', 62, 88),
  PaperSize('b9', 'B9', 44, 62),
  PaperSize('b10', 'B10', 31, 44),
  PaperSize('c0', 'C0', 917, 1297),
  PaperSize('c1', 'C1', 648, 917),
  PaperSize('c2', 'C2', 458, 648),
  PaperSize('c3', 'C3', 324, 458),
  PaperSize('c4', 'C4', 229, 324),
  PaperSize('c5', 'C5', 162, 229),
  PaperSize('c6', 'C6', 114, 162),
  PaperSize('c7', 'C7', 81, 114),
  PaperSize('c8', 'C8', 57, 81),
  PaperSize('c9', 'C9', 40, 57),
  PaperSize('c10', 'C10', 28, 40),
  PaperSize('letter', 'US Letter', 215.9, 279.4),
  PaperSize('legal', 'US Legal', 215.9, 355.6),
  PaperSize('tabloid', 'US Tabloid', 279.4, 431.8),
  PaperSize('ledger', 'US Ledger', 431.8, 279.4),
  PaperSize('executive', 'US Executive', 184.15, 266.7),
  PaperSize('half-letter', 'US Half Letter', 139.7, 215.9),
  PaperSize('index-card', 'Index Card', 76.2, 127),
];

const paperSizeUnitNames = <String, String>{
  'mm': 'Millimeters',
  'cm': 'Centimeters',
  'in': 'Inches',
  'pt': 'Points',
  'px': 'Pixels',
};

PaperSize paperSizeById(String id) {
  for (final size in paperSizeCatalog) {
    if (size.id == id) return size;
  }
  throw ArgumentError('Unknown paper size "$id".');
}

void _validateDpi(double dpi) {
  if (!dpi.isFinite || dpi < 1 || dpi > 2400) {
    throw ArgumentError('DPI must be between 1 and 2400.');
  }
}

void _validatePaperUnit(String unitId) {
  if (!paperSizeUnitNames.containsKey(unitId)) {
    throw ArgumentError('Unknown paper unit "$unitId".');
  }
}

double paperLengthToMm(double value, String unitId, {double dpi = 300}) {
  if (!value.isFinite) {
    throw ArgumentError('Length must be a finite number.');
  }
  _validatePaperUnit(unitId);
  switch (unitId) {
    case 'mm':
      return value;
    case 'cm':
      return value * 10;
    case 'in':
      return value * 25.4;
    case 'pt':
      return value * 25.4 / 72;
    default:
      _validateDpi(dpi);
      return value * 25.4 / dpi;
  }
}

double paperMmToUnit(double mm, String unitId, {double dpi = 300}) {
  _validatePaperUnit(unitId);
  switch (unitId) {
    case 'mm':
      return mm;
    case 'cm':
      return mm / 10;
    case 'in':
      return mm / 25.4;
    case 'pt':
      return mm * 72 / 25.4;
    default:
      _validateDpi(dpi);
      return mm * dpi / 25.4;
  }
}

/// Converts a paper-related length between millimeters, centimeters, inches,
/// points, and DPI-dependent pixels.
double convertPaperLength({
  required double value,
  required String fromUnitId,
  required String toUnitId,
  double dpi = 300,
}) {
  final mm = paperLengthToMm(value, fromUnitId, dpi: dpi);
  return paperMmToUnit(mm, toUnitId, dpi: dpi);
}

PaperDimensions paperDimensionsMm(
  String sizeId, {
  String orientation = 'portrait',
}) {
  final size = paperSizeById(sizeId);
  if (orientation != 'portrait' && orientation != 'landscape') {
    throw ArgumentError("Orientation must be 'portrait' or 'landscape'.");
  }
  if (orientation == 'landscape') {
    return PaperDimensions(size.heightMm, size.widthMm);
  }
  return PaperDimensions(size.widthMm, size.heightMm);
}

PaperDimensions paperDimensionsInUnit(
  String sizeId, {
  String orientation = 'portrait',
  String unitId = 'mm',
  double dpi = 300,
}) {
  final mm = paperDimensionsMm(sizeId, orientation: orientation);
  return PaperDimensions(
    paperMmToUnit(mm.width, unitId, dpi: dpi),
    paperMmToUnit(mm.height, unitId, dpi: dpi),
  );
}

double paperAreaMm2(String sizeId) {
  final size = paperSizeById(sizeId);
  return size.widthMm * size.heightMm;
}

String formatPaperValue(double value, {int decimals = 2}) {
  if (!value.isFinite) return '';
  var text = value.toStringAsFixed(decimals);
  if (decimals > 0) {
    while (text.contains('.') && text.endsWith('0')) {
      text = text.substring(0, text.length - 1);
    }
    if (text.endsWith('.')) text = text.substring(0, text.length - 1);
  }
  return text == '-0' ? '0' : text;
}

class PaperSizeScreen extends StatefulWidget {
  const PaperSizeScreen({super.key});

  @override
  State<PaperSizeScreen> createState() => _PaperSizeScreenState();
}

class _PaperSizeScreenState extends State<PaperSizeScreen> {
  final _dpiController = TextEditingController(text: '300');
  String _sizeId = 'a4';
  String _orientation = 'portrait';

  @override
  void dispose() {
    _dpiController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final size = paperSizeById(_sizeId);
    final dpi = double.tryParse(_dpiController.text.trim());
    final dpiValid = dpi != null && dpi.isFinite && dpi >= 1 && dpi <= 2400;
    final effectiveDpi = dpiValid ? dpi : null;
    final mm = paperDimensionsMm(_sizeId, orientation: _orientation);
    final cm = paperDimensionsInUnit(
      _sizeId,
      orientation: _orientation,
      unitId: 'cm',
    );
    final inches = paperDimensionsInUnit(
      _sizeId,
      orientation: _orientation,
      unitId: 'in',
    );
    final points = paperDimensionsInUnit(
      _sizeId,
      orientation: _orientation,
      unitId: 'pt',
    );
    final pixels = effectiveDpi != null
        ? paperDimensionsInUnit(
            _sizeId,
            orientation: _orientation,
            unitId: 'px',
            dpi: effectiveDpi,
          )
        : null;
    final areaCm2 = paperAreaMm2(_sizeId) / 100;
    final copyText = [
      '${size.name} (${_orientation == 'landscape' ? 'landscape' : 'portrait'})',
      'Millimeters: ${formatPaperValue(mm.width)} × ${formatPaperValue(mm.height)} mm',
      'Centimeters: ${formatPaperValue(cm.width)} × ${formatPaperValue(cm.height)} cm',
      'Inches: ${formatPaperValue(inches.width)} × ${formatPaperValue(inches.height)} in',
      'Points: ${formatPaperValue(points.width)} × ${formatPaperValue(points.height)} pt',
      if (pixels != null && effectiveDpi != null)
        'Pixels @ ${formatPaperValue(effectiveDpi, decimals: 0)} DPI: '
            '${pixels.width.round()} × ${pixels.height.round()} px',
      'Area: ${formatPaperValue(areaCm2)} cm²',
    ].join('\n');
    return Scaffold(
      appBar: AppBar(title: const Text('Paper Size Converter')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text(
            'Look up ISO A/B/C and common US paper sizes with dimensions in '
            'millimeters, centimeters, inches, points, and pixels at any DPI.',
            style: theme.textTheme.bodyMedium,
          ),
          const SizedBox(height: 16),
          DropdownButtonFormField<String>(
            isExpanded: true,
            initialValue: _sizeId,
            decoration: const InputDecoration(
              labelText: 'Paper size',
              border: OutlineInputBorder(),
            ),
            items: paperSizeCatalog
                .map(
                  (size) => DropdownMenuItem(
                    value: size.id,
                    child: Text(size.label, overflow: TextOverflow.ellipsis),
                  ),
                )
                .toList(),
            onChanged: (value) => setState(() => _sizeId = value ?? 'a4'),
          ),
          const SizedBox(height: 12),
          DropdownButtonFormField<String>(
            isExpanded: true,
            initialValue: _orientation,
            decoration: const InputDecoration(
              labelText: 'Orientation',
              border: OutlineInputBorder(),
            ),
            items: const [
              DropdownMenuItem(value: 'portrait', child: Text('Portrait')),
              DropdownMenuItem(value: 'landscape', child: Text('Landscape')),
            ],
            onChanged: (value) =>
                setState(() => _orientation = value ?? 'portrait'),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _dpiController,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            onChanged: (_) => setState(() {}),
            decoration: InputDecoration(
              labelText: 'DPI',
              helperText: 'Pixels per inch for pixel dimensions (1–2400).',
              errorText: dpiValid ? null : 'Enter a DPI between 1 and 2400.',
              border: const OutlineInputBorder(),
            ),
          ),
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
                          'Paper dimensions',
                          style: theme.textTheme.titleSmall?.copyWith(
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                      CopyButton(text: copyText, label: 'Dimensions'),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Text(
                    '${size.name} · '
                    '${_orientation == 'landscape' ? 'Landscape' : 'Portrait'}',
                    style: theme.textTheme.bodySmall,
                  ),
                  const SizedBox(height: 8),
                  _DimensionRow(
                    label: 'Millimeters',
                    value:
                        '${formatPaperValue(mm.width)} × '
                        '${formatPaperValue(mm.height)} mm',
                  ),
                  _DimensionRow(
                    label: 'Centimeters',
                    value:
                        '${formatPaperValue(cm.width)} × '
                        '${formatPaperValue(cm.height)} cm',
                  ),
                  _DimensionRow(
                    label: 'Inches',
                    value:
                        '${formatPaperValue(inches.width)} × '
                        '${formatPaperValue(inches.height)} in',
                  ),
                  _DimensionRow(
                    label: 'Points',
                    value:
                        '${formatPaperValue(points.width)} × '
                        '${formatPaperValue(points.height)} pt',
                  ),
                  if (pixels != null && effectiveDpi != null)
                    _DimensionRow(
                      label:
                          'Pixels @ ${formatPaperValue(effectiveDpi, decimals: 0)} DPI',
                      value:
                          '${pixels.width.round()} × '
                          '${pixels.height.round()} px',
                    ),
                  _DimensionRow(
                    label: 'Area',
                    value: '${formatPaperValue(areaCm2)} cm²',
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),
          ToolStatusBar(
            info: [
              size.name,
              _orientation,
              effectiveDpi != null
                  ? '${formatPaperValue(effectiveDpi, decimals: 0)} DPI'
                  : 'Check DPI',
            ],
          ),
        ],
      ),
    );
  }
}

class _DimensionRow extends StatelessWidget {
  const _DimensionRow({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        children: [
          Expanded(child: Text(label, style: theme.textTheme.bodyMedium)),
          Text(value, style: theme.textTheme.bodyMedium),
        ],
      ),
    );
  }
}
