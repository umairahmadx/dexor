import 'package:flutter/material.dart';

import '../../../core/widgets/shared_widgets.dart';

class GridOptions {
  const GridOptions({
    this.columns = 3,
    this.justifyItems = 'stretch',
    this.alignItems = 'stretch',
    this.autoFlow = 'row',
    this.gap = 16,
  });

  final int columns;
  final String justifyItems;
  final String alignItems;
  final String autoFlow;
  final double gap;
}

const gridJustifyValues = <String>['stretch', 'start', 'center', 'end'];
const gridAlignValues = <String>['stretch', 'start', 'center', 'end'];
const gridAutoFlowValues = <String>[
  'row',
  'column',
  'row dense',
  'column dense',
];

String _formatGridPx(double value) {
  var text = value.toStringAsFixed(2);
  while (text.contains('.') && text.endsWith('0')) {
    text = text.substring(0, text.length - 1);
  }
  if (text.endsWith('.')) text = text.substring(0, text.length - 1);
  if (text == '-0') text = '0';
  return '${text}px';
}

/// Builds a reusable CSS grid container rule from layout options.
String buildGridCss(GridOptions options) {
  if (options.columns < 1 || options.columns > 12) {
    throw ArgumentError('Columns must be between 1 and 12.');
  }
  if (!gridJustifyValues.contains(options.justifyItems)) {
    throw ArgumentError(
      'Invalid justify-items value "${options.justifyItems}".',
    );
  }
  if (!gridAlignValues.contains(options.alignItems)) {
    throw ArgumentError('Invalid align-items value "${options.alignItems}".');
  }
  if (!gridAutoFlowValues.contains(options.autoFlow)) {
    throw ArgumentError('Invalid grid-auto-flow value "${options.autoFlow}".');
  }
  if (!options.gap.isFinite || options.gap < 0 || options.gap > 512) {
    throw ArgumentError('Gap must be between 0 and 512 pixels.');
  }
  return [
    '.grid-container {',
    '  display: grid;',
    '  grid-template-columns: repeat(${options.columns}, 1fr);',
    '  justify-items: ${options.justifyItems};',
    '  align-items: ${options.alignItems};',
    '  grid-auto-flow: ${options.autoFlow};',
    '  gap: ${_formatGridPx(options.gap)};',
    '}',
  ].join('\n');
}

class CssGridScreen extends StatefulWidget {
  const CssGridScreen({super.key});

  @override
  State<CssGridScreen> createState() => _CssGridScreenState();
}

class _CssGridScreenState extends State<CssGridScreen> {
  int _columns = 3;
  String _justifyItems = 'stretch';
  String _alignItems = 'stretch';
  String _autoFlow = 'row';
  double _gap = 16;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    var css = '';
    var error = '';
    try {
      css = buildGridCss(
        GridOptions(
          columns: _columns,
          justifyItems: _justifyItems,
          alignItems: _alignItems,
          autoFlow: _autoFlow,
          gap: _gap,
        ),
      );
    } on ArgumentError catch (exception) {
      error = '${exception.message}';
    }
    return Scaffold(
      appBar: AppBar(title: const Text('CSS Grid Generator')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text(
            'Generate copy-ready CSS grid container rules with column count, '
            'item alignment, auto-flow, and gap controls.',
            style: theme.textTheme.bodyMedium,
          ),
          const SizedBox(height: 16),
          DropdownButtonFormField<int>(
            isExpanded: true,
            initialValue: _columns,
            decoration: const InputDecoration(
              labelText: 'Columns',
              helperText: 'Equal 1fr tracks from 1 to 12.',
              border: OutlineInputBorder(),
            ),
            items: [
              for (var columns = 1; columns <= 12; columns++)
                DropdownMenuItem(
                  value: columns,
                  child: Text('$columns column${columns == 1 ? '' : 's'}'),
                ),
            ],
            onChanged: (value) => setState(() => _columns = value ?? 3),
          ),
          const SizedBox(height: 12),
          DropdownButtonFormField<String>(
            isExpanded: true,
            initialValue: _justifyItems,
            decoration: const InputDecoration(
              labelText: 'Justify items',
              border: OutlineInputBorder(),
            ),
            items: gridJustifyValues
                .map(
                  (value) => DropdownMenuItem(value: value, child: Text(value)),
                )
                .toList(),
            onChanged: (value) =>
                setState(() => _justifyItems = value ?? 'stretch'),
          ),
          const SizedBox(height: 12),
          DropdownButtonFormField<String>(
            isExpanded: true,
            initialValue: _alignItems,
            decoration: const InputDecoration(
              labelText: 'Align items',
              border: OutlineInputBorder(),
            ),
            items: gridAlignValues
                .map(
                  (value) => DropdownMenuItem(value: value, child: Text(value)),
                )
                .toList(),
            onChanged: (value) =>
                setState(() => _alignItems = value ?? 'stretch'),
          ),
          const SizedBox(height: 12),
          DropdownButtonFormField<String>(
            isExpanded: true,
            initialValue: _autoFlow,
            decoration: const InputDecoration(
              labelText: 'Auto flow',
              border: OutlineInputBorder(),
            ),
            items: gridAutoFlowValues
                .map(
                  (value) => DropdownMenuItem(value: value, child: Text(value)),
                )
                .toList(),
            onChanged: (value) => setState(() => _autoFlow = value ?? 'row'),
          ),
          const SizedBox(height: 12),
          Text('Gap: ${_gap.round()} px', style: theme.textTheme.labelLarge),
          Slider(
            value: _gap,
            min: 0,
            max: 64,
            divisions: 64,
            label: '${_gap.round()} px',
            onChanged: (value) => setState(() => _gap = value),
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
                          'Grid CSS',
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
                    maxLines: 14,
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),
          ToolStatusBar(
            info: [
              '$_columns column${_columns == 1 ? '' : 's'}',
              'gap ${_gap.round()} px',
              _autoFlow,
            ],
          ),
        ],
      ),
    );
  }
}
