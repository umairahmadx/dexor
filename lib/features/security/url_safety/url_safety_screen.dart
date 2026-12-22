import 'package:flutter/material.dart';

import '../../../core/widgets/shared_widgets.dart';

class UrlSafetyFinding {
  const UrlSafetyFinding({
    required this.title,
    required this.severity,
    required this.detail,
  });

  final String title;
  final String severity;
  final String detail;

  int get weight => severity == 'high' ? 3 : (severity == 'medium' ? 2 : 1);
}

class UrlSafetyReport {
  const UrlSafetyReport({
    required this.url,
    required this.host,
    required this.findings,
    required this.score,
  });

  final String url;
  final String host;
  final List<UrlSafetyFinding> findings;
  final int score;

  String get riskLevel {
    if (score == 0) return 'Low';
    if (score <= 2) return 'Moderate';
    if (score <= 5) return 'High';
    return 'Critical';
  }
}

const _urlShortenerHosts = <String>{
  'bit.ly',
  'tinyurl.com',
  't.co',
  'goo.gl',
  'ow.ly',
  'is.gd',
  'buff.ly',
  'rebrand.ly',
  'cutt.ly',
  'shorturl.at',
  'rb.gy',
};

const _suspiciousTlds = <String>{
  'zip',
  'mov',
  'top',
  'xyz',
  'click',
  'link',
  'work',
  'gq',
  'tk',
  'ml',
  'cf',
  'loan',
  'country',
};

const _suspiciousHostKeywords = <String>[
  'login',
  'verify',
  'secure',
  'account',
  'update',
  'signin',
  'sign-in',
  'bank',
  'wallet',
  'confirm',
  'password',
  'support',
  'billing',
  'recover',
  'unlock',
];

const _executableExtensions = <String>[
  '.exe',
  '.bat',
  '.cmd',
  '.scr',
  '.msi',
  '.apk',
  '.dmg',
  '.pkg',
  '.ps1',
  '.vbs',
  '.jar',
];

final _ipv4Pattern = RegExp(r'^(\d{1,3})\.(\d{1,3})\.(\d{1,3})\.(\d{1,3})$');

bool _isIpHost(String host) {
  final match = _ipv4Pattern.firstMatch(host);
  if (match != null) {
    for (var group = 1; group <= 4; group++) {
      final part = int.tryParse(match.group(group)!);
      if (part == null || part > 255) return false;
    }
    return true;
  }
  return host.contains(':');
}

/// Evaluates URL heuristics and returns a risk score with explanatory findings.
UrlSafetyReport analyzeUrlSafety(String input) {
  final trimmed = input.trim();
  if (trimmed.isEmpty || RegExp(r'\s').hasMatch(trimmed)) {
    throw const FormatException('Enter a valid http(s) URL with a host.');
  }
  final uri = Uri.tryParse(trimmed);
  if (uri == null) {
    throw const FormatException('Enter a valid http(s) URL with a host.');
  }
  final scheme = uri.scheme.toLowerCase();
  if ((scheme != 'http' && scheme != 'https') ||
      uri.host.isEmpty ||
      !trimmed.toLowerCase().startsWith('$scheme://')) {
    throw const FormatException('Enter a valid http(s) URL with a host.');
  }
  final host = uri.host.toLowerCase().replaceFirst(RegExp(r'\.$'), '');
  final labels = host
      .split('.')
      .where((label) => label.isNotEmpty)
      .toList(growable: false);
  final isIp = _isIpHost(host);
  final findings = <UrlSafetyFinding>[];
  final path = uri.path.toLowerCase();

  if (uri.userInfo.isNotEmpty) {
    findings.add(
      const UrlSafetyFinding(
        title: 'Credentials in URL',
        severity: 'high',
        detail: 'The URL includes a username or password before the host.',
      ),
    );
  }
  if (scheme == 'http') {
    findings.add(
      const UrlSafetyFinding(
        title: 'Uses plain HTTP',
        severity: 'medium',
        detail: 'Traffic is unencrypted; prefer HTTPS.',
      ),
    );
  }
  if (isIp) {
    findings.add(
      UrlSafetyFinding(
        title: 'IP address host',
        severity: 'high',
        detail: 'Host "$host" is an IP address instead of a domain name.',
      ),
    );
  }
  if (labels.any((label) => label.startsWith('xn--'))) {
    findings.add(
      const UrlSafetyFinding(
        title: 'Punycode host',
        severity: 'medium',
        detail:
            'Internationalized host labels can imitate familiar domain names.',
      ),
    );
  }
  final hostWithoutWww = host.startsWith('www.') ? host.substring(4) : host;
  if (!isIp && _urlShortenerHosts.contains(hostWithoutWww)) {
    findings.add(
      const UrlSafetyFinding(
        title: 'URL shortener',
        severity: 'medium',
        detail: 'Shortened links hide their final destination.',
      ),
    );
  }
  if (!isIp && labels.length >= 5) {
    findings.add(
      UrlSafetyFinding(
        title: 'Excessive subdomains',
        severity: 'medium',
        detail: 'Host has ${labels.length} domain labels.',
      ),
    );
  }
  final matchedKeywords = [
    for (final keyword in _suspiciousHostKeywords)
      if (host.contains(keyword)) keyword,
  ];
  if (matchedKeywords.isNotEmpty) {
    findings.add(
      UrlSafetyFinding(
        title: 'Suspicious host keywords',
        severity: 'medium',
        detail: 'Host contains: ${matchedKeywords.join(', ')}.',
      ),
    );
  }
  if (!isIp && labels.length >= 2) {
    final tld = labels.last;
    if (_suspiciousTlds.contains(tld)) {
      findings.add(
        UrlSafetyFinding(
          title: 'Suspicious TLD',
          severity: 'medium',
          detail: 'Top-level domain .$tld is frequently abused.',
        ),
      );
    }
  }
  if (uri.hasPort && uri.port != 80 && uri.port != 443) {
    findings.add(
      UrlSafetyFinding(
        title: 'Non-standard port',
        severity: 'low',
        detail: 'Port ${uri.port} is not the standard HTTP or HTTPS port.',
      ),
    );
  }
  for (final extension in _executableExtensions) {
    if (path.endsWith(extension)) {
      findings.add(
        UrlSafetyFinding(
          title: 'Executable download link',
          severity: 'high',
          detail: 'The path ends with $extension.',
        ),
      );
      break;
    }
  }
  if (trimmed.length > 120) {
    findings.add(
      UrlSafetyFinding(
        title: 'Long URL',
        severity: 'low',
        detail: 'URL is ${trimmed.length} characters long.',
      ),
    );
  }
  final score = findings.fold<int>(0, (sum, finding) => sum + finding.weight);
  return UrlSafetyReport(
    url: trimmed,
    host: host,
    findings: findings,
    score: score,
  );
}

String formatUrlSafetyReport(UrlSafetyReport report) {
  final lines = <String>[
    'Risk: ${report.riskLevel} (score ${report.score})',
    'Host: ${report.host}',
  ];
  for (final finding in report.findings) {
    lines.add(
      '- [${finding.severity.toUpperCase()}] ${finding.title}: ${finding.detail}',
    );
  }
  if (report.findings.isEmpty) lines.add('- No suspicious indicators found.');
  return lines.join('\n');
}

class UrlSafetyScreen extends StatefulWidget {
  const UrlSafetyScreen({super.key});

  @override
  State<UrlSafetyScreen> createState() => _UrlSafetyScreenState();
}

class _UrlSafetyScreenState extends State<UrlSafetyScreen> {
  final _urlController = TextEditingController(
    text: 'https://example.com/login',
  );

  @override
  void dispose() {
    _urlController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    UrlSafetyReport? report;
    var error = '';
    try {
      report = analyzeUrlSafety(_urlController.text);
    } on FormatException catch (exception) {
      error = exception.message;
    }
    final reportText = report == null ? '' : formatUrlSafetyReport(report);
    return Scaffold(
      appBar: AppBar(title: const Text('URL Safety Analyzer')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text(
            'Evaluate a link offline with heuristics for credentials, plain '
            'HTTP, IP hosts, punycode, shorteners, suspicious keywords, and risky '
            'downloads.',
            style: theme.textTheme.bodyMedium,
          ),
          const SizedBox(height: 16),
          TextField(
            controller: _urlController,
            onChanged: (_) => setState(() {}),
            decoration: const InputDecoration(
              labelText: 'URL',
              helperText: 'Enter a full http:// or https:// URL.',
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
                            'Risk assessment',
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
                      '${report.riskLevel} risk · score ${report.score}',
                      style: theme.textTheme.titleMedium?.copyWith(
                        color: report.findings.isEmpty
                            ? Colors.green
                            : theme.colorScheme.error,
                      ),
                    ),
                    const SizedBox(height: 4),
                    SelectableText(
                      'Host: ${report.host}',
                      style: theme.textTheme.bodySmall?.copyWith(
                        fontFamily: 'monospace',
                      ),
                    ),
                    const SizedBox(height: 8),
                    if (report.findings.isEmpty)
                      Text(
                        'No suspicious indicators found.',
                        style: theme.textTheme.bodyMedium,
                      )
                    else
                      for (final finding in report.findings)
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
                                      finding.title,
                                      style: theme.textTheme.bodyMedium
                                          ?.copyWith(
                                            fontWeight: FontWeight.w600,
                                          ),
                                    ),
                                  ),
                                  Text(
                                    finding.severity,
                                    style: theme.textTheme.bodySmall,
                                  ),
                                ],
                              ),
                              Padding(
                                padding: const EdgeInsets.only(
                                  left: 24,
                                  top: 2,
                                ),
                                child: Text(
                                  finding.detail,
                                  style: theme.textTheme.bodySmall,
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
                '${report.findings.length} finding(s)',
                '${report.riskLevel} risk',
              ],
            ),
          ],
        ],
      ),
    );
  }
}
