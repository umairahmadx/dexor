import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter/material.dart';

import '../../../core/widgets/shared_widgets.dart';

const int mp4MaxInputBytes = 500000;
const int mp4MaxBase64Characters = 1000000;
const int _mp4MaxDepth = 32;
const int _mp4MaxAtoms = 20000;

const Set<String> _mp4ContainerTypes = {
  'moov',
  'trak',
  'mdia',
  'minf',
  'stbl',
  'edts',
  'dinf',
  'mvex',
  'moof',
  'traf',
  'mfra',
  'udta',
  'wave',
  'sinf',
  'schi',
  'tref',
  'iprp',
  'ipco',
  'meta',
};

class Mp4Atom {
  const Mp4Atom({
    required this.type,
    required this.offset,
    required this.size,
    required this.headerSize,
    required this.payloadOffset,
    required this.payloadSize,
    required this.children,
    this.uuid,
  });

  final String type;
  final int offset;
  final int size;
  final int headerSize;
  final int payloadOffset;
  final int payloadSize;
  final String? uuid;
  final List<Mp4Atom> children;
}

class Mp4TrackInfo {
  const Mp4TrackInfo({
    required this.trackId,
    required this.handlerType,
    required this.handlerName,
    required this.codec,
    required this.language,
    required this.width,
    required this.height,
    required this.durationSeconds,
    required this.sampleCount,
  });

  final int trackId;
  final String handlerType;
  final String handlerName;
  final String codec;
  final String language;
  final int? width;
  final int? height;
  final double? durationSeconds;
  final int sampleCount;
}

class Mp4Inspection {
  const Mp4Inspection({
    required this.atoms,
    required this.warnings,
    required this.majorBrand,
    required this.minorVersion,
    required this.compatibleBrands,
    required this.timescale,
    required this.durationSeconds,
    required this.tracks,
    required this.mdatPayloadBytes,
  });

  final List<Mp4Atom> atoms;
  final List<String> warnings;
  final String? majorBrand;
  final int? minorVersion;
  final List<String> compatibleBrands;
  final int? timescale;
  final double? durationSeconds;
  final List<Mp4TrackInfo> tracks;
  final int mdatPayloadBytes;
}

class Mp4ParseResult {
  const Mp4ParseResult({required this.atoms, required this.warnings});

  final List<Mp4Atom> atoms;
  final List<String> warnings;
}

int _u16(List<int> data, int offset) =>
    ((data[offset] & 0xFF) << 8) | (data[offset + 1] & 0xFF);

int _u32(List<int> data, int offset) =>
    ((data[offset] & 0xFF) << 24) |
    ((data[offset + 1] & 0xFF) << 16) |
    ((data[offset + 2] & 0xFF) << 8) |
    (data[offset + 3] & 0xFF);

int _u64(List<int> data, int offset) {
  final high = _u32(data, offset);
  final low = _u32(data, offset + 4);
  return (high * 0x100000000) + low;
}

String _fourCc(List<int> data, int offset) {
  return String.fromCharCodes(data.sublist(offset, offset + 4));
}

String _hexBytes(List<int> bytes) =>
    bytes.map((byte) => (byte & 0xFF).toRadixString(16).padLeft(2, '0')).join();

void _validateMp4Bytes(List<int> bytes) {
  if (bytes.isEmpty) {
    throw const FormatException('MP4 input is empty.');
  }
  if (bytes.length < 8) {
    throw const FormatException(
      'MP4 input is too short to contain an atom header.',
    );
  }
  if (bytes.length > mp4MaxInputBytes) {
    throw ArgumentError('MP4 input must be at most $mp4MaxInputBytes bytes.');
  }
  for (final byte in bytes) {
    if (byte < 0 || byte > 255) {
      throw ArgumentError('MP4 bytes must be between 0 and 255.');
    }
  }
}

class _Mp4Counter {
  int value = 0;
}

List<Mp4Atom> _parseMp4Range(
  List<int> data,
  int start,
  int end,
  int depth,
  List<String> warnings,
  _Mp4Counter counter,
) {
  if (depth > _mp4MaxDepth) {
    throw const FormatException('MP4 atom nesting is too deep.');
  }
  final atoms = <Mp4Atom>[];
  var position = start;
  while (position < end) {
    if (end - position < 8) {
      warnings.add(
        'Skipped ${end - position} trailing byte(s) at offset $position.',
      );
      break;
    }
    counter.value++;
    if (counter.value > _mp4MaxAtoms) {
      throw ArgumentError('MP4 contains more than $_mp4MaxAtoms atoms.');
    }
    final rawSize = _u32(data, position);
    var headerSize = 8;
    int declaredSize;
    if (rawSize == 1) {
      if (position + 16 > end) {
        throw FormatException(
          'Truncated 64-bit atom size header at offset $position.',
        );
      }
      headerSize += 8;
      declaredSize = _u64(data, position + 8);
    } else if (rawSize == 0) {
      declaredSize = end - position;
    } else {
      declaredSize = rawSize;
    }
    final typeBytes = data.sublist(position + 4, position + 8);
    for (final byte in typeBytes) {
      if ((byte & 0xFF) < 0x20) {
        throw FormatException(
          'Invalid atom type ${_hexBytes(typeBytes)} at offset $position.',
        );
      }
    }
    final type = String.fromCharCodes(typeBytes);
    String? uuid;
    if (type == 'uuid') {
      headerSize += 16;
      if (position + headerSize > end) {
        throw FormatException(
          'Truncated uuid atom header at offset $position.',
        );
      }
      uuid = _hexBytes(
        data.sublist(position + headerSize - 16, position + headerSize),
      );
    }
    if (declaredSize < headerSize) {
      throw FormatException(
        'Atom "$type" at offset $position has invalid size $declaredSize.',
      );
    }
    if (position + declaredSize > end) {
      throw FormatException(
        'Atom "$type" at offset $position extends past its parent bounds.',
      );
    }
    final payloadOffset = position + headerSize;
    final payloadSize = declaredSize - headerSize;
    var children = const <Mp4Atom>[];
    if (_mp4ContainerTypes.contains(type)) {
      var childStart = payloadOffset;
      if (type == 'meta') {
        if (payloadSize >= 4) {
          childStart += 4;
        } else {
          warnings.add(
            'meta atom at offset $position is too short for a FullBox header.',
          );
        }
      }
      children = _parseMp4Range(
        data,
        childStart,
        position + declaredSize,
        depth + 1,
        warnings,
        counter,
      );
    }
    atoms.add(
      Mp4Atom(
        type: type,
        offset: position,
        size: declaredSize,
        headerSize: headerSize,
        payloadOffset: payloadOffset,
        payloadSize: payloadSize,
        children: children,
        uuid: uuid,
      ),
    );
    position += declaredSize;
  }
  return atoms;
}

/// Parses the ISO BMFF / MP4 box tree from raw bytes.
Mp4ParseResult parseMp4Atoms(List<int> bytes) {
  _validateMp4Bytes(bytes);
  final warnings = <String>[];
  final atoms = _parseMp4Range(
    bytes,
    0,
    bytes.length,
    0,
    warnings,
    _Mp4Counter(),
  );
  return Mp4ParseResult(atoms: atoms, warnings: warnings);
}

Mp4Atom? _directChild(Mp4Atom? atom, String type) {
  if (atom == null) return null;
  for (final child in atom.children) {
    if (child.type == type) return child;
  }
  return null;
}

Mp4Inspection inspectMp4Bytes(List<int> bytes) {
  final parsed = parseMp4Atoms(bytes);
  final warnings = List<String>.from(parsed.warnings);
  final topAtoms = parsed.atoms;

  Mp4Atom? ftyp;
  Mp4Atom? moov;
  var mdatPayloadBytes = 0;
  for (final atom in topAtoms) {
    if (atom.type == 'ftyp' && ftyp == null) ftyp = atom;
    if (atom.type == 'moov' && moov == null) moov = atom;
    if (atom.type == 'mdat') mdatPayloadBytes += atom.payloadSize;
  }

  String? majorBrand;
  int? minorVersion;
  var compatibleBrands = <String>[];
  if (ftyp == null) {
    warnings.add('No ftyp atom found.');
  } else {
    if (ftyp.payloadSize < 8) {
      throw const FormatException(
        'ftyp atom is too short to contain a major brand.',
      );
    }
    majorBrand = _fourCc(bytes, ftyp.payloadOffset).replaceAll('\u0000', '');
    minorVersion = _u32(bytes, ftyp.payloadOffset + 4);
    final remaining = ftyp.payloadSize - 8;
    if (remaining % 4 != 0) {
      warnings.add('ftyp compatible brand list has trailing bytes.');
    }
    final brandCount = remaining ~/ 4;
    for (var index = 0; index < brandCount; index++) {
      final brand = _fourCc(
        bytes,
        ftyp.payloadOffset + 8 + index * 4,
      ).replaceAll('\u0000', '');
      if (brand.isNotEmpty) compatibleBrands.add(brand);
    }
  }

  int? timescale;
  double? durationSeconds;
  final tracks = <Mp4TrackInfo>[];
  if (moov == null) {
    warnings.add('No moov atom found; metadata summary is unavailable.');
  } else {
    final mvhd = _directChild(moov, 'mvhd');
    if (mvhd != null) {
      final parsedMovie = _parseMvhd(bytes, mvhd);
      timescale = parsedMovie.timescale;
      durationSeconds = parsedMovie.seconds;
    }
    for (final child in moov.children) {
      if (child.type != 'trak') continue;
      tracks.add(_parseTrak(bytes, child, warnings));
    }
  }

  final inspection = Mp4Inspection(
    atoms: topAtoms,
    warnings: warnings,
    majorBrand: majorBrand,
    minorVersion: minorVersion,
    compatibleBrands: compatibleBrands,
    timescale: timescale,
    durationSeconds: durationSeconds,
    tracks: tracks,
    mdatPayloadBytes: mdatPayloadBytes,
  );
  return inspection;
}

({int? timescale, double? seconds}) _parseMvhd(List<int> bytes, Mp4Atom mvhd) {
  final start = mvhd.payloadOffset;
  if (mvhd.payloadSize < 20) {
    throw const FormatException('mvhd atom is too short.');
  }
  final version = bytes[start] & 0xFF;
  int timeScale;
  int duration;
  if (version == 1) {
    if (mvhd.payloadSize < 32) {
      throw const FormatException('mvhd version 1 atom is too short.');
    }
    timeScale = _u32(bytes, start + 20);
    duration = _u64(bytes, start + 24);
    if (duration == 0xFFFFFFFFFFFFFFFF) duration = -1;
  } else if (version == 0) {
    timeScale = _u32(bytes, start + 12);
    duration = _u32(bytes, start + 16);
    if (duration == 0xFFFFFFFF) duration = -1;
  } else {
    throw FormatException('Unsupported mvhd version $version.');
  }
  double? seconds;
  if (duration >= 0 && timeScale > 0) {
    seconds = duration / timeScale;
  }
  return (timescale: timeScale, seconds: seconds);
}

({int? timescale, double? seconds, String language}) _parseMdhd(
  List<int> bytes,
  Mp4Atom mdhd,
) {
  final start = mdhd.payloadOffset;
  if (mdhd.payloadSize < 22) {
    return (timescale: null, seconds: null, language: '');
  }
  final version = bytes[start] & 0xFF;
  int timeScale;
  int duration;
  int languageOffset;
  if (version == 1) {
    if (mdhd.payloadSize < 34) {
      return (timescale: null, seconds: null, language: '');
    }
    timeScale = _u32(bytes, start + 20);
    duration = _u64(bytes, start + 24);
    if (duration == 0xFFFFFFFFFFFFFFFF) duration = -1;
    languageOffset = start + 32;
  } else if (version == 0) {
    timeScale = _u32(bytes, start + 12);
    duration = _u32(bytes, start + 16);
    if (duration == 0xFFFFFFFF) duration = -1;
    languageOffset = start + 20;
  } else {
    return (timescale: null, seconds: null, language: '');
  }
  final languageCode = _u16(bytes, languageOffset);
  final letters = <int>[
    ((languageCode >> 10) & 0x1F) + 0x60,
    ((languageCode >> 5) & 0x1F) + 0x60,
    (languageCode & 0x1F) + 0x60,
  ];
  final language = letters.every((code) => code >= 0x61 && code <= 0x7A)
      ? String.fromCharCodes(letters)
      : '';
  double? seconds;
  if (duration >= 0 && timeScale > 0) {
    seconds = duration / timeScale;
  }
  return (timescale: timeScale, seconds: seconds, language: language);
}

String _parseHdlrType(List<int> bytes, Mp4Atom hdlr) {
  if (hdlr.payloadSize < 12) return '';
  return _fourCc(bytes, hdlr.payloadOffset + 8).replaceAll('\u0000', '').trim();
}

String _parseHdlrName(List<int> bytes, Mp4Atom hdlr) {
  if (hdlr.payloadSize <= 24) return '';
  final start = hdlr.payloadOffset + 24;
  final end = hdlr.payloadOffset + hdlr.payloadSize;
  var stop = start;
  while (stop < end && (bytes[stop] & 0xFF) != 0) {
    stop++;
  }
  return utf8.decode(bytes.sublist(start, stop), allowMalformed: true).trim();
}

({int? trackId, int? width, int? height}) _parseTkhd(
  List<int> bytes,
  Mp4Atom tkhd,
) {
  final start = tkhd.payloadOffset;
  if (tkhd.payloadSize < 84) {
    return (trackId: null, width: null, height: null);
  }
  final version = bytes[start] & 0xFF;
  int? trackId;
  if (version == 0 && tkhd.payloadSize >= 24) {
    trackId = _u32(bytes, start + 12);
  } else if (version == 1 && tkhd.payloadSize >= 32) {
    trackId = _u32(bytes, start + 20);
  }
  int? width;
  int? height;
  if (tkhd.payloadSize >= 8) {
    final end = tkhd.payloadOffset + tkhd.payloadSize;
    final widthFixed = _u32(bytes, end - 8);
    final heightFixed = _u32(bytes, end - 4);
    final parsedWidth = widthFixed ~/ 65536;
    final parsedHeight = heightFixed ~/ 65536;
    if (widthFixed > 0) width = parsedWidth;
    if (heightFixed > 0) height = parsedHeight;
  }
  return (trackId: trackId, width: width, height: height);
}

String _parseStsdCodec(List<int> bytes, Mp4Atom stsd) {
  if (stsd.payloadSize < 16) return '';
  final entryCount = _u32(bytes, stsd.payloadOffset + 4);
  if (entryCount == 0) return '';
  return _fourCc(bytes, stsd.payloadOffset + 12).replaceAll('\u0000', '');
}

int _parseStszCount(List<int> bytes, Mp4Atom stsz) {
  if (stsz.payloadSize < 12) return 0;
  return _u32(bytes, stsz.payloadOffset + 8);
}

Mp4TrackInfo _parseTrak(List<int> bytes, Mp4Atom trak, List<String> warnings) {
  final tkhd = _directChild(trak, 'tkhd');
  final tkhdInfo = tkhd == null
      ? (trackId: null, width: null, height: null)
      : _parseTkhd(bytes, tkhd);
  final mdia = _directChild(trak, 'mdia');
  final mdhd = _directChild(mdia, 'mdhd');
  final mdhdInfo = mdhd == null
      ? (timescale: null, seconds: null, language: '')
      : _parseMdhd(bytes, mdhd);
  final hdlr = _directChild(mdia, 'hdlr');
  final handlerType = hdlr == null ? '' : _parseHdlrType(bytes, hdlr);
  final handlerName = hdlr == null ? '' : _parseHdlrName(bytes, hdlr);
  final minf = _directChild(mdia, 'minf');
  final stbl = _directChild(minf, 'stbl');
  final stsd = _directChild(stbl, 'stsd');
  final stsz = _directChild(stbl, 'stsz');
  final codec = stsd == null ? '' : _parseStsdCodec(bytes, stsd);
  if (stsd != null &&
      stsd.payloadSize >= 8 &&
      stsd.payloadSize < 16 &&
      _u32(bytes, stsd.payloadOffset + 4) > 0) {
    warnings.add('Track stsd atom is truncated.');
  }
  return Mp4TrackInfo(
    trackId: tkhdInfo.trackId ?? 0,
    handlerType: handlerType,
    handlerName: handlerName,
    codec: codec,
    language: mdhdInfo.language,
    width: tkhdInfo.width,
    height: tkhdInfo.height,
    durationSeconds: mdhdInfo.seconds,
    sampleCount: stsz == null ? 0 : _parseStszCount(bytes, stsz),
  );
}

String formatMp4Tree(List<Mp4Atom> atoms) {
  final buffer = StringBuffer();
  void write(List<Mp4Atom> list, int depth) {
    final indent = List<String>.filled(depth, '  ').join();
    for (final atom in list) {
      final uuidPart = atom.uuid == null ? '' : ' uuid=${atom.uuid}';
      buffer.writeln(
        '$indent${atom.type} @${atom.offset} (${atom.size} bytes)$uuidPart',
      );
      write(atom.children, depth + 1);
    }
  }

  write(atoms, 0);
  return buffer.toString().trimRight();
}

String _cleanMp4Base64(String input) {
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

/// Decodes Base64 MP4 bytes, accepting whitespace and data URLs.
Uint8List decodeMp4Base64(String input) {
  if (input.length > mp4MaxBase64Characters) {
    throw ArgumentError(
      'MP4 Base64 input must be at most $mp4MaxBase64Characters characters.',
    );
  }
  final cleaned = _cleanMp4Base64(input);
  if (cleaned.isEmpty) {
    throw const FormatException('MP4 Base64 input is required.');
  }
  List<int> decoded;
  try {
    decoded = base64Decode(cleaned);
  } on FormatException {
    throw const FormatException('Input is not valid Base64.');
  }
  return Uint8List.fromList(decoded);
}

/// Decodes Base64 MP4 data and inspects its atoms and tracks.
Mp4Inspection inspectMp4Base64(String input) {
  return inspectMp4Bytes(decodeMp4Base64(input));
}

String _formatMp4Duration(double? seconds) {
  if (seconds == null) return 'unknown';
  return '${seconds.toStringAsFixed(3)} s';
}

class Mp4InspectorScreen extends StatefulWidget {
  const Mp4InspectorScreen({super.key});

  @override
  State<Mp4InspectorScreen> createState() => _Mp4InspectorScreenState();
}

class _Mp4InspectorScreenState extends State<Mp4InspectorScreen> {
  static const String _sampleBase64 =
      'AAAAIGZ0eXBpc29tAAACAGlzb21pc28yYXZjMW1wNDEAAAJ8bW9vdgAAAGxtdmhkAAAA'
      'AAAAAAAAAAAAAAAD6AAAMDkAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAA'
      'AAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAQR0'
      'cmFrAAAAXHRraGQAAAAHAAAAAAAAAAAAAAABAAAAAAAAMDkAAAAAAAAAAAAAAAAAAAAA'
      'AAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAACgbWRp'
      'YQAAACBtZGhkAAAAAAAAAAAAAAAAAAC7gAAJCrAVxwAAAAAALGhkbHIAAAAAAAAAAHNv'
      'dW4AAAAAAAAAAAAAAABEZXhvciBBdWRpbwAAAABMbWluZgAAAERzdGJsAAAAKHN0c2QA'
      'AAAAAAAAAQAAABhtcDRhAAAAAAAAAAEAAAAAAAAAAAAAABRzdHN6AAAAAAAAAAAAAACQ'
      'AAABBHRyYWsAAABcdGtoZAAAAAcAAAAAAAAAAAAAAAIAAAAAAAAwOQAAAAAAAAAAAAAA'
      'AAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAFAAAAAtAAAAAA'
      'AKBtZGlhAAAAIG1kaGQAAAAAAAAAAAAAAAAAAHUwAAWmrhXHAAAAAAAsaGRscgAAAAAA'
      'AAAAdmlkZQAAAAAAAAAAAAAAAERleG9yIFZpZGVvAAAAAExtaW5mAAAARHN0YmwAAAAo'
      'c3RzZAAAAAAAAAABAAAAGGF2YzEAAAAAAAAAAQAAAAAAAAAAAAAAFHN0c3oAAAAAAAAA'
      'AAAAAXEAAAAobWRhdAABAgMEBQYHCAkKCwwNDg8QERITFBUWFxgZGhscHR4f';

  final _controller = TextEditingController(text: _sampleBase64);

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    Mp4Inspection? inspection;
    var tree = '';
    var summary = '';
    var details = '';
    var error = '';
    try {
      inspection = inspectMp4Base64(_controller.text);
      tree = formatMp4Tree(inspection.atoms);
      summary =
          'Major brand: ${inspection.majorBrand ?? 'unknown'}'
          '${inspection.minorVersion == null ? '' : ' (minor ${inspection.minorVersion})'}\n'
          'Compatible brands: '
          '${inspection.compatibleBrands.isEmpty ? 'none' : inspection.compatibleBrands.join(', ')}\n'
          'Movie timescale: ${inspection.timescale ?? 'unknown'}'
          '${inspection.durationSeconds == null ? '' : ' · Duration: ${_formatMp4Duration(inspection.durationSeconds)}'}\n'
          'Tracks: ${inspection.tracks.length} · '
          'mdat payload: ${inspection.mdatPayloadBytes} bytes'
          '${inspection.warnings.isEmpty ? '' : '\nWarnings: ${inspection.warnings.join(' ')}'}';
      final trackLines = <String>[];
      for (final track in inspection.tracks) {
        final kind = track.handlerType.isEmpty ? 'unknown' : track.handlerType;
        final name = track.handlerName.isEmpty ? '' : ' — ${track.handlerName}';
        final dimensions = track.width != null && track.height != null
            ? ' · ${track.width}×${track.height}'
            : '';
        trackLines.add(
          'Track #${track.trackId} ($kind$name) · '
          'codec ${track.codec.isEmpty ? 'unknown' : track.codec} · '
          '${_formatMp4Duration(track.durationSeconds)} · '
          '${track.sampleCount} samples'
          '${track.language.isEmpty ? '' : ' · ${track.language}'}'
          '$dimensions',
        );
      }
      details = trackLines.join('\n');
    } on FormatException catch (caught) {
      error = caught.message;
    } on ArgumentError catch (caught) {
      error = '${caught.message}';
    }
    final report = '$summary\n$details\n\n$tree';
    return Scaffold(
      appBar: AppBar(title: const Text('MP4 / M4A Atom Inspector')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text(
            'Inspect MP4 and M4A container atoms, brands, movie duration, '
            'tracks, codecs, sample counts, and nested box offsets. Paste '
            'Base64-encoded file bytes to parse them offline.',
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
              labelText: 'MP4 / M4A Base64',
              helperText: 'Base64 of an .mp4 or .m4a file (max 500 KB).',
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
                            'Movie summary',
                            style: theme.textTheme.titleSmall?.copyWith(
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                        CopyButton(text: report),
                      ],
                    ),
                    const SizedBox(height: 8),
                    if (summary.isNotEmpty)
                      SelectableText(summary, style: theme.textTheme.bodySmall),
                    if (details.isNotEmpty) ...[
                      const SizedBox(height: 8),
                      SelectableText(details, style: theme.textTheme.bodySmall),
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
                      'Atom tree',
                      style: theme.textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 8),
                    SelectableText(
                      tree,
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
