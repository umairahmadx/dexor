import 'dart:convert';

import 'package:flutter/material.dart';

import '../../../core/widgets/shared_widgets.dart';

const int mimeMaxInputCharacters = 500000;
const int _mimeMaxParts = 500;

class MimeHeader {
  const MimeHeader({required this.name, required this.value});

  final String name;
  final String value;
}

class MimeEmailPart {
  const MimeEmailPart({
    required this.index,
    required this.path,
    required this.contentType,
    required this.charset,
    required this.transferEncoding,
    required this.disposition,
    required this.filename,
    required this.decodedSize,
    required this.isAttachment,
    required this.decodedText,
  });

  final int index;
  final String path;
  final String contentType;
  final String? charset;
  final String transferEncoding;
  final String? disposition;
  final String? filename;
  final int decodedSize;
  final bool isAttachment;
  final String? decodedText;

  bool get isText => contentType.startsWith('text/');
}

class MimeAttachment {
  const MimeAttachment({
    required this.partIndex,
    required this.filename,
    required this.contentType,
    required this.transferEncoding,
    required this.decodedSize,
  });

  final int partIndex;
  final String filename;
  final String contentType;
  final String transferEncoding;
  final int decodedSize;
}

class MimeEmailMessage {
  const MimeEmailMessage({
    required this.sizeBytes,
    required this.headers,
    required this.subject,
    required this.from,
    required this.to,
    required this.cc,
    required this.date,
    required this.messageId,
    required this.topContentType,
    required this.contentTypeHeader,
    required this.isMultipart,
    required this.boundary,
    required this.textBody,
    required this.htmlBody,
    required this.parts,
    required this.attachments,
    required this.warnings,
  });

  final int sizeBytes;
  final List<MimeHeader> headers;
  final String subject;
  final String from;
  final String to;
  final String cc;
  final String date;
  final String messageId;
  final String topContentType;
  final String contentTypeHeader;
  final bool isMultipart;
  final String? boundary;
  final String? textBody;
  final String? htmlBody;
  final List<MimeEmailPart> parts;
  final List<MimeAttachment> attachments;
  final List<String> warnings;

  String? header(String name) {
    final query = name.toLowerCase();
    for (final header in headers) {
      if (header.name.toLowerCase() == query) return header.value;
    }
    return null;
  }
}

class _MimeSplit {
  const _MimeSplit(this.headers, this.body);

  final String headers;
  final String body;
}

class _MimeHeaderValue {
  const _MimeHeaderValue(this.value, this.parameters);

  final String value;
  final Map<String, String?> parameters;
}

class _MimeParseState {
  _MimeParseState(this.warnings);

  final List<String> warnings;
  final List<MimeEmailPart> parts = [];
  final List<MimeAttachment> attachments = [];
  String? textBody;
  String? htmlBody;
}

_MimeSplit _mimeSplitHeadersBody(String raw) {
  final match = RegExp(r'\r?\n\r?\n').firstMatch(raw);
  if (match == null) {
    return _MimeSplit(raw, '');
  }
  return _MimeSplit(raw.substring(0, match.start), raw.substring(match.end));
}

List<MimeHeader> _mimeParseHeaders(String block, String context) {
  final headers = <MimeHeader>[];
  final lines = block
      .replaceAll('\r\n', '\n')
      .replaceAll('\r', '\n')
      .split('\n');
  for (final line in lines) {
    if (line.isEmpty) continue;
    if (line.startsWith(' ') || line.startsWith('\t')) {
      if (headers.isEmpty) {
        throw FormatException(
          'Email $context has a header continuation without a header.',
        );
      }
      final previous = headers.removeLast();
      final continuation = line.trim();
      final value = previous.value.isEmpty
          ? continuation
          : '${previous.value} $continuation';
      headers.add(MimeHeader(name: previous.name, value: value));
      continue;
    }
    final colon = line.indexOf(':');
    if (colon <= 0) {
      throw FormatException('Invalid email $context header line: "$line".');
    }
    final name = line.substring(0, colon).trim();
    if (name.isEmpty || name.contains(RegExp(r'\s'))) {
      throw FormatException('Invalid email $context header name "$name".');
    }
    headers.add(
      MimeHeader(name: name, value: line.substring(colon + 1).trim()),
    );
  }
  return headers;
}

String? _mimeFirstHeader(List<MimeHeader> headers, String name) {
  final query = name.toLowerCase();
  for (final header in headers) {
    if (header.name.toLowerCase() == query) return header.value;
  }
  return null;
}

List<String> _mimeSplitSegments(String value) {
  final segments = <String>[];
  final buffer = StringBuffer();
  var quoted = false;
  var escaped = false;
  for (var index = 0; index < value.length; index++) {
    final char = value[index];
    if (escaped) {
      buffer.write(char);
      escaped = false;
      continue;
    }
    if (char == r'\' && quoted) {
      buffer.write(char);
      escaped = true;
      continue;
    }
    if (char == '"') {
      quoted = !quoted;
      buffer.write(char);
      continue;
    }
    if (char == ';' && !quoted) {
      segments.add(buffer.toString());
      buffer.clear();
      continue;
    }
    buffer.write(char);
  }
  segments.add(buffer.toString());
  return segments;
}

String _mimeUnquote(String value) {
  var text = value.trim();
  if (text.length >= 2 && text.startsWith('"') && text.endsWith('"')) {
    final inner = text.substring(1, text.length - 1);
    final buffer = StringBuffer();
    var escaped = false;
    for (var index = 0; index < inner.length; index++) {
      final char = inner[index];
      if (escaped) {
        buffer.write(char);
        escaped = false;
      } else if (char == r'\') {
        escaped = true;
      } else {
        buffer.write(char);
      }
    }
    text = buffer.toString();
  }
  return text;
}

int? _mimeHexValue(int codeUnit) {
  if (codeUnit >= 0x30 && codeUnit <= 0x39) return codeUnit - 0x30;
  if (codeUnit >= 0x41 && codeUnit <= 0x46) return codeUnit - 0x41 + 10;
  if (codeUnit >= 0x61 && codeUnit <= 0x66) return codeUnit - 0x61 + 10;
  return null;
}

String _mimeDecodePercent(String input) {
  final bytes = <int>[];
  for (var index = 0; index < input.length; index++) {
    final code = input.codeUnitAt(index);
    if (code == 0x25 && index + 2 < input.length) {
      final high = _mimeHexValue(input.codeUnitAt(index + 1));
      final low = _mimeHexValue(input.codeUnitAt(index + 2));
      if (high != null && low != null) {
        bytes.add((high << 4) | low);
        index += 2;
        continue;
      }
    }
    if (code <= 0xFF) {
      bytes.add(code);
    } else {
      bytes.addAll(utf8.encode(String.fromCharCode(code)));
    }
  }
  return utf8.decode(bytes, allowMalformed: true);
}

String _mimeDecodeRfc2231(String value) {
  final firstQuote = value.indexOf("'");
  if (firstQuote < 0) return _mimeDecodePercent(value);
  final secondQuote = value.indexOf("'", firstQuote + 1);
  if (secondQuote < 0) return _mimeDecodePercent(value);
  final charset = value.substring(0, firstQuote).toLowerCase();
  final encoded = value.substring(secondQuote + 1);
  final decoded = _mimeDecodePercent(encoded);
  if (charset == 'iso-8859-1' || charset == 'latin1' || charset == 'latin-1') {
    final bytes = <int>[];
    for (final rune in decoded.runes) {
      bytes.add(rune <= 0xFF ? rune : 0x3F);
    }
    return latin1.decode(bytes);
  }
  return decoded;
}

_MimeHeaderValue _mimeParseHeaderValue(String raw) {
  final segments = _mimeSplitSegments(raw);
  final main = segments.isEmpty ? '' : segments.first.trim().toLowerCase();
  final parameters = <String, String?>{};
  final starKeys = <String>{};
  for (var index = 1; index < segments.length; index++) {
    final segment = segments[index].trim();
    if (segment.isEmpty) continue;
    final equals = segment.indexOf('=');
    if (equals <= 0) continue;
    var key = segment.substring(0, equals).trim().toLowerCase();
    var value = _mimeUnquote(segment.substring(equals + 1));
    var isExtended = false;
    if (key.endsWith('*')) {
      key = key.substring(0, key.length - 1);
      value = _mimeDecodeRfc2231(value);
      isExtended = true;
    }
    if (isExtended) {
      starKeys.add(key);
      parameters[key] = value;
    } else if (!starKeys.contains(key)) {
      parameters[key] = value;
    }
  }
  return _MimeHeaderValue(main, parameters);
}

String _mimeDecodeCharset(
  List<int> bytes,
  String? charset,
  List<String> warnings,
  String context,
) {
  final lower = (charset ?? '').trim().toLowerCase();
  if (lower.isEmpty ||
      lower == 'utf-8' ||
      lower == 'utf8' ||
      lower == 'us-ascii' ||
      lower == 'ascii') {
    return utf8.decode(bytes, allowMalformed: true);
  }
  if (lower == 'iso-8859-1' ||
      lower == 'iso8859-1' ||
      lower == 'latin1' ||
      lower == 'latin-1') {
    return latin1.decode(bytes);
  }
  if (lower == 'utf-16' || lower == 'utf-16le' || lower == 'utf-16be') {
    final units = <int>[];
    var start = 0;
    var little = lower == 'utf-16le';
    if (bytes.length >= 2) {
      if (bytes[0] == 0xFF && bytes[1] == 0xFE) {
        little = true;
        start = 2;
      } else if (bytes[0] == 0xFE && bytes[1] == 0xFF) {
        little = false;
        start = 2;
      }
    }
    for (var index = start; index + 1 < bytes.length; index += 2) {
      units.add(
        little
            ? bytes[index] | (bytes[index + 1] << 8)
            : (bytes[index] << 8) | bytes[index + 1],
      );
    }
    return String.fromCharCodes(units);
  }
  warnings.add('Unsupported charset "$charset" in $context; decoded as UTF-8.');
  return utf8.decode(bytes, allowMalformed: true);
}

List<int> _mimeDecodeQuotedPrintableBytes(String input, String context) {
  final bytes = <int>[];
  final units = input.codeUnits;
  var index = 0;
  while (index < units.length) {
    final code = units[index];
    if (code == 0x3D) {
      if (index + 2 < units.length &&
          units[index + 1] == 0x0D &&
          units[index + 2] == 0x0A) {
        index += 3;
        continue;
      }
      if (index + 1 < units.length && units[index + 1] == 0x0A) {
        index += 2;
        continue;
      }
      if (index + 2 < units.length) {
        final high = _mimeHexValue(units[index + 1]);
        final low = _mimeHexValue(units[index + 2]);
        if (high != null && low != null) {
          bytes.add((high << 4) | low);
          index += 3;
          continue;
        }
      }
      throw FormatException(
        'Invalid quoted-printable escape in email $context.',
      );
    }
    if (code == 0x0D) {
      if (index + 1 < units.length && units[index + 1] == 0x0A) {
        index++;
      }
      bytes.add(0x0A);
      index++;
      continue;
    }
    if (code <= 0xFF) {
      bytes.add(code);
    } else {
      bytes.addAll(utf8.encode(String.fromCharCode(code)));
    }
    index++;
  }
  return bytes;
}

List<int> _mimeDecodeBase64Bytes(String input, String context) {
  var cleaned = input.replaceAll(RegExp(r'\s+'), '');
  if (cleaned.isEmpty) return const [];
  final remainder = cleaned.length % 4;
  if (remainder == 1) {
    throw FormatException('Invalid Base64 length in email $context.');
  }
  if (remainder > 0) {
    final padding = cleaned.length + (4 - remainder);
    cleaned = cleaned.padRight(padding, '=');
  }
  try {
    return base64Decode(cleaned);
  } on FormatException {
    throw FormatException('Invalid Base64 in email $context.');
  }
}

String _mimeDecodeWord(String charset, String encoding, String payload) {
  final lowerEncoding = encoding.toLowerCase();
  List<int> bytes;
  if (lowerEncoding == 'b') {
    bytes = _mimeDecodeBase64Bytes(payload, 'encoded-word');
  } else {
    final buffer = StringBuffer();
    for (var index = 0; index < payload.length; index++) {
      final char = payload[index];
      if (char == '_') {
        buffer.write(' ');
      } else {
        buffer.write(char);
      }
    }
    bytes = _mimeDecodeQuotedPrintableBytes(buffer.toString(), 'encoded-word');
  }
  return _mimeDecodeCharset(bytes, charset, [], 'encoded-word');
}

/// Decodes RFC 2047 encoded words such as =?UTF-8?B?...?= in header values.
String decodeMimeWords(String input) {
  final pattern = RegExp(r'=\?([^?]+)\?([bBqQ])\?([^?]*)\?=');
  return input.replaceAllMapped(pattern, (match) {
    try {
      return _mimeDecodeWord(match.group(1)!, match.group(2)!, match.group(3)!);
    } on FormatException {
      return match.group(0)!;
    }
  });
}

List<String> _mimeSplitMultipart(String body, String boundary) {
  final delimiter = '--$boundary';
  final closing = '--$boundary--';
  final parts = <String>[];
  final buffer = StringBuffer();
  var started = false;
  var closed = false;
  var sawBoundary = false;
  final linePattern = RegExp(r'[^\n]*\n|[^\n]+$');
  for (final match in linePattern.allMatches(body)) {
    final line = match.group(0)!;
    final stripped = line.replaceFirst(RegExp(r'\r?\n$'), '');
    final trimmed = stripped.trimRight();
    if (trimmed == closing) {
      sawBoundary = true;
      if (!started) {
        throw const FormatException(
          'Multipart closing boundary has no content.',
        );
      }
      var part = buffer.toString();
      if (part.endsWith('\r\n')) {
        part = part.substring(0, part.length - 2);
      } else if (part.endsWith('\n')) {
        part = part.substring(0, part.length - 1);
      }
      if (part.trim().isEmpty) {
        throw const FormatException('Multipart body contains an empty part.');
      }
      parts.add(part);
      buffer.clear();
      started = false;
      closed = true;
      break;
    }
    if (trimmed == delimiter) {
      sawBoundary = true;
      if (started) {
        var part = buffer.toString();
        if (part.endsWith('\r\n')) {
          part = part.substring(0, part.length - 2);
        } else if (part.endsWith('\n')) {
          part = part.substring(0, part.length - 1);
        }
        if (part.trim().isEmpty) {
          throw const FormatException('Multipart body contains an empty part.');
        }
        parts.add(part);
        buffer.clear();
      }
      started = true;
      continue;
    }
    if (started) buffer.write(line);
  }
  if (!sawBoundary) {
    throw FormatException(
      'Multipart body does not contain boundary "$boundary".',
    );
  }
  if (!closed) {
    throw const FormatException(
      'Multipart body is missing a closing boundary.',
    );
  }
  if (parts.isEmpty) {
    throw const FormatException('Multipart body contains no parts.');
  }
  return parts;
}

void _mimeParsePart(
  _MimeParseState state,
  List<MimeHeader> headers,
  String body,
  String path, {
  required String defaultContentType,
}) {
  if (state.parts.length >= _mimeMaxParts) {
    throw const FormatException('Email contains too many MIME parts.');
  }
  final contentTypeRaw = _mimeFirstHeader(headers, 'content-type');
  final parsedContentType = contentTypeRaw == null
      ? _MimeHeaderValue(defaultContentType, const {})
      : _mimeParseHeaderValue(contentTypeRaw);
  final contentType = parsedContentType.value.isEmpty
      ? defaultContentType
      : parsedContentType.value;
  if (contentType.startsWith('multipart/')) {
    final boundary = parsedContentType.parameters['boundary'];
    if (boundary == null || boundary.isEmpty) {
      throw FormatException(
        'Email multipart content type "$contentType" is missing a boundary.',
      );
    }
    final children = _mimeSplitMultipart(body, boundary);
    for (var index = 0; index < children.length; index++) {
      final childPath = path.isEmpty ? '${index + 1}' : '$path.${index + 1}';
      final split = _mimeSplitHeadersBody(children[index]);
      final childHeaders = _mimeParseHeaders(split.headers, 'part $childPath');
      _mimeParsePart(
        state,
        childHeaders,
        split.body,
        childPath,
        defaultContentType: 'text/plain',
      );
    }
    return;
  }
  final leafPath = path.isEmpty ? '1' : path;
  final partIndex = state.parts.length + 1;
  final charset = parsedContentType.parameters['charset'];
  final dispositionRaw = _mimeFirstHeader(headers, 'content-disposition');
  final parsedDisposition = dispositionRaw == null
      ? const _MimeHeaderValue('', {})
      : _mimeParseHeaderValue(dispositionRaw);
  final disposition = parsedDisposition.value.isEmpty
      ? null
      : parsedDisposition.value;
  var filename = parsedDisposition.parameters['filename'];
  filename ??= parsedContentType.parameters['name'];
  if (filename != null) {
    filename = decodeMimeWords(filename);
    if (filename.isEmpty) filename = null;
  }
  final transferRaw = _mimeFirstHeader(headers, 'content-transfer-encoding');
  final transfer = (transferRaw == null || transferRaw.trim().isEmpty)
      ? '7bit'
      : transferRaw.split(';').first.trim().toLowerCase();
  List<int> decodedBytes;
  if (transfer == 'base64') {
    decodedBytes = _mimeDecodeBase64Bytes(body, 'part $leafPath');
  } else if (transfer == 'quoted-printable') {
    decodedBytes = _mimeDecodeQuotedPrintableBytes(body, 'part $leafPath');
  } else if (transfer == '7bit' || transfer == '8bit' || transfer == 'binary') {
    decodedBytes = utf8.encode(body);
  } else {
    state.warnings.add(
      'Unknown transfer encoding "$transfer" in part $leafPath; used raw bytes.',
    );
    decodedBytes = utf8.encode(body);
  }
  final isAttachment =
      disposition == 'attachment' ||
      (filename != null && disposition != 'inline');
  var effectiveFilename = filename;
  if (isAttachment && effectiveFilename == null) {
    effectiveFilename = 'attachment-$partIndex';
  }
  String? decodedText;
  if (contentType.startsWith('text/')) {
    decodedText = _mimeDecodeCharset(
      decodedBytes,
      charset,
      state.warnings,
      'part $leafPath',
    );
    if (!isAttachment) {
      if (contentType == 'text/html') {
        state.htmlBody ??= decodedText;
      } else if (contentType == 'text/plain') {
        state.textBody ??= decodedText;
      }
    }
  }
  state.parts.add(
    MimeEmailPart(
      index: partIndex,
      path: leafPath,
      contentType: contentType,
      charset: charset,
      transferEncoding: transfer,
      disposition: disposition,
      filename: effectiveFilename,
      decodedSize: decodedBytes.length,
      isAttachment: isAttachment,
      decodedText: decodedText,
    ),
  );
  if (isAttachment) {
    state.attachments.add(
      MimeAttachment(
        partIndex: partIndex,
        filename: effectiveFilename ?? 'attachment-$partIndex',
        contentType: contentType,
        transferEncoding: transfer,
        decodedSize: decodedBytes.length,
      ),
    );
  }
}

/// Parses a raw email/MIME message into headers, bodies, parts, and attachments.
MimeEmailMessage parseMimeEmail(String input) {
  if (input.trim().isEmpty) {
    throw const FormatException('Email input is empty.');
  }
  if (input.length > mimeMaxInputCharacters) {
    throw ArgumentError(
      'Email input must be at most $mimeMaxInputCharacters characters.',
    );
  }
  var raw = input;
  if (raw.startsWith('\uFEFF')) {
    raw = raw.substring(1);
  }
  final sizeBytes = utf8.encode(raw).length;
  final split = _mimeSplitHeadersBody(raw);
  final headers = _mimeParseHeaders(split.headers, 'message');
  final warnings = <String>[];
  final state = _MimeParseState(warnings);
  final contentTypeRaw = _mimeFirstHeader(headers, 'content-type');
  final parsedContentType = contentTypeRaw == null
      ? const _MimeHeaderValue('text/plain', {})
      : _mimeParseHeaderValue(contentTypeRaw);
  final topContentType = parsedContentType.value.isEmpty
      ? 'text/plain'
      : parsedContentType.value;
  final isMultipart = topContentType.startsWith('multipart/');
  final boundary = isMultipart
      ? parsedContentType.parameters['boundary']
      : null;
  _mimeParsePart(
    state,
    headers,
    split.body,
    '',
    defaultContentType: 'text/plain',
  );
  String decodeHeader(String name) =>
      decodeMimeWords(_mimeFirstHeader(headers, name) ?? '');
  return MimeEmailMessage(
    sizeBytes: sizeBytes,
    headers: List<MimeHeader>.unmodifiable(headers),
    subject: decodeHeader('subject'),
    from: decodeHeader('from'),
    to: decodeHeader('to'),
    cc: decodeHeader('cc'),
    date: decodeHeader('date'),
    messageId: decodeHeader('message-id'),
    topContentType: topContentType,
    contentTypeHeader: contentTypeRaw ?? '',
    isMultipart: isMultipart,
    boundary: boundary,
    textBody: state.textBody,
    htmlBody: state.htmlBody,
    parts: List<MimeEmailPart>.unmodifiable(state.parts),
    attachments: List<MimeAttachment>.unmodifiable(state.attachments),
    warnings: List<String>.unmodifiable(warnings),
  );
}

class MimeEmailParserScreen extends StatefulWidget {
  const MimeEmailParserScreen({super.key});

  @override
  State<MimeEmailParserScreen> createState() => _MimeEmailParserScreenState();
}

class _MimeEmailParserScreenState extends State<MimeEmailParserScreen> {
  static const String _sampleEmail = r'''From: Ada Lovelace <ada@example.com>
To: Dexor Team <team@example.com>
Cc: Bob <bob@example.com>
Subject: =?UTF-8?B?RGV4b3IgTWFpbCBTYW1wbGU=?=
Date: Tue, 02 Jan 2024 03:04:06 +0000
Message-ID: <sample@dexor.app>
MIME-Version: 1.0
Content-Type: multipart/mixed; boundary="outer-boundary"

--outer-boundary
Content-Type: multipart/alternative; boundary="alt-boundary"

--alt-boundary
Content-Type: text/plain; charset=UTF-8
Content-Transfer-Encoding: quoted-printable

Hello Dexor=21
This line has =C3=A9.
--alt-boundary
Content-Type: text/html; charset=UTF-8
Content-Transfer-Encoding: base64

PGgxPkhlbGxvIERleG9yPC9oMT4=
--alt-boundary--
--outer-boundary
Content-Type: application/octet-stream; name="report.bin"
Content-Disposition: attachment; filename="report.bin"
Content-Transfer-Encoding: base64

AAECAwQ=
--outer-boundary--''';

  final _controller = TextEditingController(text: _sampleEmail);

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    MimeEmailMessage? message;
    var error = '';
    try {
      message = parseMimeEmail(_controller.text);
    } on FormatException catch (caught) {
      error = caught.message;
    } on ArgumentError catch (caught) {
      error = '${caught.message}';
    }
    var summary = '';
    var partLines = '';
    var attachmentLines = '';
    if (message != null) {
      final bodyPreview = message.textBody == null
          ? 'none'
          : message.textBody!.replaceAll(RegExp(r'\s+'), ' ').trim();
      summary =
          'Subject: ${message.subject.isEmpty ? '(none)' : message.subject}\n'
          'From: ${message.from.isEmpty ? '(none)' : message.from} · '
          'To: ${message.to.isEmpty ? '(none)' : message.to} · '
          'Cc: ${message.cc.isEmpty ? '(none)' : message.cc}\n'
          'Date: ${message.date.isEmpty ? '(none)' : message.date} · '
          'Message-ID: ${message.messageId.isEmpty ? '(none)' : message.messageId}\n'
          'Content-Type: ${message.topContentType} · '
          'Multipart: ${message.isMultipart ? 'yes' : 'no'}'
          '${message.boundary == null ? '' : ' · Boundary: ${message.boundary}'} · '
          'Parts: ${message.parts.length} · '
          'Attachments: ${message.attachments.length} · '
          'Size: ${message.sizeBytes} bytes\n'
          'Text body: ${bodyPreview.length > 120 ? '${bodyPreview.substring(0, 120)}…' : bodyPreview} · '
          'HTML body: ${message.htmlBody == null ? 'none' : 'yes'}'
          '${message.warnings.isEmpty ? '' : '\nWarnings: ${message.warnings.join(' ')}'}';
      partLines = message.parts
          .map((part) {
            final text = part.decodedText == null
                ? ''
                : ' · body: ${part.decodedText!.replaceAll(RegExp(r'\s+'), ' ').trim()}';
            return '#${part.index} ${part.path} · ${part.contentType} · '
                '${part.charset == null ? 'no charset' : 'charset ${part.charset}'} · '
                '${part.transferEncoding} · ${part.decodedSize} B'
                '${part.isAttachment ? ' · attachment "${part.filename}"' : ''}'
                '$text';
          })
          .join('\n');
      attachmentLines = message.attachments
          .map(
            (attachment) =>
                '${attachment.filename} · ${attachment.contentType} · '
                '${attachment.transferEncoding} · ${attachment.decodedSize} B '
                '(part #${attachment.partIndex})',
          )
          .join('\n');
    }
    final report = [
      summary,
      if (partLines.isNotEmpty) 'Parts\n$partLines',
      if (attachmentLines.isNotEmpty) 'Attachments\n$attachmentLines',
    ].join('\n\n');
    return Scaffold(
      appBar: AppBar(title: const Text('MIME Email Parser')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text(
            'Parse raw email (.eml) source: unfolded headers, RFC 2047 '
            'encoded words, multipart trees, quoted-printable and Base64 '
            'transfer decoding, text/HTML bodies, and attachments.',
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
              labelText: 'Email source',
              helperText: 'Raw email headers and body (max 500k characters).',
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
          if (message != null) ...[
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
                            'Email summary',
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
                      'Parts (${message.parts.length})',
                      style: theme.textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 8),
                    SelectableText(
                      partLines,
                      style: const TextStyle(
                        fontFamily: 'monospace',
                        fontSize: 12,
                      ),
                    ),
                  ],
                ),
              ),
            ),
            if (message.attachments.isNotEmpty) ...[
              const SizedBox(height: 12),
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(12),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Text(
                        'Attachments (${message.attachments.length})',
                        style: theme.textTheme.titleSmall?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 8),
                      SelectableText(
                        attachmentLines,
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
        ],
      ),
    );
  }
}
