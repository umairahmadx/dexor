import 'package:flutter/material.dart';

import '../../../core/widgets/shared_widgets.dart';

class ParsedUserAgent {
  const ParsedUserAgent({
    required this.raw,
    required this.browserName,
    required this.browserVersion,
    required this.engineName,
    required this.engineVersion,
    required this.osName,
    required this.osVersion,
    required this.deviceType,
    required this.vendor,
    required this.model,
    required this.isBot,
  });

  final String raw;
  final String browserName;
  final String browserVersion;
  final String engineName;
  final String engineVersion;
  final String osName;
  final String osVersion;
  final String deviceType;
  final String vendor;
  final String model;
  final bool isBot;
}

const _botTokens = <String, String>{
  'googlebot': 'Googlebot',
  'bingbot': 'Bingbot',
  'duckduckbot': 'DuckDuckBot',
  'baiduspider': 'Baiduspider',
  'yandexbot': 'YandexBot',
  'twitterbot': 'Twitterbot',
  'facebookexternalhit': 'FacebookExternalHit',
  'linkedinbot': 'LinkedInBot',
  'applebot': 'Applebot',
  'slurp': 'Yahoo! Slurp',
  'curl': 'curl',
  'wget': 'Wget',
  'python-requests': 'python-requests',
  'go-http-client': 'Go-http-client',
  'okhttp': 'OkHttp',
  'postmanruntime': 'PostmanRuntime',
};

String _group(String input, String pattern) {
  final match = RegExp(pattern, caseSensitive: false).firstMatch(input);
  return match?.group(1) ?? '';
}

/// Parses a browser, bot, or HTTP client User-Agent string.
ParsedUserAgent parseUserAgent(String input) {
  final raw = input.trim();
  if (raw.isEmpty) {
    throw const FormatException('Enter a User-Agent string.');
  }
  final lower = raw.toLowerCase();
  String? botName;
  String? botKey;
  for (final entry in _botTokens.entries) {
    if (lower.contains(entry.key)) {
      botKey = entry.key;
      botName = entry.value;
      break;
    }
  }
  final isBot = botName != null;
  var browserName = 'Unknown';
  var browserVersion = '';
  if (botName != null && botKey != null) {
    browserName = botName;
    browserVersion = _group(raw, '${RegExp.escape(botKey)}/([0-9.]+)');
  } else {
    final chromeVersion = _group(raw, r'(?:Chrome|CriOS)/([0-9.]+)');
    if (RegExp(r'Edg(?:e|A|iOS)?/', caseSensitive: false).hasMatch(raw)) {
      browserName = 'Edge';
      browserVersion = _group(raw, r'Edg(?:e|A|iOS)?/([0-9.]+)');
    } else if (RegExp(
      r'(?:OPR|Opera)[/ ]([0-9.]+)',
      caseSensitive: false,
    ).hasMatch(raw)) {
      browserName = 'Opera';
      browserVersion = _group(raw, r'(?:OPR)[/ ]([0-9.]+)');
      if (browserVersion.isEmpty) {
        browserVersion = _group(raw, r'Opera[/ ]([0-9.]+)');
      }
    } else if (RegExp(r'SamsungBrowser/', caseSensitive: false).hasMatch(raw)) {
      browserName = 'Samsung Internet';
      browserVersion = _group(raw, r'SamsungBrowser/([0-9.]+)');
    } else if (RegExp(
      r'(?:Firefox|FxiOS)/',
      caseSensitive: false,
    ).hasMatch(raw)) {
      browserName = 'Firefox';
      browserVersion = _group(raw, r'(?:Firefox|FxiOS)/([0-9.]+)');
    } else if (chromeVersion.isNotEmpty) {
      browserName = 'Chrome';
      browserVersion = chromeVersion;
    } else if (raw.contains('Safari/') &&
        RegExp(r'Version/[0-9.]+', caseSensitive: false).hasMatch(raw)) {
      browserName = 'Safari';
      browserVersion = _group(raw, r'Version/([0-9.]+)');
    } else if (raw.contains('Safari/')) {
      browserName = 'Safari';
      browserVersion = _group(raw, r'Safari/([0-9.]+)');
    } else if (raw.contains('MSIE ') || raw.contains('Trident/')) {
      browserName = 'Internet Explorer';
      browserVersion = _group(raw, r'MSIE ([0-9.]+)');
      if (browserVersion.isEmpty) {
        browserVersion = _group(raw, r'rv:([0-9.]+)');
      }
    } else {
      final fallback = RegExp(
        r'^([A-Za-z][A-Za-z0-9._-]*)/([0-9.]+)',
      ).firstMatch(raw);
      if (fallback != null) {
        browserName = fallback.group(1)!;
        browserVersion = fallback.group(2)!;
      }
    }
  }

  final webkitVersion = _group(raw, r'AppleWebKit/([0-9.]+)');
  final geckoVersion = _group(raw, r'Gecko/([0-9.]+)');
  final tridentVersion = _group(raw, r'Trident/([0-9.]+)');
  final blinkBrowser = const {
    'Chrome',
    'Edge',
    'Opera',
    'Samsung Internet',
  }.contains(browserName);
  var engineName = 'Unknown';
  var engineVersion = '';
  if (tridentVersion.isNotEmpty) {
    engineName = 'Trident';
    engineVersion = tridentVersion;
  } else if (browserName == 'Firefox' && geckoVersion.isNotEmpty) {
    engineName = 'Gecko';
    engineVersion = geckoVersion;
  } else if (blinkBrowser) {
    engineName = 'Blink';
    engineVersion = _group(raw, r'(?:Chrome|CriOS)/([0-9.]+)').isNotEmpty
        ? _group(raw, r'(?:Chrome|CriOS)/([0-9.]+)')
        : browserVersion;
  } else if (webkitVersion.isNotEmpty) {
    engineName = 'WebKit';
    engineVersion = webkitVersion;
  } else if (geckoVersion.isNotEmpty) {
    engineName = 'Gecko';
    engineVersion = geckoVersion;
  }

  var osName = 'Unknown';
  var osVersion = '';
  var deviceType = 'Unknown';
  var vendor = '';
  var model = '';
  if (RegExp(r'Windows NT ([0-9.]+)').hasMatch(raw)) {
    osName = 'Windows';
    osVersion = _group(raw, r'Windows NT ([0-9.]+)');
    const windowsLabels = {
      '10.0': '10/11',
      '6.3': '8.1',
      '6.2': '8',
      '6.1': '7',
      '6.0': 'Vista',
      '5.2': 'XP x64',
      '5.1': 'XP',
    };
    osVersion = windowsLabels[osVersion] ?? osVersion;
    deviceType = 'Desktop';
  } else if (RegExp(r'Android ([0-9.]+)').hasMatch(raw)) {
    osName = 'Android';
    osVersion = _group(raw, r'Android ([0-9.]+)');
    deviceType = raw.contains('Mobile') ? 'Mobile' : 'Tablet';
    final modelMatch = RegExp(
      r'Android [^;)]+;\s*([^;)]+?)(?:\s+Build/|;|\))',
    ).firstMatch(raw);
    model = modelMatch?.group(1)?.trim() ?? '';
    final lowerModel = model.toLowerCase();
    if (lowerModel.startsWith('sm-') || lowerModel.contains('samsung')) {
      vendor = 'Samsung';
    } else if (lowerModel.startsWith('pixel')) {
      vendor = 'Google';
    } else if (lowerModel.startsWith('redmi') ||
        lowerModel.startsWith('mi ') ||
        lowerModel.startsWith('mi-') ||
        lowerModel.contains('xiaomi')) {
      vendor = 'Xiaomi';
    } else if (lowerModel.startsWith('oneplus')) {
      vendor = 'OnePlus';
    } else if (lowerModel.startsWith('cph') || lowerModel.contains('oppo')) {
      vendor = 'OPPO';
    } else if (lowerModel.startsWith('moto')) {
      vendor = 'Motorola';
    }
  } else if (RegExp(
    r'(?:iPhone|iPad|iPod)',
    caseSensitive: false,
  ).hasMatch(raw)) {
    final isTablet = RegExp(r'iPad', caseSensitive: false).hasMatch(raw);
    osName = isTablet ? 'iPadOS' : 'iOS';
    osVersion = _group(
      raw,
      r'(?:CPU (?:iPhone )?OS|iPhone OS) ([0-9_]+)',
    ).replaceAll('_', '.');
    deviceType = isTablet ? 'Tablet' : 'Mobile';
    vendor = 'Apple';
    model = isTablet
        ? 'iPad'
        : RegExp(r'iPod', caseSensitive: false).hasMatch(raw)
        ? 'iPod'
        : 'iPhone';
  } else if (RegExp(r'CrOS', caseSensitive: false).hasMatch(raw)) {
    osName = 'Chrome OS';
    osVersion = _group(raw, r'CrOS \S+ ([0-9.]+)');
    deviceType = 'Desktop';
  } else if (RegExp(
    r'Mac OS X ([0-9_]+)',
    caseSensitive: false,
  ).hasMatch(raw)) {
    osName = 'macOS';
    osVersion = _group(raw, r'Mac OS X ([0-9_]+)').replaceAll('_', '.');
    deviceType = 'Desktop';
  } else if (raw.contains('Linux')) {
    osName = 'Linux';
    deviceType = 'Desktop';
  }
  if (isBot) deviceType = 'Bot';
  return ParsedUserAgent(
    raw: raw,
    browserName: browserName,
    browserVersion: browserVersion,
    engineName: engineName,
    engineVersion: engineVersion,
    osName: osName,
    osVersion: osVersion,
    deviceType: deviceType,
    vendor: vendor,
    model: model,
    isBot: isBot,
  );
}

class UserAgentParserScreen extends StatefulWidget {
  const UserAgentParserScreen({super.key});

  @override
  State<UserAgentParserScreen> createState() => _UserAgentParserScreenState();
}

class _UserAgentParserScreenState extends State<UserAgentParserScreen> {
  final _controller = TextEditingController();
  ParsedUserAgent? _result;
  String _error = '';

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _parse(String value) {
    if (value.trim().isEmpty) {
      setState(() {
        _result = null;
        _error = '';
      });
      return;
    }
    try {
      final result = parseUserAgent(value);
      setState(() {
        _result = result;
        _error = '';
      });
    } on FormatException catch (error) {
      setState(() {
        _result = null;
        _error = error.message;
      });
    }
  }

  String _orUnknown(String value) => value.isEmpty ? 'Unknown' : value;

  String _report(ParsedUserAgent agent) => [
    'Browser: ${_orUnknown(agent.browserName)}',
    'Browser version: ${_orUnknown(agent.browserVersion)}',
    'Engine: ${_orUnknown(agent.engineName)}',
    'Engine version: ${_orUnknown(agent.engineVersion)}',
    'Operating system: ${_orUnknown(agent.osName)}',
    'OS version: ${_orUnknown(agent.osVersion)}',
    'Device type: ${agent.deviceType}',
    'Vendor: ${_orUnknown(agent.vendor)}',
    'Model: ${_orUnknown(agent.model)}',
    'Bot: ${agent.isBot ? 'Yes' : 'No'}',
  ].join('\n');

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final result = _result;
    return Scaffold(
      appBar: AppBar(
        title: const Text('User-Agent Parser'),
        actions: [
          if (result != null)
            CopyButton(text: _report(result), label: 'Report'),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text(
            'Detect browser, engine, operating system, device type, and bot '
            'clients from a User-Agent string.',
            style: theme.textTheme.bodyMedium,
          ),
          const SizedBox(height: 16),
          TextField(
            controller: _controller,
            minLines: 2,
            maxLines: 4,
            onChanged: _parse,
            decoration: const InputDecoration(
              labelText: 'User-Agent string',
              hintText:
                  'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 Chrome/120.0.0.0 Safari/537.36',
              helperText: 'Paste a browser, bot, or HTTP client User-Agent.',
              alignLabelWithHint: true,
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
          if (result != null) ...[
            const SizedBox(height: 16),
            Card(
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: Column(
                  children: [
                    _UaRow(
                      label: 'Browser',
                      value: _orUnknown(result.browserName),
                    ),
                    _UaRow(
                      label: 'Browser version',
                      value: _orUnknown(result.browserVersion),
                    ),
                    _UaRow(
                      label: 'Engine',
                      value: _orUnknown(result.engineName),
                    ),
                    _UaRow(
                      label: 'Engine version',
                      value: _orUnknown(result.engineVersion),
                    ),
                    _UaRow(
                      label: 'Operating system',
                      value: _orUnknown(result.osName),
                    ),
                    _UaRow(
                      label: 'OS version',
                      value: _orUnknown(result.osVersion),
                    ),
                    _UaRow(label: 'Device type', value: result.deviceType),
                    _UaRow(label: 'Vendor', value: _orUnknown(result.vendor)),
                    _UaRow(label: 'Model', value: _orUnknown(result.model)),
                    _UaRow(label: 'Bot', value: result.isBot ? 'Yes' : 'No'),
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

class _UaRow extends StatelessWidget {
  const _UaRow({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 5),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 130,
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
