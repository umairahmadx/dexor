import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter/material.dart';

import '../../../core/widgets/shared_widgets.dart';

const int pcapMaxInputBytes = 2000000;
const int pcapMaxBase64Characters = 4000000;

const Map<int, String> _pcapLinkTypes = {
  0: 'BSD loopback',
  1: 'Ethernet',
  101: 'Raw IP',
  105: 'IEEE 802.11',
  113: 'Linux SLL',
  228: 'IPv4',
  229: 'IPv6',
};

const Map<int, String> _pcapDnsTypes = {
  1: 'A',
  2: 'NS',
  5: 'CNAME',
  6: 'SOA',
  12: 'PTR',
  15: 'MX',
  16: 'TXT',
  28: 'AAAA',
  33: 'SRV',
  65: 'HTTPS',
  255: 'ANY',
};

class PcapPacket {
  const PcapPacket({
    required this.index,
    required this.timestamp,
    required this.timestampSeconds,
    required this.timestampFraction,
    required this.capturedLength,
    required this.originalLength,
    required this.linkTypeName,
    required this.sourceMac,
    required this.destinationMac,
    required this.sourceAddress,
    required this.destinationAddress,
    required this.sourcePort,
    required this.destinationPort,
    required this.protocol,
    required this.summary,
    required this.payloadLength,
  });

  final int index;
  final DateTime timestamp;
  final int timestampSeconds;
  final int timestampFraction;
  final int capturedLength;
  final int originalLength;
  final String linkTypeName;
  final String? sourceMac;
  final String? destinationMac;
  final String? sourceAddress;
  final String? destinationAddress;
  final int? sourcePort;
  final int? destinationPort;
  final String protocol;
  final String summary;
  final int payloadLength;
}

class PcapInfo {
  const PcapInfo({
    required this.fileSize,
    required this.bigEndian,
    required this.nanosecondTimestamps,
    required this.versionMajor,
    required this.versionMinor,
    required this.thisZone,
    required this.sigfigs,
    required this.snaplen,
    required this.linkType,
    required this.linkTypeName,
    required this.packets,
    required this.warnings,
  });

  final int fileSize;
  final bool bigEndian;
  final bool nanosecondTimestamps;
  final int versionMajor;
  final int versionMinor;
  final int thisZone;
  final int sigfigs;
  final int snaplen;
  final int linkType;
  final String linkTypeName;
  final List<PcapPacket> packets;
  final List<String> warnings;

  int get packetCount => packets.length;
  int get totalCapturedBytes =>
      packets.fold(0, (sum, packet) => sum + packet.capturedLength);
  int get totalOriginalBytes =>
      packets.fold(0, (sum, packet) => sum + packet.originalLength);

  Map<String, int> get protocolCounts {
    final counts = <String, int>{};
    for (final packet in packets) {
      counts[packet.protocol] = (counts[packet.protocol] ?? 0) + 1;
    }
    return counts;
  }
}

class _PcapFields {
  const _PcapFields({
    this.sourceMac,
    this.destinationMac,
    this.sourceAddress,
    this.destinationAddress,
    this.sourcePort,
    this.destinationPort,
    required this.protocol,
    required this.summary,
    required this.payloadLength,
  });

  final String? sourceMac;
  final String? destinationMac;
  final String? sourceAddress;
  final String? destinationAddress;
  final int? sourcePort;
  final int? destinationPort;
  final String protocol;
  final String summary;
  final int payloadLength;

  _PcapFields withLink({String? srcMac, String? dstMac}) {
    return _PcapFields(
      sourceMac: srcMac ?? sourceMac,
      destinationMac: dstMac ?? destinationMac,
      sourceAddress: sourceAddress,
      destinationAddress: destinationAddress,
      sourcePort: sourcePort,
      destinationPort: destinationPort,
      protocol: protocol,
      summary: summary,
      payloadLength: payloadLength,
    );
  }
}

int _pcapU16(List<int> bytes, int offset) =>
    bytes[offset] * 256 + bytes[offset + 1];

int _pcapU32(List<int> bytes, int offset) =>
    bytes[offset] * 16777216 +
    bytes[offset + 1] * 65536 +
    bytes[offset + 2] * 256 +
    bytes[offset + 3];

String _pcapMac(List<int> bytes, int offset) {
  return List<String>.generate(
    6,
    (index) => bytes[offset + index].toRadixString(16).padLeft(2, '0'),
  ).join(':');
}

String _pcapIpv4(List<int> bytes, int offset) =>
    '${bytes[offset]}.${bytes[offset + 1]}.${bytes[offset + 2]}.${bytes[offset + 3]}';

String pcapFormatIpv6(List<int> input) {
  if (input.length != 16) {
    throw ArgumentError('IPv6 address needs 16 bytes.');
  }
  final groups = <int>[
    for (var index = 0; index < 16; index += 2)
      input[index] * 256 + input[index + 1],
  ];
  var bestStart = -1;
  var bestLength = 0;
  var currentStart = -1;
  var currentLength = 0;
  for (var index = 0; index < 8; index++) {
    if (groups[index] == 0) {
      if (currentStart < 0) {
        currentStart = index;
        currentLength = 0;
      }
      currentLength++;
      if (currentLength > bestLength) {
        bestStart = currentStart;
        bestLength = currentLength;
      }
    } else {
      currentStart = -1;
      currentLength = 0;
    }
  }
  if (bestLength < 2) {
    bestStart = -1;
    bestLength = 0;
  }
  final parts = <String>[];
  var index = 0;
  while (index < 8) {
    if (index == bestStart) {
      parts.add('');
      if (index == 0) parts.add('');
      index += bestLength;
      if (index == 8) parts.add('');
      continue;
    }
    parts.add(groups[index].toRadixString(16));
    index++;
  }
  return parts.join(':');
}

String _pcapEndpoint(String address, int port) {
  return address.contains(':') ? '[$address]:$port' : '$address:$port';
}

String _pcapFormatTimestamp(DateTime timestamp) {
  final utc = timestamp.toUtc();
  return utc.toIso8601String();
}

String _pcapTcpFlags(int flags) {
  final names = <String>[];
  if ((flags & 0x01) != 0) names.add('FIN');
  if ((flags & 0x02) != 0) names.add('SYN');
  if ((flags & 0x04) != 0) names.add('RST');
  if ((flags & 0x08) != 0) names.add('PSH');
  if ((flags & 0x10) != 0) names.add('ACK');
  if ((flags & 0x20) != 0) names.add('URG');
  if ((flags & 0x40) != 0) names.add('ECE');
  if ((flags & 0x80) != 0) names.add('CWR');
  return names.join(' ');
}

String _pcapIcmpType(int type) {
  return switch (type) {
    0 => 'echo reply',
    3 => 'destination unreachable',
    5 => 'redirect',
    8 => 'echo request',
    11 => 'time exceeded',
    12 => 'parameter problem',
    _ => 'type $type',
  };
}

(int, String?) _pcapDnsReadName(List<int> bytes, int start) {
  var cursor = start;
  var endCursor = start;
  var jumped = false;
  var jumps = 0;
  final labels = <String>[];
  while (cursor < bytes.length) {
    final value = bytes[cursor];
    if (value == 0) {
      if (!jumped) endCursor = cursor + 1;
      break;
    }
    if ((value & 0xC0) == 0xC0) {
      if (cursor + 1 >= bytes.length) return (start, null);
      if (!jumped) endCursor = cursor + 2;
      final pointer = ((value & 0x3F) << 8) | bytes[cursor + 1];
      if (pointer >= bytes.length || jumps > 16) return (start, null);
      cursor = pointer;
      jumped = true;
      jumps++;
      continue;
    }
    if ((value & 0xC0) != 0) return (start, null);
    if (cursor + 1 + value > bytes.length) return (start, null);
    labels.add(latin1.decode(bytes.sublist(cursor + 1, cursor + 1 + value)));
    cursor += 1 + value;
    if (labels.length > 64) return (start, null);
  }
  if (!jumped) endCursor = cursor + 1;
  if (labels.isEmpty) return (endCursor, '.');
  return (endCursor, labels.join('.'));
}

String? _pcapDecodeDns(List<int> payload) {
  if (payload.length < 12) return null;
  final id = _pcapU16(payload, 0);
  final flags = _pcapU16(payload, 2);
  final qdCount = _pcapU16(payload, 4);
  final anCount = _pcapU16(payload, 6);
  final isResponse = (flags & 0x8000) != 0;
  final rcode = flags & 0x000F;
  final idText = id.toRadixString(16).padLeft(4, '0');
  var question = '';
  if (qdCount > 0) {
    final (next, name) = _pcapDnsReadName(payload, 12);
    if (name != null && next + 4 <= payload.length) {
      final qtype = _pcapU16(payload, next);
      final typeName = _pcapDnsTypes[qtype] ?? 'type $qtype';
      question = ' $name $typeName';
    }
  }
  if (isResponse) {
    return 'DNS response id=0x$idText rcode=$rcode$question answers=$anCount';
  }
  return 'DNS query id=0x$idText$question';
}

_PcapFields _pcapDecodeTransport({
  required List<int> data,
  required int start,
  required int end,
  required int protocolNumber,
  required String sourceAddress,
  required String destinationAddress,
  required int packetIndex,
  required List<String> warnings,
}) {
  final available = end > start ? end - start : 0;
  if (protocolNumber == 6) {
    if (available < 20) {
      warnings.add('Packet #$packetIndex TCP header is truncated.');
      return _PcapFields(
        sourceAddress: sourceAddress,
        destinationAddress: destinationAddress,
        protocol: 'TCP',
        summary: 'Truncated TCP header ($available bytes)',
        payloadLength: 0,
      );
    }
    final sourcePort = _pcapU16(data, start);
    final destinationPort = _pcapU16(data, start + 2);
    final dataOffset = (data[start + 12] >> 4) * 4;
    if (dataOffset < 20 || start + dataOffset > end) {
      warnings.add('Packet #$packetIndex TCP data offset is malformed.');
      return _PcapFields(
        sourceAddress: sourceAddress,
        destinationAddress: destinationAddress,
        sourcePort: sourcePort,
        destinationPort: destinationPort,
        protocol: 'TCP',
        summary: 'Malformed TCP header (data offset $dataOffset)',
        payloadLength: 0,
      );
    }
    final flagsText = _pcapTcpFlags(data[start + 13]);
    final payloadLength = end - (start + dataOffset);
    final flagsPart = flagsText.isEmpty ? '' : ' [$flagsText]';
    return _PcapFields(
      sourceAddress: sourceAddress,
      destinationAddress: destinationAddress,
      sourcePort: sourcePort,
      destinationPort: destinationPort,
      protocol: 'TCP',
      summary:
          'TCP ${_pcapEndpoint(sourceAddress, sourcePort)} → '
          '${_pcapEndpoint(destinationAddress, destinationPort)}'
          '$flagsPart len=$payloadLength',
      payloadLength: payloadLength,
    );
  }
  if (protocolNumber == 17) {
    if (available < 8) {
      warnings.add('Packet #$packetIndex UDP header is truncated.');
      return _PcapFields(
        sourceAddress: sourceAddress,
        destinationAddress: destinationAddress,
        protocol: 'UDP',
        summary: 'Truncated UDP header ($available bytes)',
        payloadLength: 0,
      );
    }
    final sourcePort = _pcapU16(data, start);
    final destinationPort = _pcapU16(data, start + 2);
    final udpLength = _pcapU16(data, start + 4);
    if (udpLength < 8) {
      warnings.add('Packet #$packetIndex UDP length $udpLength is invalid.');
    }
    final declaredEnd = udpLength >= 8 ? start + udpLength : end;
    if (declaredEnd > end) {
      warnings.add('Packet #$packetIndex UDP datagram is truncated.');
    }
    final payloadEnd = declaredEnd < end ? declaredEnd : end;
    final payloadStart = start + 8;
    final payload = payloadEnd > payloadStart
        ? data.sublist(payloadStart, payloadEnd)
        : const <int>[];
    if (sourcePort == 53 || destinationPort == 53) {
      final dns = _pcapDecodeDns(payload);
      if (dns != null) {
        return _PcapFields(
          sourceAddress: sourceAddress,
          destinationAddress: destinationAddress,
          sourcePort: sourcePort,
          destinationPort: destinationPort,
          protocol: 'DNS',
          summary:
              '$dns · UDP ${_pcapEndpoint(sourceAddress, sourcePort)} → '
              '${_pcapEndpoint(destinationAddress, destinationPort)}',
          payloadLength: payload.length,
        );
      }
    }
    return _PcapFields(
      sourceAddress: sourceAddress,
      destinationAddress: destinationAddress,
      sourcePort: sourcePort,
      destinationPort: destinationPort,
      protocol: 'UDP',
      summary:
          'UDP ${_pcapEndpoint(sourceAddress, sourcePort)} → '
          '${_pcapEndpoint(destinationAddress, destinationPort)} '
          'len=${payload.length}',
      payloadLength: payload.length,
    );
  }
  if (protocolNumber == 1 || protocolNumber == 58) {
    final isV6 = protocolNumber == 58;
    final name = isV6 ? 'ICMPv6' : 'ICMP';
    if (available < 2) {
      warnings.add('Packet #$packetIndex $name header is truncated.');
      return _PcapFields(
        sourceAddress: sourceAddress,
        destinationAddress: destinationAddress,
        protocol: name,
        summary: 'Truncated $name header ($available bytes)',
        payloadLength: 0,
      );
    }
    final type = data[start];
    final code = data[start + 1];
    final payloadLength = available > 8 ? available - 8 : 0;
    return _PcapFields(
      sourceAddress: sourceAddress,
      destinationAddress: destinationAddress,
      protocol: name,
      summary:
          '$name ${_pcapIcmpType(type)} (type $type, code $code) '
          'len=$available',
      payloadLength: payloadLength,
    );
  }
  return _PcapFields(
    sourceAddress: sourceAddress,
    destinationAddress: destinationAddress,
    protocol: 'IPv4',
    summary: 'IPv4 protocol $protocolNumber len=$available',
    payloadLength: available,
  );
}

_PcapFields _pcapDecodeIpv4(
  List<int> data,
  int offset,
  int packetIndex,
  List<String> warnings,
) {
  if (offset + 20 > data.length) {
    warnings.add('Packet #$packetIndex IPv4 header is truncated.');
    return _PcapFields(
      protocol: 'IPv4',
      summary: 'Truncated IPv4 header (${data.length - offset} bytes)',
      payloadLength: 0,
    );
  }
  final version = data[offset] >> 4;
  final headerLength = (data[offset] & 0x0F) * 4;
  if (version != 4 ||
      headerLength < 20 ||
      offset + headerLength > data.length) {
    warnings.add('Packet #$packetIndex IPv4 header is malformed.');
    return _PcapFields(
      protocol: 'IPv4',
      summary: 'Malformed IPv4 header (version $version, IHL $headerLength)',
      payloadLength: 0,
    );
  }
  var totalLength = _pcapU16(data, offset + 2);
  if (totalLength == 0) totalLength = data.length - offset;
  if (totalLength < headerLength) {
    warnings.add('Packet #$packetIndex IPv4 total length is malformed.');
    return _PcapFields(
      sourceAddress: _pcapIpv4(data, offset + 12),
      destinationAddress: _pcapIpv4(data, offset + 16),
      protocol: 'IPv4',
      summary: 'Malformed IPv4 total length $totalLength',
      payloadLength: 0,
    );
  }
  final sourceAddress = _pcapIpv4(data, offset + 12);
  final destinationAddress = _pcapIpv4(data, offset + 16);
  if (offset + totalLength > data.length) {
    warnings.add('Packet #$packetIndex IPv4 datagram is truncated.');
  }
  final packetEnd = offset + totalLength < data.length
      ? offset + totalLength
      : data.length;
  final flagsFragment = _pcapU16(data, offset + 6);
  final fragmentOffset = flagsFragment & 0x1FFF;
  final moreFragments = (flagsFragment & 0x2000) != 0;
  final payloadStart = offset + headerLength;
  final available = packetEnd > payloadStart ? packetEnd - payloadStart : 0;
  if (fragmentOffset != 0) {
    return _PcapFields(
      sourceAddress: sourceAddress,
      destinationAddress: destinationAddress,
      protocol: 'IPv4',
      summary:
          'IPv4 fragment offset=$fragmentOffset '
          '${moreFragments ? 'MF ' : ''}len=$available',
      payloadLength: available,
    );
  }
  final protocolNumber = data[offset + 9];
  final fields = _pcapDecodeTransport(
    data: data,
    start: payloadStart,
    end: packetEnd,
    protocolNumber: protocolNumber,
    sourceAddress: sourceAddress,
    destinationAddress: destinationAddress,
    packetIndex: packetIndex,
    warnings: warnings,
  );
  if (moreFragments) {
    return _PcapFields(
      sourceMac: fields.sourceMac,
      destinationMac: fields.destinationMac,
      sourceAddress: fields.sourceAddress,
      destinationAddress: fields.destinationAddress,
      sourcePort: fields.sourcePort,
      destinationPort: fields.destinationPort,
      protocol: fields.protocol,
      summary: '${fields.summary} (first fragment)',
      payloadLength: fields.payloadLength,
    );
  }
  return fields;
}

_PcapFields _pcapDecodeIpv6(
  List<int> data,
  int offset,
  int packetIndex,
  List<String> warnings,
) {
  if (offset + 40 > data.length) {
    warnings.add('Packet #$packetIndex IPv6 header is truncated.');
    return _PcapFields(
      protocol: 'IPv6',
      summary: 'Truncated IPv6 header (${data.length - offset} bytes)',
      payloadLength: 0,
    );
  }
  final version = data[offset] >> 4;
  if (version != 6) {
    warnings.add('Packet #$packetIndex IPv6 header is malformed.');
    return _PcapFields(
      protocol: 'IPv6',
      summary: 'Malformed IPv6 header (version $version)',
      payloadLength: 0,
    );
  }
  final payloadLength = _pcapU16(data, offset + 4);
  var nextHeader = data[offset + 6];
  final sourceAddress = pcapFormatIpv6(data.sublist(offset + 8, offset + 24));
  final destinationAddress = pcapFormatIpv6(
    data.sublist(offset + 24, offset + 40),
  );
  final payloadStart = offset + 40;
  var packetEnd = payloadLength == 0
      ? data.length
      : payloadStart + payloadLength < data.length
      ? payloadStart + payloadLength
      : data.length;
  if (payloadLength != 0 && payloadStart + payloadLength > data.length) {
    warnings.add('Packet #$packetIndex IPv6 payload is truncated.');
  }
  var cursor = payloadStart;
  var extensionCount = 0;
  while (extensionCount < 8) {
    if (nextHeader == 0 || nextHeader == 43 || nextHeader == 60) {
      if (cursor + 2 > packetEnd) {
        warnings.add(
          'Packet #$packetIndex IPv6 extension header is truncated.',
        );
        return _PcapFields(
          sourceAddress: sourceAddress,
          destinationAddress: destinationAddress,
          protocol: 'IPv6',
          summary: 'Truncated IPv6 extension header',
          payloadLength: 0,
        );
      }
      final length = (data[cursor + 1] + 1) * 8;
      if (length < 8 || cursor + length > packetEnd) {
        warnings.add(
          'Packet #$packetIndex IPv6 extension header is malformed.',
        );
        return _PcapFields(
          sourceAddress: sourceAddress,
          destinationAddress: destinationAddress,
          protocol: 'IPv6',
          summary: 'Malformed IPv6 extension header',
          payloadLength: 0,
        );
      }
      nextHeader = data[cursor];
      cursor += length;
      extensionCount++;
    } else if (nextHeader == 44) {
      if (cursor + 8 > packetEnd) {
        warnings.add('Packet #$packetIndex IPv6 fragment header is truncated.');
        return _PcapFields(
          sourceAddress: sourceAddress,
          destinationAddress: destinationAddress,
          protocol: 'IPv6',
          summary: 'Truncated IPv6 fragment header',
          payloadLength: 0,
        );
      }
      nextHeader = data[cursor];
      cursor += 8;
      extensionCount++;
    } else {
      break;
    }
  }
  if (packetEnd < cursor) packetEnd = cursor;
  final fields = _pcapDecodeTransport(
    data: data,
    start: cursor,
    end: packetEnd,
    protocolNumber: nextHeader,
    sourceAddress: sourceAddress,
    destinationAddress: destinationAddress,
    packetIndex: packetIndex,
    warnings: warnings,
  );
  if (fields.protocol == 'IPv4') {
    final length = packetEnd - cursor;
    return _PcapFields(
      sourceAddress: sourceAddress,
      destinationAddress: destinationAddress,
      protocol: 'IPv6',
      summary: 'IPv6 next header $nextHeader len=$length',
      payloadLength: length,
    );
  }
  return fields;
}

_PcapFields _pcapDecodeArp(
  List<int> data,
  int offset,
  int packetIndex,
  List<String> warnings,
) {
  final available = data.length - offset;
  if (available < 8) {
    warnings.add('Packet #$packetIndex ARP packet is truncated.');
    return _PcapFields(
      protocol: 'ARP',
      summary: 'Truncated ARP packet ($available bytes)',
      payloadLength: 0,
    );
  }
  final hardwareType = _pcapU16(data, offset);
  final protocolType = _pcapU16(data, offset + 2);
  final hardwareLength = data[offset + 4];
  final protocolLength = data[offset + 5];
  final operation = _pcapU16(data, offset + 6);
  final needed = 8 + hardwareLength * 2 + protocolLength * 2;
  if (needed > available) {
    warnings.add('Packet #$packetIndex ARP addresses are truncated.');
    return _PcapFields(
      protocol: 'ARP',
      summary:
          'Truncated ARP addresses (op $operation, htype $hardwareType, '
          'ptype 0x${protocolType.toRadixString(16)})',
      payloadLength: 0,
    );
  }
  final senderHardware = data.sublist(offset + 8, offset + 8 + hardwareLength);
  final senderProtocol = data.sublist(
    offset + 8 + hardwareLength,
    offset + 8 + hardwareLength + protocolLength,
  );
  final targetProtocolStart = offset + 8 + hardwareLength * 2 + protocolLength;
  final targetProtocol = data.sublist(
    targetProtocolStart,
    targetProtocolStart + protocolLength,
  );
  String? senderIp;
  String? targetIp;
  if (protocolType == 0x0800 && protocolLength == 4) {
    senderIp = _pcapIpv4(senderProtocol, 0);
    targetIp = _pcapIpv4(targetProtocol, 0);
  }
  final senderMac = hardwareLength == 6 ? _pcapMac(senderHardware, 0) : null;
  String summary;
  if (operation == 1) {
    summary = 'ARP request who-has ${targetIp ?? '?'} tell ${senderIp ?? '?'}';
  } else if (operation == 2) {
    summary = 'ARP reply ${senderIp ?? '?'} is-at ${senderMac ?? '?'}';
  } else {
    summary = 'ARP operation $operation';
  }
  return _PcapFields(
    sourceMac: senderMac,
    sourceAddress: senderIp,
    destinationAddress: targetIp,
    protocol: 'ARP',
    summary: summary,
    payloadLength: 0,
  );
}

_PcapFields _pcapDecodeEtherType(
  List<int> data,
  int offset,
  int etherType,
  int packetIndex,
  List<String> warnings,
) {
  if (etherType == 0x0800) {
    return _pcapDecodeIpv4(data, offset, packetIndex, warnings);
  }
  if (etherType == 0x86DD) {
    return _pcapDecodeIpv6(data, offset, packetIndex, warnings);
  }
  if (etherType == 0x0806) {
    return _pcapDecodeArp(data, offset, packetIndex, warnings);
  }
  final remaining = data.length > offset ? data.length - offset : 0;
  return _PcapFields(
    protocol: 'Ethernet',
    summary:
        'Ethernet etherType 0x${etherType.toRadixString(16).padLeft(4, '0')} '
        'len=$remaining',
    payloadLength: remaining,
  );
}

_PcapFields _pcapDecodePacket(
  List<int> data,
  int linkType,
  int packetIndex,
  List<String> warnings,
) {
  if (linkType == 1) {
    if (data.length < 14) {
      warnings.add('Packet #$packetIndex Ethernet frame is truncated.');
      return _PcapFields(
        protocol: 'Unknown',
        summary: 'Truncated Ethernet frame (${data.length} bytes)',
        payloadLength: 0,
      );
    }
    final destinationMac = _pcapMac(data, 0);
    final sourceMac = _pcapMac(data, 6);
    var etherType = _pcapU16(data, 12);
    var offset = 14;
    while (etherType == 0x8100 || etherType == 0x88A8) {
      if (offset + 4 > data.length) {
        warnings.add('Packet #$packetIndex VLAN tag is truncated.');
        return _PcapFields(
          sourceMac: sourceMac,
          destinationMac: destinationMac,
          protocol: 'Ethernet',
          summary: 'Truncated VLAN tag',
          payloadLength: 0,
        );
      }
      etherType = _pcapU16(data, offset + 2);
      offset += 4;
    }
    final fields = _pcapDecodeEtherType(
      data,
      offset,
      etherType,
      packetIndex,
      warnings,
    );
    return fields.withLink(srcMac: sourceMac, dstMac: destinationMac);
  }
  if (linkType == 113) {
    if (data.length < 16) {
      warnings.add('Packet #$packetIndex Linux SLL header is truncated.');
      return _PcapFields(
        protocol: 'Unknown',
        summary: 'Truncated Linux SLL header (${data.length} bytes)',
        payloadLength: 0,
      );
    }
    final addressLength = _pcapU16(data, 4);
    final protocol = _pcapU16(data, 14);
    String? sourceMac;
    if (addressLength >= 6 && data.length >= 14) {
      sourceMac = _pcapMac(data, 8);
    }
    final fields = _pcapDecodeEtherType(
      data,
      16,
      protocol,
      packetIndex,
      warnings,
    );
    return fields.withLink(srcMac: sourceMac);
  }
  if (linkType == 101) {
    if (data.isEmpty) {
      warnings.add('Packet #$packetIndex raw IP payload is empty.');
      return const _PcapFields(
        protocol: 'Unknown',
        summary: 'Empty raw IP payload',
        payloadLength: 0,
      );
    }
    final version = data[0] >> 4;
    if (version == 4) return _pcapDecodeIpv4(data, 0, packetIndex, warnings);
    if (version == 6) return _pcapDecodeIpv6(data, 0, packetIndex, warnings);
    warnings.add('Packet #$packetIndex raw IP version $version is unknown.');
    return _PcapFields(
      protocol: 'Unknown',
      summary: 'Raw IP payload (${data.length} bytes, version $version)',
      payloadLength: data.length,
    );
  }
  if (linkType == 228) {
    return _pcapDecodeIpv4(data, 0, packetIndex, warnings);
  }
  if (linkType == 229) {
    return _pcapDecodeIpv6(data, 0, packetIndex, warnings);
  }
  return _PcapFields(
    protocol: 'Link type $linkType',
    summary: 'Raw packet (${data.length} bytes)',
    payloadLength: data.length,
  );
}

/// Parses a classic libpcap capture (microsecond or nanosecond timestamps).
PcapInfo parsePcapBytes(List<int> input) {
  if (input.isEmpty) {
    throw const FormatException('PCAP input is empty.');
  }
  if (input.length < 24) {
    throw const FormatException(
      'PCAP input is too short for its 24-byte global header.',
    );
  }
  if (input.length > pcapMaxInputBytes) {
    throw ArgumentError('PCAP input must be at most $pcapMaxInputBytes bytes.');
  }
  for (final byte in input) {
    if (byte < 0 || byte > 255) {
      throw ArgumentError('PCAP bytes must be between 0 and 255.');
    }
  }
  final bytes = Uint8List.fromList(input);
  if (bytes[0] == 0x0A &&
      bytes[1] == 0x0D &&
      bytes[2] == 0x0D &&
      bytes[3] == 0x0A) {
    throw const FormatException(
      'PCAPNG captures are not supported; provide a classic libpcap file.',
    );
  }
  final magicBig = _pcapU32(bytes, 0);
  final bool bigEndian;
  final bool nanosecond;
  if (magicBig == 0xA1B2C3D4) {
    bigEndian = true;
    nanosecond = false;
  } else if (magicBig == 0xD4C3B2A1) {
    bigEndian = false;
    nanosecond = false;
  } else if (magicBig == 0xA1B23C4D) {
    bigEndian = true;
    nanosecond = true;
  } else if (magicBig == 0x4D3CB2A1) {
    bigEndian = false;
    nanosecond = true;
  } else {
    throw FormatException(
      'Invalid PCAP magic 0x${magicBig.toRadixString(16).padLeft(8, '0')}.',
    );
  }
  final bd = ByteData.sublistView(bytes);
  final endian = bigEndian ? Endian.big : Endian.little;
  final versionMajor = bd.getUint16(4, endian);
  final versionMinor = bd.getUint16(6, endian);
  final thisZone = bd.getInt32(8, endian);
  final sigfigs = bd.getUint32(12, endian);
  final snaplen = bd.getUint32(16, endian);
  final rawLinkType = bd.getUint32(20, endian);
  final linkType = rawLinkType & 0xFFFF;
  final linkTypeName = _pcapLinkTypes[linkType] ?? 'Link type $linkType';
  final warnings = <String>[];
  if (versionMajor != 2 || versionMinor != 4) {
    warnings.add('Unusual PCAP version $versionMajor.$versionMinor.');
  }
  if (!_pcapLinkTypes.containsKey(linkType)) {
    warnings.add('No protocol decoder for link type $linkType.');
  }
  final packets = <PcapPacket>[];
  var offset = 24;
  var index = 1;
  while (offset < bytes.length) {
    if (offset + 16 > bytes.length) {
      throw FormatException(
        'PCAP packet #$index header is truncated at offset $offset.',
      );
    }
    final timestampSeconds = bd.getUint32(offset, endian);
    final timestampFraction = bd.getUint32(offset + 4, endian);
    final capturedLength = bd.getUint32(offset + 8, endian);
    final originalLength = bd.getUint32(offset + 12, endian);
    if (capturedLength > bytes.length - (offset + 16)) {
      throw FormatException(
        'PCAP packet #$index captured length $capturedLength exceeds '
        'remaining file data.',
      );
    }
    if (originalLength < capturedLength) {
      throw FormatException(
        'PCAP packet #$index original length $originalLength is smaller than '
        'captured length $capturedLength.',
      );
    }
    final micros = nanosecond ? timestampFraction ~/ 1000 : timestampFraction;
    final timestamp = DateTime.fromMicrosecondsSinceEpoch(
      timestampSeconds * 1000000 + micros,
      isUtc: true,
    );
    final data = Uint8List.fromList(
      bytes.sublist(offset + 16, offset + 16 + capturedLength),
    );
    final fields = _pcapDecodePacket(data, linkType, index, warnings);
    packets.add(
      PcapPacket(
        index: index,
        timestamp: timestamp,
        timestampSeconds: timestampSeconds,
        timestampFraction: timestampFraction,
        capturedLength: capturedLength,
        originalLength: originalLength,
        linkTypeName: linkTypeName,
        sourceMac: fields.sourceMac,
        destinationMac: fields.destinationMac,
        sourceAddress: fields.sourceAddress,
        destinationAddress: fields.destinationAddress,
        sourcePort: fields.sourcePort,
        destinationPort: fields.destinationPort,
        protocol: fields.protocol,
        summary: fields.summary,
        payloadLength: fields.payloadLength,
      ),
    );
    offset += 16 + capturedLength;
    index++;
  }
  return PcapInfo(
    fileSize: bytes.length,
    bigEndian: bigEndian,
    nanosecondTimestamps: nanosecond,
    versionMajor: versionMajor,
    versionMinor: versionMinor,
    thisZone: thisZone,
    sigfigs: sigfigs,
    snaplen: snaplen,
    linkType: linkType,
    linkTypeName: linkTypeName,
    packets: List<PcapPacket>.unmodifiable(packets),
    warnings: List<String>.unmodifiable(warnings),
  );
}

/// Decodes Base64 PCAP data and inspects the capture.
PcapInfo inspectPcapBase64(String input) {
  return parsePcapBytes(decodePcapBase64(input));
}

String _cleanPcapBase64(String input) {
  var text = input.trim();
  if (text.toLowerCase().startsWith('data:')) {
    final comma = text.indexOf(',');
    if (comma > 0 &&
        text.substring(0, comma).toLowerCase().contains(';base64')) {
      text = text.substring(comma + 1);
    }
  }
  return text.replaceAll(RegExp(r'\s+'), '');
}

/// Decodes Base64 PCAP data, accepting whitespace and data URLs.
Uint8List decodePcapBase64(String input) {
  if (input.length > pcapMaxBase64Characters) {
    throw ArgumentError(
      'PCAP Base64 input must be at most $pcapMaxBase64Characters characters.',
    );
  }
  final cleaned = _cleanPcapBase64(input);
  if (cleaned.isEmpty) {
    throw const FormatException('PCAP Base64 input is required.');
  }
  List<int> decoded;
  try {
    decoded = base64Decode(cleaned);
  } on FormatException {
    throw const FormatException('Input is not valid Base64.');
  }
  return Uint8List.fromList(decoded);
}

class PcapInspectorScreen extends StatefulWidget {
  const PcapInspectorScreen({super.key});

  @override
  State<PcapInspectorScreen> createState() => _PcapInspectorScreenState();
}

class _PcapInspectorScreenState extends State<PcapInspectorScreen> {
  static const String _sampleBase64 =
      '1MOyoQIABAAAAAAAAAAAAP//AAABAAAAJn2TZUDiAQA2AAAANgAAAAARIjNEVWZ3iJmquwgARQAAKBI0QABABgAACgAAAQoAAAIwOQBQAAAAAQAAAABQAvrwAAAAACd9k2UgoQcARwAAAEcAAAAAESIzRFVmd4iZqrsIAEUAADkSNEAAQBEAAAoAAAEICAgIw1AANQAlAAAaKwEAAAEAAAAAAAAHZXhhbXBsZQNjb20AAAEAASh9k2WQ0AMAKgAAACoAAAD///////9md4iZqrsIBgABCAAGBAABZneImaq7CgAAAQAAAAAAAAoAAAIpfZNlP0IPAEIAAABCAAAAMzMAAAD7ZneImaq7ht1gAAAAAAwR/yABDbgAAAAAAAAAAAAAAAEgAQ24AAAAAAAAAAAAAAACFOkU6QAMAAABAgME';

  final _controller = TextEditingController(text: _sampleBase64);

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    PcapInfo? info;
    var error = '';
    try {
      info = inspectPcapBase64(_controller.text);
    } on FormatException catch (caught) {
      error = caught.message;
    } on ArgumentError catch (caught) {
      error = '${caught.message}';
    }
    var summary = '';
    var packetLines = '';
    if (info != null) {
      final protocols = info.protocolCounts.entries
          .map((entry) => '${entry.key} ${entry.value}')
          .join(' · ');
      final first = info.packets.isEmpty
          ? '(none)'
          : _pcapFormatTimestamp(info.packets.first.timestamp);
      final last = info.packets.isEmpty
          ? '(none)'
          : _pcapFormatTimestamp(info.packets.last.timestamp);
      summary =
          'Classic PCAP · ${info.bigEndian ? 'big-endian' : 'little-endian'} · '
          '${info.nanosecondTimestamps ? 'nanosecond' : 'microsecond'} '
          'timestamps · v${info.versionMajor}.${info.versionMinor} · '
          'linktype ${info.linkType} (${info.linkTypeName})\n'
          'Packets: ${info.packetCount} · captured ${info.totalCapturedBytes} B · '
          'original ${info.totalOriginalBytes} B · snaplen ${info.snaplen} · '
          'timezone ${info.thisZone} · sigfigs ${info.sigfigs}\n'
          'Protocols: ${protocols.isEmpty ? '(none)' : protocols}\n'
          'First: $first · Last: $last'
          '${info.warnings.isEmpty ? '' : '\nWarnings:\n${info.warnings.join('\n')}'}';
      packetLines = info.packets
          .map(
            (packet) =>
                '#${packet.index} ${_pcapFormatTimestamp(packet.timestamp)} · '
                '${packet.capturedLength} B (orig ${packet.originalLength}) · '
                '${packet.linkTypeName}${packet.sourceMac == null ? '' : ' · ${packet.sourceMac} → ${packet.destinationMac ?? '?'}'}\n'
                '  ${packet.protocol} · ${packet.summary} · payload ${packet.payloadLength} B',
          )
          .join('\n');
    }
    final report =
        '$summary\n\nPackets (${info?.packetCount ?? 0})\n$packetLines';
    return Scaffold(
      appBar: AppBar(title: const Text('PCAP Capture Inspector')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text(
            'Inspect classic libpcap captures from Base64: global header, '
            'packet timestamps, link layers, Ethernet/VLAN, IPv4/IPv6, '
            'TCP/UDP/ICMP/ARP summaries, and DNS query details.',
            style: theme.textTheme.bodyMedium,
          ),
          const SizedBox(height: 16),
          TextField(
            controller: _controller,
            minLines: 5,
            maxLines: 12,
            onChanged: (_) => setState(() {}),
            style: const TextStyle(fontFamily: 'monospace', fontSize: 12),
            decoration: const InputDecoration(
              labelText: 'PCAP Base64',
              helperText: 'Base64 of a classic .pcap capture (max 2 MB).',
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
          if (info != null) ...[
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
                            'PCAP summary',
                            style: theme.textTheme.titleSmall?.copyWith(
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                        CopyButton(text: report),
                      ],
                    ),
                    const SizedBox(height: 8),
                    SelectableText(summary, style: theme.textTheme.bodySmall),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 12),
            Card(
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text(
                      'Packets (${info.packetCount})',
                      style: theme.textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 8),
                    SelectableText(
                      packetLines.isEmpty ? 'No packets.' : packetLines,
                      style: const TextStyle(
                        fontFamily: 'monospace',
                        fontSize: 12,
                      ),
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
