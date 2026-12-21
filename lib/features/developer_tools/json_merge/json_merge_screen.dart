import 'dart:convert';

import 'package:flutter/material.dart';

import '../../../core/widgets/shared_widgets.dart';

enum JsonMergeArrayStrategy { replace, concat, mergeByIndex }

extension JsonMergeArrayStrategyInfo on JsonMergeArrayStrategy {
  String get label => switch (this) {
    JsonMergeArrayStrategy.replace => 'Replace arrays',
    JsonMergeArrayStrategy.concat => 'Concatenate arrays',
    JsonMergeArrayStrategy.mergeByIndex => 'Merge arrays by index',
  };
}

/// Deep-merges [overrideValue] into [base]. Nested objects merge recursively;
/// arrays follow [arrayStrategy]; all other values are replaced.
Object? deepMergeJson(
  Object? base,
  Object? overrideValue, {
  JsonMergeArrayStrategy arrayStrategy = JsonMergeArrayStrategy.replace,
}) {
  if (base is Map && overrideValue is Map) {
    final result = <String, dynamic>{};
    for (final entry in base.entries) {
      result['${entry.key}'] = entry.value;
    }
    for (final entry in overrideValue.entries) {
      final key = '${entry.key}';
      if (result.containsKey(key)) {
        result[key] = deepMergeJson(
          result[key],
          entry.value,
          arrayStrategy: arrayStrategy,
        );
      } else {
        result[key] = entry.value;
      }
    }
    return result;
  }
  if (base is List && overrideValue is List) {
    switch (arrayStrategy) {
      case JsonMergeArrayStrategy.replace:
        return List<dynamic>.from(overrideValue);
      case JsonMergeArrayStrategy.concat:
        return <dynamic>[...base, ...overrideValue];
      case JsonMergeArrayStrategy.mergeByIndex:
        final length = base.length > overrideValue.length
            ? base.length
            : overrideValue.length;
        return <dynamic>[
          for (var index = 0; index < length; index++)
            if (index < base.length && index < overrideValue.length)
              deepMergeJson(
                base[index],
                overrideValue[index],
                arrayStrategy: arrayStrategy,
              )
            else if (index < overrideValue.length)
              overrideValue[index]
            else
              base[index],
        ];
    }
  }
  return overrideValue;
}

/// Deep-merges two JSON texts into pretty-printed JSON.
String mergeJsonText(
  String baseText,
  String overrideText, {
  JsonMergeArrayStrategy arrayStrategy = JsonMergeArrayStrategy.replace,
}) {
  final base = jsonDecode(baseText);
  final overrideValue = jsonDecode(overrideText);
  return const JsonEncoder.withIndent(
    '  ',
  ).convert(deepMergeJson(base, overrideValue, arrayStrategy: arrayStrategy));
}

class JsonMergeScreen extends StatefulWidget {
  const JsonMergeScreen({super.key});

  @override
  State<JsonMergeScreen> createState() => _JsonMergeScreenState();
}

class _JsonMergeScreenState extends State<JsonMergeScreen> {
  final _baseController = TextEditingController();
  final _overrideController = TextEditingController();
  JsonMergeArrayStrategy _arrayStrategy = JsonMergeArrayStrategy.replace;
  String _output = '';
  String _error = '';

  @override
  void dispose() {
    _baseController.dispose();
    _overrideController.dispose();
    super.dispose();
  }

  void _merge() {
    final baseText = _baseController.text;
    final overrideText = _overrideController.text;
    if (baseText.trim().isEmpty || overrideText.trim().isEmpty) {
      _output = '';
      _error = '';
      return;
    }
    try {
      _output = mergeJsonText(
        baseText,
        overrideText,
        arrayStrategy: _arrayStrategy,
      );
      _error = '';
    } catch (error) {
      _output = '';
      _error = 'Merge failed: $error';
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(
        title: const Text('JSON Deep Merge'),
        actions: [
          if (_output.isNotEmpty) CopyButton(text: _output, label: 'Copy'),
        ],
      ),
      body: Column(
        children: [
          Expanded(
            child: ListView(
              padding: const EdgeInsets.all(16),
              children: [
                Text(
                  'Deep-merge two JSON documents. Nested objects combine '
                  'recursively, arrays follow the selected strategy, and '
                  'scalar values from the override document win.',
                  style: theme.textTheme.bodyMedium,
                ),
                const SizedBox(height: 16),
                TextField(
                  controller: _baseController,
                  minLines: 4,
                  maxLines: 8,
                  style: const TextStyle(fontFamily: 'monospace'),
                  onChanged: (_) => setState(_merge),
                  decoration: const InputDecoration(
                    labelText: 'Base JSON',
                    hintText: '{"a": 1, "b": {"c": 2}}',
                    alignLabelWithHint: true,
                    border: OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: _overrideController,
                  minLines: 4,
                  maxLines: 8,
                  style: const TextStyle(fontFamily: 'monospace'),
                  onChanged: (_) => setState(_merge),
                  decoration: const InputDecoration(
                    labelText: 'Override JSON',
                    hintText: '{"b": {"d": 3}}',
                    alignLabelWithHint: true,
                    border: OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 12),
                DropdownButtonFormField<JsonMergeArrayStrategy>(
                  initialValue: _arrayStrategy,
                  isExpanded: true,
                  decoration: const InputDecoration(
                    labelText: 'Array strategy',
                    border: OutlineInputBorder(),
                  ),
                  items: [
                    for (final strategy in JsonMergeArrayStrategy.values)
                      DropdownMenuItem(
                        value: strategy,
                        child: Text(strategy.label),
                      ),
                  ],
                  onChanged: (value) {
                    setState(() {
                      _arrayStrategy = value ?? JsonMergeArrayStrategy.replace;
                      _merge();
                    });
                  },
                ),
                if (_error.isNotEmpty) ...[
                  const SizedBox(height: 12),
                  Text(
                    _error,
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: Colors.red,
                    ),
                  ),
                ],
                if (_output.isNotEmpty) ...[
                  const SizedBox(height: 16),
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(12),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Text(
                            'Merged JSON',
                            style: theme.textTheme.titleSmall?.copyWith(
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          const SizedBox(height: 8),
                          SizedBox(
                            height: 220,
                            child: ThemedCodeEditor(
                              initialValue: _output,
                              onChanged: (_) {},
                              readOnly: true,
                              hint: 'Merged JSON will appear here',
                              minLines: 5,
                            ),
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
            info: [_output.isEmpty ? 'Ready' : 'Merged', _arrayStrategy.label],
          ),
        ],
      ),
    );
  }
}
