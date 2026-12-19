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

class PdfOperationsService {
  const PdfOperationsService();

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
  }) {
    final bytes = jpegQuality == null
        ? Uint8List.fromList(img.encodePng(image))
        : Uint8List.fromList(img.encodeJpg(image, quality: jpegQuality));
    final pdfImage = pw.MemoryImage(bytes);
    document.addPage(
      pw.Page(
        pageFormat: pdf.PdfPageFormat(
          image.width.toDouble(),
          image.height.toDouble(),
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
