import 'package:flutter/material.dart';

import '../../../core/widgets/shared_widgets.dart';

class SecurityHeadersOptions {
  const SecurityHeadersOptions({
    this.hstsMaxAge = 31536000,
    this.hstsIncludeSubDomains = true,
    this.hstsPreload = false,
    this.xFrameOptions = 'DENY',
    this.noSniff = true,
    this.referrerPolicy = 'strict-origin-when-cross-origin',
    this.disableGeolocation = true,
    this.disableCamera = true,
    this.disableMicrophone = true,
    this.disablePayment = false,
    this.disableUsb = false,
  });

  final int hstsMaxAge;
  final bool hstsIncludeSubDomains;
  final bool hstsPreload;
  final String xFrameOptions;
  final bool noSniff;
  final String referrerPolicy;
  final bool disableGeolocation;
  final bool disableCamera;
  final bool disableMicrophone;
  final bool disablePayment;
  final bool disableUsb;
}

const securityHstsAges = <int>[0, 15552000, 31536000, 63072000];
const securityFrameOptions = <String>['DENY', 'SAMEORIGIN', 'omit'];
const securityReferrerPolicies = <String>[
  'no-referrer',
  'strict-origin',
  'strict-origin-when-cross-origin',
  'no-referrer-when-downgrade',
  'origin',
  'origin-when-cross-origin',
  'unsafe-url',
  'omit',
];

String formatHstsAge(int seconds) {
  return switch (seconds) {
    0 => 'Disabled (0)',
    15552000 => '180 days (15552000)',
    31536000 => '1 year (31536000)',
    63072000 => '2 years (63072000)',
    _ => '$seconds seconds',
  };
}

void validateSecurityHeadersOptions(SecurityHeadersOptions options) {
  if (options.hstsMaxAge < 0 || options.hstsMaxAge > 63072000) {
    throw ArgumentError('HSTS max age must be between 0 and 63072000 seconds.');
  }
  if (!securityFrameOptions.contains(options.xFrameOptions)) {
    throw ArgumentError('X-Frame-Options must be DENY, SAMEORIGIN, or omit.');
  }
  if (!securityReferrerPolicies.contains(options.referrerPolicy)) {
    throw ArgumentError('Invalid Referrer-Policy value.');
  }
}

List<String> buildSecurityHeaderLines(SecurityHeadersOptions options) {
  validateSecurityHeadersOptions(options);
  final lines = <String>[];
  if (options.hstsMaxAge == 0) {
    lines.add('Strict-Transport-Security: max-age=0');
  } else {
    final hsts = StringBuffer(
      'Strict-Transport-Security: max-age=${options.hstsMaxAge}',
    );
    if (options.hstsIncludeSubDomains) hsts.write('; includeSubDomains');
    if (options.hstsPreload) hsts.write('; preload');
    lines.add(hsts.toString());
  }
  if (options.xFrameOptions != 'omit') {
    lines.add('X-Frame-Options: ${options.xFrameOptions}');
  }
  if (options.noSniff) {
    lines.add('X-Content-Type-Options: nosniff');
  }
  if (options.referrerPolicy != 'omit') {
    lines.add('Referrer-Policy: ${options.referrerPolicy}');
  }
  final permissions = <String>[];
  if (options.disableGeolocation) permissions.add('geolocation=()');
  if (options.disableCamera) permissions.add('camera=()');
  if (options.disableMicrophone) permissions.add('microphone=()');
  if (options.disablePayment) permissions.add('payment=()');
  if (options.disableUsb) permissions.add('usb=()');
  if (permissions.isNotEmpty) {
    lines.add('Permissions-Policy: ${permissions.join(', ')}');
  }
  return lines;
}

String buildSecurityHeaders(SecurityHeadersOptions options) =>
    buildSecurityHeaderLines(options).join('\n');

class SecurityHeadersScreen extends StatefulWidget {
  const SecurityHeadersScreen({super.key});

  @override
  State<SecurityHeadersScreen> createState() => _SecurityHeadersScreenState();
}

class _SecurityHeadersScreenState extends State<SecurityHeadersScreen> {
  int _hstsMaxAge = 31536000;
  bool _hstsIncludeSubDomains = true;
  bool _hstsPreload = false;
  String _xFrameOptions = 'DENY';
  bool _noSniff = true;
  String _referrerPolicy = 'strict-origin-when-cross-origin';
  bool _disableGeolocation = true;
  bool _disableCamera = true;
  bool _disableMicrophone = true;
  bool _disablePayment = false;
  bool _disableUsb = false;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    var headers = '';
    var headerCount = 0;
    var error = '';
    try {
      final options = SecurityHeadersOptions(
        hstsMaxAge: _hstsMaxAge,
        hstsIncludeSubDomains: _hstsIncludeSubDomains,
        hstsPreload: _hstsPreload,
        xFrameOptions: _xFrameOptions,
        noSniff: _noSniff,
        referrerPolicy: _referrerPolicy,
        disableGeolocation: _disableGeolocation,
        disableCamera: _disableCamera,
        disableMicrophone: _disableMicrophone,
        disablePayment: _disablePayment,
        disableUsb: _disableUsb,
      );
      final lines = buildSecurityHeaderLines(options);
      headerCount = lines.length;
      headers = lines.join('\n');
    } on ArgumentError catch (exception) {
      error = '${exception.message}';
    }
    return Scaffold(
      appBar: AppBar(title: const Text('Security Headers Generator')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text(
            'Generate recommended HTTP security response headers including '
            'HSTS, frame protection, MIME sniffing, referrer, and permissions '
            'policies.',
            style: theme.textTheme.bodyMedium,
          ),
          const SizedBox(height: 16),
          DropdownButtonFormField<int>(
            isExpanded: true,
            initialValue: _hstsMaxAge,
            decoration: const InputDecoration(
              labelText: 'HSTS max age',
              border: OutlineInputBorder(),
            ),
            items: securityHstsAges
                .map(
                  (seconds) => DropdownMenuItem(
                    value: seconds,
                    child: Text(formatHstsAge(seconds)),
                  ),
                )
                .toList(),
            onChanged: (value) =>
                setState(() => _hstsMaxAge = value ?? 31536000),
          ),
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            title: const Text('Include subdomains'),
            subtitle: const Text('Applies HSTS to all subdomains.'),
            value: _hstsIncludeSubDomains,
            onChanged: (value) =>
                setState(() => _hstsIncludeSubDomains = value),
          ),
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            title: const Text('HSTS preload'),
            subtitle: const Text('Opt into browser preload lists.'),
            value: _hstsPreload,
            onChanged: (value) => setState(() => _hstsPreload = value),
          ),
          const SizedBox(height: 8),
          DropdownButtonFormField<String>(
            isExpanded: true,
            initialValue: _xFrameOptions,
            decoration: const InputDecoration(
              labelText: 'X-Frame-Options',
              border: OutlineInputBorder(),
            ),
            items: securityFrameOptions
                .map(
                  (value) => DropdownMenuItem(
                    value: value,
                    child: Text(value == 'omit' ? 'Omit header' : value),
                  ),
                )
                .toList(),
            onChanged: (value) =>
                setState(() => _xFrameOptions = value ?? 'DENY'),
          ),
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            title: const Text('Block MIME sniffing'),
            subtitle: const Text('X-Content-Type-Options: nosniff'),
            value: _noSniff,
            onChanged: (value) => setState(() => _noSniff = value),
          ),
          const SizedBox(height: 8),
          DropdownButtonFormField<String>(
            isExpanded: true,
            initialValue: _referrerPolicy,
            decoration: const InputDecoration(
              labelText: 'Referrer-Policy',
              border: OutlineInputBorder(),
            ),
            items: securityReferrerPolicies
                .map(
                  (value) => DropdownMenuItem(
                    value: value,
                    child: Text(value == 'omit' ? 'Omit header' : value),
                  ),
                )
                .toList(),
            onChanged: (value) => setState(
              () =>
                  _referrerPolicy = value ?? 'strict-origin-when-cross-origin',
            ),
          ),
          const SizedBox(height: 16),
          Text('Permissions-Policy', style: theme.textTheme.titleSmall),
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            title: const Text('Disable geolocation'),
            value: _disableGeolocation,
            onChanged: (value) => setState(() => _disableGeolocation = value),
          ),
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            title: const Text('Disable camera'),
            value: _disableCamera,
            onChanged: (value) => setState(() => _disableCamera = value),
          ),
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            title: const Text('Disable microphone'),
            value: _disableMicrophone,
            onChanged: (value) => setState(() => _disableMicrophone = value),
          ),
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            title: const Text('Disable payment'),
            value: _disablePayment,
            onChanged: (value) => setState(() => _disablePayment = value),
          ),
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            title: const Text('Disable USB'),
            value: _disableUsb,
            onChanged: (value) => setState(() => _disableUsb = value),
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
                          'Security headers',
                          style: theme.textTheme.titleSmall?.copyWith(
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                      CopyButton(text: headers),
                    ],
                  ),
                  const SizedBox(height: 8),
                  ThemedCodeEditor(
                    initialValue: headers,
                    onChanged: (_) {},
                    readOnly: true,
                    minLines: 6,
                    maxLines: 12,
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),
          ToolStatusBar(
            info: [
              '$headerCount header(s)',
              _hstsMaxAge == 0 ? 'HSTS disabled' : formatHstsAge(_hstsMaxAge),
            ],
          ),
        ],
      ),
    );
  }
}
