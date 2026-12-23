import 'package:flutter/material.dart';

import '../../../core/widgets/shared_widgets.dart';

class DockerLintFinding {
  const DockerLintFinding({
    required this.line,
    required this.severity,
    required this.message,
  });

  final int line;
  final String severity;
  final String message;

  String get reportLine => line == 0
      ? 'Dockerfile: $severity — $message'
      : 'Line $line: $severity — $message';
}

class _DockerInstruction {
  const _DockerInstruction({
    required this.line,
    required this.command,
    required this.args,
  });

  final int line;
  final String command;
  final String args;
}

const _dockerInstructions = {
  'FROM',
  'RUN',
  'CMD',
  'LABEL',
  'MAINTAINER',
  'EXPOSE',
  'ENV',
  'ADD',
  'COPY',
  'ENTRYPOINT',
  'VOLUME',
  'USER',
  'WORKDIR',
  'ARG',
  'ONBUILD',
  'STOPSIGNAL',
  'HEALTHCHECK',
  'SHELL',
};

List<_DockerInstruction> _parseDockerfile(String input) {
  final rawLines = input
      .replaceAll('\r\n', '\n')
      .replaceAll('\r', '\n')
      .split('\n');
  final instructions = <_DockerInstruction>[];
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
    if (combined.isEmpty) continue;
    final space = combined.indexOf(' ');
    final command = (space < 0 ? combined : combined.substring(0, space))
        .toUpperCase();
    final args = space < 0 ? '' : combined.substring(space + 1).trim();
    instructions.add(
      _DockerInstruction(line: lineNumber, command: command, args: args),
    );
  }
  return instructions;
}

bool _hasHardcodedSecret(String args) {
  final keyPattern = RegExp(
    r'(password|passwd|secret|token|api[_-]?key|private[_-]?key)',
    caseSensitive: false,
  );
  final tokens = args.split(RegExp(r'\s+')).where((token) => token.isNotEmpty);
  for (final token in tokens) {
    final equals = token.indexOf('=');
    String key;
    String value;
    if (equals > 0) {
      key = token.substring(0, equals);
      value = token.substring(equals + 1);
    } else {
      continue;
    }
    if (!keyPattern.hasMatch(key)) continue;
    final cleaned = value.replaceAll(RegExp(r"""^["']|["']$"""), '');
    if (cleaned.isEmpty || cleaned.startsWith(r'$')) continue;
    return true;
  }
  final plainTokens = args
      .split(RegExp(r'\s+'))
      .where((token) => token.isNotEmpty)
      .toList();
  if (plainTokens.length >= 2 && !plainTokens[1].contains('=')) {
    final key = plainTokens[0];
    final value = plainTokens[1].replaceAll(RegExp(r"""^["']|["']$"""), '');
    if (keyPattern.hasMatch(key) &&
        value.isNotEmpty &&
        !value.startsWith(r'$')) {
      return true;
    }
  }
  return false;
}

/// Scans a Dockerfile for common best-practice and security issues.
List<DockerLintFinding> lintDockerfile(String input) {
  if (input.length > 100000) {
    throw ArgumentError('Dockerfile must be at most 100000 characters.');
  }
  final instructions = _parseDockerfile(input);
  if (instructions.isEmpty) {
    throw ArgumentError('Dockerfile contains no instructions.');
  }
  final findings = <DockerLintFinding>[];
  var hasUser = false;
  var hasWorkdir = false;
  var hasCmdOrEntrypoint = false;
  var cmdCount = 0;
  var entrypointCount = 0;
  for (var index = 0; index < instructions.length; index++) {
    final instruction = instructions[index];
    final command = instruction.command;
    final args = instruction.args;
    if (!_dockerInstructions.contains(command)) {
      findings.add(
        DockerLintFinding(
          line: instruction.line,
          severity: 'error',
          message: 'Unknown Dockerfile instruction "$command".',
        ),
      );
      continue;
    }
    if (index == 0 && command != 'FROM') {
      findings.add(
        DockerLintFinding(
          line: instruction.line,
          severity: 'error',
          message: 'Dockerfile should start with a FROM instruction.',
        ),
      );
    }
    switch (command) {
      case 'FROM':
        final tokens = args
            .split(RegExp(r'\s+'))
            .where((token) => token.isNotEmpty)
            .toList();
        final imageTokens = tokens
            .where((token) => !token.startsWith('--'))
            .toList();
        final image = imageTokens.isEmpty ? '' : imageTokens[0];
        if (image.isNotEmpty && !image.contains(r'$') && image != 'scratch') {
          if (image.contains('@sha256:') || image.contains('@sha512:')) {
            break;
          }
          final lastSegment = image.split('/').last;
          if (lastSegment.contains(':')) {
            final tag = lastSegment.substring(lastSegment.lastIndexOf(':') + 1);
            if (tag.toLowerCase() == 'latest') {
              findings.add(
                DockerLintFinding(
                  line: instruction.line,
                  severity: 'warning',
                  message: "Avoid the 'latest' tag; pin a base image version.",
                ),
              );
            }
          } else {
            findings.add(
              DockerLintFinding(
                line: instruction.line,
                severity: 'warning',
                message:
                    'FROM image without a tag defaults to latest; pin a version.',
              ),
            );
          }
        }
      case 'ADD':
        findings.add(
          DockerLintFinding(
            line: instruction.line,
            severity: 'warning',
            message:
                'Prefer COPY over ADD unless you need remote URLs or automatic extraction.',
          ),
        );
      case 'RUN':
        final lower = args.toLowerCase();
        if (lower.contains('sudo ')) {
          findings.add(
            DockerLintFinding(
              line: instruction.line,
              severity: 'warning',
              message:
                  'Avoid sudo in RUN; build containers already run as root by default.',
            ),
          );
        }
        if (lower.contains('apt-get upgrade') ||
            lower.contains('apt upgrade')) {
          findings.add(
            DockerLintFinding(
              line: instruction.line,
              severity: 'warning',
              message:
                  "Avoid 'apt-get upgrade' in Dockerfiles; rebuild from a newer base image.",
            ),
          );
        }
        if (lower.contains('apt-get install') &&
            !lower.contains('--no-install-recommends')) {
          findings.add(
            DockerLintFinding(
              line: instruction.line,
              severity: 'warning',
              message:
                  'apt-get install should use --no-install-recommends to keep images small.',
            ),
          );
        }
      case 'ENV':
      case 'ARG':
        if (_hasHardcodedSecret(args)) {
          findings.add(
            DockerLintFinding(
              line: instruction.line,
              severity: 'warning',
              message:
                  'Avoid hardcoding secrets in ENV/ARG; use build secrets or runtime injection.',
            ),
          );
        }
      case 'CMD':
        cmdCount++;
        hasCmdOrEntrypoint = true;
        if (cmdCount > 1) {
          findings.add(
            DockerLintFinding(
              line: instruction.line,
              severity: 'warning',
              message:
                  'Multiple CMD instructions; only the last one takes effect.',
            ),
          );
        }
      case 'ENTRYPOINT':
        entrypointCount++;
        hasCmdOrEntrypoint = true;
        if (entrypointCount > 1) {
          findings.add(
            DockerLintFinding(
              line: instruction.line,
              severity: 'warning',
              message:
                  'Multiple ENTRYPOINT instructions; only the last one takes effect.',
            ),
          );
        }
      case 'USER':
        hasUser = true;
        final user = args.trim().toLowerCase();
        if (user == 'root' ||
            user == '0' ||
            user.startsWith('root:') ||
            user.startsWith('0:')) {
          findings.add(
            DockerLintFinding(
              line: instruction.line,
              severity: 'warning',
              message: 'Avoid running the container as root.',
            ),
          );
        }
      case 'WORKDIR':
        hasWorkdir = true;
    }
  }
  if (!hasUser) {
    findings.add(
      const DockerLintFinding(
        line: 0,
        severity: 'warning',
        message:
            'No USER instruction found; container runs as root by default.',
      ),
    );
  }
  if (!hasWorkdir) {
    findings.add(
      const DockerLintFinding(
        line: 0,
        severity: 'warning',
        message: 'No WORKDIR instruction found; files default to /.',
      ),
    );
  }
  if (!hasCmdOrEntrypoint) {
    findings.add(
      const DockerLintFinding(
        line: 0,
        severity: 'warning',
        message: 'No CMD or ENTRYPOINT instruction found.',
      ),
    );
  }
  findings.sort((a, b) {
    final lineComparison = a.line.compareTo(b.line);
    if (lineComparison != 0) return lineComparison;
    return a.message.compareTo(b.message);
  });
  return List<DockerLintFinding>.unmodifiable(findings);
}

class DockerfileLinterScreen extends StatefulWidget {
  const DockerfileLinterScreen({super.key});

  @override
  State<DockerfileLinterScreen> createState() => _DockerfileLinterScreenState();
}

class _DockerfileLinterScreenState extends State<DockerfileLinterScreen> {
  final _controller = TextEditingController(
    text:
        'FROM python:3.12-slim AS base\n'
        'WORKDIR /app\n'
        'COPY requirements.txt .\n'
        'RUN pip install --no-cache-dir -r requirements.txt\n'
        'USER app\n'
        'CMD ["python", "app.py"]',
  );

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    var findings = const <DockerLintFinding>[];
    var error = '';
    try {
      findings = lintDockerfile(_controller.text);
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
      appBar: AppBar(title: const Text('Dockerfile Linter')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text(
            'Scan a Dockerfile for base image pinning, ADD usage, root users, '
            'apt commands, duplicate CMD/ENTRYPOINT, and hardcoded secrets.',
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
              labelText: 'Dockerfile',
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
          ToolStatusBar(
            info: [
              '$errors error(s)',
              '$warnings warning(s)',
              '${findings.length} finding(s)',
            ],
          ),
        ],
      ),
    );
  }
}
