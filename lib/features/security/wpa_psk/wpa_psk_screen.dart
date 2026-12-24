import 'dart:convert';

import 'package:flutter/material.dart';

import '../../../core/widgets/shared_widgets.dart';
import '../pbkdf2/pbkdf2_screen.dart'
    show Pbkdf2Algorithm, derivePbkdf2KeyBytes;

/// Derives a WPA/WPA2 hexadecimal PSK from an SSID and passphrase.
String deriveWpaPsk(String ssid, String passphrase) {
  final ssidBytes = utf8.encode(ssid);
  if (ssidBytes.isEmpty || ssidBytes.length > 32) {
    throw const FormatException(
      'SSID must be between 1 and 32 bytes of UTF-8.',
    );
  }
  if (passphrase.length < 8 || passphrase.length > 63) {
    throw const FormatException(
      'WPA passphrase must be between 8 and 63 characters.',
    );
  }
  final passphraseBytes = utf8.encode(passphrase);
  for (final byte in passphraseBytes) {
    if (byte < 0x20 || byte > 0x7E) {
      throw const FormatException(
        'WPA passphrase must contain printable ASCII characters only.',
      );
    }
  }
  final key = derivePbkdf2KeyBytes(
    password: passphraseBytes,
    salt: ssidBytes,
    iterations: 4096,
    keyLengthBytes: 32,
    algorithm: Pbkdf2Algorithm.sha1,
  );
  return key.map((byte) => byte.toRadixString(16).padLeft(2, '0')).join();
}

class WpaPskScreen extends StatefulWidget {
  const WpaPskScreen({super.key});

  @override
  State<WpaPskScreen> createState() => _WpaPskScreenState();
}

class _WpaPskScreenState extends State<WpaPskScreen> {
  final _ssidController = TextEditingController(text: 'IEEE');
  final _passphraseController = TextEditingController(text: 'password');

  @override
  void dispose() {
    _ssidController.dispose();
    _passphraseController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    var output = '';
    var error = '';
    try {
      output = deriveWpaPsk(_ssidController.text, _passphraseController.text);
    } on FormatException catch (caught) {
      error = caught.message;
    } on ArgumentError catch (caught) {
      error = '${caught.message}';
    }
    return Scaffold(
      appBar: AppBar(title: const Text('WPA PSK Generator')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text(
            'Derive a 64-character WPA/WPA2 pre-shared key from a network SSID '
            'and passphrase using PBKDF2-HMAC-SHA1 with 4096 iterations.',
            style: theme.textTheme.bodyMedium,
          ),
          const SizedBox(height: 16),
          TextField(
            controller: _ssidController,
            onChanged: (_) => setState(() {}),
            style: const TextStyle(fontFamily: 'monospace'),
            decoration: const InputDecoration(
              labelText: 'SSID (network name)',
              border: OutlineInputBorder(),
            ),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _passphraseController,
            onChanged: (_) => setState(() {}),
            style: const TextStyle(fontFamily: 'monospace'),
            decoration: const InputDecoration(
              labelText: 'Passphrase (8-63 ASCII characters)',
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
                          'WPA/WPA2 PSK',
                          style: theme.textTheme.titleSmall?.copyWith(
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                      CopyButton(text: output),
                    ],
                  ),
                  const SizedBox(height: 8),
                  SelectableText(
                    output,
                    style: const TextStyle(
                      fontFamily: 'monospace',
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  if (output.isNotEmpty) ...[
                    const SizedBox(height: 8),
                    Text(
                      '64-character hexadecimal pre-shared key',
                      style: theme.textTheme.bodySmall,
                    ),
                  ],
                ],
              ),
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'Use this key in a wireless router configuration where a raw PSK '
            'is requested instead of a passphrase.',
            style: theme.textTheme.bodySmall,
          ),
        ],
      ),
    );
  }
}
