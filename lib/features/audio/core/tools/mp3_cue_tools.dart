import 'dart:typed_data';

import 'mp3_tools.dart';
import 'mp3_id3_tools.dart';

class CueTrack {
  const CueTrack({
    required this.number,
    required this.title,
    required this.performer,
    required this.startSeconds,
  });

  final int number;
  final String title;
  final String performer;
  final double startSeconds;
}

class CueSheet {
  const CueSheet({
    required this.title,
    required this.performer,
    required this.genre,
    required this.year,
    required this.tracks,
  });

  final String title;
  final String performer;
  final String genre;
  final String year;
  final List<CueTrack> tracks;
}

List<String> _cueTokens(String line) {
  final tokens = <String>[];
  final current = StringBuffer();
  var inQuotes = false;
  for (var index = 0; index < line.length; index++) {
    final char = line[index];
    if (char == '"') {
      inQuotes = !inQuotes;
      continue;
    }
    if (!inQuotes && RegExp(r'\s').hasMatch(char)) {
      if (current.isNotEmpty) {
        tokens.add(current.toString());
        current.clear();
      }
    } else {
      current.write(char);
    }
  }
  if (inQuotes) {
    throw const FormatException('Unterminated quoted string in CUE sheet.');
  }
  if (current.isNotEmpty) tokens.add(current.toString());
  return tokens;
}

double _parseCueTime(String value) {
  final match = RegExp(r'^(\d+):(\d{2}):(\d{2})$').firstMatch(value.trim());
  if (match == null) {
    throw FormatException('Invalid CUE time "$value"; use MM:SS:FF.');
  }
  final minutes = int.parse(match.group(1)!);
  final seconds = int.parse(match.group(2)!);
  final frames = int.parse(match.group(3)!);
  if (seconds > 59 || frames > 74) {
    throw FormatException(
      'Invalid CUE time "$value"; seconds 00-59, frames 00-74.',
    );
  }
  return minutes * 60 + seconds + frames / 75.0;
}

/// Parses a CUE sheet into album metadata and indexed tracks.
CueSheet parseCueSheet(String input) {
  if (input.length > 200000) {
    throw ArgumentError('CUE sheet must be at most 200000 characters.');
  }
  String albumTitle = '';
  String albumPerformer = '';
  String genre = '';
  String year = '';
  final tracks = <CueTrack>[];
  final pending =
      <({int number, String title, String performer, double? start})>[];
  ({int number, String title, String performer, double? start})? current;
  for (final rawLine in input.split(RegExp(r'\r\n|\r|\n'))) {
    final trimmed = rawLine.trim();
    if (trimmed.isEmpty) continue;
    final tokens = _cueTokens(trimmed);
    if (tokens.isEmpty) continue;
    final command = tokens[0].toUpperCase();
    if (command == 'REM') {
      if (tokens.length >= 3) {
        final remType = tokens[1].toUpperCase();
        final rest = tokens.sublist(2).join(' ').trim();
        if (remType == 'GENRE' && genre.isEmpty) genre = rest;
        if (remType == 'DATE' && year.isEmpty) year = rest;
      }
      continue;
    }
    if (command == 'FILE') continue;
    if (command == 'TRACK') {
      if (current != null) pending.add(current);
      final number = tokens.length > 1 ? int.tryParse(tokens[1]) : null;
      if (number == null || number < 1) {
        throw FormatException('Invalid TRACK line: "$trimmed".');
      }
      if (tokens.length > 2 && tokens[2].toUpperCase() != 'AUDIO') {
        throw FormatException('Only AUDIO CUE tracks are supported.');
      }
      current = (number: number, title: '', performer: '', start: null);
      continue;
    }
    if (command == 'INDEX') {
      if (current == null) {
        throw FormatException('INDEX found before TRACK: "$trimmed".');
      }
      if (tokens.length < 3) {
        throw FormatException('Invalid INDEX line: "$trimmed".');
      }
      if (tokens[1] == '01') {
        current = (
          number: current.number,
          title: current.title,
          performer: current.performer,
          start: _parseCueTime(tokens[2]),
        );
      }
      continue;
    }
    if (command == 'TITLE') {
      final value = tokens.length > 1 ? tokens.sublist(1).join(' ') : '';
      if (current == null) {
        albumTitle = value;
      } else {
        current = (
          number: current.number,
          title: value,
          performer: current.performer,
          start: current.start,
        );
      }
      continue;
    }
    if (command == 'PERFORMER') {
      final value = tokens.length > 1 ? tokens.sublist(1).join(' ') : '';
      if (current == null) {
        albumPerformer = value;
      } else {
        current = (
          number: current.number,
          title: current.title,
          performer: value,
          start: current.start,
        );
      }
      continue;
    }
  }
  if (current != null) pending.add(current);
  if (pending.isEmpty) {
    throw const FormatException('CUE sheet contains no TRACK entries.');
  }
  double? previousStart;
  for (final item in pending) {
    if (item.start == null) {
      throw FormatException(
        'TRACK ${item.number.toString().padLeft(2, '0')} has no INDEX 01 time.',
      );
    }
    if (previousStart != null && item.start! <= previousStart) {
      throw const FormatException('CUE track start times must increase.');
    }
    previousStart = item.start;
    tracks.add(
      CueTrack(
        number: item.number,
        title: item.title,
        performer: item.performer,
        startSeconds: item.start!,
      ),
    );
  }
  return CueSheet(
    title: albumTitle,
    performer: albumPerformer,
    genre: genre,
    year: year,
    tracks: List<CueTrack>.unmodifiable(tracks),
  );
}

/// Splits a single MP3 into tagged tracks using CUE INDEX 01 timestamps.
List<Uint8List> splitMp3ByCue(Uint8List mp3Bytes, String cueText) {
  final cue = parseCueSheet(cueText);
  final parsed = parseMp3(mp3Bytes);
  if (parsed.frames.isEmpty) {
    throw const FormatException('MP3 contains no audio frames.');
  }
  final frameStarts = <double>[];
  var cursor = 0.0;
  for (final frame in parsed.frames) {
    frameStarts.add(cursor);
    cursor += frame.durationSeconds;
  }
  final duration = parsed.durationSeconds;
  final startIndices = <int>[];
  for (final track in cue.tracks) {
    if (track.startSeconds >= duration - 1e-9) {
      throw ArgumentError(
        'Track ${track.number} starts beyond the end of the MP3.',
      );
    }
    var index = frameStarts.indexWhere(
      (start) => start >= track.startSeconds - 1e-9,
    );
    if (index < 0) index = parsed.frames.length;
    if (index >= parsed.frames.length) {
      throw ArgumentError(
        'Track ${track.number} starts beyond the end of the MP3.',
      );
    }
    if (startIndices.isNotEmpty && index <= startIndices.last) {
      throw ArgumentError(
        'Track ${track.number} starts on the same frame as the previous track.',
      );
    }
    startIndices.add(index);
  }
  final cover = extractMp3CoverArt(mp3Bytes);
  final outputs = <Uint8List>[];
  for (var trackIndex = 0; trackIndex < cue.tracks.length; trackIndex++) {
    final track = cue.tracks[trackIndex];
    final startFrame = startIndices[trackIndex];
    final endFrame = trackIndex + 1 < startIndices.length
        ? startIndices[trackIndex + 1]
        : parsed.frames.length;
    final audio = BytesBuilder(copy: false);
    for (var frameIndex = startFrame; frameIndex < endFrame; frameIndex++) {
      final frame = parsed.frames[frameIndex];
      audio.add(
        Uint8List.sublistView(
          parsed.bytes,
          frame.offset,
          frame.offset + frame.length,
        ),
      );
    }
    final artist = track.performer.isNotEmpty ? track.performer : cue.performer;
    final title = track.title.isNotEmpty
        ? track.title
        : 'Track ${track.number.toString().padLeft(2, '0')}';
    final tagged = writeMp3Tags(
      audio.toBytes(),
      Mp3TagData(
        title: title,
        artist: artist,
        album: cue.title,
        genre: cue.genre,
        year: cue.year,
        track: track.number.toString().padLeft(2, '0'),
        coverBytes: cover?.bytes,
        coverMime: cover?.mimeType,
      ),
    );
    outputs.add(tagged);
  }
  return outputs;
}
