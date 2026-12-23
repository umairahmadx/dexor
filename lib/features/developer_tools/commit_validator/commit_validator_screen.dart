import 'package:flutter/material.dart';

import '../../../core/widgets/shared_widgets.dart';

const commitValidatorTypes = <String>[
  'feat',
  'fix',
  'docs',
  'style',
  'refactor',
  'perf',
  'test',
  'build',
  'ci',
  'chore',
  'revert',
];

class ConventionalCommitFooter {
  const ConventionalCommitFooter({required this.token, required this.value});

  final String token;
  final String value;
}

class ConventionalCommitResult {
  const ConventionalCommitResult({
    required this.valid,
    required this.errors,
    this.type,
    this.scope,
    this.description,
    this.breaking = false,
    this.breakingDescription,
    this.footers = const [],
  });

  final bool valid;
  final List<String> errors;
  final String? type;
  final String? scope;
  final String? description;
  final bool breaking;
  final String? breakingDescription;
  final List<ConventionalCommitFooter> footers;
}

/// Validates a Conventional Commits 1.0 message and parses its fields.
ConventionalCommitResult validateConventionalCommit(
  String message, {
  List<String> allowedTypes = commitValidatorTypes,
}) {
  if (message.length > 100000) {
    throw ArgumentError('Commit message must be 100,000 characters or fewer.');
  }
  final trimmed = message.trim();
  if (trimmed.isEmpty) {
    return const ConventionalCommitResult(
      valid: false,
      errors: ['Commit message cannot be empty.'],
    );
  }
  final normalized = trimmed.replaceAll('\r\n', '\n').replaceAll('\r', '\n');
  final lines = normalized.split('\n');
  final header = lines.first.trim();
  final errors = <String>[];
  final match = RegExp(
    r'^([A-Za-z]+)(?:\(([^)]*)\))?(!)?: (.+)$',
  ).firstMatch(header);
  String? type;
  String? scope;
  String? description;
  var breaking = false;
  if (match == null) {
    errors.add(
      'Header must match "type(scope)!: description" (scope and ! optional).',
    );
  } else {
    type = match.group(1)!;
    final rawScope = match.group(2);
    description = match.group(4)!.trim();
    breaking = match.group(3) == '!';
    if (!allowedTypes.contains(type)) {
      errors.add(
        'Unknown type "$type". Use one of: ${allowedTypes.join(', ')}.',
      );
    }
    if (rawScope != null) {
      final trimmedScope = rawScope.trim();
      if (trimmedScope.isEmpty) {
        errors.add('Scope cannot be empty.');
      } else if (!RegExp(r'^[A-Za-z0-9._/-]+$').hasMatch(trimmedScope)) {
        errors.add(
          'Scope "$trimmedScope" can only contain letters, digits, ., _, /, or -.',
        );
      } else {
        scope = trimmedScope;
      }
    }
    if (description.isEmpty) {
      errors.add('Description is required after the colon.');
    }
  }
  final rest = lines.skip(1).toList();
  if (rest.isNotEmpty && rest.first.trim().isNotEmpty) {
    errors.add('Separate the header from the body with a blank line.');
  }
  final footers = <ConventionalCommitFooter>[];
  String? breakingDescription;
  final footerPattern = RegExp(
    r'^(BREAKING CHANGE|BREAKING-CHANGE|[A-Za-z][A-Za-z0-9-]*)(?:: | #)(.+)$',
  );
  for (final rawLine in rest.skip(1)) {
    final line = rawLine.trim();
    if (line.isEmpty) continue;
    final footerMatch = footerPattern.firstMatch(line);
    if (footerMatch == null) continue;
    final token = footerMatch.group(1)!;
    final value = footerMatch.group(2)!.trim();
    footers.add(ConventionalCommitFooter(token: token, value: value));
    if (token == 'BREAKING CHANGE' || token == 'BREAKING-CHANGE') {
      breaking = true;
      breakingDescription = value;
    }
  }
  return ConventionalCommitResult(
    valid: errors.isEmpty,
    errors: List<String>.unmodifiable(errors),
    type: type,
    scope: scope,
    description: description,
    breaking: breaking,
    breakingDescription: breakingDescription,
    footers: List<ConventionalCommitFooter>.unmodifiable(footers),
  );
}

class CommitValidatorScreen extends StatefulWidget {
  const CommitValidatorScreen({super.key});

  @override
  State<CommitValidatorScreen> createState() => _CommitValidatorScreenState();
}

class _CommitValidatorScreenState extends State<CommitValidatorScreen> {
  final _messageController = TextEditingController(
    text:
        'feat(parser): add conventional commit validation\n\n'
        'Adds structured validation for commit headers and footers.\n\n'
        'BREAKING CHANGE: parser now requires a colon after the type.',
  );

  @override
  void dispose() {
    _messageController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    var result = const ConventionalCommitResult(
      valid: false,
      errors: ['Commit message cannot be empty.'],
    );
    var error = '';
    try {
      result = validateConventionalCommit(_messageController.text);
    } on ArgumentError catch (exception) {
      error = '${exception.message}';
    }
    final valid = result.valid && error.isEmpty;
    return Scaffold(
      appBar: AppBar(title: const Text('Conventional Commit Validator')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text(
            'Check commit messages against Conventional Commits rules and '
            'extract type, scope, description, breaking changes, and footers.',
            style: theme.textTheme.bodyMedium,
          ),
          const SizedBox(height: 16),
          TextField(
            controller: _messageController,
            minLines: 5,
            maxLines: 12,
            onChanged: (_) => setState(() {}),
            style: const TextStyle(fontFamily: 'monospace'),
            decoration: const InputDecoration(
              labelText: 'Commit message',
              hintText: 'feat(scope): add feature',
              helperText:
                  'Header format: type(scope)!: description, then optional body after a blank line.',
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
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Icon(
                        valid ? Icons.check_circle : Icons.error,
                        color: valid ? Colors.green : theme.colorScheme.error,
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          'Validation result',
                          style: theme.textTheme.titleSmall?.copyWith(
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                      Text(
                        valid ? 'Valid' : 'Invalid',
                        style: theme.textTheme.labelLarge?.copyWith(
                          color: valid ? Colors.green : theme.colorScheme.error,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  if (valid) ...[
                    Text('Type: ${result.type}'),
                    Text('Scope: ${result.scope ?? '(none)'}'),
                    Text('Description: ${result.description}'),
                    Text('Breaking change: ${result.breaking ? 'yes' : 'no'}'),
                    if (result.breakingDescription != null)
                      Text('Breaking note: ${result.breakingDescription}'),
                    if (result.footers.isNotEmpty)
                      Text(
                        'Footers: ${result.footers.map((footer) => footer.token).join(', ')}',
                      ),
                  ] else
                    for (final message in result.errors)
                      Padding(
                        padding: const EdgeInsets.symmetric(vertical: 3),
                        child: Text(
                          '• $message',
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: theme.colorScheme.error,
                          ),
                        ),
                      ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),
          ToolStatusBar(
            info: [
              valid ? 'Valid' : 'Invalid',
              '${result.errors.length} error(s)',
              result.type == null
                  ? 'no type'
                  : result.scope == null
                  ? result.type!
                  : '${result.type}(${result.scope})',
            ],
          ),
        ],
      ),
    );
  }
}
