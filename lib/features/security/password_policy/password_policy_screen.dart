import 'package:flutter/material.dart';

import '../../../core/widgets/shared_widgets.dart';

class PasswordPolicyOptions {
  const PasswordPolicyOptions({
    this.minLength = 12,
    this.requireUppercase = true,
    this.requireLowercase = true,
    this.requireDigit = true,
    this.requireSymbol = true,
    this.disallowCommon = true,
  });

  final int minLength;
  final bool requireUppercase;
  final bool requireLowercase;
  final bool requireDigit;
  final bool requireSymbol;
  final bool disallowCommon;
}

class PasswordPolicyCheck {
  const PasswordPolicyCheck({
    required this.title,
    required this.passed,
    required this.detail,
  });

  final String title;
  final bool passed;
  final String detail;
}

class PasswordPolicyReport {
  const PasswordPolicyReport({required this.checks});

  final List<PasswordPolicyCheck> checks;

  int get passedCount => checks.where((check) => check.passed).length;
  bool get allPassed => checks.every((check) => check.passed);
  String get status => allPassed ? 'Compliant' : 'Non-compliant';
  List<PasswordPolicyCheck> get failedChecks =>
      checks.where((check) => !check.passed).toList();
}

const _commonPasswords = <String>{
  '123456',
  '12345678',
  '123456789',
  'abc123',
  'admin',
  'changeme',
  'dragon',
  'football',
  'iloveyou',
  'letmein',
  'login',
  'master',
  'monkey',
  'passw0rd',
  'password',
  'password1',
  'princess',
  'qwerty',
  'qwerty123',
  'solo',
  'starwars',
  'sunshine',
  'trustno1',
  'welcome',
};

/// Evaluates a password against a configurable policy rule set.
PasswordPolicyReport evaluatePasswordPolicy(
  String password, {
  PasswordPolicyOptions options = const PasswordPolicyOptions(),
}) {
  if (options.minLength < 1) {
    throw ArgumentError('Minimum length must be at least 1.');
  }
  final checks = <PasswordPolicyCheck>[
    PasswordPolicyCheck(
      title: 'Minimum length of ${options.minLength}',
      passed: password.length >= options.minLength,
      detail: '${password.length} character(s).',
    ),
  ];
  if (options.requireUppercase) {
    final passed = RegExp(r'[A-Z]').hasMatch(password);
    checks.add(
      PasswordPolicyCheck(
        title: 'Uppercase letter',
        passed: passed,
        detail: passed
            ? 'Contains an uppercase letter.'
            : 'Add at least one uppercase A–Z letter.',
      ),
    );
  }
  if (options.requireLowercase) {
    final passed = RegExp(r'[a-z]').hasMatch(password);
    checks.add(
      PasswordPolicyCheck(
        title: 'Lowercase letter',
        passed: passed,
        detail: passed
            ? 'Contains a lowercase letter.'
            : 'Add at least one lowercase a–z letter.',
      ),
    );
  }
  if (options.requireDigit) {
    final passed = RegExp(r'[0-9]').hasMatch(password);
    checks.add(
      PasswordPolicyCheck(
        title: 'Digit',
        passed: passed,
        detail: passed ? 'Contains a digit.' : 'Add at least one digit 0–9.',
      ),
    );
  }
  if (options.requireSymbol) {
    final passed = RegExp(r'[^A-Za-z0-9\s]').hasMatch(password);
    checks.add(
      PasswordPolicyCheck(
        title: 'Symbol',
        passed: passed,
        detail: passed
            ? 'Contains a symbol.'
            : 'Add at least one symbol such as !, @, #, or \$.',
      ),
    );
  }
  if (options.disallowCommon) {
    final isCommon = _commonPasswords.contains(password.toLowerCase());
    checks.add(
      PasswordPolicyCheck(
        title: 'Not a common password',
        passed: !isCommon,
        detail: isCommon
            ? 'Password appears in the common-password list.'
            : 'Not found in the common-password list.',
      ),
    );
  }
  return PasswordPolicyReport(checks: checks);
}

String formatPasswordPolicyReport(PasswordPolicyReport report) {
  final lines = <String>[
    'Status: ${report.status} (${report.passedCount}/${report.checks.length})',
  ];
  for (final check in report.checks) {
    lines.add(
      '[${check.passed ? 'PASS' : 'FAIL'}] ${check.title}: ${check.detail}',
    );
  }
  return lines.join('\n');
}

class PasswordPolicyScreen extends StatefulWidget {
  const PasswordPolicyScreen({super.key});

  @override
  State<PasswordPolicyScreen> createState() => _PasswordPolicyScreenState();
}

class _PasswordPolicyScreenState extends State<PasswordPolicyScreen> {
  final _passwordController = TextEditingController(text: 'Dexor#2026!Strong');
  final _minLengthController = TextEditingController(text: '12');
  bool _obscure = true;
  bool _requireUppercase = true;
  bool _requireLowercase = true;
  bool _requireDigit = true;
  bool _requireSymbol = true;
  bool _disallowCommon = true;

  @override
  void dispose() {
    _passwordController.dispose();
    _minLengthController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    PasswordPolicyReport? report;
    var error = '';
    final minLength = int.tryParse(_minLengthController.text.trim());
    if (minLength == null || minLength < 1) {
      error = 'Minimum length must be a positive integer.';
    } else {
      try {
        report = evaluatePasswordPolicy(
          _passwordController.text,
          options: PasswordPolicyOptions(
            minLength: minLength,
            requireUppercase: _requireUppercase,
            requireLowercase: _requireLowercase,
            requireDigit: _requireDigit,
            requireSymbol: _requireSymbol,
            disallowCommon: _disallowCommon,
          ),
        );
      } on ArgumentError catch (exception) {
        error = '${exception.message}';
      }
    }
    final reportText = report == null ? '' : formatPasswordPolicyReport(report);
    return Scaffold(
      appBar: AppBar(title: const Text('Password Policy Checker')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text(
            'Check a password against configurable length, character-class, '
            'and common-password policy rules.',
            style: theme.textTheme.bodyMedium,
          ),
          const SizedBox(height: 16),
          TextField(
            controller: _passwordController,
            obscureText: _obscure,
            onChanged: (_) => setState(() {}),
            decoration: InputDecoration(
              labelText: 'Password',
              border: const OutlineInputBorder(),
              suffixIcon: IconButton(
                tooltip: _obscure ? 'Show password' : 'Hide password',
                onPressed: () => setState(() => _obscure = !_obscure),
                icon: Icon(_obscure ? Icons.visibility : Icons.visibility_off),
              ),
            ),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _minLengthController,
            keyboardType: TextInputType.number,
            onChanged: (_) => setState(() {}),
            decoration: const InputDecoration(
              labelText: 'Minimum length',
              border: OutlineInputBorder(),
            ),
          ),
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            title: const Text('Require uppercase letter'),
            value: _requireUppercase,
            onChanged: (value) => setState(() => _requireUppercase = value),
          ),
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            title: const Text('Require lowercase letter'),
            value: _requireLowercase,
            onChanged: (value) => setState(() => _requireLowercase = value),
          ),
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            title: const Text('Require digit'),
            value: _requireDigit,
            onChanged: (value) => setState(() => _requireDigit = value),
          ),
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            title: const Text('Require symbol'),
            value: _requireSymbol,
            onChanged: (value) => setState(() => _requireSymbol = value),
          ),
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            title: const Text('Block common passwords'),
            value: _disallowCommon,
            onChanged: (value) => setState(() => _disallowCommon = value),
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
          if (report != null) ...[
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
                            'Policy checks',
                            style: theme.textTheme.titleSmall?.copyWith(
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                        CopyButton(text: reportText, label: 'Report'),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Text(
                      '${report.status} · ${report.passedCount}/${report.checks.length} passed',
                      style: theme.textTheme.titleSmall?.copyWith(
                        color: report.allPassed
                            ? Colors.green
                            : theme.colorScheme.error,
                      ),
                    ),
                    const SizedBox(height: 8),
                    for (final check in report.checks)
                      Padding(
                        padding: const EdgeInsets.symmetric(vertical: 4),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Icon(
                              check.passed
                                  ? Icons.check_circle_outline
                                  : Icons.cancel_outlined,
                              size: 20,
                              color: check.passed
                                  ? Colors.green
                                  : theme.colorScheme.error,
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    check.title,
                                    style: theme.textTheme.bodyMedium?.copyWith(
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                  Text(
                                    check.detail,
                                    style: theme.textTheme.bodySmall,
                                  ),
                                ],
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
              info: [
                report.status,
                '${report.passedCount}/${report.checks.length} checks',
              ],
            ),
          ],
        ],
      ),
    );
  }
}
