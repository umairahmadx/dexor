import 'package:flutter/material.dart';

import '../../../core/widgets/shared_widgets.dart';

class FlexboxOptions {
  const FlexboxOptions({
    this.direction = 'row',
    this.justifyContent = 'center',
    this.alignItems = 'center',
    this.wrap = 'wrap',
    this.gap = 16,
  });

  final String direction;
  final String justifyContent;
  final String alignItems;
  final String wrap;
  final double gap;
}

const flexDirections = <String>[
  'row',
  'row-reverse',
  'column',
  'column-reverse',
];
const flexJustifyValues = <String>[
  'flex-start',
  'center',
  'flex-end',
  'space-between',
  'space-around',
  'space-evenly',
];
const flexAlignValues = <String>[
  'stretch',
  'flex-start',
  'center',
  'flex-end',
  'baseline',
];
const flexWrapValues = <String>['nowrap', 'wrap', 'wrap-reverse'];

String _formatPx(double value) {
  var text = value.toStringAsFixed(2);
  while (text.contains('.') && text.endsWith('0')) {
    text = text.substring(0, text.length - 1);
  }
  if (text.endsWith('.')) text = text.substring(0, text.length - 1);
  if (text == '-0') text = '0';
  return '${text}px';
}

/// Builds a reusable flex container CSS rule from layout options.
String buildFlexboxCss(FlexboxOptions options) {
  if (!flexDirections.contains(options.direction)) {
    throw ArgumentError('Invalid flex direction "${options.direction}".');
  }
  if (!flexJustifyValues.contains(options.justifyContent)) {
    throw ArgumentError(
      'Invalid justify-content value "${options.justifyContent}".',
    );
  }
  if (!flexAlignValues.contains(options.alignItems)) {
    throw ArgumentError('Invalid align-items value "${options.alignItems}".');
  }
  if (!flexWrapValues.contains(options.wrap)) {
    throw ArgumentError('Invalid flex-wrap value "${options.wrap}".');
  }
  if (!options.gap.isFinite || options.gap < 0 || options.gap > 512) {
    throw ArgumentError('Gap must be between 0 and 512 pixels.');
  }
  return [
    '.flex-container {',
    '  display: flex;',
    '  flex-direction: ${options.direction};',
    '  justify-content: ${options.justifyContent};',
    '  align-items: ${options.alignItems};',
    '  flex-wrap: ${options.wrap};',
    '  gap: ${_formatPx(options.gap)};',
    '}',
  ].join('\n');
}

class FlexboxScreen extends StatefulWidget {
  const FlexboxScreen({super.key});

  @override
  State<FlexboxScreen> createState() => _FlexboxScreenState();
}

class _FlexboxScreenState extends State<FlexboxScreen> {
  String _direction = 'row';
  String _justifyContent = 'center';
  String _alignItems = 'center';
  String _wrap = 'wrap';
  double _gap = 16;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    var css = '';
    var error = '';
    try {
      css = buildFlexboxCss(
        FlexboxOptions(
          direction: _direction,
          justifyContent: _justifyContent,
          alignItems: _alignItems,
          wrap: _wrap,
          gap: _gap,
        ),
      );
    } on ArgumentError catch (exception) {
      error = '${exception.message}';
    }
    return Scaffold(
      appBar: AppBar(title: const Text('CSS Flexbox Generator')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text(
            'Generate copy-ready CSS flexbox container rules with direction, '
            'alignment, wrapping, and gap controls.',
            style: theme.textTheme.bodyMedium,
          ),
          const SizedBox(height: 16),
          DropdownButtonFormField<String>(
            isExpanded: true,
            initialValue: _direction,
            decoration: const InputDecoration(
              labelText: 'Flex direction',
              border: OutlineInputBorder(),
            ),
            items: flexDirections
                .map(
                  (value) => DropdownMenuItem(value: value, child: Text(value)),
                )
                .toList(),
            onChanged: (value) => setState(() => _direction = value ?? 'row'),
          ),
          const SizedBox(height: 12),
          DropdownButtonFormField<String>(
            isExpanded: true,
            initialValue: _justifyContent,
            decoration: const InputDecoration(
              labelText: 'Justify content',
              border: OutlineInputBorder(),
            ),
            items: flexJustifyValues
                .map(
                  (value) => DropdownMenuItem(value: value, child: Text(value)),
                )
                .toList(),
            onChanged: (value) =>
                setState(() => _justifyContent = value ?? 'center'),
          ),
          const SizedBox(height: 12),
          DropdownButtonFormField<String>(
            isExpanded: true,
            initialValue: _alignItems,
            decoration: const InputDecoration(
              labelText: 'Align items',
              border: OutlineInputBorder(),
            ),
            items: flexAlignValues
                .map(
                  (value) => DropdownMenuItem(value: value, child: Text(value)),
                )
                .toList(),
            onChanged: (value) =>
                setState(() => _alignItems = value ?? 'center'),
          ),
          const SizedBox(height: 12),
          DropdownButtonFormField<String>(
            isExpanded: true,
            initialValue: _wrap,
            decoration: const InputDecoration(
              labelText: 'Flex wrap',
              border: OutlineInputBorder(),
            ),
            items: flexWrapValues
                .map(
                  (value) => DropdownMenuItem(value: value, child: Text(value)),
                )
                .toList(),
            onChanged: (value) => setState(() => _wrap = value ?? 'wrap'),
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
                          'Flexbox CSS',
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
          ToolStatusBar(info: [_direction, 'gap ${_gap.round()} px']),
        ],
      ),
    );
  }
}
