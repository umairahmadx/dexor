import 'package:flutter/material.dart';

import '../../../core/widgets/shared_widgets.dart';

class TemplateRenderResult {
  const TemplateRenderResult({
    required this.output,
    required this.replaced,
    required this.missingKeys,
  });

  final String output;
  final int replaced;
  final List<String> missingKeys;

  int get missingCount => missingKeys.length;
}

/// Parses one KEY=value pair per line into template variables.
Map<String, String> parseTemplateVariables(String input) {
  if (input.length > 50000) {
    throw ArgumentError('Variables input must be 50,000 characters or fewer.');
  }
  final variables = <String, String>{};
  final normalized = input.replaceAll('\r\n', '\n').replaceAll('\r', '\n');
  for (final rawLine in normalized.split('\n')) {
    final line = rawLine.trim();
    if (line.isEmpty || line.startsWith('#')) continue;
    final separator = line.indexOf('=');
    if (separator <= 0) {
      throw FormatException('Variable line "$line" must use KEY=value.');
    }
    final key = line.substring(0, separator).trim();
    final value = line.substring(separator + 1).trim();
    if (!RegExp(r'^[A-Za-z_][A-Za-z0-9_.-]*$').hasMatch(key)) {
      throw FormatException('Invalid variable name "$key".');
    }
    variables[key] = value;
  }
  return variables;
}

/// Replaces {{key}} placeholders in [template] with values from [variables].
TemplateRenderResult renderTemplate(
  String template,
  Map<String, String> variables, {
  bool strict = false,
}) {
  if (template.length > 200000) {
    throw ArgumentError('Template must be 200,000 characters or fewer.');
  }
  final pattern = RegExp(r'\{\{\s*([A-Za-z_][A-Za-z0-9_.-]*)\s*\}\}');
  final missing = <String>[];
  var replaced = 0;
  final output = template.replaceAllMapped(pattern, (match) {
    final key = match.group(1)!;
    if (variables.containsKey(key)) {
      replaced++;
      return variables[key]!;
    }
    if (strict) {
      throw FormatException('Missing variable "$key".');
    }
    if (!missing.contains(key)) missing.add(key);
    return match.group(0)!;
  });
  return TemplateRenderResult(
    output: output,
    replaced: replaced,
    missingKeys: List<String>.unmodifiable(missing),
  );
}

class TemplateRendererScreen extends StatefulWidget {
  const TemplateRendererScreen({super.key});

  @override
  State<TemplateRendererScreen> createState() => _TemplateRendererScreenState();
}

class _TemplateRendererScreenState extends State<TemplateRendererScreen> {
  final _templateController = TextEditingController(
    text:
        'Hello {{ name }},\n'
        'Your order {{order_id}} is ready for pickup at {{pickup_time}}.',
  );
  final _variablesController = TextEditingController(
    text: 'name=Ada\norder_id=DX-1042\npickup_time=17:30',
  );
  bool _strict = false;

  @override
  void dispose() {
    _templateController.dispose();
    _variablesController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    var result = const TemplateRenderResult(
      output: '',
      replaced: 0,
      missingKeys: <String>[],
    );
    var error = '';
    try {
      final variables = parseTemplateVariables(_variablesController.text);
      result = renderTemplate(
        _templateController.text,
        variables,
        strict: _strict,
      );
    } on FormatException catch (exception) {
      error = exception.message;
    } on ArgumentError catch (exception) {
      error = '${exception.message}';
    }
    final lineCount = result.output.isEmpty
        ? 0
        : result.output.split('\n').length;
    return Scaffold(
      appBar: AppBar(title: const Text('Template Renderer')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text(
            'Fill {{placeholder}} tokens in a template using KEY=value lines, '
            'optionally failing when a placeholder has no matching variable.',
            style: theme.textTheme.bodyMedium,
          ),
          const SizedBox(height: 16),
          TextField(
            controller: _templateController,
            minLines: 5,
            maxLines: 10,
            onChanged: (_) => setState(() {}),
            style: const TextStyle(fontFamily: 'monospace'),
            decoration: const InputDecoration(
              labelText: 'Template',
              hintText: 'Hello {{name}}',
              helperText: 'Use {{key}} placeholders.',
              alignLabelWithHint: true,
              border: OutlineInputBorder(),
            ),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _variablesController,
            minLines: 4,
            maxLines: 9,
            onChanged: (_) => setState(() {}),
            style: const TextStyle(fontFamily: 'monospace'),
            decoration: const InputDecoration(
              labelText: 'Variables',
              hintText: 'name=Ada',
              helperText: 'One KEY=value pair per line; # starts a comment.',
              alignLabelWithHint: true,
              border: OutlineInputBorder(),
            ),
          ),
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            title: const Text('Error on missing variables'),
            subtitle: const Text(
              'When disabled, missing placeholders stay unchanged.',
            ),
            value: _strict,
            onChanged: (value) => setState(() => _strict = value),
          ),
          if (error.isNotEmpty) ...[
            const SizedBox(height: 12),
            Text(
              error,
              style: theme.textTheme.bodySmall?.copyWith(
                color: theme.colorScheme.error,
              ),
            ),
          ] else if (result.missingCount > 0) ...[
            const SizedBox(height: 12),
            Text(
              'Missing variables: ${result.missingKeys.join(', ')}',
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
                          'Rendered output',
                          style: theme.textTheme.titleSmall?.copyWith(
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                      CopyButton(text: result.output),
                    ],
                  ),
                  const SizedBox(height: 8),
                  ThemedCodeEditor(
                    initialValue: result.output,
                    onChanged: (_) {},
                    readOnly: true,
                    minLines: 5,
                    maxLines: 14,
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),
          ToolStatusBar(
            info: [
              '${result.replaced} replaced',
              '${result.missingCount} missing',
              '$lineCount line(s)',
            ],
          ),
        ],
      ),
    );
  }
}
