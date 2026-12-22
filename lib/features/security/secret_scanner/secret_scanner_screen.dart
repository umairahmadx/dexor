import 'package:flutter/material.dart';

import '../../../core/widgets/shared_widgets.dart';

class SecretFinding {
  SecretFinding({
    required this.type,
    required this.line,
    required this.column,
    required this.value,
  }) : masked = maskSecretValue(value);

  final String type;
  final int line;
  final int column;
  final String value;
  final String masked;
}

String maskSecretValue(String value) {
  if (value.length <= 8) return '****';
  final keep = value.length >= 16 ? 4 : 2;
  final hidden = value.length - keep * 2;
  final stars = List<String>.filled(hidden, '*').join();
  return '${value.substring(0, keep)}$stars'
      '${value.substring(value.length - keep)}';
}

class _SecretPattern {
  const _SecretPattern(
    this.type,
    this.pattern, {
    this.group = 0,
    this.caseSensitive = true,
  });

  final String type;
  final String pattern;
  final int group;
  final bool caseSensitive;

  RegExp get regex => RegExp(pattern, caseSensitive: caseSensitive);
}

const _secretPatterns = <_SecretPattern>[
  _SecretPattern('Private key', r'-----BEGIN (?:[A-Z0-9 ]+ )?PRIVATE KEY-----'),
  _SecretPattern('AWS access key ID', r'\b(?:AKIA|ASIA)[0-9A-Z]{16}\b'),
  _SecretPattern(
    'AWS secret access key',
    r'''\baws_secret_access_key\b\s*[:=]\s*['"]?([A-Za-z0-9/+=]{40})['"]?''',
    group: 1,
    caseSensitive: false,
  ),
  _SecretPattern(
    'JSON Web Token',
    r'\beyJ[A-Za-z0-9_-]{10,}\.[A-Za-z0-9_-]{10,}\.[A-Za-z0-9_-]{10,}\b',
  ),
  _SecretPattern(
    'GitHub token',
    r'\b(?:ghp|gho|ghu|ghs|ghr)_[A-Za-z0-9]{36,}\b',
  ),
  _SecretPattern(
    'GitHub fine-grained token',
    r'\bgithub_pat_[A-Za-z0-9_]{22,}\b',
  ),
  _SecretPattern('GitLab token', r'\bglpat-[A-Za-z0-9_-]{20,}\b'),
  _SecretPattern('Slack token', r'\bxox[baprs]-[A-Za-z0-9-]{10,}\b'),
  _SecretPattern('Google API key', r'\bAIza[0-9A-Za-z_-]{35}\b'),
  _SecretPattern('Stripe secret key', r'\bsk_(?:live|test)_[0-9A-Za-z]{24,}\b'),
  _SecretPattern(
    'API secret key (sk-)',
    r'\bsk-(?:proj-|ant-)?[A-Za-z0-9_-]{20,}\b',
  ),
  _SecretPattern(
    'SendGrid API key',
    r'\bSG\.[A-Za-z0-9_-]{22}\.[A-Za-z0-9_-]{43}\b',
  ),
  _SecretPattern('npm token', r'\bnpm_[A-Za-z0-9]{36}\b'),
  _SecretPattern(
    'Database password',
    r'\b(?:postgres(?:ql)?|mysql|mongodb(?:\+srv)?|redis|rediss|amqp(?:s)?)://[^:\s/@]+:([^@\s/]+)@[^\s]+',
    group: 1,
    caseSensitive: false,
  ),
  _SecretPattern(
    'Bearer token',
    r'\bBearer\s+([A-Za-z0-9._~+/=-]{20,})',
    group: 1,
    caseSensitive: false,
  ),
  _SecretPattern(
    'Generic secret',
    r'''\b(?:password|passwd|pwd|secret|secret[_-]?key|api[_-]?key|access[_-]?token|auth[_-]?token|client[_-]?secret)\b\s*[:=]\s*['"]([^'"\s]{6,})['"]''',
    group: 1,
    caseSensitive: false,
  ),
];

class _Candidate {
  const _Candidate({
    required this.type,
    required this.start,
    required this.end,
    required this.value,
    required this.order,
  });

  final String type;
  final int start;
  final int end;
  final String value;
  final int order;
}

/// Scans text for common credential and API-key patterns.
List<SecretFinding> scanForSecrets(String input) {
  if (input.isEmpty) return const [];
  final candidates = <_Candidate>[];
  for (var order = 0; order < _secretPatterns.length; order++) {
    final definition = _secretPatterns[order];
    for (final match in definition.regex.allMatches(input)) {
      final captured = match.group(definition.group);
      if (captured == null || captured.isEmpty) continue;
      final start = definition.group == 0
          ? match.start
          : match.start + match.group(0)!.lastIndexOf(captured);
      candidates.add(
        _Candidate(
          type: definition.type,
          start: start,
          end: start + captured.length,
          value: captured,
          order: order,
        ),
      );
    }
  }
  if (candidates.isEmpty) return const [];
  candidates.sort((a, b) {
    final startComparison = a.start.compareTo(b.start);
    if (startComparison != 0) return startComparison;
    final endComparison = b.end.compareTo(a.end);
    if (endComparison != 0) return endComparison;
    return a.order.compareTo(b.order);
  });
  final kept = <_Candidate>[];
  for (final candidate in candidates) {
    final overlaps = kept.any(
      (existing) =>
          candidate.start < existing.end && candidate.end > existing.start,
    );
    if (!overlaps) kept.add(candidate);
  }
  kept.sort((a, b) => a.start.compareTo(b.start));
  final findings = <SecretFinding>[];
  for (final candidate in kept) {
    final before = input.substring(0, candidate.start);
    final line = '\n'.allMatches(before).length + 1;
    final lastNewline = before.lastIndexOf('\n');
    final column = candidate.start - lastNewline;
    findings.add(
      SecretFinding(
        type: candidate.type,
        line: line,
        column: column,
        value: candidate.value,
      ),
    );
  }
  return findings;
}

String formatSecretFindings(List<SecretFinding> findings) {
  if (findings.isEmpty) return 'No secrets detected.';
  return findings
      .map(
        (finding) =>
            '${finding.type} (line ${finding.line}, column ${finding.column}): '
            '${finding.masked}',
      )
      .join('\n');
}

class SecretScannerScreen extends StatefulWidget {
  const SecretScannerScreen({super.key});

  @override
  State<SecretScannerScreen> createState() => _SecretScannerScreenState();
}

class _SecretScannerScreenState extends State<SecretScannerScreen> {
  String _input =
      'AWS_ACCESS_KEY_ID=AKIAIOSFODNN7EXAMPLE\n'
      'password = "hunter22"\n'
      'const token = "ghp_${List<String>.filled(36, 'a').join()}";';

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final findings = scanForSecrets(_input);
    final report = formatSecretFindings(findings);
    return Scaffold(
      appBar: AppBar(title: const Text('Secret Scanner')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text(
            'Scan text for exposed API keys, tokens, private keys, database '
            'passwords, and secret assignments. Findings are shown masked.',
            style: theme.textTheme.bodyMedium,
          ),
          const SizedBox(height: 16),
          Text('Text to scan', style: theme.textTheme.labelLarge),
          const SizedBox(height: 6),
          ThemedCodeEditor(
            initialValue: _input,
            onChanged: (value) => setState(() => _input = value),
            minLines: 8,
            maxLines: 16,
            hint: 'Paste logs, .env files, or source code here…',
          ),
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
                          'Findings',
                          style: theme.textTheme.titleSmall?.copyWith(
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                      CopyButton(text: report, label: 'Report'),
                    ],
                  ),
                  const SizedBox(height: 8),
                  if (findings.isEmpty)
                    Text(
                      'No potential secrets detected.',
                      style: theme.textTheme.bodyMedium,
                    )
                  else
                    for (final finding in findings)
                      Padding(
                        padding: const EdgeInsets.symmetric(vertical: 5),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Icon(
                                  Icons.warning_amber_rounded,
                                  size: 18,
                                  color: theme.colorScheme.error,
                                ),
                                const SizedBox(width: 6),
                                Expanded(
                                  child: Text(
                                    finding.type,
                                    style: theme.textTheme.bodyMedium?.copyWith(
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                ),
                                Text(
                                  'line ${finding.line}:${finding.column}',
                                  style: theme.textTheme.bodySmall,
                                ),
                              ],
                            ),
                            Padding(
                              padding: const EdgeInsets.only(left: 24, top: 2),
                              child: Text(
                                finding.masked,
                                style: theme.textTheme.bodySmall?.copyWith(
                                  fontFamily: 'monospace',
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),
          ToolStatusBar(
            info: ['${findings.length} finding(s)', '${_input.length} chars'],
          ),
        ],
      ),
    );
  }
}
