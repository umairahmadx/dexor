import 'dart:convert';

import 'package:flutter/material.dart';

import '../../../core/widgets/shared_widgets.dart';

const int flacMetadataMaxInputBytes = 5000000;

class FlacStreamInfo {
  const FlacStreamInfo({
    required this.minBlockSize,
    required this.maxBlockSize,
    required this.minFrameSize,
    required this.maxFrameSize,
    required this.sampleRate,
    required this.channels,
    required this.bitsPerSample,
    required this.totalSamples,
    required this.md5,
  });

  final int minBlockSize;
  final int maxBlockSize;
  final int minFrameSize;
  final int maxFrameSize;
  final int sampleRate;
  final int channels;
  final int bitsPerSample;
  final int totalSamples;
  final String md5;

  String get channelLabel => switch (channels) {
    1 => 'mono',
    2 => 'stereo',
    _ => '$channels channels',
  };

  double? get durationSeconds =>
      totalSamples == 0 ? null : totalSamples / sampleRate;

  String get durationLabel {
    final seconds = durationSeconds;
    return seconds == null ? 'Unknown' : formatFlacDuration(seconds);
  }

  String get summaryLabel =>
      '$sampleRate Hz · $channelLabel · $bitsPerSample-bit · '
      '${totalSamples == 0 ? 'unknown sample count' : '$totalSamples sample(s)'}'
      ' · $durationLabel';
}

String formatFlacDuration(double seconds) {
  final totalMillis = (seconds * 1000).round();
  final millis = totalMillis % 1000;
  final totalSeconds = totalMillis ~/ 1000;
  final secs = totalSeconds % 60;
  final minutes = (totalSeconds ~/ 60) % 60;
  final hours = totalSeconds ~/ 3600;
  if (hours > 0) {
    return '${hours}h ${minutes}m ${secs}s ${millis}ms';
  }
  return '${minutes}m ${secs}s ${millis}ms';
}

class FlacMetadataBlockInfo {
  const FlacMetadataBlockInfo({
    required this.type,
    required this.typeLabel,
    required this.offset,
    required this.length,
    required this.isLast,
    required this.summary,
  });

  final int type;
  final String typeLabel;
  final int offset;
  final int length;
  final bool isLast;
  final String summary;

  String get line =>
      '$typeLabel · offset $offset · $length byte(s)'
      '${isLast ? ' · last' : ''}';
}

class FlacPictureInfo {
  const FlacPictureInfo({
    required this.pictureType,
    required this.mimeType,
    required this.description,
    required this.width,
    required this.height,
    required this.colorDepth,
    required this.colorsUsed,
    required this.dataLength,
  });

  final int pictureType;
  final String mimeType;
  final String description;
  final int width;
  final int height;
  final int colorDepth;
  final int colorsUsed;
  final int dataLength;

  String get typeLabel => flacPictureTypeLabel(pictureType);

  String get summaryLabel =>
      '$typeLabel · ${mimeType.isEmpty ? 'unknown MIME' : mimeType} · '
      '$width×$height · $colorDepth-bit · '
      '${colorsUsed == 0 ? 'truecolour' : '$colorsUsed colour(s)'} · '
      '$dataLength byte(s)'
      '${description.isEmpty ? '' : ' · $description'}';
}

String flacPictureTypeLabel(int type) => switch (type) {
  0 => 'Other',
  1 => '32×32 file icon',
  2 => 'Other file icon',
  3 => 'Front cover',
  4 => 'Back cover',
  5 => 'Leaflet page',
  6 => 'Media',
  7 => 'Lead artist',
  8 => 'Artist',
  9 => 'Conductor',
  10 => 'Band',
  11 => 'Composer',
  12 => 'Lyricist',
  13 => 'Recording location',
  14 => 'During recording',
  15 => 'During performance',
  16 => 'Movie/video screen capture',
  17 => 'A bright coloured fish',
  18 => 'Illustration',
  19 => 'Band logotype',
  20 => 'Publisher logotype',
  _ => 'Picture type $type',
};

class FlacCueIndex {
  const FlacCueIndex({required this.offset, required this.number});

  final int offset;
  final int number;
}

class FlacCueTrack {
  const FlacCueTrack({
    required this.offset,
    required this.number,
    required this.isrc,
    required this.isAudio,
    required this.preEmphasis,
    required this.indices,
  });

  final int offset;
  final int number;
  final String isrc;
  final bool isAudio;
  final bool preEmphasis;
  final List<FlacCueIndex> indices;

  String get summaryLabel {
    final kind = isAudio ? 'audio' : 'non-audio';
    final emphasis = preEmphasis ? ', pre-emphasis' : '';
    final isrcPart = isrc.isEmpty ? '' : ' · ISRC $isrc';
    return 'Track $number · offset $offset · $kind$emphasis · '
        '${indices.length} index(es)$isrcPart';
  }
}

class FlacCueSheet {
  const FlacCueSheet({
    required this.catalog,
    required this.leadInSamples,
    required this.isCd,
    required this.tracks,
  });

  final String catalog;
  final int leadInSamples;
  final bool isCd;
  final List<FlacCueTrack> tracks;

  String get summaryLabel =>
      '${tracks.length} track(s) · ${isCd ? 'CD-DA' : 'non-CD'} · '
      'lead-in $leadInSamples sample(s)'
      '${catalog.isEmpty ? '' : ' · catalog $catalog'}';
}

class FlacMetadataResult {
  const FlacMetadataResult({
    required this.fileSize,
    required this.audioDataOffset,
    required this.streamInfo,
    required this.blocks,
    required this.vendor,
    required this.comments,
    required this.tags,
    required this.pictures,
    required this.cueSheet,
    required this.warnings,
  });

  final int fileSize;
  final int audioDataOffset;
  final FlacStreamInfo streamInfo;
  final List<FlacMetadataBlockInfo> blocks;
  final String? vendor;
  final List<String> comments;
  final Map<String, List<String>> tags;
  final List<FlacPictureInfo> pictures;
  final FlacCueSheet? cueSheet;
  final List<String> warnings;
}

String flacBlockTypeLabel(int type) => switch (type) {
  0 => 'STREAMINFO',
  1 => 'PADDING',
  2 => 'APPLICATION',
  3 => 'SEEKTABLE',
  4 => 'VORBIS_COMMENT',
  5 => 'CUESHEET',
  6 => 'PICTURE',
  127 => 'INVALID',
  _ => 'RESERVED',
};

int _readFlacU16BE(List<int> bytes, int offset) =>
    (bytes[offset] << 8) | bytes[offset + 1];

int _readFlacU24BE(List<int> bytes, int offset) =>
    (bytes[offset] << 16) | (bytes[offset + 1] << 8) | bytes[offset + 2];

int _readFlacU32BE(List<int> bytes, int offset) =>
    (bytes[offset] << 24) |
    (bytes[offset + 1] << 16) |
    (bytes[offset + 2] << 8) |
    bytes[offset + 3];

int _readFlacU64BE(List<int> bytes, int offset) {
  var value = 0;
  for (var i = 0; i < 8; i++) {
    value = (value << 8) | bytes[offset + i];
  }
  return value;
}

int _readFlacLe32(List<int> bytes, int offset) =>
    bytes[offset] |
    (bytes[offset + 1] << 8) |
    (bytes[offset + 2] << 16) |
    (bytes[offset + 3] << 24);

String _flacHex(List<int> bytes) =>
    bytes.map((byte) => byte.toRadixString(16).padLeft(2, '0')).join();

void _validateFlacBytes(List<int> bytes) {
  if (bytes.length > flacMetadataMaxInputBytes) {
    throw ArgumentError(
      'FLAC input must be at most $flacMetadataMaxInputBytes bytes.',
    );
  }
  for (final byte in bytes) {
    if (byte < 0 || byte > 255) {
      throw ArgumentError('FLAC input bytes must be between 0 and 255.');
    }
  }
}

FlacStreamInfo _parseStreamInfo(List<int> data) {
  final minBlockSize = _readFlacU16BE(data, 0);
  final maxBlockSize = _readFlacU16BE(data, 2);
  final minFrameSize = _readFlacU24BE(data, 4);
  final maxFrameSize = _readFlacU24BE(data, 7);
  final sampleRate =
      (data[10] << 12) | (data[11] << 4) | ((data[12] >>> 4) & 0x0F);
  final channels = ((data[12] >>> 1) & 0x07) + 1;
  final bitsPerSample = (((data[12] & 0x01) << 4) | (data[13] >>> 4)) + 1;
  final totalSamples =
      ((data[13] & 0x0F) << 32) |
      (data[14] << 24) |
      (data[15] << 16) |
      (data[16] << 8) |
      data[17];
  final md5 = _flacHex(data.sublist(18, 34));
  if (sampleRate == 0) {
    throw const FormatException('FLAC sample rate must be greater than zero.');
  }
  if (minBlockSize == 0 || maxBlockSize == 0 || maxBlockSize < minBlockSize) {
    throw const FormatException('FLAC STREAMINFO block sizes are invalid.');
  }
  if (bitsPerSample < 4 || bitsPerSample > 32) {
    throw const FormatException(
      'FLAC bits per sample must be between 4 and 32.',
    );
  }
  if (channels < 1 || channels > 8) {
    throw const FormatException('FLAC channel count is out of range.');
  }
  return FlacStreamInfo(
    minBlockSize: minBlockSize,
    maxBlockSize: maxBlockSize,
    minFrameSize: minFrameSize,
    maxFrameSize: maxFrameSize,
    sampleRate: sampleRate,
    channels: channels,
    bitsPerSample: bitsPerSample,
    totalSamples: totalSamples,
    md5: md5,
  );
}

({String vendor, List<String> comments, Map<String, List<String>> tags})
_parseVorbisComment(List<int> data) {
  var position = 0;
  int readLength(String label) {
    if (position + 4 > data.length) {
      throw FormatException('FLAC Vorbis comment $label is truncated.');
    }
    final value = _readFlacLe32(data, position);
    position += 4;
    if (value < 0 || value > 100000) {
      throw FormatException('FLAC Vorbis comment $label is too large.');
    }
    return value;
  }

  final vendorLength = readLength('vendor length');
  if (position + vendorLength > data.length) {
    throw const FormatException('FLAC Vorbis comment vendor is truncated.');
  }
  final vendor = utf8.decode(
    data.sublist(position, position + vendorLength),
    allowMalformed: true,
  );
  position += vendorLength;
  final count = readLength('count');
  final comments = <String>[];
  final tags = <String, List<String>>{};
  for (var i = 0; i < count; i++) {
    final length = readLength('entry length');
    if (position + length > data.length) {
      throw const FormatException('FLAC Vorbis comment entry is truncated.');
    }
    final comment = utf8.decode(
      data.sublist(position, position + length),
      allowMalformed: true,
    );
    position += length;
    final equals = comment.indexOf('=');
    if (equals <= 0) {
      throw const FormatException(
        'FLAC Vorbis comment must contain KEY=VALUE.',
      );
    }
    final key = comment.substring(0, equals).toUpperCase();
    final value = comment.substring(equals + 1);
    comments.add(comment);
    tags.putIfAbsent(key, () => <String>[]).add(value);
  }
  if (position != data.length) {
    throw const FormatException(
      'FLAC Vorbis comment block has trailing bytes.',
    );
  }
  return (vendor: vendor, comments: comments, tags: tags);
}

FlacPictureInfo _parsePicture(List<int> data) {
  var position = 0;
  int readU32(String label) {
    if (position + 4 > data.length) {
      throw FormatException('FLAC PICTURE $label is truncated.');
    }
    final value = _readFlacU32BE(data, position);
    position += 4;
    return value;
  }

  List<int> readBytes(int length, String label) {
    if (length < 0 || position + length > data.length) {
      throw FormatException('FLAC PICTURE $label is truncated.');
    }
    final value = data.sublist(position, position + length);
    position += length;
    return value;
  }

  final pictureType = readU32('type');
  final mimeLength = readU32('MIME length');
  if (mimeLength > 1000) {
    throw const FormatException('FLAC PICTURE MIME type is too large.');
  }
  final mimeType = latin1.decode(readBytes(mimeLength, 'MIME type'));
  final descriptionLength = readU32('description length');
  if (descriptionLength > 100000) {
    throw const FormatException('FLAC PICTURE description is too large.');
  }
  final description = utf8.decode(
    readBytes(descriptionLength, 'description'),
    allowMalformed: true,
  );
  final width = readU32('width');
  final height = readU32('height');
  final colorDepth = readU32('colour depth');
  final colorsUsed = readU32('colour count');
  final dataLength = readU32('data length');
  if (position + dataLength != data.length) {
    throw const FormatException(
      'FLAC PICTURE data length does not match block size.',
    );
  }
  return FlacPictureInfo(
    pictureType: pictureType,
    mimeType: mimeType,
    description: description,
    width: width,
    height: height,
    colorDepth: colorDepth,
    colorsUsed: colorsUsed,
    dataLength: dataLength,
  );
}

FlacCueSheet _parseCueSheet(List<int> data) {
  if (data.length < 396) {
    throw const FormatException('FLAC CUESHEET block is truncated.');
  }
  final catalogRaw = latin1.decode(data.sublist(0, 128));
  final catalog = catalogRaw.split('\u0000').first.trim();
  final leadInSamples = _readFlacU64BE(data, 128);
  final isCd = (data[136] & 0x80) != 0;
  final trackCount = data[395];
  if (trackCount == 0) {
    throw const FormatException('FLAC CUESHEET must contain at least 1 track.');
  }
  var position = 396;
  final tracks = <FlacCueTrack>[];
  for (var trackIndex = 0; trackIndex < trackCount; trackIndex++) {
    if (position + 36 > data.length) {
      throw const FormatException('FLAC CUESHEET track is truncated.');
    }
    final offset = _readFlacU64BE(data, position);
    final number = data[position + 8];
    final isrc = latin1
        .decode(data.sublist(position + 9, position + 21))
        .replaceAll('\u0000', '')
        .trim();
    final flags = data[position + 21];
    final isAudio = (flags & 0x80) == 0;
    final preEmphasis = (flags & 0x40) != 0;
    final indexCount = data[position + 35];
    position += 36;
    final indices = <FlacCueIndex>[];
    for (var index = 0; index < indexCount; index++) {
      if (position + 12 > data.length) {
        throw const FormatException('FLAC CUESHEET index is truncated.');
      }
      indices.add(
        FlacCueIndex(
          offset: _readFlacU64BE(data, position),
          number: data[position + 8],
        ),
      );
      position += 12;
    }
    tracks.add(
      FlacCueTrack(
        offset: offset,
        number: number,
        isrc: isrc,
        isAudio: isAudio,
        preEmphasis: preEmphasis,
        indices: indices,
      ),
    );
  }
  if (position != data.length) {
    throw const FormatException(
      'FLAC CUESHEET block has unexpected trailing bytes.',
    );
  }
  return FlacCueSheet(
    catalog: catalog,
    leadInSamples: leadInSamples,
    isCd: isCd,
    tracks: tracks,
  );
}

FlacMetadataResult inspectFlac(List<int> bytes) {
  _validateFlacBytes(bytes);
  if (bytes.length < 8 ||
      bytes[0] != 0x66 ||
      bytes[1] != 0x4C ||
      bytes[2] != 0x61 ||
      bytes[3] != 0x43) {
    throw const FormatException('Input is not a FLAC file (missing fLaC).');
  }
  final blocks = <FlacMetadataBlockInfo>[];
  final comments = <String>[];
  final tags = <String, List<String>>{};
  final pictures = <FlacPictureInfo>[];
  final warnings = <String>[];
  FlacStreamInfo? streamInfo;
  FlacCueSheet? cueSheet;
  String? vendor;
  var position = 4;
  var isLast = false;
  var blockIndex = 0;
  while (!isLast) {
    if (position + 4 > bytes.length) {
      throw const FormatException('FLAC metadata block header is truncated.');
    }
    final headerOffset = position;
    final header = bytes[position];
    isLast = (header & 0x80) != 0;
    final type = header & 0x7F;
    final length = _readFlacU24BE(bytes, position + 1);
    position += 4;
    if (position + length > bytes.length) {
      throw const FormatException(
        'FLAC metadata block extends past the end of file.',
      );
    }
    final data = bytes.sublist(position, position + length);
    if (type == 127) {
      throw const FormatException('FLAC metadata block type 127 is invalid.');
    }
    if (blockIndex == 0 && type != 0) {
      throw const FormatException('FLAC stream must start with STREAMINFO.');
    }
    final typeLabel = flacBlockTypeLabel(type);
    String summary;
    switch (type) {
      case 0:
        if (streamInfo != null) {
          throw const FormatException(
            'FLAC contains multiple STREAMINFO blocks.',
          );
        }
        if (length != 34) {
          throw const FormatException('FLAC STREAMINFO must be 34 bytes.');
        }
        final parsed = _parseStreamInfo(data);
        streamInfo = parsed;
        summary = parsed.summaryLabel;
      case 1:
        summary = 'Padding ($length zero byte(s) expected)';
      case 2:
        if (length < 4) {
          throw const FormatException('FLAC APPLICATION block is too short.');
        }
        final appId = latin1.decode(data.sublist(0, 4));
        summary = 'Application $appId · ${length - 4} byte(s)';
      case 3:
        if (length % 18 != 0) {
          throw const FormatException(
            'FLAC SEEKTABLE length must be a multiple of 18.',
          );
        }
        summary = '${length ~/ 18} seek point(s)';
      case 4:
        final parsed = _parseVorbisComment(data);
        vendor ??= parsed.vendor;
        comments.addAll(parsed.comments);
        for (final entry in parsed.tags.entries) {
          tags.putIfAbsent(entry.key, () => <String>[]).addAll(entry.value);
        }
        summary =
            '${parsed.comments.length} comment(s) · vendor: ${parsed.vendor}';
      case 5:
        final parsed = _parseCueSheet(data);
        cueSheet = parsed;
        summary = parsed.summaryLabel;
      case 6:
        final parsed = _parsePicture(data);
        pictures.add(parsed);
        summary = parsed.summaryLabel;
      default:
        warnings.add('Reserved FLAC metadata block type $type present.');
        summary = 'Reserved metadata ($length byte(s))';
    }
    blocks.add(
      FlacMetadataBlockInfo(
        type: type,
        typeLabel: typeLabel,
        offset: headerOffset,
        length: length,
        isLast: isLast,
        summary: summary,
      ),
    );
    position += length;
    blockIndex++;
  }
  if (streamInfo == null) {
    throw const FormatException('FLAC is missing a STREAMINFO block.');
  }
  if (position == bytes.length) {
    warnings.add('No audio frames follow the metadata blocks.');
  } else if (bytes.length - position < 2 ||
      bytes[position] != 0xFF ||
      (bytes[position + 1] & 0xFE) != 0xF8) {
    warnings.add('Audio data does not start with a FLAC frame sync code.');
  }
  return FlacMetadataResult(
    fileSize: bytes.length,
    audioDataOffset: position,
    streamInfo: streamInfo,
    blocks: blocks,
    vendor: vendor,
    comments: comments,
    tags: tags,
    pictures: pictures,
    cueSheet: cueSheet,
    warnings: warnings,
  );
}

FlacMetadataResult inspectFlacBase64(String input) {
  if (input.length > flacMetadataMaxInputBytes * 2) {
    throw ArgumentError(
      'Base64 FLAC input is too long '
      '(maximum $flacMetadataMaxInputBytes bytes).',
    );
  }
  var cleaned = input.trim();
  if (cleaned.toLowerCase().startsWith('data:')) {
    final comma = cleaned.indexOf(',');
    if (comma > 0 &&
        cleaned.substring(0, comma).toLowerCase().contains(';base64')) {
      cleaned = cleaned.substring(comma + 1);
    }
  }
  cleaned = cleaned.replaceAll(RegExp(r'\s+'), '');
  if (cleaned.isEmpty) {
    throw const FormatException('FLAC Base64 input is required.');
  }
  List<int> bytes;
  try {
    bytes = base64Decode(cleaned);
  } on FormatException {
    throw const FormatException('Input is not valid Base64.');
  }
  return inspectFlac(bytes);
}

const String _sampleFlacBase64 =
    'ZkxhQwAAACIQABAAAAAAAAAACsRC8AAArEQAAQIDBAUGBwgJCgsMDQ4PBAAAVxQAAABEZXhvciBGTEFD'
    'IEluc3BlY3RvcgMAAAAQAAAAVElUTEU9RGV4b3IgRGVtbwwAAABBUlRJU1Q9RGV4b3ITAAAAQUxCVU09'
    'T2ZmbGluZSBUb29scwYAADYAAAADAAAACWltYWdlL3BuZwAAAAVDb3ZlcgAAAAIAAAACAAAACAAAAAQA'
    'AAAIiVBORw0KGgqBAAAQAAAAAAAAAAAAAAAAAAAAAP/4aRg=';

class FlacMetadataScreen extends StatefulWidget {
  const FlacMetadataScreen({super.key});

  @override
  State<FlacMetadataScreen> createState() => _FlacMetadataScreenState();
}

class _FlacMetadataScreenState extends State<FlacMetadataScreen> {
  final _controller = TextEditingController(text: _sampleFlacBase64);

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    FlacMetadataResult? result;
    var error = '';
    try {
      result = inspectFlacBase64(_controller.text);
    } on FormatException catch (caught) {
      error = caught.message;
    } on ArgumentError catch (caught) {
      error = '${caught.message}';
    }
    final report = result == null
        ? ''
        : [
            'FLAC metadata',
            result.streamInfo.summaryLabel,
            'MD5: ${result.streamInfo.md5}',
            'Blocks: ${result.blocks.length} · metadata ends at byte '
                '${result.audioDataOffset} · file ${result.fileSize} byte(s)',
            if (result.vendor != null) 'Vendor: ${result.vendor}',
            for (final comment in result.comments) comment,
            for (final picture in result.pictures) picture.summaryLabel,
            for (final block in result.blocks)
              '${block.line}: ${block.summary}',
            for (final warning in result.warnings) 'Warning: $warning',
          ].join('\n');
    return Scaffold(
      appBar: AppBar(title: const Text('FLAC Metadata Inspector')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text(
            'Inspect FLAC streams, metadata blocks, STREAMINFO, Vorbis '
            'comments, embedded pictures, and cue sheets offline.',
            style: theme.textTheme.bodyMedium,
          ),
          const SizedBox(height: 16),
          TextField(
            controller: _controller,
            minLines: 4,
            maxLines: 10,
            onChanged: (_) => setState(() {}),
            style: const TextStyle(fontFamily: 'monospace'),
            decoration: const InputDecoration(
              labelText: 'FLAC Base64',
              helperText: 'Paste a FLAC file encoded as Base64.',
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
          if (result != null) ...[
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
                            'FLAC summary',
                            style: theme.textTheme.titleSmall?.copyWith(
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                        CopyButton(text: report),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Text(
                      result.streamInfo.summaryLabel,
                      style: theme.textTheme.bodyMedium,
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Blocks: ${result.blocks.length} · metadata ends at byte '
                      '${result.audioDataOffset} · file '
                      '${result.fileSize} byte(s)',
                      style: theme.textTheme.bodySmall,
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'MD5: ${result.streamInfo.md5}',
                      style: const TextStyle(fontFamily: 'monospace'),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Block sizes: ${result.streamInfo.minBlockSize}–'
                      '${result.streamInfo.maxBlockSize} samples · frames: '
                      '${result.streamInfo.minFrameSize}–'
                      '${result.streamInfo.maxFrameSize} bytes',
                      style: theme.textTheme.bodySmall,
                    ),
                    for (final warning in result.warnings) ...[
                      const SizedBox(height: 4),
                      Text(
                        warning,
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: theme.colorScheme.error,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ),
            if (result.comments.isNotEmpty) ...[
              const SizedBox(height: 12),
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(12),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Text(
                        'Vorbis comments',
                        style: theme.textTheme.titleSmall?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      if (result.vendor != null) ...[
                        const SizedBox(height: 6),
                        Text(
                          'Vendor: ${result.vendor}',
                          style: theme.textTheme.bodySmall,
                        ),
                      ],
                      const SizedBox(height: 6),
                      for (final comment in result.comments)
                        SelectableText(
                          comment,
                          style: const TextStyle(fontFamily: 'monospace'),
                        ),
                    ],
                  ),
                ),
              ),
            ],
            if (result.cueSheet != null) ...[
              const SizedBox(height: 12),
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(12),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Text(
                        'Cue sheet',
                        style: theme.textTheme.titleSmall?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        result.cueSheet!.summaryLabel,
                        style: theme.textTheme.bodySmall,
                      ),
                      for (final track in result.cueSheet!.tracks) ...[
                        const SizedBox(height: 6),
                        Text(track.summaryLabel),
                        for (final index in track.indices)
                          Text(
                            '  Index ${index.number} @ ${index.offset}',
                            style: theme.textTheme.bodySmall,
                          ),
                      ],
                    ],
                  ),
                ),
              ),
            ],
            if (result.pictures.isNotEmpty) ...[
              const SizedBox(height: 12),
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(12),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Text(
                        'Pictures (${result.pictures.length})',
                        style: theme.textTheme.titleSmall?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 6),
                      for (final picture in result.pictures)
                        Text(
                          picture.summaryLabel,
                          style: theme.textTheme.bodySmall,
                        ),
                    ],
                  ),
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
                    Text(
                      'Metadata blocks (${result.blocks.length})',
                      style: theme.textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 8),
                    for (var i = 0; i < result.blocks.length; i++) ...[
                      if (i > 0) const Divider(height: 16),
                      Text(
                        result.blocks[i].line,
                        style: const TextStyle(fontFamily: 'monospace'),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        result.blocks[i].summary,
                        style: theme.textTheme.bodySmall,
                      ),
                    ],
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
