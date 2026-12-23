import 'package:flutter/material.dart';

class ShellLintFinding {
  const ShellLintFinding({
    required this.line,
    required this.severity,
    required this.message,
  });

  final int line;
  final String severity;
  final String message;

  String get reportLine => line <= 0
      ? 'Script: $severity — $message'
      : 'Line $line: $severity — $message';
}

class _ShellCommand {
  const _ShellCommand({required this.line, required this.text});

  final int line;
  final String text;
}

List<_ShellCommand> _parseShellCommands(String input) {
  final rawLines = input
      .replaceFirst('\uFEFF', '')
      .replaceAll('\r\n', '\n')
      .replaceAll('\r', '\n')
      .split('\n');
  final commands = <_ShellCommand>[];
  var index = 0;
  while (index < rawLines.length) {
    var lineNumber = index + 1;
    var line = rawLines[index].trim();
    index++;
    if (line.isEmpty || line.startsWith('#')) continue;
    var combined = line;
    while (combined.endsWith('\\') && index < rawLines.length) {
      combined =
          '${combined.substring(0, combined.length - 1).trimRight()} '
          '${rawLines[index].trim()}';
      index++;
    }
    combined = combined.replaceAll(RegExp(r'\s+'), ' ').trim();
    if (combined.isNotEmpty) {
      commands.add(_ShellCommand(line: lineNumber, text: combined));
    }
  }
  return commands;
}

bool _isDangerousRmTarget(String token) {
  final cleaned = token.replaceAll(RegExp(r"""^["']|["']$"""), '');
  return cleaned == '/' ||
      cleaned == '/*' ||
      cleaned == '~' ||
      cleaned == '~/' ||
      cleaned == r'$HOME' ||
      cleaned == r'${HOME}';
}

/// Scans a shell script for common safety, portability, and style issues.
List<ShellLintFinding> lintShellScript(String input) {
  if (input.length > 100000) {
    throw ArgumentError('Shell script must be at most 100000 characters.');
  }
  final normalized = input
      .replaceFirst('\uFEFF', '')
      .replaceAll('\r\n', '\n')
      .replaceAll('\r', '\n');
  final firstLine = normalized.split('\n').first.trim();
  final hasShebang = firstLine.startsWith('#!');
  final isShShebang =
      hasShebang &&
      RegExp(r'^#!.*\b(sh|dash)\b').hasMatch(firstLine) &&
      !firstLine.contains('bash');
  final commands = _parseShellCommands(normalized);
  if (commands.isEmpty) {
    throw ArgumentError('Script contains no commands.');
  }
  final findings = <ShellLintFinding>[];
  if (!hasShebang) {
    findings.add(
      const ShellLintFinding(
        line: 1,
        severity: 'warning',
        message: 'Missing shebang (for example #!/usr/bin/env bash).',
      ),
    );
  }
  var hasStrictMode = false;
  for (final command in commands) {
    final text = command.text;
    final lower = text.toLowerCase();
    if (RegExp(
      r'\bset\s+(?:-[a-zA-Z]*e[a-zA-Z]*|-[a-zA-Z]*o\s+errexit)\b',
    ).hasMatch(lower)) {
      hasStrictMode = true;
    }
    if (RegExp(r'\bsudo\b').hasMatch(lower)) {
      findings.add(
        ShellLintFinding(
          line: command.line,
          severity: 'warning',
          message: 'Avoid sudo inside scripts; run with explicit privileges.',
        ),
      );
    }
    if (RegExp(r'\beval\b').hasMatch(lower)) {
      findings.add(
        ShellLintFinding(
          line: command.line,
          severity: 'warning',
          message: 'Avoid eval; it can execute arbitrary injected text.',
        ),
      );
    }
    if (RegExp(
      r'(?:curl|wget)\b[^|]*\|\s*(?:sudo\s+)?(?:ba)?sh\b',
    ).hasMatch(lower)) {
      findings.add(
        ShellLintFinding(
          line: command.line,
          severity: 'warning',
          message:
              'Avoid piping remote downloads directly to a shell; download and inspect first.',
        ),
      );
    }
    if (RegExp(r'\bchmod\s+(?:-[a-zA-Z]+\s+)*0?777\b').hasMatch(lower)) {
      findings.add(
        ShellLintFinding(
          line: command.line,
          severity: 'warning',
          message: 'Avoid world-writable chmod 777 permissions.',
        ),
      );
    }
    if (RegExp(r'\bfor\s+\w+\s+in\s+\$\(ls\b').hasMatch(lower)) {
      findings.add(
        ShellLintFinding(
          line: command.line,
          severity: 'warning',
          message: 'Avoid iterating over ls output; use globs or find -print0.',
        ),
      );
    }
    if (text.contains('`')) {
      findings.add(
        ShellLintFinding(
          line: command.line,
          severity: 'warning',
          message: 'Prefer \$() command substitution over legacy backticks.',
        ),
      );
    }
    if (isShShebang &&
        (RegExp(r'\[\[[^\]]*\]\]').hasMatch(text) ||
            RegExp(r'\bfunction\s+\w+').hasMatch(text))) {
      findings.add(
        ShellLintFinding(
          line: command.line,
          severity: 'warning',
          message:
              'Bash-specific syntax used with a /bin/sh shebang; use #!/usr/bin/env bash.',
        ),
      );
    }
    if (RegExp(r'\brm\s+[^\n]*-\w*[rf]\w*[rf]?\w*\b').hasMatch(lower)) {
      final rmMatch = RegExp(r'\brm\s+([^\n;|&]+)').firstMatch(lower);
      if (rmMatch != null) {
        final tokens = rmMatch.group(1)!.trim().split(RegExp(r'\s+'));
        final hasRecursiveForce =
            tokens.any(
              (token) => token.startsWith('-') && token.contains('r'),
            ) &&
            tokens.any((token) => token.startsWith('-') && token.contains('f'));
        if (hasRecursiveForce) {
          for (final token in tokens) {
            if (token.startsWith('-')) continue;
            if (_isDangerousRmTarget(token)) {
              findings.add(
                ShellLintFinding(
                  line: command.line,
                  severity: 'error',
                  message: 'Dangerous recursive delete targeting "$token".',
                ),
              );
              break;
            }
          }
        }
      }
    }
  }
  if (!hasStrictMode) {
    findings.add(
      const ShellLintFinding(
        line: 0,
        severity: 'warning',
        message:
            'Consider enabling fail-fast error handling (set -euo pipefail).',
      ),
    );
  }
  findings.sort((a, b) {
    final lineComparison = a.line.compareTo(b.line);
    if (lineComparison != 0) return lineComparison;
    return a.message.compareTo(b.message);
  });
  return List<ShellLintFinding>.unmodifiable(findings);
}

class ShellScriptLinterScreen extends StatefulWidget {
  const ShellScriptLinterScreen({super.key});

  @override
  State<ShellScriptLinterScreen> createState() =>
      _ShellScriptLinterScreenState();
}

class _ShellScriptLinterScreenState extends State<ShellScriptLinterScreen> {
  final _controller = TextEditingController(
    text:
        '#!/usr/bin/env bash\n'
        'set -euo pipefail\n'
        'printf \'Hello %s\\n\' "\$1"\n',
  );

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    var findings = const <ShellLintFinding>[];
    var error = '';
    try {
      findings = lintShellScript(_controller.text);
    } on FormatException catch (caught) {
      error = caught.message;
    } on ArgumentError catch (caught) {
      error = '${caught.message}';
    }
    final errors = findings.where((item) => item.severity == 'error').length;
    final warnings = findings
        .where((item) => item.severity == 'warning')
        .length;
    return Scaffold(
      appBar: AppBar(title: const Text('Shell Script Linter')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text(
            'Scan a shell script for missing shebangs, unsafe rm commands, '
            'remote pipe-to-shell patterns, sudo, eval, chmod 777, and bashisms.',
            style: theme.textTheme.bodyMedium,
          ),
          const SizedBox(height: 16),
          TextField(
            controller: _controller,
            minLines: 10,
            maxLines: 20,
            onChanged: (_) => setState(() {}),
            style: const TextStyle(fontFamily: 'monospace'),
            decoration: const InputDecoration(
              labelText: 'Shell script',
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
                  Text(
                    'Lint findings',
                    style: theme.textTheme.titleSmall?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 8),
                  if (findings.isEmpty)
                    Text('No issues found.', style: theme.textTheme.bodySmall)
                  else
                    for (final finding in findings)
                      Padding(
                        padding: const EdgeInsets.symmetric(vertical: 4),
                        child: SelectableText(
                          finding.reportLine,
                          style: TextStyle(
                            fontFamily: 'monospace',
                            color: finding.severity == 'error'
                                ? theme.colorScheme.error
                                : null,
                          ),
                        ),
                      ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),
          Text(
            '$errors error(s) | $warnings warning(s) | ${findings.length} finding(s)',
            style: theme.textTheme.bodySmall,
          ),
        ],
      ),
    );
  }
}
