import 'dart:io';

import 'package:flutter/material.dart';

import '../../../core/services/file_service.dart';
import '../../../core/widgets/shared_widgets.dart';
import '../core/tools/qr_generator.dart';

enum WifiSecurity { wpa, wep, open }

extension WifiSecurityInfo on WifiSecurity {
  String get label => switch (this) {
    WifiSecurity.wpa => 'WPA/WPA2',
    WifiSecurity.wep => 'WEP',
    WifiSecurity.open => 'Open (no password)',
  };

  String get token => switch (this) {
    WifiSecurity.wpa => 'WPA',
    WifiSecurity.wep => 'WEP',
    WifiSecurity.open => 'nopass',
  };
}

String _escapeWifiValue(String value) {
  final buffer = StringBuffer();
  for (final character in value.split('')) {
    if (character == '\\' ||
        character == ';' ||
        character == ',' ||
        character == ':' ||
        character == '"') {
      buffer.write('\\');
    }
    buffer.write(character);
  }
  return buffer.toString();
}

/// Builds a standard `WIFI:` QR payload with escaped SSID and password values.
String buildWifiQrPayload({
  required String ssid,
  required String password,
  WifiSecurity security = WifiSecurity.wpa,
  bool hidden = false,
}) {
  if (ssid.isEmpty) {
    throw const FormatException('Network name (SSID) is required.');
  }
  if (ssid.length > 128) {
    throw ArgumentError('Network name (SSID) must be at most 128 characters.');
  }
  if (security != WifiSecurity.open && password.isEmpty) {
    throw const FormatException('Password is required for WPA/WEP networks.');
  }
  if (password.length > 128) {
    throw ArgumentError('Password must be at most 128 characters.');
  }
  final fields = <String>[
    'T:${security.token}',
    'S:${_escapeWifiValue(ssid)}',
    if (security != WifiSecurity.open) 'P:${_escapeWifiValue(password)}',
    if (hidden) 'H:true',
  ];
  return 'WIFI:${fields.join(';')};;';
}

class WifiQrScreen extends StatefulWidget {
  const WifiQrScreen({super.key});

  @override
  State<WifiQrScreen> createState() => _WifiQrScreenState();
}

class _WifiQrScreenState extends State<WifiQrScreen> {
  final _qrWidgetKey = GlobalKey<QrGeneratorWidgetState>();
  final _ssidController = TextEditingController(text: 'Dexor Guest');
  final _passwordController = TextEditingController(text: 'offline-tools');
  WifiSecurity _security = WifiSecurity.wpa;
  bool _hidden = false;
  bool _saving = false;
  File? _savedFile;

  @override
  void dispose() {
    _ssidController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (_saving) return;
    setState(() {
      _saving = true;
      _savedFile = null;
    });
    try {
      final state = _qrWidgetKey.currentState;
      if (state == null) {
        throw StateError('QR code is not ready yet.');
      }
      final file = await state.saveToFile();
      if (!mounted) return;
      setState(() => _savedFile = file);
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('QR saved: ${file.path}')));
    } catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text('Error: $error')));
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    String? payload;
    var error = '';
    try {
      payload = buildWifiQrPayload(
        ssid: _ssidController.text,
        password: _passwordController.text,
        security: _security,
        hidden: _hidden,
      );
    } on FormatException catch (caught) {
      error = caught.message;
    } on ArgumentError catch (caught) {
      error = '${caught.message}';
    }
    final savedFile = _savedFile;
    return Scaffold(
      appBar: AppBar(title: const Text('WiFi QR Code Generator')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text(
            'Generate an offline Wi-Fi QR code that phones can scan to join a '
            'network. Special characters in the network name and password are '
            'escaped for the standard WIFI QR payload format.',
            style: theme.textTheme.bodyMedium,
          ),
          const SizedBox(height: 16),
          TextField(
            controller: _ssidController,
            onChanged: (_) => setState(() {
              _savedFile = null;
            }),
            style: const TextStyle(fontFamily: 'monospace'),
            decoration: const InputDecoration(
              labelText: 'Network name (SSID)',
              border: OutlineInputBorder(),
            ),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _passwordController,
            onChanged: (_) => setState(() {
              _savedFile = null;
            }),
            style: const TextStyle(fontFamily: 'monospace'),
            decoration: InputDecoration(
              labelText: 'Password',
              helperText: _security == WifiSecurity.open
                  ? 'Not used for open networks.'
                  : 'WPA/WPA2 or WEP password.',
              border: const OutlineInputBorder(),
            ),
          ),
          const SizedBox(height: 12),
          DropdownButtonFormField<WifiSecurity>(
            initialValue: _security,
            isExpanded: true,
            decoration: const InputDecoration(
              labelText: 'Security',
              border: OutlineInputBorder(),
            ),
            items: [
              for (final security in WifiSecurity.values)
                DropdownMenuItem(value: security, child: Text(security.label)),
            ],
            onChanged: (value) {
              if (value == null) return;
              setState(() {
                _security = value;
                _savedFile = null;
              });
            },
          ),
          const SizedBox(height: 4),
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            title: const Text('Hidden network'),
            subtitle: const Text(
              'Add the H:true flag for networks that do not broadcast SSID.',
            ),
            value: _hidden,
            onChanged: (value) {
              setState(() {
                _hidden = value;
                _savedFile = null;
              });
            },
          ),
          if (error.isNotEmpty) ...[
            const SizedBox(height: 8),
            Text(
              error,
              style: theme.textTheme.bodySmall?.copyWith(
                color: theme.colorScheme.error,
              ),
            ),
          ],
          const SizedBox(height: 12),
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
                          'WiFi QR preview',
                          style: theme.textTheme.titleSmall?.copyWith(
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                      CopyButton(text: payload ?? ''),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Center(
                    child: payload == null
                        ? Container(
                            width: 240,
                            height: 240,
                            alignment: Alignment.center,
                            decoration: BoxDecoration(
                              border: Border.all(
                                color: theme.colorScheme.outline,
                              ),
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: const Padding(
                              padding: EdgeInsets.all(16),
                              child: Text(
                                'Enter a network name to generate a QR code.',
                                textAlign: TextAlign.center,
                              ),
                            ),
                          )
                        : Container(
                            padding: const EdgeInsets.all(12),
                            decoration: BoxDecoration(
                              color: Colors.white,
                              border: Border.all(
                                color: theme.colorScheme.outline,
                              ),
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: QrGeneratorWidget(
                              key: _qrWidgetKey,
                              data: payload,
                              size: 240,
                            ),
                          ),
                  ),
                  if (payload != null) ...[
                    const SizedBox(height: 12),
                    Text('WiFi QR payload', style: theme.textTheme.labelMedium),
                    const SizedBox(height: 4),
                    SelectableText(
                      payload,
                      style: const TextStyle(
                        fontFamily: 'monospace',
                        fontSize: 12,
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),
          FilledButton.icon(
            onPressed: _saving || payload == null ? null : _save,
            icon: _saving
                ? const SizedBox(
                    width: 16,
                    height: 16,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Icon(Icons.qr_code_2),
            label: const Text('Save QR PNG'),
          ),
          if (savedFile != null) ...[
            const SizedBox(height: 12),
            Card(
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text(
                      'Saved QR code',
                      style: theme.textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(savedFile.path.split(RegExp(r'[\\/]')).last),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        FilledButton.tonalIcon(
                          onPressed: () => FileService.share(savedFile),
                          icon: const Icon(Icons.share_outlined),
                          label: const Text('Share'),
                        ),
                        FilledButton.tonalIcon(
                          onPressed: () => FileService.open(savedFile),
                          icon: const Icon(Icons.open_in_new),
                          label: const Text('Open'),
                        ),
                      ],
                    ),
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
