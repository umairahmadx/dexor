import 'package:flutter/material.dart';

import '../../../core/widgets/shared_widgets.dart';
import 'model_generator.dart';

class JsonToModelsScreen extends StatefulWidget {
  const JsonToModelsScreen({super.key});

  @override
  State<JsonToModelsScreen> createState() => _JsonToModelsScreenState();
}

class _JsonToModelsScreenState extends State<JsonToModelsScreen> {
  final _rootNameController = TextEditingController(text: 'Root');
  String _input = '';
  String _output = '';
  String _error = '';
  ModelTarget _target = ModelTarget.typescript;

  @override
  void initState() {
    super.initState();
    _rootNameController.addListener(_generate);
  }

  @override
  void dispose() {
    _rootNameController.removeListener(_generate);
    _rootNameController.dispose();
    super.dispose();
  }

  void _generate() {
    final trimmed = _input.trim();
    if (trimmed.isEmpty) {
      setState(() {
        _output = '';
        _error = '';
      });
      return;
    }
    try {
      final result = generateModelsFromJson(
        _input,
        target: _target,
        rootName: _rootNameController.text,
      );
      setState(() {
        _output = result;
        _error = '';
      });
    } catch (error) {
      setState(() {
        _output = '';
        _error = 'Generation failed: $error';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(
        title: const Text('JSON to Models'),
        actions: [
          if (_output.isNotEmpty) CopyButton(text: _output, label: 'Copy'),
          IconButton(
            tooltip: 'Clear',
            onPressed: _input.isEmpty
                ? null
                : () {
                    setState(() {
                      _input = '';
                      _output = '';
                      _error = '';
                    });
                  },
            icon: const Icon(Icons.clear_all),
          ),
        ],
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(12, 12, 12, 0),
            child: Wrap(
              spacing: 16,
              runSpacing: 8,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                SizedBox(
                  width: 180,
                  child: TextField(
                    controller: _rootNameController,
                    decoration: const InputDecoration(
                      labelText: 'Root model name',
                      border: OutlineInputBorder(),
                      isDense: true,
                    ),
                  ),
                ),
                SegmentedButton<ModelTarget>(
                  segments: [
                    for (final target in ModelTarget.values)
                      ButtonSegment(value: target, label: Text(target.label)),
                  ],
                  selected: {_target},
                  onSelectionChanged: (selection) {
                    setState(() => _target = selection.first);
                    _generate();
                  },
                ),
              ],
            ),
          ),
          Expanded(
            child: SplitPane(
              left: Column(
                children: [
                  Padding(
                    padding: const EdgeInsets.all(12),
                    child: Align(
                      alignment: Alignment.centerLeft,
                      child: Text(
                        'JSON sample',
                        style: theme.textTheme.titleSmall?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ),
                  Expanded(
                    child: Padding(
                      padding: const EdgeInsets.all(12),
                      child: ThemedCodeEditor(
                        initialValue: _input,
                        onChanged: (value) {
                          _input = value;
                          _generate();
                        },
                        hint:
                            '{\n  "id": 1,\n  "name": "Ada",\n  "tags": ["a", "b"]\n}',
                        minLines: 5,
                      ),
                    ),
                  ),
                ],
              ),
              right: Column(
                children: [
                  Padding(
                    padding: const EdgeInsets.all(12),
                    child: Align(
                      alignment: Alignment.centerLeft,
                      child: Text(
                        _target.label,
                        style: theme.textTheme.titleSmall?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ),
                  if (_error.isNotEmpty)
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 12),
                      child: Align(
                        alignment: Alignment.centerLeft,
                        child: Text(
                          _error,
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: Colors.red,
                          ),
                        ),
                      ),
                    ),
                  Expanded(
                    child: Padding(
                      padding: const EdgeInsets.all(12),
                      child: ThemedCodeEditor(
                        initialValue: _output,
                        onChanged: (_) {},
                        readOnly: true,
                        hint: 'Generated models will appear here',
                        minLines: 5,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          ToolStatusBar(
            info: [
              _target.label,
              if (_error.isNotEmpty) 'Error',
              '${_output.isEmpty ? 0 : _output.split('\n').length} output lines',
            ],
          ),
        ],
      ),
    );
  }
}
