import 'package:flutter/material.dart';

import '../../../core/widgets/shared_widgets.dart';

class Ipv4SubnetResult {
  const Ipv4SubnetResult({
    required this.cidr,
    required this.prefix,
    required this.ipAddress,
    required this.networkAddress,
    required this.broadcastAddress,
    required this.subnetMask,
    required this.wildcardMask,
    required this.firstUsable,
    required this.lastUsable,
    required this.binaryIp,
    required this.binaryMask,
    required this.ipClass,
    required this.scope,
    required this.isPrivate,
    required this.totalAddresses,
    required this.usableHosts,
  });

  final String cidr;
  final int prefix;
  final String ipAddress;
  final String networkAddress;
  final String broadcastAddress;
  final String subnetMask;
  final String wildcardMask;
  final String firstUsable;
  final String lastUsable;
  final String binaryIp;
  final String binaryMask;
  final String ipClass;
  final String scope;
  final bool isPrivate;
  final int totalAddresses;
  final int usableHosts;

  String get usableRange => '$firstUsable – $lastUsable';

  String summary() {
    return '''
CIDR: $cidr
IP address: $ipAddress
Network address: $networkAddress
Broadcast address: $broadcastAddress
Subnet mask: $subnetMask ($prefix)
Wildcard mask: $wildcardMask
Usable range: $usableRange
Total addresses: $totalAddresses
Usable hosts: $usableHosts
Class: $ipClass
Scope: $scope
Binary IP: $binaryIp
Binary mask: $binaryMask''';
  }
}

List<int> parseIpv4Octets(String input) {
  final parts = input.trim().split('.');
  if (parts.length != 4) {
    throw const FormatException('IPv4 address must contain four octets.');
  }
  final octets = <int>[];
  for (final part in parts) {
    if (!RegExp(r'^\d{1,3}$').hasMatch(part)) {
      throw FormatException('Invalid IPv4 octet "$part".');
    }
    if (part.length > 1 && part.startsWith('0')) {
      throw FormatException('IPv4 octet "$part" has a leading zero.');
    }
    final value = int.parse(part);
    if (value > 255) {
      throw FormatException('IPv4 octet "$part" is out of range.');
    }
    octets.add(value);
  }
  return octets;
}

String formatIpv4(int value) {
  return '${(value >> 24) & 0xFF}.${(value >> 16) & 0xFF}.'
      '${(value >> 8) & 0xFF}.${value & 0xFF}';
}

String _binaryIpv4(int value) {
  return [
    for (var shift = 24; shift >= 0; shift -= 8)
      ((value >> shift) & 0xFF).toRadixString(2).padLeft(8, '0'),
  ].join('.');
}

Ipv4SubnetResult calculateIpv4Subnet(String input, {int defaultPrefix = 24}) {
  final trimmed = input.trim();
  if (trimmed.isEmpty) {
    throw const FormatException('Enter an IPv4 address or CIDR.');
  }
  String ipPart;
  int prefix;
  final slash = trimmed.indexOf('/');
  if (slash >= 0) {
    if (trimmed.indexOf('/', slash + 1) >= 0) {
      throw const FormatException('Invalid CIDR notation.');
    }
    ipPart = trimmed.substring(0, slash).trim();
    final prefixText = trimmed.substring(slash + 1).trim();
    if (!RegExp(r'^\d{1,2}$').hasMatch(prefixText)) {
      throw const FormatException('Prefix length must be between 0 and 32.');
    }
    prefix = int.parse(prefixText);
    if (prefix > 32) {
      throw const FormatException('Prefix length must be between 0 and 32.');
    }
  } else {
    if (defaultPrefix < 0 || defaultPrefix > 32) {
      throw ArgumentError.value(defaultPrefix, 'defaultPrefix');
    }
    ipPart = trimmed;
    prefix = defaultPrefix;
  }
  final octets = parseIpv4Octets(ipPart);
  final ip =
      (octets[0] << 24) | (octets[1] << 16) | (octets[2] << 8) | octets[3];
  final mask = prefix == 0 ? 0 : ((0xFFFFFFFF << (32 - prefix)) & 0xFFFFFFFF);
  final wildcard = (~mask) & 0xFFFFFFFF;
  final network = ip & mask;
  final broadcast = network | wildcard;
  final total = 1 << (32 - prefix);
  final usable = total > 2 ? total - 2 : total;
  final first = total > 2 ? network + 1 : network;
  final last = total > 2 ? broadcast - 1 : broadcast;

  final firstOctet = octets[0];
  final ipClass = firstOctet <= 127
      ? 'A'
      : firstOctet <= 191
      ? 'B'
      : firstOctet <= 223
      ? 'C'
      : firstOctet <= 239
      ? 'D (multicast)'
      : 'E (reserved)';
  final isPrivate =
      (ip & 0xFF000000) == (10 << 24) ||
      (ip & 0xFFF00000) == ((172 << 24) | (16 << 16)) ||
      (ip & 0xFFFF0000) == ((192 << 24) | (168 << 16));
  final String scope;
  if ((ip & 0xFF000000) == (127 << 24)) {
    scope = 'Loopback (127.0.0.0/8)';
  } else if (isPrivate) {
    scope = 'Private (RFC 1918)';
  } else if ((ip & 0xFFFF0000) == ((169 << 24) | (254 << 16))) {
    scope = 'Link-local (169.254.0.0/16)';
  } else if (firstOctet >= 224 && firstOctet <= 239) {
    scope = 'Multicast (224.0.0.0/4)';
  } else if (firstOctet >= 240) {
    scope = 'Reserved';
  } else {
    scope = 'Public';
  }

  return Ipv4SubnetResult(
    cidr: '${formatIpv4(ip)}/$prefix',
    prefix: prefix,
    ipAddress: formatIpv4(ip),
    networkAddress: formatIpv4(network),
    broadcastAddress: formatIpv4(broadcast),
    subnetMask: formatIpv4(mask),
    wildcardMask: formatIpv4(wildcard),
    firstUsable: formatIpv4(first),
    lastUsable: formatIpv4(last),
    binaryIp: _binaryIpv4(ip),
    binaryMask: _binaryIpv4(mask),
    ipClass: ipClass,
    scope: scope,
    isPrivate: isPrivate,
    totalAddresses: total,
    usableHosts: usable,
  );
}

class SubnetCalculatorScreen extends StatefulWidget {
  const SubnetCalculatorScreen({super.key});

  @override
  State<SubnetCalculatorScreen> createState() => _SubnetCalculatorScreenState();
}

class _SubnetCalculatorScreenState extends State<SubnetCalculatorScreen> {
  final _inputController = TextEditingController(text: '192.168.1.10/24');
  Ipv4SubnetResult? _result;
  String _error = '';

  @override
  void initState() {
    super.initState();
    _calculate(update: false);
  }

  @override
  void dispose() {
    _inputController.dispose();
    super.dispose();
  }

  void _calculate({bool update = true}) {
    try {
      final result = calculateIpv4Subnet(_inputController.text);
      if (update) {
        setState(() {
          _result = result;
          _error = '';
        });
      } else {
        _result = result;
        _error = '';
      }
    } on FormatException catch (error) {
      if (update) {
        setState(() {
          _result = null;
          _error = error.message;
        });
      } else {
        _result = null;
        _error = error.message;
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final result = _result;
    return Scaffold(
      appBar: AppBar(
        title: const Text('IPv4 Subnet Calculator'),
        actions: [
          if (result != null) CopyButton(text: result.summary(), label: 'Copy'),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          TextField(
            controller: _inputController,
            decoration: const InputDecoration(
              labelText: 'IP / CIDR',
              hintText: '192.168.1.10/24',
              helperText:
                  'Enter an IPv4 address with prefix (0–32) or a bare IP for /24.',
              border: OutlineInputBorder(),
            ),
            onChanged: (_) => _calculate(),
          ),
          if (_error.isNotEmpty) ...[
            const SizedBox(height: 12),
            Card(
              color: theme.colorScheme.errorContainer,
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: Text(
                  _error,
                  style: TextStyle(color: theme.colorScheme.onErrorContainer),
                ),
              ),
            ),
          ],
          if (result != null) ...[
            const SizedBox(height: 16),
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text(
                      result.cidr,
                      style: theme.textTheme.headlineSmall?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Class ${result.ipClass} · ${result.scope}',
                      style: theme.textTheme.bodySmall,
                    ),
                    const SizedBox(height: 12),
                    _SubnetRow(
                      label: 'Network address',
                      value: result.networkAddress,
                    ),
                    _SubnetRow(
                      label: 'Broadcast address',
                      value: result.broadcastAddress,
                    ),
                    _SubnetRow(
                      label: 'Subnet mask',
                      value: '${result.subnetMask} /${result.prefix}',
                    ),
                    _SubnetRow(
                      label: 'Wildcard mask',
                      value: result.wildcardMask,
                    ),
                    _SubnetRow(
                      label: 'Usable range',
                      value: result.usableRange,
                    ),
                    _SubnetRow(
                      label: 'Total addresses',
                      value: '${result.totalAddresses}',
                    ),
                    _SubnetRow(
                      label: 'Usable hosts',
                      value: '${result.usableHosts}',
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 12),
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text(
                      'Binary representation',
                      style: theme.textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 8),
                    SelectableText(
                      result.binaryIp,
                      style: const TextStyle(fontFamily: 'monospace'),
                    ),
                    SelectableText(
                      result.binaryMask,
                      style: const TextStyle(fontFamily: 'monospace'),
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

class _SubnetRow extends StatelessWidget {
  const _SubnetRow({required this.label, required this.value});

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
            width: 150,
            child: Text(label, style: theme.textTheme.bodyMedium),
          ),
          Expanded(
            child: SelectableText(
              value,
              style: theme.textTheme.bodyMedium?.copyWith(
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
