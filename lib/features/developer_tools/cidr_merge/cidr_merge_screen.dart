import 'package:flutter/material.dart';

import '../../../core/widgets/shared_widgets.dart';

final RegExp _ipv4Pattern = RegExp(r'^\d{1,3}(?:\.\d{1,3}){3}$');

int _parseIpv4(String text) {
  if (!_ipv4Pattern.hasMatch(text)) {
    throw FormatException('Invalid IPv4 address "$text".');
  }
  var value = 0;
  for (final part in text.split('.')) {
    if (part.length > 1 && part.startsWith('0')) {
      throw FormatException('Invalid IPv4 address "$text".');
    }
    final octet = int.parse(part);
    if (octet > 255) {
      throw FormatException('Invalid IPv4 address "$text".');
    }
    value = (value << 8) | octet;
  }
  return value;
}

String _formatIpv4(int address) {
  return '${(address >> 24) & 0xFF}.${(address >> 16) & 0xFF}.'
      '${(address >> 8) & 0xFF}.${address & 0xFF}';
}

/// A canonical IPv4 network block.
class CidrNetwork {
  const CidrNetwork({required this.address, required this.prefix});

  final int address;
  final int prefix;

  int get size => prefix == 0 ? 0x100000000 : 1 << (32 - prefix);
  int get lastAddress => address + size - 1;
  String get networkAddress => _formatIpv4(address);
  String get broadcastAddress => _formatIpv4(lastAddress);
  String get cidr => '$networkAddress/$prefix';

  @override
  String toString() => cidr;
}

/// Result of normalizing and merging a list of IPv4 networks.
class CidrMergeResult {
  const CidrMergeResult({required this.original, required this.merged});

  final List<CidrNetwork> original;
  final List<CidrNetwork> merged;

  int get originalAddressCount =>
      original.fold(0, (sum, network) => sum + network.size);
  int get mergedAddressCount =>
      merged.fold(0, (sum, network) => sum + network.size);
  int get overlapSavings => originalAddressCount - mergedAddressCount;
  String get mergedText => merged.map((network) => network.cidr).join('\n');
}

/// Formats a count with thousands separators.
String formatCidrCount(int count) {
  final digits = count.toString();
  final buffer = StringBuffer();
  for (var index = 0; index < digits.length; index++) {
    if (index > 0 && (digits.length - index) % 3 == 0) {
      buffer.write(',');
    }
    buffer.write(digits[index]);
  }
  return buffer.toString();
}

/// Parses an IPv4 address or CIDR block, accepting host bits and /32 shorthand.
CidrNetwork parseCidrNetwork(String token) {
  final trimmed = token.trim();
  final parts = trimmed.split('/').map((part) => part.trim()).toList();
  if (parts.isEmpty || parts.length > 2 || parts.first.isEmpty) {
    throw FormatException('Invalid CIDR "$token".');
  }
  final address = _parseIpv4(parts.first);
  var prefix = 32;
  if (parts.length == 2) {
    final prefixText = parts[1];
    if (!RegExp(r'^\d{1,2}$').hasMatch(prefixText) ||
        (prefixText.length > 1 && prefixText.startsWith('0'))) {
      throw FormatException('Invalid CIDR prefix in "$token".');
    }
    prefix = int.parse(prefixText);
    if (prefix > 32) {
      throw FormatException('CIDR prefix must be between 0 and 32: "$token".');
    }
  }
  final mask = prefix == 0 ? 0 : (0xFFFFFFFF << (32 - prefix)) & 0xFFFFFFFF;
  return CidrNetwork(address: address & mask, prefix: prefix);
}

List<CidrNetwork> _rangeToCidrs(int start, int end) {
  final blocks = <CidrNetwork>[];
  var current = start;
  while (current <= end) {
    var maxSize = 1;
    while (maxSize < 0x100000000 && current % (maxSize * 2) == 0) {
      maxSize <<= 1;
    }
    while (maxSize > end - current + 1) {
      maxSize >>= 1;
    }
    final prefix = 32 - (maxSize.bitLength - 1);
    blocks.add(CidrNetwork(address: current, prefix: prefix));
    current += maxSize;
  }
  return blocks;
}

/// Merges overlapping or adjacent networks and minimizes them into CIDRs.
List<CidrNetwork> mergeCidrNetworks(Iterable<CidrNetwork> networks) {
  final sorted = networks.toList()
    ..sort((a, b) {
      final byAddress = a.address.compareTo(b.address);
      if (byAddress != 0) return byAddress;
      return b.size.compareTo(a.size);
    });
  if (sorted.isEmpty) return const [];
  final merged = <CidrNetwork>[];
  var currentStart = sorted.first.address;
  var currentEnd = sorted.first.lastAddress;
  for (final network in sorted.skip(1)) {
    if (network.address <= currentEnd + 1) {
      if (network.lastAddress > currentEnd) {
        currentEnd = network.lastAddress;
      }
    } else {
      merged.addAll(_rangeToCidrs(currentStart, currentEnd));
      currentStart = network.address;
      currentEnd = network.lastAddress;
    }
  }
  merged.addAll(_rangeToCidrs(currentStart, currentEnd));
  return merged;
}

/// Parses newline/comma-separated IPv4 CIDRs and merges them.
CidrMergeResult mergeCidrInput(String input) {
  if (input.length > 500000) {
    throw ArgumentError('CIDR input must be at most 500000 characters.');
  }
  final tokens = <String>[];
  for (final line in input.split(RegExp(r'\r?\n'))) {
    final commentIndex = line.indexOf('#');
    final content = commentIndex >= 0 ? line.substring(0, commentIndex) : line;
    for (final part in content.split(RegExp(r'[,\s]+'))) {
      final trimmed = part.trim();
      if (trimmed.isNotEmpty) tokens.add(trimmed);
    }
  }
  final original = tokens.map(parseCidrNetwork).toList();
  return CidrMergeResult(
    original: original,
    merged: mergeCidrNetworks(original),
  );
}

class CidrMergeScreen extends StatefulWidget {
  const CidrMergeScreen({super.key});

  @override
  State<CidrMergeScreen> createState() => _CidrMergeScreenState();
}

class _CidrMergeScreenState extends State<CidrMergeScreen> {
  final _controller = TextEditingController(
    text:
        '192.168.1.0/24\n'
        '192.168.0.0/24\n'
        '10.0.0.0/25\n'
        '10.0.0.128/25\n',
  );

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    CidrMergeResult? result;
    var error = '';
    if (_controller.text.trim().isNotEmpty) {
      try {
        result = mergeCidrInput(_controller.text);
      } on FormatException catch (caught) {
        error = caught.message;
      } on ArgumentError catch (caught) {
        error = '${caught.message}';
      }
    }
    return Scaffold(
      appBar: AppBar(title: const Text('CIDR Merge Calculator')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text(
            'Merge overlapping and adjacent IPv4 networks into the smallest '
            'possible list of CIDR blocks, with optional # comments.',
            style: theme.textTheme.bodyMedium,
          ),
          const SizedBox(height: 16),
          TextField(
            controller: _controller,
            minLines: 5,
            maxLines: 10,
            onChanged: (_) => setState(() {}),
            style: const TextStyle(fontFamily: 'monospace'),
            decoration: const InputDecoration(
              labelText: 'IPv4 addresses or CIDRs',
              helperText:
                  'One per line or comma-separated. Bare addresses use /32.',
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
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          'Merged CIDR ranges',
                          style: theme.textTheme.titleSmall?.copyWith(
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                      CopyButton(text: result?.mergedText ?? ''),
                    ],
                  ),
                  const SizedBox(height: 8),
                  if (result != null) ...[
                    _summaryRow(
                      theme,
                      'Input networks',
                      '${result.original.length}',
                    ),
                    _summaryRow(
                      theme,
                      'Merged networks',
                      '${result.merged.length}',
                    ),
                    _summaryRow(
                      theme,
                      'Total addresses',
                      formatCidrCount(result.mergedAddressCount),
                    ),
                    if (result.overlapSavings > 0)
                      _summaryRow(
                        theme,
                        'Duplicate / overlap addresses',
                        formatCidrCount(result.overlapSavings),
                      ),
                    const SizedBox(height: 8),
                    ThemedCodeEditor(
                      initialValue: result.mergedText,
                      onChanged: (_) {},
                      readOnly: true,
                      minLines: 3,
                      maxLines: 10,
                    ),
                  ] else
                    Text(
                      'Enter IPv4 CIDR ranges to merge.',
                      style: theme.textTheme.bodyMedium,
                    ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _summaryRow(ThemeData theme, String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 3),
      child: Row(
        children: [
          Expanded(
            child: Text(
              label,
              style: theme.textTheme.bodySmall?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
          ),
          Text(
            value,
            style: theme.textTheme.bodyMedium?.copyWith(
              fontFamily: 'monospace',
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}
