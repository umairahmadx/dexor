import 'package:flutter/material.dart';

class EmailHeaderField {
  const EmailHeaderField({required this.name, required this.value});

  final String name;
  final String value;
}

class EmailReceivedHop {
  const EmailReceivedHop({
    required this.raw,
    required this.from,
    required this.by,
    required this.withProtocol,
    required this.id,
    required this.forAddress,
    required this.ip,
    required this.date,
  });

  final String raw;
  final String from;
  final String by;
  final String withProtocol;
  final String id;
  final String forAddress;
  final String ip;
  final String date;
}

class EmailAuthResult {
  const EmailAuthResult({
    required this.method,
    required this.result,
    required this.detail,
  });

  final String method;
  final String result;
  final String detail;
}

class EmailHeaderFinding {
  const EmailHeaderFinding({required this.severity, required this.message});

  final String severity;
  final String message;
}

class EmailHeaderAnalysis {
  const EmailHeaderAnalysis({
    required this.headers,
    required this.receivedHops,
    required this.authResults,
    required this.findings,
  });

  final List<EmailHeaderField> headers;
  final List<EmailReceivedHop> receivedHops;
  final List<EmailAuthResult> authResults;
  final List<EmailHeaderFinding> findings;

  String firstValue(String name) {
    final lower = name.toLowerCase();
    for (final header in headers) {
      if (header.name.toLowerCase() == lower) return header.value;
    }
    return '';
  }

  List<String> values(String name) {
    final lower = name.toLowerCase();
    return [
      for (final header in headers)
        if (header.name.toLowerCase() == lower) header.value,
    ];
  }

  String get from => firstValue('from');
  String get to => firstValue('to');
  String get subject => firstValue('subject');
  String get date => firstValue('date');
  String get messageId => firstValue('message-id');
  String get replyTo => firstValue('reply-to');
  String get returnPath => firstValue('return-path');
}

EmailReceivedHop _parseReceivedHop(String raw) {
  String matchGroup(RegExp pattern) =>
      pattern.firstMatch(raw)?.group(1)?.trim() ?? '';
  final from = matchGroup(
    RegExp(r'\bfrom\s+([^\s;()]+)', caseSensitive: false),
  );
  final by = matchGroup(RegExp(r'\bby\s+([^\s;()]+)', caseSensitive: false));
  final withProtocol = matchGroup(
    RegExp(r'\bwith\s+([^\s;()]+)', caseSensitive: false),
  );
  final id = matchGroup(RegExp(r'\bid\s+([^\s;()]+)', caseSensitive: false));
  final forAddress = matchGroup(
    RegExp(r'\bfor\s+<?([^\s;>]+)>?', caseSensitive: false),
  );
  final ip = matchGroup(RegExp(r'\[([0-9A-Fa-f:.]+)\]'));
  final semicolon = raw.lastIndexOf(';');
  final date = semicolon >= 0 ? raw.substring(semicolon + 1).trim() : '';
  return EmailReceivedHop(
    raw: raw,
    from: from,
    by: by,
    withProtocol: withProtocol,
    id: id,
    forAddress: forAddress,
    ip: ip,
    date: date,
  );
}

String? _firstEmailDomain(String value) {
  final match = RegExp(
    r'[A-Za-z0-9._%+-]+@([A-Za-z0-9.-]+\.[A-Za-z]{2,})',
  ).firstMatch(value);
  if (match == null) return null;
  var domain = match.group(1)!.toLowerCase();
  if (domain.endsWith('.')) domain = domain.substring(0, domain.length - 1);
  return domain.isEmpty ? null : domain;
}

/// Parses raw email headers and summarizes received hops, authentication, and warnings.
EmailHeaderAnalysis analyzeEmailHeaders(String input) {
  if (input.length > 500000) {
    throw ArgumentError(
      'Email header input must be at most 500000 characters.',
    );
  }
  final normalized = input
      .replaceFirst('\uFEFF', '')
      .replaceAll('\r\n', '\n')
      .replaceAll('\r', '\n');
  if (normalized.trim().isEmpty) {
    throw const FormatException('Email header input is required.');
  }
  final lines = normalized.split('\n');
  final headers = <EmailHeaderField>[];
  String? currentName;
  StringBuffer? currentValue;
  void flush() {
    if (currentName != null && currentValue != null) {
      headers.add(
        EmailHeaderField(
          name: currentName!,
          value: currentValue!.toString().trim(),
        ),
      );
    }
    currentName = null;
    currentValue = null;
  }

  for (final rawLine in lines) {
    if (rawLine.trim().isEmpty) break;
    if (rawLine.startsWith(' ') || rawLine.startsWith('\t')) {
      if (currentName == null || currentValue == null) {
        throw const FormatException(
          'Header continuation line without a preceding header.',
        );
      }
      final continuation = rawLine.trim();
      if (continuation.isNotEmpty) {
        currentValue!
          ..write(' ')
          ..write(continuation);
      }
      continue;
    }
    flush();
    final colon = rawLine.indexOf(':');
    if (colon <= 0) {
      throw FormatException('Malformed email header line: "$rawLine".');
    }
    final name = rawLine.substring(0, colon).trim();
    if (!RegExp(r"^[A-Za-z0-9!#$%&'*+.^_`|~-]+$").hasMatch(name)) {
      throw FormatException('Invalid email header name "$name".');
    }
    currentName = name;
    currentValue = StringBuffer(rawLine.substring(colon + 1).trim());
  }
  flush();
  if (headers.isEmpty) {
    throw const FormatException('No email headers found.');
  }
  final receivedHops = <EmailReceivedHop>[
    for (final header in headers)
      if (header.name.toLowerCase() == 'received')
        _parseReceivedHop(header.value),
  ];
  final authResults = <EmailAuthResult>[];
  for (final header in headers) {
    if (header.name.toLowerCase() != 'authentication-results') continue;
    for (final segment in header.value.split(';')) {
      final match = RegExp(
        r'^\s*(spf|dkim|dmarc|arc|bimi|iprev)\s*=\s*([A-Za-z]+)(.*)$',
        caseSensitive: false,
      ).firstMatch(segment);
      if (match == null) continue;
      authResults.add(
        EmailAuthResult(
          method: match.group(1)!.toLowerCase(),
          result: match.group(2)!.toLowerCase(),
          detail: match.group(3)!.trim(),
        ),
      );
    }
  }
  final findings = <EmailHeaderFinding>[];
  final fromValue = headers
      .firstWhere(
        (header) => header.name.toLowerCase() == 'from',
        orElse: () => const EmailHeaderField(name: '', value: ''),
      )
      .value;
  for (final requiredHeader in ['from', 'date', 'subject', 'message-id']) {
    final present = headers.any(
      (header) => header.name.toLowerCase() == requiredHeader,
    );
    if (!present) {
      findings.add(
        EmailHeaderFinding(
          severity: 'warning',
          message: 'Missing recommended header: $requiredHeader.',
        ),
      );
    }
  }
  final fromCount = headers
      .where((header) => header.name.toLowerCase() == 'from')
      .length;
  if (fromCount > 1) {
    findings.add(
      const EmailHeaderFinding(
        severity: 'warning',
        message: 'Multiple From headers found.',
      ),
    );
  }
  for (final result in authResults) {
    final failed = {
      'fail',
      'permerror',
      'temperror',
      'softfail',
    }.contains(result.result);
    if (failed) {
      findings.add(
        EmailHeaderFinding(
          severity: result.result == 'fail' ? 'error' : 'warning',
          message:
              '${result.method.toUpperCase()} authentication result: ${result.result}.',
        ),
      );
    }
  }
  final fromDomain = _firstEmailDomain(fromValue);
  final replyToValue = headers
      .firstWhere(
        (header) => header.name.toLowerCase() == 'reply-to',
        orElse: () => const EmailHeaderField(name: '', value: ''),
      )
      .value;
  if (replyToValue.isNotEmpty && fromDomain != null) {
    final replyDomain = _firstEmailDomain(replyToValue);
    if (replyDomain != null && replyDomain != fromDomain) {
      findings.add(
        EmailHeaderFinding(
          severity: 'warning',
          message:
              'Reply-To domain "$replyDomain" differs from From domain "$fromDomain".',
        ),
      );
    }
  }
  final returnPathValue = headers
      .firstWhere(
        (header) => header.name.toLowerCase() == 'return-path',
        orElse: () => const EmailHeaderField(name: '', value: ''),
      )
      .value;
  if (returnPathValue.isNotEmpty && fromDomain != null) {
    final returnDomain = _firstEmailDomain(returnPathValue);
    if (returnDomain != null && returnDomain != fromDomain) {
      findings.add(
        EmailHeaderFinding(
          severity: 'warning',
          message:
              'Return-Path domain "$returnDomain" differs from From domain "$fromDomain".',
        ),
      );
    }
  }
  if (receivedHops.isEmpty) {
    findings.add(
      const EmailHeaderFinding(
        severity: 'warning',
        message: 'No Received headers found.',
      ),
    );
  }
  return EmailHeaderAnalysis(
    headers: List<EmailHeaderField>.unmodifiable(headers),
    receivedHops: List<EmailReceivedHop>.unmodifiable(receivedHops),
    authResults: List<EmailAuthResult>.unmodifiable(authResults),
    findings: List<EmailHeaderFinding>.unmodifiable(findings),
  );
}

class EmailHeaderAnalyzerScreen extends StatefulWidget {
  const EmailHeaderAnalyzerScreen({super.key});

  @override
  State<EmailHeaderAnalyzerScreen> createState() =>
      _EmailHeaderAnalyzerScreenState();
}

class _EmailHeaderAnalyzerScreenState extends State<EmailHeaderAnalyzerScreen> {
  final _controller = TextEditingController(
    text:
        'From: Alice <alice@example.com>\n'
        'To: Bob <bob@example.org>\n'
        'Subject: Project update\n'
        'Date: Tue, 1 Oct 2024 10:00:00 +0000\n'
        'Message-ID: <abc123@example.com>\n'
        'Reply-To: support@other.example\n'
        'Received: from mail.example.com (mail.example.com [203.0.113.10]) '
        'by mx.example.org with ESMTPS id abc123; Tue, 1 Oct 2024 10:00:02 +0000\n'
        'Received: from client.example.com (client.example.com [192.0.2.5]) '
        'by mail.example.com with ESMTPSA id def456; Tue, 1 Oct 2024 09:59:55 +0000\n'
        'Authentication-Results: mx.example.org; spf=pass smtp.mailfrom=example.com; '
        'dkim=pass header.d=example.com; dmarc=pass',
  );

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    EmailHeaderAnalysis? analysis;
    var error = '';
    try {
      analysis = analyzeEmailHeaders(_controller.text);
    } on FormatException catch (caught) {
      error = caught.message;
    } on ArgumentError catch (caught) {
      error = '${caught.message}';
    }
    return Scaffold(
      appBar: AppBar(title: const Text('Email Header Analyzer')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text(
            'Parse raw email headers, unfold lines, inspect Received hops and '
            'authentication results, and flag common phishing indicators.',
            style: theme.textTheme.bodyMedium,
          ),
          const SizedBox(height: 16),
          TextField(
            controller: _controller,
            minLines: 10,
            maxLines: 20,
            onChanged: (_) => setState(() {}),
            style: const TextStyle(fontFamily: 'monospace', fontSize: 12),
            decoration: const InputDecoration(
              labelText: 'Raw email headers',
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
                    'Header summary',
                    style: theme.textTheme.titleSmall?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 8),
                  if (analysis != null) ...[
                    Text('From: ${analysis.from}'),
                    Text('To: ${analysis.to}'),
                    Text('Subject: ${analysis.subject}'),
                    Text('Date: ${analysis.date}'),
                    Text('Message-ID: ${analysis.messageId}'),
                    if (analysis.replyTo.isNotEmpty)
                      Text('Reply-To: ${analysis.replyTo}'),
                    const SizedBox(height: 6),
                    Text(
                      '${analysis.headers.length} header(s) | '
                      '${analysis.receivedHops.length} Received hop(s) | '
                      '${analysis.authResults.length} auth result(s)',
                      style: theme.textTheme.bodySmall,
                    ),
                  ],
                ],
              ),
            ),
          ),
          const SizedBox(height: 12),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    'Received hops',
                    style: theme.textTheme.titleSmall?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 8),
                  if (analysis == null || analysis.receivedHops.isEmpty)
                    Text(
                      'No Received headers.',
                      style: theme.textTheme.bodySmall,
                    )
                  else
                    for (
                      var index = 0;
                      index < analysis.receivedHops.length;
                      index++
                    )
                      Padding(
                        padding: const EdgeInsets.symmetric(vertical: 3),
                        child: Text(
                          '${index + 1}. ${[if (analysis.receivedHops[index].from.isNotEmpty) 'from ${analysis.receivedHops[index].from}', if (analysis.receivedHops[index].by.isNotEmpty) 'by ${analysis.receivedHops[index].by}', if (analysis.receivedHops[index].ip.isNotEmpty) '[${analysis.receivedHops[index].ip}]', if (analysis.receivedHops[index].withProtocol.isNotEmpty) 'with ${analysis.receivedHops[index].withProtocol}', if (analysis.receivedHops[index].date.isNotEmpty) analysis.receivedHops[index].date].join(' ')}',
                          style: const TextStyle(fontFamily: 'monospace'),
                        ),
                      ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 12),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    'Authentication results',
                    style: theme.textTheme.titleSmall?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 8),
                  if (analysis == null || analysis.authResults.isEmpty)
                    Text(
                      'No Authentication-Results headers.',
                      style: theme.textTheme.bodySmall,
                    )
                  else
                    for (final result in analysis.authResults)
                      Padding(
                        padding: const EdgeInsets.symmetric(vertical: 2),
                        child: Text(
                          '${result.method.toUpperCase()}: ${result.result}'
                          '${result.detail.isEmpty ? '' : ' ${result.detail}'}',
                          style: const TextStyle(fontFamily: 'monospace'),
                        ),
                      ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 12),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    'Findings',
                    style: theme.textTheme.titleSmall?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 8),
                  if (analysis == null || analysis.findings.isEmpty)
                    Text('No issues found.', style: theme.textTheme.bodySmall)
                  else
                    for (final finding in analysis.findings)
                      Padding(
                        padding: const EdgeInsets.symmetric(vertical: 3),
                        child: SelectableText(
                          '${finding.severity}: ${finding.message}',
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
        ],
      ),
    );
  }
}
