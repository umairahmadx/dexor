import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../../core/widgets/shared_widgets.dart';

/// Excludes ambiguous characters: 0, O, 1, and I.
const recoveryCodeAlphabet = 'ABCDEFGHJKLMNPQRSTUVWXYZ23456789';

class RecoveryCodeOptions {
  const RecoveryCodeOptions({
    this.count = 8,
    this.groups = 4,
    this.groupLength = 4,
    this.separator = '-',
  });

  final int count;
  final int groups;
  final int groupLength;
  final String separator;

  void validate() {
    if (count < 1 || count > 50) {
      throw ArgumentError('Count must be between 1 and 50.');
    }
    if (groups < 1 || groups > 8) {
      throw ArgumentError('Groups must be between 1 and 8.');
    }
    if (groupLength < 2 || groupLength > 8) {
      throw ArgumentError('Group length must be between 2 and 8.');
    }
    if (separator.length > 3) {
      throw ArgumentError('Separator must be 3 characters or fewer.');
    }
  }
}

/// Generates one grouped recovery code using a cryptographically secure RNG
/// unless a testable [random] source is provided.
String generateRecoveryCode({
  int groups = 4,
  int groupLength = 4,
  String separator = '-',
  math.Random? random,
}) {
  RecoveryCodeOptions(
    count: 1,
    groups: groups,
    groupLength: groupLength,
    separator: separator,
  ).validate();
  final rng = random ?? math.Random.secure();
  final output = StringBuffer();
  for (var group = 0; group < groups; group++) {
    if (group > 0) output.write(separator);
    for (var index = 0; index < groupLength; index++) {
      output.write(
        recoveryCodeAlphabet[rng.nextInt(recoveryCodeAlphabet.length)],
      );
    }
  }
  return output.toString();
}

List<String> generateRecoveryCodes({
  RecoveryCodeOptions options = const RecoveryCodeOptions(),
  math.Random? random,
}) {
  options.validate();
  final rng = random ?? math.Random.secure();
  final codes = <String>{};
  while (codes.length < options.count) {
    codes.add(
      generateRecoveryCode(
        groups: options.groups,
        groupLength: options.groupLength,
        separator: options.separator,
        random: rng,
      ),
    );
  }
  return List<String>.unmodifiable(codes);
}

String formatRecoveryCodes(List<String> codes) => codes.join('\n');

class RecoveryCodesScreen extends StatefulWidget {
  const RecoveryCodesScreen({super.key});

  @override
  State<RecoveryCodesScreen> createState() => _RecoveryCodesScreenState();
}

class _RecoveryCodesScreenState extends State<RecoveryCodesScreen> {
  final _countController = TextEditingController(text: '8');
  final _groupsController = TextEditingController(text: '4');
  final _groupLengthController = TextEditingController(text: '4');
  final _separatorController = TextEditingController(text: '-');
  List<String> _codes = const [];
  String _error = '';

  @override
  void initState() {
    super.initState();
    _codes = generateRecoveryCodes();
  }

  @override
  void dispose() {
    _countController.dispose();
    _groupsController.dispose();
    _groupLengthController.dispose();
    _separatorController.dispose();
    super.dispose();
  }

  void _generate() {
    final count = int.tryParse(_countController.text.trim());
    final groups = int.tryParse(_groupsController.text.trim());
    final groupLength = int.tryParse(_groupLengthController.text.trim());
    if (count == null || groups == null || groupLength == null) {
      setState(
        () => _error = 'Enter whole numbers for count, groups, and length.',
      );
      return;
    }
    final options = RecoveryCodeOptions(
      count: count,
      groups: groups,
      groupLength: groupLength,
      separator: _separatorController.text,
    );
    try {
      options.validate();
      final codes = generateRecoveryCodes(options: options);
      setState(() {
        _codes = codes;
        _error = '';
      });
    } on ArgumentError catch (error) {
      setState(() => _error = '${error.message}');
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final formatted = formatRecoveryCodes(_codes);
    return Scaffold(
      appBar: AppBar(title: const Text('Recovery Code Generator')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text(
            'Generate grouped backup recovery codes from an unambiguous '
            '32-character alphabet that excludes 0, O, 1, and I.',
            style: theme.textTheme.bodyMedium,
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(
                child: TextField(
                  controller: _countController,
                  keyboardType: TextInputType.number,
                  onChanged: (_) {
                    if (_error.isNotEmpty) setState(() => _error = '');
                  },
                  decoration: const InputDecoration(
                    labelText: 'Count',
                    helperText: '1–50',
                    border: OutlineInputBorder(),
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: TextField(
                  controller: _groupsController,
                  keyboardType: TextInputType.number,
                  onChanged: (_) {
                    if (_error.isNotEmpty) setState(() => _error = '');
                  },
                  decoration: const InputDecoration(
                    labelText: 'Groups',
                    helperText: '1–8',
                    border: OutlineInputBorder(),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: TextField(
                  controller: _groupLengthController,
                  keyboardType: TextInputType.number,
                  onChanged: (_) {
                    if (_error.isNotEmpty) setState(() => _error = '');
                  },
                  decoration: const InputDecoration(
                    labelText: 'Group length',
                    helperText: '2–8',
                    border: OutlineInputBorder(),
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: TextField(
                  controller: _separatorController,
                  onChanged: (_) {
                    if (_error.isNotEmpty) setState(() => _error = '');
                  },
                  decoration: const InputDecoration(
                    labelText: 'Separator',
                    helperText: 'Up to 3 chars; blank for none',
                    border: OutlineInputBorder(),
                  ),
                ),
              ),
            ],
          ),
          if (_error.isNotEmpty) ...[
            const SizedBox(height: 12),
            Text(
              _error,
              style: theme.textTheme.bodySmall?.copyWith(
                color: theme.colorScheme.error,
              ),
            ),
          ],
          const SizedBox(height: 16),
          FilledButton.icon(
            onPressed: _generate,
            icon: const Icon(Icons.autorenew),
            label: const Text('Generate Codes'),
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
                          'Recovery codes',
                          style: theme.textTheme.titleSmall?.copyWith(
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                      CopyButton(text: formatted, label: 'Codes'),
                    ],
                  ),
                  const SizedBox(height: 8),
                  ThemedCodeEditor(
                    initialValue: formatted,
                    onChanged: (_) {},
                    readOnly: true,
                    minLines: 8,
                    maxLines: 16,
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),
          ToolStatusBar(
            info: ['${_codes.length} code(s)', '32-character alphabet'],
          ),
        ],
      ),
    );
  }
}
