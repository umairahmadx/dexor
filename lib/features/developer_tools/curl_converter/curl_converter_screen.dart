import 'dart:convert';

import 'package:flutter/material.dart';

import '../../../core/widgets/shared_widgets.dart';

enum CurlTarget { javascriptFetch, pythonRequests, dartHttp, goNetHttp }

extension CurlTargetX on CurlTarget {
  String get label => switch (this) {
    CurlTarget.javascriptFetch => 'JavaScript (fetch)',
    CurlTarget.pythonRequests => 'Python (requests)',
    CurlTarget.dartHttp => 'Dart (http)',
    CurlTarget.goNetHttp => 'Go (net/http)',
  };
}

class CurlRequest {
  const CurlRequest({
    required this.method,
    required this.url,
    this.headers = const {},
    this.body = '',
  });

  final String method;
  final String url;
  final Map<String, String> headers;
  final String body;
}

/// Splits a shell-style command into tokens, honoring quotes and continuations.
List<String> splitCurlTokens(String command) {
  final tokens = <String>[];
  final current = StringBuffer();
  var hasToken = false;
  var quote = '';
  var index = 0;
  while (index < command.length) {
    final char = command[index];
    if (quote.isNotEmpty) {
      if (char == quote) {
        quote = '';
        index++;
        continue;
      }
      if (quote == '"' && char == r'\' && index + 1 < command.length) {
        final next = command[index + 1];
        if (next == '\n') {
          index += 2;
          continue;
        }
        if (next == '\r' &&
            index + 2 < command.length &&
            command[index + 2] == '\n') {
          index += 3;
          continue;
        }
        current.write(next);
        index += 2;
        continue;
      }
      current.write(char);
      index++;
      continue;
    }
    if (char == r'\') {
      if (index + 1 < command.length) {
        final next = command[index + 1];
        if (next == '\n') {
          index += 2;
          continue;
        }
        if (next == '\r' &&
            index + 2 < command.length &&
            command[index + 2] == '\n') {
          index += 3;
          continue;
        }
        current.write(next);
        index += 2;
        continue;
      }
      index++;
      continue;
    }
    if (char == "'" || char == '"') {
      quote = char;
      hasToken = true;
      index++;
      continue;
    }
    if (char.trim().isEmpty) {
      if (hasToken) {
        tokens.add(current.toString());
        current.clear();
        hasToken = false;
      }
      index++;
      continue;
    }
    current.write(char);
    hasToken = true;
    index++;
  }
  if (quote.isNotEmpty) {
    throw const FormatException('Unterminated quote in cURL command.');
  }
  if (hasToken) tokens.add(current.toString());
  return tokens;
}

String? _optionValue(List<String> tokens, int index, String option) {
  final token = tokens[index];
  if (token == option) {
    if (index + 1 >= tokens.length) {
      throw FormatException('Missing value for $option.');
    }
    return null;
  }
  if (token.startsWith('$option=')) {
    return token.substring(option.length + 1);
  }
  return null;
}

bool _matchesOption(String token, String option) =>
    token == option || token.startsWith('$option=');

/// Parses a common cURL command into method, URL, headers, and body.
CurlRequest parseCurlCommand(String command) {
  final tokens = splitCurlTokens(command.trim());
  if (tokens.isEmpty) {
    throw const FormatException('Enter a cURL command.');
  }
  final executable = tokens.first.split(RegExp(r'[\\/]')).last.toLowerCase();
  if (executable != 'curl') {
    throw const FormatException('Command must start with "curl".');
  }
  var method = '';
  var url = '';
  final headers = <String, String>{};
  final dataParts = <String>[];
  final queryParts = <String>[];
  var getFlag = false;
  var afterSeparator = false;

  String takeValue(int index, String option) {
    final inline = _optionValue(tokens, index, option);
    if (inline != null) return inline;
    if (index + 1 >= tokens.length) {
      throw FormatException('Missing value for $option.');
    }
    return tokens[index + 1];
  }

  int skipCount(int index, String option) =>
      tokens[index].startsWith('$option=') ? 1 : 2;

  void addHeader(String header) {
    final colon = header.indexOf(':');
    if (colon <= 0) {
      throw FormatException(
        'Invalid header "$header". Expected "Name: Value".',
      );
    }
    final name = header.substring(0, colon).trim();
    final value = header.substring(colon + 1).trim();
    if (name.isEmpty) throw FormatException('Invalid header "$header".');
    headers[name] = value;
  }

  for (var index = 1; index < tokens.length; index++) {
    final token = tokens[index];
    if (!afterSeparator && token == '--') {
      afterSeparator = true;
      continue;
    }
    if (afterSeparator || !token.startsWith('-') || token == '-') {
      if (url.isEmpty) {
        url = token;
      } else {
        throw const FormatException('Only one URL is supported.');
      }
      continue;
    }
    if (_matchesOption(token, '-X') || _matchesOption(token, '--request')) {
      final option = token.startsWith('--') ? '--request' : '-X';
      method = takeValue(index, option).toUpperCase();
      index += skipCount(index, option) - 1;
      continue;
    }
    if (_matchesOption(token, '-H') || _matchesOption(token, '--header')) {
      final option = token.startsWith('--') ? '--header' : '-H';
      addHeader(takeValue(index, option));
      index += skipCount(index, option) - 1;
      continue;
    }
    if (_matchesOption(token, '-d') ||
        _matchesOption(token, '--data') ||
        _matchesOption(token, '--data-raw') ||
        _matchesOption(token, '--data-binary') ||
        _matchesOption(token, '--data-ascii') ||
        _matchesOption(token, '--data-urlencode')) {
      final option = token.startsWith('--') ? token.split('=').first : '-d';
      final value = takeValue(index, option);
      if (getFlag) {
        queryParts.add(value);
      } else {
        dataParts.add(value);
      }
      index += skipCount(index, option) - 1;
      continue;
    }
    if (_matchesOption(token, '--json')) {
      final value = takeValue(index, '--json');
      dataParts.add(value);
      headers.putIfAbsent('Content-Type', () => 'application/json');
      headers.putIfAbsent('Accept', () => 'application/json');
      index += skipCount(index, '--json') - 1;
      continue;
    }
    if (_matchesOption(token, '-u') || _matchesOption(token, '--user')) {
      final option = token.startsWith('--') ? '--user' : '-u';
      final credentials = takeValue(index, option);
      final colon = credentials.indexOf(':');
      final user = colon >= 0 ? credentials.substring(0, colon) : credentials;
      final password = colon >= 0 ? credentials.substring(colon + 1) : '';
      final encoded = base64.encode(utf8.encode('$user:$password'));
      headers['Authorization'] = 'Basic $encoded';
      index += skipCount(index, option) - 1;
      continue;
    }
    if (_matchesOption(token, '-A') || _matchesOption(token, '--user-agent')) {
      final option = token.startsWith('--') ? '--user-agent' : '-A';
      headers['User-Agent'] = takeValue(index, option);
      index += skipCount(index, option) - 1;
      continue;
    }
    if (_matchesOption(token, '-b') || _matchesOption(token, '--cookie')) {
      final option = token.startsWith('--') ? '--cookie' : '-b';
      final cookie = takeValue(index, option);
      headers['Cookie'] = headers.containsKey('Cookie')
          ? '${headers['Cookie']}; $cookie'
          : cookie;
      index += skipCount(index, option) - 1;
      continue;
    }
    if (_matchesOption(token, '-e') || _matchesOption(token, '--referer')) {
      final option = token.startsWith('--') ? '--referer' : '-e';
      headers['Referer'] = takeValue(index, option);
      index += skipCount(index, option) - 1;
      continue;
    }
    if (_matchesOption(token, '--url')) {
      url = takeValue(index, '--url');
      index += skipCount(index, '--url') - 1;
      continue;
    }
    if (token == '-G' || token == '--get') {
      getFlag = true;
      continue;
    }
    if (token == '-I' || token == '--head') {
      method = 'HEAD';
      continue;
    }
    if (token == '-F' || token == '--form' || token.startsWith('--form=')) {
      throw const FormatException('Multipart form data (-F) is not supported.');
    }
    const skipFlags = {
      '-L',
      '--location',
      '-s',
      '--silent',
      '-S',
      '--show-error',
      '-i',
      '--include',
      '-k',
      '--insecure',
      '-v',
      '--verbose',
      '--compressed',
      '--fail',
      '-f',
      '-N',
      '--no-buffer',
    };
    if (skipFlags.contains(token)) continue;
    if (token.startsWith('-') &&
        !token.startsWith('--') &&
        token.length > 2 &&
        token
            .substring(1)
            .split('')
            .every(const {'s', 'S', 'L', 'k', 'v', 'i', 'f', 'N'}.contains)) {
      continue;
    }
    if (token.startsWith('--connect-timeout') ||
        token.startsWith('--max-time') ||
        token == '-m' ||
        token == '--retry') {
      index++;
      continue;
    }
    throw FormatException('Unsupported cURL option "$token".');
  }

  if (url.isEmpty) {
    throw const FormatException('No URL found in cURL command.');
  }
  final lowerUrl = url.toLowerCase();
  if (!lowerUrl.startsWith('http://') && !lowerUrl.startsWith('https://')) {
    throw const FormatException('URL must start with http:// or https://.');
  }
  if (getFlag) {
    queryParts.insertAll(0, dataParts);
    dataParts.clear();
  }
  if (queryParts.isNotEmpty) {
    final query = queryParts.join('&');
    url = '$url${url.contains('?') ? '&' : '?'}$query';
  }
  final body = dataParts.join('&');
  if (method.isEmpty) method = body.isEmpty ? 'GET' : 'POST';
  return CurlRequest(
    method: method,
    url: url,
    headers: Map<String, String>.unmodifiable(headers),
    body: body,
  );
}

String _jsonString(String value) => jsonEncode(value);
String _dartString(String value) => jsonEncode(value).replaceAll(r'$', r'\$');

String _generateJavaScript(CurlRequest request) {
  final buffer = StringBuffer()
    ..writeln('const response = await fetch(${_jsonString(request.url)}, {')
    ..writeln('  method: ${_jsonString(request.method)},');
  if (request.headers.isNotEmpty) {
    buffer.writeln('  headers: {');
    for (final entry in request.headers.entries) {
      buffer.writeln(
        '    ${_jsonString(entry.key)}: ${_jsonString(entry.value)},',
      );
    }
    buffer.writeln('  },');
  }
  if (request.body.isNotEmpty) {
    buffer.writeln('  body: ${_jsonString(request.body)},');
  }
  buffer
    ..writeln('});')
    ..writeln('const text = await response.text();')
    ..writeln('console.log(text);');
  return buffer.toString().trimRight();
}

String _generatePython(CurlRequest request) {
  final buffer = StringBuffer()
    ..writeln('import requests')
    ..writeln()
    ..writeln('url = ${_jsonString(request.url)}');
  if (request.headers.isNotEmpty) {
    buffer
      ..writeln()
      ..writeln('headers = {');
    for (final entry in request.headers.entries) {
      buffer.writeln(
        '    ${_jsonString(entry.key)}: ${_jsonString(entry.value)},',
      );
    }
    buffer.writeln('}');
  }
  if (request.body.isNotEmpty) {
    buffer
      ..writeln()
      ..writeln('payload = ${_jsonString(request.body)}');
  }
  final args = <String>[_jsonString(request.method), 'url'];
  if (request.headers.isNotEmpty) args.add('headers=headers');
  if (request.body.isNotEmpty) args.add('data=payload');
  buffer
    ..writeln()
    ..writeln('response = requests.request(${args.join(', ')})')
    ..writeln('print(response.status_code)')
    ..writeln('print(response.text)');
  return buffer.toString().trimRight();
}

String _generateDart(CurlRequest request) {
  final buffer = StringBuffer()
    ..writeln("import 'package:http/http.dart' as http;")
    ..writeln()
    ..writeln('Future<void> main() async {')
    ..writeln(
      '  final request = http.Request(${_dartString(request.method)}, Uri.parse(${_dartString(request.url)}));',
    );
  if (request.headers.isNotEmpty) {
    buffer.writeln('  request.headers.addAll({');
    for (final entry in request.headers.entries) {
      buffer.writeln(
        '    ${_dartString(entry.key)}: ${_dartString(entry.value)},',
      );
    }
    buffer.writeln('  });');
  }
  if (request.body.isNotEmpty) {
    buffer.writeln('  request.body = ${_dartString(request.body)};');
  }
  buffer
    ..writeln('  final streamed = await request.send();')
    ..writeln('  final response = await http.Response.fromStream(streamed);')
    ..writeln('  print(response.statusCode);')
    ..writeln('  print(response.body);')
    ..writeln('}');
  return buffer.toString().trimRight();
}

String _generateGo(CurlRequest request) {
  final imports = <String>['"fmt"', '"io"', '"net/http"'];
  if (request.body.isNotEmpty) imports.add('"strings"');
  final buffer = StringBuffer()
    ..writeln('package main')
    ..writeln()
    ..writeln('import (');
  for (final item in imports) {
    buffer.writeln('    $item');
  }
  buffer
    ..writeln(')')
    ..writeln()
    ..writeln('func main() {');
  final bodyArgument = request.body.isEmpty
      ? 'nil'
      : 'strings.NewReader(${_jsonString(request.body)})';
  buffer
    ..writeln(
      '    req, err := http.NewRequest(${_jsonString(request.method)}, ${_jsonString(request.url)}, $bodyArgument)',
    )
    ..writeln('    if err != nil {')
    ..writeln('        panic(err)')
    ..writeln('    }');
  for (final entry in request.headers.entries) {
    buffer.writeln(
      '    req.Header.Set(${_jsonString(entry.key)}, ${_jsonString(entry.value)})',
    );
  }
  buffer
    ..writeln('    resp, err := http.DefaultClient.Do(req)')
    ..writeln('    if err != nil {')
    ..writeln('        panic(err)')
    ..writeln('    }')
    ..writeln('    defer resp.Body.Close()')
    ..writeln('    body, _ := io.ReadAll(resp.Body)')
    ..writeln('    fmt.Println(resp.StatusCode)')
    ..writeln('    fmt.Println(string(body))')
    ..writeln('}');
  return buffer.toString().trimRight();
}

/// Generates HTTP client code for a parsed cURL request.
String generateCurlCode(CurlRequest request, CurlTarget target) {
  return switch (target) {
    CurlTarget.javascriptFetch => _generateJavaScript(request),
    CurlTarget.pythonRequests => _generatePython(request),
    CurlTarget.dartHttp => _generateDart(request),
    CurlTarget.goNetHttp => _generateGo(request),
  };
}

String convertCurlToCode(String command, CurlTarget target) =>
    generateCurlCode(parseCurlCommand(command), target);

class CurlConverterScreen extends StatefulWidget {
  const CurlConverterScreen({super.key});

  @override
  State<CurlConverterScreen> createState() => _CurlConverterScreenState();
}

class _CurlConverterScreenState extends State<CurlConverterScreen> {
  String _input = '';
  String _output = '';
  String _error = '';
  CurlTarget _target = CurlTarget.javascriptFetch;

  void _convert() {
    if (_input.trim().isEmpty) {
      setState(() {
        _output = '';
        _error = '';
      });
      return;
    }
    try {
      final output = convertCurlToCode(_input, _target);
      setState(() {
        _output = output;
        _error = '';
      });
    } catch (error) {
      setState(() {
        _output = '';
        _error = error is FormatException ? error.message : 'Error: $error';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(
        title: const Text('cURL to Code Converter'),
        actions: [
          if (_output.isNotEmpty) CopyButton(text: _output, label: 'Copy code'),
        ],
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(12, 12, 12, 0),
            child: SizedBox(
              width: 240,
              child: DropdownButtonFormField<CurlTarget>(
                initialValue: _target,
                isExpanded: true,
                decoration: const InputDecoration(
                  labelText: 'Target language',
                  border: OutlineInputBorder(),
                  isDense: true,
                ),
                items: [
                  for (final target in CurlTarget.values)
                    DropdownMenuItem(value: target, child: Text(target.label)),
                ],
                onChanged: (value) {
                  if (value == null) return;
                  setState(() => _target = value);
                  _convert();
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
                        'cURL command',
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
                          _convert();
                        },
                        hint:
                            "curl -X POST https://api.example.com/items \\\n  -H 'Content-Type: application/json' \\\n  -d '{\"name\":\"Ada\"}'",
                        minLines: 6,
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
                        'Generated code',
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
                        hint: 'Generated HTTP client code will appear here',
                        minLines: 6,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          ToolStatusBar(
            info: [
              _target.label,
              if (_error.isNotEmpty) 'Error',
              '${_input.length} chars',
            ],
          ),
        ],
      ),
    );
  }
}
