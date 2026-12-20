/// Parses `seconds`, `mm:ss`, or `hh:mm:ss` (fractional seconds allowed).
double parseAudioTime(String input) {
  final trimmed = input.trim();
  if (trimmed.isEmpty) {
    throw const FormatException('Enter a time in seconds or mm:ss.');
  }
  final parts = trimmed.split(':');
  if (parts.length > 3) {
    throw FormatException('Invalid time "$input".');
  }
  var total = 0.0;
  for (var index = 0; index < parts.length; index++) {
    final part = parts[index].trim();
    final value = double.tryParse(part);
    if (value == null || !value.isFinite || value < 0) {
      throw FormatException('Invalid time "$input".');
    }
    if (index > 0 && value >= 60) {
      throw FormatException('Minutes and seconds must be below 60.');
    }
    total = total * 60 + value;
  }
  return total;
}

/// Formats a duration as `mm:ss.mmm` or `hh:mm:ss.mmm`.
String formatAudioDuration(double seconds, {bool includeMilliseconds = true}) {
  final safe = !seconds.isFinite || seconds < 0 ? 0.0 : seconds;
  final totalMs = (safe * 1000).round();
  final ms = totalMs % 1000;
  final totalSeconds = totalMs ~/ 1000;
  final s = totalSeconds % 60;
  final totalMinutes = totalSeconds ~/ 60;
  final m = totalMinutes % 60;
  final h = totalMinutes ~/ 60;
  final core = h > 0
      ? '${h.toString().padLeft(2, '0')}:${m.toString().padLeft(2, '0')}:${s.toString().padLeft(2, '0')}'
      : '${totalMinutes.toString().padLeft(2, '0')}:${s.toString().padLeft(2, '0')}';
  return includeMilliseconds ? '$core.${ms.toString().padLeft(3, '0')}' : core;
}
