import 'package:flutter/material.dart';

import '../../../core/widgets/shared_widgets.dart';

class ChmodMode {
  const ChmodMode({
    required this.special,
    required this.owner,
    required this.group,
    required this.others,
  });

  final int special;
  final int owner;
  final int group;
  final int others;

  bool get setuid => (special & 4) != 0;
  bool get setgid => (special & 2) != 0;
  bool get sticky => (special & 1) != 0;

  String get octal =>
      special == 0 ? '$owner$group$others' : '$special$owner$group$others';

  String _rwx(int bits) =>
      '${(bits & 4) != 0 ? 'r' : '-'}${(bits & 2) != 0 ? 'w' : '-'}';

  String get symbolic {
    final ownerExec = (owner & 1) != 0;
    final groupExec = (group & 1) != 0;
    final otherExec = (others & 1) != 0;
    final ownerSpecial = setuid
        ? (ownerExec ? 's' : 'S')
        : (ownerExec ? 'x' : '-');
    final groupSpecial = setgid
        ? (groupExec ? 's' : 'S')
        : (groupExec ? 'x' : '-');
    final otherSpecial = sticky
        ? (otherExec ? 't' : 'T')
        : (otherExec ? 'x' : '-');
    return '${_rwx(owner)}$ownerSpecial'
        '${_rwx(group)}$groupSpecial'
        '${_rwx(others)}$otherSpecial';
  }

  String get lsSymbolic => '-$symbolic';

  String get command => 'chmod $octal file';

  String get specialLabel {
    final labels = [
      if (setuid) 'setuid',
      if (setgid) 'setgid',
      if (sticky) 'sticky',
    ];
    return labels.isEmpty ? 'None' : labels.join(', ');
  }

  String get report => [
    'Octal: $octal',
    'Symbolic: $symbolic',
    'ls format: $lsSymbolic',
    'Command: $command',
    'Special bits: $specialLabel',
    'Owner: ${permissionBitsLabel(owner)}',
    'Group: ${permissionBitsLabel(group)}',
    'Others: ${permissionBitsLabel(others)}',
  ].join('\n');
}

String permissionBitsLabel(int bits) {
  final parts = [
    if ((bits & 4) != 0) 'read',
    if ((bits & 2) != 0) 'write',
    if ((bits & 1) != 0) 'execute',
  ];
  return parts.isEmpty ? 'none' : parts.join(', ');
}

ChmodMode parseChmodMode(String input) {
  var cleaned = input.trim();
  if (cleaned.toLowerCase().startsWith('chmod ')) {
    final parts = cleaned.split(RegExp(r'\s+'));
    if (parts.length >= 2) cleaned = parts[1];
  }
  if (cleaned.isEmpty) {
    throw const FormatException('Enter an octal or symbolic mode.');
  }
  if (RegExp(r'^[0-7]{3,4}$').hasMatch(cleaned)) {
    final digits = cleaned.split('').map(int.parse).toList();
    if (digits.length == 4) {
      return ChmodMode(
        special: digits[0],
        owner: digits[1],
        group: digits[2],
        others: digits[3],
      );
    }
    return ChmodMode(
      special: 0,
      owner: digits[0],
      group: digits[1],
      others: digits[2],
    );
  }
  var symbolic = cleaned;
  if (symbolic.length == 10 && '-dlbcps'.contains(symbolic[0])) {
    symbolic = symbolic.substring(1);
  }
  if (symbolic.length != 9) {
    throw FormatException(
      'Invalid mode "$cleaned". Use 3–4 octal digits or a 9-character symbolic mode.',
    );
  }
  var special = 0;
  int parseTriplet(String triplet, String who) {
    final read = triplet[0];
    final write = triplet[1];
    final exec = triplet[2];
    if ((read != 'r' && read != '-') || (write != 'w' && write != '-')) {
      throw FormatException('Invalid symbolic mode "$cleaned".');
    }
    var bits = 0;
    if (read == 'r') bits |= 4;
    if (write == 'w') bits |= 2;
    switch (who) {
      case 'owner':
        if (exec == 'x') {
          bits |= 1;
        } else if (exec == 's') {
          bits |= 1;
          special |= 4;
        } else if (exec == 'S') {
          special |= 4;
        } else if (exec != '-') {
          throw FormatException('Invalid symbolic mode "$cleaned".');
        }
        break;
      case 'group':
        if (exec == 'x') {
          bits |= 1;
        } else if (exec == 's') {
          bits |= 1;
          special |= 2;
        } else if (exec == 'S') {
          special |= 2;
        } else if (exec != '-') {
          throw FormatException('Invalid symbolic mode "$cleaned".');
        }
        break;
      case 'others':
        if (exec == 'x') {
          bits |= 1;
        } else if (exec == 't') {
          bits |= 1;
          special |= 1;
        } else if (exec == 'T') {
          special |= 1;
        } else if (exec != '-') {
          throw FormatException('Invalid symbolic mode "$cleaned".');
        }
        break;
    }
    return bits;
  }

  final owner = parseTriplet(symbolic.substring(0, 3), 'owner');
  final group = parseTriplet(symbolic.substring(3, 6), 'group');
  final others = parseTriplet(symbolic.substring(6, 9), 'others');
  return ChmodMode(
    special: special,
    owner: owner,
    group: group,
    others: others,
  );
}

class ChmodCalculatorScreen extends StatefulWidget {
  const ChmodCalculatorScreen({super.key});

  @override
  State<ChmodCalculatorScreen> createState() => _ChmodCalculatorScreenState();
}

class _ChmodCalculatorScreenState extends State<ChmodCalculatorScreen> {
  late final TextEditingController _controller;
  int _special = 0;
  int _owner = 7;
  int _group = 5;
  int _others = 5;
  String _error = '';

  @override
  void initState() {
    super.initState();
    _controller = TextEditingController(text: '755');
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  ChmodMode get _mode => ChmodMode(
    special: _special,
    owner: _owner,
    group: _group,
    others: _others,
  );

  void _onInputChanged(String value) {
    if (value.trim().isEmpty) {
      setState(() => _error = '');
      return;
    }
    try {
      final parsed = parseChmodMode(value);
      setState(() {
        _special = parsed.special;
        _owner = parsed.owner;
        _group = parsed.group;
        _others = parsed.others;
        _error = '';
      });
    } on FormatException catch (error) {
      setState(() => _error = error.message);
    }
  }

  void _updateBits({int? special, int? owner, int? group, int? others}) {
    setState(() {
      if (special != null) _special = special;
      if (owner != null) _owner = owner;
      if (group != null) _group = group;
      if (others != null) _others = others;
      _controller.text = _mode.octal;
      _error = '';
    });
  }

  void _toggleEntity(String who, int bit) {
    switch (who) {
      case 'owner':
        _updateBits(owner: _owner ^ bit);
        break;
      case 'group':
        _updateBits(group: _group ^ bit);
        break;
      case 'others':
        _updateBits(others: _others ^ bit);
        break;
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final showResult = _controller.text.trim().isNotEmpty && _error.isEmpty;
    final mode = _mode;
    return Scaffold(
      appBar: AppBar(
        title: const Text('Chmod Calculator'),
        actions: [if (showResult) CopyButton(text: mode.report, label: 'Mode')],
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text(
            'Convert between octal modes, symbolic rwx permissions, ls-style '
            'strings, and chmod commands.',
            style: theme.textTheme.bodyMedium,
          ),
          const SizedBox(height: 16),
          TextField(
            controller: _controller,
            onChanged: _onInputChanged,
            decoration: const InputDecoration(
              labelText: 'Octal or symbolic mode',
              hintText: '755, 0644, 4755, or rwxr-xr-x',
              helperText:
                  'Accepts 3–4 digit octal, symbolic rwx strings, and chmod commands.',
              border: OutlineInputBorder(),
            ),
          ),
          if (_error.isNotEmpty) ...[
            const SizedBox(height: 12),
            Text(
              _error,
              style: theme.textTheme.bodySmall?.copyWith(color: Colors.red),
            ),
          ],
          const SizedBox(height: 16),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Permissions', style: theme.textTheme.titleSmall),
                  const SizedBox(height: 8),
                  _PermissionRow(
                    label: 'Owner',
                    bits: _owner,
                    onToggle: (bit) => _toggleEntity('owner', bit),
                  ),
                  _PermissionRow(
                    label: 'Group',
                    bits: _group,
                    onToggle: (bit) => _toggleEntity('group', bit),
                  ),
                  _PermissionRow(
                    label: 'Others',
                    bits: _others,
                    onToggle: (bit) => _toggleEntity('others', bit),
                  ),
                  const SizedBox(height: 10),
                  Text('Special bits', style: theme.textTheme.labelLarge),
                  const SizedBox(height: 6),
                  Wrap(
                    spacing: 8,
                    runSpacing: 6,
                    children: [
                      FilterChip(
                        label: const Text('Setuid'),
                        selected: mode.setuid,
                        onSelected: (_) => _updateBits(special: _special ^ 4),
                      ),
                      FilterChip(
                        label: const Text('Setgid'),
                        selected: mode.setgid,
                        onSelected: (_) => _updateBits(special: _special ^ 2),
                      ),
                      FilterChip(
                        label: const Text('Sticky'),
                        selected: mode.sticky,
                        onSelected: (_) => _updateBits(special: _special ^ 1),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
          if (showResult) ...[
            const SizedBox(height: 16),
            Card(
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: Column(
                  children: [
                    _ResultRow(label: 'Octal', value: mode.octal),
                    _ResultRow(label: 'Symbolic', value: mode.symbolic),
                    _ResultRow(label: 'ls format', value: mode.lsSymbolic),
                    _ResultRow(label: 'Command', value: mode.command),
                    _ResultRow(label: 'Special bits', value: mode.specialLabel),
                    _ResultRow(
                      label: 'Owner',
                      value: permissionBitsLabel(mode.owner),
                    ),
                    _ResultRow(
                      label: 'Group',
                      value: permissionBitsLabel(mode.group),
                    ),
                    _ResultRow(
                      label: 'Others',
                      value: permissionBitsLabel(mode.others),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _PermissionRow extends StatelessWidget {
  const _PermissionRow({
    required this.label,
    required this.bits,
    required this.onToggle,
  });

  final String label;
  final int bits;
  final ValueChanged<int> onToggle;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 3),
      child: Row(
        children: [
          SizedBox(width: 64, child: Text(label)),
          Expanded(
            child: Wrap(
              spacing: 6,
              runSpacing: 4,
              children: [
                FilterChip(
                  label: const Text('Read'),
                  selected: (bits & 4) != 0,
                  onSelected: (_) => onToggle(4),
                ),
                FilterChip(
                  label: const Text('Write'),
                  selected: (bits & 2) != 0,
                  onSelected: (_) => onToggle(2),
                ),
                FilterChip(
                  label: const Text('Execute'),
                  selected: (bits & 1) != 0,
                  onSelected: (_) => onToggle(1),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _ResultRow extends StatelessWidget {
  const _ResultRow({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 100,
            child: Text(
              label,
              style: theme.textTheme.bodySmall?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
          ),
          Expanded(child: SelectableText(value)),
        ],
      ),
    );
  }
}
