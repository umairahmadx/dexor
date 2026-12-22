import 'package:flutter/material.dart';

import '../../../core/widgets/shared_widgets.dart';

const textAlignmentModes = <String>['left', 'right', 'center'];

const textAlignmentLabels = <String, String>{
  'left': 'Left',
  'right': 'Right',
  'center': 'Center',
};

String _repeatFill(String fill, int count) =>
    List<String>.filled(count, fill).join();

/// Pads each line to [width] using [alignment] and a single-character [fill].
String alignText(
  String input, {
  String alignment = 'left',
  int width = 0,
  String fill = ' ',
}) {
  if (!textAlignmentModes.contains(alignment)) {
    throw ArgumentError('Alignment must be left, right, or center.');
  }
  if (width < 0 || width > 500) {
    throw ArgumentError('Width must be between 0 and 500 characters.');
  }
  if (fill.runes.length != 1) {
    throw ArgumentError('Fill must be a single character.');
  }
  if (input.isEmpty) return '';
  final normalized = input.replaceAll('\r\n', '\n').replaceAll('\r', '\n');
  final lines = normalized.split('\n');
  var longest = 0;
  for (final line in lines) {
    if (line.length > longest) longest = line.length;
  }
  final targetWidth = width == 0 ? longest : width;
  if (targetWidth < longest) {
    throw ArgumentError(
      'Width must be at least $longest to fit the longest line.',
    );
  }
  final output = <String>[];
  for (final line in lines) {
    final padding = targetWidth - line.length;
    switch (alignment) {
      case 'right':
        output.add('${_repeatFill(fill, padding)}$line');
      case 'center':
        final leftPadding = padding ~/ 2;
        final rightPadding = padding - leftPadding;
        output.add(
          '${_repeatFill(fill, leftPadding)}$line'
          '${_repeatFill(fill, rightPadding)}',
        );
      default:
        output.add('$line${_repeatFill(fill, padding)}');
    }
  }
  return output.join('\n');
}

class TextAlignScreen extends StatefulWidget {
  const TextAlignScreen({super.key});

  @override
  State<TextAlignScreen> createState() => _TextAlignScreenState();
}

class _TextAlignScreenState extends State<TextAlignScreen> {
  final _inputController = TextEditingController(
    text: 'Dexor\nOffline tools\n100% local',
  );
  final _widthController = TextEditingController(text: '0');
  final _fillController = TextEditingController(text: ' ');
  String _alignment = 'left';

  @override
  void dispose() {
    _inputController.dispose();
    _widthController.dispose();
    _fillController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final width = int.tryParse(_widthController.text.trim());
    var output = '';
    var error = '';
    if (width == null) {
      error = 'Enter a whole-number width (0 uses the longest line).';
    } else {
      try {
        output = alignText(
          _inputController.text,
          alignment: _alignment,
          width: width,
          fill: _fillController.text,
        );
      } on ArgumentError catch (exception) {
        error = '${exception.message}';
      }
    }
    final lineCount = output.isEmpty ? 0 : output.split('\n').length;
    return Scaffold(
      appBar: AppBar(title: const Text('Text Aligner')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text(
            'Pad lines of text to a fixed width with left, right, or center '
            'alignment for ASCII tables, comments, and text art.',
            style: theme.textTheme.bodyMedium,
          ),
          const SizedBox(height: 16),
          TextField(
            controller: _inputController,
            minLines: 5,
            maxLines: 10,
            onChanged: (_) => setState(() {}),
            style: const TextStyle(fontFamily: 'monospace'),
            decoration: const InputDecoration(
              labelText: 'Text input',
              hintText: 'Paste or type lines to align…',
              alignLabelWithHint: true,
              border: OutlineInputBorder(),
            ),
          ),
          const SizedBox(height: 12),
          DropdownButtonFormField<String>(
            isExpanded: true,
            initialValue: _alignment,
            decoration: const InputDecoration(
              labelText: 'Alignment',
              border: OutlineInputBorder(),
            ),
            items: textAlignmentModes
                .map(
                  (mode) => DropdownMenuItem(
                    value: mode,
                    child: Text(textAlignmentLabels[mode]!),
                  ),
                )
                .toList(),
            onChanged: (value) => setState(() => _alignment = value ?? 'left'),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _widthController,
            keyboardType: TextInputType.number,
            onChanged: (_) => setState(() {}),
            decoration: const InputDecoration(
              labelText: 'Width',
              helperText: '0 uses the longest line; otherwise 1–500.',
              border: OutlineInputBorder(),
            ),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _fillController,
            onChanged: (_) => setState(() {}),
            decoration: const InputDecoration(
              labelText: 'Fill character',
              helperText: 'Single character used for padding.',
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
                          'Aligned text',
                          style: theme.textTheme.titleSmall?.copyWith(
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                      CopyButton(text: output),
                    ],
                  ),
                  const SizedBox(height: 8),
                  ThemedCodeEditor(
                    initialValue: output,
                    onChanged: (_) {},
                    readOnly: true,
                    minLines: 5,
                    maxLines: 12,
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),
          ToolStatusBar(
            info: [
              error.isNotEmpty
                  ? 'Check width or fill'
                  : textAlignmentLabels[_alignment]!,
              '$lineCount line(s)',
            ],
          ),
        ],
      ),
    );
  }
}
