import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter/material.dart';

import '../../../core/widgets/shared_widgets.dart';

const int adtsMaxInputBytes = 500000;
const int adtsMaxBase64Characters = 1000000;
const int _adtsMaxFrames = 50000;

const List<int> _adtsSampleRates = [
  96000,
  88200,
  64000,
  48000,
  44100,
  32000,
  24000,
  22050,
  16000,
  12000,
  11025,
  8000,
  7350,
];

const List<String> _adtsProfiles = ['Main', 'LC', 'SSR', 'LTP'];

String _adtsChannelName(int config) {
  switch (config) {
    case 0:
      return 'Program config';
    case 1:
      return 'Mono';
    case 2:
      return 'Stereo';
    case 3:
      return '3 channels';
    case 4:
      return '4 channels';
    case 5:
      return '5 channels';
    case 6:
      return '5.1';
    case 7:
      return '7.1';
    default:
      return 'Unknown';
  }
}

int _adtsBits(List<int> data, int offset, int start, int length) {
  var value = 0;
  for (var index = 0; index < length; index++) {
    final bitPosition = start + index;
    final byte = data[offset + (bitPosition >> 3)] & 0xFF;
    final bit = (byte >> (7 - (bitPosition & 7))) & 1;
    value = (value << 1) | bit;
  }
  return value;
}

class AdtsFrame {
  const AdtsFrame({
    required this.offset,
    required this.frameLength,
    required this.headerLength,
    required this.mpegVersion,
    required this.profile,
    required this.samplingFrequencyIndex,
    required this.channelConfiguration,
    required this.sampleRate,
    required this.crcProtected,
    required this.rawDataBlocks,
    required this.bufferFullness,
  });

  final int offset;
  final int frameLength;
  final int headerLength;
  final int mpegVersion;
  final int profile;
  final int samplingFrequencyIndex;
  final int channelConfiguration;
  final int sampleRate;
  final bool crcProtected;
  final int rawDataBlocks;
  final int bufferFullness;

  int get payloadLength => frameLength - headerLength;
  String get profileName => _adtsProfiles[profile];
  String get channelName => _adtsChannelName(channelConfiguration);
  String get mpegLabel => mpegVersion == 4 ? 'MPEG-4' : 'MPEG-2';
  int get sampleCount => rawDataBlocks * 1024;
  double get durationSeconds => sampleCount / sampleRate;
}

class AdtsInspection {
  const AdtsInspection({
    required this.frames,
    required this.warnings,
    required this.id3v2Bytes,
    required this.id3v1Bytes,
    required this.totalPayloadBytes,
    required this.totalDurationSeconds,
  });

  final List<AdtsFrame> frames;
  final List<String> warnings;
  final int id3v2Bytes;
  final int id3v1Bytes;
  final int totalPayloadBytes;
  final double totalDurationSeconds;

  AdtsFrame get firstFrame => frames.first;
}

void _validateAdtsBytes(List<int> bytes) {
  if (bytes.isEmpty) {
    throw const FormatException('ADTS input is empty.');
  }
  if (bytes.length > adtsMaxInputBytes) {
    throw ArgumentError('ADTS input must be at most $adtsMaxInputBytes bytes.');
  }
  for (final byte in bytes) {
    if (byte < 0 || byte > 255) {
      throw ArgumentError('ADTS bytes must be between 0 and 255.');
    }
  }
}

int _id3v2TagLength(List<int> bytes) {
  if (bytes.length < 10 ||
      bytes[0] != 0x49 ||
      bytes[1] != 0x44 ||
      bytes[2] != 0x33) {
    return 0;
  }
  for (final index in [6, 7, 8, 9]) {
    if ((bytes[index] & 0x80) != 0) {
      throw const FormatException('Invalid ID3v2 syncsafe tag size.');
    }
  }
  final payloadSize =
      ((bytes[6] & 0x7F) << 21) |
      ((bytes[7] & 0x7F) << 14) |
      ((bytes[8] & 0x7F) << 7) |
      (bytes[9] & 0x7F);
  final footer = (bytes[5] & 0x10) != 0 ? 10 : 0;
  final total = 10 + payloadSize + footer;
  if (total > bytes.length) {
    throw const FormatException('ID3v2 tag exceeds input length.');
  }
  return total;
}

/// Parses ADTS AAC frames from raw bytes. An optional leading ID3v2 tag and
/// trailing ID3v1 tag are reported and skipped.
AdtsInspection inspectAdtsBytes(List<int> bytes) {
  _validateAdtsBytes(bytes);
  final warnings = <String>[];
  final id3v2Bytes = _id3v2TagLength(bytes);
  final frames = <AdtsFrame>[];
  final sampleRates = <int>{};
  var id3v1Bytes = 0;
  var offset = id3v2Bytes;
  while (offset < bytes.length) {
    final remaining = bytes.length - offset;
    if (remaining == 128 &&
        bytes[offset] == 0x54 &&
        bytes[offset + 1] == 0x41 &&
        bytes[offset + 2] == 0x47) {
      id3v1Bytes = 128;
      warnings.add('Skipped trailing ID3v1 tag (128 bytes).');
      break;
    }
    if (remaining < 7) {
      warnings.add(
        'Skipped $remaining trailing byte(s) after the last ADTS frame.',
      );
      break;
    }
    final sync = _adtsBits(bytes, offset, 0, 12);
    if (sync != 0xFFF) {
      throw FormatException('Expected ADTS syncword at offset $offset.');
    }
    final idBit = _adtsBits(bytes, offset, 12, 1);
    final layer = _adtsBits(bytes, offset, 13, 2);
    if (layer != 0) {
      throw FormatException('Invalid ADTS layer at offset $offset.');
    }
    final protectionAbsent = _adtsBits(bytes, offset, 15, 1);
    final profile = _adtsBits(bytes, offset, 16, 2);
    final samplingIndex = _adtsBits(bytes, offset, 18, 4);
    if (samplingIndex >= _adtsSampleRates.length) {
      throw FormatException(
        'Invalid ADTS sampling frequency index $samplingIndex at offset '
        '$offset.',
      );
    }
    final channelConfiguration = _adtsBits(bytes, offset, 23, 3);
    final frameLength = _adtsBits(bytes, offset, 30, 13);
    final bufferFullness = _adtsBits(bytes, offset, 43, 11);
    final rawBlocksMinusOne = _adtsBits(bytes, offset, 54, 2);
    final headerLength = protectionAbsent == 1 ? 7 : 9;
    if (frameLength < headerLength) {
      throw FormatException(
        'ADTS frame length $frameLength is smaller than header length '
        '$headerLength at offset $offset.',
      );
    }
    if (offset + frameLength > bytes.length) {
      throw FormatException(
        'ADTS frame at offset $offset exceeds input length.',
      );
    }
    if (frames.length >= _adtsMaxFrames) {
      throw ArgumentError(
        'ADTS input contains more than $_adtsMaxFrames frames.',
      );
    }
    final sampleRate = _adtsSampleRates[samplingIndex];
    sampleRates.add(sampleRate);
    frames.add(
      AdtsFrame(
        offset: offset,
        frameLength: frameLength,
        headerLength: headerLength,
        mpegVersion: idBit == 0 ? 4 : 2,
        profile: profile,
        samplingFrequencyIndex: samplingIndex,
        channelConfiguration: channelConfiguration,
        sampleRate: sampleRate,
        crcProtected: protectionAbsent == 0,
        rawDataBlocks: rawBlocksMinusOne + 1,
        bufferFullness: bufferFullness,
      ),
    );
    offset += frameLength;
  }
  if (frames.isEmpty) {
    throw const FormatException('No ADTS frames found.');
  }
  if (sampleRates.length > 1) {
    warnings.add('Mixed ADTS sample rates detected.');
  }
  var totalPayloadBytes = 0;
  var totalDurationSeconds = 0.0;
  for (final frame in frames) {
    totalPayloadBytes += frame.payloadLength;
    totalDurationSeconds += frame.durationSeconds;
  }
  return AdtsInspection(
    frames: List<AdtsFrame>.unmodifiable(frames),
    warnings: List<String>.unmodifiable(warnings),
    id3v2Bytes: id3v2Bytes,
    id3v1Bytes: id3v1Bytes,
    totalPayloadBytes: totalPayloadBytes,
    totalDurationSeconds: totalDurationSeconds,
  );
}

String _cleanAdtsBase64(String input) {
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

/// Decodes Base64 ADTS AAC bytes, accepting whitespace and data URLs.
Uint8List decodeAdtsBase64(String input) {
  if (input.length > adtsMaxBase64Characters) {
    throw ArgumentError(
      'ADTS Base64 input must be at most $adtsMaxBase64Characters characters.',
    );
  }
  final cleaned = _cleanAdtsBase64(input);
  if (cleaned.isEmpty) {
    throw const FormatException('ADTS Base64 input is required.');
  }
  List<int> decoded;
  try {
    decoded = base64Decode(cleaned);
  } on FormatException {
    throw const FormatException('Input is not valid Base64.');
  }
  return Uint8List.fromList(decoded);
}

/// Decodes Base64 ADTS AAC data and inspects its frames.
AdtsInspection inspectAdtsBase64(String input) {
  return inspectAdtsBytes(decodeAdtsBase64(input));
}

class AdtsInspectorScreen extends StatefulWidget {
  const AdtsInspectorScreen({super.key});

  @override
  State<AdtsInspectorScreen> createState() => _AdtsInspectorScreenState();
}

class _AdtsInspectorScreenState extends State<AdtsInspectorScreen> {
  static const String _sampleBase64 =
      'SUQzBAAAAAAACjAxMjM0NTY3ODn/8VCAAd/8ISEhISEhIf/xUIABn/whISEhIf/xUIACH/whISEhISEhISE=';

  final _controller = TextEditingController(text: _sampleBase64);

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    AdtsInspection? inspection;
    var error = '';
    try {
      inspection = inspectAdtsBase64(_controller.text);
    } on FormatException catch (caught) {
      error = caught.message;
    } on ArgumentError catch (caught) {
      error = '${caught.message}';
    }
    var summary = '';
    var frameLines = '';
    if (inspection != null) {
      final first = inspection.firstFrame;
      summary =
          'Frames: ${inspection.frames.length} · '
          'Duration: ${inspection.totalDurationSeconds.toStringAsFixed(3)} s · '
          'Payload: ${inspection.totalPayloadBytes} bytes\n'
          'Codec: ${first.mpegLabel} AAC-${first.profileName} · '
          '${first.sampleRate} Hz · ${first.channelName} '
          '(${first.channelConfiguration} ch)\n'
          '${inspection.id3v2Bytes > 0 ? 'ID3v2 skipped: ${inspection.id3v2Bytes} bytes · ' : ''}'
          '${inspection.id3v1Bytes > 0 ? 'ID3v1 skipped: ${inspection.id3v1Bytes} bytes · ' : ''}'
          'Average frame: ${(inspection.frames.fold<int>(0, (sum, frame) => sum + frame.frameLength) / inspection.frames.length).toStringAsFixed(1)} bytes'
          '${inspection.warnings.isEmpty ? '' : '\nWarnings: ${inspection.warnings.join(' ')}'}';
      final lines = <String>[];
      final limit = inspection.frames.length > 200
          ? 200
          : inspection.frames.length;
      for (var index = 0; index < limit; index++) {
        final frame = inspection.frames[index];
        lines.add(
          '#${index + 1} @${frame.offset} · ${frame.frameLength} bytes '
          '(${frame.headerLength} header, ${frame.payloadLength} payload) · '
          '${frame.mpegLabel} AAC-${frame.profileName} · '
          '${frame.sampleRate} Hz · ${frame.channelName} · '
          '${frame.crcProtected ? 'CRC' : 'no CRC'} · '
          '${frame.rawDataBlocks} block(s) · '
          '${(frame.durationSeconds * 1000).toStringAsFixed(2)} ms',
        );
      }
      if (inspection.frames.length > limit) {
        lines.add(
          '… ${inspection.frames.length - limit} additional frame(s) omitted.',
        );
      }
      frameLines = lines.join('\n');
    }
    final report = '$summary\n$frameLines';
    return Scaffold(
      appBar: AppBar(title: const Text('ADTS AAC Frame Inspector')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text(
            'Inspect raw ADTS AAC streams from Base64: MPEG version, AAC '
            'profile, sample rate, channel configuration, frame lengths, CRC '
            'flags, raw data blocks, and duration. Leading ID3v2 tags are '
            'skipped and reported.',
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
              labelText: 'ADTS Base64',
              helperText: 'Base64 of .aac / ADTS data (max 500 KB).',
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
                            'ADTS summary',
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
                      'Frames (${inspection.frames.length})',
                      style: theme.textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 8),
                    SelectableText(
                      frameLines,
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
