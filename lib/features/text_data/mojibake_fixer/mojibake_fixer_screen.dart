import 'dart:convert';

import 'package:flutter/material.dart';

import '../../../core/widgets/shared_widgets.dart';

enum MojibakeEncoding { windows1252, latin1 }

String mojibakeEncodingLabel(MojibakeEncoding encoding) {
  return switch (encoding) {
    MojibakeEncoding.windows1252 => 'Windows-1252',
    MojibakeEncoding.latin1 => 'ISO-8859-1',
  };
}

const Map<int, int> _cp1252Reverse = {
  0x20AC: 0x80, // €
  0x201A: 0x82, // ‚
  0x0192: 0x83, // ƒ
  0x201E: 0x84, // „
  0x2026: 0x85, // …
  0x2020: 0x86, // †
  0x2021: 0x87, // ‡
  0x02C6: 0x88, // ˆ
  0x2030: 0x89, // ‰
  0x0160: 0x8A, // Š
  0x2039: 0x8B, // ‹
  0x0152: 0x8C, // Œ
  0x017D: 0x8E, // Ž
  0x2018: 0x91, // ‘
  0x2019: 0x92, // ’
  0x201C: 0x93, // “
  0x201D: 0x94, // ”
  0x2022: 0x95, // •
  0x2013: 0x96, // –
  0x2014: 0x97, // —
  0x02DC: 0x98, // ˜
  0x2122: 0x99, // ™
  0x0161: 0x9A, // š
  0x203A: 0x9B, // ›
  0x0153: 0x9C, // œ
  0x017E: 0x9E, // ž
  0x0178: 0x9F, // Ÿ
};

int? _charToByte(int rune, MojibakeEncoding encoding) {
  if (encoding == MojibakeEncoding.latin1) {
    return rune <= 0xFF ? rune : null;
  }
  if (rune <= 0xFF) return rune;
  return _cp1252Reverse[rune];
}

class MojibakeFixResult {
  const MojibakeFixResult({
    required this.original,
    required this.repaired,
    required this.passes,
    required this.encoding,
  });

  final String original;
  final String repaired;
  final int passes;
  final MojibakeEncoding? encoding;

  bool get changed => repaired != original;
}

String? _repairOnce(String input, MojibakeEncoding encoding) {
  if (input.isEmpty) return null;
  final bytes = <int>[];
  for (final rune in input.runes) {
    final byte = _charToByte(rune, encoding);
    if (byte == null) return null;
    bytes.add(byte);
  }
  final String decoded;
  try {
    decoded = utf8.decode(bytes);
  } on FormatException {
    return null;
  }
  final candidate = decoded.startsWith('\uFEFF')
      ? decoded.substring(1)
      : decoded;
  if (candidate == input) return null;
  return candidate;
}

/// Repairs mojibake using a specific legacy single-byte encoding.
MojibakeFixResult fixMojibake(
  String input, {
  MojibakeEncoding encoding = MojibakeEncoding.windows1252,
  int maxPasses = 3,
}) {
  if (input.length > 500000) {
    throw ArgumentError('Mojibake input must be at most 500000 characters.');
  }
  if (maxPasses < 1 || maxPasses > 10) {
    throw ArgumentError('maxPasses must be between 1 and 10.');
  }
  var current = input;
  var passes = 0;
  for (var index = 0; index < maxPasses; index++) {
    final next = _repairOnce(current, encoding);
    if (next == null) break;
    current = next;
    passes++;
  }
  return MojibakeFixResult(
    original: input,
    repaired: current,
    passes: passes,
    encoding: passes > 0 ? encoding : null,
  );
}

/// Repairs mojibake by trying Windows-1252 then ISO-8859-1 per pass.
MojibakeFixResult autoFixMojibake(String input, {int maxPasses = 3}) {
  if (input.length > 500000) {
    throw ArgumentError('Mojibake input must be at most 500000 characters.');
  }
  if (maxPasses < 1 || maxPasses > 10) {
    throw ArgumentError('maxPasses must be between 1 and 10.');
  }
  var current = input;
  var passes = 0;
  MojibakeEncoding? used;
  for (var index = 0; index < maxPasses; index++) {
    final windows = _repairOnce(current, MojibakeEncoding.windows1252);
    final latin = _repairOnce(current, MojibakeEncoding.latin1);
    if (windows != null) {
      current = windows;
      used = MojibakeEncoding.windows1252;
      passes++;
    } else if (latin != null) {
      current = latin;
      used = MojibakeEncoding.latin1;
      passes++;
    } else {
      break;
    }
  }
  return MojibakeFixResult(
    original: input,
    repaired: current,
    passes: passes,
    encoding: passes > 0 ? used : null,
  );
}

class MojibakeFixerScreen extends StatefulWidget {
  const MojibakeFixerScreen({super.key});

  @override
  State<MojibakeFixerScreen> createState() => _MojibakeFixerScreenState();
}

class _MojibakeFixerScreenState extends State<MojibakeFixerScreen> {
  final _controller = TextEditingController(text: 'Itâ€™s a cafÃ© â€” naÃ¯ve');
  String _mode = 'auto';

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    MojibakeFixResult? result;
    var error = '';
    final input = _controller.text;
    if (input.isNotEmpty) {
      try {
        result = switch (_mode) {
          'windows1252' => fixMojibake(
            input,
            encoding: MojibakeEncoding.windows1252,
          ),
          'latin1' => fixMojibake(input, encoding: MojibakeEncoding.latin1),
          _ => autoFixMojibake(input),
        };
      } on ArgumentError catch (caught) {
        error = '${caught.message}';
      }
    }
    return Scaffold(
      appBar: AppBar(title: const Text('Mojibake Fixer')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text(
            'Repair text that was originally UTF-8 but was decoded as '
            'Windows-1252 or ISO-8859-1, including repeated encoding damage.',
            style: theme.textTheme.bodyMedium,
          ),
          const SizedBox(height: 16),
          DropdownButtonFormField<String>(
            initialValue: _mode,
            isExpanded: true,
            decoration: const InputDecoration(
              labelText: 'Decoding charset',
              border: OutlineInputBorder(),
            ),
            items: const [
              DropdownMenuItem(
                value: 'auto',
                child: Text('Auto detect (Windows-1252 / ISO-8859-1)'),
              ),
              DropdownMenuItem(
                value: 'windows1252',
                child: Text('Windows-1252'),
              ),
              DropdownMenuItem(value: 'latin1', child: Text('ISO-8859-1')),
            ],
            onChanged: (value) => setState(() => _mode = value ?? 'auto'),
          ),
          const SizedBox(height: 16),
          TextField(
            controller: _controller,
            minLines: 4,
            maxLines: 10,
            onChanged: (_) => setState(() {}),
            style: const TextStyle(fontFamily: 'monospace'),
            decoration: const InputDecoration(
              labelText: 'Mojibake text',
              helperText: 'Text containing sequences such as Ã©, â€™, or ðŸ.',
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
                          'Repaired text',
                          style: theme.textTheme.titleSmall?.copyWith(
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                      CopyButton(text: result?.repaired ?? ''),
                    ],
                  ),
                  const SizedBox(height: 8),
                  if (result != null) ...[
                    _detailRow(
                      theme,
                      'Status',
                      result.changed ? 'Repaired' : 'No mojibake detected',
                    ),
                    _detailRow(theme, 'Repair passes', '${result.passes}'),
                    _detailRow(
                      theme,
                      'Detected encoding',
                      result.encoding == null
                          ? '—'
                          : mojibakeEncodingLabel(result.encoding!),
                    ),
                    const SizedBox(height: 8),
                    ThemedCodeEditor(
                      initialValue: result.repaired,
                      onChanged: (_) {},
                      readOnly: true,
                      minLines: 4,
                      maxLines: 12,
                    ),
                  ] else
                    Text(
                      'Enter mojibake text to repair.',
                      style: theme.textTheme.bodyMedium,
                    ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _detailRow(ThemeData theme, String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 3),
      child: Row(
        children: [
          SizedBox(
            width: 150,
            child: Text(
              label,
              style: theme.textTheme.bodySmall?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
          ),
          Expanded(
            child: Text(
              value,
              style: theme.textTheme.bodyMedium?.copyWith(
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
