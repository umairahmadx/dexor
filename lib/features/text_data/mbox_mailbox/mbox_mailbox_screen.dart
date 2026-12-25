import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter/material.dart';

import '../../../core/widgets/shared_widgets.dart';
import '../mime_email/mime_email_screen.dart';

const int mboxMaxInputBytes = 2000000;
const int mboxMaxBase64Characters = 4000000;

class MboxMessageSummary {
  const MboxMessageSummary({
    required this.index,
    required this.startLine,
    required this.envelopeFrom,
    required this.envelopeDate,
    required this.sizeBytes,
    required this.subject,
    required this.from,
    required this.to,
    required this.date,
    required this.messageId,
    required this.textPreview,
    required this.attachmentCount,
    required this.partCount,
    required this.attachments,
    required this.warnings,
    required this.error,
  });

  final int index;
  final int startLine;
  final String envelopeFrom;
  final String envelopeDate;
  final int sizeBytes;
  final String subject;
  final String from;
  final String to;
  final String date;
  final String? messageId;
  final String textPreview;
  final int attachmentCount;
  final int partCount;
  final List<MimeAttachment> attachments;
  final List<String> warnings;
  final String? error;

  bool get parsed => error == null;
}

class MboxAnalysis {
  const MboxAnalysis({
    required this.fileNameHint,
    required this.fileSize,
    required this.messageCount,
    required this.messages,
    required this.warnings,
  });

  final String fileNameHint;
  final int fileSize;
  final int messageCount;
  final List<MboxMessageSummary> messages;
  final List<String> warnings;

  int get attachmentCount =>
      messages.fold(0, (sum, message) => sum + message.attachmentCount);
  int get failedCount => messages.where((message) => !message.parsed).length;
}

class _MboxBlock {
  _MboxBlock({
    required this.startLine,
    required this.envelopeFrom,
    required this.envelopeDate,
    required this.lines,
  });

  final int startLine;
  final String envelopeFrom;
  final String envelopeDate;
  final List<String> lines;
}

String _mboxNormalizeNewlines(String input) {
  return input.replaceAll('\r\n', '\n').replaceAll('\r', '\n');
}

String _mboxUnescapeFromLines(List<String> lines) {
  final unescaped = <String>[];
  final quotedFrom = RegExp(r'^>+From ');
  for (final line in lines) {
    if (quotedFrom.hasMatch(line)) {
      unescaped.add(line.substring(1));
    } else {
      unescaped.add(line);
    }
  }
  return unescaped.join('\n');
}

List<_MboxBlock> _mboxSplit(String normalized, List<String> warnings) {
  final blocks = <_MboxBlock>[];
  final lines = normalized.split('\n');
  List<String>? currentLines;
  var currentStart = 1;
  var currentFrom = '';
  var currentDate = '';
  var sawContentBeforeEnvelope = false;
  void flush() {
    if (currentLines != null) {
      blocks.add(
        _MboxBlock(
          startLine: currentStart,
          envelopeFrom: currentFrom,
          envelopeDate: currentDate,
          lines: currentLines!,
        ),
      );
      currentLines = null;
    }
  }

  for (var index = 0; index < lines.length; index++) {
    final line = lines[index];
    if (line.startsWith('From ')) {
      flush();
      final envelope = line.substring(5).trim();
      final space = envelope.indexOf(RegExp(r'\s+'));
      if (space < 0) {
        currentFrom = envelope;
        currentDate = '';
      } else {
        currentFrom = envelope.substring(0, space);
        currentDate = envelope.substring(space).trim();
      }
      currentStart = index + 1;
      currentLines = <String>[];
    } else if (currentLines != null) {
      currentLines!.add(line);
    } else if (line.trim().isNotEmpty) {
      sawContentBeforeEnvelope = true;
    }
  }
  flush();
  if (sawContentBeforeEnvelope) {
    warnings.add('Text before the first "From " envelope line was ignored.');
  }
  return blocks;
}

MboxMessageSummary _mboxParseBlock(_MboxBlock block, int index) {
  final unescaped = _mboxUnescapeFromLines(block.lines);
  final rawText = unescaped.trimRight();
  final sizeBytes = utf8.encode(rawText).length;
  final warnings = <String>[];
  try {
    final message = parseMimeEmail(rawText);
    for (final warning in message.warnings) {
      warnings.add('Message #$index: $warning');
    }
    final body = (message.textBody ?? message.htmlBody ?? '').trim();
    final preview = body.isEmpty
        ? ''
        : body.replaceAll(RegExp(r'\s+'), ' ').length > 90
        ? '${body.replaceAll(RegExp(r'\s+'), ' ').substring(0, 90)}…'
        : body.replaceAll(RegExp(r'\s+'), ' ');
    return MboxMessageSummary(
      index: index,
      startLine: block.startLine,
      envelopeFrom: block.envelopeFrom,
      envelopeDate: block.envelopeDate,
      sizeBytes: sizeBytes,
      subject: message.subject,
      from: message.from,
      to: message.to,
      date: message.date,
      messageId: message.messageId,
      textPreview: preview,
      attachmentCount: message.attachments.length,
      partCount: message.parts.length,
      attachments: List<MimeAttachment>.unmodifiable(message.attachments),
      warnings: List<String>.unmodifiable(warnings),
      error: null,
    );
  } on FormatException catch (caught) {
    warnings.add('Message #$index: ${caught.message}');
    return MboxMessageSummary(
      index: index,
      startLine: block.startLine,
      envelopeFrom: block.envelopeFrom,
      envelopeDate: block.envelopeDate,
      sizeBytes: sizeBytes,
      subject: '',
      from: '',
      to: '',
      date: '',
      messageId: null,
      textPreview: '',
      attachmentCount: 0,
      partCount: 0,
      attachments: const <MimeAttachment>[],
      warnings: List<String>.unmodifiable(warnings),
      error: caught.message,
    );
  }
}

/// Parses an mbox mailbox (mboxo/mboxrd style) into message summaries.
MboxAnalysis parseMbox(String input, {String fileNameHint = 'mailbox.mbox'}) {
  if (utf8.encode(input).length > mboxMaxInputBytes) {
    throw ArgumentError('MBOX input must be at most $mboxMaxInputBytes bytes.');
  }
  final normalized = _mboxNormalizeNewlines(input);
  final warnings = <String>[];
  final blocks = _mboxSplit(normalized, warnings);
  if (blocks.isEmpty) {
    throw const FormatException(
      'No messages found; mbox messages start with a "From " line.',
    );
  }
  final messages = <MboxMessageSummary>[];
  for (var index = 0; index < blocks.length; index++) {
    final block = blocks[index];
    final summary = _mboxParseBlock(block, index + 1);
    if (block.envelopeFrom.isEmpty) {
      warnings.add('Message #${index + 1} has an empty envelope sender.');
    }
    if (block.envelopeDate.isEmpty) {
      warnings.add('Message #${index + 1} has no envelope date.');
    }
    messages.add(summary);
  }
  return MboxAnalysis(
    fileNameHint: fileNameHint,
    fileSize: utf8.encode(normalized).length,
    messageCount: messages.length,
    messages: List<MboxMessageSummary>.unmodifiable(messages),
    warnings: List<String>.unmodifiable(warnings),
  );
}

/// Decodes raw mbox bytes as UTF-8 (or Latin-1 fallback) and analyzes them.
MboxAnalysis parseMboxBytes(
  List<int> bytes, {
  String fileNameHint = 'mailbox.mbox',
}) {
  if (bytes.length > mboxMaxInputBytes) {
    throw ArgumentError('MBOX input must be at most $mboxMaxInputBytes bytes.');
  }
  for (final byte in bytes) {
    if (byte < 0 || byte > 255) {
      throw ArgumentError('MBOX bytes must be between 0 and 255.');
    }
  }
  if (bytes.any((byte) => byte >= 128)) {
    try {
      return parseMbox(utf8.decode(bytes), fileNameHint: fileNameHint);
    } on FormatException {
      return parseMbox(latin1.decode(bytes), fileNameHint: fileNameHint);
    }
  }
  return parseMbox(ascii.decode(bytes), fileNameHint: fileNameHint);
}

String _cleanMboxBase64(String input) {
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

/// Decodes Base64 mbox data, accepting whitespace and data URLs.
Uint8List decodeMboxBase64(String input) {
  if (input.length > mboxMaxBase64Characters) {
    throw ArgumentError(
      'MBOX Base64 input must be at most $mboxMaxBase64Characters characters.',
    );
  }
  final cleaned = _cleanMboxBase64(input);
  if (cleaned.isEmpty) {
    throw const FormatException('MBOX Base64 input is required.');
  }
  try {
    return Uint8List.fromList(base64Decode(cleaned));
  } on FormatException {
    throw const FormatException('Input is not valid Base64.');
  }
}

class MboxMailboxScreen extends StatefulWidget {
  const MboxMailboxScreen({super.key});

  @override
  State<MboxMailboxScreen> createState() => _MboxMailboxScreenState();
}

class _MboxMailboxScreenState extends State<MboxMailboxScreen> {
  static const String _sampleMbox =
      '''From ada@example.com Tue Jan 02 03:04:06 2024
From: Ada <ada@example.com>
To: team@example.com
Subject: First mailbox message
Date: Tue, 02 Jan 2024 03:04:06 +0000
Message-ID: <first@dexor.app>
Content-Type: text/plain; charset=utf-8

Hello first message.
>From quoted line stays body.

From bob@example.com Wed Jan 03 10:00:00 2024
From: Bob <bob@example.com>
To: ada@example.com
Subject: =?UTF-8?B?U2Vjb25kIG1lc3NhZ2U=?=
Date: Wed, 03 Jan 2024 10:00:00 +0000
Message-ID: <second@dexor.app>
MIME-Version: 1.0
Content-Type: multipart/mixed; boundary="m2"

--m2
Content-Type: text/plain; charset=utf-8

Second message body.
--m2
Content-Type: application/octet-stream; name="data.bin"
Content-Disposition: attachment; filename="data.bin"
Content-Transfer-Encoding: base64

AAECAwQ=
--m2--
''';

  final _controller = TextEditingController(text: _sampleMbox);

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    MboxAnalysis? analysis;
    var error = '';
    try {
      analysis = parseMbox(_controller.text);
    } on FormatException catch (caught) {
      error = caught.message;
    } on ArgumentError catch (caught) {
      error = '${caught.message}';
    }
    var summary = '';
    var messageLines = '';
    var attachmentLines = '';
    if (analysis != null) {
      final combinedWarnings = <String>[
        ...analysis.warnings,
        for (final message in analysis.messages) ...message.warnings,
      ];
      summary =
          'Mailbox: ${analysis.messageCount} message(s) · '
          '${analysis.attachmentCount} attachment(s) · '
          '${analysis.fileSize} bytes · '
          '${analysis.failedCount} failed parse(s)\n'
          'Subjects:\n'
          '${analysis.messages.map((message) => '#${message.index} ${message.subject.isEmpty ? '(no subject)' : message.subject} — ${message.from.isEmpty ? message.envelopeFrom : message.from}').join('\n')}'
          '${combinedWarnings.isEmpty ? '' : '\nWarnings:\n${combinedWarnings.join('\n')}'}';
      messageLines = analysis.messages
          .map(
            (message) =>
                '#${message.index} line ${message.startLine} · '
                '${message.subject.isEmpty ? '(no subject)' : message.subject}\n'
                '  From: ${message.from.isEmpty ? message.envelopeFrom : message.from}'
                ' · To: ${message.to.isEmpty ? '(none)' : message.to}\n'
                '  Envelope: ${message.envelopeFrom} · ${message.envelopeDate}\n'
                '  Date: ${message.date.isEmpty ? (message.envelopeDate.isEmpty ? '(none)' : message.envelopeDate) : message.date}'
                ' · ${message.partCount} part(s) · '
                '${message.attachmentCount} attachment(s) · ${message.sizeBytes} B\n'
                '  Message-ID: ${message.messageId ?? '(none)'}\n'
                '  Preview: ${message.textPreview.isEmpty ? '(empty)' : message.textPreview}'
                '${message.error == null ? '' : '\n  Error: ${message.error}'}',
          )
          .join('\n');
      final allAttachments = <(int, MimeAttachment)>[
        for (final message in analysis.messages)
          for (final attachment in message.attachments)
            (message.index, attachment),
      ];
      attachmentLines = allAttachments
          .map(
            (item) =>
                'Message #${item.$1} · ${item.$2.filename} · '
                '${item.$2.contentType} · ${item.$2.transferEncoding} · '
                '${item.$2.decodedSize} B · part ${item.$2.partIndex}',
          )
          .join('\n');
    }
    final report =
        '$summary\n\nMessages (${analysis?.messageCount ?? 0})\n$messageLines'
        '\n\nAttachments (${analysis?.attachmentCount ?? 0})\n'
        '${attachmentLines.isEmpty ? 'No attachments.' : attachmentLines}';
    return Scaffold(
      appBar: AppBar(title: const Text('MBOX Mailbox Analyzer')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text(
            'Analyze Unix mbox mailboxes: split "From " envelopes, unescape '
            'mboxrd ">From " lines, parse MIME headers and bodies, and '
            'summarize subjects, senders, attachments, and warnings.',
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
              labelText: 'MBOX source',
              helperText:
                  'Raw mbox text with From_ separator lines (max 2 MB).',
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
          if (analysis != null) ...[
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
                            'Mailbox summary',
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
                      'Messages (${analysis.messageCount})',
                      style: theme.textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 8),
                    SelectableText(
                      messageLines,
                      style: const TextStyle(
                        fontFamily: 'monospace',
                        fontSize: 12,
                      ),
                    ),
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
                      'Attachments (${analysis.attachmentCount})',
                      style: theme.textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 8),
                    SelectableText(
                      attachmentLines.isEmpty
                          ? 'No attachments.'
                          : attachmentLines,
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
