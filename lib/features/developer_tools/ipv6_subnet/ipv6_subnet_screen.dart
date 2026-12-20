import 'package:flutter/material.dart';

import '../../../core/widgets/shared_widgets.dart';

final _hexGroupPattern = RegExp(r'^[0-9a-fA-F]{1,4}$');

class Ipv6Address {
  const Ipv6Address._(this.value, {this.zone});

  final BigInt value;
  final String? zone;

  factory Ipv6Address.parse(String input) => parseIpv6Address(input);

  List<int> get groups => [
    for (var index = 0; index < 8; index++)
      ((value >> (112 - index * 16)) & BigInt.from(0xFFFF)).toInt(),
  ];

  String get compressed {
    final parts = groups;
    var bestStart = -1;
    var bestLength = 0;
    var start = -1;
    var length = 0;
    for (var index = 0; index < parts.length; index++) {
      if (parts[index] == 0) {
        if (start < 0) {
          start = index;
          length = 1;
        } else {
          length++;
        }
        if (length > bestLength) {
          bestLength = length;
          bestStart = start;
        }
      } else {
        start = -1;
        length = 0;
      }
    }
    if (bestLength < 2) {
      bestStart = -1;
      bestLength = 0;
    }
    String hex(int value) => value.toRadixString(16);
    if (bestStart < 0) return parts.map(hex).join(':');
    final left = parts.sublist(0, bestStart).map(hex).join(':');
    final right = parts.sublist(bestStart + bestLength).map(hex).join(':');
    if (bestStart == 0 && bestLength == 8) return '::';
    if (bestStart == 0) return '::$right';
    if (bestStart + bestLength == 8) return '$left::';
    return '$left::$right';
  }

  String get expanded =>
      groups.map((group) => group.toRadixString(16).padLeft(4, '0')).join(':');

  bool get isUnspecified => value == BigInt.zero;

  bool get isLoopback => value == BigInt.one;

  bool get isMulticast => (groups.first & 0xFF00) == 0xFF00;

  bool get isLinkLocal => (groups.first & 0xFFC0) == 0xFE80;

  bool get isUniqueLocal => (groups.first & 0xFE00) == 0xFC00;

  bool get isDocumentation => groups[0] == 0x2001 && groups[1] == 0x0DB8;

  bool get isIPv4Mapped =>
      groups[0] == 0 &&
      groups[1] == 0 &&
      groups[2] == 0 &&
      groups[3] == 0 &&
      groups[4] == 0 &&
      groups[5] == 0xFFFF;

  String? get ipv4Mapped {
    if (!isIPv4Mapped) return null;
    final ipv4 = value & BigInt.from(0xFFFFFFFF);
    final a = ((ipv4 >> 24) & BigInt.from(0xFF)).toInt();
    final b = ((ipv4 >> 16) & BigInt.from(0xFF)).toInt();
    final c = ((ipv4 >> 8) & BigInt.from(0xFF)).toInt();
    final d = (ipv4 & BigInt.from(0xFF)).toInt();
    return '$a.$b.$c.$d';
  }

  String get typeLabel {
    if (isUnspecified) return 'Unspecified';
    if (isLoopback) return 'Loopback';
    if (isIPv4Mapped) return 'IPv4-mapped';
    if (isMulticast) return 'Multicast';
    if (isLinkLocal) return 'Link-local unicast';
    if (isUniqueLocal) return 'Unique local (ULA)';
    if (isDocumentation) return 'Documentation';
    return 'Global unicast';
  }

  String get reverseDns {
    final nibbles = value.toRadixString(16).padLeft(32, '0');
    return '${nibbles.split('').reversed.join('.')}.ip6.arpa';
  }

  @override
  String toString() => zone == null ? compressed : '$compressed%$zone';
}

/// Parses a compressed, expanded, or IPv4-embedded IPv6 address.
Ipv6Address parseIpv6Address(String input) {
  var text = input.trim();
  if (text.isEmpty) {
    throw const FormatException('Enter an IPv6 address.');
  }
  String? zone;
  final zoneIndex = text.indexOf('%');
  if (zoneIndex >= 0) {
    zone = text.substring(zoneIndex + 1).trim();
    if (zone.isEmpty) {
      throw const FormatException('IPv6 zone identifier cannot be empty.');
    }
    text = text.substring(0, zoneIndex);
  }
  final lastColon = text.lastIndexOf(':');
  if (lastColon >= 0) {
    final suffix = text.substring(lastColon + 1);
    if (suffix.contains('.')) {
      final octets = suffix.split('.');
      if (octets.length != 4) {
        throw const FormatException('Invalid embedded IPv4 address.');
      }
      final values = <int>[];
      for (final octet in octets) {
        if (!RegExp(r'^\d{1,3}$').hasMatch(octet)) {
          throw const FormatException('Invalid embedded IPv4 address.');
        }
        final value = int.parse(octet);
        if (value < 0 || value > 255) {
          throw const FormatException('Invalid embedded IPv4 address.');
        }
        values.add(value);
      }
      final high = ((values[0] << 8) | values[1]).toRadixString(16);
      final low = ((values[2] << 8) | values[3]).toRadixString(16);
      text = '${text.substring(0, lastColon + 1)}$high:$low';
    }
  }
  final doubleColon = text.indexOf('::');
  final hasCompression = doubleColon >= 0;
  final List<String> leftParts;
  final List<String> rightParts;
  if (hasCompression) {
    if (text.indexOf('::', doubleColon + 2) >= 0) {
      throw const FormatException(
        'IPv6 address cannot contain more than one "::".',
      );
    }
    final left = text.substring(0, doubleColon);
    final right = text.substring(doubleColon + 2);
    leftParts = left.isEmpty ? const [] : left.split(':');
    rightParts = right.isEmpty ? const [] : right.split(':');
    if (leftParts.any((part) => part.isEmpty) ||
        rightParts.any((part) => part.isEmpty)) {
      throw const FormatException('Invalid IPv6 group compression.');
    }
    if (leftParts.length + rightParts.length > 7) {
      throw const FormatException('Too many IPv6 groups for "::" compression.');
    }
  } else {
    final parts = text.split(':');
    if (parts.length != 8 || parts.any((part) => part.isEmpty)) {
      throw const FormatException('An IPv6 address must contain 8 groups.');
    }
    leftParts = parts;
    rightParts = const [];
  }
  int parseGroup(String part) {
    if (!_hexGroupPattern.hasMatch(part)) {
      throw FormatException('Invalid IPv6 group "$part".');
    }
    return int.parse(part, radix: 16);
  }

  final leftValues = leftParts.map(parseGroup).toList();
  final rightValues = rightParts.map(parseGroup).toList();
  final groups = <int>[];
  if (hasCompression) {
    groups
      ..addAll(leftValues)
      ..addAll(List<int>.filled(8 - leftValues.length - rightValues.length, 0))
      ..addAll(rightValues);
  } else {
    groups.addAll(leftValues);
  }
  var value = BigInt.zero;
  for (final group in groups) {
    value = (value << 16) | BigInt.from(group);
  }
  return Ipv6Address._(value, zone: zone);
}

class Ipv6SubnetInfo {
  const Ipv6SubnetInfo({
    required this.address,
    required this.prefixLength,
    required this.network,
    required this.first,
    required this.last,
    required this.mask,
    required this.addressCount,
  });

  final Ipv6Address address;
  final int prefixLength;
  final Ipv6Address network;
  final Ipv6Address first;
  final Ipv6Address last;
  final Ipv6Address mask;
  final BigInt addressCount;

  String get networkLabel => '${network.compressed}/$prefixLength';

  String get rangeLabel => '${first.compressed} – ${last.compressed}';
}

/// Parses an IPv6 address or CIDR block and computes its subnet range.
Ipv6SubnetInfo parseIpv6Cidr(String input) {
  final trimmed = input.trim();
  if (trimmed.isEmpty) {
    throw const FormatException('Enter an IPv6 address or CIDR block.');
  }
  final slash = trimmed.indexOf('/');
  final String addressPart;
  final int prefixLength;
  if (slash >= 0) {
    if (trimmed.indexOf('/', slash + 1) >= 0) {
      throw const FormatException('Invalid IPv6 CIDR block.');
    }
    addressPart = trimmed.substring(0, slash).trim();
    final prefixText = trimmed.substring(slash + 1).trim();
    final parsed = int.tryParse(prefixText);
    if (parsed == null || parsed < 0 || parsed > 128) {
      throw const FormatException('Prefix length must be between 0 and 128.');
    }
    prefixLength = parsed;
  } else {
    addressPart = trimmed;
    prefixLength = 128;
  }
  final address = parseIpv6Address(addressPart);
  if (address.zone != null) {
    throw const FormatException(
      'Zone identifiers are not supported in subnet calculations.',
    );
  }
  final hostBits = 128 - prefixLength;
  final mask = prefixLength == 0
      ? BigInt.zero
      : ((BigInt.one << prefixLength) - BigInt.one) << hostBits;
  final networkValue = address.value & mask;
  final count = BigInt.one << hostBits;
  final lastValue = networkValue + count - BigInt.one;
  return Ipv6SubnetInfo(
    address: address,
    prefixLength: prefixLength,
    network: Ipv6Address._(networkValue),
    first: Ipv6Address._(networkValue),
    last: Ipv6Address._(lastValue),
    mask: Ipv6Address._(mask),
    addressCount: count,
  );
}

class Ipv6SubnetScreen extends StatefulWidget {
  const Ipv6SubnetScreen({super.key});

  @override
  State<Ipv6SubnetScreen> createState() => _Ipv6SubnetScreenState();
}

class _Ipv6SubnetScreenState extends State<Ipv6SubnetScreen> {
  final _controller = TextEditingController(text: '2001:db8::1/64');
  Ipv6SubnetInfo? _info;
  String _error = '';

  @override
  void initState() {
    super.initState();
    _info = parseIpv6Cidr(_controller.text);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _parse() {
    setState(() {
      try {
        _info = parseIpv6Cidr(_controller.text);
        _error = '';
      } on FormatException catch (error) {
        _info = null;
        _error = error.message;
      }
    });
  }

  String _report(Ipv6SubnetInfo info) => [
    'Compressed: ${info.address}',
    'Expanded: ${info.address.expanded}',
    'Prefix length: /${info.prefixLength}',
    'Network: ${info.networkLabel}',
    'Address range: ${info.rangeLabel}',
    'Subnet mask: ${info.mask.compressed}',
    'Address count: ${info.addressCount}',
    'Type: ${info.address.typeLabel}',
    if (info.address.ipv4Mapped != null)
      'IPv4 mapped: ${info.address.ipv4Mapped}',
    'Reverse DNS: ${info.address.reverseDns}',
  ].join('\n');

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final info = _info;
    return Scaffold(
      appBar: AppBar(
        title: const Text('IPv6 Subnet Calculator'),
        actions: [
          if (info != null) CopyButton(text: _report(info), label: 'Report'),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text(
            'Inspect an IPv6 address and calculate its network, subnet mask, '
            'address range, and address count.',
            style: theme.textTheme.bodyMedium,
          ),
          const SizedBox(height: 16),
          TextField(
            controller: _controller,
            onChanged: (_) => _parse(),
            decoration: const InputDecoration(
              labelText: 'IPv6 address or CIDR',
              hintText: '2001:db8::1/64 or fe80::1',
              helperText:
                  'Compressed, expanded, or IPv4-embedded IPv6; optional /prefix (default 128)',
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
          if (info != null) ...[
            const SizedBox(height: 16),
            Card(
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: Column(
                  children: [
                    _Ipv6Row(
                      label: 'Compressed',
                      value: info.address.toString(),
                    ),
                    _Ipv6Row(label: 'Expanded', value: info.address.expanded),
                    _Ipv6Row(
                      label: 'Prefix length',
                      value: '/${info.prefixLength}',
                    ),
                    _Ipv6Row(label: 'Network', value: info.networkLabel),
                    _Ipv6Row(label: 'Address range', value: info.rangeLabel),
                    _Ipv6Row(label: 'Subnet mask', value: info.mask.compressed),
                    _Ipv6Row(
                      label: 'Address count',
                      value: '${info.addressCount}',
                    ),
                    _Ipv6Row(label: 'Type', value: info.address.typeLabel),
                    if (info.address.ipv4Mapped != null)
                      _Ipv6Row(
                        label: 'IPv4 mapped',
                        value: info.address.ipv4Mapped!,
                      ),
                    _Ipv6Row(
                      label: 'Reverse DNS',
                      value: info.address.reverseDns,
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

class _Ipv6Row extends StatelessWidget {
  const _Ipv6Row({required this.label, required this.value});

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
            width: 118,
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
