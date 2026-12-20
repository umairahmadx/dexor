import 'package:flutter/material.dart';

import '../../../core/widgets/shared_widgets.dart';

class ExtractedData {
  const ExtractedData({
    required this.emails,
    required this.urls,
    required this.domains,
    required this.ipv4,
    required this.uuids,
    required this.hexColors,
  });

  final List<String> emails;
  final List<String> urls;
  final List<String> domains;
  final List<String> ipv4;
  final List<String> uuids;
  final List<String> hexColors;

  bool get isEmpty =>
      emails.isEmpty &&
      urls.isEmpty &&
      domains.isEmpty &&
      ipv4.isEmpty &&
      uuids.isEmpty &&
      hexColors.isEmpty;

  int get total =>
      emails.length +
      urls.length +
      domains.length +
      ipv4.length +
      uuids.length +
      hexColors.length;

  String asText() {
    final buffer = StringBuffer();
    void section(String title, List<String> values) {
      if (values.isEmpty) return;
      if (buffer.isNotEmpty) buffer.writeln();
      buffer.writeln('$title (${values.length})');
      for (final value in values) {
        buffer.writeln('  $value');
      }
    }

    section('Emails', emails);
    section('URLs', urls);
    section('Domains', domains);
    section('IPv4 addresses', ipv4);
    section('UUIDs', uuids);
    section('Hex colors', hexColors);
    return buffer.toString().trimRight();
  }
}

ExtractedData extractData(String text) {
  final emails = <String>{};
  final urls = <String>{};
  final domains = <String>{};
  final ipv4 = <String>{};
  final uuids = <String>{};
  final hexColors = <String>{};

  final emailRegex = RegExp(r'[A-Za-z0-9._%+-]+@[A-Za-z0-9.-]+\.[A-Za-z]{2,}');
  for (final match in emailRegex.allMatches(text)) {
    emails.add(match.group(0)!);
    final at = match.group(0)!.lastIndexOf('@');
    final domain = match.group(0)!.substring(at + 1).toLowerCase();
    if (domain.isNotEmpty) domains.add(domain);
  }

  final urlRegex = RegExp("https?://[^\\s<>\"'`]+");
  for (final match in urlRegex.allMatches(text)) {
    var url = match.group(0)!;
    url = url.replaceFirst(RegExp(r'[.,;:!?\]}]+$'), '');
    urls.add(url);
    final parsed = Uri.tryParse(url);
    if (parsed != null && parsed.host.isNotEmpty) {
      final host = parsed.host.toLowerCase().replaceFirst(
        RegExp(r'^www\.'),
        '',
      );
      final isIpHost = RegExp(r'^\d+\.\d+\.\d+\.\d+$').hasMatch(host);
      if (host.contains('.') && !isIpHost) domains.add(host);
      if (isIpHost && _isValidIpv4(host)) {
        ipv4.add(host);
      }
    }
  }

  final ipv4Regex = RegExp(r'\b(?:\d{1,3}\.){3}\d{1,3}\b');
  for (final match in ipv4Regex.allMatches(text)) {
    final value = match.group(0)!;
    if (_isValidIpv4(value)) ipv4.add(value);
  }

  final uuidRegex = RegExp(
    r'\b[0-9a-fA-F]{8}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{12}\b',
  );
  for (final match in uuidRegex.allMatches(text)) {
    uuids.add(match.group(0)!);
  }

  final hexRegex = RegExp(r'#(?:[0-9a-fA-F]{6}|[0-9a-fA-F]{3})(?![0-9a-fA-F])');
  for (final match in hexRegex.allMatches(text)) {
    hexColors.add(match.group(0)!);
  }

  return ExtractedData(
    emails: emails.toList(growable: false),
    urls: urls.toList(growable: false),
    domains: domains.toList(growable: false),
    ipv4: ipv4.toList(growable: false),
    uuids: uuids.toList(growable: false),
    hexColors: hexColors.toList(growable: false),
  );
}

bool _isValidIpv4(String value) {
  final parts = value.split('.');
  if (parts.length != 4) return false;
  for (final part in parts) {
    final number = int.tryParse(part);
    if (number == null || number < 0 || number > 255) return false;
    if (part.length > 1 && part.startsWith('0')) return false;
  }
  return true;
}

class DataExtractorScreen extends StatefulWidget {
  const DataExtractorScreen({super.key});

  @override
  State<DataExtractorScreen> createState() => _DataExtractorScreenState();
}

class _DataExtractorScreenState extends State<DataExtractorScreen> {
  String _input = '';
  ExtractedData _data = const ExtractedData(
    emails: [],
    urls: [],
    domains: [],
    ipv4: [],
    uuids: [],
    hexColors: [],
  );

  void _extract() {
    setState(() => _data = extractData(_input));
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final sections = <(String, List<String>)>[
      ('Emails', _data.emails),
      ('URLs', _data.urls),
      ('Domains', _data.domains),
      ('IPv4 addresses', _data.ipv4),
      ('UUIDs', _data.uuids),
      ('Hex colors', _data.hexColors),
    ];
    return Scaffold(
      appBar: AppBar(
        title: const Text('Data Extractor'),
        actions: [
          if (_data.total > 0)
            CopyButton(text: _data.asText(), label: 'Copy all'),
        ],
      ),
      body: Column(
        children: [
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
                        onChanged: (value) {
                          _input = value;
                          _extract();
                        },
                        hint:
                            'Contact ada@example.com or visit https://dexor.app\nServer: 192.168.1.10 · Color: #3b82f6',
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
                        'Extracted data',
                        style: theme.textTheme.titleSmall?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ),
                  Expanded(
                    child: _input.trim().isEmpty
                        ? Center(
                            child: Padding(
                              padding: const EdgeInsets.all(24),
                              child: Text(
                                'Paste text to find emails, URLs, domains, IPs, UUIDs, and hex colors.',
                                style: theme.textTheme.bodyMedium,
                                textAlign: TextAlign.center,
                              ),
                            ),
                          )
                        : _data.isEmpty
                        ? Center(
                            child: Text(
                              'No matches found.',
                              style: theme.textTheme.bodyMedium,
                            ),
                          )
                        : ListView(
                            padding: const EdgeInsets.fromLTRB(12, 0, 12, 12),
                            children: [
                              for (final (title, values) in sections)
                                if (values.isNotEmpty)
                                  Card(
                                    margin: const EdgeInsets.only(bottom: 8),
                                    child: Padding(
                                      padding: const EdgeInsets.all(12),
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          Row(
                                            children: [
                                              Expanded(
                                                child: Text(
                                                  '$title (${values.length})',
                                                  style: theme
                                                      .textTheme
                                                      .titleSmall
                                                      ?.copyWith(
                                                        fontWeight:
                                                            FontWeight.w700,
                                                      ),
                                                ),
                                              ),
                                              CopyButton(
                                                text: values.join('\n'),
                                                label: 'Copy',
                                              ),
                                            ],
                                          ),
                                          const SizedBox(height: 6),
                                          for (final value in values)
                                            Padding(
                                              padding:
                                                  const EdgeInsets.symmetric(
                                                    vertical: 2,
                                                  ),
                                              child: SelectableText(
                                                value,
                                                style:
                                                    theme.textTheme.bodySmall,
                                              ),
                                            ),
                                        ],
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
          ToolStatusBar(
            info: [
              if (_input.trim().isEmpty)
                'Waiting for input'
              else
                '${_data.total} found',
              if (_data.emails.isNotEmpty) '${_data.emails.length} emails',
              if (_data.urls.isNotEmpty) '${_data.urls.length} URLs',
              if (_data.ipv4.isNotEmpty) '${_data.ipv4.length} IPs',
              '${_input.length} chars',
            ],
          ),
        ],
      ),
    );
  }
}
