import 'package:flutter/material.dart';

String _hex(int value) => value.toRadixString(16).padLeft(2, '0').toUpperCase();

String _compressIpv6(List<int> hextets) {
  final parts = [for (final hextet in hextets) hextet.toRadixString(16)];
  var bestStart = -1;
  var bestLength = 0;
  var index = 0;
  while (index < hextets.length) {
    if (hextets[index] != 0) {
      index++;
      continue;
    }
    var end = index;
    while (end < hextets.length && hextets[end] == 0) {
      end++;
    }
    final length = end - index;
    if (length >= 2 && length > bestLength) {
      bestStart = index;
      bestLength = length;
    }
    index = end;
  }
  if (bestStart < 0) return parts.join(':');
  final prefix = parts.sublist(0, bestStart).join(':');
  final suffix = parts.sublist(bestStart + bestLength).join(':');
  return '$prefix::$suffix';
}

class MacAddressInfo {
  const MacAddressInfo._({
    required this.normalized,
    required this.dash,
    required this.dotted,
    required this.plain,
    required this.oui,
    required this.eui64,
    required this.linkLocalIpv6,
    required this.isMulticast,
    required this.isLocallyAdministered,
    required this.isBroadcast,
    required this.isUnicast,
  });

  final String normalized;
  final String dash;
  final String dotted;
  final String plain;
  final String oui;
  final String eui64;
  final String linkLocalIpv6;
  final bool isMulticast;
  final bool isLocallyAdministered;
  final bool isBroadcast;
  final bool isUnicast;

  String get typeLabel {
    if (isBroadcast) return 'Broadcast';
    if (isMulticast) return 'Multicast';
    return 'Unicast';
  }

  String get administrationLabel => isLocallyAdministered
      ? 'Locally administered'
      : 'Universally administered (OUI)';
}

/// Parses a MAC address in colon, hyphen, Cisco dotted, or plain hex form.
MacAddressInfo parseMacAddress(String input) {
  final trimmed = input.trim();
  if (trimmed.length > 64) {
    throw ArgumentError('MAC address input must be at most 64 characters.');
  }
  if (trimmed.isEmpty) {
    throw const FormatException('MAC address is required.');
  }
  String hexDigits;
  if (RegExp(r'^[0-9A-Fa-f]{2}(:[0-9A-Fa-f]{2}){5}$').hasMatch(trimmed)) {
    hexDigits = trimmed.replaceAll(':', '');
  } else if (RegExp(
    r'^[0-9A-Fa-f]{2}(-[0-9A-Fa-f]{2}){5}$',
  ).hasMatch(trimmed)) {
    hexDigits = trimmed.replaceAll('-', '');
  } else if (RegExp(
    r'^[0-9A-Fa-f]{4}(\.[0-9A-Fa-f]{4}){2}$',
  ).hasMatch(trimmed)) {
    hexDigits = trimmed.replaceAll('.', '');
  } else if (RegExp(r'^[0-9A-Fa-f]{12}$').hasMatch(trimmed)) {
    hexDigits = trimmed;
  } else {
    throw const FormatException(
      'Invalid MAC address. Use 6 hex octets separated by : or -, dotted xxxx.xxxx.xxxx, or 12 plain hex digits.',
    );
  }
  final bytes = <int>[
    for (var index = 0; index < 12; index += 2)
      int.parse(hexDigits.substring(index, index + 2), radix: 16),
  ];
  final upper = <String>[for (final byte in bytes) _hex(byte)];
  final normalized = upper.join(':');
  final dash = upper.join('-');
  final dotted =
      '${upper[0]}${upper[1]}.${upper[2]}${upper[3]}.${upper[4]}${upper[5]}';
  final plain = upper.join();
  final oui = upper.sublist(0, 3).join(':');
  final isBroadcast = bytes.every((byte) => byte == 0xFF);
  final isMulticast = (bytes[0] & 0x01) != 0;
  final isLocallyAdministered = (bytes[0] & 0x02) != 0;
  final euiBytes = <int>[
    bytes[0] ^ 0x02,
    bytes[1],
    bytes[2],
    0xFF,
    0xFE,
    bytes[3],
    bytes[4],
    bytes[5],
  ];
  final eui64 = euiBytes.map(_hex).join(':');
  final hextets = <int>[
    0xFE80,
    0,
    0,
    0,
    (euiBytes[0] << 8) | euiBytes[1],
    (euiBytes[2] << 8) | euiBytes[3],
    (euiBytes[4] << 8) | euiBytes[5],
    (euiBytes[6] << 8) | euiBytes[7],
  ];
  final linkLocal = _compressIpv6(hextets);
  return MacAddressInfo._(
    normalized: normalized,
    dash: dash,
    dotted: dotted,
    plain: plain,
    oui: oui,
    eui64: eui64,
    linkLocalIpv6: linkLocal,
    isMulticast: isMulticast,
    isLocallyAdministered: isLocallyAdministered,
    isBroadcast: isBroadcast,
    isUnicast: !isMulticast,
  );
}

class MacAddressToolkitScreen extends StatefulWidget {
  const MacAddressToolkitScreen({super.key});

  @override
  State<MacAddressToolkitScreen> createState() =>
      _MacAddressToolkitScreenState();
}

class _MacAddressToolkitScreenState extends State<MacAddressToolkitScreen> {
  final _controller = TextEditingController(text: '00:1A:2B:3C:4D:5E');

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    MacAddressInfo? info;
    var error = '';
    try {
      info = parseMacAddress(_controller.text);
    } on FormatException catch (caught) {
      error = caught.message;
    } on ArgumentError catch (caught) {
      error = '${caught.message}';
    }
    return Scaffold(
      appBar: AppBar(title: const Text('MAC Address Toolkit')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text(
            'Normalize a MAC address, inspect its multicast/local bits, and '
            'derive its EUI-64 identifier and IPv6 link-local address.',
            style: theme.textTheme.bodyMedium,
          ),
          const SizedBox(height: 16),
          TextField(
            controller: _controller,
            onChanged: (_) => setState(() {}),
            style: const TextStyle(fontFamily: 'monospace'),
            decoration: const InputDecoration(
              labelText: 'MAC address',
              helperText:
                  'Examples: 00:1A:2B:3C:4D:5E, 001A.2B3C.4D5E, 001A2B3C4D5E',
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
                    'MAC address details',
                    style: theme.textTheme.titleSmall?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 8),
                  if (info != null) ...[
                    _MacDetailRow(label: 'Canonical', value: info.normalized),
                    _MacDetailRow(label: 'Hyphenated', value: info.dash),
                    _MacDetailRow(label: 'Cisco dotted', value: info.dotted),
                    _MacDetailRow(label: 'Plain hex', value: info.plain),
                    _MacDetailRow(label: 'OUI', value: info.oui),
                    _MacDetailRow(label: 'Type', value: info.typeLabel),
                    _MacDetailRow(
                      label: 'Administration',
                      value: info.administrationLabel,
                    ),
                    _MacDetailRow(label: 'EUI-64', value: info.eui64),
                    _MacDetailRow(
                      label: 'IPv6 link-local',
                      value: info.linkLocalIpv6,
                    ),
                  ],
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _MacDetailRow extends StatelessWidget {
  const _MacDetailRow({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 130,
            child: Text(
              label,
              style: theme.textTheme.bodySmall?.copyWith(
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
          Expanded(
            child: SelectableText(
              value,
              style: const TextStyle(fontFamily: 'monospace'),
            ),
          ),
        ],
      ),
    );
  }
}
