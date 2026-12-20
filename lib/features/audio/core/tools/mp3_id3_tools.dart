import 'dart:convert';
import 'dart:typed_data';

import 'mp3_tools.dart';

class Id3Frame {
  const Id3Frame({required this.id, required this.payload});

  final String id;
  final Uint8List payload;
}

class Id3Tag {
  const Id3Tag({required this.versionMajor, required this.frames});

  final int versionMajor;
  final List<Id3Frame> frames;
}

class Mp3CoverArt {
  const Mp3CoverArt({
    required this.bytes,
    required this.mimeType,
    required this.description,
    required this.pictureType,
  });

  final Uint8List bytes;
  final String mimeType;
  final String description;
  final int pictureType;
}

class Mp3TagData {
  const Mp3TagData({
    this.title = '',
    this.artist = '',
    this.album = '',
    this.albumArtist = '',
    this.composer = '',
    this.genre = '',
    this.year = '',
    this.track = '',
    this.comment = '',
    this.coverBytes,
    this.coverMime,
    this.coverDescription = '',
  });

  final String title;
  final String artist;
  final String album;
  final String albumArtist;
  final String composer;
  final String genre;
  final String year;
  final String track;
  final String comment;
  final Uint8List? coverBytes;
  final String? coverMime;
  final String coverDescription;

  bool get hasCover => coverBytes != null && coverBytes!.isNotEmpty;

  bool get isEmpty =>
      title.isEmpty &&
      artist.isEmpty &&
      album.isEmpty &&
      albumArtist.isEmpty &&
      composer.isEmpty &&
      genre.isEmpty &&
      year.isEmpty &&
      track.isEmpty &&
      comment.isEmpty &&
      !hasCover;
}

const _managedFrameIds = <String>{
  'TIT2',
  'TPE1',
  'TALB',
  'TPE2',
  'TCOM',
  'TCON',
  'TYER',
  'TDRC',
  'TRCK',
  'COMM',
};

const _v22TextMap = <String, String>{
  'TT2': 'TIT2',
  'TP1': 'TPE1',
  'TAL': 'TALB',
  'TP2': 'TPE2',
  'TCM': 'TCOM',
  'TCO': 'TCON',
  'TYE': 'TYER',
  'TRK': 'TRCK',
  'COM': 'COMM',
};

int _readSynchsafe(Uint8List bytes, int offset) =>
    ((bytes[offset] & 0x7F) << 21) |
    ((bytes[offset + 1] & 0x7F) << 14) |
    ((bytes[offset + 2] & 0x7F) << 7) |
    (bytes[offset + 3] & 0x7F);

int _readUint32BE(Uint8List bytes, int offset) =>
    (bytes[offset] << 24) |
    (bytes[offset + 1] << 16) |
    (bytes[offset + 2] << 8) |
    bytes[offset + 3];

String _ascii(Uint8List bytes, int offset, int length) =>
    latin1.decode(bytes.sublist(offset, offset + length), allowInvalid: true);

bool _validFrameId(String id, int length) {
  if (id.length != length) return false;
  for (final unit in id.codeUnits) {
    final isDigit = unit >= 0x30 && unit <= 0x39;
    final isUpper = unit >= 0x41 && unit <= 0x5A;
    if (!isDigit && !isUpper) return false;
  }
  return true;
}

/// Parses the leading ID3v2 tag without touching the MP3 audio frames.
Id3Tag? parseId3Tag(Uint8List bytes) {
  if (bytes.length < 10 ||
      bytes[0] != 0x49 ||
      bytes[1] != 0x44 ||
      bytes[2] != 0x33) {
    return null;
  }
  final major = bytes[3];
  if (major < 2 || major > 4) {
    throw FormatException('Unsupported ID3v2 version 2.$major.');
  }
  final flags = bytes[5];
  final size = _readSynchsafe(bytes, 6);
  final bodyStart = 10;
  final bodyEnd = bodyStart + size;
  if (bodyEnd > bytes.length) {
    throw const FormatException('Invalid ID3v2 tag size.');
  }
  var position = bodyStart;
  if ((flags & 0x40) != 0) {
    if (major == 3) {
      if (position + 4 > bodyEnd) {
        return Id3Tag(versionMajor: major, frames: const []);
      }
      final extendedSize = _readUint32BE(bytes, position);
      position += 4 + extendedSize;
    } else if (major == 4) {
      if (position + 4 > bodyEnd) {
        return Id3Tag(versionMajor: major, frames: const []);
      }
      final extendedSize = _readSynchsafe(bytes, position);
      if (extendedSize < 4) {
        return Id3Tag(versionMajor: major, frames: const []);
      }
      position += extendedSize;
    }
    if (position > bodyEnd) position = bodyEnd;
  }
  final frames = <Id3Frame>[];
  final headerLength = major == 2 ? 6 : 10;
  while (position + headerLength <= bodyEnd) {
    if (bytes[position] == 0) break;
    final String id;
    final int frameSize;
    final int frameFlags;
    if (major == 2) {
      id = _ascii(bytes, position, 3);
      frameSize =
          (bytes[position + 3] << 16) |
          (bytes[position + 4] << 8) |
          bytes[position + 5];
      frameFlags = 0;
      if (!_validFrameId(id, 3)) break;
    } else {
      id = _ascii(bytes, position, 4);
      if (!_validFrameId(id, 4)) break;
      frameSize = major == 4
          ? _readSynchsafe(bytes, position + 4)
          : _readUint32BE(bytes, position + 4);
      frameFlags = (bytes[position + 8] << 8) | bytes[position + 9];
    }
    final dataStart = position + headerLength;
    if (frameSize <= 0) {
      position = dataStart;
      continue;
    }
    final frameEnd = dataStart + frameSize;
    if (frameEnd > bodyEnd) break;
    if (frameFlags == 0) {
      final payload = Uint8List.sublistView(bytes, dataStart, frameEnd);
      if (major == 2) {
        final mapped = _mapV22Frame(id, payload);
        if (mapped != null) frames.add(mapped);
      } else {
        frames.add(Id3Frame(id: id, payload: Uint8List.fromList(payload)));
      }
    }
    position = frameEnd;
  }
  return Id3Tag(versionMajor: major, frames: frames);
}

Id3Frame? _mapV22Frame(String id, Uint8List payload) {
  if (id == 'PIC') {
    if (payload.length < 5) return null;
    final format = _ascii(payload, 1, 3).trim().toUpperCase();
    final mime = switch (format) {
      'JPG' || 'JPEG' => 'image/jpeg',
      'PNG' => 'image/png',
      _ => 'image/${format.toLowerCase()}',
    };
    final converted = Uint8List.fromList([
      payload[0],
      ...latin1.encode(mime),
      0,
      ...payload.sublist(4),
    ]);
    return Id3Frame(id: 'APIC', payload: converted);
  }
  final mappedId = _v22TextMap[id];
  if (mappedId == null) return null;
  return Id3Frame(id: mappedId, payload: Uint8List.fromList(payload));
}

String _decodeUtf16(Uint8List bytes, {required bool defaultLittleEndian}) {
  var little = defaultLittleEndian;
  var offset = 0;
  if (bytes.length >= 2) {
    if (bytes[0] == 0xFF && bytes[1] == 0xFE) {
      little = true;
      offset = 2;
    } else if (bytes[0] == 0xFE && bytes[1] == 0xFF) {
      little = false;
      offset = 2;
    }
  }
  final units = <int>[];
  for (var index = offset; index + 1 < bytes.length; index += 2) {
    final unit = little
        ? bytes[index] | (bytes[index + 1] << 8)
        : (bytes[index] << 8) | bytes[index + 1];
    units.add(unit);
  }
  return String.fromCharCodes(units);
}

String _decodeTextBytes(Uint8List bytes, int encoding) {
  final text = switch (encoding) {
    0 => latin1.decode(bytes, allowInvalid: true),
    1 => _decodeUtf16(bytes, defaultLittleEndian: true),
    2 => _decodeUtf16(bytes, defaultLittleEndian: false),
    3 => utf8.decode(bytes, allowMalformed: true),
    _ => latin1.decode(bytes, allowInvalid: true),
  };
  var cleaned = text;
  while (cleaned.endsWith('\u0000')) {
    cleaned = cleaned.substring(0, cleaned.length - 1);
  }
  return cleaned.replaceAll('\u0000', '; ');
}

({String text, int next}) _readTerminatedString(
  Uint8List bytes,
  int start,
  int encoding,
) {
  if (start >= bytes.length) return (text: '', next: bytes.length);
  if (encoding == 0 || encoding == 3) {
    final terminator = bytes.indexOf(0, start);
    final end = terminator < 0 ? bytes.length : terminator;
    final slice = Uint8List.sublistView(bytes, start, end);
    final text = encoding == 0
        ? latin1.decode(slice, allowInvalid: true)
        : utf8.decode(slice, allowMalformed: true);
    return (text: text, next: terminator < 0 ? bytes.length : terminator + 1);
  }
  var little = encoding == 1;
  var offset = start;
  if (encoding == 1 && offset + 2 <= bytes.length) {
    if (bytes[offset] == 0xFF && bytes[offset + 1] == 0xFE) {
      little = true;
      offset += 2;
    } else if (bytes[offset] == 0xFE && bytes[offset + 1] == 0xFF) {
      little = false;
      offset += 2;
    }
  }
  final units = <int>[];
  var index = offset;
  while (index + 1 < bytes.length) {
    final unit = little
        ? bytes[index] | (bytes[index + 1] << 8)
        : (bytes[index] << 8) | bytes[index + 1];
    if (unit == 0) {
      return (text: String.fromCharCodes(units), next: index + 2);
    }
    units.add(unit);
    index += 2;
  }
  return (text: String.fromCharCodes(units), next: bytes.length);
}

String _decodeTextField(Uint8List payload) {
  if (payload.isEmpty) return '';
  final encoding = payload[0];
  return _decodeTextBytes(Uint8List.sublistView(payload, 1), encoding);
}

String _decodeCommentField(Uint8List payload) {
  if (payload.length < 5) return '';
  final encoding = payload[0];
  final description = _readTerminatedString(payload, 4, encoding);
  final textBytes = Uint8List.sublistView(payload, description.next);
  return _decodeTextBytes(textBytes, encoding);
}

Mp3CoverArt? _decodeApicFrame(Uint8List payload) {
  if (payload.length < 5) return null;
  final encoding = payload[0];
  final mimeEnd = payload.indexOf(0, 1);
  if (mimeEnd < 0) return null;
  var mime = latin1
      .decode(Uint8List.sublistView(payload, 1, mimeEnd), allowInvalid: true)
      .trim();
  if (mime.isEmpty) mime = 'image/jpeg';
  var position = mimeEnd + 1;
  if (position >= payload.length) return null;
  final pictureType = payload[position];
  position++;
  final description = _readTerminatedString(payload, position, encoding);
  position = description.next;
  if (position >= payload.length) return null;
  return Mp3CoverArt(
    bytes: Uint8List.fromList(Uint8List.sublistView(payload, position)),
    mimeType: mime,
    description: description.text,
    pictureType: pictureType,
  );
}

/// Reads common ID3v2 text fields and cover art from an MP3 file.
Mp3TagData readMp3Tags(Uint8List bytes) {
  final tag = parseId3Tag(bytes);
  if (tag == null) return const Mp3TagData();
  String firstText(String id) {
    for (final frame in tag.frames) {
      if (frame.id == id) return _decodeTextField(frame.payload).trim();
    }
    return '';
  }

  String readComment() {
    for (final frame in tag.frames) {
      if (frame.id != 'COMM' || frame.payload.length < 5) continue;
      final description = _readTerminatedString(
        frame.payload,
        4,
        frame.payload[0],
      );
      if (description.text.isEmpty) {
        return _decodeCommentField(frame.payload).trim();
      }
    }
    for (final frame in tag.frames) {
      if (frame.id == 'COMM') {
        return _decodeCommentField(frame.payload).trim();
      }
    }
    return '';
  }

  var year = firstText('TYER');
  final recordingTime = firstText('TDRC');
  if (recordingTime.isNotEmpty) {
    final match = RegExp(r'\d{4}').firstMatch(recordingTime);
    year = match?.group(0) ?? recordingTime;
  }
  Mp3CoverArt? cover;
  for (final frame in tag.frames) {
    if (frame.id == 'APIC') {
      cover = _decodeApicFrame(frame.payload);
      if (cover != null) break;
    }
  }
  return Mp3TagData(
    title: firstText('TIT2'),
    artist: firstText('TPE1'),
    album: firstText('TALB'),
    albumArtist: firstText('TPE2'),
    composer: firstText('TCOM'),
    genre: firstText('TCON'),
    year: year,
    track: firstText('TRCK'),
    comment: readComment(),
    coverBytes: cover?.bytes,
    coverMime: cover?.mimeType,
    coverDescription: cover?.description ?? '',
  );
}

/// Extracts the first ID3v2 APIC cover image, if present.
Mp3CoverArt? extractMp3CoverArt(Uint8List bytes) {
  final tag = parseId3Tag(bytes);
  if (tag == null) return null;
  for (final frame in tag.frames) {
    if (frame.id == 'APIC') {
      final cover = _decodeApicFrame(frame.payload);
      if (cover != null) return cover;
    }
  }
  return null;
}

/// Detects common image MIME types from magic bytes.
String? detectImageMimeType(Uint8List bytes) {
  if (bytes.length >= 3 &&
      bytes[0] == 0xFF &&
      bytes[1] == 0xD8 &&
      bytes[2] == 0xFF) {
    return 'image/jpeg';
  }
  if (bytes.length >= 8 &&
      bytes[0] == 0x89 &&
      bytes[1] == 0x50 &&
      bytes[2] == 0x4E &&
      bytes[3] == 0x47 &&
      bytes[4] == 0x0D &&
      bytes[5] == 0x0A &&
      bytes[6] == 0x1A &&
      bytes[7] == 0x0A) {
    return 'image/png';
  }
  if (bytes.length >= 6) {
    final signature = _ascii(bytes, 0, 6);
    if (signature == 'GIF87a' || signature == 'GIF89a') return 'image/gif';
  }
  if (bytes.length >= 12 &&
      _ascii(bytes, 0, 4) == 'RIFF' &&
      _ascii(bytes, 8, 4) == 'WEBP') {
    return 'image/webp';
  }
  if (bytes.length >= 2 && bytes[0] == 0x42 && bytes[1] == 0x4D) {
    return 'image/bmp';
  }
  return null;
}

bool _isLatin1(String value) => value.runes.every((rune) => rune <= 0xFF);

List<int> _utf16LeUnits(String value) {
  final bytes = <int>[];
  for (final unit in value.codeUnits) {
    bytes.add(unit & 0xFF);
    bytes.add((unit >> 8) & 0xFF);
  }
  return bytes;
}

Uint8List _encodeTextPayload(String value) {
  if (_isLatin1(value)) {
    return Uint8List.fromList([0, ...latin1.encode(value)]);
  }
  return Uint8List.fromList([1, 0xFF, 0xFE, ..._utf16LeUnits(value)]);
}

Uint8List _encodeCommentPayload(String comment) {
  if (_isLatin1(comment)) {
    return Uint8List.fromList([
      0,
      ...ascii.encode('eng'),
      0,
      ...latin1.encode(comment),
    ]);
  }
  return Uint8List.fromList([
    1,
    ...ascii.encode('eng'),
    0,
    0,
    0xFF,
    0xFE,
    ..._utf16LeUnits(comment),
  ]);
}

Uint8List _encodeApicPayload(
  Uint8List imageBytes,
  String mimeType,
  String description,
) {
  final isLatin = _isLatin1(description);
  final encoding = isLatin ? 0 : 1;
  final builder = BytesBuilder(copy: false);
  builder.addByte(encoding);
  builder.add(latin1.encode(mimeType));
  builder.addByte(0);
  builder.addByte(3);
  if (isLatin) {
    builder.add(latin1.encode(description));
    builder.addByte(0);
  } else {
    builder.add([0xFF, 0xFE]);
    builder.add(_utf16LeUnits(description));
    builder.add([0, 0]);
  }
  builder.add(imageBytes);
  return builder.toBytes();
}

Uint8List _encodeFrameV23(String id, Uint8List payload) {
  final frame = Uint8List(10 + payload.length);
  frame.setRange(0, 4, ascii.encode(id));
  final size = payload.length;
  frame[4] = (size >> 24) & 0xFF;
  frame[5] = (size >> 16) & 0xFF;
  frame[6] = (size >> 8) & 0xFF;
  frame[7] = size & 0xFF;
  frame.setRange(10, 10 + payload.length, payload);
  return frame;
}

Uint8List _encodeId3v23(List<Id3Frame> frames) {
  final body = BytesBuilder(copy: false);
  for (final frame in frames) {
    body.add(_encodeFrameV23(frame.id, frame.payload));
  }
  final bodyBytes = body.toBytes();
  final header = Uint8List(10);
  header.setRange(0, 3, ascii.encode('ID3'));
  header[3] = 3;
  final size = bodyBytes.length;
  header[6] = (size >> 21) & 0x7F;
  header[7] = (size >> 14) & 0x7F;
  header[8] = (size >> 7) & 0x7F;
  header[9] = size & 0x7F;
  final output = BytesBuilder(copy: false);
  output.add(header);
  output.add(bodyBytes);
  return output.toBytes();
}

/// Writes ID3v2 text fields while preserving MP3 frames and unknown tag frames.
Uint8List writeMp3Tags(
  Uint8List bytes,
  Mp3TagData tags, {
  bool keepExistingCover = true,
}) {
  final audio = stripMp3Tags(bytes);
  final existingTag = parseId3Tag(bytes);
  final hasNewCover = tags.coverBytes != null && tags.coverBytes!.isNotEmpty;
  final frames = <Id3Frame>[];
  if (existingTag != null) {
    for (final frame in existingTag.frames) {
      if (frame.id == 'APIC') {
        if (keepExistingCover && !hasNewCover) frames.add(frame);
        continue;
      }
      if (_managedFrameIds.contains(frame.id)) continue;
      frames.add(frame);
    }
  }
  void addText(String id, String value) {
    final trimmed = value.trim();
    if (trimmed.isNotEmpty) {
      frames.add(Id3Frame(id: id, payload: _encodeTextPayload(trimmed)));
    }
  }

  addText('TIT2', tags.title);
  addText('TPE1', tags.artist);
  addText('TALB', tags.album);
  addText('TPE2', tags.albumArtist);
  addText('TCOM', tags.composer);
  addText('TCON', tags.genre);
  addText('TYER', tags.year);
  addText('TRCK', tags.track);
  final comment = tags.comment.trim();
  if (comment.isNotEmpty) {
    frames.add(Id3Frame(id: 'COMM', payload: _encodeCommentPayload(comment)));
  }
  if (hasNewCover) {
    var mime = (tags.coverMime ?? '').trim().toLowerCase();
    if (mime.isEmpty) mime = 'image/jpeg';
    frames.add(
      Id3Frame(
        id: 'APIC',
        payload: _encodeApicPayload(
          tags.coverBytes!,
          mime,
          tags.coverDescription,
        ),
      ),
    );
  }
  if (frames.isEmpty) return audio;
  final tagBytes = _encodeId3v23(frames);
  final output = BytesBuilder(copy: false);
  output.add(tagBytes);
  output.add(audio);
  return output.toBytes();
}

/// Embeds or replaces the ID3v2 cover art image while preserving text tags.
Uint8List embedMp3CoverArt(
  Uint8List bytes,
  Uint8List imageBytes, {
  required String mimeType,
  String description = '',
}) {
  if (imageBytes.isEmpty) {
    throw ArgumentError('Cover image is empty.');
  }
  final mime = mimeType.trim().toLowerCase();
  if (!mime.startsWith('image/') || mime.length <= 6) {
    throw ArgumentError('Cover image must use an image MIME type.');
  }
  final current = readMp3Tags(bytes);
  final updated = Mp3TagData(
    title: current.title,
    artist: current.artist,
    album: current.album,
    albumArtist: current.albumArtist,
    composer: current.composer,
    genre: current.genre,
    year: current.year,
    track: current.track,
    comment: current.comment,
    coverBytes: imageBytes,
    coverMime: mime,
    coverDescription: description,
  );
  return writeMp3Tags(bytes, updated, keepExistingCover: false);
}

/// Removes all ID3v2 cover art frames while preserving text tags and audio.
Uint8List removeMp3CoverArt(Uint8List bytes) {
  final current = readMp3Tags(bytes);
  final updated = Mp3TagData(
    title: current.title,
    artist: current.artist,
    album: current.album,
    albumArtist: current.albumArtist,
    composer: current.composer,
    genre: current.genre,
    year: current.year,
    track: current.track,
    comment: current.comment,
  );
  return writeMp3Tags(bytes, updated, keepExistingCover: false);
}
