import 'package:flutter/material.dart';

import '../../../core/widgets/shared_widgets.dart';

class _MermaidNodeToken {
  const _MermaidNodeToken({required this.id, this.shape, this.label});

  final String id;
  final String? shape;
  final String? label;
}

final _mermaidNodePattern = RegExp(
  r'^([A-Za-z_][A-Za-z0-9_]*)\s*(?:\[\s*([^\]\n]+?)\s*\]|\{\s*([^}\n]+?)\s*\}|\(\s*([^)\n]+?)\s*\))?$',
);

_MermaidNodeToken _parseMermaidNode(String raw, int lineNumber) {
  final match = _mermaidNodePattern.firstMatch(raw.trim());
  if (match == null) {
    throw FormatException(
      'Line $lineNumber: invalid node "$raw". Use ID, ID[Label], ID{Label}, or ID(Label).',
    );
  }
  final id = match.group(1)!;
  String? shape;
  String? label;
  if (match.group(2) != null) {
    shape = '[';
    label = match.group(2)!.trim();
  } else if (match.group(3) != null) {
    shape = '{';
    label = match.group(3)!.trim();
  } else if (match.group(4) != null) {
    shape = '(';
    label = match.group(4)!.trim();
  }
  if (label != null && label.isEmpty) {
    throw FormatException('Line $lineNumber: node label cannot be empty.');
  }
  return _MermaidNodeToken(id: id, shape: shape, label: label);
}

int _edgeLabelSeparator(String value) {
  var brackets = 0;
  var braces = 0;
  var parens = 0;
  for (var index = 0; index < value.length; index++) {
    final char = value[index];
    if (char == '[') brackets++;
    if (char == ']') brackets--;
    if (char == '{') braces++;
    if (char == '}') braces--;
    if (char == '(') parens++;
    if (char == ')') parens--;
    if (char == ':' && brackets == 0 && braces == 0 && parens == 0) {
      return index;
    }
  }
  return -1;
}

String _mermaidLabel(String label) =>
    label.replaceAll('"', "'").replaceAll('|', '/');

/// Builds a Mermaid flowchart from `A -> B` connection lines with optional
/// bracketed node labels and `: edge label` annotations.
String buildMermaidFlowchart(String input, {String direction = 'LR'}) {
  if (input.length > 100000) {
    throw ArgumentError('Mermaid input must be at most 100000 characters.');
  }
  final normalizedDirection = direction.trim().toUpperCase();
  const allowedDirections = {'LR', 'RL', 'TD', 'TB', 'BT'};
  if (!allowedDirections.contains(normalizedDirection)) {
    throw ArgumentError('Direction must be one of LR, RL, TD, TB, BT.');
  }
  final lines = input
      .replaceAll('\r\n', '\n')
      .replaceAll('\r', '\n')
      .split('\n');
  final nodes = <String, _MermaidNodeToken>{};
  final edges = <({String from, String to, String? label})>[];

  void registerNode(_MermaidNodeToken token, int lineNumber) {
    final existing = nodes[token.id];
    if (existing == null) {
      nodes[token.id] = token;
      return;
    }
    if (token.label != null) {
      if (existing.label != null && existing.label != token.label) {
        throw FormatException(
          'Line $lineNumber: node "${token.id}" conflicts with label '
          '"${existing.label}".',
        );
      }
      if (existing.shape != null && token.shape != existing.shape) {
        throw FormatException(
          'Line $lineNumber: node "${token.id}" conflicts with shape.',
        );
      }
      nodes[token.id] = token;
    }
  }

  for (var index = 0; index < lines.length; index++) {
    final lineNumber = index + 1;
    final line = lines[index].trim();
    if (line.isEmpty || line.startsWith('#') || line.startsWith('%%')) continue;
    final arrowIndex = line.indexOf('->');
    if (arrowIndex < 0) {
      throw FormatException(
        'Line $lineNumber: expected "A -> B" or "A -> B : label".',
      );
    }
    final leftRaw = line.substring(0, arrowIndex).trim();
    var rightRaw = line.substring(arrowIndex + 2).trim();
    if (leftRaw.isEmpty || rightRaw.isEmpty) {
      throw FormatException('Line $lineNumber: connection needs two nodes.');
    }
    String? edgeLabel;
    final separator = _edgeLabelSeparator(rightRaw);
    if (separator >= 0) {
      edgeLabel = rightRaw.substring(separator + 1).trim();
      rightRaw = rightRaw.substring(0, separator).trim();
      if (edgeLabel.isEmpty) {
        throw FormatException('Line $lineNumber: edge label cannot be empty.');
      }
    }
    final from = _parseMermaidNode(leftRaw, lineNumber);
    final to = _parseMermaidNode(rightRaw, lineNumber);
    if (to.id.isEmpty) {
      throw FormatException('Line $lineNumber: missing target node.');
    }
    registerNode(from, lineNumber);
    registerNode(to, lineNumber);
    edges.add((from: from.id, to: to.id, label: edgeLabel));
  }
  if (edges.isEmpty) {
    throw ArgumentError('At least one connection is required.');
  }
  const closing = {'[': ']', '{': '}', '(': ')'};
  final buffer = StringBuffer('flowchart $normalizedDirection\n');
  for (final node in nodes.values) {
    if (node.label == null || node.shape == null) continue;
    buffer.writeln(
      '    ${node.id}${node.shape}"${_mermaidLabel(node.label!)}"${closing[node.shape]}',
    );
  }
  for (final edge in edges) {
    if (edge.label == null) {
      buffer.writeln('    ${edge.from} --> ${edge.to}');
    } else {
      buffer.writeln(
        '    ${edge.from} -->|${_mermaidLabel(edge.label!)}| ${edge.to}',
      );
    }
  }
  return buffer.toString();
}

class MermaidFlowchartScreen extends StatefulWidget {
  const MermaidFlowchartScreen({super.key});

  @override
  State<MermaidFlowchartScreen> createState() => _MermaidFlowchartScreenState();
}

class _MermaidFlowchartScreenState extends State<MermaidFlowchartScreen> {
  final _inputController = TextEditingController(
    text:
        'Start[Start] -> Check{Ready?}\n'
        'Check -> Run[Process] : yes\n'
        'Check -> Stop[Abort] : no',
  );
  String _direction = 'LR';

  @override
  void dispose() {
    _inputController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    var output = '';
    var error = '';
    try {
      output = buildMermaidFlowchart(
        _inputController.text,
        direction: _direction,
      );
    } on FormatException catch (caught) {
      error = caught.message;
    } on ArgumentError catch (caught) {
      error = '${caught.message}';
    }
    return Scaffold(
      appBar: AppBar(title: const Text('Mermaid Flowchart Generator')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text(
            'Turn simple connection lines into Mermaid flowchart markup. Use '
            'ID[Label], ID{Label}, or ID(Label) plus optional ": edge label".',
            style: theme.textTheme.bodyMedium,
          ),
          const SizedBox(height: 16),
          DropdownButtonFormField<String>(
            isExpanded: true,
            initialValue: _direction,
            decoration: const InputDecoration(
              labelText: 'Direction',
              border: OutlineInputBorder(),
            ),
            items: const [
              DropdownMenuItem(value: 'LR', child: Text('LR — left to right')),
              DropdownMenuItem(value: 'RL', child: Text('RL — right to left')),
              DropdownMenuItem(value: 'TD', child: Text('TD — top down')),
              DropdownMenuItem(value: 'BT', child: Text('BT — bottom up')),
            ],
            onChanged: (value) => setState(() {
              _direction = value ?? 'LR';
            }),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _inputController,
            minLines: 6,
            maxLines: 14,
            onChanged: (_) => setState(() {}),
            style: const TextStyle(fontFamily: 'monospace'),
            decoration: const InputDecoration(
              labelText: 'Connections',
              helperText: 'One connection per line; # starts a comment.',
              alignLabelWithHint: true,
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
                          'Mermaid flowchart',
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
                    minLines: 6,
                    maxLines: 20,
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
