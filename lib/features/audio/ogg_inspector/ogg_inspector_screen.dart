import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter/material.dart';

import '../../../core/widgets/shared_widgets.dart';

const int oggMaxInputBytes = 500000;
const int oggMaxBase64Characters = 1000000;
const int _oggMaxPages = 20000;
const int _oggMaxPacketBytes = 400000;
const int _oggMaxComments = 10000;

final List<int> _oggCrcTable = List<int>.generate(256, (index) {
  var crc = (index << 24) & 0xFFFFFFFF;
  for (var bit = 0; bit < 8; bit++) {
    if ((crc & 0x80000000) != 0) {
      crc = ((crc << 1) ^ 0x04C11DB7) & 0xFFFFFFFF;
    } else {
      crc = (crc << 1) & 0xFFFFFFFF;
    }
  }
  return crc;
});

int _oggCrc32(List<int> data, int start, int end, int zeroStart, int zeroEnd) {
  var crc = 0;
  for (var index = start; index < end; index++) {
    final byte = index >= zeroStart && index < zeroEnd
        ? 0
        : (data[index] & 0xFF);
    final tableIndex = ((crc >> 24) ^ byte) & 0xFF;
    crc = (((crc << 8) & 0xFFFFFFFF) ^ _oggCrcTable[tableIndex]) & 0xFFFFFFFF;
  }
  return crc & 0xFFFFFFFF;
}

int _oggU16Le(List<int> data, int offset) =>
    (data[offset] & 0xFF) | ((data[offset + 1] & 0xFF) << 8);

int _oggU32Le(List<int> data, int offset) =>
    (data[offset] & 0xFF) |
    ((data[offset + 1] & 0xFF) << 8) |
    ((data[offset + 2] & 0xFF) << 16) |
    ((data[offset + 3] & 0xFF) << 24);

int _oggI16Le(List<int> data, int offset) {
  final value = _oggU16Le(data, offset);
  return value >= 0x8000 ? value - 0x10000 : value;
}

int _oggI32Le(List<int> data, int offset) {
  final value = _oggU32Le(data, offset);
  return value >= 0x80000000 ? value - 0x100000000 : value;
}

int? _oggGranulePosition(List<int> data, int offset) {
  var allOnes = true;
  for (var index = 0; index < 8; index++) {
    if ((data[offset + index] & 0xFF) != 0xFF) {
      allOnes = false;
      break;
    }
  }
  if (allOnes) return null;
  var value = BigInt.zero;
  for (var index = 7; index >= 0; index--) {
    value = (value << 8) | BigInt.from(data[offset + index] & 0xFF);
  }
  if (value > BigInt.from(0x7FFFFFFFFFFFFFFF)) return null;
  return value.toInt();
}

void _validateOggBytes(List<int> bytes) {
  if (bytes.isEmpty) {
    throw const FormatException('Ogg input is empty.');
  }
  if (bytes.length < 27) {
    throw const FormatException('Ogg input is too short to contain a page.');
  }
  if (bytes.length > oggMaxInputBytes) {
    throw ArgumentError('Ogg input must be at most $oggMaxInputBytes bytes.');
  }
  for (final byte in bytes) {
    if (byte < 0 || byte > 255) {
      throw ArgumentError('Ogg bytes must be between 0 and 255.');
    }
  }
}

class OggPage {
  const OggPage({
    required this.index,
    required this.offset,
    required this.size,
    required this.version,
    required this.headerType,
    required this.granulePosition,
    required this.serialNumber,
    required this.sequenceNumber,
    required this.crcChecksum,
    required this.crcValid,
    required this.segmentCount,
    required this.dataOffset,
    required this.payloadSize,
  });

  final int index;
  final int offset;
  final int size;
  final int version;
  final int headerType;
  final int? granulePosition;
  final int serialNumber;
  final int sequenceNumber;
  final int crcChecksum;
  final bool crcValid;
  final int segmentCount;
  final int dataOffset;
  final int payloadSize;

  bool get continued => (headerType & 0x01) != 0;
  bool get bos => (headerType & 0x02) != 0;
  bool get eos => (headerType & 0x04) != 0;
}

class OggStreamInfo {
  const OggStreamInfo({
    required this.serialNumber,
    required this.firstPageIndex,
    required this.pageCount,
    required this.packetCount,
    required this.codec,
    required this.channels,
    required this.sampleRate,
    required this.preSkip,
    required this.outputGainDb,
    required this.bitrateNominal,
    required this.blocksize0,
    required this.blocksize1,
    required this.vendor,
    required this.comments,
    required this.lastGranulePosition,
    required this.hasEos,
    required this.durationSeconds,
  });

  final int serialNumber;
  final int firstPageIndex;
  final int pageCount;
  final int packetCount;
  final String codec;
  final int channels;
  final int sampleRate;
  final int? preSkip;
  final double? outputGainDb;
  final int? bitrateNominal;
  final int? blocksize0;
  final int? blocksize1;
  final String? vendor;
  final List<String> comments;
  final int? lastGranulePosition;
  final bool hasEos;
  final double? durationSeconds;
}

class OggInspection {
  const OggInspection({
    required this.pages,
    required this.streams,
    required this.warnings,
  });

  final List<OggPage> pages;
  final List<OggStreamInfo> streams;
  final List<String> warnings;

  bool get allCrcValid => pages.every((page) => page.crcValid);
}

class _OggStreamState {
  _OggStreamState({required this.serialNumber, required this.firstPageIndex});

  final int serialNumber;
  final int firstPageIndex;
  int pageCount = 0;
  int packetCount = 0;
  String codec = 'Unknown';
  int channels = 0;
  int sampleRate = 0;
  int? preSkip;
  double? outputGainDb;
  int? bitrateNominal;
  int? blocksize0;
  int? blocksize1;
  String? vendor;
  final List<String> comments = <String>[];
  int? lastGranulePosition;
  bool hasEos = false;
  bool firstPacketSeen = false;
  final List<int> partialPacket = <int>[];
}

({String vendor, List<String> comments}) _parseOggComments(
  List<int> packet,
  int start,
) {
  var position = start;
  if (position + 4 > packet.length) {
    throw const FormatException('Truncated Ogg comment vendor length.');
  }
  final vendorLength = _oggU32Le(packet, position);
  position += 4;
  if (vendorLength > packet.length - position) {
    throw const FormatException('Truncated Ogg comment vendor string.');
  }
  final vendor = utf8.decode(
    packet.sublist(position, position + vendorLength),
    allowMalformed: true,
  );
  position += vendorLength;
  if (position + 4 > packet.length) {
    throw const FormatException('Truncated Ogg comment count.');
  }
  final count = _oggU32Le(packet, position);
  position += 4;
  if (count > _oggMaxComments) {
    throw const FormatException('Ogg comment list is too large.');
  }
  final comments = <String>[];
  for (var index = 0; index < count; index++) {
    if (position + 4 > packet.length) {
      throw const FormatException('Truncated Ogg comment length.');
    }
    final length = _oggU32Le(packet, position);
    position += 4;
    if (length > packet.length - position) {
      throw const FormatException('Truncated Ogg comment string.');
    }
    comments.add(
      utf8.decode(
        packet.sublist(position, position + length),
        allowMalformed: true,
      ),
    );
    position += length;
  }
  return (vendor: vendor, comments: comments);
}

void _parseOggFirstPacket(
  _OggStreamState state,
  List<int> packet,
  List<String> warnings,
) {
  final isOpus =
      packet.length >= 8 &&
      String.fromCharCodes(packet.sublist(0, 8)) == 'OpusHead';
  final isVorbis =
      packet.length >= 7 &&
      packet[0] == 0x01 &&
      String.fromCharCodes(packet.sublist(1, 7)) == 'vorbis';
  if (isOpus) {
    state.codec = 'Opus';
    try {
      if (packet.length < 19) {
        throw const FormatException('OpusHead packet is too short.');
      }
      final version = packet[8] & 0xFF;
      final channelCount = packet[9] & 0xFF;
      final preSkip = _oggU16Le(packet, 10);
      final inputRate = _oggU32Le(packet, 12);
      final gain = _oggI16Le(packet, 16) / 256.0;
      final mappingFamily = packet[18] & 0xFF;
      if ((version & 0xF0) != 0) {
        throw FormatException('Unsupported OpusHead version $version.');
      }
      if (channelCount == 0) {
        throw const FormatException('OpusHead channel count is zero.');
      }
      if (mappingFamily != 0) {
        if (packet.length < 21 + channelCount) {
          throw const FormatException('Truncated Opus channel mapping table.');
        }
      }
      state.channels = channelCount;
      state.sampleRate = inputRate;
      state.preSkip = preSkip;
      state.outputGainDb = gain;
    } on FormatException catch (caught) {
      warnings.add(
        'Stream ${state.serialNumber} has an invalid OpusHead: ${caught.message}',
      );
    }
    return;
  }
  if (isVorbis) {
    state.codec = 'Vorbis';
    try {
      if (packet.length < 30) {
        throw const FormatException(
          'Vorbis identification packet is too short.',
        );
      }
      final version = _oggU32Le(packet, 7);
      final channels = packet[11] & 0xFF;
      final sampleRate = _oggU32Le(packet, 12);
      final nominal = _oggI32Le(packet, 20);
      final blocksizeByte = packet[28] & 0xFF;
      final framing = packet[29] & 0xFF;
      if (version != 0) {
        throw FormatException('Unsupported Vorbis version $version.');
      }
      if (channels == 0 || sampleRate == 0) {
        throw const FormatException(
          'Invalid Vorbis channel count or sample rate.',
        );
      }
      if ((framing & 0x01) != 1) {
        throw const FormatException('Vorbis framing bit is not set.');
      }
      state.channels = channels;
      state.sampleRate = sampleRate;
      state.bitrateNominal = nominal;
      state.blocksize0 = 1 << (blocksizeByte & 0x0F);
      state.blocksize1 = 1 << ((blocksizeByte >> 4) & 0x0F);
    } on FormatException catch (caught) {
      warnings.add(
        'Stream ${state.serialNumber} has an invalid Vorbis header: ${caught.message}',
      );
    }
    return;
  }
  state.codec = 'Unknown';
}

void _parseOggSecondPacket(
  _OggStreamState state,
  List<int> packet,
  List<String> warnings,
) {
  if (state.codec == 'Opus') {
    if (packet.length < 8 ||
        String.fromCharCodes(packet.sublist(0, 8)) != 'OpusTags') {
      warnings.add(
        'Stream ${state.serialNumber} is missing a valid OpusTags packet.',
      );
      return;
    }
    try {
      final parsed = _parseOggComments(packet, 8);
      state.vendor = parsed.vendor;
      state.comments
        ..clear()
        ..addAll(parsed.comments);
    } on FormatException catch (caught) {
      warnings.add(
        'Stream ${state.serialNumber} has invalid OpusTags: ${caught.message}',
      );
    }
    return;
  }
  if (state.codec == 'Vorbis') {
    if (packet.length < 7 ||
        packet[0] != 0x03 ||
        String.fromCharCodes(packet.sublist(1, 7)) != 'vorbis') {
      warnings.add(
        'Stream ${state.serialNumber} is missing a Vorbis comment header.',
      );
      return;
    }
    try {
      final parsed = _parseOggComments(packet, 7);
      state.vendor = parsed.vendor;
      state.comments
        ..clear()
        ..addAll(parsed.comments);
    } on FormatException catch (caught) {
      warnings.add(
        'Stream ${state.serialNumber} has invalid Vorbis comments: '
        '${caught.message}',
      );
    }
  }
}

OggInspection inspectOggBytes(List<int> bytes) {
  _validateOggBytes(bytes);
  final warnings = <String>[];
  final pages = <OggPage>[];
  final states = <int, _OggStreamState>{};
  var offset = 0;
  while (offset < bytes.length) {
    if (bytes.length - offset < 27) {
      throw FormatException('Truncated Ogg page header at offset $offset.');
    }
    if (bytes[offset] != 0x4F ||
        bytes[offset + 1] != 0x67 ||
        bytes[offset + 2] != 0x67 ||
        bytes[offset + 3] != 0x53) {
      throw FormatException('Invalid OggS capture pattern at offset $offset.');
    }
    final version = bytes[offset + 4] & 0xFF;
    if (version != 0) {
      throw FormatException('Unsupported Ogg page version $version.');
    }
    final headerType = bytes[offset + 5] & 0xFF;
    final granulePosition = _oggGranulePosition(bytes, offset + 6);
    final serialNumber = _oggU32Le(bytes, offset + 14);
    final sequenceNumber = _oggU32Le(bytes, offset + 18);
    final storedCrc = _oggU32Le(bytes, offset + 22);
    final segmentCount = bytes[offset + 26] & 0xFF;
    final tableEnd = offset + 27 + segmentCount;
    if (tableEnd > bytes.length) {
      throw FormatException('Truncated Ogg segment table at offset $offset.');
    }
    var payloadSize = 0;
    for (var index = 0; index < segmentCount; index++) {
      payloadSize += bytes[offset + 27 + index] & 0xFF;
    }
    final pageSize = 27 + segmentCount + payloadSize;
    if (offset + pageSize > bytes.length) {
      throw FormatException('Ogg page at offset $offset exceeds input length.');
    }
    if (pages.length >= _oggMaxPages) {
      throw ArgumentError('Ogg input contains more than $_oggMaxPages pages.');
    }
    final computedCrc = _oggCrc32(
      bytes,
      offset,
      offset + pageSize,
      offset + 22,
      offset + 26,
    );
    final crcValid = storedCrc == computedCrc;
    if (!crcValid) {
      warnings.add(
        'Page ${pages.length + 1} at offset $offset has an invalid CRC.',
      );
    }
    if ((headerType & 0xF8) != 0) {
      warnings.add('Page ${pages.length + 1} sets reserved header type bits.');
    }
    final page = OggPage(
      index: pages.length,
      offset: offset,
      size: pageSize,
      version: version,
      headerType: headerType,
      granulePosition: granulePosition,
      serialNumber: serialNumber,
      sequenceNumber: sequenceNumber,
      crcChecksum: storedCrc,
      crcValid: crcValid,
      segmentCount: segmentCount,
      dataOffset: offset + 27 + segmentCount,
      payloadSize: payloadSize,
    );
    pages.add(page);

    var state = states[serialNumber];
    if (page.bos) {
      if (state != null) {
        warnings.add('Stream ${page.serialNumber} has more than one BOS page.');
      } else {
        state = _OggStreamState(
          serialNumber: page.serialNumber,
          firstPageIndex: page.index,
        );
        states[serialNumber] = state;
      }
    } else if (state == null) {
      warnings.add(
        'Page ${page.index + 1} for stream ${page.serialNumber} has no BOS '
        'page before it.',
      );
      state = _OggStreamState(
        serialNumber: page.serialNumber,
        firstPageIndex: page.index,
      );
      states[serialNumber] = state;
    }
    state.pageCount++;
    if (page.granulePosition != null) {
      state.lastGranulePosition = page.granulePosition;
    }
    if (page.eos) state.hasEos = true;

    if (page.continued) {
      if (state.partialPacket.isEmpty) {
        warnings.add(
          'Page ${page.index + 1} is marked continued but no partial packet '
          'exists.',
        );
      }
    } else if (state.partialPacket.isNotEmpty) {
      warnings.add(
        'Page ${page.index + 1} starts a new packet while the previous packet '
        'for stream ${page.serialNumber} was incomplete.',
      );
      state.partialPacket.clear();
    }

    var payloadPosition = page.dataOffset;
    final tableOffset = offset + 27;
    for (var segmentIndex = 0; segmentIndex < segmentCount; segmentIndex++) {
      final lacing = bytes[tableOffset + segmentIndex] & 0xFF;
      if (lacing > 0) {
        state.partialPacket.addAll(
          bytes.sublist(payloadPosition, payloadPosition + lacing),
        );
      }
      payloadPosition += lacing;
      if (state.partialPacket.length > _oggMaxPacketBytes) {
        throw ArgumentError(
          'Ogg packet for stream ${page.serialNumber} exceeds '
          '$_oggMaxPacketBytes bytes.',
        );
      }
      if (lacing < 255) {
        final packet = List<int>.from(state.partialPacket);
        state.partialPacket.clear();
        state.packetCount++;
        if (!state.firstPacketSeen) {
          state.firstPacketSeen = true;
          _parseOggFirstPacket(state, packet, warnings);
        } else if (state.packetCount == 2) {
          _parseOggSecondPacket(state, packet, warnings);
        }
      }
    }
    offset += pageSize;
  }

  final streams = <OggStreamInfo>[];
  for (final state in states.values) {
    if (state.partialPacket.isNotEmpty) {
      warnings.add(
        'Stream ${state.serialNumber} ended with an incomplete packet.',
      );
    }
    double? duration;
    if (state.lastGranulePosition != null) {
      if (state.codec == 'Opus') {
        final samples = state.lastGranulePosition! - (state.preSkip ?? 0);
        if (samples >= 0) duration = samples / 48000.0;
      } else if (state.codec == 'Vorbis' && state.sampleRate > 0) {
        duration = state.lastGranulePosition! / state.sampleRate;
      }
    }
    streams.add(
      OggStreamInfo(
        serialNumber: state.serialNumber,
        firstPageIndex: state.firstPageIndex,
        pageCount: state.pageCount,
        packetCount: state.packetCount,
        codec: state.codec,
        channels: state.channels,
        sampleRate: state.sampleRate,
        preSkip: state.preSkip,
        outputGainDb: state.outputGainDb,
        bitrateNominal: state.bitrateNominal,
        blocksize0: state.blocksize0,
        blocksize1: state.blocksize1,
        vendor: state.vendor,
        comments: List<String>.unmodifiable(state.comments),
        lastGranulePosition: state.lastGranulePosition,
        hasEos: state.hasEos,
        durationSeconds: duration,
      ),
    );
  }
  return OggInspection(
    pages: List<OggPage>.unmodifiable(pages),
    streams: List<OggStreamInfo>.unmodifiable(streams),
    warnings: List<String>.unmodifiable(warnings),
  );
}

String _cleanOggBase64(String input) {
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

/// Decodes Base64 Ogg bytes, accepting whitespace and data URLs.
Uint8List decodeOggBase64(String input) {
  if (input.length > oggMaxBase64Characters) {
    throw ArgumentError(
      'Ogg Base64 input must be at most $oggMaxBase64Characters characters.',
    );
  }
  final cleaned = _cleanOggBase64(input);
  if (cleaned.isEmpty) {
    throw const FormatException('Ogg Base64 input is required.');
  }
  List<int> decoded;
  try {
    decoded = base64Decode(cleaned);
  } on FormatException {
    throw const FormatException('Input is not valid Base64.');
  }
  return Uint8List.fromList(decoded);
}

/// Decodes Base64 Ogg data and inspects its pages and codec streams.
OggInspection inspectOggBase64(String input) {
  return inspectOggBytes(decodeOggBase64(input));
}

class OggInspectorScreen extends StatefulWidget {
  const OggInspectorScreen({super.key});

  @override
  State<OggInspectorScreen> createState() => _OggInspectorScreenState();
}

class _OggInspectorScreenState extends State<OggInspectorScreen> {
  static const String _sampleBase64 =
      'T2dnUwACAAAAAAAAAAB4VjQSAAAAACPssD4BE09wdXNIZWFkAQI4AYC7AAAAAABPZ2dTAAAAAAAAAAAAAHhWNBIBAAAAFdoAfwFHT3B1c1RhZ3MTAAAARGV4b3IgT2dnIEluc3BlY3RvcgIAAAAQAAAAVElUTEU9RGV4b3IgRGVtbwwAAABBUlRJU1Q9RGV4b3JPZ2dTAAS4vAAAAAAAAHhWNBICAAAAo8T+8QED+P/+';

  final _controller = TextEditingController(text: _sampleBase64);

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    OggInspection? inspection;
    var error = '';
    try {
      inspection = inspectOggBase64(_controller.text);
    } on FormatException catch (caught) {
      error = caught.message;
    } on ArgumentError catch (caught) {
      error = '${caught.message}';
    }
    var summary = '';
    var streamLines = '';
    var pageLines = '';
    if (inspection != null) {
      final totalPackets = inspection.streams.fold<int>(
        0,
        (sum, stream) => sum + stream.packetCount,
      );
      summary =
          'Streams: ${inspection.streams.length} · '
          'Pages: ${inspection.pages.length} · '
          'Packets: $totalPackets · '
          'CRC: ${inspection.allCrcValid ? 'all valid' : 'errors found'}'
          '${inspection.warnings.isEmpty ? '' : '\nWarnings: ${inspection.warnings.join(' ')}'}';
      final streamOutput = <String>[];
      for (final stream in inspection.streams) {
        final details = <String>[
          'Stream 0x${stream.serialNumber.toRadixString(16).padLeft(8, '0')}',
          stream.codec,
          if (stream.channels > 0) '${stream.channels} ch',
          if (stream.sampleRate > 0) '${stream.sampleRate} Hz',
          if (stream.codec == 'Opus' && stream.sampleRate != 48000)
            '48000 Hz decode',
          if (stream.preSkip != null) 'pre-skip ${stream.preSkip}',
          if (stream.outputGainDb != null &&
              stream.outputGainDb!.toStringAsFixed(2) != '0.00')
            'gain ${stream.outputGainDb!.toStringAsFixed(2)} dB',
          if (stream.bitrateNominal != null)
            'nominal ${stream.bitrateNominal} bps',
          if (stream.blocksize0 != null && stream.blocksize1 != null)
            'blocks ${stream.blocksize0}/${stream.blocksize1}',
          'pages ${stream.pageCount}',
          'packets ${stream.packetCount}',
          if (stream.durationSeconds != null)
            'duration ${stream.durationSeconds!.toStringAsFixed(3)} s',
          if (stream.lastGranulePosition != null)
            'last granule ${stream.lastGranulePosition}',
          if (stream.hasEos) 'EOS',
        ];
        streamOutput.add(details.join(' · '));
        if (stream.vendor != null) {
          streamOutput.add('  Vendor: ${stream.vendor}');
        }
        if (stream.comments.isNotEmpty) {
          streamOutput.add('  Comments: ${stream.comments.join('; ')}');
        }
      }
      streamLines = streamOutput.join('\n');
      final pagesOutput = <String>[];
      final limit = inspection.pages.length > 200
          ? 200
          : inspection.pages.length;
      for (var index = 0; index < limit; index++) {
        final page = inspection.pages[index];
        final flags = <String>[
          if (page.bos) 'BOS',
          if (page.continued) 'continued',
          if (page.eos) 'EOS',
        ];
        pagesOutput.add(
          '#${page.index + 1} @${page.offset} · ${page.size} bytes · '
          'serial 0x${page.serialNumber.toRadixString(16).padLeft(8, '0')} · '
          'seq ${page.sequenceNumber} · '
          'granule ${page.granulePosition ?? 'none'} · '
          '${page.segmentCount} segment(s) · '
          '${flags.isEmpty ? 'normal' : flags.join('/')} · '
          'CRC ${page.crcValid ? 'valid' : 'invalid'}',
        );
      }
      if (inspection.pages.length > limit) {
        pagesOutput.add(
          '… ${inspection.pages.length - limit} additional page(s) omitted.',
        );
      }
      pageLines = pagesOutput.join('\n');
    }
    final report = '$summary\n$streamLines\n\n$pageLines';
    return Scaffold(
      appBar: AppBar(title: const Text('Ogg Container Inspector')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text(
            'Inspect Ogg pages, sequence numbers, granule positions, CRC '
            'checksums, Opus/Vorbis stream headers, comments, and duration '
            'from Base64.',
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
              labelText: 'Ogg Base64',
              helperText: 'Base64 of an .ogg / .opus / .oga file (max 500 KB).',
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
          if (inspection != null) ...[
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
                            'Ogg summary',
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
                    if (streamLines.isNotEmpty) ...[
                      const SizedBox(height: 8),
                      SelectableText(
                        streamLines,
                        style: theme.textTheme.bodySmall,
                      ),
                    ],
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
                      'Pages (${inspection.pages.length})',
                      style: theme.textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 8),
                    SelectableText(
                      pageLines,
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
