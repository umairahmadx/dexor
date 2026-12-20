import 'dart:convert';

import 'package:flutter/material.dart';

import '../../../core/widgets/shared_widgets.dart';

final _headerNamePattern = RegExp(r"^[!#$%&'*+\-.^_`|~0-9A-Za-z]+$");

class HttpHeaderEntry {
  const HttpHeaderEntry({required this.name, required this.value});

  final String name;
  final String value;
}

class ParsedHttpMessage {
  const ParsedHttpMessage({
    required this.method,
    required this.target,
    required this.version,
    required this.statusCode,
    required this.reasonPhrase,
    required this.headers,
    required this.cookies,
    required this.query,
  });

  final String? method;
  final String? target;
  final String? version;
  final int? statusCode;
  final String? reasonPhrase;
  final List<HttpHeaderEntry> headers;
  final Map<String, String> cookies;
  final Map<String, List<String>> query;

  bool get isRequest => method != null;

  bool get isResponse => statusCode != null;

  String get typeLabel =>
      isResponse ? 'Response' : (isRequest ? 'Request' : 'Headers');

  String? headerValue(String name) {
    final normalized = name.toLowerCase();
    for (final header in headers) {
      if (header.name.toLowerCase() == normalized) return header.value;
    }
    return null;
  }

  List<String> headerValues(String name) {
    final normalized = name.toLowerCase();
    return [
      for (final header in headers)
        if (header.name.toLowerCase() == normalized) header.value,
    ];
  }
}

Map<String, String> _parseCookies(List<HttpHeaderEntry> headers) {
  final cookies = <String, String>{};
  for (final header in headers) {
    if (header.name.toLowerCase() != 'cookie') continue;
    for (final part in header.value.split(';')) {
      final trimmed = part.trim();
      if (trimmed.isEmpty) continue;
      final equals = trimmed.indexOf('=');
      if (equals <= 0) continue;
      final name = trimmed.substring(0, equals).trim();
      final value = trimmed.substring(equals + 1).trim();
      if (name.isNotEmpty) cookies[name] = value;
    }
  }
  return Map.unmodifiable(cookies);
}

Map<String, List<String>> _parseQuery(String? target) {
  if (target == null || target.isEmpty) return const {};
  final queryStart = target.indexOf('?');
  if (queryStart < 0) return const {};
  var query = target.substring(queryStart + 1);
  final fragmentStart = query.indexOf('#');
  if (fragmentStart >= 0) query = query.substring(0, fragmentStart);
  if (query.isEmpty) return const {};
  try {
    final uri = Uri.parse('http://example.invalid/?$query');
    return Map.unmodifiable({
      for (final entry in uri.queryParametersAll.entries)
        entry.key: List<String>.unmodifiable(entry.value),
    });
  } catch (_) {
    return const {};
  }
}

/// Parses a raw HTTP request, response, or header block.
ParsedHttpMessage parseHttpMessage(String input) {
  var text = input;
  if (text.startsWith('\uFEFF')) text = text.substring(1);
  final lines = text
      .replaceAll('\r\n', '\n')
      .replaceAll('\r', '\n')
      .split('\n');
  var firstIndex = 0;
  while (firstIndex < lines.length && lines[firstIndex].trim().isEmpty) {
    firstIndex++;
  }
  if (firstIndex >= lines.length) {
    throw const FormatException(
      'Enter an HTTP request, response, or header block.',
    );
  }
  final firstLine = lines[firstIndex].trim();
  String? method;
  String? target;
  String? version;
  int? statusCode;
  String? reasonPhrase;
  var headerStart = firstIndex + 1;

  final statusMatch = RegExp(
    r'^(HTTP/\d(?:\.\d)?)\s+(\d{3})(?:\s+(.*))?$',
    caseSensitive: false,
  ).firstMatch(firstLine);
  final requestMatch = RegExp(
    r'^([A-Z]+)\s+(\S+)\s+(HTTP/\d(?:\.\d)?)$',
  ).firstMatch(firstLine);
  if (statusMatch != null) {
    version = statusMatch.group(1)!.toUpperCase();
    final code = int.parse(statusMatch.group(2)!);
    if (code < 100 || code > 599) {
      throw const FormatException('Invalid HTTP status code.');
    }
    statusCode = code;
    final reason = statusMatch.group(3)?.trim();
    reasonPhrase = (reason == null || reason.isEmpty) ? null : reason;
  } else if (requestMatch != null) {
    method = requestMatch.group(1);
    target = requestMatch.group(2);
    version = requestMatch.group(3);
  } else {
    final colon = firstLine.indexOf(':');
    final candidateName = colon > 0 ? firstLine.substring(0, colon).trim() : '';
    if (colon <= 0 || !_headerNamePattern.hasMatch(candidateName)) {
      throw FormatException('Invalid HTTP start line "$firstLine".');
    }
    headerStart = firstIndex;
  }

  final headers = <HttpHeaderEntry>[];
  for (var lineIndex = headerStart; lineIndex < lines.length; lineIndex++) {
    final line = lines[lineIndex];
    if (line.trim().isEmpty) break;
    if (line.startsWith(' ') || line.startsWith('\t')) {
      if (headers.isEmpty) {
        throw const FormatException('Invalid folded header line.');
      }
      final previous = headers.removeLast();
      final folded = previous.value.isEmpty
          ? line.trim()
          : '${previous.value} ${line.trim()}';
      headers.add(HttpHeaderEntry(name: previous.name, value: folded));
      continue;
    }
    final colon = line.indexOf(':');
    if (colon <= 0) {
      throw FormatException('Invalid header line "${line.trim()}".');
    }
    final name = line.substring(0, colon).trim();
    if (!_headerNamePattern.hasMatch(name)) {
      throw FormatException('Invalid header name "$name".');
    }
    headers.add(
      HttpHeaderEntry(name: name, value: line.substring(colon + 1).trim()),
    );
  }
  return ParsedHttpMessage(
    method: method,
    target: target,
    version: version,
    statusCode: statusCode,
    reasonPhrase: reasonPhrase,
    headers: List.unmodifiable(headers),
    cookies: _parseCookies(headers),
    query: _parseQuery(target),
  );
}

/// Serializes a parsed HTTP message into JSON.
String httpMessageToJson(ParsedHttpMessage message, {bool pretty = true}) {
  final headerMap = <String, List<String>>{};
  for (final header in message.headers) {
    headerMap.putIfAbsent(header.name, () => []).add(header.value);
  }
  final map = <String, Object?>{
    'type': message.isResponse
        ? 'response'
        : (message.isRequest ? 'request' : 'headers'),
    if (message.method != null) 'method': message.method,
    if (message.target != null) 'target': message.target,
    if (message.version != null) 'version': message.version,
    if (message.statusCode != null) 'statusCode': message.statusCode,
    if (message.reasonPhrase != null) 'reasonPhrase': message.reasonPhrase,
    'headers': [
      for (final header in message.headers)
        {'name': header.name, 'value': header.value},
    ],
    'headerMap': headerMap,
    if (message.cookies.isNotEmpty) 'cookies': message.cookies,
    if (message.query.isNotEmpty) 'query': message.query,
  };
  if (pretty) return const JsonEncoder.withIndent('  ').convert(map);
  return jsonEncode(map);
}

class HttpHeaderParserScreen extends StatefulWidget {
  const HttpHeaderParserScreen({super.key});

  @override
  State<HttpHeaderParserScreen> createState() => _HttpHeaderParserScreenState();
}

class _HttpHeaderParserScreenState extends State<HttpHeaderParserScreen> {
  String _input = '';
  String _output = '';
  String _error = '';
  String _typeLabel = '';
  int _headerCount = 0;
  bool _pretty = true;

  void _parse() {
    if (_input.trim().isEmpty) {
      setState(() {
        _output = '';
        _error = '';
        _typeLabel = '';
        _headerCount = 0;
      });
      return;
    }
    try {
      final message = parseHttpMessage(_input);
      final output = httpMessageToJson(message, pretty: _pretty);
      setState(() {
        _output = output;
        _error = '';
        _typeLabel = message.typeLabel;
        _headerCount = message.headers.length;
      });
    } catch (error) {
      setState(() {
        _output = '';
        _typeLabel = '';
        _headerCount = 0;
        _error = error is FormatException
            ? 'Parse error: ${error.message}'
            : 'Error: $error';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(
        title: const Text('HTTP Header Parser'),
        actions: [
          if (_output.isNotEmpty) CopyButton(text: _output, label: 'Copy'),
        ],
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(12, 8, 12, 0),
            child: Align(
              alignment: Alignment.centerLeft,
              child: FilterChip(
                label: const Text('Pretty print'),
                selected: _pretty,
                onSelected: (value) {
                  setState(() => _pretty = value);
                  _parse();
                },
              ),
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
                        'Raw HTTP input',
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
                          _parse();
                        },
                        hint:
                            'GET /users?page=2 HTTP/1.1\nHost: example.com\nCookie: session=abc; theme=dark',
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
                        'Parsed JSON',
                        style: theme.textTheme.titleSmall?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ),
                  if (_error.isNotEmpty)
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 12),
                      child: Align(
                        alignment: Alignment.centerLeft,
                        child: Text(
                          _error,
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: Colors.red,
                          ),
                        ),
                      ),
                    ),
                  Expanded(
                    child: Padding(
                      padding: const EdgeInsets.all(12),
                      child: ThemedCodeEditor(
                        initialValue: _output,
                        onChanged: (_) {},
                        readOnly: true,
                        hint: 'Parsed request/response will appear here',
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
              if (_typeLabel.isNotEmpty) _typeLabel else 'HTTP headers',
              if (_typeLabel.isNotEmpty) '$_headerCount headers',
              if (_error.isNotEmpty) 'Error',
              '${_input.length} chars',
            ],
          ),
        ],
      ),
    );
  }
}
