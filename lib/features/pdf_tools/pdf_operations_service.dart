import 'dart:convert';
import 'dart:io';
import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui';

import 'package:archive/archive.dart';
import 'package:google_mlkit_text_recognition/google_mlkit_text_recognition.dart';
import 'package:image/image.dart' as img;
import 'package:path_provider/path_provider.dart';
import 'package:pdf/pdf.dart' as pdf;
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';
import 'package:syncfusion_flutter_pdf/pdf.dart' as sf;

import 'pdf_toolkit_models.dart';

typedef PdfRasterLoader =
    Future<List<img.Image>> Function(Uint8List bytes, double dpi);

class PdfOperationsService {
  const PdfOperationsService({this.rasterLoader});

  /// Optional page rasterizer used by tests to avoid platform channels.
  final PdfRasterLoader? rasterLoader;

  int pageCount(PdfPickedFile file, {String? password}) {
    final document = _openDocument(file, password: password);
    final count = document.pages.count;
    document.dispose();
    return count;
  }

  Future<PdfOperationResult> createPdf({
    required String title,
    required String body,
  }) async {
    final document = pw.Document();
    document.addPage(
      pw.MultiPage(
        pageFormat: pdf.PdfPageFormat.a4,
        margin: const pw.EdgeInsets.all(40),
        build: (_) => [
          pw.Header(
            level: 0,
            child: pw.Text(
              title.trim().isEmpty ? 'Dexor PDF' : title.trim(),
              style: pw.TextStyle(fontSize: 28, fontWeight: pw.FontWeight.bold),
            ),
          ),
          pw.SizedBox(height: 16),
          pw.Paragraph(
            text: body.trim().isEmpty ? 'Created on device with Dexor.' : body,
          ),
          pw.SizedBox(height: 24),
          pw.TableHelper.fromTextArray(
            headers: const ['Name', 'Role', 'Status'],
            data: const [
              ['Alice', 'Engineer', 'Active'],
              ['Bob', 'Designer', 'Active'],
            ],
            headerStyle: pw.TextStyle(fontWeight: pw.FontWeight.bold),
            headerDecoration: const pw.BoxDecoration(
              color: pdf.PdfColors.blueGrey100,
            ),
          ),
        ],
      ),
    );
    return _result(
      'create',
      await document.save(),
      PdfOutputFormat.pdf,
      message: 'Created a new PDF on device.',
    );
  }

  Future<PdfOperationResult> markdownToPdf({
    required String markdown,
    String title = '',
  }) async {
    if (markdown.trim().isEmpty) {
      throw ArgumentError('Enter Markdown content to convert.');
    }
    final document = pw.Document();
    final widgets = _buildMarkdownPdfWidgets(title.trim(), markdown);
    document.addPage(
      pw.MultiPage(
        pageFormat: pdf.PdfPageFormat.a4,
        margin: const pw.EdgeInsets.all(40),
        build: (_) => widgets,
      ),
    );
    return _result(
      'markdown_to_pdf',
      await document.save(),
      PdfOutputFormat.pdf,
      message: 'Created PDF from Markdown.',
    );
  }

  List<pw.InlineSpan> _markdownPdfSpans(
    String text, {
    double fontSize = 11,
    bool bold = false,
    bool italic = false,
  }) {
    pw.TextStyle style({
      bool? strong,
      bool? emphasis,
      double? size,
      pdf.PdfColor? color,
      bool code = false,
    }) {
      final useBold = strong ?? bold;
      final useItalic = emphasis ?? italic;
      return pw.TextStyle(
        fontSize: size ?? fontSize,
        font: code ? pw.Font.courier() : null,
        fontWeight: useBold ? pw.FontWeight.bold : null,
        fontStyle: useItalic ? pw.FontStyle.italic : null,
        color: color,
      );
    }

    final spans = <pw.InlineSpan>[];
    final pattern = RegExp(
      r'\*\*([^*]+)\*\*|\*([^*]+)\*|_([^_]+)_|`([^`]+)`|!\[([^\]]*)\]\([^)]*\)|\[([^\]]+)\]\(([^)]+)\)',
    );
    var cursor = 0;
    for (final match in pattern.allMatches(text)) {
      if (match.start > cursor) {
        spans.add(
          pw.TextSpan(
            text: text.substring(cursor, match.start),
            style: style(),
          ),
        );
      }
      if (match.group(1) != null) {
        spans.add(
          pw.TextSpan(text: match.group(1), style: style(strong: true)),
        );
      } else if (match.group(2) != null || match.group(3) != null) {
        spans.add(
          pw.TextSpan(
            text: match.group(2) ?? match.group(3),
            style: style(emphasis: true),
          ),
        );
      } else if (match.group(4) != null) {
        spans.add(
          pw.TextSpan(
            text: match.group(4),
            style: style(size: math.max(8, fontSize - 1), code: true),
          ),
        );
      } else if (match.group(5) != null) {
        final alt = match.group(5)!.trim();
        if (alt.isNotEmpty) {
          spans.add(pw.TextSpan(text: alt, style: style(emphasis: true)));
        }
      } else if (match.group(6) != null) {
        spans.add(
          pw.TextSpan(
            text: '${match.group(6)} (${match.group(7)})',
            style: style(color: pdf.PdfColors.blue),
          ),
        );
      }
      cursor = match.end;
    }
    if (cursor < text.length) {
      spans.add(pw.TextSpan(text: text.substring(cursor), style: style()));
    }
    if (spans.isEmpty) {
      spans.add(pw.TextSpan(text: text, style: style()));
    }
    return spans;
  }

  pw.Widget _markdownPdfRichText(
    String text, {
    double fontSize = 11,
    bool bold = false,
    bool italic = false,
  }) {
    return pw.RichText(
      text: pw.TextSpan(
        children: _markdownPdfSpans(
          text,
          fontSize: fontSize,
          bold: bold,
          italic: italic,
        ),
      ),
    );
  }

  bool _markdownPdfTableSeparator(String line) {
    final trimmed = line.trim();
    return trimmed.contains('|') &&
        trimmed.contains('-') &&
        trimmed.replaceAll(RegExp(r'[\s|:-]'), '').isEmpty;
  }

  List<String> _markdownPdfTableCells(String line) {
    var value = line.trim();
    if (value.startsWith('|')) value = value.substring(1);
    if (value.endsWith('|')) value = value.substring(0, value.length - 1);
    return value.split('|').map((cell) => cell.trim()).toList();
  }

  String _stripMarkdownPdfInline(String text) {
    var value = text;
    value = value.replaceAllMapped(
      RegExp(r'!\[([^\]]*)\]\([^)]*\)'),
      (match) => match.group(1) ?? '',
    );
    value = value.replaceAllMapped(
      RegExp(r'\[([^\]]+)\]\([^)]*\)'),
      (match) => match.group(1) ?? '',
    );
    return value.replaceAll(RegExp(r'[*_`~]+'), '').trim();
  }

  List<pw.Widget> _buildMarkdownPdfWidgets(String title, String markdown) {
    final lines = markdown.split(RegExp(r'\r?\n'));
    final widgets = <pw.Widget>[];
    if (title.isNotEmpty) {
      widgets.add(
        pw.Header(
          level: 0,
          child: pw.Text(
            title,
            style: pw.TextStyle(fontSize: 24, fontWeight: pw.FontWeight.bold),
          ),
        ),
      );
      widgets.add(pw.SizedBox(height: 12));
    }
    bool startsBlock(String line) {
      final trimmed = line.trim();
      return trimmed.startsWith('```') ||
          trimmed.startsWith('~~~') ||
          RegExp(r'^#{1,6}\s+').hasMatch(trimmed) ||
          trimmed.startsWith('>') ||
          RegExp(r'^\s*[-*+]\s+').hasMatch(line) ||
          RegExp(r'^\s*\d+[.)]\s+').hasMatch(line) ||
          RegExp(r'^(?:-{3,}|\*{3,}|_{3,})$').hasMatch(trimmed);
    }

    var index = 0;
    while (index < lines.length) {
      final raw = lines[index];
      final trimmed = raw.trim();
      if (trimmed.isEmpty) {
        index++;
        continue;
      }
      if (trimmed.startsWith('```') || trimmed.startsWith('~~~')) {
        final fenceChar = trimmed[0];
        var fenceLength = 0;
        while (fenceLength < trimmed.length &&
            trimmed[fenceLength] == fenceChar) {
          fenceLength++;
        }
        final closePattern = RegExp(
          '^${RegExp.escape(fenceChar)}{$fenceLength,}\\s*\$',
        );
        index++;
        final codeLines = <String>[];
        while (index < lines.length) {
          if (closePattern.hasMatch(lines[index].trim())) {
            index++;
            break;
          }
          codeLines.add(lines[index]);
          index++;
        }
        if (codeLines.isNotEmpty) {
          widgets.add(
            pw.Container(
              margin: const pw.EdgeInsets.only(bottom: 10),
              padding: const pw.EdgeInsets.all(8),
              decoration: const pw.BoxDecoration(color: pdf.PdfColors.grey200),
              child: pw.Text(
                codeLines.join('\n'),
                style: pw.TextStyle(font: pw.Font.courier(), fontSize: 9),
              ),
            ),
          );
        }
        continue;
      }
      final heading = RegExp(r'^(#{1,6})\s+(.*)$').firstMatch(trimmed);
      if (heading != null) {
        final level = heading.group(1)!.length;
        final sizes = <double>[26, 22, 18, 15, 13, 12];
        final text = heading.group(2)!.trim();
        if (text.isNotEmpty) {
          widgets.add(
            pw.Padding(
              padding: pw.EdgeInsets.only(top: level <= 2 ? 8 : 5, bottom: 6),
              child: _markdownPdfRichText(
                text,
                fontSize: sizes[level - 1],
                bold: true,
              ),
            ),
          );
        }
        index++;
        continue;
      }
      if (RegExp(r'^(?:-{3,}|\*{3,}|_{3,})$').hasMatch(trimmed)) {
        widgets.add(
          pw.Padding(
            padding: const pw.EdgeInsets.symmetric(vertical: 6),
            child: pw.Divider(),
          ),
        );
        index++;
        continue;
      }
      if (trimmed.startsWith('>')) {
        final quoted = <String>[];
        while (index < lines.length &&
            lines[index].trimLeft().startsWith('>')) {
          quoted.add(
            lines[index].trimLeft().replaceFirst(RegExp(r'^>\s?'), ''),
          );
          index++;
        }
        final text = quoted.join(' ').trim();
        if (text.isNotEmpty) {
          widgets.add(
            pw.Container(
              margin: const pw.EdgeInsets.only(bottom: 8),
              padding: const pw.EdgeInsets.only(left: 12),
              child: _markdownPdfRichText(text, fontSize: 11, italic: true),
            ),
          );
        }
        continue;
      }
      if (index + 1 < lines.length &&
          lines[index].contains('|') &&
          _markdownPdfTableSeparator(lines[index + 1])) {
        final headers = _markdownPdfTableCells(
          lines[index],
        ).map(_stripMarkdownPdfInline).toList();
        index += 2;
        final rows = <List<String>>[];
        while (index < lines.length &&
            lines[index].trim().isNotEmpty &&
            lines[index].contains('|')) {
          final cells = _markdownPdfTableCells(lines[index]);
          rows.add([
            for (var column = 0; column < headers.length; column++)
              column < cells.length
                  ? _stripMarkdownPdfInline(cells[column])
                  : '',
          ]);
          index++;
        }
        if (headers.isNotEmpty) {
          widgets.add(
            pw.Padding(
              padding: const pw.EdgeInsets.only(bottom: 10),
              child: pw.TableHelper.fromTextArray(
                headers: headers,
                data: rows,
                headerStyle: pw.TextStyle(
                  fontWeight: pw.FontWeight.bold,
                  fontSize: 10,
                ),
                cellStyle: pw.TextStyle(fontSize: 10),
                headerDecoration: const pw.BoxDecoration(
                  color: pdf.PdfColors.blueGrey100,
                ),
              ),
            ),
          );
        }
        continue;
      }
      final bullet = RegExp(r'^(\s*)[-*+]\s+(.*)$').firstMatch(raw);
      if (bullet != null) {
        final level = (bullet.group(1)!.length ~/ 2).clamp(0, 4);
        final text = bullet.group(2)!.trim();
        if (text.isNotEmpty) {
          widgets.add(
            pw.Padding(
              padding: pw.EdgeInsets.only(left: 12 + level * 12.0, bottom: 4),
              child: pw.Row(
                crossAxisAlignment: pw.CrossAxisAlignment.start,
                children: [
                  pw.SizedBox(
                    width: 10,
                    child: pw.Text(
                      '•',
                      style: const pw.TextStyle(fontSize: 11),
                    ),
                  ),
                  pw.Expanded(child: _markdownPdfRichText(text)),
                ],
              ),
            ),
          );
        }
        index++;
        continue;
      }
      final numbered = RegExp(r'^(\s*)(\d+)[.)]\s+(.*)$').firstMatch(raw);
      if (numbered != null) {
        final level = (numbered.group(1)!.length ~/ 2).clamp(0, 4);
        final marker = '${numbered.group(2)}.';
        final text = numbered.group(3)!.trim();
        if (text.isNotEmpty) {
          widgets.add(
            pw.Padding(
              padding: pw.EdgeInsets.only(left: 12 + level * 12.0, bottom: 4),
              child: pw.Row(
                crossAxisAlignment: pw.CrossAxisAlignment.start,
                children: [
                  pw.SizedBox(
                    width: 22,
                    child: pw.Text(
                      marker,
                      style: const pw.TextStyle(fontSize: 11),
                    ),
                  ),
                  pw.Expanded(child: _markdownPdfRichText(text)),
                ],
              ),
            ),
          );
        }
        index++;
        continue;
      }
      final paragraph = <String>[trimmed];
      index++;
      while (index < lines.length) {
        final next = lines[index];
        final nextTrim = next.trim();
        if (nextTrim.isEmpty || startsBlock(next)) break;
        if (next.contains('|') &&
            index + 1 < lines.length &&
            _markdownPdfTableSeparator(lines[index + 1])) {
          break;
        }
        paragraph.add(nextTrim);
        index++;
      }
      final text = paragraph.join(' ');
      if (text.isNotEmpty) {
        widgets.add(
          pw.Padding(
            padding: const pw.EdgeInsets.only(bottom: 8),
            child: _markdownPdfRichText(text),
          ),
        );
      }
    }
    return widgets;
  }

  Future<PdfOperationResult> mergePdfs(List<PdfPickedFile> files) async {
    if (files.length < 2) {
      throw ArgumentError('Select at least two PDFs to merge.');
    }
    final output = sf.PdfDocument();
    for (final file in files) {
      final source = _openDocument(file);
      for (var index = 0; index < source.pages.count; index++) {
        _copyPage(source, output, index);
      }
      source.dispose();
    }
    return _saveSyncfusion(
      output,
      'merge',
      message: 'Merged ${files.length} PDFs.',
    );
  }

  /// Merges PDFs and preserves each source outline under a file bookmark.
  Future<PdfOperationResult> mergePdfsWithBookmarks(
    List<PdfPickedFile> files,
  ) async {
    if (files.length < 2) {
      throw ArgumentError('Select at least two PDFs to merge.');
    }
    final output = sf.PdfDocument();
    var offset = 0;
    var sourceBookmarks = 0;
    final usedTitles = <String>{};
    for (var fileIndex = 0; fileIndex < files.length; fileIndex++) {
      final file = files[fileIndex];
      final source = _openDocument(file);
      final count = source.pages.count;
      if (count == 0) {
        source.dispose();
        output.dispose();
        throw ArgumentError('${file.name} has no pages to merge.');
      }
      final entries = <({String title, int pageIndex, int level})>[];
      void visit(sf.PdfBookmarkBase parent, int level) {
        for (var index = 0; index < parent.count; index++) {
          final bookmark = parent[index];
          var pageIndex = 0;
          try {
            final destination = bookmark.destination;
            if (destination != null) {
              final found = source.pages.indexOf(destination.page);
              if (found >= 0) pageIndex = found;
            }
          } catch (_) {
            pageIndex = 0;
          }
          entries.add((
            title: bookmark.title.trim(),
            pageIndex: pageIndex.clamp(0, count - 1).toInt(),
            level: level,
          ));
          if (bookmark.count > 0) visit(bookmark, level + 1);
        }
      }

      visit(source.bookmarks, 0);
      for (var index = 0; index < count; index++) {
        _copyPage(source, output, index);
      }
      var fileTitle = _fileStem(file.name).trim();
      if (fileTitle.isEmpty) fileTitle = 'Document ${fileIndex + 1}';
      var uniqueTitle = fileTitle;
      var suffix = 2;
      while (!usedTitles.add(uniqueTitle)) {
        uniqueTitle = '$fileTitle (${suffix++})';
      }
      final root = output.bookmarks.add(uniqueTitle);
      root.destination = sf.PdfDestination(output.pages[offset]);
      root.isExpanded = true;
      final parents = <sf.PdfBookmarkBase>[root];
      for (final entry in entries) {
        final title = entry.title;
        if (title.isEmpty) continue;
        final level = entry.level.clamp(0, parents.length - 1).toInt();
        while (parents.length > level + 1) {
          parents.removeLast();
        }
        final bookmark = parents[level].add(title);
        final targetPage = (offset + entry.pageIndex).clamp(
          0,
          offset + count - 1,
        );
        bookmark.destination = sf.PdfDestination(output.pages[targetPage]);
        bookmark.isExpanded = true;
        parents.add(bookmark);
        sourceBookmarks++;
      }
      offset += count;
      source.dispose();
    }
    return _saveSyncfusion(
      output,
      'merge_bookmarks',
      message:
          'Merged ${files.length} PDF(s) and preserved $sourceBookmarks bookmark(s).',
    );
  }

  /// Alternates pages from two PDFs, appending leftovers from the longer one.
  Future<PdfOperationResult> interleavePdfs(
    PdfPickedFile primary,
    PdfPickedFile secondary,
  ) async {
    final first = _openDocument(primary);
    final second = _openDocument(secondary);
    try {
      final firstCount = first.pages.count;
      final secondCount = second.pages.count;
      if (firstCount == 0 || secondCount == 0) {
        throw ArgumentError('Both PDFs must contain at least one page.');
      }
      final output = sf.PdfDocument();
      final maxPages = math.max(firstCount, secondCount);
      for (var index = 0; index < maxPages; index++) {
        if (index < firstCount) _copyPage(first, output, index);
        if (index < secondCount) _copyPage(second, output, index);
      }
      final result = await _saveSyncfusion(
        output,
        'interleave_pdfs',
        message:
            'Interleaved $firstCount and $secondCount page(s) into ${firstCount + secondCount} page(s).',
      );
      return result;
    } finally {
      first.dispose();
      second.dispose();
    }
  }

  Future<PdfOperationResult> splitPdf(
    PdfPickedFile file, {
    required int startPage,
    required int endPage,
  }) async {
    final source = _openDocument(file);
    final start = startPage.clamp(0, source.pages.count - 1).toInt();
    final end = endPage.clamp(start, source.pages.count - 1).toInt();
    final output = sf.PdfDocument();
    for (var index = start; index <= end; index++) {
      _copyPage(source, output, index);
    }
    source.dispose();
    return _saveSyncfusion(
      output,
      'split',
      message: 'Extracted pages ${start + 1}-${end + 1}.',
    );
  }

  Future<PdfOperationResult> deletePages(
    PdfPickedFile file,
    List<int> pageIndices,
  ) async {
    final source = _openDocument(file);
    final toDelete = pageIndices
        .where((index) => index >= 0 && index < source.pages.count)
        .toSet();
    if (toDelete.length == source.pages.count) {
      source.dispose();
      throw ArgumentError('At least one page must remain.');
    }
    final output = sf.PdfDocument();
    for (var index = 0; index < source.pages.count; index++) {
      if (!toDelete.contains(index)) {
        _copyPage(source, output, index);
      }
    }
    source.dispose();
    return _saveSyncfusion(
      output,
      'delete_pages',
      message: 'Deleted ${toDelete.length} page(s).',
    );
  }

  bool _textMatchesQuery(
    String text,
    String query, {
    required bool useRegex,
    required bool caseSensitive,
    required bool wholeWord,
  }) {
    final pattern = useRegex ? query : RegExp.escape(query);
    final RegExp regex;
    try {
      regex = RegExp(pattern, caseSensitive: caseSensitive);
    } catch (error) {
      throw FormatException('Invalid regular expression: $error');
    }
    final matches = regex.allMatches(text);
    if (!wholeWord) return matches.isNotEmpty;
    final wordChar = RegExp(r'[A-Za-z0-9_]');
    for (final match in matches) {
      final before = match.start > 0 ? text[match.start - 1] : '';
      final after = match.end < text.length ? text[match.end] : '';
      final beforeWord = before.isNotEmpty && wordChar.hasMatch(before);
      final afterWord = after.isNotEmpty && wordChar.hasMatch(after);
      if (!beforeWord && !afterWord) return true;
    }
    return false;
  }

  Future<PdfOperationResult> removePagesMatchingText(
    PdfPickedFile file, {
    required String query,
    bool useRegex = false,
    bool caseSensitive = false,
    bool wholeWord = false,
  }) async {
    final trimmed = query.trim();
    if (trimmed.isEmpty) {
      throw ArgumentError('Enter text or a pattern to match pages.');
    }
    final document = _openDocument(file);
    final total = document.pages.count;
    if (total == 0) {
      document.dispose();
      throw ArgumentError('The selected PDF has no pages.');
    }
    final extractor = sf.PdfTextExtractor(document);
    final toDelete = <int>{};
    for (var index = 0; index < total; index++) {
      final text = extractor.extractText(
        startPageIndex: index,
        endPageIndex: index,
      );
      if (_textMatchesQuery(
        text,
        trimmed,
        useRegex: useRegex,
        caseSensitive: caseSensitive,
        wholeWord: wholeWord,
      )) {
        toDelete.add(index);
      }
    }
    if (toDelete.isEmpty) {
      document.dispose();
      final copy = _openDocument(file);
      return _saveSyncfusion(
        copy,
        'remove_text_pages',
        message: 'No pages matched "$trimmed".',
      );
    }
    if (toDelete.length == total) {
      document.dispose();
      throw ArgumentError(
        'All pages matched the query. Refine the text or pattern and try again.',
      );
    }
    final output = sf.PdfDocument();
    for (var index = 0; index < total; index++) {
      if (!toDelete.contains(index)) {
        _copyPage(document, output, index);
      }
    }
    document.dispose();
    return _saveSyncfusion(
      output,
      'remove_text_pages',
      message: 'Removed ${toDelete.length} page(s) matching "$trimmed".',
    );
  }

  Future<PdfOperationResult> extractPagesMatchingText(
    PdfPickedFile file, {
    required String query,
    bool useRegex = false,
    bool caseSensitive = false,
    bool wholeWord = false,
  }) async {
    final trimmed = query.trim();
    if (trimmed.isEmpty) {
      throw ArgumentError('Enter text or a pattern to match pages.');
    }
    final document = _openDocument(file);
    final total = document.pages.count;
    if (total == 0) {
      document.dispose();
      throw ArgumentError('The selected PDF has no pages.');
    }
    final extractor = sf.PdfTextExtractor(document);
    final matched = <int>{};
    for (var index = 0; index < total; index++) {
      final text = extractor.extractText(
        startPageIndex: index,
        endPageIndex: index,
      );
      if (_textMatchesQuery(
        text,
        trimmed,
        useRegex: useRegex,
        caseSensitive: caseSensitive,
        wholeWord: wholeWord,
      )) {
        matched.add(index);
      }
    }
    if (matched.isEmpty) {
      document.dispose();
      final copy = _openDocument(file);
      return _saveSyncfusion(
        copy,
        'extract_text_pages',
        message: 'No pages matched "$trimmed".',
      );
    }
    final output = sf.PdfDocument();
    for (var index = 0; index < total; index++) {
      if (matched.contains(index)) {
        _copyPage(document, output, index);
      }
    }
    document.dispose();
    return _saveSyncfusion(
      output,
      'extract_text_pages',
      message: 'Extracted ${matched.length} page(s) matching "$trimmed".',
    );
  }

  ({double aspect, List<int> pixels}) _pageThumbprint(img.Image image) {
    const size = 32;
    final resized = img.copyResize(
      image,
      width: size,
      height: size,
      interpolation: img.Interpolation.average,
    );
    final pixels = <int>[];
    for (var y = 0; y < size; y++) {
      for (var x = 0; x < size; x++) {
        final pixel = resized.getPixel(x, y);
        final luminance = 0.299 * pixel.r + 0.587 * pixel.g + 0.114 * pixel.b;
        pixels.add(luminance.round().clamp(0, 255).toInt());
      }
    }
    final aspect = image.height == 0 ? 0.0 : image.width / image.height;
    return (aspect: aspect, pixels: pixels);
  }

  bool _thumbprintsMatch(
    ({double aspect, List<int> pixels}) first,
    ({double aspect, List<int> pixels}) second,
    int tolerance,
  ) {
    if ((first.aspect - second.aspect).abs() > 0.02) return false;
    if (first.pixels.length != second.pixels.length) return false;
    for (var index = 0; index < first.pixels.length; index++) {
      if ((first.pixels[index] - second.pixels[index]).abs() > tolerance) {
        return false;
      }
    }
    return true;
  }

  /// Removes repeated pages that render identically to an earlier page.
  Future<PdfOperationResult> removeDuplicatePages(
    PdfPickedFile file, {
    double dpi = 72,
    int tolerance = 2,
  }) async {
    final safeTolerance = tolerance.clamp(0, 255).toInt();
    final source = _openDocument(file);
    final total = source.pages.count;
    if (total == 0) {
      source.dispose();
      throw ArgumentError('The selected PDF has no pages.');
    }
    final images = await _loadRasterImages(file.bytes, dpi);
    final thumbprints = <({double aspect, List<int> pixels})>[];
    final keptIndices = <int>[];
    final duplicateIndices = <int>{};
    for (var index = 0; index < total; index++) {
      if (index < images.length) {
        final thumbprint = _pageThumbprint(images[index]);
        final duplicate = thumbprints.any(
          (kept) => _thumbprintsMatch(kept, thumbprint, safeTolerance),
        );
        if (duplicate) {
          duplicateIndices.add(index);
          continue;
        }
        thumbprints.add(thumbprint);
      }
      keptIndices.add(index);
    }
    if (duplicateIndices.isEmpty) {
      source.dispose();
      final copy = _openDocument(file);
      return _saveSyncfusion(
        copy,
        'remove_duplicate_pages',
        message: 'No duplicate pages found.',
      );
    }
    final output = sf.PdfDocument();
    for (final index in keptIndices) {
      _copyPage(source, output, index);
    }
    source.dispose();
    return _saveSyncfusion(
      output,
      'remove_duplicate_pages',
      message:
          'Removed ${duplicateIndices.length} duplicate page(s); kept ${keptIndices.length} page(s).',
    );
  }

  /// Returns the fraction of pixels darker than the background threshold.
  double pageInkCoverage(img.Image image, {int thresholdPercent = 96}) {
    if (image.width == 0 || image.height == 0) return 0;
    final threshold = thresholdPercent.clamp(0, 100) / 100.0 * 255.0;
    var ink = 0;
    for (var y = 0; y < image.height; y++) {
      for (var x = 0; x < image.width; x++) {
        final pixel = image.getPixel(x, y);
        if (pixel.a < 16) continue;
        final luminance = 0.299 * pixel.r + 0.587 * pixel.g + 0.114 * pixel.b;
        if (luminance < threshold) ink++;
      }
    }
    return ink / (image.width * image.height);
  }

  /// Removes blank or nearly blank pages detected from rendered pages.
  Future<PdfOperationResult> removeBlankPages(
    PdfPickedFile file, {
    int thresholdPercent = 96,
    double inkTolerancePercent = 0.5,
    double dpi = 100,
  }) async {
    final source = _openDocument(file);
    final total = source.pages.count;
    if (total == 0) {
      source.dispose();
      throw ArgumentError('The selected PDF has no pages.');
    }
    final images = await _loadRasterImages(file.bytes, dpi);
    final tolerance = inkTolerancePercent.clamp(0.0, 100.0) / 100.0;
    final output = sf.PdfDocument();
    var removed = 0;
    var kept = 0;
    for (var index = 0; index < total; index++) {
      var blank = false;
      if (index < images.length) {
        final coverage = pageInkCoverage(
          images[index],
          thresholdPercent: thresholdPercent,
        );
        blank = coverage <= tolerance;
      }
      if (blank) {
        removed++;
      } else {
        _copyPage(source, output, index);
        kept++;
      }
    }
    source.dispose();
    if (kept == 0) {
      output.dispose();
      throw ArgumentError(
        'All pages look blank at this tolerance. Lower the threshold and try again.',
      );
    }
    return _saveSyncfusion(
      output,
      'remove_blank_pages',
      message: 'Removed $removed blank page(s); kept $kept page(s).',
    );
  }

  /// Saves the pages of a PDF in reverse order.
  Future<PdfOperationResult> reversePages(PdfPickedFile file) async {
    final source = _openDocument(file);
    final total = source.pages.count;
    if (total == 0) {
      source.dispose();
      throw ArgumentError('The selected PDF has no pages.');
    }
    final output = sf.PdfDocument();
    for (var index = total - 1; index >= 0; index--) {
      _copyPage(source, output, index);
    }
    source.dispose();
    return _saveSyncfusion(
      output,
      'reverse_pages',
      message: 'Reversed order of $total page(s).',
    );
  }

  /// Splits a PDF into ZIP segments separated by blank pages.
  Future<PdfOperationResult> splitAtBlankPages(
    PdfPickedFile file, {
    int thresholdPercent = 96,
    double inkTolerancePercent = 0.5,
    double dpi = 100,
  }) async {
    final source = _openDocument(file);
    final total = source.pages.count;
    if (total == 0) {
      source.dispose();
      throw ArgumentError('The selected PDF has no pages.');
    }
    final images = await _loadRasterImages(file.bytes, dpi);
    final tolerance = inkTolerancePercent.clamp(0.0, 100.0) / 100.0;
    final ranges = <({int start, int end})>[];
    int? rangeStart;
    var blankCount = 0;
    for (var index = 0; index < total; index++) {
      final blank =
          index < images.length &&
          pageInkCoverage(images[index], thresholdPercent: thresholdPercent) <=
              tolerance;
      if (blank) {
        blankCount++;
        if (rangeStart != null) {
          ranges.add((start: rangeStart, end: index - 1));
          rangeStart = null;
        }
      } else {
        rangeStart ??= index;
      }
    }
    if (rangeStart != null) {
      ranges.add((start: rangeStart, end: total - 1));
    }
    if (blankCount == 0) {
      source.dispose();
      throw ArgumentError(
        'No blank separator pages were found at this tolerance.',
      );
    }
    if (ranges.isEmpty) {
      source.dispose();
      throw ArgumentError('All pages look blank at this tolerance.');
    }
    final archive = Archive();
    for (var index = 0; index < ranges.length; index++) {
      final range = ranges[index];
      final output = sf.PdfDocument();
      for (var page = range.start; page <= range.end; page++) {
        _copyPage(source, output, page);
      }
      final bytes = Uint8List.fromList(output.saveSync());
      output.dispose();
      final prefix = (index + 1).toString().padLeft(2, '0');
      final label = range.start == range.end
          ? 'page_${range.start + 1}'
          : 'pages_${range.start + 1}-${range.end + 1}';
      archive.addFile(ArchiveFile.bytes('${prefix}_$label.pdf', bytes));
    }
    source.dispose();
    final zipBytes = ZipEncoder().encodeBytes(archive);
    return _result(
      'split_blank',
      zipBytes,
      PdfOutputFormat.zip,
      message:
          'Split $total page(s) at $blankCount blank separator(s) into ${ranges.length} PDF file(s).',
    );
  }

  Future<PdfOperationResult> rotatePages(
    PdfPickedFile file, {
    required PdfPageSelection selection,
    required int degrees,
  }) async {
    final document = _openDocument(file);
    final angle = _rotationForDegrees(degrees);
    for (var index = 0; index < document.pages.count; index++) {
      if (selection.contains(index)) {
        document.pages[index].rotation = angle;
      }
    }
    return _saveSyncfusion(
      document,
      'rotate',
      message: 'Rotated selected pages by $degrees degrees.',
    );
  }

  Future<PdfOperationResult> rearrangePages(
    PdfPickedFile file,
    List<int> newOrder,
  ) async {
    final source = _openDocument(file);
    final order = newOrder
        .where((index) => index >= 0 && index < source.pages.count)
        .toList(growable: false);
    if (order.isEmpty) {
      source.dispose();
      throw ArgumentError('Enter at least one valid page number.');
    }
    final output = sf.PdfDocument();
    for (final index in order) {
      _copyPage(source, output, index);
    }
    source.dispose();
    return _saveSyncfusion(
      output,
      'rearrange',
      message: 'Saved ${order.length} page(s) in a new order.',
    );
  }

  Future<PdfOperationResult> cropPdf(
    PdfPickedFile file, {
    required Rect cropRect,
    PdfPageSelection selection = const PdfPageSelection(allPages: true),
    PdfFidelityMode mode = PdfFidelityMode.preserveStructure,
    double dpi = 180,
  }) {
    if (mode == PdfFidelityMode.rasterized) {
      return _rasterCrop(
        file,
        cropRect: cropRect,
        selection: selection,
        dpi: dpi,
      );
    }
    return _templateCrop(file, cropRect: cropRect, selection: selection);
  }

  Future<PdfOperationResult> addText({
    required PdfPickedFile file,
    required String text,
    required PdfPlacement placement,
    double fontSize = 14,
  }) async {
    final document = _openDocument(file);
    final page = document.pages[_validPage(document, placement.pageIndex)];
    page.graphics.drawString(
      text,
      sf.PdfStandardFont(sf.PdfFontFamily.helvetica, fontSize),
      brush: sf.PdfSolidBrush(sf.PdfColor(0, 0, 0)),
      bounds: placement.bounds,
    );
    return _saveSyncfusion(
      document,
      'add_text',
      message: 'Added text to page ${placement.pageIndex + 1}.',
    );
  }

  Future<PdfOperationResult> addImage({
    required PdfPickedFile file,
    required PdfPickedFile image,
    required PdfPlacement placement,
  }) async {
    final document = _openDocument(file);
    final page = document.pages[_validPage(document, placement.pageIndex)];
    page.graphics.drawImage(sf.PdfBitmap(image.bytes), placement.bounds);
    return _saveSyncfusion(
      document,
      'add_image',
      message: 'Added image to page ${placement.pageIndex + 1}.',
    );
  }

  Future<PdfOperationResult> addTextWatermark({
    required PdfPickedFile file,
    required String text,
    String layerName = 'dexor_watermark_text',
    double opacity = 0.25,
    double fontSize = 48,
  }) async {
    final document = _openDocument(file);
    final font = sf.PdfStandardFont(
      sf.PdfFontFamily.helvetica,
      fontSize,
      style: sf.PdfFontStyle.bold,
    );
    for (var index = 0; index < document.pages.count; index++) {
      final page = document.pages[index];
      final layer = page.layers.add(name: layerName);
      final state = layer.graphics.save();
      layer.graphics.setTransparency(opacity);
      layer.graphics.translateTransform(
        page.size.width / 2,
        page.size.height / 2,
      );
      layer.graphics.rotateTransform(-45);
      layer.graphics.drawString(
        text,
        font,
        brush: sf.PdfSolidBrush(sf.PdfColor(150, 150, 150)),
        bounds: const Rect.fromLTWH(-180, -36, 360, 72),
        format: sf.PdfStringFormat(alignment: sf.PdfTextAlignment.center),
      );
      layer.graphics.restore(state);
    }
    return _saveSyncfusion(
      document,
      'text_watermark',
      message: 'Added removable Dexor watermark layer.',
    );
  }

  Future<PdfOperationResult> addImageWatermark({
    required PdfPickedFile file,
    required PdfPickedFile image,
    double opacity = 0.3,
    double size = 200,
  }) async {
    final document = _openDocument(file);
    final bitmap = sf.PdfBitmap(image.bytes);
    for (var index = 0; index < document.pages.count; index++) {
      final page = document.pages[index];
      final state = page.graphics.save();
      page.graphics.setTransparency(opacity);
      page.graphics.drawImage(
        bitmap,
        Rect.fromLTWH(
          (page.size.width - size) / 2,
          (page.size.height - size) / 2,
          size,
          size,
        ),
      );
      page.graphics.restore(state);
    }
    return _saveSyncfusion(
      document,
      'image_watermark',
      message: 'Added image watermark.',
    );
  }

  Future<PdfOperationResult> addPageNumbers(
    PdfPickedFile file, {
    String format = 'Page {page} of {pages}',
    int startNumber = 1,
    bool skipFirstPage = false,
    PdfPageNumberPosition position = PdfPageNumberPosition.bottomCenter,
    double fontSize = 10,
    double margin = 25,
  }) async {
    final pattern = format.trim().isEmpty
        ? 'Page {page} of {pages}'
        : format.trim();
    final document = _openDocument(file);
    final total = document.pages.count;
    final size = fontSize.clamp(6.0, 24.0).toDouble();
    final marginValue = margin.clamp(4.0, 96.0).toDouble();
    final font = sf.PdfStandardFont(sf.PdfFontFamily.helvetica, size);
    final brush = sf.PdfSolidBrush(sf.PdfColor(100, 100, 100));
    final alignment = switch (position) {
      PdfPageNumberPosition.topLeft ||
      PdfPageNumberPosition.bottomLeft => sf.PdfTextAlignment.left,
      PdfPageNumberPosition.topRight ||
      PdfPageNumberPosition.bottomRight => sf.PdfTextAlignment.right,
      _ => sf.PdfTextAlignment.center,
    };
    var numbered = 0;
    for (var index = 0; index < total; index++) {
      if (skipFirstPage && index == 0) continue;
      final page = document.pages[index];
      final pageNumber = startNumber + index;
      final label = pattern
          .replaceAll('{page}', '$pageNumber')
          .replaceAll('{pages}', '$total')
          .replaceAll('{start}', '$startNumber')
          .replaceAll('{end}', '${startNumber + total - 1}');
      final height = size * 1.8;
      final top = position.isTop
          ? math.max(2.0, marginValue / 2)
          : math.max(2.0, page.size.height - marginValue - height);
      page.graphics.drawString(
        label,
        font,
        brush: brush,
        bounds: Rect.fromLTWH(
          marginValue,
          top,
          math.max(20.0, page.size.width - marginValue * 2),
          height,
        ),
        format: sf.PdfStringFormat(alignment: alignment),
      );
      numbered++;
    }
    return _saveSyncfusion(
      document,
      'page_numbers',
      message: 'Added page numbers to $numbered page(s).',
    );
  }

  Future<PdfOperationResult> addHeadersFooters({
    required PdfPickedFile file,
    required PdfHeaderFooterConfig config,
  }) async {
    final hasText = [
      config.headerLeft,
      config.headerCenter,
      config.headerRight,
      config.footerLeft,
      config.footerCenter,
      config.footerRight,
    ].any((text) => text.trim().isNotEmpty);
    if (!hasText) {
      throw ArgumentError('Enter at least one header or footer text.');
    }
    final document = _openDocument(file);
    final total = document.pages.count;
    final title = document.documentInformation.title.toString();
    final fallbackTitle = _fileStem(file.name);
    final margin = config.margin.clamp(4.0, 96.0).toDouble();
    final fontSize = config.fontSize.clamp(6.0, 24.0).toDouble();
    final font = sf.PdfStandardFont(sf.PdfFontFamily.helvetica, fontSize);
    final brush = sf.PdfSolidBrush(sf.PdfColor(90, 90, 90));
    final now = DateTime.now();
    final dateText =
        '${now.year}-${now.month.toString().padLeft(2, '0')}-${now.day.toString().padLeft(2, '0')}';
    String expand(String template, int pageIndex) => template
        .replaceAll('{page}', '${pageIndex + 1}')
        .replaceAll('{pages}', '$total')
        .replaceAll('{date}', dateText)
        .replaceAll(
          '{title}',
          title.trim().isEmpty ? fallbackTitle : title.trim(),
        );

    for (var index = 0; index < total; index++) {
      if (config.skipFirstPage && index == 0) continue;
      final page = document.pages[index];
      final usableWidth = math.max(40.0, page.size.width - margin * 2);
      final colWidth = usableWidth / 3;
      final headerY = math.max(2.0, margin / 2);
      final footerY = math.max(2.0, page.size.height - margin - fontSize * 1.6);
      final slots = <(String, double, double, sf.PdfTextAlignment)>[
        (config.headerLeft, margin, headerY, sf.PdfTextAlignment.left),
        (
          config.headerCenter,
          margin + colWidth,
          headerY,
          sf.PdfTextAlignment.center,
        ),
        (
          config.headerRight,
          margin + colWidth * 2,
          headerY,
          sf.PdfTextAlignment.right,
        ),
        (config.footerLeft, margin, footerY, sf.PdfTextAlignment.left),
        (
          config.footerCenter,
          margin + colWidth,
          footerY,
          sf.PdfTextAlignment.center,
        ),
        (
          config.footerRight,
          margin + colWidth * 2,
          footerY,
          sf.PdfTextAlignment.right,
        ),
      ];
      for (final (template, x, y, alignment) in slots) {
        final text = expand(template, index).trim();
        if (text.isEmpty) continue;
        page.graphics.drawString(
          text,
          font,
          brush: brush,
          bounds: Rect.fromLTWH(x, y, colWidth, fontSize * 1.6),
          format: sf.PdfStringFormat(
            alignment: alignment,
            lineAlignment: sf.PdfVerticalAlignment.middle,
          ),
        );
      }
    }
    return _saveSyncfusion(
      document,
      'headers_footers',
      message: 'Added headers/footers to $total page(s).',
    );
  }

  Future<PdfOperationResult> addStamp({
    required PdfPickedFile file,
    required String text,
    required PdfPlacement placement,
    String colorHex = 'D32F2F',
    double opacity = 0.82,
    double rotation = -8,
    double fontSize = 28,
  }) async {
    final stampText = text.trim().toUpperCase();
    if (stampText.isEmpty) {
      throw ArgumentError('Enter stamp text.');
    }
    final document = _openDocument(file);
    final page = document.pages[_validPage(document, placement.pageIndex)];
    final color = _pdfColorFromHex(colorHex, fallback: const [211, 47, 47]);
    final layer = page.layers.add(name: 'dexor_stamp');
    final graphics = layer.graphics;
    final state = graphics.save();
    graphics.setTransparency(opacity.clamp(0.05, 1.0).toDouble());
    final center = placement.bounds.center;
    graphics.translateTransform(center.dx, center.dy);
    graphics.rotateTransform(rotation);
    final local = Rect.fromCenter(
      center: Offset.zero,
      width: math.max(40.0, placement.bounds.width),
      height: math.max(24.0, placement.bounds.height),
    );
    graphics.drawRectangle(pen: sf.PdfPen(color, width: 3), bounds: local);
    graphics.drawString(
      stampText,
      sf.PdfStandardFont(
        sf.PdfFontFamily.helvetica,
        fontSize.clamp(8.0, 72.0).toDouble(),
        style: sf.PdfFontStyle.bold,
      ),
      brush: sf.PdfSolidBrush(color),
      bounds: local.deflate(6),
      format: sf.PdfStringFormat(
        alignment: sf.PdfTextAlignment.center,
        lineAlignment: sf.PdfVerticalAlignment.middle,
      ),
    );
    graphics.restore(state);
    return _saveSyncfusion(
      document,
      'stamp',
      message: 'Applied "$stampText" stamp to page ${placement.pageIndex + 1}.',
    );
  }

  Future<PdfOperationResult> annotatePdf({
    required PdfPickedFile file,
    required String note,
    required PdfPlacement placement,
    PdfAnnotationType type = PdfAnnotationType.highlight,
    Uint8List? drawingPng,
    String colorHex = 'FFEB3B',
  }) async {
    final document = _openDocument(file);
    final page = document.pages[_validPage(document, placement.pageIndex)];
    final bounds = placement.bounds;
    final color = _pdfColorFromHex(colorHex, fallback: const [255, 235, 59]);
    switch (type) {
      case PdfAnnotationType.highlight:
      case PdfAnnotationType.underline:
      case PdfAnnotationType.strikethrough:
        final markupType = switch (type) {
          PdfAnnotationType.highlight =>
            sf.PdfTextMarkupAnnotationType.highlight,
          PdfAnnotationType.underline =>
            sf.PdfTextMarkupAnnotationType.underline,
          _ => sf.PdfTextMarkupAnnotationType.strikethrough,
        };
        page.annotations.add(
          sf.PdfTextMarkupAnnotation(
            bounds,
            note,
            color,
            author: 'Dexor',
            opacity: 0.45,
            textMarkupAnnotationType: markupType,
          ),
        );
      case PdfAnnotationType.note:
        page.annotations.add(
          sf.PdfPopupAnnotation(
            bounds,
            note,
            open: true,
            author: 'Dexor',
            color: color,
            icon: sf.PdfPopupIcon.note,
          ),
        );
      case PdfAnnotationType.rectangle:
        page.annotations.add(
          sf.PdfRectangleAnnotation(
            bounds,
            note,
            color: color,
            innerColor: sf.PdfColor(0, 0, 0, 0),
            border: sf.PdfAnnotationBorder(2),
            author: 'Dexor',
          ),
        );
      case PdfAnnotationType.ellipse:
        page.annotations.add(
          sf.PdfEllipseAnnotation(
            bounds,
            note,
            color: color,
            innerColor: sf.PdfColor(0, 0, 0, 0),
            border: sf.PdfAnnotationBorder(2),
            author: 'Dexor',
          ),
        );
      case PdfAnnotationType.line:
      case PdfAnnotationType.arrow:
        page.annotations.add(
          sf.PdfLineAnnotation(
            [
              bounds.left.round(),
              bounds.top.round(),
              bounds.right.round(),
              bounds.bottom.round(),
            ],
            note,
            color: color,
            border: sf.PdfAnnotationBorder(2),
            author: 'Dexor',
            beginLineStyle: sf.PdfLineEndingStyle.butt,
            endLineStyle: type == PdfAnnotationType.arrow
                ? sf.PdfLineEndingStyle.openArrow
                : sf.PdfLineEndingStyle.none,
          ),
        );
      case PdfAnnotationType.freehand:
        if (drawingPng == null || drawingPng.isEmpty) {
          throw ArgumentError('Draw a freehand mark first.');
        }
        page.graphics.drawImage(sf.PdfBitmap(drawingPng), bounds);
    }
    return _saveSyncfusion(
      document,
      'annotate',
      message:
          'Added ${type.name} annotation to page ${placement.pageIndex + 1}.',
    );
  }

  Future<PdfOperationResult> eSignPdf({
    required PdfPickedFile file,
    required Uint8List signaturePng,
    required PdfPlacement placement,
  }) async {
    final document = _openDocument(file);
    final page = document.pages[_validPage(document, placement.pageIndex)];
    page.graphics.drawImage(sf.PdfBitmap(signaturePng), placement.bounds);
    return _saveSyncfusion(
      document,
      'esign',
      message: 'Placed visual signature on page ${placement.pageIndex + 1}.',
    );
  }

  Future<PdfOperationResult> protectPdf({
    required PdfPickedFile file,
    required String userPassword,
    String? ownerPassword,
    bool allowPrinting = true,
    bool allowCopying = false,
    bool allowEditing = false,
    bool allowAnnotations = false,
    bool allowForms = true,
    bool allowAssembling = false,
    bool allowAccessibility = false,
    bool allowFullQualityPrinting = true,
  }) async {
    if (userPassword.isEmpty &&
        (ownerPassword == null || ownerPassword.isEmpty)) {
      throw ArgumentError(
        'Enter an open password or an owner password to protect the PDF.',
      );
    }
    final document = _openDocument(file);
    document.security.algorithm = sf.PdfEncryptionAlgorithm.aesx256Bit;
    document.security.userPassword = userPassword;
    document.security.ownerPassword = ownerPassword?.isNotEmpty == true
        ? ownerPassword!
        : '${userPassword}_owner_${DateTime.now().millisecondsSinceEpoch}';
    document.security.permissions.clear();
    if (allowPrinting) {
      document.security.permissions.add(sf.PdfPermissionsFlags.print);
      if (allowFullQualityPrinting) {
        document.security.permissions.add(
          sf.PdfPermissionsFlags.fullQualityPrint,
        );
      }
    }
    if (allowCopying) {
      document.security.permissions.add(sf.PdfPermissionsFlags.copyContent);
    }
    if (allowEditing) {
      document.security.permissions.add(sf.PdfPermissionsFlags.editContent);
    }
    if (allowAnnotations) {
      document.security.permissions.add(sf.PdfPermissionsFlags.editAnnotations);
    }
    if (allowForms) {
      document.security.permissions.add(sf.PdfPermissionsFlags.fillFields);
    }
    if (allowAssembling) {
      document.security.permissions.add(
        sf.PdfPermissionsFlags.assembleDocument,
      );
    }
    if (allowAccessibility) {
      document.security.permissions.add(
        sf.PdfPermissionsFlags.accessibilityCopyContent,
      );
    }
    return _saveSyncfusion(
      document,
      'protect',
      message: 'Password protected with AES-256 and custom permissions.',
    );
  }

  Future<PdfOperationResult> unlockPdf({
    required PdfPickedFile file,
    required String password,
  }) async {
    final document = _openDocument(file, password: password);
    document.security.userPassword = '';
    document.security.ownerPassword = '';
    document.security.permissions.clear();
    return _saveSyncfusion(
      document,
      'unlock',
      message: 'Saved an unlocked copy.',
    );
  }

  Future<PdfOperationResult> redactPdf({
    required PdfPickedFile file,
    required List<PdfPlacement> areas,
    PdfFidelityMode mode = PdfFidelityMode.rasterized,
    double dpi = 200,
  }) {
    if (mode == PdfFidelityMode.rasterized) {
      return _secureRasterRedact(file, areas: areas, dpi: dpi);
    }
    return _overlayRedact(file, areas: areas);
  }

  Future<PdfOperationResult> removeWatermarkLayer({
    required PdfPickedFile file,
    String layerName = 'dexor_watermark_text',
  }) async {
    final document = _openDocument(file);
    var removed = 0;
    for (var pageIndex = 0; pageIndex < document.pages.count; pageIndex++) {
      final layers = document.pages[pageIndex].layers;
      for (var layerIndex = layers.count - 1; layerIndex >= 0; layerIndex--) {
        if (layers[layerIndex].name == layerName) {
          layers.removeAt(layerIndex);
          removed++;
        }
      }
    }
    return _saveSyncfusion(
      document,
      'remove_watermark',
      message: 'Removed $removed matching watermark layer(s).',
    );
  }

  /// Removes selected private content from a PDF before sharing.
  Future<PdfOperationResult> sanitizePdf(
    PdfPickedFile file, {
    bool removeMetadata = true,
    bool removeAnnotations = true,
    bool removeAttachments = true,
    bool removeForms = false,
    bool removeBookmarks = false,
  }) async {
    if (!removeMetadata &&
        !removeAnnotations &&
        !removeAttachments &&
        !removeForms &&
        !removeBookmarks) {
      throw ArgumentError('Select at least one item to remove.');
    }
    final document = _openDocument(file);
    var removedAnnotations = 0;
    var removedAttachments = 0;
    var removedForms = 0;
    var removedBookmarks = 0;
    if (removeAnnotations) {
      for (var pageIndex = 0; pageIndex < document.pages.count; pageIndex++) {
        final annotations = document.pages[pageIndex].annotations;
        for (var index = annotations.count - 1; index >= 0; index--) {
          try {
            final annotation = annotations[index];
            annotations.remove(annotation);
            removedAnnotations++;
          } catch (_) {
            // Skip annotations that the PDF engine cannot remove safely.
          }
        }
      }
    }
    if (removeAttachments) {
      removedAttachments = document.attachments.count;
      if (removedAttachments > 0) {
        document.attachments.clear();
      }
    }
    if (removeForms) {
      removedForms = document.form.fields.count;
      if (removedForms > 0) {
        document.form.fields.clear();
      }
    }
    if (removeBookmarks) {
      removedBookmarks = _countBookmarks(document.bookmarks);
      if (removedBookmarks > 0) {
        document.bookmarks.clear();
      }
    }
    if (removeMetadata) {
      final info = document.documentInformation;
      info.title = '';
      info.author = '';
      info.subject = '';
      info.keywords = '';
      info.creator = '';
      info.producer = '';
    }
    final actions = <String>[
      if (removeMetadata) 'metadata',
      if (removeAnnotations) '$removedAnnotations annotation(s)',
      if (removeAttachments) '$removedAttachments attachment(s)',
      if (removeForms) '$removedForms form field(s)',
      if (removeBookmarks) '$removedBookmarks bookmark(s)',
    ];
    return _saveSyncfusion(
      document,
      'sanitize',
      message: 'Sanitized PDF: removed ${actions.join(', ')}.',
    );
  }

  Future<PdfOperationResult> compressPdf(
    PdfPickedFile file, {
    PdfFidelityMode mode = PdfFidelityMode.preserveStructure,
    double dpi = 120,
    int jpegQuality = 58,
  }) {
    if (mode == PdfFidelityMode.rasterized) {
      return _rasterCompress(file, dpi: dpi, jpegQuality: jpegQuality);
    }
    final document = _openDocument(file);
    document.compressionLevel = sf.PdfCompressionLevel.best;
    return _saveSyncfusion(
      document,
      'compress',
      message: 'Applied structure-preserving PDF stream compression.',
    );
  }

  /// Compresses a PDF toward a target size in KB by tuning JPEG quality and scale.
  Future<PdfOperationResult> compressPdfToTarget(
    PdfPickedFile file, {
    int targetKB = 500,
    double dpi = 120,
  }) async {
    if (targetKB <= 0) {
      throw ArgumentError('Enter a positive target size in KB.');
    }
    final targetBytes = targetKB * 1024;
    final source = _openDocument(file);
    final count = source.pages.count;
    final sizes = <Size>[
      for (var index = 0; index < count; index++) source.pages[index].size,
    ];
    source.dispose();
    if (count == 0) {
      throw ArgumentError('The selected PDF has no pages.');
    }
    var images = await _loadRasterImages(file.bytes, dpi);
    if (images.isEmpty) {
      throw StateError('Could not rasterize any pages to compress.');
    }

    Future<Uint8List> build(List<img.Image> layers, int quality) async {
      final document = pw.Document();
      for (var index = 0; index < layers.length; index++) {
        _addImagePage(
          document,
          layers[index],
          jpegQuality: quality,
          pageSize: index < sizes.length ? sizes[index] : null,
        );
      }
      return document.save();
    }

    Uint8List? chosen;
    var chosenQuality = 10;
    var scale = 1.0;
    for (var pass = 0; pass < 7; pass++) {
      final lowest = await build(images, 10);
      if (lowest.length <= targetBytes) {
        chosen = lowest;
        chosenQuality = 10;
        var low = 10;
        var high = 92;
        while (low <= high) {
          final mid = (low + high) ~/ 2;
          final candidate = await build(images, mid);
          if (candidate.length <= targetBytes) {
            chosen = candidate;
            chosenQuality = mid;
            low = mid + 1;
          } else {
            high = mid - 1;
          }
        }
        break;
      }
      if (pass == 6) {
        chosen = lowest;
        chosenQuality = 10;
        break;
      }
      scale *= 0.8;
      images = [
        for (final image in images)
          img.copyResize(
            image,
            width: math.max(1, (image.width * 0.8).round()),
            height: math.max(1, (image.height * 0.8).round()),
            interpolation: img.Interpolation.average,
          ),
      ];
    }
    final bytes = chosen!;
    final achieved = (bytes.length / 1024).toStringAsFixed(1);
    final reached = bytes.length <= targetBytes;
    return _result(
      'compress_target',
      bytes,
      PdfOutputFormat.pdf,
      message: reached
          ? 'Compressed to $achieved KB (target $targetKB KB, quality $chosenQuality, scale ${(scale * 100).round()}%).'
          : 'Target $targetKB KB could not be reached; smallest output is $achieved KB (quality $chosenQuality, scale ${(scale * 100).round()}%).',
    );
  }

  Future<String> extractText(PdfPickedFile file) async {
    final document = _openDocument(file);
    final extractor = sf.PdfTextExtractor(document);
    final buffer = StringBuffer();
    for (var index = 0; index < document.pages.count; index++) {
      buffer.writeln('--- Page ${index + 1} ---');
      buffer.writeln(
        extractor.extractText(startPageIndex: index, endPageIndex: index),
      );
      buffer.writeln();
    }
    document.dispose();
    return buffer.toString();
  }

  Future<PdfOperationResult> pdfToTextFile(PdfPickedFile file) async {
    final text = await extractText(file);
    return _result(
      'pdf_to_text',
      Uint8List.fromList(utf8.encode(text)),
      PdfOutputFormat.txt,
      message: 'Exported PDF text.',
    );
  }

  /// Converts extracted PDF text lines into an editable Word document.
  Future<PdfOperationResult> pdfToDocx(PdfPickedFile file) async {
    final document = _openDocument(file);
    final lines = <({int page, String text, double fontSize})>[];
    try {
      final extractor = sf.PdfTextExtractor(document);
      for (final line in extractor.extractTextLines()) {
        final text = line.text.trim();
        if (text.isEmpty) continue;
        lines.add((page: line.pageIndex, text: text, fontSize: line.fontSize));
      }
      if (lines.isEmpty) {
        for (var index = 0; index < document.pages.count; index++) {
          final text = extractor
              .extractText(startPageIndex: index, endPageIndex: index)
              .trim();
          if (text.isEmpty) continue;
          for (final part in text.split(RegExp(r'\r?\n'))) {
            final trimmed = part.trim();
            if (trimmed.isNotEmpty) {
              lines.add((page: index, text: trimmed, fontSize: 12));
            }
          }
        }
      }
    } finally {
      document.dispose();
    }

    final body = StringBuffer();
    var currentPage = -1;
    for (final line in lines) {
      if (currentPage >= 0 && line.page != currentPage) {
        body.write('<w:p><w:r><w:br w:type="page"/></w:r></w:p>');
      }
      currentPage = line.page;
      final fontSize = line.fontSize <= 0 ? 12.0 : line.fontSize;
      final halfPoints = (fontSize * 2).round().clamp(12, 192);
      final bold = fontSize >= 15 ? '<w:b/>' : '';
      body.write(
        '<w:p><w:pPr><w:spacing w:after="120"/></w:pPr>'
        '<w:r><w:rPr>$bold<w:sz w:val="$halfPoints"/></w:rPr>'
        '<w:t xml:space="preserve">${_xmlEscape(line.text)}</w:t></w:r></w:p>',
      );
    }
    final documentXml =
        '<?xml version="1.0" encoding="UTF-8" standalone="yes"?>'
        '<w:document xmlns:w="http://schemas.openxmlformats.org/'
        'wordprocessingml/2006/main"><w:body>$body<w:sectPr/></w:body>'
        '</w:document>';
    final contentTypes =
        '<?xml version="1.0" encoding="UTF-8" standalone="yes"?>'
        '<Types xmlns="http://schemas.openxmlformats.org/package/2006/'
        'content-types">'
        '<Default Extension="rels" ContentType="application/'
        'vnd.openxmlformats-package.relationships+xml"/>'
        '<Default Extension="xml" ContentType="application/xml"/>'
        '<Override PartName="/word/document.xml" ContentType="application/'
        'vnd.openxmlformats-officedocument.wordprocessingml.document.main+xml"/>'
        '</Types>';
    final relationships =
        '<?xml version="1.0" encoding="UTF-8" standalone="yes"?>'
        '<Relationships xmlns="http://schemas.openxmlformats.org/package/2006/'
        'relationships">'
        '<Relationship Id="rId1" Type="http://schemas.openxmlformats.org/'
        'officeDocument/2006/relationships/officeDocument" '
        'Target="word/document.xml"/>'
        '</Relationships>';
    final archive = Archive();
    archive.addFile(
      ArchiveFile.bytes(
        '[Content_Types].xml',
        Uint8List.fromList(utf8.encode(contentTypes)),
      ),
    );
    archive.addFile(
      ArchiveFile.bytes(
        '_rels/.rels',
        Uint8List.fromList(utf8.encode(relationships)),
      ),
    );
    archive.addFile(
      ArchiveFile.bytes(
        'word/document.xml',
        Uint8List.fromList(utf8.encode(documentXml)),
      ),
    );
    return _result(
      'pdf_to_docx',
      Uint8List.fromList(ZipEncoder().encodeBytes(archive)),
      PdfOutputFormat.docx,
      message:
          'Converted ${lines.length} text line(s) to an editable Word document.',
    );
  }

  String _xmlEscape(String value) {
    return value
        .replaceAll(RegExp(r'[\x00-\x08\x0B\x0C\x0E-\x1F]'), '')
        .replaceAll('&', '&amp;')
        .replaceAll('<', '&lt;')
        .replaceAll('>', '&gt;')
        .replaceAll('"', '&quot;')
        .replaceAll("'", '&apos;');
  }

  /// Converts extracted PDF lines to Markdown with headings and lists.
  Future<PdfOperationResult> pdfToMarkdown(
    PdfPickedFile file, {
    bool includeHeadings = true,
    bool pageBreaks = true,
  }) async {
    final document = _openDocument(file);
    final extracted = <({String text, int page, double size})>[];
    try {
      final lines = sf.PdfTextExtractor(document).extractTextLines();
      for (final line in lines) {
        final text = line.text.replaceAll(RegExp(r'\s+'), ' ').trim();
        if (text.isEmpty) continue;
        extracted.add((text: text, page: line.pageIndex, size: line.fontSize));
      }
    } finally {
      document.dispose();
    }
    if (extracted.isEmpty) {
      return _result(
        'pdf_to_markdown',
        Uint8List.fromList(utf8.encode('')),
        PdfOutputFormat.md,
        message: 'No selectable text was found to convert.',
      );
    }
    final sizeWeight = <double, int>{};
    for (final line in extracted) {
      final rounded = (line.size * 2).round() / 2;
      sizeWeight[rounded] = (sizeWeight[rounded] ?? 0) + line.text.length;
    }
    double bodySize = 11;
    var bestWeight = -1;
    sizeWeight.forEach((size, weight) {
      if (weight > bestWeight) {
        bestWeight = weight;
        bodySize = size;
      }
    });
    if (bodySize <= 0) bodySize = 11;
    final headingSizes = includeHeadings
        ? (extracted
              .map((line) => (line.size * 2).round() / 2)
              .where((size) => size > bodySize * 1.15)
              .toSet()
              .toList()
            ..sort((a, b) => b.compareTo(a)))
        : <double>[];
    final markdown = StringBuffer();
    var lastLineBlank = true;
    void writeLine([String line = '']) {
      markdown.writeln(line);
      lastLineBlank = line.isEmpty;
    }

    final paragraph = <String>[];
    var inList = false;
    var currentPage = extracted.first.page;
    var hasOutputBlock = false;

    void ensureSeparator() {
      if (hasOutputBlock && !lastLineBlank) writeLine('');
    }

    void flushParagraph() {
      if (paragraph.isEmpty) return;
      final text = _escapeMarkdown(paragraph.join(' ')).trim();
      if (text.isNotEmpty) {
        ensureSeparator();
        writeLine(text);
        writeLine();
        hasOutputBlock = true;
      }
      paragraph.clear();
    }

    void closeList() {
      if (!inList) return;
      writeLine();
      inList = false;
    }

    for (final line in extracted) {
      if (line.page != currentPage) {
        flushParagraph();
        closeList();
        if (pageBreaks) {
          ensureSeparator();
          writeLine('---');
          writeLine();
          hasOutputBlock = true;
        }
        currentPage = line.page;
      }
      var isHeading = false;
      if (headingSizes.isNotEmpty && line.text.length <= 120) {
        final rounded = (line.size * 2).round() / 2;
        final headingIndex = headingSizes.indexOf(rounded);
        if (headingIndex >= 0) {
          flushParagraph();
          closeList();
          ensureSeparator();
          final level = math.min(6, headingIndex + 1);
          writeLine('${'#' * level} ${_escapeMarkdown(line.text)}');
          writeLine();
          hasOutputBlock = true;
          isHeading = true;
        }
      }
      if (isHeading) continue;
      final bullet = RegExp(r'^[•●▪◦·*-]\s+(.*)$').firstMatch(line.text);
      if (bullet != null) {
        flushParagraph();
        if (!inList) {
          ensureSeparator();
          inList = true;
        }
        writeLine('- ${_escapeMarkdown(bullet.group(1) ?? '')}');
        hasOutputBlock = true;
        continue;
      }
      final numbered = RegExp(r'^(\d+)[.)]\s+(.*)$').firstMatch(line.text);
      if (numbered != null) {
        flushParagraph();
        if (!inList) {
          ensureSeparator();
          inList = true;
        }
        writeLine(
          '${numbered.group(1)}. ${_escapeMarkdown(numbered.group(2) ?? '')}',
        );
        hasOutputBlock = true;
        continue;
      }
      closeList();
      paragraph.add(line.text);
    }
    flushParagraph();
    closeList();
    return _result(
      'pdf_to_markdown',
      Uint8List.fromList(utf8.encode('${markdown.toString().trimRight()}\n')),
      PdfOutputFormat.md,
      message: 'Converted ${extracted.length} text line(s) to Markdown.',
    );
  }

  String _escapeMarkdown(String value) {
    return value.replaceAllMapped(
      RegExp(r'([\\`*_\[\]])'),
      (match) => '\\${match.group(1)}',
    );
  }

  /// Converts rendered pages to grayscale or high-contrast black and white.
  Future<PdfOperationResult> convertToGrayscale(
    PdfPickedFile file, {
    PdfGrayscaleMode mode = PdfGrayscaleMode.grayscale,
    int threshold = 170,
    double dpi = 150,
  }) async {
    final source = _openDocument(file);
    final sizes = [
      for (var index = 0; index < source.pages.count; index++)
        source.pages[index].size,
    ];
    source.dispose();
    final images = await _loadRasterImages(file.bytes, dpi);
    if (images.isEmpty) {
      throw StateError('The selected PDF has no pages to convert.');
    }
    final document = pw.Document();
    for (var index = 0; index < images.length; index++) {
      final processed = convertImageColor(
        images[index],
        mode,
        threshold: threshold,
      );
      _addImagePage(
        document,
        processed,
        jpegQuality: 88,
        pageSize: index < sizes.length ? sizes[index] : null,
      );
    }
    return _result(
      'grayscale',
      await document.save(),
      PdfOutputFormat.pdf,
      message:
          'Converted ${images.length} page(s) to ${mode == PdfGrayscaleMode.grayscale ? 'grayscale' : 'black & white'}.',
    );
  }

  /// Trims blank margins from rendered page images.
  Future<PdfOperationResult> trimMargins(
    PdfPickedFile file, {
    int thresholdPercent = 96,
    double padding = 12,
    double dpi = 150,
  }) async {
    final source = _openDocument(file);
    final sizes = [
      for (var index = 0; index < source.pages.count; index++)
        source.pages[index].size,
    ];
    source.dispose();
    final images = await _loadRasterImages(file.bytes, dpi);
    if (images.isEmpty) {
      throw StateError('The selected PDF has no pages to trim.');
    }
    final document = pw.Document();
    var trimmedPages = 0;
    for (var index = 0; index < images.length; index++) {
      final image = images[index];
      final pageSize = index < sizes.length
          ? sizes[index]
          : Size(image.width.toDouble(), image.height.toDouble());
      final paddingPixels =
          (padding * image.width / math.max(1.0, pageSize.width)).round();
      final cropped = trimImageMargins(
        image,
        thresholdPercent: thresholdPercent,
        paddingPixels: math.max(0, paddingPixels),
      );
      if (cropped.width != image.width || cropped.height != image.height) {
        trimmedPages++;
      }
      final physicalSize = Size(
        pageSize.width * cropped.width / image.width,
        pageSize.height * cropped.height / image.height,
      );
      _addImagePage(document, cropped, jpegQuality: 88, pageSize: physicalSize);
    }
    return _result(
      'trim_margins',
      await document.save(),
      PdfOutputFormat.pdf,
      message:
          'Trimmed blank margins on $trimmedPages of ${images.length} page(s).',
    );
  }

  /// Returns a cropped copy of [image] containing only non-blank content.
  img.Image trimImageMargins(
    img.Image image, {
    int thresholdPercent = 96,
    int paddingPixels = 0,
  }) {
    final threshold = thresholdPercent.clamp(0, 100) / 100.0 * 255.0;
    var minX = image.width;
    var minY = image.height;
    var maxX = -1;
    var maxY = -1;
    for (var y = 0; y < image.height; y++) {
      for (var x = 0; x < image.width; x++) {
        final pixel = image.getPixel(x, y);
        if (pixel.a < 16) continue;
        final luminance = 0.299 * pixel.r + 0.587 * pixel.g + 0.114 * pixel.b;
        if (luminance >= threshold) continue;
        if (x < minX) minX = x;
        if (x > maxX) maxX = x;
        if (y < minY) minY = y;
        if (y > maxY) maxY = y;
      }
    }
    if (maxX < minX || maxY < minY) return image;
    final pad = math.max(0, paddingPixels);
    final left = math.max(0, minX - pad);
    final top = math.max(0, minY - pad);
    final right = math.min(image.width - 1, maxX + pad);
    final bottom = math.min(image.height - 1, maxY + pad);
    return img.copyCrop(
      image,
      x: left,
      y: top,
      width: right - left + 1,
      height: bottom - top + 1,
    );
  }

  /// Converts [image] pixels to grayscale or pure black and white.
  img.Image convertImageColor(
    img.Image image,
    PdfGrayscaleMode mode, {
    int threshold = 170,
  }) {
    final cutoff = threshold.clamp(0, 255);
    final output = img.Image(width: image.width, height: image.height);
    for (var y = 0; y < image.height; y++) {
      for (var x = 0; x < image.width; x++) {
        final pixel = image.getPixel(x, y);
        final luminance = (0.299 * pixel.r + 0.587 * pixel.g + 0.114 * pixel.b)
            .round()
            .clamp(0, 255);
        final value = mode == PdfGrayscaleMode.blackAndWhite
            ? (luminance >= cutoff ? 255 : 0)
            : luminance;
        output.setPixelRgb(x, y, value, value, value);
      }
    }
    return output;
  }

  Future<PdfOperationResult> pdfToImages(
    PdfPickedFile file, {
    PdfOutputFormat format = PdfOutputFormat.png,
    double dpi = 150,
  }) async {
    final images = <PdfOperationResult>[];
    var page = 0;
    await for (final raster in Printing.raster(file.bytes, dpi: dpi)) {
      images.add(
        await _imageResultFromRaster(
          raster,
          operation: 'page_${page + 1}',
          format: format,
          jpegQuality: 90,
        ),
      );
      page++;
    }
    return _zipResults(
      images,
      'pdf_images',
      message: 'Rendered $page page image(s).',
    );
  }

  Future<PdfOperationResult> extractImages(
    PdfPickedFile file, {
    double dpi = 200,
  }) {
    return pdfToImages(file, format: PdfOutputFormat.png, dpi: dpi);
  }

  Future<PdfOperationResult> imagesToPdf(
    List<PdfPickedFile> images, {
    PdfScanPageSize pageSize = PdfScanPageSize.fitImage,
    int jpegQuality = 90,
  }) async {
    if (images.isEmpty) {
      throw ArgumentError('Select at least one image.');
    }
    final document = pw.Document();
    var addedPages = 0;
    for (final imageFile in images) {
      final decoded = img.decodeImage(imageFile.bytes);
      if (decoded == null) continue;
      final bytes = pageSize == PdfScanPageSize.fitImage
          ? Uint8List.fromList(img.encodePng(decoded))
          : Uint8List.fromList(img.encodeJpg(decoded, quality: jpegQuality));
      final pdfImage = pw.MemoryImage(bytes);
      if (pageSize == PdfScanPageSize.fitImage) {
        document.addPage(
          pw.Page(
            pageFormat: pdf.PdfPageFormat(
              decoded.width.toDouble(),
              decoded.height.toDouble(),
            ),
            margin: pw.EdgeInsets.zero,
            build: (_) => pw.FullPage(
              ignoreMargins: true,
              child: pw.Image(pdfImage, fit: pw.BoxFit.contain),
            ),
          ),
        );
      } else {
        final format = pageSize == PdfScanPageSize.letter
            ? pdf.PdfPageFormat.letter
            : pdf.PdfPageFormat.a4;
        document.addPage(
          pw.Page(
            pageFormat: format,
            margin: const pw.EdgeInsets.all(18),
            build: (_) =>
                pw.Center(child: pw.Image(pdfImage, fit: pw.BoxFit.contain)),
          ),
        );
      }
      addedPages++;
    }
    if (addedPages == 0) {
      throw ArgumentError('Could not decode any of the selected images.');
    }
    return _result(
      'images_to_pdf',
      await document.save(),
      PdfOutputFormat.pdf,
      message: 'Created a PDF from $addedPages image(s).',
    );
  }

  Future<PdfOperationResult> imagesToZip(
    List<PdfPickedFile> images, {
    String operation = 'scan_pages',
  }) async {
    if (images.isEmpty) throw ArgumentError('No images to save.');
    final archive = Archive();
    for (var index = 0; index < images.length; index++) {
      final image = images[index];
      final name = image.name.trim().isEmpty
          ? 'page_${index + 1}.jpg'
          : image.name;
      archive.addFile(ArchiveFile.bytes(name, image.bytes));
    }
    final bytes = ZipEncoder().encodeBytes(archive);
    return _result(
      operation,
      bytes,
      PdfOutputFormat.zip,
      message: 'Bundled ${images.length} page image(s).',
    );
  }

  Future<String> ocrPdf(
    PdfPickedFile file, {
    double dpi = 200,
    PdfOcrScript script = PdfOcrScript.latin,
  }) async {
    final recognizer = TextRecognizer(script: _mlkitScript(script));
    final tempDir = await getTemporaryDirectory();
    final buffer = StringBuffer();
    var page = 0;
    try {
      await for (final raster in Printing.raster(file.bytes, dpi: dpi)) {
        final imageFile = File(
          '${tempDir.path}/dexor_ocr_${DateTime.now().microsecondsSinceEpoch}_$page.png',
        );
        await imageFile.writeAsBytes(await raster.toPng(), flush: true);
        final result = await recognizer.processImage(
          InputImage.fromFile(imageFile),
        );
        buffer.writeln('=== Page ${page + 1} ===');
        buffer.writeln(result.text);
        buffer.writeln();
        if (await imageFile.exists()) {
          await imageFile.delete();
        }
        page++;
      }
    } finally {
      await recognizer.close();
    }
    return buffer.toString();
  }

  Future<String> ocrImage(
    PdfPickedFile image, {
    PdfOcrScript script = PdfOcrScript.latin,
  }) async {
    final recognizer = TextRecognizer(script: _mlkitScript(script));
    final tempDir = await getTemporaryDirectory();
    final tempFile = File(
      '${tempDir.path}/dexor_ocr_image_${DateTime.now().microsecondsSinceEpoch}_${image.name}',
    );
    try {
      await tempFile.writeAsBytes(image.bytes, flush: true);
      final result = await recognizer.processImage(
        InputImage.fromFile(tempFile),
      );
      return result.text;
    } finally {
      await recognizer.close();
      if (await tempFile.exists()) {
        await tempFile.delete();
      }
    }
  }

  /// Builds a searchable PDF from page images and OCR line boxes.
  ///
  /// Each OCR line is placed as an invisible text layer over the page image so
  /// text can be selected, searched, and copied while preserving the scan.
  Future<PdfOperationResult> buildSearchablePdf(
    List<PdfSearchablePage> pages, {
    PdfScanPageSize pageSize = PdfScanPageSize.a4,
    int jpegQuality = 88,
    double? dpi,
  }) async {
    if (pages.isEmpty) {
      throw ArgumentError('No pages were provided for the searchable PDF.');
    }
    final document = pw.Document();
    var addedPages = 0;
    var addedLines = 0;
    for (final page in pages) {
      final decoded = img.decodeImage(page.image.bytes);
      if (decoded == null) continue;
      final imageBytes = Uint8List.fromList(
        img.encodeJpg(decoded, quality: jpegQuality.clamp(30, 100)),
      );
      final pdfImage = pw.MemoryImage(imageBytes);

      late final pdf.PdfPageFormat format;
      double imageLeft = 0;
      double imageTop = 0;
      late final double imageWidth;
      late final double imageHeight;
      if (pageSize == PdfScanPageSize.fitImage) {
        final factor = dpi == null ? 1.0 : 72.0 / dpi;
        imageWidth = decoded.width * factor;
        imageHeight = decoded.height * factor;
        format = pdf.PdfPageFormat(imageWidth, imageHeight);
      } else {
        final baseFormat = pageSize == PdfScanPageSize.letter
            ? pdf.PdfPageFormat.letter
            : pdf.PdfPageFormat.a4;
        const margin = 18.0;
        final availWidth = baseFormat.width - margin * 2;
        final availHeight = baseFormat.height - margin * 2;
        final scale = math.min(
          availWidth / decoded.width,
          availHeight / decoded.height,
        );
        imageWidth = decoded.width * scale;
        imageHeight = decoded.height * scale;
        imageLeft = margin + (availWidth - imageWidth) / 2;
        imageTop = margin + (availHeight - imageHeight) / 2;
        format = baseFormat;
      }
      final scaleX = imageWidth / decoded.width;
      final scaleY = imageHeight / decoded.height;
      final placedLines = <_SearchableOcrLine>[];
      for (final line in page.lines) {
        final text = line.text.trim();
        if (text.isEmpty) continue;
        final bounds = line.bounds;
        if (bounds.width <= 0 || bounds.height <= 0) continue;
        final left =
            imageLeft +
            bounds.left.clamp(0.0, decoded.width.toDouble()) * scaleX;
        final top =
            imageTop +
            bounds.top.clamp(0.0, decoded.height.toDouble()) * scaleY;
        final width = math.max(4.0, bounds.width * scaleX);
        final height = math.max(4.0, bounds.height * scaleY);
        final fitFont = width / math.max(1, text.length) / 0.48;
        final fontSize = math.max(4.0, math.min(height * 0.82, fitFont));
        placedLines.add(
          _SearchableOcrLine(
            text: text,
            left: left,
            top: top,
            width: width,
            height: height,
            fontSize: fontSize,
          ),
        );
        addedLines++;
      }
      document.addPage(
        pw.Page(
          pageFormat: format,
          margin: pw.EdgeInsets.zero,
          build: (context) {
            final font = pdf.PdfFont.helvetica(context.document);
            return pw.Stack(
              children: [
                pw.Positioned(
                  left: imageLeft,
                  top: imageTop,
                  child: pw.SizedBox(
                    width: imageWidth,
                    height: imageHeight,
                    child: pw.Image(pdfImage, fit: pw.BoxFit.fill),
                  ),
                ),
                for (final line in placedLines)
                  pw.Positioned(
                    left: line.left,
                    top: line.top,
                    child: pw.CustomPaint(
                      size: pdf.PdfPoint(line.width, line.height),
                      painter: (canvas, size) {
                        canvas.drawString(
                          font,
                          line.fontSize,
                          line.text,
                          0,
                          size.y * 0.22,
                          mode: pdf.PdfTextRenderingMode.invisible,
                        );
                      },
                    ),
                  ),
              ],
            );
          },
        ),
      );
      addedPages++;
    }
    if (addedPages == 0) {
      throw ArgumentError('Could not decode any of the selected images.');
    }
    return _result(
      'searchable_ocr',
      await document.save(),
      PdfOutputFormat.pdf,
      message:
          'Created searchable PDF for $addedPages page(s) with $addedLines OCR line(s).',
    );
  }

  /// Runs on-device OCR on an image and returns a searchable PDF.
  Future<PdfOperationResult> ocrImageToSearchablePdf(
    PdfPickedFile image, {
    PdfScanPageSize pageSize = PdfScanPageSize.a4,
    int jpegQuality = 88,
    PdfOcrScript script = PdfOcrScript.latin,
  }) async {
    final lines = await _ocrLinesForImage(image, script);
    return buildSearchablePdf(
      [PdfSearchablePage(image: image, lines: lines)],
      pageSize: pageSize,
      jpegQuality: jpegQuality,
    );
  }

  /// Runs on-device OCR on multiple images and returns one searchable PDF.
  Future<PdfOperationResult> ocrImagesToSearchablePdf(
    List<PdfPickedFile> images, {
    PdfScanPageSize pageSize = PdfScanPageSize.a4,
    int jpegQuality = 88,
    PdfOcrScript script = PdfOcrScript.latin,
  }) async {
    if (images.isEmpty) throw ArgumentError('Select at least one image.');
    final recognizer = TextRecognizer(script: _mlkitScript(script));
    final tempDir = await getTemporaryDirectory();
    final pages = <PdfSearchablePage>[];
    final stamp = DateTime.now().microsecondsSinceEpoch;
    try {
      for (var index = 0; index < images.length; index++) {
        final image = images[index];
        final tempFile = File(
          '${tempDir.path}/dexor_search_ocr_${stamp}_$index${_imageExtension(image)}',
        );
        try {
          await tempFile.writeAsBytes(image.bytes, flush: true);
          final result = await recognizer.processImage(
            InputImage.fromFile(tempFile),
          );
          pages.add(
            PdfSearchablePage(
              image: image,
              lines: _linesFromRecognizedText(result),
            ),
          );
        } finally {
          if (await tempFile.exists()) await tempFile.delete();
        }
      }
    } finally {
      await recognizer.close();
    }
    return buildSearchablePdf(
      pages,
      pageSize: pageSize,
      jpegQuality: jpegQuality,
    );
  }

  /// Rasterizes a PDF, runs on-device OCR, and rebuilds it as a searchable PDF.
  Future<PdfOperationResult> ocrPdfToSearchablePdf(
    PdfPickedFile file, {
    double dpi = 200,
    int jpegQuality = 88,
    PdfOcrScript script = PdfOcrScript.latin,
  }) async {
    final recognizer = TextRecognizer(script: _mlkitScript(script));
    final tempDir = await getTemporaryDirectory();
    final pages = <PdfSearchablePage>[];
    final stamp = DateTime.now().microsecondsSinceEpoch;
    var page = 0;
    try {
      await for (final raster in Printing.raster(file.bytes, dpi: dpi)) {
        final png = await raster.toPng();
        final tempFile = File(
          '${tempDir.path}/dexor_search_ocr_${stamp}_$page.png',
        );
        try {
          await tempFile.writeAsBytes(png, flush: true);
          final result = await recognizer.processImage(
            InputImage.fromFile(tempFile),
          );
          pages.add(
            PdfSearchablePage(
              image: PdfPickedFile(
                name: 'ocr_page_${page + 1}.png',
                bytes: png,
              ),
              lines: _linesFromRecognizedText(result),
            ),
          );
        } finally {
          if (await tempFile.exists()) await tempFile.delete();
        }
        page++;
      }
    } finally {
      await recognizer.close();
    }
    if (pages.isEmpty) {
      throw ArgumentError('Could not rasterize any pages from the PDF.');
    }
    return buildSearchablePdf(
      pages,
      pageSize: PdfScanPageSize.fitImage,
      jpegQuality: jpegQuality,
      dpi: dpi,
    );
  }

  Future<List<PdfOcrTextLine>> _ocrLinesForImage(
    PdfPickedFile image,
    PdfOcrScript script,
  ) async {
    final recognizer = TextRecognizer(script: _mlkitScript(script));
    final tempDir = await getTemporaryDirectory();
    final tempFile = File(
      '${tempDir.path}/dexor_ocr_lines_${DateTime.now().microsecondsSinceEpoch}${_imageExtension(image)}',
    );
    try {
      await tempFile.writeAsBytes(image.bytes, flush: true);
      final result = await recognizer.processImage(
        InputImage.fromFile(tempFile),
      );
      return _linesFromRecognizedText(result);
    } finally {
      await recognizer.close();
      if (await tempFile.exists()) await tempFile.delete();
    }
  }

  TextRecognitionScript _mlkitScript(PdfOcrScript script) {
    return switch (script) {
      PdfOcrScript.latin => TextRecognitionScript.latin,
      PdfOcrScript.devanagari => TextRecognitionScript.devanagiri,
      PdfOcrScript.chinese => TextRecognitionScript.chinese,
      PdfOcrScript.japanese => TextRecognitionScript.japanese,
      PdfOcrScript.korean => TextRecognitionScript.korean,
    };
  }

  String _imageExtension(PdfPickedFile image) {
    final bytes = image.bytes;
    if (bytes.length >= 4 &&
        bytes[0] == 0x89 &&
        bytes[1] == 0x50 &&
        bytes[2] == 0x4E &&
        bytes[3] == 0x47) {
      return '.png';
    }
    if (bytes.length >= 2 && bytes[0] == 0xFF && bytes[1] == 0xD8) {
      return '.jpg';
    }
    final dot = image.name.lastIndexOf('.');
    if (dot >= 0 && dot < image.name.length - 1) {
      return image.name.substring(dot).toLowerCase();
    }
    return '.png';
  }

  List<PdfOcrTextLine> _linesFromRecognizedText(RecognizedText result) {
    final lines = <PdfOcrTextLine>[];
    for (final block in result.blocks) {
      for (final line in block.lines) {
        final text = line.text.trim();
        final box = line.boundingBox;
        if (text.isEmpty || box.width <= 0 || box.height <= 0) continue;
        lines.add(PdfOcrTextLine(text: text, bounds: box));
      }
    }
    return lines;
  }

  List<PdfFormFieldInfo> listFormFields(
    PdfPickedFile file, {
    String? password,
  }) {
    final document = _openDocument(file, password: password);
    final fields = <PdfFormFieldInfo>[];
    for (var index = 0; index < document.form.fields.count; index++) {
      final field = document.form.fields[index];
      fields.add(
        PdfFormFieldInfo(
          name: field.name ?? 'field_$index',
          type: _fieldType(field),
          value: _fieldValue(field),
          options: _fieldOptions(field),
        ),
      );
    }
    document.dispose();
    return fields;
  }

  Future<PdfOperationResult> fillForm({
    required PdfPickedFile file,
    required Map<String, String> values,
    bool flattenAfterFill = true,
  }) async {
    final document = _openDocument(file);
    for (var index = 0; index < document.form.fields.count; index++) {
      final field = document.form.fields[index];
      final name = field.name;
      if (name == null || !values.containsKey(name)) continue;
      _setFieldValue(field, values[name] ?? '');
    }
    if (flattenAfterFill) {
      document.form.flattenAllFields();
    }
    return _saveSyncfusion(
      document,
      'fill_form',
      message: 'Filled ${values.length} form value(s).',
    );
  }

  /// Exports form field metadata and values as JSON or CSV.
  Future<PdfOperationResult> exportFormData(
    PdfPickedFile file, {
    bool csv = false,
  }) async {
    final fields = listFormFields(file);
    if (csv) {
      final buffer = StringBuffer('name,type,value,options\n');
      for (final field in fields) {
        buffer.writeln(
          [
            field.name,
            field.type,
            field.value,
            field.options.join('|'),
          ].map(_csvCell).join(','),
        );
      }
      return _result(
        'form_data',
        Uint8List.fromList(utf8.encode(buffer.toString())),
        PdfOutputFormat.csv,
        message: 'Exported ${fields.length} form field(s) to CSV.',
      );
    }
    final payload = [
      for (final field in fields)
        {
          'name': field.name,
          'type': field.type,
          'value': field.value,
          'options': field.options,
        },
    ];
    final text = const JsonEncoder.withIndent('  ').convert(payload);
    return _result(
      'form_data',
      Uint8List.fromList(utf8.encode(text)),
      PdfOutputFormat.json,
      message: 'Exported ${fields.length} form field(s) to JSON.',
    );
  }

  /// Imports form field values from JSON text and fills matching fields.
  Future<PdfOperationResult> importFormData(
    PdfPickedFile file, {
    required String jsonText,
    bool flattenAfterFill = false,
  }) async {
    final trimmed = jsonText.trim();
    if (trimmed.isEmpty) throw ArgumentError('Paste or select form JSON data.');
    dynamic decoded;
    try {
      decoded = json.decode(trimmed);
    } catch (error) {
      throw ArgumentError('Invalid JSON: $error');
    }
    final values = <String, String>{};
    void addValue(String name, dynamic value) {
      if (name.trim().isEmpty || value == null) return;
      values[name.trim()] = _formValueToString(value);
    }

    if (decoded is Map) {
      if (decoded['fields'] is List) {
        decoded = decoded['fields'];
      } else {
        decoded.forEach((key, value) {
          if (value is Map && value.containsKey('value')) {
            addValue(key.toString(), value['value']);
          } else {
            addValue(key.toString(), value);
          }
        });
      }
    }
    if (decoded is List) {
      for (final item in decoded) {
        if (item is Map && item['name'] != null) {
          addValue(item['name'].toString(), item['value']);
        }
      }
    }
    if (values.isEmpty) {
      throw ArgumentError('No form field values were found in the JSON data.');
    }
    final result = await fillForm(
      file: file,
      values: values,
      flattenAfterFill: flattenAfterFill,
    );
    return PdfOperationResult(
      name: result.name,
      bytes: result.bytes,
      format: result.format,
      message: 'Imported ${values.length} form field value(s).',
    );
  }

  String _formValueToString(dynamic value) {
    if (value is List) return value.map((item) => item.toString()).join(', ');
    return value.toString();
  }

  String _csvCell(String value) {
    if (value.contains(',') ||
        value.contains('"') ||
        value.contains('\n') ||
        value.contains('\r')) {
      return '"${value.replaceAll('"', '""')}"';
    }
    return value;
  }

  PdfMetadata readMetadata(PdfPickedFile file) {
    final document = _openDocument(file);
    final info = document.documentInformation;
    final metadata = PdfMetadata(
      title: info.title,
      author: info.author,
      subject: info.subject,
      keywords: info.keywords,
      creator: info.creator,
    );
    document.dispose();
    return metadata;
  }

  Future<PdfOperationResult> editMetadata({
    required PdfPickedFile file,
    required PdfMetadata metadata,
  }) async {
    final document = _openDocument(file);
    final info = document.documentInformation;
    info.title = metadata.title;
    info.author = metadata.author;
    info.subject = metadata.subject;
    info.keywords = metadata.keywords;
    info.creator = metadata.creator;
    return _saveSyncfusion(
      document,
      'metadata',
      message: 'Updated PDF metadata.',
    );
  }

  /// Builds a local text report describing PDF structure and security.
  Future<PdfOperationResult> inspectPdf(
    PdfPickedFile file, {
    String password = '',
  }) async {
    final trimmedPassword = password.trim();
    final document = _openDocument(
      file,
      password: trimmedPassword.isEmpty ? null : trimmedPassword,
    );
    try {
      final report = StringBuffer();
      final pages = document.pages.count;
      report.writeln('PDF Inspection Report');
      report.writeln('======================');
      report.writeln('File: ${file.name}');
      report.writeln('Size: ${file.size} bytes');
      report.writeln('Pages: $pages');

      final sizeCounts = <String, int>{};
      for (var index = 0; index < pages; index++) {
        final size = document.pages[index].size;
        final key =
            '${size.width.toStringAsFixed(1)} x ${size.height.toStringAsFixed(1)} pt';
        sizeCounts[key] = (sizeCounts[key] ?? 0) + 1;
      }
      if (sizeCounts.isNotEmpty) {
        report.writeln(
          'Page sizes: ${sizeCounts.entries.map((entry) => '${entry.value} x ${entry.key}').join(', ')}',
        );
      }

      final raw = latin1.decode(file.bytes, allowInvalid: true);
      final encrypted = RegExp(r'/Encrypt\b').hasMatch(raw);
      report.writeln('Encryption: ${encrypted ? 'Encrypted' : 'Not detected'}');
      if (encrypted) {
        try {
          report.writeln(
            'Encryption algorithm: ${document.security.algorithm.name}',
          );
          final flags = <String>[];
          document.security.permissions.forEach((flag) {
            if (flag != sf.PdfPermissionsFlags.none) {
              flags.add(flag.name);
            }
          });
          report.writeln(
            'Permissions: ${flags.isEmpty ? 'none' : flags.join(', ')}',
          );
        } catch (_) {
          report.writeln('Encryption details: unavailable');
        }
      }

      final info = document.documentInformation;
      report.writeln();
      report.writeln('Metadata');
      report.writeln('--------');
      report.writeln('Title: ${info.title.isEmpty ? '(none)' : info.title}');
      report.writeln('Author: ${info.author.isEmpty ? '(none)' : info.author}');
      report.writeln(
        'Subject: ${info.subject.isEmpty ? '(none)' : info.subject}',
      );
      report.writeln(
        'Keywords: ${info.keywords.isEmpty ? '(none)' : info.keywords}',
      );
      report.writeln(
        'Creator: ${info.creator.isEmpty ? '(none)' : info.creator}',
      );
      report.writeln(
        'Producer: ${info.producer.isEmpty ? '(none)' : info.producer}',
      );

      var annotationCount = 0;
      final annotationTypes = <String, int>{};
      for (var pageIndex = 0; pageIndex < pages; pageIndex++) {
        final annotations = document.pages[pageIndex].annotations;
        for (var index = 0; index < annotations.count; index++) {
          final type = _annotationType(annotations[index]);
          annotationTypes[type] = (annotationTypes[type] ?? 0) + 1;
          annotationCount++;
        }
      }
      final bookmarkCount = _countBookmarks(document.bookmarks);
      final attachmentCount = document.attachments.count;
      final fieldCount = document.form.fields.count;

      report.writeln();
      report.writeln('Structure');
      report.writeln('---------');
      report.writeln(
        'Annotations: $annotationCount${annotationTypes.isEmpty ? '' : ' (${annotationTypes.entries.map((entry) => '${entry.key}: ${entry.value}').join(', ')})'}',
      );
      report.writeln('Bookmarks: $bookmarkCount');
      report.writeln('Attachments: $attachmentCount');
      report.writeln('Form fields: $fieldCount');
      if (fieldCount > 0) {
        report.writeln();
        report.writeln('Form fields');
        report.writeln('-----------');
        for (var index = 0; index < fieldCount; index++) {
          final field = document.form.fields[index];
          final value = _fieldValue(field);
          report.writeln(
            '- ${field.name ?? 'field_$index'} (${_fieldType(field)}): ${value.isEmpty ? '(empty)' : value}',
          );
        }
      }
      try {
        final text = sf.PdfTextExtractor(document).extractText();
        final words = RegExp(r'\S+').allMatches(text).length;
        report.writeln();
        report.writeln('Text');
        report.writeln('----');
        report.writeln('Characters: ${text.length}');
        report.writeln('Words: $words');
      } catch (_) {
        report.writeln('Text: unavailable');
      }
      return _result(
        'inspection_report',
        Uint8List.fromList(utf8.encode(report.toString())),
        PdfOutputFormat.txt,
        message: 'Generated PDF inspection report.',
      );
    } finally {
      document.dispose();
    }
  }

  int _countBookmarks(sf.PdfBookmarkBase parent) {
    var total = 0;
    for (var index = 0; index < parent.count; index++) {
      final bookmark = parent[index];
      total += 1 + _countBookmarks(bookmark);
    }
    return total;
  }

  Future<PdfOperationResult> comparePdfs(
    PdfPickedFile first,
    PdfPickedFile second, {
    double dpi = 150,
  }) async {
    final diffs = <PdfOperationResult>[];
    var page = 0;
    await for (final rasterA in Printing.raster(first.bytes, dpi: dpi)) {
      img.Image? imageB;
      await for (final rasterB in Printing.raster(
        second.bytes,
        pages: [page],
        dpi: dpi,
      )) {
        imageB = await _decodeRaster(rasterB);
        break;
      }
      final imageA = await _decodeRaster(rasterA);
      final diff = _diffImages(imageA, imageB);
      diffs.add(
        _result(
          'diff_page_${page + 1}',
          Uint8List.fromList(img.encodePng(diff)),
          PdfOutputFormat.png,
        ),
      );
      page++;
    }
    return _zipResults(
      diffs,
      'compare',
      message: 'Generated $page visual diff page(s).',
    );
  }

  Future<PdfOperationResult> flattenPdf(PdfPickedFile file) async {
    final document = _openDocument(file);
    document.form.flattenAllFields();
    for (var index = 0; index < document.pages.count; index++) {
      document.pages[index].annotations.flattenAllAnnotations();
    }
    return _saveSyncfusion(
      document,
      'flatten',
      message: 'Flattened forms and annotations.',
    );
  }

  /// Flattens form fields while preserving annotations as editable markup.
  Future<PdfOperationResult> flattenForms(PdfPickedFile file) async {
    final document = _openDocument(file);
    final count = document.form.fields.count;
    if (count > 0) {
      document.form.flattenAllFields();
    }
    return _saveSyncfusion(
      document,
      'flatten_forms',
      message: count == 0
          ? 'No form fields were found to flatten.'
          : 'Flattened $count form field(s); annotations were left editable.',
    );
  }

  Future<PdfOperationResult> flattenAnnotations(PdfPickedFile file) async {
    final document = _openDocument(file);
    final noteFont = sf.PdfStandardFont(sf.PdfFontFamily.helvetica, 8);
    var count = 0;
    for (var index = 0; index < document.pages.count; index++) {
      final page = document.pages[index];
      final annotations = page.annotations;
      count += annotations.count;
      for (var i = annotations.count - 1; i >= 0; i--) {
        final annotation = annotations[i];
        _flattenAnnotationVisual(page, annotation, noteFont);
        annotations.remove(annotation);
      }
    }
    return _saveSyncfusion(
      document,
      'flatten_annotations',
      message:
          'Flattened $count annotation(s); form fields were left editable.',
    );
  }

  void _flattenAnnotationVisual(
    sf.PdfPage page,
    sf.PdfAnnotation annotation,
    sf.PdfStandardFont noteFont,
  ) {
    final graphics = page.graphics;
    if (annotation is sf.PdfPopupAnnotation) {
      final bounds = annotation.bounds;
      graphics.drawRectangle(
        brush: sf.PdfSolidBrush(sf.PdfColor(255, 249, 196)),
        pen: sf.PdfPen(sf.PdfColor(180, 160, 0), width: 1),
        bounds: bounds,
      );
      final noteText = annotation.text.trim();
      if (noteText.isNotEmpty) {
        graphics.drawString(
          noteText,
          noteFont,
          brush: sf.PdfSolidBrush(sf.PdfColor(50, 50, 50)),
          bounds: Rect.fromLTWH(
            bounds.left + 3,
            bounds.top + 3,
            math.max(4.0, bounds.width - 6),
            math.max(4.0, bounds.height - 6),
          ),
          format: sf.PdfStringFormat(
            lineAlignment: sf.PdfVerticalAlignment.middle,
          ),
        );
      }
      return;
    }
    if (annotation is sf.PdfTextMarkupAnnotation) {
      final color = annotation.color;
      final paintColor = sf.PdfColor(color.r, color.g, color.b);
      final rects = annotation.boundsCollection.isEmpty
          ? <Rect>[annotation.bounds]
          : annotation.boundsCollection;
      final type = annotation.textMarkupAnnotationType;
      for (final bounds in rects) {
        if (type == sf.PdfTextMarkupAnnotationType.highlight) {
          final state = graphics.save();
          graphics.setTransparency(0.45);
          graphics.drawRectangle(
            brush: sf.PdfSolidBrush(paintColor),
            bounds: bounds,
          );
          graphics.restore(state);
        } else if (type == sf.PdfTextMarkupAnnotationType.underline) {
          graphics.drawLine(
            sf.PdfPen(paintColor, width: 1.5),
            Offset(bounds.left, bounds.bottom),
            Offset(bounds.right, bounds.bottom),
          );
        } else if (type == sf.PdfTextMarkupAnnotationType.strikethrough) {
          graphics.drawLine(
            sf.PdfPen(paintColor, width: 1.5),
            Offset(bounds.left, bounds.center.dy),
            Offset(bounds.right, bounds.center.dy),
          );
        } else {
          graphics.drawLine(
            sf.PdfPen(paintColor, width: 1),
            Offset(bounds.left, bounds.bottom + 2),
            Offset(bounds.right, bounds.bottom + 2),
          );
        }
      }
      return;
    }
    if (annotation is sf.PdfRectangleAnnotation) {
      final color = annotation.color;
      graphics.drawRectangle(
        pen: sf.PdfPen(
          sf.PdfColor(color.r, color.g, color.b),
          width: annotation.border.width <= 0 ? 2 : annotation.border.width,
        ),
        bounds: annotation.bounds,
      );
      return;
    }
    if (annotation is sf.PdfEllipseAnnotation) {
      final color = annotation.color;
      graphics.drawEllipse(
        annotation.bounds,
        pen: sf.PdfPen(
          sf.PdfColor(color.r, color.g, color.b),
          width: annotation.border.width <= 0 ? 2 : annotation.border.width,
        ),
      );
      return;
    }
    if (annotation is sf.PdfLineAnnotation) {
      final points = annotation.linePoints;
      if (points.length >= 4) {
        final color = annotation.color;
        graphics.drawLine(
          sf.PdfPen(
            sf.PdfColor(color.r, color.g, color.b),
            width: annotation.border.width <= 0 ? 2 : annotation.border.width,
          ),
          Offset(points[0].toDouble(), points[1].toDouble()),
          Offset(points[2].toDouble(), points[3].toDouble()),
        );
      }
      return;
    }
    // Link annotations and other non-visual annotations have no markup to burn.
  }

  Future<PdfOperationResult> searchAndRedact({
    required PdfPickedFile file,
    required String query,
    bool useRegex = false,
    bool caseSensitive = false,
    bool wholeWord = false,
    PdfFidelityMode mode = PdfFidelityMode.rasterized,
    double dpi = 200,
  }) async {
    final trimmed = query.trim();
    if (trimmed.isEmpty) {
      throw ArgumentError('Enter text to search and redact.');
    }
    final document = _openDocument(file);
    final extractor = sf.PdfTextExtractor(document);
    final areas = <PdfPlacement>[];
    var matchCount = 0;
    try {
      if (!useRegex) {
        final option = caseSensitive && wholeWord
            ? sf.TextSearchOption.both
            : caseSensitive
            ? sf.TextSearchOption.caseSensitive
            : wholeWord
            ? sf.TextSearchOption.wholeWords
            : null;
        final matches = extractor.findText([trimmed], searchOption: option);
        matchCount = matches.length;
        for (final match in matches) {
          areas.add(
            PdfPlacement(
              pageIndex: match.pageIndex,
              bounds: match.bounds.inflate(2),
            ),
          );
        }
      } else {
        final regex = RegExp(trimmed, caseSensitive: caseSensitive);
        final lines = extractor.extractTextLines();
        for (final line in lines) {
          final matches = regex.allMatches(line.text).toList(growable: false);
          if (matches.isEmpty) continue;
          final wordSpans = _wordSpans(line);
          for (final match in matches) {
            matchCount++;
            var bounds = line.bounds;
            var found = false;
            for (final span in wordSpans) {
              final overlaps = span.start < match.end && span.end > match.start;
              if (overlaps) {
                bounds = found
                    ? bounds.expandToInclude(span.bounds)
                    : span.bounds;
                found = true;
              }
            }
            if (wholeWord) {
              final before = match.start > 0 ? line.text[match.start - 1] : '';
              final after = match.end < line.text.length
                  ? line.text[match.end]
                  : '';
              final wordChar = RegExp(r'[A-Za-z0-9_]');
              if ((before.isNotEmpty && wordChar.hasMatch(before)) ||
                  (after.isNotEmpty && wordChar.hasMatch(after))) {
                matchCount--;
                continue;
              }
            }
            areas.add(
              PdfPlacement(
                pageIndex: line.pageIndex,
                bounds: bounds.inflate(2),
              ),
            );
          }
        }
      }
    } finally {
      document.dispose();
    }
    if (areas.isEmpty) {
      final copy = _openDocument(file);
      final result = await _saveSyncfusion(
        copy,
        'search_redact',
        message: 'No matches found for "$trimmed".',
      );
      return result;
    }
    if (mode == PdfFidelityMode.rasterized) {
      final result = await _secureRasterRedact(file, areas: areas, dpi: dpi);
      return PdfOperationResult(
        name: result.name,
        bytes: result.bytes,
        format: result.format,
        message:
            'Permanently redacted $matchCount match(es) across ${areas.map((a) => a.pageIndex).toSet().length} page(s).',
      );
    }
    final result = await _overlayRedact(file, areas: areas);
    return PdfOperationResult(
      name: result.name,
      bytes: result.bytes,
      format: result.format,
      message:
          'Added redaction overlays for $matchCount match(es). Use Rasterized mode for permanent removal.',
    );
  }

  Future<PdfOperationResult> batchPdfs({
    required List<PdfPickedFile> files,
    required PdfBatchOperation operation,
    String password = '',
    String ownerPassword = '',
    String watermarkText = 'DEXOR',
    int degrees = 90,
    PdfFidelityMode mode = PdfFidelityMode.preserveStructure,
    PdfOutputFormat imageFormat = PdfOutputFormat.png,
    PdfGrayscaleMode grayscaleMode = PdfGrayscaleMode.grayscale,
    int grayscaleThreshold = 170,
    int trimThresholdPercent = 96,
    double trimPadding = 12,
    double blankInkTolerancePercent = 0.5,
    void Function(int done, int total, String name)? onProgress,
  }) async {
    if (files.isEmpty) {
      throw ArgumentError('Select at least one PDF.');
    }
    final archive = Archive();
    var done = 0;
    for (final file in files) {
      final stem = _fileStem(file.name);
      try {
        switch (operation) {
          case PdfBatchOperation.compress:
            final result = await compressPdf(file, mode: mode);
            archive.addFile(
              ArchiveFile.bytes('${stem}_compressed.pdf', result.bytes),
            );
          case PdfBatchOperation.rotate:
            final result = await rotatePages(
              file,
              selection: const PdfPageSelection(allPages: true),
              degrees: degrees,
            );
            archive.addFile(
              ArchiveFile.bytes('${stem}_rotated.pdf', result.bytes),
            );
          case PdfBatchOperation.watermark:
            final result = await addTextWatermark(
              file: file,
              text: watermarkText.trim().isEmpty
                  ? 'DEXOR'
                  : watermarkText.trim(),
            );
            archive.addFile(
              ArchiveFile.bytes('${stem}_watermarked.pdf', result.bytes),
            );
          case PdfBatchOperation.protect:
            final result = await protectPdf(
              file: file,
              userPassword: password,
              ownerPassword: ownerPassword,
            );
            archive.addFile(
              ArchiveFile.bytes('${stem}_protected.pdf', result.bytes),
            );
          case PdfBatchOperation.unlock:
            final result = await unlockPdf(file: file, password: password);
            archive.addFile(
              ArchiveFile.bytes('${stem}_unlocked.pdf', result.bytes),
            );
          case PdfBatchOperation.extractText:
            final text = await extractText(file);
            archive.addFile(
              ArchiveFile.bytes(
                '${stem}_text.txt',
                Uint8List.fromList(utf8.encode(text)),
              ),
            );
          case PdfBatchOperation.pdfToDocx:
            final result = await pdfToDocx(file);
            archive.addFile(ArchiveFile.bytes('$stem.docx', result.bytes));
          case PdfBatchOperation.grayscale:
            final result = await convertToGrayscale(
              file,
              mode: grayscaleMode,
              threshold: grayscaleThreshold,
            );
            archive.addFile(
              ArchiveFile.bytes('${stem}_grayscale.pdf', result.bytes),
            );
          case PdfBatchOperation.trimMargins:
            final result = await trimMargins(
              file,
              thresholdPercent: trimThresholdPercent,
              padding: trimPadding,
            );
            archive.addFile(
              ArchiveFile.bytes('${stem}_trimmed.pdf', result.bytes),
            );
          case PdfBatchOperation.removeBlankPages:
            final result = await removeBlankPages(
              file,
              inkTolerancePercent: blankInkTolerancePercent,
            );
            archive.addFile(
              ArchiveFile.bytes('${stem}_cleaned.pdf', result.bytes),
            );
        }
        done++;
      } catch (e) {
        archive.addFile(
          ArchiveFile.bytes(
            '${stem}_error.txt',
            Uint8List.fromList(utf8.encode('Failed: $e')),
          ),
        );
        done++;
      }
      onProgress?.call(done, files.length, file.name);
    }
    final bytes = ZipEncoder().encodeBytes(archive);
    return _result(
      'batch_${operation.name}',
      bytes,
      PdfOutputFormat.zip,
      message: 'Processed ${files.length} PDF(s) in batch.',
    );
  }

  List<PdfBookmarkEntry> listBookmarks(PdfPickedFile file) {
    final document = _openDocument(file);
    final entries = <PdfBookmarkEntry>[];
    void visit(sf.PdfBookmarkBase parent, int level) {
      for (var index = 0; index < parent.count; index++) {
        final bookmark = parent[index];
        var pageIndex = 0;
        try {
          final destination = bookmark.destination;
          if (destination != null) {
            pageIndex = document.pages.indexOf(destination.page);
            if (pageIndex < 0) pageIndex = 0;
          }
        } catch (_) {
          pageIndex = 0;
        }
        entries.add(
          PdfBookmarkEntry(
            title: bookmark.title,
            pageIndex: pageIndex,
            level: level,
          ),
        );
        if (bookmark.count > 0) {
          visit(bookmark, level + 1);
        }
      }
    }

    visit(document.bookmarks, 0);
    document.dispose();
    return entries;
  }

  Future<PdfOperationResult> writeBookmarks({
    required PdfPickedFile file,
    required List<PdfBookmarkEntry> bookmarks,
  }) async {
    final document = _openDocument(file);
    document.bookmarks.clear();
    final parents = <sf.PdfBookmarkBase>[document.bookmarks];
    var saved = 0;
    for (final entry in bookmarks) {
      final title = entry.title.trim();
      if (title.isEmpty) continue;
      final pageIndex = entry.pageIndex
          .clamp(0, document.pages.count - 1)
          .toInt();
      final level = entry.level.clamp(0, parents.length - 1).toInt();
      while (parents.length > level + 1) {
        parents.removeLast();
      }
      final parent = parents[level];
      final bookmark = parent.add(title);
      bookmark.destination = sf.PdfDestination(document.pages[pageIndex]);
      bookmark.isExpanded = true;
      parents.add(bookmark);
      saved++;
    }
    return _saveSyncfusion(
      document,
      'bookmarks',
      message: 'Saved $saved bookmark(s).',
    );
  }

  /// Generates bookmarks from lines whose font size meets the threshold.
  Future<PdfOperationResult> generateBookmarksFromHeadings(
    PdfPickedFile file, {
    double minFontSize = 14,
    int maxTitleLength = 90,
    int maxLevels = 3,
  }) async {
    final document = _openDocument(file);
    final pageCount = document.pages.count;
    final lines = sf.PdfTextExtractor(document).extractTextLines();
    document.dispose();
    if (pageCount == 0) {
      throw ArgumentError('The selected PDF has no pages.');
    }
    final threshold = minFontSize.clamp(1.0, 200.0);
    final candidates = <({String title, int pageIndex, double size})>[];
    for (final line in lines) {
      final title = line.text.replaceAll(RegExp(r'\s+'), ' ').trim();
      if (title.isEmpty || title.length > maxTitleLength) continue;
      if (line.fontSize + 0.05 < threshold) continue;
      if (RegExp(r'^[0-9 .\-/]+$').hasMatch(title)) continue;
      final pageIndex = line.pageIndex.clamp(0, pageCount - 1).toInt();
      if (candidates.isNotEmpty &&
          candidates.last.title == title &&
          candidates.last.pageIndex == pageIndex) {
        continue;
      }
      candidates.add((title: title, pageIndex: pageIndex, size: line.fontSize));
    }
    if (candidates.isEmpty) {
      throw ArgumentError(
        'No heading-sized text was found. Try lowering the minimum font size.',
      );
    }
    final distinctSizes =
        candidates.map((item) => (item.size * 2).round() / 2).toSet().toList()
          ..sort((a, b) => b.compareTo(a));
    final levelCount = math.max(1, maxLevels);
    int levelFor(double size) {
      final rounded = (size * 2).round() / 2;
      final index = distinctSizes.indexOf(rounded);
      return index < 0 ? 0 : index.clamp(0, levelCount - 1).toInt();
    }

    final books = [
      for (final item in candidates)
        PdfBookmarkEntry(
          title: item.title,
          pageIndex: item.pageIndex,
          level: levelFor(item.size),
        ),
    ];
    final result = await writeBookmarks(file: file, bookmarks: books);
    return PdfOperationResult(
      name: result.name,
      bytes: result.bytes,
      format: result.format,
      message: 'Generated ${books.length} bookmark(s) from headings.',
    );
  }

  /// Prepends a clickable table of contents page built from PDF bookmarks.
  Future<PdfOperationResult> createTableOfContents(
    PdfPickedFile file, {
    String title = 'Table of Contents',
    bool includeNested = true,
  }) async {
    final document = _openDocument(file);
    if (document.pages.count == 0) {
      document.dispose();
      throw ArgumentError('The selected PDF has no pages.');
    }
    final entries =
        <({String title, int pageIndex, int level, sf.PdfPage page})>[];
    void visit(sf.PdfBookmarkBase parent, int level) {
      for (var index = 0; index < parent.count; index++) {
        final bookmark = parent[index];
        var pageIndex = 0;
        try {
          final destination = bookmark.destination;
          if (destination != null) {
            final found = document.pages.indexOf(destination.page);
            if (found >= 0) pageIndex = found;
          }
        } catch (_) {
          pageIndex = 0;
        }
        if (includeNested || level == 0) {
          final name = bookmark.title.trim();
          if (name.isNotEmpty) {
            final safeIndex = pageIndex.clamp(0, document.pages.count - 1);
            entries.add((
              title: name,
              pageIndex: safeIndex,
              level: level,
              page: document.pages[safeIndex],
            ));
          }
        }
        if (bookmark.count > 0) visit(bookmark, level + 1);
      }
    }

    visit(document.bookmarks, 0);
    if (entries.isEmpty) {
      document.dispose();
      throw ArgumentError(
        'This PDF has no bookmarks. Add bookmarks first to create a table of contents.',
      );
    }
    final firstSize = document.pages[0].size;
    final pageSize = firstSize.width > firstSize.height
        ? const Size(842, 595)
        : const Size(595, 842);
    const leftMargin = 54.0;
    const rightMargin = 54.0;
    const topMargin = 54.0;
    const bottomMargin = 54.0;
    final contentWidth = pageSize.width - leftMargin - rightMargin;
    final bottomLimit = pageSize.height - bottomMargin;
    final tocPages = <List<({int entryIndex, double y, double rowHeight})>>[];
    var rows = <({int entryIndex, double y, double rowHeight})>[];
    var y = topMargin + 48;
    for (var index = 0; index < entries.length; index++) {
      final rowHeight = entries[index].level == 0 ? 24.0 : 20.0;
      if (y + rowHeight > bottomLimit && rows.isNotEmpty) {
        tocPages.add(rows);
        rows = <({int entryIndex, double y, double rowHeight})>[];
        y = topMargin + 18;
      }
      rows.add((entryIndex: index, y: y, rowHeight: rowHeight));
      y += rowHeight;
    }
    if (rows.isNotEmpty) tocPages.add(rows);
    final tocPageCount = tocPages.length;
    for (var index = 0; index < tocPageCount; index++) {
      document.pages.insert(index, pageSize);
    }

    final titleText = title.trim().isEmpty ? 'Table of Contents' : title.trim();
    final titleFont = sf.PdfStandardFont(sf.PdfFontFamily.helvetica, 20);
    final continuationFont = sf.PdfStandardFont(sf.PdfFontFamily.helvetica, 13);
    final entryFont = sf.PdfStandardFont(sf.PdfFontFamily.helvetica, 11);
    final subEntryFont = sf.PdfStandardFont(sf.PdfFontFamily.helvetica, 10);
    final numberFont = sf.PdfStandardFont(sf.PdfFontFamily.helvetica, 10);

    for (var pageIndex = 0; pageIndex < tocPageCount; pageIndex++) {
      final tocPage = document.pages[pageIndex];
      final graphics = tocPage.graphics;
      graphics.drawString(
        pageIndex == 0 ? titleText : '$titleText (continued)',
        pageIndex == 0 ? titleFont : continuationFont,
        bounds: Rect.fromLTWH(leftMargin, topMargin, contentWidth, 28),
      );
      graphics.drawLine(
        sf.PdfPen(sf.PdfColor(180, 180, 180), width: 0.8),
        Offset(leftMargin, topMargin + 34),
        Offset(leftMargin + contentWidth, topMargin + 34),
      );
      for (final row in tocPages[pageIndex]) {
        final entry = entries[row.entryIndex];
        final indent = math.min(entry.level, 5) * 16.0;
        final labelWidth = contentWidth - indent - 46;
        final label = _truncateTocTitle(entry.title, labelWidth);
        final font = entry.level == 0 ? entryFont : subEntryFont;
        graphics.drawString(
          label,
          font,
          bounds: Rect.fromLTWH(
            leftMargin + indent,
            row.y,
            math.max(20, labelWidth),
            row.rowHeight,
          ),
          format: sf.PdfStringFormat(
            lineAlignment: sf.PdfVerticalAlignment.middle,
          ),
        );
        graphics.drawString(
          '${entry.pageIndex + tocPageCount + 1}',
          numberFont,
          bounds: Rect.fromLTWH(
            leftMargin + contentWidth - 40,
            row.y,
            40,
            row.rowHeight,
          ),
          format: sf.PdfStringFormat(
            alignment: sf.PdfTextAlignment.right,
            lineAlignment: sf.PdfVerticalAlignment.middle,
          ),
        );
        final linkBounds = Rect.fromLTWH(
          leftMargin,
          row.y,
          contentWidth,
          row.rowHeight,
        );
        final link = sf.PdfDocumentLinkAnnotation(
          linkBounds,
          sf.PdfDestination(entry.page),
        );
        link.text = entry.title;
        link.author = 'Dexor';
        tocPage.annotations.add(link);
      }
    }
    return _saveSyncfusion(
      document,
      'table_of_contents',
      message:
          'Added a $tocPageCount-page table of contents with ${entries.length} clickable link(s).',
    );
  }

  String _truncateTocTitle(String title, double width) {
    final maxChars = (width / 5.6).floor().clamp(8, 200);
    if (title.length <= maxChars) return title;
    return '${title.substring(0, maxChars - 3).trimRight()}...';
  }

  Future<PdfOperationResult> insertBlankPages({
    required PdfPickedFile file,
    required int beforePage,
    int count = 1,
  }) async {
    if (count < 1) throw ArgumentError('Enter at least one blank page.');
    final source = _openDocument(file);
    final output = sf.PdfDocument();
    final insertAt = beforePage.clamp(0, source.pages.count).toInt();
    final templateSize = source.pages.count > 0
        ? source.pages[math.min(insertAt, source.pages.count - 1)].size
        : const Size(595, 842);
    for (var index = 0; index < source.pages.count; index++) {
      if (index == insertAt) {
        for (var blank = 0; blank < count; blank++) {
          output.pageSettings.size = templateSize;
          output.pages.add();
        }
      }
      _copyPage(source, output, index);
    }
    if (insertAt >= source.pages.count) {
      for (var blank = 0; blank < count; blank++) {
        output.pageSettings.size = templateSize;
        output.pages.add();
      }
    }
    source.dispose();
    return _saveSyncfusion(
      output,
      'insert_blank',
      message: 'Inserted $count blank page(s) before page ${insertAt + 1}.',
    );
  }

  Future<PdfOperationResult> duplicatePages({
    required PdfPickedFile file,
    required List<int> pageIndices,
  }) async {
    final source = _openDocument(file);
    final selected = pageIndices
        .where((index) => index >= 0 && index < source.pages.count)
        .toSet();
    if (selected.isEmpty) {
      source.dispose();
      throw ArgumentError('Enter at least one valid page number.');
    }
    final output = sf.PdfDocument();
    for (var index = 0; index < source.pages.count; index++) {
      _copyPage(source, output, index);
      if (selected.contains(index)) {
        _copyPage(source, output, index);
      }
    }
    source.dispose();
    return _saveSyncfusion(
      output,
      'duplicate_pages',
      message: 'Duplicated ${selected.length} page(s).',
    );
  }

  Future<PdfOperationResult> extractPages({
    required PdfPickedFile file,
    required List<int> pageIndices,
  }) async {
    final source = _openDocument(file);
    final order = pageIndices
        .where((index) => index >= 0 && index < source.pages.count)
        .toList(growable: false);
    if (order.isEmpty) {
      source.dispose();
      throw ArgumentError('Enter at least one valid page number.');
    }
    final output = sf.PdfDocument();
    for (final index in order) {
      _copyPage(source, output, index);
    }
    source.dispose();
    return _saveSyncfusion(
      output,
      'extract_pages',
      message: 'Extracted ${order.length} page(s).',
    );
  }

  Future<PdfOperationResult> addFormField({
    required PdfPickedFile file,
    required PdfFormFieldDraft field,
  }) async {
    final name = field.name.trim();
    if (name.isEmpty) throw ArgumentError('Enter a field name.');
    final document = _openDocument(file);
    for (var i = 0; i < document.form.fields.count; i++) {
      if (document.form.fields[i].name == name) {
        document.dispose();
        throw ArgumentError('A form field named "$name" already exists.');
      }
    }
    final page = document.pages[_validPage(document, field.pageIndex)];
    final font = sf.PdfStandardFont(sf.PdfFontFamily.helvetica, 11);
    switch (field.type) {
      case PdfFormFieldType.text:
        document.form.fields.add(
          sf.PdfTextBoxField(
            page,
            name,
            field.bounds,
            text: field.value.isEmpty ? null : field.value,
            font: font,
          ),
        );
      case PdfFormFieldType.checkbox:
        final checked =
            field.value.toLowerCase() == 'true' ||
            field.value == '1' ||
            field.value.toLowerCase() == 'yes';
        document.form.fields.add(
          sf.PdfCheckBoxField(page, name, field.bounds, isChecked: checked),
        );
      case PdfFormFieldType.combo:
        final items = field.options
            .map((option) => option.trim())
            .where((option) => option.isNotEmpty)
            .map((option) => sf.PdfListFieldItem(option, option))
            .toList(growable: false);
        document.form.fields.add(
          sf.PdfComboBoxField(
            page,
            name,
            field.bounds,
            items: items,
            editable: true,
            selectedValue: field.value.isEmpty ? null : field.value,
            font: font,
          ),
        );
    }
    return _saveSyncfusion(
      document,
      'add_form_field',
      message: 'Added ${field.type.name} field "$name".',
    );
  }

  Future<PdfOperationResult> renameFormField({
    required PdfPickedFile file,
    required String oldName,
    required String newName,
  }) async {
    final source = oldName.trim();
    final target = newName.trim();
    if (source.isEmpty || target.isEmpty) {
      throw ArgumentError('Enter both existing and new field names.');
    }
    final document = _openDocument(file);
    sf.PdfField? field;
    for (var i = 0; i < document.form.fields.count; i++) {
      final candidate = document.form.fields[i];
      if (candidate.name == source) {
        field = candidate;
        break;
      }
    }
    if (field == null) {
      document.dispose();
      throw ArgumentError('Form field "$source" was not found.');
    }
    field.name = target;
    return _saveSyncfusion(
      document,
      'rename_form_field',
      message: 'Renamed "$source" to "$target".',
    );
  }

  Future<PdfOperationResult> deleteFormField({
    required PdfPickedFile file,
    required String name,
  }) async {
    final target = name.trim();
    if (target.isEmpty) throw ArgumentError('Enter a field name.');
    final document = _openDocument(file);
    sf.PdfField? field;
    for (var i = 0; i < document.form.fields.count; i++) {
      final candidate = document.form.fields[i];
      if (candidate.name == target) {
        field = candidate;
        break;
      }
    }
    if (field == null) {
      document.dispose();
      throw ArgumentError('Form field "$target" was not found.');
    }
    document.form.fields.remove(field);
    return _saveSyncfusion(
      document,
      'delete_form_field',
      message: 'Deleted form field "$target".',
    );
  }

  Future<PdfOperationResult> updateFormField({
    required PdfPickedFile file,
    required PdfFormFieldUpdate update,
  }) async {
    final target = update.name.trim();
    if (target.isEmpty) throw ArgumentError('Enter a field name.');
    final document = _openDocument(file);
    sf.PdfField? field;
    for (var i = 0; i < document.form.fields.count; i++) {
      final candidate = document.form.fields[i];
      if (candidate.name == target) {
        field = candidate;
        break;
      }
    }
    if (field == null) {
      document.dispose();
      throw ArgumentError('Form field "$target" was not found.');
    }
    final changed = <String>[];
    if (update.bounds != null &&
        update.bounds!.width > 0 &&
        update.bounds!.height > 0) {
      field.bounds = update.bounds!;
      changed.add('bounds');
    }
    if (update.readOnly != null) {
      field.readOnly = update.readOnly!;
      changed.add('read-only');
    }
    if (update.tooltip != null) {
      field.tooltip = update.tooltip!;
      changed.add('tooltip');
    }
    if (update.maxLength != null && field is sf.PdfTextBoxField) {
      field.maxLength = update.maxLength!.clamp(0, 10000).toInt();
      changed.add('max length');
    }
    return _saveSyncfusion(
      document,
      'update_form_field',
      message: changed.isEmpty
          ? 'No property changes for "$target".'
          : 'Updated ${changed.join(', ')} for "$target".',
    );
  }

  List<PdfAttachmentInfo> listAttachments(PdfPickedFile file) {
    final document = _openDocument(file);
    final attachments = <PdfAttachmentInfo>[];
    for (var i = 0; i < document.attachments.count; i++) {
      final item = document.attachments[i];
      attachments.add(
        PdfAttachmentInfo(
          name: item.fileName,
          size: item.data.length,
          description: item.description,
        ),
      );
    }
    document.dispose();
    return attachments;
  }

  Future<PdfOperationResult> addAttachments({
    required PdfPickedFile file,
    required List<PdfPickedFile> attachments,
  }) async {
    if (attachments.isEmpty) {
      throw ArgumentError('Select at least one file to attach.');
    }
    final document = _openDocument(file);
    for (final attachment in attachments) {
      final name = attachment.name.trim();
      if (name.isEmpty) continue;
      document.attachments.add(
        sf.PdfAttachment(
          name,
          attachment.bytes,
          description: 'Attached with Dexor',
          mimeType: 'application/octet-stream',
        ),
      );
    }
    if (document.attachments.count == 0) {
      document.dispose();
      throw ArgumentError('No valid attachments were selected.');
    }
    return _saveSyncfusion(
      document,
      'add_attachments',
      message:
          'Added ${attachments.length} attachment(s) (${document.attachments.count} total).',
    );
  }

  Future<PdfOperationResult> extractAttachments(PdfPickedFile file) async {
    final document = _openDocument(file);
    final count = document.attachments.count;
    if (count == 0) {
      document.dispose();
      throw ArgumentError('No attachments found in this PDF.');
    }
    final archive = Archive();
    final usedNames = <String>{};
    for (var i = 0; i < count; i++) {
      final item = document.attachments[i];
      var name = item.fileName.trim().isEmpty
          ? 'attachment_${i + 1}.bin'
          : item.fileName.trim();
      if (!usedNames.add(name)) {
        name = '${i + 1}_$name';
        usedNames.add(name);
      }
      archive.addFile(ArchiveFile.bytes(name, item.data));
    }
    document.dispose();
    return _result(
      'attachments',
      ZipEncoder().encodeBytes(archive),
      PdfOutputFormat.zip,
      message: 'Extracted $count attachment(s).',
    );
  }

  List<PdfAnnotationInfo> listAnnotations(PdfPickedFile file) {
    final document = _openDocument(file);
    final annotations = <PdfAnnotationInfo>[];
    for (var pageIndex = 0; pageIndex < document.pages.count; pageIndex++) {
      final pageAnnotations = document.pages[pageIndex].annotations;
      for (var index = 0; index < pageAnnotations.count; index++) {
        final annotation = pageAnnotations[index];
        annotations.add(
          PdfAnnotationInfo(
            pageIndex: pageIndex,
            type: _annotationType(annotation),
            text: annotation.text,
            author: annotation.author,
          ),
        );
      }
    }
    document.dispose();
    return annotations;
  }

  /// Exports existing annotations to JSON or CSV with 1-based page numbers.
  Future<PdfOperationResult> exportAnnotations(
    PdfPickedFile file, {
    bool csv = false,
  }) async {
    final items = listAnnotations(file);
    if (csv) {
      final buffer = StringBuffer('page,type,author,text\n');
      for (final item in items) {
        buffer.writeln(
          [
            '${item.pageIndex + 1}',
            item.type,
            item.author,
            item.text,
          ].map(_csvCell).join(','),
        );
      }
      return _result(
        'export_annotations',
        Uint8List.fromList(utf8.encode(buffer.toString())),
        PdfOutputFormat.csv,
        message: 'Exported ${items.length} annotation(s) to CSV.',
      );
    }
    final payload = [
      for (final item in items)
        {
          'page': item.pageIndex + 1,
          'type': item.type,
          'author': item.author,
          'text': item.text,
        },
    ];
    return _result(
      'export_annotations',
      Uint8List.fromList(
        utf8.encode(const JsonEncoder.withIndent('  ').convert(payload)),
      ),
      PdfOutputFormat.json,
      message: 'Exported ${items.length} annotation(s) to JSON.',
    );
  }

  Future<PdfOperationResult> deleteAnnotations({
    required PdfPickedFile file,
    bool allPages = true,
    int? pageIndex,
  }) async {
    final document = _openDocument(file);
    if (!allPages &&
        (pageIndex == null ||
            pageIndex < 0 ||
            pageIndex >= document.pages.count)) {
      document.dispose();
      throw ArgumentError('Enter a valid annotation page number.');
    }
    var removed = 0;
    final start = allPages ? 0 : pageIndex!;
    final end = allPages ? document.pages.count - 1 : pageIndex!;
    for (var index = start; index <= end; index++) {
      final annotations = document.pages[index].annotations;
      for (var i = annotations.count - 1; i >= 0; i--) {
        annotations.remove(annotations[i]);
        removed++;
      }
    }
    return _saveSyncfusion(
      document,
      'delete_annotations',
      message:
          'Removed $removed annotation(s)${allPages ? '' : ' from page ${pageIndex! + 1}'}.',
    );
  }

  Future<PdfOperationResult> addBatesNumbering({
    required PdfPickedFile file,
    String prefix = '',
    String suffix = '',
    int startNumber = 1,
    int digits = 6,
    double margin = 24,
    double fontSize = 10,
    bool skipFirstPage = false,
  }) async {
    final document = _openDocument(file);
    final total = document.pages.count;
    final pad = digits.clamp(1, 12);
    final size = fontSize.clamp(6.0, 24.0).toDouble();
    final marginValue = margin.clamp(4.0, 96.0).toDouble();
    final font = sf.PdfStandardFont(sf.PdfFontFamily.helvetica, size);
    final brush = sf.PdfSolidBrush(sf.PdfColor(90, 90, 90));
    var numbered = 0;
    for (var index = 0; index < total; index++) {
      if (skipFirstPage && index == 0) continue;
      final page = document.pages[index];
      final label =
          '$prefix${(startNumber + index).toString().padLeft(pad, '0')}$suffix';
      final width = math.min(
        260.0,
        math.max(60.0, page.size.width - marginValue * 2),
      );
      final y = math.max(2.0, page.size.height - marginValue - size * 1.6);
      page.graphics.drawString(
        label,
        font,
        brush: brush,
        bounds: Rect.fromLTWH(
          page.size.width - marginValue - width,
          y,
          width,
          size * 1.6,
        ),
        format: sf.PdfStringFormat(
          alignment: sf.PdfTextAlignment.right,
          lineAlignment: sf.PdfVerticalAlignment.middle,
        ),
      );
      numbered++;
    }
    return _saveSyncfusion(
      document,
      'bates',
      message: 'Added Bates numbers to $numbered page(s).',
    );
  }

  /// Arranges multiple source pages onto each output sheet.
  Future<PdfOperationResult> imposeNUp({
    required PdfPickedFile file,
    required PdfNUpLayout layout,
    PdfScanPageSize pageSize = PdfScanPageSize.a4,
  }) async {
    final base = pageSize == PdfScanPageSize.letter
        ? pdf.PdfPageFormat.letter
        : pdf.PdfPageFormat.a4;
    final outW = layout.landscape
        ? math.max(base.width, base.height)
        : math.min(base.width, base.height);
    final outH = layout.landscape
        ? math.min(base.width, base.height)
        : math.max(base.width, base.height);
    final cols = layout.columns;
    final rows = layout.rows;
    final perSheet = cols * rows;
    const margin = 12.0;
    const gap = 10.0;
    final cellW = (outW - margin * 2 - gap * (cols - 1)) / cols;
    final cellH = (outH - margin * 2 - gap * (rows - 1)) / rows;
    final source = _openDocument(file);
    final sourceCount = source.pages.count;
    if (sourceCount == 0) {
      source.dispose();
      throw ArgumentError('The selected PDF has no pages.');
    }
    final output = sf.PdfDocument();
    output.pageSettings.orientation = layout.landscape
        ? sf.PdfPageOrientation.landscape
        : sf.PdfPageOrientation.portrait;
    output.pageSettings.size = Size(outW, outH);
    if (layout == PdfNUpLayout.booklet) {
      final padded = ((sourceCount + 3) ~/ 4) * 4;
      final sheetCount = padded ~/ 2;
      final order = <int>[];
      for (var sheet = 0; sheet < padded ~/ 4; sheet++) {
        order
          ..add(padded - 2 * sheet - 1)
          ..add(2 * sheet)
          ..add(2 * sheet + 1)
          ..add(padded - 2 - 2 * sheet);
      }
      for (var side = 0; side < sheetCount * 2; side += 2) {
        final page = output.pages.add();
        for (var slot = 0; slot < 2; slot++) {
          final index = order[side + slot];
          if (index < 0 || index >= sourceCount) continue;
          final sourcePage = source.pages[index];
          final sourceSize = sourcePage.size;
          final scale = math.min(
            cellW / sourceSize.width,
            cellH / sourceSize.height,
          );
          final drawW = sourceSize.width * scale;
          final drawH = sourceSize.height * scale;
          final cellLeft = margin + slot * (cellW + gap);
          final cellTop = margin;
          page.graphics.drawPdfTemplate(
            sourcePage.createTemplate(),
            Offset(
              cellLeft + (cellW - drawW) / 2,
              cellTop + (cellH - drawH) / 2,
            ),
            Size(drawW, drawH),
          );
        }
      }
    } else {
      for (var start = 0; start < sourceCount; start += perSheet) {
        final page = output.pages.add();
        for (var cell = 0; cell < perSheet; cell++) {
          final index = start + cell;
          if (index >= sourceCount) break;
          final sourcePage = source.pages[index];
          final sourceSize = sourcePage.size;
          final scale = math.min(
            cellW / sourceSize.width,
            cellH / sourceSize.height,
          );
          final drawW = sourceSize.width * scale;
          final drawH = sourceSize.height * scale;
          final col = cell % cols;
          final row = cell ~/ cols;
          final cellLeft = margin + col * (cellW + gap);
          final cellTop = margin + row * (cellH + gap);
          page.graphics.drawPdfTemplate(
            sourcePage.createTemplate(),
            Offset(
              cellLeft + (cellW - drawW) / 2,
              cellTop + (cellH - drawH) / 2,
            ),
            Size(drawW, drawH),
          );
        }
      }
    }
    source.dispose();
    final sheets = layout == PdfNUpLayout.booklet
        ? ((sourceCount + 3) ~/ 4) * 2
        : (sourceCount + perSheet - 1) ~/ perSheet;
    return _saveSyncfusion(
      output,
      'n_up',
      message:
          'Imposed $sourceCount page(s) as ${layout.label} across $sheets sheet(s).',
    );
  }

  /// Scales every page to a standard paper size or percentage.
  Future<PdfOperationResult> resizePages({
    required PdfPickedFile file,
    required PdfPageResizeMode mode,
    double percent = 100,
  }) async {
    final a4 = Size(pdf.PdfPageFormat.a4.width, pdf.PdfPageFormat.a4.height);
    final letter = Size(
      pdf.PdfPageFormat.letter.width,
      pdf.PdfPageFormat.letter.height,
    );
    final factor = percent.clamp(10.0, 400.0) / 100.0;
    final source = _openDocument(file);
    final sourceCount = source.pages.count;
    if (sourceCount == 0) {
      source.dispose();
      throw ArgumentError('The selected PDF has no pages.');
    }
    final output = sf.PdfDocument();
    for (var index = 0; index < sourceCount; index++) {
      final sourcePage = source.pages[index];
      final sourceSize = sourcePage.size;
      late final Size target;
      late final double drawW;
      late final double drawH;
      late final double left;
      late final double top;
      if (mode == PdfPageResizeMode.scalePercent) {
        target = Size(sourceSize.width * factor, sourceSize.height * factor);
        drawW = target.width;
        drawH = target.height;
        left = 0;
        top = 0;
      } else {
        target = mode == PdfPageResizeMode.fitLetter ? letter : a4;
        final scale = math.min(
          target.width / sourceSize.width,
          target.height / sourceSize.height,
        );
        drawW = sourceSize.width * scale;
        drawH = sourceSize.height * scale;
        left = (target.width - drawW) / 2;
        top = (target.height - drawH) / 2;
      }
      final section = output.sections!.add();
      section.pageSettings.orientation = target.width > target.height
          ? sf.PdfPageOrientation.landscape
          : sf.PdfPageOrientation.portrait;
      section.pageSettings.size = target;
      final page = section.pages.add();
      page.graphics.drawPdfTemplate(
        sourcePage.createTemplate(),
        Offset(left, top),
        Size(drawW, drawH),
      );
    }
    source.dispose();
    final message = mode == PdfPageResizeMode.scalePercent
        ? 'Scaled $sourceCount page(s) to ${(factor * 100).round()}%.'
        : 'Resized $sourceCount page(s) to ${mode.label}.';
    return _saveSyncfusion(output, 'resize_pages', message: message);
  }

  /// Splits a PDF into odd-numbered and even-numbered page PDFs in a ZIP.
  Future<PdfOperationResult> splitOddEvenPages(PdfPickedFile file) async {
    final source = _openDocument(file);
    final total = source.pages.count;
    if (total == 0) {
      source.dispose();
      throw ArgumentError('The selected PDF has no pages.');
    }
    if (total < 2) {
      source.dispose();
      throw ArgumentError(
        'This PDF needs at least 2 pages to split odd and even pages.',
      );
    }
    final odd = sf.PdfDocument();
    final even = sf.PdfDocument();
    for (var index = 0; index < total; index++) {
      if (index.isEven) {
        _copyPage(source, odd, index);
      } else {
        _copyPage(source, even, index);
      }
    }
    source.dispose();
    final oddBytes = Uint8List.fromList(odd.saveSync());
    odd.dispose();
    final evenBytes = Uint8List.fromList(even.saveSync());
    even.dispose();
    final stem = _fileStem(file.name);
    final archive = Archive()
      ..addFile(ArchiveFile.bytes('${stem}_odd.pdf', oddBytes))
      ..addFile(ArchiveFile.bytes('${stem}_even.pdf', evenBytes));
    final zipBytes = ZipEncoder().encodeBytes(archive);
    return _result(
      'split_odd_even',
      zipBytes,
      PdfOutputFormat.zip,
      message:
          'Split $total page(s) into ${(total + 1) ~/ 2} odd and ${total ~/ 2} even page(s).',
    );
  }

  /// Splits each page into a grid of tiles for poster-style printing.
  Future<PdfOperationResult> tilePages(
    PdfPickedFile file, {
    int columns = 2,
    int rows = 2,
  }) async {
    final cols = columns.clamp(1, 8);
    final rowCount = rows.clamp(1, 8);
    if (cols == 1 && rowCount == 1) {
      throw ArgumentError('Choose at least 2 columns or rows to tile pages.');
    }
    final source = _openDocument(file);
    final pageCount = source.pages.count;
    if (pageCount == 0) {
      source.dispose();
      throw ArgumentError('The selected PDF has no pages.');
    }
    final output = sf.PdfDocument();
    for (var index = 0; index < pageCount; index++) {
      final sourcePage = source.pages[index];
      final size = sourcePage.size;
      final cellWidth = size.width / cols;
      final cellHeight = size.height / rowCount;
      for (var row = 0; row < rowCount; row++) {
        for (var col = 0; col < cols; col++) {
          final section = output.sections!.add();
          section.pageSettings.orientation = cellWidth > cellHeight
              ? sf.PdfPageOrientation.landscape
              : sf.PdfPageOrientation.portrait;
          section.pageSettings.size = Size(cellWidth, cellHeight);
          final tilePage = section.pages.add();
          tilePage.graphics.drawPdfTemplate(
            sourcePage.createTemplate(),
            Offset(-col * cellWidth, -row * cellHeight),
            size,
          );
        }
      }
    }
    source.dispose();
    return _saveSyncfusion(
      output,
      'tile_pages',
      message:
          'Tiled $pageCount page(s) into a ${cols}x$rowCount grid (${pageCount * cols * rowCount} page(s)).',
    );
  }

  /// Splits a PDF into multiple PDF files and bundles them in a ZIP.
  Future<PdfOperationResult> splitPdfIntoFiles({
    required PdfPickedFile file,
    PdfSplitMode mode = PdfSplitMode.ranges,
    List<PdfPageRange> ranges = const <PdfPageRange>[],
    int chunkSize = 1,
  }) async {
    final source = _openDocument(file);
    final total = source.pages.count;
    if (total == 0) {
      source.dispose();
      throw ArgumentError('The selected PDF has no pages.');
    }
    final resolved = <PdfPageRange>[];
    if (mode == PdfSplitMode.ranges) {
      for (final range in ranges) {
        final start = range.start.clamp(0, total - 1).toInt();
        final end = range.end.clamp(0, total - 1).toInt();
        if (start <= end) {
          resolved.add(PdfPageRange(start: start, end: end));
        }
      }
    } else {
      final size = math.max(1, chunkSize);
      for (var start = 0; start < total; start += size) {
        resolved.add(
          PdfPageRange(
            start: start,
            end: math.min(start + size - 1, total - 1),
          ),
        );
      }
    }
    if (resolved.isEmpty) {
      source.dispose();
      throw ArgumentError('Enter at least one valid page range.');
    }
    final archive = Archive();
    final stem = _fileStem(file.name);
    final usedNames = <String>{};
    for (var part = 0; part < resolved.length; part++) {
      final range = resolved[part];
      final output = sf.PdfDocument();
      for (var page = range.start; page <= range.end; page++) {
        _copyPage(source, output, page);
      }
      final bytes = Uint8List.fromList(output.saveSync());
      output.dispose();
      var name = range.start == range.end
          ? '${stem}_page_${range.start + 1}.pdf'
          : '${stem}_pages_${range.start + 1}-${range.end + 1}.pdf';
      if (!usedNames.add(name)) {
        name =
            '${stem}_part${part + 1}_${range.start + 1}-${range.end + 1}.pdf';
        usedNames.add(name);
      }
      archive.addFile(ArchiveFile.bytes(name, bytes));
    }
    source.dispose();
    final zipBytes = ZipEncoder().encodeBytes(archive);
    return _result(
      'split_files',
      zipBytes,
      PdfOutputFormat.zip,
      message: 'Split $total page(s) into ${resolved.length} PDF file(s).',
    );
  }

  /// Splits a PDF at bookmark destinations into a ZIP of chapter PDFs.
  Future<PdfOperationResult> splitByBookmarks(
    PdfPickedFile file, {
    int level = 0,
  }) async {
    final source = _openDocument(file);
    final total = source.pages.count;
    if (total == 0) {
      source.dispose();
      throw ArgumentError('The selected PDF has no pages.');
    }
    final depth = level.clamp(0, 8);
    final entries = <({String title, int page})>[];
    void visit(sf.PdfBookmarkBase parent, int currentLevel) {
      for (var index = 0; index < parent.count; index++) {
        final bookmark = parent[index];
        var pageIndex = 0;
        try {
          final destination = bookmark.destination;
          if (destination != null) {
            final found = source.pages.indexOf(destination.page);
            if (found >= 0) pageIndex = found;
          }
        } catch (_) {
          pageIndex = 0;
        }
        if (currentLevel == depth) {
          entries.add((
            title: bookmark.title.trim(),
            page: pageIndex.clamp(0, total - 1).toInt(),
          ));
        }
        if (bookmark.count > 0 && currentLevel < depth) {
          visit(bookmark, currentLevel + 1);
        }
      }
    }

    visit(source.bookmarks, 0);
    if (entries.isEmpty) {
      source.dispose();
      throw ArgumentError(
        depth == 0
            ? 'This PDF has no top-level bookmarks. Add bookmarks first.'
            : 'No bookmarks found at level ${depth + 1}.',
      );
    }
    final sorted = [...entries]..sort((a, b) => a.page.compareTo(b.page));
    final unique = <({String title, int page})>[];
    final seenPages = <int>{};
    for (final entry in sorted) {
      if (seenPages.add(entry.page)) unique.add(entry);
    }
    final ranges = <({String title, int start, int end})>[];
    if (unique.first.page > 0) {
      ranges.add((title: 'Front matter', start: 0, end: unique.first.page - 1));
    }
    for (var index = 0; index < unique.length; index++) {
      final entry = unique[index];
      final end = index + 1 < unique.length
          ? unique[index + 1].page - 1
          : total - 1;
      ranges.add((title: entry.title, start: entry.page, end: end));
    }
    final archive = Archive();
    final usedNames = <String>{};
    for (var part = 0; part < ranges.length; part++) {
      final range = ranges[part];
      final output = sf.PdfDocument();
      for (var page = range.start; page <= range.end; page++) {
        _copyPage(source, output, page);
      }
      final bytes = Uint8List.fromList(output.saveSync());
      output.dispose();
      final safeTitle = _safeFilePart(range.title);
      final prefix = (part + 1).toString().padLeft(2, '0');
      var name = '${prefix}_$safeTitle.pdf';
      var attempt = 2;
      while (!usedNames.add(name)) {
        name = '${prefix}_${safeTitle}_$attempt.pdf';
        attempt++;
      }
      archive.addFile(ArchiveFile.bytes(name, bytes));
    }
    source.dispose();
    final zipBytes = ZipEncoder().encodeBytes(archive);
    return _result(
      'split_bookmarks',
      zipBytes,
      PdfOutputFormat.zip,
      message:
          'Split $total page(s) at ${unique.length} bookmark(s) into ${ranges.length} PDF file(s).',
    );
  }

  /// Splits a PDF into ZIP segments that each begin at a text-matched page.
  Future<PdfOperationResult> splitPdfByText(
    PdfPickedFile file, {
    required String query,
    bool useRegex = false,
    bool caseSensitive = false,
    bool wholeWord = false,
  }) async {
    final trimmed = query.trim();
    if (trimmed.isEmpty) {
      throw ArgumentError('Enter text or a pattern to match pages.');
    }
    final source = _openDocument(file);
    final total = source.pages.count;
    if (total == 0) {
      source.dispose();
      throw ArgumentError('The selected PDF has no pages.');
    }
    final extractor = sf.PdfTextExtractor(source);
    final starts = <int>[];
    for (var index = 0; index < total; index++) {
      final text = extractor.extractText(
        startPageIndex: index,
        endPageIndex: index,
      );
      if (_textMatchesQuery(
        text,
        trimmed,
        useRegex: useRegex,
        caseSensitive: caseSensitive,
        wholeWord: wholeWord,
      )) {
        starts.add(index);
      }
    }
    if (starts.isEmpty) {
      source.dispose();
      throw ArgumentError(
        'No pages matched "$trimmed", so no split points were found.',
      );
    }
    final ranges = <({String name, int start, int end})>[];
    if (starts.first > 0) {
      ranges.add((
        name: '00_front_matter.pdf',
        start: 0,
        end: starts.first - 1,
      ));
    }
    for (var index = 0; index < starts.length; index++) {
      final start = starts[index];
      final end = index + 1 < starts.length ? starts[index + 1] - 1 : total - 1;
      final prefix = (index + 1).toString().padLeft(2, '0');
      final label = start == end
          ? 'page_${start + 1}'
          : 'pages_${start + 1}-${end + 1}';
      ranges.add((name: '${prefix}_$label.pdf', start: start, end: end));
    }
    final archive = Archive();
    for (final range in ranges) {
      final output = sf.PdfDocument();
      for (var page = range.start; page <= range.end; page++) {
        _copyPage(source, output, page);
      }
      final bytes = Uint8List.fromList(output.saveSync());
      output.dispose();
      archive.addFile(ArchiveFile.bytes(range.name, bytes));
    }
    source.dispose();
    final zipBytes = ZipEncoder().encodeBytes(archive);
    return _result(
      'split_text',
      zipBytes,
      PdfOutputFormat.zip,
      message:
          'Split $total page(s) at ${starts.length} text match(es) into ${ranges.length} PDF file(s).',
    );
  }

  String _safeFilePart(String value) {
    final cleaned = value
        .replaceAll(RegExp(r'[\\/:*?"<>|\r\n]+'), ' ')
        .replaceAll(RegExp(r'\s+'), ' ')
        .trim();
    if (cleaned.isEmpty) return 'section';
    return cleaned.length > 48 ? cleaned.substring(0, 48).trim() : cleaned;
  }

  /// Inserts pages from another PDF before the chosen page.
  Future<PdfOperationResult> insertPdfPages({
    required PdfPickedFile file,
    required PdfPickedFile source,
    int beforePage = 0,
    List<int> pageIndices = const <int>[],
  }) async {
    final primary = _openDocument(file);
    final insertion = _openDocument(source);
    final primaryCount = primary.pages.count;
    final sourceCount = insertion.pages.count;
    if (primaryCount == 0) {
      primary.dispose();
      insertion.dispose();
      throw ArgumentError('The selected PDF has no pages.');
    }
    if (sourceCount == 0) {
      primary.dispose();
      insertion.dispose();
      throw ArgumentError('The source PDF has no pages.');
    }
    final selected = pageIndices.isEmpty
        ? List<int>.generate(sourceCount, (index) => index)
        : pageIndices
              .where((index) => index >= 0 && index < sourceCount)
              .toList(growable: false);
    if (selected.isEmpty) {
      primary.dispose();
      insertion.dispose();
      throw ArgumentError('Select at least one valid source page.');
    }
    final insertAt = beforePage.clamp(0, primaryCount).toInt();
    final output = sf.PdfDocument();
    for (var index = 0; index < primaryCount; index++) {
      if (index == insertAt) {
        for (final sourceIndex in selected) {
          _copyPage(insertion, output, sourceIndex);
        }
      }
      _copyPage(primary, output, index);
    }
    if (insertAt >= primaryCount) {
      for (final sourceIndex in selected) {
        _copyPage(insertion, output, sourceIndex);
      }
    }
    primary.dispose();
    insertion.dispose();
    return _saveSyncfusion(
      output,
      'insert_pdf_pages',
      message:
          'Inserted ${selected.length} page(s) from ${source.name} before page ${insertAt + 1}.',
    );
  }

  /// Adds a clickable web link annotation over the placement bounds.
  Future<PdfOperationResult> addLink({
    required PdfPickedFile file,
    required String url,
    required PdfPlacement placement,
    String? label,
  }) async {
    var target = url.trim();
    if (target.isEmpty) throw ArgumentError('Enter a link URL.');
    final parsed = Uri.tryParse(target);
    if (parsed == null ||
        (!target.contains('://') &&
            !target.startsWith('mailto:') &&
            !target.startsWith('tel:'))) {
      target = 'https://$target';
    }
    final document = _openDocument(file);
    final page = document.pages[_validPage(document, placement.pageIndex)];
    final annotation = sf.PdfUriAnnotation(
      bounds: placement.bounds,
      uri: target,
    );
    final text = label?.trim();
    annotation.text = text == null || text.isEmpty ? target : text;
    annotation.author = 'Dexor';
    page.annotations.add(annotation);
    return _saveSyncfusion(
      document,
      'add_link',
      message: 'Added link on page ${placement.pageIndex + 1}.',
    );
  }

  /// Finds URLs and email addresses in page text and adds clickable links.
  Future<PdfOperationResult> autoDetectLinks(
    PdfPickedFile file, {
    bool includeUrls = true,
    bool includeEmails = true,
  }) async {
    if (!includeUrls && !includeEmails) {
      throw ArgumentError('Enable website URLs, email addresses, or both.');
    }
    final document = _openDocument(file);
    final extractor = sf.PdfTextExtractor(document);
    final urlPattern = RegExp(
      r'https?://[^\s<>]+|www\.[^\s<>]+',
      caseSensitive: false,
    );
    final emailPattern = RegExp(
      r'[A-Za-z0-9._%+-]+@[A-Za-z0-9.-]+\.[A-Za-z]{2,}',
    );
    var added = 0;
    for (final line in extractor.extractTextLines()) {
      final pageIndex = line.pageIndex.clamp(0, document.pages.count - 1);
      final page = document.pages[pageIndex];
      final lineText = line.text;
      final candidates = <({int start, int end, String label, String uri})>[];
      final occupied = <({int start, int end})>[];
      if (includeUrls) {
        for (final match in urlPattern.allMatches(lineText)) {
          final label = _trimLinkToken(match.group(0) ?? '');
          if (label.isEmpty) continue;
          final end = match.start + label.length;
          occupied.add((start: match.start, end: end));
          candidates.add((
            start: match.start,
            end: end,
            label: label,
            uri: label.toLowerCase().startsWith('www.')
                ? 'https://$label'
                : label,
          ));
        }
      }
      if (includeEmails) {
        for (final match in emailPattern.allMatches(lineText)) {
          final label = _trimLinkToken(match.group(0) ?? '');
          if (label.isEmpty) continue;
          final end = match.start + label.length;
          final overlaps = occupied.any(
            (span) => span.start < end && span.end > match.start,
          );
          if (overlaps) continue;
          candidates.add((
            start: match.start,
            end: end,
            label: label,
            uri: 'mailto:$label',
          ));
        }
      }
      if (candidates.isEmpty) continue;
      candidates.sort((a, b) => a.start.compareTo(b.start));
      final spans = _wordSpans(line);
      for (final candidate in candidates) {
        var bounds = line.bounds;
        var found = false;
        for (final span in spans) {
          final overlaps =
              span.start < candidate.end && span.end > candidate.start;
          if (!overlaps) continue;
          bounds = found ? bounds.expandToInclude(span.bounds) : span.bounds;
          found = true;
        }
        final linkBounds = bounds.inflate(1);
        var duplicate = false;
        for (var index = 0; index < page.annotations.count; index++) {
          final existing = page.annotations[index];
          if (existing is sf.PdfUriAnnotation &&
              existing.uri == candidate.uri &&
              existing.bounds.overlaps(linkBounds)) {
            duplicate = true;
            break;
          }
        }
        if (duplicate) continue;
        final annotation = sf.PdfUriAnnotation(
          bounds: linkBounds,
          uri: candidate.uri,
        );
        annotation.text = candidate.label;
        annotation.author = 'Dexor';
        page.annotations.add(annotation);
        added++;
      }
    }
    return _saveSyncfusion(
      document,
      'auto_links',
      message: added == 0
          ? 'No new URLs or email addresses were found.'
          : 'Added $added clickable link(s).',
    );
  }

  String _trimLinkToken(String token) {
    var value = token.trim();
    while (value.isNotEmpty && '.,;:!?)]}'.contains(value[value.length - 1])) {
      value = value.substring(0, value.length - 1);
    }
    return value;
  }

  /// Builds an archival PDF/A from flattened page images.
  Future<PdfOperationResult> buildPdfAFromImages(
    List<PdfPickedFile> images, {
    PdfAConformance conformance = PdfAConformance.a2b,
    double dpi = 200,
    List<Size>? pageSizes,
  }) async {
    if (images.isEmpty) {
      throw ArgumentError('No pages were provided for PDF/A export.');
    }
    final level = switch (conformance) {
      PdfAConformance.a1b => sf.PdfConformanceLevel.a1b,
      PdfAConformance.a2b => sf.PdfConformanceLevel.a2b,
      PdfAConformance.a3b => sf.PdfConformanceLevel.a3b,
    };
    final output = sf.PdfDocument(conformanceLevel: level);
    var added = 0;
    for (var index = 0; index < images.length; index++) {
      final decoded = img.decodeImage(images[index].bytes);
      if (decoded == null) continue;
      final jpg = Uint8List.fromList(img.encodeJpg(decoded, quality: 90));
      final size = pageSizes != null && index < pageSizes.length
          ? pageSizes[index]
          : Size(decoded.width * 72.0 / dpi, decoded.height * 72.0 / dpi);
      final section = output.sections!.add();
      section.pageSettings.orientation = size.width > size.height
          ? sf.PdfPageOrientation.landscape
          : sf.PdfPageOrientation.portrait;
      section.pageSettings.size = size;
      final page = section.pages.add();
      page.graphics.drawImage(
        sf.PdfBitmap(jpg),
        Rect.fromLTWH(0, 0, size.width, size.height),
      );
      added++;
    }
    if (added == 0) {
      output.dispose();
      throw ArgumentError('Could not decode any pages for PDF/A export.');
    }
    return _saveSyncfusion(
      output,
      'pdfa',
      message: 'Exported ${conformance.label} with $added flattened page(s).',
    );
  }

  /// Converts a PDF into an archival PDF/A conformance level.
  ///
  /// Pages are rasterized at [dpi] so the output is fully self-contained and
  /// independent of non-embedded fonts in the source document.
  Future<PdfOperationResult> exportPdfA({
    required PdfPickedFile file,
    PdfAConformance conformance = PdfAConformance.a2b,
    double dpi = 200,
  }) async {
    final source = _openDocument(file);
    final count = source.pages.count;
    final sizes = <Size>[
      for (var index = 0; index < count; index++) source.pages[index].size,
    ];
    source.dispose();
    if (count == 0) {
      throw ArgumentError('The selected PDF has no pages.');
    }
    final images = <PdfPickedFile>[];
    var page = 0;
    await for (final raster in Printing.raster(file.bytes, dpi: dpi)) {
      images.add(
        PdfPickedFile(
          name: 'pdfa_page_${page + 1}.png',
          bytes: await raster.toPng(),
        ),
      );
      page++;
    }
    if (images.isEmpty) {
      throw ArgumentError('Could not rasterize any pages for PDF/A export.');
    }
    return buildPdfAFromImages(
      images,
      conformance: conformance,
      dpi: dpi,
      pageSizes: sizes.length == images.length ? sizes : null,
    );
  }

  Future<PdfOperationResult> _templateCrop(
    PdfPickedFile file, {
    required Rect cropRect,
    required PdfPageSelection selection,
  }) async {
    final source = _openDocument(file);
    final output = sf.PdfDocument();
    for (var index = 0; index < source.pages.count; index++) {
      final sourcePage = source.pages[index];
      if (!selection.contains(index)) {
        _copyPage(source, output, index);
        continue;
      }
      output.pageSettings.size = Size(cropRect.width, cropRect.height);
      final page = output.pages.add();
      page.graphics.drawPdfTemplate(
        sourcePage.createTemplate(),
        Offset(-cropRect.left, -cropRect.top),
        sourcePage.size,
      );
    }
    source.dispose();
    return _saveSyncfusion(
      output,
      'crop',
      message: 'Cropped selected pages using PDF templates.',
    );
  }

  Future<PdfOperationResult> _rasterCrop(
    PdfPickedFile file, {
    required Rect cropRect,
    required PdfPageSelection selection,
    required double dpi,
  }) async {
    final source = _openDocument(file);
    final sizes = [
      for (var index = 0; index < source.pages.count; index++)
        source.pages[index].size,
    ];
    source.dispose();
    final document = pw.Document();
    var page = 0;
    await for (final raster in Printing.raster(file.bytes, dpi: dpi)) {
      final decoded = await _decodeRaster(raster);
      final size = sizes[page];
      final image = selection.contains(page)
          ? _cropImage(decoded, cropRect, size)
          : decoded;
      _addImagePage(document, image);
      page++;
    }
    return _result(
      'crop_raster',
      await document.save(),
      PdfOutputFormat.pdf,
      message: 'Raster-cropped $page page(s).',
    );
  }

  Future<PdfOperationResult> _overlayRedact(
    PdfPickedFile file, {
    required List<PdfPlacement> areas,
  }) async {
    final document = _openDocument(file);
    for (final area in areas) {
      final page = document.pages[_validPage(document, area.pageIndex)];
      page.graphics.drawRectangle(
        brush: sf.PdfSolidBrush(sf.PdfColor(0, 0, 0)),
        bounds: area.bounds,
      );
    }
    return _saveSyncfusion(
      document,
      'redact_overlay',
      message: 'Added visual redaction overlays.',
    );
  }

  Future<PdfOperationResult> _secureRasterRedact(
    PdfPickedFile file, {
    required List<PdfPlacement> areas,
    required double dpi,
  }) async {
    final source = _openDocument(file);
    final sizes = [
      for (var index = 0; index < source.pages.count; index++)
        source.pages[index].size,
    ];
    source.dispose();
    final byPage = <int, List<Rect>>{};
    for (final area in areas) {
      byPage.putIfAbsent(area.pageIndex, () => <Rect>[]).add(area.bounds);
    }
    final document = pw.Document();
    var page = 0;
    await for (final raster in Printing.raster(file.bytes, dpi: dpi)) {
      final decoded = await _decodeRaster(raster);
      for (final area in byPage[page] ?? const <Rect>[]) {
        _fillImageRect(decoded, area, sizes[page]);
      }
      _addImagePage(document, decoded);
      page++;
    }
    return _result(
      'redact_secure',
      await document.save(),
      PdfOutputFormat.pdf,
      message: 'Rasterized the document so redacted content is destroyed.',
    );
  }

  Future<PdfOperationResult> _rasterCompress(
    PdfPickedFile file, {
    required double dpi,
    required int jpegQuality,
  }) async {
    final document = pw.Document();
    var page = 0;
    await for (final raster in Printing.raster(file.bytes, dpi: dpi)) {
      final image = await _decodeRaster(raster);
      _addImagePage(document, image, jpegQuality: jpegQuality);
      page++;
    }
    return _result(
      'compress_raster',
      await document.save(),
      PdfOutputFormat.pdf,
      message: 'Raster-compressed $page page(s).',
    );
  }

  sf.PdfDocument _openDocument(PdfPickedFile file, {String? password}) {
    return sf.PdfDocument(inputBytes: file.bytes, password: password);
  }

  void _copyPage(sf.PdfDocument source, sf.PdfDocument output, int index) {
    final sourcePage = source.pages[index];
    output.pageSettings.size = sourcePage.size;
    final page = output.pages.add();
    page.graphics.drawPdfTemplate(
      sourcePage.createTemplate(),
      Offset.zero,
      sourcePage.size,
    );
  }

  String _fileStem(String name) {
    final base = name.split(RegExp(r'[\\/]')).last;
    final dot = base.lastIndexOf('.');
    return dot > 0 ? base.substring(0, dot) : base;
  }

  sf.PdfColor _pdfColorFromHex(
    String hex, {
    List<int> fallback = const [0, 0, 0],
  }) {
    final clean = hex.replaceAll('#', '').trim();
    if (clean.length == 6 || clean.length == 8) {
      final start = clean.length - 6;
      final value = int.tryParse(clean.substring(start), radix: 16);
      if (value != null) {
        return sf.PdfColor(
          (value >> 16) & 0xFF,
          (value >> 8) & 0xFF,
          value & 0xFF,
        );
      }
    }
    return sf.PdfColor(fallback[0], fallback[1], fallback[2]);
  }

  List<({int start, int end, Rect bounds})> _wordSpans(sf.TextLine line) {
    final spans = <({int start, int end, Rect bounds})>[];
    var cursor = 0;
    for (final word in line.wordCollection) {
      final text = word.text;
      if (text.isEmpty) continue;
      var index = line.text.indexOf(text, cursor);
      if (index < 0) index = line.text.indexOf(text);
      if (index < 0) index = cursor;
      final end = math.min(line.text.length, index + text.length);
      spans.add((
        start: index,
        end: math.max(index + 1, end),
        bounds: word.bounds,
      ));
      cursor = end;
    }
    return spans;
  }

  int _validPage(sf.PdfDocument document, int pageIndex) {
    return pageIndex.clamp(0, document.pages.count - 1).toInt();
  }

  Future<PdfOperationResult> _saveSyncfusion(
    sf.PdfDocument document,
    String operation, {
    String? message,
  }) async {
    final bytes = Uint8List.fromList(document.saveSync());
    document.dispose();
    return _result(operation, bytes, PdfOutputFormat.pdf, message: message);
  }

  PdfOperationResult _result(
    String operation,
    Uint8List bytes,
    PdfOutputFormat format, {
    String? message,
  }) {
    return PdfOperationResult(
      name: 'dexor_${operation}_${DateTime.now().millisecondsSinceEpoch}',
      bytes: bytes,
      format: format,
      message: message,
    );
  }

  Future<PdfOperationResult> _zipResults(
    List<PdfOperationResult> results,
    String operation, {
    String? message,
  }) async {
    final archive = Archive();
    for (var index = 0; index < results.length; index++) {
      final result = results[index];
      archive.addFile(ArchiveFile.bytes(result.saveName, result.bytes));
    }
    final bytes = ZipEncoder().encodeBytes(archive);
    return _result(operation, bytes, PdfOutputFormat.zip, message: message);
  }

  sf.PdfPageRotateAngle _rotationForDegrees(int degrees) {
    final normalized = ((degrees % 360) + 360) % 360;
    return switch (normalized) {
      90 => sf.PdfPageRotateAngle.rotateAngle90,
      180 => sf.PdfPageRotateAngle.rotateAngle180,
      270 => sf.PdfPageRotateAngle.rotateAngle270,
      _ => sf.PdfPageRotateAngle.rotateAngle0,
    };
  }

  Future<PdfOperationResult> _imageResultFromRaster(
    PdfRaster raster, {
    required String operation,
    required PdfOutputFormat format,
    required int jpegQuality,
  }) async {
    if (format == PdfOutputFormat.jpg) {
      final image = await _decodeRaster(raster);
      return _result(
        operation,
        Uint8List.fromList(img.encodeJpg(image, quality: jpegQuality)),
        PdfOutputFormat.jpg,
      );
    }
    return _result(operation, await raster.toPng(), PdfOutputFormat.png);
  }

  Future<img.Image> _decodeRaster(PdfRaster raster) async {
    final decoded = img.decodePng(await raster.toPng());
    if (decoded == null) {
      throw StateError('Could not decode rendered PDF page.');
    }
    return decoded;
  }

  Future<List<img.Image>> _loadRasterImages(Uint8List bytes, double dpi) async {
    final loader = rasterLoader;
    if (loader != null) return loader(bytes, dpi);
    final images = <img.Image>[];
    await for (final raster in Printing.raster(bytes, dpi: dpi)) {
      images.add(await _decodeRaster(raster));
    }
    return images;
  }

  img.Image _cropImage(img.Image image, Rect pdfRect, Size pdfPageSize) {
    final x = (pdfRect.left * image.width / pdfPageSize.width)
        .round()
        .clamp(0, image.width - 1)
        .toInt();
    final y = (pdfRect.top * image.height / pdfPageSize.height)
        .round()
        .clamp(0, image.height - 1)
        .toInt();
    final width = (pdfRect.width * image.width / pdfPageSize.width)
        .round()
        .clamp(1, image.width - x)
        .toInt();
    final height = (pdfRect.height * image.height / pdfPageSize.height)
        .round()
        .clamp(1, image.height - y)
        .toInt();
    return img.copyCrop(image, x: x, y: y, width: width, height: height);
  }

  void _fillImageRect(img.Image image, Rect pdfRect, Size pdfPageSize) {
    final x1 = (pdfRect.left * image.width / pdfPageSize.width)
        .round()
        .clamp(0, image.width - 1)
        .toInt();
    final y1 = (pdfRect.top * image.height / pdfPageSize.height)
        .round()
        .clamp(0, image.height - 1)
        .toInt();
    final x2 = ((pdfRect.right) * image.width / pdfPageSize.width)
        .round()
        .clamp(0, image.width - 1)
        .toInt();
    final y2 = ((pdfRect.bottom) * image.height / pdfPageSize.height)
        .round()
        .clamp(0, image.height - 1)
        .toInt();
    img.fillRect(
      image,
      x1: math.min(x1, x2),
      y1: math.min(y1, y2),
      x2: math.max(x1, x2),
      y2: math.max(y1, y2),
      color: img.ColorRgb8(0, 0, 0),
    );
  }

  void _addImagePage(
    pw.Document document,
    img.Image image, {
    int? jpegQuality,
    Size? pageSize,
  }) {
    final bytes = jpegQuality == null
        ? Uint8List.fromList(img.encodePng(image))
        : Uint8List.fromList(img.encodeJpg(image, quality: jpegQuality));
    final pdfImage = pw.MemoryImage(bytes);
    document.addPage(
      pw.Page(
        pageFormat: pdf.PdfPageFormat(
          pageSize?.width ?? image.width.toDouble(),
          pageSize?.height ?? image.height.toDouble(),
        ),
        margin: pw.EdgeInsets.zero,
        build: (_) => pw.FullPage(
          ignoreMargins: true,
          child: pw.Image(pdfImage, fit: pw.BoxFit.contain),
        ),
      ),
    );
  }

  img.Image _diffImages(img.Image imageA, img.Image? imageB) {
    final width = math.max(imageA.width, imageB?.width ?? 0);
    final height = math.max(imageA.height, imageB?.height ?? 0);
    final diff = img.Image(width: width, height: height);
    img.fill(diff, color: img.ColorRgb8(255, 255, 255));
    for (var y = 0; y < height; y++) {
      for (var x = 0; x < width; x++) {
        final hasA = x < imageA.width && y < imageA.height;
        final hasB = imageB != null && x < imageB.width && y < imageB.height;
        if (!hasA || !hasB) {
          diff.setPixel(x, y, img.ColorRgb8(255, 0, 0));
          continue;
        }
        final a = imageA.getPixel(x, y);
        final b = imageB.getPixel(x, y);
        final same = a.r == b.r && a.g == b.g && a.b == b.b && a.a == b.a;
        diff.setPixel(x, y, same ? a : img.ColorRgb8(255, 0, 0));
      }
    }
    return diff;
  }

  String _annotationType(sf.PdfAnnotation annotation) {
    if (annotation is sf.PdfTextMarkupAnnotation) {
      return switch (annotation.textMarkupAnnotationType) {
        sf.PdfTextMarkupAnnotationType.highlight => 'Highlight',
        sf.PdfTextMarkupAnnotationType.underline => 'Underline',
        sf.PdfTextMarkupAnnotationType.strikethrough => 'Strikethrough',
        sf.PdfTextMarkupAnnotationType.squiggly => 'Squiggly',
      };
    }
    if (annotation is sf.PdfPopupAnnotation) return 'Note';
    if (annotation is sf.PdfRectangleAnnotation) return 'Rectangle';
    if (annotation is sf.PdfEllipseAnnotation) return 'Ellipse';
    if (annotation is sf.PdfLineAnnotation) return 'Line';
    if (annotation is sf.PdfPolygonAnnotation) return 'Polygon';
    if (annotation is sf.PdfUriAnnotation) return 'Link';
    return annotation.runtimeType.toString();
  }

  List<String> _fieldOptions(sf.PdfField field) {
    try {
      final List<String> values = [];
      if (field is sf.PdfComboBoxField || field is sf.PdfListBoxField) {
        final items = field is sf.PdfComboBoxField
            ? field.items
            : (field as sf.PdfListBoxField).items;
        for (var i = 0; i < items.count; i++) {
          final item = items[i];
          final value = item.value.trim().isEmpty
              ? item.text.trim()
              : item.value.trim();
          if (value.isNotEmpty) values.add(value);
        }
      } else if (field is sf.PdfRadioButtonListField) {
        final items = field.items;
        for (var i = 0; i < items.count; i++) {
          final value = items[i].value.trim();
          if (value.isNotEmpty) values.add(value);
        }
      }
      return values;
    } catch (_) {
      return const <String>[];
    }
  }

  String _fieldType(sf.PdfField field) {
    if (field is sf.PdfTextBoxField) return 'text';
    if (field is sf.PdfCheckBoxField) return 'checkbox';
    if (field is sf.PdfComboBoxField) return 'combo';
    if (field is sf.PdfRadioButtonListField) return 'radio';
    if (field is sf.PdfListBoxField) return 'list';
    if (field is sf.PdfSignatureField) return 'signature';
    return 'field';
  }

  String _fieldValue(sf.PdfField field) {
    try {
      if (field is sf.PdfTextBoxField) return field.text;
      if (field is sf.PdfCheckBoxField) return field.isChecked.toString();
      if (field is sf.PdfComboBoxField) return field.selectedValue;
      if (field is sf.PdfRadioButtonListField) return field.selectedValue;
      if (field is sf.PdfListBoxField) return field.selectedValues.join(', ');
    } catch (_) {
      return '';
    }
    return '';
  }

  void _setFieldValue(sf.PdfField field, String value) {
    try {
      if (field is sf.PdfTextBoxField) {
        field.text = value;
      } else if (field is sf.PdfCheckBoxField) {
        field.isChecked =
            value.toLowerCase() == 'true' ||
            value == '1' ||
            value.toLowerCase() == 'yes';
      } else if (field is sf.PdfComboBoxField) {
        field.selectedValue = value;
      } else if (field is sf.PdfRadioButtonListField) {
        field.selectedValue = value;
      } else if (field is sf.PdfListBoxField) {
        field.selectedValues = value
            .split(',')
            .map((item) => item.trim())
            .where((item) => item.isNotEmpty)
            .toList();
      }
    } catch (_) {
      // Unsupported field values are skipped so one bad field does not abort the fill.
    }
  }
}

class _SearchableOcrLine {
  const _SearchableOcrLine({
    required this.text,
    required this.left,
    required this.top,
    required this.width,
    required this.height,
    required this.fontSize,
  });

  final String text;
  final double left;
  final double top;
  final double width;
  final double height;
  final double fontSize;
}
