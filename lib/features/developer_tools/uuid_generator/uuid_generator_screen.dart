import 'dart:math';

import 'package:flutter/material.dart';

import '../../../core/widgets/shared_widgets.dart';

class UuidGeneratorScreen extends StatefulWidget {
  const UuidGeneratorScreen({super.key});

  @override
  State<UuidGeneratorScreen> createState() => _UuidGeneratorScreenState();
}

class _UuidGeneratorScreenState extends State<UuidGeneratorScreen> {
  final Random _random = Random.secure();
  String _selected = '';
  List<String> _generated = [];
  int _count = 1;
  String _version = 'v4';
  bool _uppercase = false;
  bool _nohyphens = false;

  static const int _gregorianEpoch100ns = 122192928000000000;

  List<int> _randomBytes(int length) =>
      List<int>.generate(length, (_) => _random.nextInt(256));

  String _format(List<int> bytes) {
    String hex(int start, int end) => bytes
        .sublist(start, end)
        .map((b) => b.toRadixString(16).padLeft(2, '0'))
        .join();
    final raw =
        '${hex(0, 4)}-${hex(4, 6)}-${hex(6, 8)}-${hex(8, 10)}-${hex(10, 16)}';
    return _nohyphens ? raw.replaceAll('-', '') : raw;
  }

  String _generateUuid() {
    final bytes = _randomBytes(16);
    switch (_version) {
      case 'v1':
        final time100ns =
            DateTime.now().toUtc().microsecondsSinceEpoch * 10 +
            _gregorianEpoch100ns;
        // time_low (32 bits)
        bytes[0] = (time100ns >> 24) & 0xff;
        bytes[1] = (time100ns >> 16) & 0xff;
        bytes[2] = (time100ns >> 8) & 0xff;
        bytes[3] = time100ns & 0xff;
        // time_mid (16 bits)
        bytes[4] = (time100ns >> 40) & 0xff;
        bytes[5] = (time100ns >> 32) & 0xff;
        // time_hi_and_version (12 bits time_hi + version 1)
        bytes[6] = 0x10 | ((time100ns >> 56) & 0x0f);
        bytes[7] = (time100ns >> 48) & 0xff;
        // clock_seq_hi_and_reserved (variant 10) + clock_seq_low
        bytes[8] = (bytes[8] & 0x3f) | 0x80;
        // node: random multicast node id (lowest bit of first octet set)
        bytes[10] = bytes[10] | 0x01;
        break;
      case 'v7':
        final millis = DateTime.now().toUtc().millisecondsSinceEpoch;
        bytes[0] = (millis >> 40) & 0xff;
        bytes[1] = (millis >> 32) & 0xff;
        bytes[2] = (millis >> 24) & 0xff;
        bytes[3] = (millis >> 16) & 0xff;
        bytes[4] = (millis >> 8) & 0xff;
        bytes[5] = millis & 0xff;
        bytes[6] = (bytes[6] & 0x0f) | 0x70;
        bytes[8] = (bytes[8] & 0x3f) | 0x80;
        break;
      default:
        // Version 4: random.
        bytes[6] = (bytes[6] & 0x0f) | 0x40;
        bytes[8] = (bytes[8] & 0x3f) | 0x80;
        break;
    }

    var uuid = _format(bytes);
    if (_uppercase) uuid = uuid.toUpperCase();
    return uuid;
  }

  void _generate() {
    final count = _count.clamp(1, 1000).toInt();
    final list = [for (var i = 0; i < count; i++) _generateUuid()];
    setState(() {
      _generated = list;
      _selected = list.join('\n');
    });
  }

  @override
  void initState() {
    super.initState();
    _generate();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(
        title: const Text('UUID Generator'),
        actions: [CopyButton(text: _selected, label: 'Copy All')],
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: DropdownButtonFormField<String>(
                        initialValue: _version,
                        decoration: const InputDecoration(
                          labelText: 'Version',
                          border: OutlineInputBorder(),
                        ),
                        items: const [
                          DropdownMenuItem(
                            value: 'v1',
                            child: Text('v1 — time based'),
                          ),
                          DropdownMenuItem(
                            value: 'v4',
                            child: Text('v4 — random'),
                          ),
                          DropdownMenuItem(
                            value: 'v7',
                            child: Text('v7 — Unix time ordered'),
                          ),
                        ],
                        onChanged: (value) {
                          if (value == null) return;
                          setState(() => _version = value);
                          _generate();
                        },
                      ),
                    ),
                    const SizedBox(width: 12),
                    FilledButton(
                      onPressed: _generate,
                      child: const Text('Generate'),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Text(
                  'Count',
                  style: theme.textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
                Row(
                  children: [
                    Expanded(
                      child: Slider(
                        value: _count.toDouble(),
                        min: 1,
                        max: 1000,
                        divisions: 999,
                        label: '$_count',
                        onChanged: (value) =>
                            setState(() => _count = value.round()),
                        onChangeEnd: (_) => _generate(),
                      ),
                    ),
                    SizedBox(
                      width: 48,
                      child: Text('$_count', textAlign: TextAlign.end),
                    ),
                  ],
                ),
                const SizedBox(height: 4),
                Row(
                  children: [
                    Expanded(
                      child: CheckboxListTile.adaptive(
                        contentPadding: EdgeInsets.zero,
                        title: const Text('Uppercase'),
                        value: _uppercase,
                        onChanged: (value) => setState(() {
                          _uppercase = value ?? false;
                          _generate();
                        }),
                      ),
                    ),
                    Expanded(
                      child: CheckboxListTile.adaptive(
                        contentPadding: EdgeInsets.zero,
                        title: const Text('No hyphens'),
                        value: _nohyphens,
                        onChanged: (value) => setState(() {
                          _nohyphens = value ?? false;
                          _generate();
                        }),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          Expanded(
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: ThemedCodeEditor(
                initialValue: _selected,
                onChanged: (_) {},
                readOnly: true,
                hint: 'Generated UUIDs will appear here',
                minLines: 10,
              ),
            ),
          ),
          ToolStatusBar(
            info: [
              '${_generated.length} UUIDs generated',
              _version.toUpperCase(),
              _nohyphens ? 'No hyphens' : 'Hyphenated',
            ],
          ),
        ],
      ),
    );
  }
}
