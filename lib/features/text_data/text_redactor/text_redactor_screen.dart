import 'package:flutter/material.dart';

import '../../../core/widgets/shared_widgets.dart';

enum TextRedactionCategory { email, url, ipv4, phone, creditCard, uuid }

extension TextRedactionCategoryInfo on TextRedactionCategory {
  String get label => switch (this) {
    TextRedactionCategory.email => 'Emails',
    TextRedactionCategory.url => 'URLs',
    TextRedactionCategory.ipv4 => 'IPv4 addresses',
    TextRedactionCategory.phone => 'Phone numbers',
    TextRedactionCategory.creditCard => 'Credit cards',
    TextRedactionCategory.uuid => 'UUIDs',
  };

  String get placeholder => switch (this) {
    TextRedactionCategory.email => '[EMAIL]',
    TextRedactionCategory.url => '[URL]',
    TextRedactionCategory.ipv4 => '[IP]',
    TextRedactionCategory.phone => '[PHONE]',
    TextRedactionCategory.creditCard => '[CARD]',
    TextRedactionCategory.uuid => '[UUID]',
  };
}

enum TextRedactionStyle { labeled, generic, masked }

extension TextRedactionStyleLabel on TextRedactionStyle {
  String get label => switch (this) {
    TextRedactionStyle.labeled => 'Labeled placeholders',
    TextRedactionStyle.generic => 'Generic [REDACTED]',
    TextRedactionStyle.masked => 'Mask with asterisks',
  };
}

class TextRedactorOptions {
  const TextRedactorOptions({
    this.redactEmails = true,
    this.redactUrls = true,
    this.redactIpv4 = true,
    this.redactPhones = true,
    this.redactCreditCards = true,
    this.redactUuids = true,
    this.style = TextRedactionStyle.labeled,
  });

  final bool redactEmails;
  final bool redactUrls;
  final bool redactIpv4;
  final bool redactPhones;
  final bool redactCreditCards;
  final bool redactUuids;
  final TextRedactionStyle style;
}

class TextRedactionResult {
  const TextRedactionResult({required this.output, required this.counts});

  final String output;
  final Map<TextRedactionCategory, int> counts;

  int get totalRedactions =>
      counts.values.fold<int>(0, (sum, count) => sum + count);

  int countFor(TextRedactionCategory category) => counts[category] ?? 0;

  String get report => [
    'Total redactions: $totalRedactions',
    for (final category in TextRedactionCategory.values)
      '${category.label}: ${countFor(category)}',
  ].join('\n');
}

class _RedactionCandidate {
  const _RedactionCandidate(this.start, this.end, this.category);

  final int start;
  final int end;
  final TextRedactionCategory category;
}

final _emailPattern = RegExp(
  r'[A-Za-z0-9._%+-]+@[A-Za-z0-9.-]+\.[A-Za-z]{2,}',
  caseSensitive: false,
);
final _urlPattern = RegExp(
  r'(?:https?://|ftp://|www\.)[^\s<>"\)\]]+',
  caseSensitive: false,
);
final _ipv4Pattern = RegExp(
  r'\b(?:(?:25[0-5]|2[0-4]\d|1\d\d|[1-9]?\d)\.){3}'
  r'(?:25[0-5]|2[0-4]\d|1\d\d|[1-9]?\d)\b',
);
final _uuidPattern = RegExp(
  r'\b[0-9a-fA-F]{8}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-'
  r'[0-9a-fA-F]{4}-[0-9a-fA-F]{12}\b',
);
final _cardPattern = RegExp(r'\b(?:\d[ -]?){12,18}\d\b');
final _phonePattern = RegExp(
  r'(?:\+\d[\d .()\-]{6,18}\d'
  r'|\(\d{2,4}\)[\s.\-]?\d{3,4}[\s.\-]?\d{3,4}'
  r'|\b\d{3}[\s.\-]\d{3}[\s.\-]\d{4}\b)',
);

bool _luhnValid(String digits) {
  var sum = 0;
  var doubleNext = false;
  for (var index = digits.length - 1; index >= 0; index--) {
    var digit = int.parse(digits[index]);
    if (doubleNext) {
      digit *= 2;
      if (digit > 9) digit -= 9;
    }
    sum += digit;
    doubleNext = !doubleNext;
  }
  return digits.length >= 13 && sum % 10 == 0;
}

TextRedactionResult redactText(
  String input, {
  TextRedactorOptions options = const TextRedactorOptions(),
}) {
  final counts = {
    for (final category in TextRedactionCategory.values) category: 0,
  };
  if (input.isEmpty) {
    return TextRedactionResult(output: '', counts: counts);
  }
  final candidates = <_RedactionCandidate>[];
  void addMatches(
    TextRedactionCategory category,
    RegExp pattern, {
    bool Function(Match match)? accept,
    int Function(Match match)? endOf,
  }) {
    for (final match in pattern.allMatches(input)) {
      if (accept != null && !accept(match)) continue;
      final end = endOf == null ? match.end : endOf(match);
      if (end > match.start) {
        candidates.add(_RedactionCandidate(match.start, end, category));
      }
    }
  }

  if (options.redactEmails) {
    addMatches(TextRedactionCategory.email, _emailPattern);
  }
  if (options.redactUrls) {
    addMatches(
      TextRedactionCategory.url,
      _urlPattern,
      endOf: (match) {
        var end = match.end;
        while (end > match.start && '.,;:!?'.contains(input[end - 1])) {
          end--;
        }
        return end;
      },
    );
  }
  if (options.redactIpv4) {
    addMatches(TextRedactionCategory.ipv4, _ipv4Pattern);
  }
  if (options.redactUuids) {
    addMatches(TextRedactionCategory.uuid, _uuidPattern);
  }
  if (options.redactCreditCards) {
    addMatches(
      TextRedactionCategory.creditCard,
      _cardPattern,
      accept: (match) =>
          _luhnValid(match.group(0)!.replaceAll(RegExp(r'\D'), '')),
    );
  }
  if (options.redactPhones) {
    addMatches(TextRedactionCategory.phone, _phonePattern);
  }
  candidates.sort((a, b) {
    final startCompare = a.start.compareTo(b.start);
    if (startCompare != 0) return startCompare;
    return b.end.compareTo(a.end);
  });
  final accepted = <_RedactionCandidate>[];
  var lastEnd = -1;
  for (final candidate in candidates) {
    if (candidate.start >= lastEnd) {
      accepted.add(candidate);
      lastEnd = candidate.end;
    }
  }
  final buffer = StringBuffer();
  var cursor = 0;
  for (final candidate in accepted) {
    buffer.write(input.substring(cursor, candidate.start));
    switch (options.style) {
      case TextRedactionStyle.labeled:
        buffer.write(candidate.category.placeholder);
      case TextRedactionStyle.generic:
        buffer.write('[REDACTED]');
      case TextRedactionStyle.masked:
        buffer.write(List.filled(candidate.end - candidate.start, '*').join());
    }
    counts[candidate.category] = counts[candidate.category]! + 1;
    cursor = candidate.end;
  }
  buffer.write(input.substring(cursor));
  return TextRedactionResult(output: buffer.toString(), counts: counts);
}

class TextRedactorScreen extends StatefulWidget {
  const TextRedactorScreen({super.key});

  @override
  State<TextRedactorScreen> createState() => _TextRedactorScreenState();
}

class _TextRedactorScreenState extends State<TextRedactorScreen> {
  String _input = '';
  TextRedactionStyle _style = TextRedactionStyle.labeled;
  bool _emails = true;
  bool _urls = true;
  bool _ipv4 = true;
  bool _phones = true;
  bool _cards = true;
  bool _uuids = true;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final options = TextRedactorOptions(
      redactEmails: _emails,
      redactUrls: _urls,
      redactIpv4: _ipv4,
      redactPhones: _phones,
      redactCreditCards: _cards,
      redactUuids: _uuids,
      style: _style,
    );
    final result = redactText(_input, options: options);
    final output = result.output;
    return Scaffold(
      appBar: AppBar(
        title: const Text('Text Redactor'),
        actions: [
          if (output.isNotEmpty) CopyButton(text: output, label: 'Copy'),
        ],
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(12, 12, 12, 0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                DropdownButtonFormField<TextRedactionStyle>(
                  initialValue: _style,
                  isExpanded: true,
                  decoration: const InputDecoration(
                    labelText: 'Replacement style',
                    border: OutlineInputBorder(),
                    isDense: true,
                  ),
                  items: [
                    for (final style in TextRedactionStyle.values)
                      DropdownMenuItem(value: style, child: Text(style.label)),
                  ],
                  onChanged: (value) {
                    setState(
                      () => _style = value ?? TextRedactionStyle.labeled,
                    );
                  },
                ),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  runSpacing: 4,
                  children: [
                    FilterChip(
                      label: const Text('Emails'),
                      selected: _emails,
                      onSelected: (value) => setState(() => _emails = value),
                    ),
                    FilterChip(
                      label: const Text('URLs'),
                      selected: _urls,
                      onSelected: (value) => setState(() => _urls = value),
                    ),
                    FilterChip(
                      label: const Text('IPv4'),
                      selected: _ipv4,
                      onSelected: (value) => setState(() => _ipv4 = value),
                    ),
                    FilterChip(
                      label: const Text('Phones'),
                      selected: _phones,
                      onSelected: (value) => setState(() => _phones = value),
                    ),
                    FilterChip(
                      label: const Text('Cards'),
                      selected: _cards,
                      onSelected: (value) => setState(() => _cards = value),
                    ),
                    FilterChip(
                      label: const Text('UUIDs'),
                      selected: _uuids,
                      onSelected: (value) => setState(() => _uuids = value),
                    ),
                  ],
                ),
              ],
            ),
          ),
          Expanded(
            child: SplitPane(
              left: Column(
                children: [
                  Padding(
                    padding: const EdgeInsets.all(12),
                    child: Align(
                      alignment: Alignment.centerLeft,
                      child: Text(
                        'Text input',
                        style: theme.textTheme.titleSmall?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ),
                  Expanded(
                    child: Padding(
                      padding: const EdgeInsets.all(12),
                      child: ThemedCodeEditor(
                        initialValue: _input,
                        onChanged: (value) => setState(() => _input = value),
                        hint:
                            'Paste text containing emails, URLs, IPs, phone numbers, cards, or UUIDs...',
                        minLines: 5,
                      ),
                    ),
                  ),
                ],
              ),
              right: Column(
                children: [
                  Padding(
                    padding: const EdgeInsets.all(12),
                    child: Align(
                      alignment: Alignment.centerLeft,
                      child: Text(
                        'Redacted output',
                        style: theme.textTheme.titleSmall?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ),
                  Expanded(
                    child: Padding(
                      padding: const EdgeInsets.all(12),
                      child: ThemedCodeEditor(
                        initialValue: output,
                        onChanged: (_) {},
                        readOnly: true,
                        hint: 'Redacted text will appear here',
                        minLines: 5,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          ToolStatusBar(
            info: [
              '${result.totalRedactions} redactions',
              _style.label,
              '${_input.length} chars',
            ],
          ),
        ],
      ),
    );
  }
}
