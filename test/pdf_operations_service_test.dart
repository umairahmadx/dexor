import 'dart:convert';
import 'dart:typed_data';
import 'dart:ui';

import 'package:archive/archive.dart';
import 'package:dexor/features/pdf_tools/pdf_operations_service.dart';
import 'package:dexor/features/pdf_tools/pdf_toolkit_models.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as img;
import 'package:syncfusion_flutter_pdf/pdf.dart' as sf;

void main() {
  const service = PdfOperationsService();

  test('creates PDFs and extracts text', () async {
    final created = await service.createPdf(
      title: 'Unit Test',
      body: 'Hello from Dexor',
    );
    final file = _picked('created.pdf', created.bytes);

    expect(service.pageCount(file), 1);
    final extracted = await service.extractText(file);
    expect(
      extracted.replaceAll(RegExp(r'\s+'), ' '),
      contains('Hello from Dexor'),
    );
  });

  test(
    'organizes pages with merge, split, delete, rotate, rearrange, and numbering',
    () async {
      final first = _picked(
        'first.pdf',
        _samplePdf(['First page', 'Second page']),
      );
      final second = _picked('second.pdf', _samplePdf(['Third page']));

      final merged = await service.mergePdfs([first, second]);
      final mergedFile = _picked('merged.pdf', merged.bytes);
      expect(service.pageCount(mergedFile), 3);

      final split = await service.splitPdf(
        mergedFile,
        startPage: 1,
        endPage: 1,
      );
      expect(service.pageCount(_picked('split.pdf', split.bytes)), 1);

      final deleted = await service.deletePages(mergedFile, [0]);
      expect(service.pageCount(_picked('deleted.pdf', deleted.bytes)), 2);

      final rotated = await service.rotatePages(
        mergedFile,
        selection: const PdfPageSelection(allPages: true),
        degrees: 90,
      );
      expect(service.pageCount(_picked('rotated.pdf', rotated.bytes)), 3);

      final rearranged = await service.rearrangePages(mergedFile, [2, 0]);
      expect(service.pageCount(_picked('rearranged.pdf', rearranged.bytes)), 2);

      final numbered = await service.addPageNumbers(mergedFile);
      expect(
        await service.extractText(_picked('numbered.pdf', numbered.bytes)),
        contains('Page 1 of 3'),
      );
    },
  );

  test('edits metadata', () async {
    final input = _picked('metadata.pdf', _samplePdf(['Metadata']));
    final edited = await service.editMetadata(
      file: input,
      metadata: const PdfMetadata(
        title: 'Dexor Title',
        author: 'Dexor Author',
        subject: 'PDF tools',
        keywords: 'pdf,dexor',
        creator: 'Dexor',
      ),
    );

    final metadata = service.readMetadata(_picked('edited.pdf', edited.bytes));
    expect(metadata.title, 'Dexor Title');
    expect(metadata.author, 'Dexor Author');
  });

  test('fills and flattens form fields', () async {
    final input = _picked('form.pdf', _formPdf());
    final fields = service.listFormFields(input);
    expect(fields.single.name, 'full_name');

    final filled = await service.fillForm(
      file: input,
      values: const {'full_name': 'Ada Lovelace'},
      flattenAfterFill: true,
    );
    final filledFile = _picked('filled.pdf', filled.bytes);
    expect(service.listFormFields(filledFile), isEmpty);
    expect(await service.extractText(filledFile), contains('Ada Lovelace'));
  });

  test('protects and unlocks with a known password', () async {
    final input = _picked('secure.pdf', _samplePdf(['Secret']));
    final protected = await service.protectPdf(
      file: input,
      userPassword: 'test1234',
    );
    final unlocked = await service.unlockPdf(
      file: _picked('protected.pdf', protected.bytes),
      password: 'test1234',
    );

    expect(service.pageCount(_picked('unlocked.pdf', unlocked.bytes)), 1);
  });

  test('adds all annotation types including freehand and stamps', () async {
    final input = _picked('notes.pdf', _samplePdf(['Annotate me']));
    final placement = const PdfPlacement(
      pageIndex: 0,
      bounds: Rect.fromLTWH(50, 100, 180, 40),
    );
    for (final type in PdfAnnotationType.values) {
      final result = await service.annotatePdf(
        file: input,
        note: 'Review ${type.name}',
        placement: placement,
        type: type,
        drawingPng: type == PdfAnnotationType.freehand ? _tinyPng() : null,
        colorHex: type == PdfAnnotationType.underline ? '2196F3' : 'FFEB3B',
      );
      expect(result.format, PdfOutputFormat.pdf);
      expect(result.message, contains(type.name));
      expect(service.pageCount(_picked('annotated.pdf', result.bytes)), 1);
    }

    final stamped = await service.addStamp(
      file: input,
      text: 'Approved',
      placement: placement,
      opacity: 0.7,
      rotation: -12,
    );
    expect(stamped.message, contains('APPROVED'));
    expect(service.pageCount(_picked('stamp.pdf', stamped.bytes)), 1);
  });

  test(
    'adds headers and footers with placeholders and first-page skip',
    () async {
      final input = _picked(
        'headers.pdf',
        _samplePdf(['First page', 'Second page']),
      );
      final result = await service.addHeadersFooters(
        file: input,
        config: const PdfHeaderFooterConfig(
          headerLeft: 'CONFIDENTIAL',
          headerRight: '{title}',
          footerCenter: 'Page {page} of {pages}',
          footerRight: '{date}',
        ),
      );
      final text = (await service.extractText(
        _picked('headers.pdf', result.bytes),
      )).replaceAll(RegExp(r'\s+'), ' ');
      expect(text, contains('CONFIDENTIAL'));
      expect(text, contains('Page 1 of 2'));
      expect(text, contains('Page 2 of 2'));

      final skipped = await service.addHeadersFooters(
        file: input,
        config: const PdfHeaderFooterConfig(
          headerCenter: 'MARKER',
          footerCenter: 'Page {page} of {pages}',
          skipFirstPage: true,
          margin: 30,
          fontSize: 9,
        ),
      );
      final skippedText = (await service.extractText(
        _picked('headers.pdf', skipped.bytes),
      )).replaceAll(RegExp(r'\s+'), ' ');
      expect(skippedText, contains('Page 2 of 2'));
      expect(skippedText, isNot(contains('Page 1 of 2')));
    },
  );

  test('searches and redacts literal and regex matches', () async {
    final input = _picked(
      'search.pdf',
      _samplePdf(['Sensitive data and public info']),
    );
    final literal = await service.searchAndRedact(
      file: input,
      query: 'Sensitive',
      mode: PdfFidelityMode.preserveStructure,
    );
    expect(literal.message, contains('1 match'));

    final regex = await service.searchAndRedact(
      file: input,
      query: 'Sensitive|public',
      useRegex: true,
      caseSensitive: false,
      mode: PdfFidelityMode.preserveStructure,
    );
    expect(regex.message, contains('2 match'));

    final whole = await service.searchAndRedact(
      file: input,
      query: 'Sensi',
      wholeWord: true,
      mode: PdfFidelityMode.preserveStructure,
    );
    expect(whole.message, contains('No matches found'));

    final noMatch = await service.searchAndRedact(
      file: input,
      query: 'not-there',
      mode: PdfFidelityMode.preserveStructure,
    );
    expect(noMatch.message, contains('No matches found'));
    expect(service.pageCount(_picked('search.pdf', noMatch.bytes)), 1);
  });

  test('batch processes PDFs into a zip', () async {
    final files = [
      _picked('one.pdf', _samplePdf(['Alpha'])),
      _picked('two.pdf', _samplePdf(['Beta'])),
    ];
    final progress = <int>[];
    final extracted = await service.batchPdfs(
      files: files,
      operation: PdfBatchOperation.extractText,
      onProgress: (done, total, name) => progress.add(done),
    );
    expect(extracted.format, PdfOutputFormat.zip);
    expect(progress, [1, 2]);
    final archive = ZipDecoder().decodeBytes(extracted.bytes);
    expect(archive.files.length, 2);
    final names = archive.files.map((file) => file.name).toList();
    expect(names, containsAll(['one_text.txt', 'two_text.txt']));
    final content = utf8.decode(
      archive.files.firstWhere((file) => file.name == 'one_text.txt').content,
    );
    expect(content, contains('Alpha'));

    final rotated = await service.batchPdfs(
      files: files,
      operation: PdfBatchOperation.rotate,
      degrees: 90,
    );
    final rotatedArchive = ZipDecoder().decodeBytes(rotated.bytes);
    expect(rotatedArchive.files.length, 2);
    expect(
      rotatedArchive.files.map((file) => file.name),
      containsAll(['one_rotated.pdf', 'two_rotated.pdf']),
    );

    final docx = await service.batchPdfs(
      files: files,
      operation: PdfBatchOperation.pdfToDocx,
    );
    final docxArchive = ZipDecoder().decodeBytes(docx.bytes);
    expect(
      docxArchive.files.map((file) => file.name),
      containsAll(['one.docx', 'two.docx']),
    );
    final oneDocx = Uint8List.fromList(
      docxArchive.files.firstWhere((file) => file.name == 'one.docx').content
          as List<int>,
    );
    final innerDocx = ZipDecoder().decodeBytes(oneDocx);
    final wordXml = utf8.decode(
      innerDocx.files
              .firstWhere((file) => file.name == 'word/document.xml')
              .content
          as List<int>,
    );
    expect(wordXml, contains('Alpha'));

    final inkImage = img.Image(width: 100, height: 140);
    img.fill(inkImage, color: img.ColorRgb8(255, 255, 255));
    img.fillRect(
      inkImage,
      x1: 20,
      y1: 20,
      x2: 79,
      y2: 119,
      color: img.ColorRgb8(30, 30, 30),
    );
    final rasterService = PdfOperationsService(
      rasterLoader: (_, _) async => [inkImage],
    );
    final grayscale = await rasterService.batchPdfs(
      files: files,
      operation: PdfBatchOperation.grayscale,
    );
    expect(
      ZipDecoder().decodeBytes(grayscale.bytes).files.map((file) => file.name),
      containsAll(['one_grayscale.pdf', 'two_grayscale.pdf']),
    );
    final trimmed = await rasterService.batchPdfs(
      files: files,
      operation: PdfBatchOperation.trimMargins,
    );
    expect(
      ZipDecoder().decodeBytes(trimmed.bytes).files.map((file) => file.name),
      containsAll(['one_trimmed.pdf', 'two_trimmed.pdf']),
    );
    final cleaned = await rasterService.batchPdfs(
      files: files,
      operation: PdfBatchOperation.removeBlankPages,
    );
    final cleanedArchive = ZipDecoder().decodeBytes(cleaned.bytes);
    final cleanedNames = cleanedArchive.files.map((file) => file.name);
    expect(cleanedNames, containsAll(['one_cleaned.pdf', 'two_cleaned.pdf']));
  });

  test('reads and writes bookmarks', () async {
    final input = _picked(
      'bookmarks.pdf',
      _samplePdf(['Page one', 'Page two', 'Page three']),
    );
    final result = await service.writeBookmarks(
      file: input,
      bookmarks: const [
        PdfBookmarkEntry(title: 'Intro', pageIndex: 0),
        PdfBookmarkEntry(title: 'Details', pageIndex: 2),
      ],
    );
    final bookmarks = service.listBookmarks(
      _picked('bookmarks.pdf', result.bytes),
    );
    expect(bookmarks.length, 2);
    expect(bookmarks[0].title, 'Intro');
    expect(bookmarks[0].pageIndex, 0);
    expect(bookmarks[1].title, 'Details');
    expect(bookmarks[1].pageIndex, 2);
  });

  test('inserts, duplicates, and extracts pages', () async {
    final input = _picked('pages.pdf', _samplePdf(['One', 'Two']));

    final inserted = await service.insertBlankPages(
      file: input,
      beforePage: 1,
      count: 2,
    );
    expect(service.pageCount(_picked('p.pdf', inserted.bytes)), 4);

    final duplicated = await service.duplicatePages(
      file: input,
      pageIndices: const [0, 1],
    );
    expect(service.pageCount(_picked('p.pdf', duplicated.bytes)), 4);

    final extracted = await service.extractPages(
      file: input,
      pageIndices: const [1],
    );
    final extractedFile = _picked('p.pdf', extracted.bytes);
    expect(service.pageCount(extractedFile), 1);
    expect(await service.extractText(extractedFile), contains('Two'));
  });

  test('adds, renames, and deletes interactive form fields', () async {
    final input = _picked('form_edit.pdf', _samplePdf(['Form page']));
    final bounds = const Rect.fromLTWH(60, 120, 180, 24);

    final withText = await service.addFormField(
      file: input,
      field: const PdfFormFieldDraft(
        name: 'customer_name',
        type: PdfFormFieldType.text,
        pageIndex: 0,
        bounds: Rect.fromLTWH(60, 80, 180, 24),
        value: 'Ada',
      ),
    );
    final textFile = _picked('f.pdf', withText.bytes);
    final withCheckbox = await service.addFormField(
      file: textFile,
      field: const PdfFormFieldDraft(
        name: 'agree',
        type: PdfFormFieldType.checkbox,
        pageIndex: 0,
        bounds: Rect.fromLTWH(60, 120, 18, 18),
        value: 'true',
      ),
    );
    final checkFile = _picked('f.pdf', withCheckbox.bytes);
    final withCombo = await service.addFormField(
      file: checkFile,
      field: PdfFormFieldDraft(
        name: 'plan',
        type: PdfFormFieldType.combo,
        pageIndex: 0,
        bounds: bounds,
        value: 'Pro',
        options: const ['Free', 'Pro'],
      ),
    );
    final comboFile = _picked('f.pdf', withCombo.bytes);
    final comboFields = service.listFormFields(comboFile);
    expect(
      comboFields.map((field) => field.name),
      containsAll(['customer_name', 'agree', 'plan']),
    );
    expect(
      comboFields.firstWhere((field) => field.name == 'plan').options,
      containsAll(['Free', 'Pro']),
    );

    final renamed = await service.renameFormField(
      file: comboFile,
      oldName: 'customer_name',
      newName: 'client_name',
    );
    final renamedFile = _picked('f.pdf', renamed.bytes);
    expect(
      service.listFormFields(renamedFile).map((field) => field.name),
      contains('client_name'),
    );

    final deleted = await service.deleteFormField(
      file: renamedFile,
      name: 'agree',
    );
    final finalNames = service
        .listFormFields(_picked('f.pdf', deleted.bytes))
        .map((field) => field.name)
        .toList();
    expect(finalNames, isNot(contains('agree')));
    expect(finalNames, containsAll(['client_name', 'plan']));
  });

  test('protects with only an owner password', () async {
    final input = _picked('owner.pdf', _samplePdf(['Owner locked']));
    final protected = await service.protectPdf(
      file: input,
      userPassword: '',
      ownerPassword: 'owner-secret',
      allowEditing: true,
      allowAnnotations: true,
      allowAssembling: true,
      allowAccessibility: true,
    );
    final unlocked = await service.unlockPdf(
      file: _picked('owner.pdf', protected.bytes),
      password: 'owner-secret',
    );
    expect(service.pageCount(_picked('owner.pdf', unlocked.bytes)), 1);
  });

  test('imposes pages with N-up layouts', () async {
    final input = _picked(
      'nup.pdf',
      _samplePdf(['Page 1', 'Page 2', 'Page 3', 'Page 4', 'Page 5']),
    );
    final fourUp = await service.imposeNUp(
      file: input,
      layout: PdfNUpLayout.fourUp,
      pageSize: PdfScanPageSize.a4,
    );
    expect(service.pageCount(_picked('nup.pdf', fourUp.bytes)), 2);
    final fourDoc = sf.PdfDocument(inputBytes: fourUp.bytes);
    expect(fourDoc.pages[0].size.width, closeTo(595.28, 1));
    expect(fourDoc.pages[0].size.height, closeTo(841.89, 1));
    fourDoc.dispose();
    final fourText = await service.extractText(
      _picked('nup.pdf', fourUp.bytes),
    );
    expect(fourText, contains('Page 5'));

    final twoUp = await service.imposeNUp(
      file: input,
      layout: PdfNUpLayout.twoUpHorizontal,
      pageSize: PdfScanPageSize.a4,
    );
    final twoDoc = sf.PdfDocument(inputBytes: twoUp.bytes);
    expect(twoDoc.pages.count, 3);
    expect(twoDoc.pages[0].size.width, closeTo(841.89, 1));
    expect(twoDoc.pages[0].size.height, closeTo(595.28, 1));
    twoDoc.dispose();
  });

  test('resizes pages to standard sizes and percentage', () async {
    final inputBytes = _samplePdf(['Resize me']);
    final input = _picked('resize.pdf', inputBytes);
    final original = sf.PdfDocument(inputBytes: inputBytes);
    final originalSize = original.pages[0].size;
    original.dispose();

    final a4 = await service.resizePages(
      file: input,
      mode: PdfPageResizeMode.fitA4,
    );
    final a4File = _picked('resize.pdf', a4.bytes);
    final a4Doc = sf.PdfDocument(inputBytes: a4.bytes);
    expect(a4Doc.pages[0].size.width, closeTo(595.28, 1));
    expect(a4Doc.pages[0].size.height, closeTo(841.89, 1));
    a4Doc.dispose();
    expect(await service.extractText(a4File), contains('Resize me'));

    final half = await service.resizePages(
      file: input,
      mode: PdfPageResizeMode.scalePercent,
      percent: 50,
    );
    final halfDoc = sf.PdfDocument(inputBytes: half.bytes);
    expect(halfDoc.pages[0].size.width, closeTo(originalSize.width * 0.5, 1));
    expect(halfDoc.pages[0].size.height, closeTo(originalSize.height * 0.5, 1));
    halfDoc.dispose();
  });

  test('splits PDF into multiple files bundled in a ZIP', () async {
    final input = _picked(
      'document.pdf',
      _samplePdf(['One', 'Two', 'Three', 'Four', 'Five']),
    );
    final chunked = await service.splitPdfIntoFiles(
      file: input,
      mode: PdfSplitMode.everyNPages,
      chunkSize: 2,
    );
    expect(chunked.format, PdfOutputFormat.zip);
    final archive = ZipDecoder().decodeBytes(chunked.bytes);
    expect(archive.files.length, 3);
    final names = archive.files.map((file) => file.name).toList();
    expect(
      names,
      containsAll([
        'document_pages_1-2.pdf',
        'document_pages_3-4.pdf',
        'document_page_5.pdf',
      ]),
    );
    final firstBytes = Uint8List.fromList(
      archive.files
              .firstWhere((file) => file.name == 'document_pages_1-2.pdf')
              .content
          as List<int>,
    );
    expect(service.pageCount(_picked('x.pdf', firstBytes)), 2);
    final lastBytes = Uint8List.fromList(
      archive.files
              .firstWhere((file) => file.name == 'document_page_5.pdf')
              .content
          as List<int>,
    );
    expect(
      await service.extractText(_picked('x.pdf', lastBytes)),
      contains('Five'),
    );

    final ranged = await service.splitPdfIntoFiles(
      file: input,
      mode: PdfSplitMode.ranges,
      ranges: const [
        PdfPageRange(start: 0, end: 1),
        PdfPageRange(start: 3, end: 3),
      ],
    );
    final rangedArchive = ZipDecoder().decodeBytes(ranged.bytes);
    expect(rangedArchive.files.length, 2);
    expect(
      rangedArchive.files.map((file) => file.name),
      containsAll(['document_pages_1-2.pdf', 'document_page_4.pdf']),
    );
  });

  test('lists, adds, and extracts PDF attachments', () async {
    final input = _picked('attach.pdf', _samplePdf(['Attachment host']));
    final extra = [
      _picked('notes.txt', Uint8List.fromList(utf8.encode('hello notes'))),
      _picked('data.csv', Uint8List.fromList(utf8.encode('a,b\n1,2'))),
    ];
    final updated = await service.addAttachments(
      file: input,
      attachments: extra,
    );
    final attachedFile = _picked('attach.pdf', updated.bytes);
    final info = service.listAttachments(attachedFile);
    expect(info.length, 2);
    expect(
      info.map((item) => item.name),
      containsAll(['notes.txt', 'data.csv']),
    );
    expect(
      info.firstWhere((item) => item.name == 'notes.txt').size,
      utf8.encode('hello notes').length,
    );

    final extracted = await service.extractAttachments(attachedFile);
    expect(extracted.format, PdfOutputFormat.zip);
    final archive = ZipDecoder().decodeBytes(extracted.bytes);
    expect(archive.files.length, 2);
    final notes = archive.files.firstWhere((file) => file.name == 'notes.txt');
    expect(utf8.decode(notes.content as List<int>), 'hello notes');
  });

  test('exports annotations to JSON and CSV', () async {
    final input = _picked('notes.pdf', _samplePdf(['Annotated page']));
    final highlighted = await service.annotatePdf(
      file: input,
      note: 'Review, please',
      placement: const PdfPlacement(
        pageIndex: 0,
        bounds: Rect.fromLTWH(40, 40, 120, 20),
      ),
      type: PdfAnnotationType.highlight,
    );
    final noted = await service.annotatePdf(
      file: _picked('notes.pdf', highlighted.bytes),
      note: 'Note "quoted"',
      placement: const PdfPlacement(
        pageIndex: 0,
        bounds: Rect.fromLTWH(40, 100, 140, 30),
      ),
      type: PdfAnnotationType.note,
    );
    final annotatedFile = _picked('notes.pdf', noted.bytes);

    final jsonResult = await service.exportAnnotations(annotatedFile);
    expect(jsonResult.format, PdfOutputFormat.json);
    final jsonItems = json.decode(utf8.decode(jsonResult.bytes)) as List;
    expect(jsonItems.length, 2);
    expect(jsonItems.first['page'], 1);
    expect(jsonItems.first['type'], 'Highlight');
    expect(jsonItems.first['text'], 'Review, please');
    expect(jsonItems.last['type'], 'Note');
    expect(jsonItems.last['text'], 'Note "quoted"');

    final csvResult = await service.exportAnnotations(annotatedFile, csv: true);
    expect(csvResult.format, PdfOutputFormat.csv);
    final csv = utf8.decode(csvResult.bytes);
    expect(csv, startsWith('page,type,author,text'));
    expect(csv, contains('"Review, please"'));
    expect(csv, contains('Note ""quoted""'));
  });

  test('lists and deletes annotations by page and across document', () async {
    final base = _picked('annotations.pdf', _samplePdf(['First', 'Second']));
    final withNote = await service.annotatePdf(
      file: base,
      note: 'Note one',
      placement: const PdfPlacement(
        pageIndex: 0,
        bounds: Rect.fromLTWH(40, 80, 140, 30),
      ),
      type: PdfAnnotationType.note,
    );
    final withNoteFile = _picked('a.pdf', withNote.bytes);
    final withHighlight = await service.annotatePdf(
      file: withNoteFile,
      note: 'Highlight two',
      placement: const PdfPlacement(
        pageIndex: 1,
        bounds: Rect.fromLTWH(40, 80, 160, 24),
      ),
      type: PdfAnnotationType.highlight,
    );
    final bothFile = _picked('a.pdf', withHighlight.bytes);
    final annotations = service.listAnnotations(bothFile);
    expect(annotations.length, 2);
    expect(annotations[0].pageIndex, 0);
    expect(annotations[0].type, 'Note');
    expect(annotations[0].text, 'Note one');
    expect(annotations[1].pageIndex, 1);
    expect(annotations[1].type, 'Highlight');
    expect(annotations[1].text, 'Highlight two');

    final pageCleared = await service.deleteAnnotations(
      file: bothFile,
      allPages: false,
      pageIndex: 0,
    );
    final afterPage = service.listAnnotations(
      _picked('a.pdf', pageCleared.bytes),
    );
    expect(afterPage.length, 1);
    expect(afterPage.single.pageIndex, 1);

    final allCleared = await service.deleteAnnotations(
      file: _picked('a.pdf', pageCleared.bytes),
    );
    expect(
      service.listAnnotations(_picked('a.pdf', allCleared.bytes)),
      isEmpty,
    );
  });

  test('updates existing form field properties', () async {
    final input = _picked('form.pdf', _formPdf());
    final updated = await service.updateFormField(
      file: input,
      update: const PdfFormFieldUpdate(
        name: 'full_name',
        bounds: Rect.fromLTWH(120, 90, 260, 28),
        readOnly: true,
        tooltip: 'Enter full legal name',
        maxLength: 40,
      ),
    );
    final document = sf.PdfDocument(inputBytes: updated.bytes);
    final field = document.form.fields[0] as sf.PdfTextBoxField;
    expect(field.bounds.left, closeTo(120, 1));
    expect(field.bounds.top, closeTo(90, 1));
    expect(field.bounds.width, closeTo(260, 1));
    expect(field.bounds.height, closeTo(28, 1));
    expect(field.readOnly, isTrue);
    expect(field.tooltip, 'Enter full legal name');
    expect(field.maxLength, 40);
    document.dispose();
    expect(
      () => service.updateFormField(
        file: input,
        update: const PdfFormFieldUpdate(name: 'missing'),
      ),
      throwsArgumentError,
    );
  });

  test('imposes booklet pages with correct fold order and blanks', () async {
    final input = _picked(
      'booklet.pdf',
      _samplePdf(['Page 1', 'Page 2', 'Page 3', 'Page 4', 'Page 5']),
    );
    final result = await service.imposeNUp(
      file: input,
      layout: PdfNUpLayout.booklet,
      pageSize: PdfScanPageSize.a4,
    );
    expect(service.pageCount(_picked('booklet.pdf', result.bytes)), 4);
    final document = sf.PdfDocument(inputBytes: result.bytes);
    expect(document.pages[0].size.width, closeTo(841.89, 1));
    expect(document.pages[0].size.height, closeTo(595.28, 1));
    document.dispose();

    final pages = await service.extractText(
      _picked('booklet.pdf', result.bytes),
    );
    expect(pages, contains('Page 1'));
    expect(pages, contains('Page 5'));
    // Page 4 and 5 must share the final output side.
    final lastPagePdf = await service.extractPages(
      file: _picked('booklet.pdf', result.bytes),
      pageIndices: const [3],
    );
    final lastText = await service.extractText(
      _picked('last.pdf', lastPagePdf.bytes),
    );
    expect(lastText, contains('Page 4'));
    expect(lastText, contains('Page 5'));
  });

  test('adds configurable Bates numbering with skip cover', () async {
    final input = _picked(
      'bates.pdf',
      _samplePdf(['Cover', 'Motion', 'Exhibit']),
    );
    final numbered = await service.addBatesNumbering(
      file: input,
      prefix: 'INV-',
      suffix: '-X',
      startNumber: 5,
      digits: 4,
    );
    final text = await service.extractText(
      _picked('bates.pdf', numbered.bytes),
    );
    expect(text, contains('INV-0005-X'));
    expect(text, contains('INV-0006-X'));
    expect(text, contains('INV-0007-X'));

    final skipped = await service.addBatesNumbering(
      file: input,
      prefix: 'BATE',
      startNumber: 1,
      digits: 3,
      skipFirstPage: true,
    );
    final skippedText = await service.extractText(
      _picked('bates.pdf', skipped.bytes),
    );
    expect(skippedText, contains('BATE002'));
    expect(skippedText, contains('BATE003'));
    expect(skippedText, isNot(contains('BATE001')));
  });

  test('inserts pages from another PDF at a chosen position', () async {
    final primary = _picked(
      'primary.pdf',
      _samplePdf(['Primary 1', 'Primary 2', 'Primary 3']),
    );
    final source = _picked('source.pdf', _samplePdf(['Source A', 'Source B']));

    final inserted = await service.insertPdfPages(
      file: primary,
      source: source,
      beforePage: 1,
      pageIndices: const [1],
    );
    final insertedFile = _picked('inserted.pdf', inserted.bytes);
    expect(service.pageCount(insertedFile), 4);
    final pageTwo = await service.extractPages(
      file: insertedFile,
      pageIndices: const [1],
    );
    expect(
      await service.extractText(_picked('p2.pdf', pageTwo.bytes)),
      contains('Source B'),
    );
    final pageThree = await service.extractPages(
      file: insertedFile,
      pageIndices: const [2],
    );
    expect(
      await service.extractText(_picked('p3.pdf', pageThree.bytes)),
      contains('Primary 2'),
    );

    final appended = await service.insertPdfPages(
      file: primary,
      source: source,
      beforePage: 10,
    );
    final appendedFile = _picked('appended.pdf', appended.bytes);
    expect(service.pageCount(appendedFile), 5);
    final lastPage = await service.extractPages(
      file: appendedFile,
      pageIndices: const [4],
    );
    expect(
      await service.extractText(_picked('last.pdf', lastPage.bytes)),
      contains('Source B'),
    );
  });

  test('adds clickable web link annotations', () async {
    final input = _picked('links.pdf', _samplePdf(['Visit site']));
    final linked = await service.addLink(
      file: input,
      url: 'example.com/docs',
      label: 'Docs link',
      placement: const PdfPlacement(
        pageIndex: 0,
        bounds: Rect.fromLTWH(50, 100, 180, 24),
      ),
    );
    final linkedFile = _picked('links.pdf', linked.bytes);
    final annotations = service.listAnnotations(linkedFile);
    expect(annotations.length, 1);
    expect(annotations.single.type, 'Link');
    expect(annotations.single.text, 'Docs link');
    expect(annotations.single.pageIndex, 0);

    final document = sf.PdfDocument(inputBytes: linked.bytes);
    final annotation = document.pages[0].annotations[0] as sf.PdfUriAnnotation;
    expect(annotation.uri, 'https://example.com/docs');
    expect(annotation.bounds.left, closeTo(50, 1));
    document.dispose();
  });

  test('exports archival PDF/A conformance files from images', () async {
    final pages = [
      _picked('page1.png', _tinyPng(width: 120, height: 160)),
      _picked('page2.png', _tinyPng(width: 120, height: 160)),
    ];
    final exported = await service.buildPdfAFromImages(
      pages,
      conformance: PdfAConformance.a2b,
      pageSizes: const [Size(595, 842), Size(595, 842)],
    );
    final exportedFile = _picked('archival_a.pdf', exported.bytes);
    expect(exported.message, contains('PDF/A-2b'));
    expect(service.pageCount(exportedFile), 2);
    final raw = latin1.decode(exported.bytes, allowInvalid: true);
    expect(
      raw.contains('GTS_PDFA1') ||
          raw.contains('OutputIntents') ||
          raw.contains('pdfaid'),
      isTrue,
    );
    final doc = sf.PdfDocument(inputBytes: exported.bytes);
    expect(doc.pages[0].size.width, closeTo(595, 1));
    expect(doc.pages[0].size.height, closeTo(842, 1));
    doc.dispose();

    final a1 = await service.buildPdfAFromImages(
      pages,
      conformance: PdfAConformance.a1b,
      pageSizes: const [Size(595, 842), Size(595, 842)],
    );
    expect(a1.message, contains('PDF/A-1b'));
  });

  test('reads and writes nested bookmark hierarchies', () async {
    final input = _picked(
      'nested.pdf',
      _samplePdf(['Page one', 'Page two', 'Page three']),
    );
    final result = await service.writeBookmarks(
      file: input,
      bookmarks: const [
        PdfBookmarkEntry(title: 'Intro', pageIndex: 0),
        PdfBookmarkEntry(title: 'Sub A', pageIndex: 1, level: 1),
        PdfBookmarkEntry(title: 'Sub B', pageIndex: 1, level: 1),
        PdfBookmarkEntry(title: 'Appendix', pageIndex: 2),
      ],
    );
    final bookmarks = service.listBookmarks(
      _picked('nested.pdf', result.bytes),
    );
    expect(bookmarks.length, 4);
    expect(bookmarks.map((entry) => entry.title), [
      'Intro',
      'Sub A',
      'Sub B',
      'Appendix',
    ]);
    expect(bookmarks.map((entry) => entry.level), [0, 1, 1, 0]);
    expect(bookmarks[0].pageIndex, 0);
    expect(bookmarks[1].pageIndex, 1);
    expect(bookmarks[3].pageIndex, 2);
  });

  test('adds custom page numbers with position and skip cover', () async {
    final input = _picked('numbers.pdf', _samplePdf(['One', 'Two', 'Three']));
    final numbered = await service.addPageNumbers(
      input,
      format: 'No. {page}/{pages}',
      startNumber: 5,
      skipFirstPage: true,
      position: PdfPageNumberPosition.topRight,
      fontSize: 9,
      margin: 30,
    );
    final text = await service.extractText(
      _picked('numbers.pdf', numbered.bytes),
    );
    expect(text, contains('No. 6/3'));
    expect(text, contains('No. 7/3'));
    expect(text, isNot(contains('No. 5/3')));
  });

  test(
    'flattens form fields only while keeping annotations editable',
    () async {
      final input = _picked('form.pdf', _formPdf());
      final filled = await service.fillForm(
        file: input,
        values: const {'full_name': 'Ada Lovelace'},
        flattenAfterFill: false,
      );
      final annotated = await service.annotatePdf(
        file: _picked('form.pdf', filled.bytes),
        note: 'Keep this markup',
        placement: const PdfPlacement(
          pageIndex: 0,
          bounds: Rect.fromLTWH(50, 80, 120, 20),
        ),
        type: PdfAnnotationType.highlight,
      );
      final before = _picked('form.pdf', annotated.bytes);
      expect(service.listFormFields(before), isNotEmpty);
      expect(service.listAnnotations(before).length, 1);

      final result = await service.flattenForms(before);
      expect(result.message, contains('Flattened 1 form field'));
      final after = _picked('form.pdf', result.bytes);
      expect(service.listFormFields(after), isEmpty);
      expect(service.listAnnotations(after).length, 1);
      expect(await service.extractText(after), contains('Ada Lovelace'));
    },
  );

  test('flattens annotations while keeping form fields editable', () async {
    final input = _picked('form.pdf', _formPdf());
    final annotated = await service.annotatePdf(
      file: input,
      note: 'Sticky note',
      placement: const PdfPlacement(
        pageIndex: 0,
        bounds: Rect.fromLTWH(60, 120, 120, 30),
      ),
      type: PdfAnnotationType.note,
    );
    final annotatedFile = _picked('form.pdf', annotated.bytes);
    final highlighted = await service.annotatePdf(
      file: annotatedFile,
      note: 'Highlight text',
      placement: const PdfPlacement(
        pageIndex: 0,
        bounds: Rect.fromLTWH(40, 40, 120, 20),
      ),
      type: PdfAnnotationType.highlight,
    );
    final bothFile = _picked('form.pdf', highlighted.bytes);
    expect(service.listAnnotations(bothFile).length, 2);
    expect(service.listFormFields(bothFile).single.name, 'full_name');

    final flattened = await service.flattenAnnotations(bothFile);
    final flatFile = _picked('form.pdf', flattened.bytes);
    expect(service.listAnnotations(flatFile), isEmpty);
    expect(service.listFormFields(flatFile).single.name, 'full_name');
  });

  test('builds searchable PDF with invisible OCR text layer', () async {
    final bytes = _tinyPng(width: 240, height: 360);
    final result = await service.buildSearchablePdf([
      PdfSearchablePage(
        image: _picked('scan_page.jpg', bytes),
        lines: const [
          PdfOcrTextLine(
            text: 'Invoice total 42',
            bounds: Rect.fromLTWH(30, 60, 180, 24),
          ),
          PdfOcrTextLine(
            text: 'Searchable layer',
            bounds: Rect.fromLTWH(30, 120, 180, 24),
          ),
        ],
      ),
    ], pageSize: PdfScanPageSize.a4);
    expect(result.message, contains('2 OCR line'));
    final extracted = await service.extractText(
      _picked('searchable.pdf', result.bytes),
    );
    expect(extracted, contains('Invoice total 42'));
    expect(extracted, contains('Searchable layer'));

    final fit = await service.buildSearchablePdf([
      PdfSearchablePage(
        image: _picked('scan_page.jpg', bytes),
        lines: const [
          PdfOcrTextLine(
            text: 'Page text',
            bounds: Rect.fromLTWH(10, 10, 80, 14),
          ),
        ],
      ),
    ], pageSize: PdfScanPageSize.fitImage);
    final document = sf.PdfDocument(inputBytes: fit.bytes);
    expect(document.pages[0].size.width, closeTo(240, 1));
    expect(document.pages[0].size.height, closeTo(360, 1));
    document.dispose();
  });

  test('converts a PDF into an editable Word document', () async {
    final input = _picked(
      'report.pdf',
      _samplePdf(['Quarterly report', 'Second page content']),
    );
    final result = await service.pdfToDocx(input);
    expect(result.format, PdfOutputFormat.docx);
    expect(result.extension, 'docx');
    expect(result.saveName, endsWith('.docx'));
    expect(result.message, contains('Word'));

    final archive = ZipDecoder().decodeBytes(result.bytes);
    final names = archive.files.map((file) => file.name).toList();
    expect(
      names,
      containsAll(['[Content_Types].xml', '_rels/.rels', 'word/document.xml']),
    );
    final documentXml = utf8.decode(
      archive.files
              .firstWhere((file) => file.name == 'word/document.xml')
              .content
          as List<int>,
    );
    expect(documentXml, contains('Quarterly report'));
    expect(documentXml, contains('Second page content'));
    expect(documentXml, contains('w:br w:type="page"'));
  });

  test('auto-detects URLs and email addresses as clickable links', () async {
    final input = _picked(
      'autolinks.pdf',
      _samplePdf(['Visit https://dexor.app or mail team@dexor.app now']),
    );
    final result = await service.autoDetectLinks(input);
    expect(result.format, PdfOutputFormat.pdf);
    expect(result.message, contains('2 clickable link'));

    final linkedFile = _picked('autolinks.pdf', result.bytes);
    final annotations = service.listAnnotations(linkedFile);
    expect(annotations.where((item) => item.type == 'Link').length, 2);
    final document = sf.PdfDocument(inputBytes: result.bytes);
    final uris = <String>[];
    final page = document.pages[0];
    for (var index = 0; index < page.annotations.count; index++) {
      final annotation = page.annotations[index];
      if (annotation is sf.PdfUriAnnotation) uris.add(annotation.uri);
    }
    expect(uris, containsAll(['https://dexor.app', 'mailto:team@dexor.app']));
    document.dispose();

    final emailsOnly = await service.autoDetectLinks(input, includeUrls: false);
    expect(emailsOnly.message, contains('1 clickable link'));
    final emailDoc = sf.PdfDocument(inputBytes: emailsOnly.bytes);
    expect(emailDoc.pages[0].annotations.count, 1);
    emailDoc.dispose();

    await expectLater(
      service.autoDetectLinks(input, includeUrls: false, includeEmails: false),
      throwsArgumentError,
    );
  });

  test('compresses a PDF toward a target size', () async {
    final noisy = img.Image(width: 240, height: 320);
    for (var y = 0; y < noisy.height; y++) {
      for (var x = 0; x < noisy.width; x++) {
        noisy.setPixelRgb(
          x,
          y,
          (x * 7 + y * 3) & 255,
          (x * 5 + y * 11) & 255,
          (x * 13 + y * 2) & 255,
        );
      }
    }
    final rasterService = PdfOperationsService(
      rasterLoader: (_, _) async => [noisy],
    );
    final input = _picked('large.pdf', _samplePdf(['Target size']));
    final result = await rasterService.compressPdfToTarget(
      input,
      targetKB: 40,
      dpi: 72,
    );
    expect(result.format, PdfOutputFormat.pdf);
    expect(result.message, contains('target 40 KB'));
    expect(result.bytes.length, lessThanOrEqualTo(40 * 1024));
    final compressedFile = _picked('small.pdf', result.bytes);
    expect(service.pageCount(compressedFile), 1);
    final doc = sf.PdfDocument(inputBytes: result.bytes);
    expect(doc.pages[0].size.width, closeTo(595, 2));
    expect(doc.pages[0].size.height, closeTo(842, 2));
    doc.dispose();

    await expectLater(
      rasterService.compressPdfToTarget(input, targetKB: 0),
      throwsArgumentError,
    );
  });

  test('trims white margins and converts PDFs to grayscale or mono', () async {
    final sourceImage = img.Image(width: 200, height: 300);
    img.fill(sourceImage, color: img.ColorRgb8(255, 255, 255));
    img.fillRect(
      sourceImage,
      x1: 50,
      y1: 60,
      x2: 149,
      y2: 239,
      color: img.ColorRgb8(20, 120, 220),
    );
    final trimmedImage = service.trimImageMargins(
      sourceImage,
      thresholdPercent: 96,
      paddingPixels: 5,
    );
    expect(trimmedImage.width, 110);
    expect(trimmedImage.height, 190);

    final gray = service.convertImageColor(
      sourceImage,
      PdfGrayscaleMode.grayscale,
    );
    final grayContent = gray.getPixel(60, 70);
    expect(grayContent.r, grayContent.g);
    expect(grayContent.g, grayContent.b);
    expect(grayContent.r, lessThan(255));

    final mono = service.convertImageColor(
      sourceImage,
      PdfGrayscaleMode.blackAndWhite,
      threshold: 170,
    );
    expect(mono.getPixel(60, 70).r, 0);
    expect(mono.getPixel(0, 0).r, 255);

    final rasterService = PdfOperationsService(
      rasterLoader: (_, _) async => [sourceImage],
    );
    final input = _picked('raster.pdf', _samplePdf(['Raster page']));
    final trimmed = await rasterService.trimMargins(
      input,
      thresholdPercent: 96,
      padding: 0,
    );
    expect(trimmed.message, contains('1 of 1 page'));
    final trimmedDoc = sf.PdfDocument(inputBytes: trimmed.bytes);
    expect(trimmedDoc.pages.count, 1);
    expect(trimmedDoc.pages[0].size.width, closeTo(595 * 100 / 200, 2));
    expect(trimmedDoc.pages[0].size.height, closeTo(842 * 180 / 300, 2));
    trimmedDoc.dispose();

    final converted = await rasterService.convertToGrayscale(
      input,
      mode: PdfGrayscaleMode.blackAndWhite,
      threshold: 160,
    );
    expect(converted.message, contains('black & white'));
    final convertedDoc = sf.PdfDocument(inputBytes: converted.bytes);
    expect(convertedDoc.pages.count, 1);
    expect(convertedDoc.pages[0].size.width, closeTo(595, 2));
    expect(convertedDoc.pages[0].size.height, closeTo(842, 2));
    convertedDoc.dispose();
  });

  test('splits a PDF into chapter files using bookmarks', () async {
    final input = _picked(
      'book.pdf',
      _samplePdf(['Cover', 'Chapter A1', 'Chapter A2', 'Chapter B1', 'End']),
    );
    final marked = await service.writeBookmarks(
      file: input,
      bookmarks: const [
        PdfBookmarkEntry(title: 'Chapter A', pageIndex: 1),
        PdfBookmarkEntry(title: 'Sub A', pageIndex: 2, level: 1),
        PdfBookmarkEntry(title: 'Chapter B / Final', pageIndex: 3),
      ],
    );
    final markedFile = _picked('book.pdf', marked.bytes);
    final split = await service.splitByBookmarks(markedFile);
    expect(split.format, PdfOutputFormat.zip);
    expect(split.message, contains('2 bookmark(s)'));
    final archive = ZipDecoder().decodeBytes(split.bytes);
    final names = archive.files.map((file) => file.name).toList();
    expect(names, [
      '01_Front matter.pdf',
      '02_Chapter A.pdf',
      '03_Chapter B Final.pdf',
    ]);
    final counts = <String, int>{};
    for (final file in archive.files) {
      final bytes = Uint8List.fromList(file.content as List<int>);
      counts[file.name] = service.pageCount(_picked('part.pdf', bytes));
    }
    expect(counts['01_Front matter.pdf'], 1);
    expect(counts['02_Chapter A.pdf'], 2);
    expect(counts['03_Chapter B Final.pdf'], 2);

    final nested = await service.splitByBookmarks(markedFile, level: 1);
    final nestedArchive = ZipDecoder().decodeBytes(nested.bytes);
    expect(nestedArchive.files.length, 2);
    expect(nestedArchive.files.map((file) => file.name), [
      '01_Front matter.pdf',
      '02_Sub A.pdf',
    ]);

    await expectLater(service.splitByBookmarks(input), throwsArgumentError);
  });

  test(
    'merges PDFs while preserving source bookmarks as nested outline',
    () async {
      final first = _picked('handbook.pdf', _samplePdf(['Cover', 'Details']));
      final firstMarked = await service.writeBookmarks(
        file: first,
        bookmarks: const [
          PdfBookmarkEntry(title: 'Overview', pageIndex: 0),
          PdfBookmarkEntry(title: 'Specs', pageIndex: 1, level: 1),
        ],
      );
      final second = _picked('appendix.pdf', _samplePdf(['Appendix one']));
      final secondMarked = await service.writeBookmarks(
        file: second,
        bookmarks: const [PdfBookmarkEntry(title: 'Sources', pageIndex: 0)],
      );
      final merged = await service.mergePdfsWithBookmarks([
        _picked('handbook.pdf', firstMarked.bytes),
        _picked('appendix.pdf', secondMarked.bytes),
      ]);
      expect(merged.message, contains('preserved 3 bookmark(s)'));
      final mergedFile = _picked('merged.pdf', merged.bytes);
      expect(service.pageCount(mergedFile), 3);
      final bookmarks = service.listBookmarks(mergedFile);
      expect(bookmarks.map((entry) => entry.title), [
        'handbook',
        'Overview',
        'Specs',
        'appendix',
        'Sources',
      ]);
      expect(bookmarks.map((entry) => entry.level), [0, 1, 2, 0, 1]);
      expect(bookmarks.map((entry) => entry.pageIndex), [0, 0, 1, 2, 2]);
    },
  );

  test('generates nested bookmarks automatically from heading text', () async {
    final input = _picked('headings.pdf', _headingPdf());
    final result = await service.generateBookmarksFromHeadings(
      input,
      minFontSize: 14,
      maxTitleLength: 80,
      maxLevels: 3,
    );
    expect(result.message, contains('4 bookmark(s)'));
    final bookmarks = service.listBookmarks(
      _picked('headings.pdf', result.bytes),
    );
    expect(bookmarks.map((entry) => entry.title), [
      'Annual Report',
      'Introduction',
      'Methods',
      'Results',
    ]);
    expect(bookmarks.map((entry) => entry.level), [0, 1, 1, 1]);
    expect(bookmarks.map((entry) => entry.pageIndex), [0, 0, 1, 1]);

    await expectLater(
      service.generateBookmarksFromHeadings(input, minFontSize: 80),
      throwsArgumentError,
    );
  });

  test(
    'creates clickable table of contents and paginates long outlines',
    () async {
      final input = _picked(
        'toc.pdf',
        _samplePdf(['Cover', 'Chapter one', 'Chapter two', 'Appendix']),
      );
      final marked = await service.writeBookmarks(
        file: input,
        bookmarks: const [
          PdfBookmarkEntry(title: 'Introduction', pageIndex: 0),
          PdfBookmarkEntry(title: 'Chapter One', pageIndex: 1),
          PdfBookmarkEntry(title: 'Details', pageIndex: 1, level: 1),
          PdfBookmarkEntry(title: 'Chapter Two', pageIndex: 2),
          PdfBookmarkEntry(title: 'Appendix', pageIndex: 3),
        ],
      );
      final markedFile = _picked('toc.pdf', marked.bytes);
      final result = await service.createTableOfContents(
        markedFile,
        title: 'Contents',
      );
      expect(result.message, contains('1-page table of contents'));
      expect(result.message, contains('5 clickable link'));
      final tocFile = _picked('with_toc.pdf', result.bytes);
      expect(service.pageCount(tocFile), 5);
      final extracted = await service.extractText(tocFile);
      expect(extracted, contains('Contents'));
      expect(extracted, contains('Introduction'));
      expect(extracted, contains('Details'));
      expect(extracted, contains('Appendix'));

      final doc = sf.PdfDocument(inputBytes: result.bytes);
      final tocPage = doc.pages[0];
      expect(tocPage.annotations.count, 5);
      for (var index = 0; index < tocPage.annotations.count; index++) {
        expect(tocPage.annotations[index], isA<sf.PdfDocumentLinkAnnotation>());
      }
      final firstLink = tocPage.annotations[0] as sf.PdfDocumentLinkAnnotation;
      expect(firstLink.destination, isNotNull);
      final destinationPage = doc.pages.indexOf(firstLink.destination!.page);
      expect(destinationPage, 1);
      doc.dispose();

      final shiftedBookmarks = service.listBookmarks(tocFile);
      expect(shiftedBookmarks.length, 5);
      expect(shiftedBookmarks.first.pageIndex, 1);
      expect(shiftedBookmarks[1].pageIndex, 2);
      expect(shiftedBookmarks.last.pageIndex, 4);

      final flatToc = await service.createTableOfContents(
        markedFile,
        includeNested: false,
      );
      expect(flatToc.message, contains('4 clickable link'));

      final crowdedInput = _picked(
        'crowded.pdf',
        _samplePdf(['One', 'Two', 'Three']),
      );
      final crowdedBookmarks = await service.writeBookmarks(
        file: crowdedInput,
        bookmarks: [
          for (var index = 0; index < 45; index++)
            PdfBookmarkEntry(
              title: 'Section ${index + 1}',
              pageIndex: index % 3,
            ),
        ],
      );
      final crowdedToc = await service.createTableOfContents(
        _picked('crowded.pdf', crowdedBookmarks.bytes),
      );
      expect(crowdedToc.message, contains('2-page table of contents'));
      expect(service.pageCount(_picked('crowded.pdf', crowdedToc.bytes)), 5);

      await expectLater(
        service.createTableOfContents(input),
        throwsArgumentError,
      );
    },
  );

  test(
    'sanitizes private PDF content with selectable cleanup options',
    () async {
      final base = _picked('clean.pdf', _formPdf());
      final meta = await service.editMetadata(
        file: base,
        metadata: const PdfMetadata(
          title: 'Secret Title',
          author: 'Alice',
          subject: 'Private',
          keywords: 'confidential',
          creator: 'Dexor',
        ),
      );
      final withAttachment = await service.addAttachments(
        file: _picked('meta.pdf', meta.bytes),
        attachments: [
          _picked('secret.txt', Uint8List.fromList(utf8.encode('hidden'))),
        ],
      );
      final withAnnotation = await service.annotatePdf(
        file: _picked('attach.pdf', withAttachment.bytes),
        note: 'Private note',
        placement: const PdfPlacement(
          pageIndex: 0,
          bounds: Rect.fromLTWH(50, 80, 120, 20),
        ),
        type: PdfAnnotationType.highlight,
      );
      final withBookmark = await service.writeBookmarks(
        file: _picked('annot.pdf', withAnnotation.bytes),
        bookmarks: const [PdfBookmarkEntry(title: 'Secret', pageIndex: 0)],
      );
      final before = _picked('full.pdf', withBookmark.bytes);
      expect(service.readMetadata(before).title, 'Secret Title');
      expect(service.listAttachments(before).length, 1);
      expect(service.listAnnotations(before).length, 1);
      expect(service.listBookmarks(before).length, 1);
      expect(service.listFormFields(before).single.name, 'full_name');

      final result = await service.sanitizePdf(
        before,
        removeForms: true,
        removeBookmarks: true,
      );
      expect(result.message, contains('Sanitized PDF'));
      final clean = _picked('clean.pdf', result.bytes);
      expect(service.pageCount(clean), 1);
      final cleanedMeta = service.readMetadata(clean);
      expect(cleanedMeta.title, isEmpty);
      expect(cleanedMeta.author, isEmpty);
      expect(cleanedMeta.subject, isEmpty);
      expect(cleanedMeta.keywords, isEmpty);
      expect(cleanedMeta.creator, isEmpty);
      expect(service.listAttachments(clean), isEmpty);
      expect(service.listAnnotations(clean), isEmpty);
      expect(service.listBookmarks(clean), isEmpty);
      expect(service.listFormFields(clean), isEmpty);

      final partialResult = await service.sanitizePdf(
        before,
        removeAnnotations: false,
        removeAttachments: false,
      );
      final partial = _picked('partial.pdf', partialResult.bytes);
      expect(service.listAnnotations(partial).length, 1);
      expect(service.listAttachments(partial).length, 1);
      expect(service.listBookmarks(partial).length, 1);
      expect(service.listFormFields(partial).single.name, 'full_name');

      await expectLater(
        service.sanitizePdf(
          before,
          removeMetadata: false,
          removeAnnotations: false,
          removeAttachments: false,
        ),
        throwsArgumentError,
      );
    },
  );

  test('inspects metadata, structure, forms, and encryption details', () async {
    final input = _picked('inspect.pdf', _formPdf());
    final meta = await service.editMetadata(
      file: input,
      metadata: const PdfMetadata(
        title: 'Inspect Me',
        author: 'Dexor',
        subject: 'Report',
      ),
    );
    final marked = await service.writeBookmarks(
      file: _picked('meta.pdf', meta.bytes),
      bookmarks: const [PdfBookmarkEntry(title: 'Form', pageIndex: 0)],
    );
    final report = await service.inspectPdf(
      _picked('inspect.pdf', marked.bytes),
    );
    expect(report.format, PdfOutputFormat.txt);
    final text = utf8.decode(report.bytes);
    expect(text, contains('PDF Inspection Report'));
    expect(text, contains('Pages: 1'));
    expect(text, contains('Encryption: Not detected'));
    expect(text, contains('Title: Inspect Me'));
    expect(text, contains('Author: Dexor'));
    expect(text, contains('Bookmarks: 1'));
    expect(text, contains('Form fields: 1'));
    expect(text, contains('full_name (text)'));
    expect(text, contains('Words:'));

    final protected = await service.protectPdf(
      file: input,
      userPassword: 'secret123',
      ownerPassword: 'owner123',
      allowCopying: false,
      allowEditing: false,
    );
    final encryptedReport = await service.inspectPdf(
      _picked('protected.pdf', protected.bytes),
      password: 'secret123',
    );
    final encryptedText = utf8.decode(encryptedReport.bytes);
    expect(encryptedText, contains('Encryption: Encrypted'));
    expect(encryptedText, contains('Encryption algorithm:'));
  });

  test('removes blank pages using ink coverage detection', () async {
    final blank = img.Image(width: 200, height: 300);
    img.fill(blank, color: img.ColorRgb8(255, 255, 255));
    final content = img.Image(width: 200, height: 300);
    img.fill(content, color: img.ColorRgb8(255, 255, 255));
    img.fillRect(
      content,
      x1: 30,
      y1: 40,
      x2: 169,
      y2: 259,
      color: img.ColorRgb8(20, 20, 20),
    );
    expect(service.pageInkCoverage(blank), 0);
    expect(service.pageInkCoverage(content), greaterThan(0.3));

    final input = _picked(
      'scan.pdf',
      _samplePdf(['Blank', 'Content', 'Blank']),
    );
    final rasterService = PdfOperationsService(
      rasterLoader: (_, _) async => [blank, content, blank],
    );
    final result = await rasterService.removeBlankPages(
      input,
      thresholdPercent: 96,
      inkTolerancePercent: 0.5,
    );
    expect(result.message, contains('Removed 2 blank page(s); kept 1 page(s)'));
    final cleaned = _picked('scan.pdf', result.bytes);
    expect(service.pageCount(cleaned), 1);
    expect(await service.extractText(cleaned), contains('Content'));

    final allBlank = PdfOperationsService(
      rasterLoader: (_, _) async => [blank, blank, blank],
    );
    await expectLater(allBlank.removeBlankPages(input), throwsArgumentError);
  });
  test('removes pages matching text queries and patterns', () async {
    final input = _picked(
      'text-pages.pdf',
      _samplePdf([
        'Introduction',
        'Confidential report',
        'Public summary',
        'Confidential appendix',
      ]),
    );
    final removed = await service.removePagesMatchingText(
      input,
      query: 'confidential',
    );
    expect(removed.format, PdfOutputFormat.pdf);
    expect(
      removed.message,
      contains('Removed 2 page(s) matching "confidential"'),
    );
    final filtered = _picked('filtered.pdf', removed.bytes);
    expect(service.pageCount(filtered), 2);
    final filteredText = (await service.extractText(filtered)).toLowerCase();
    expect(filteredText, contains('introduction'));
    expect(filteredText, contains('public summary'));
    expect(filteredText, isNot(contains('confidential')));
    expect(filteredText, isNot(contains('appendix')));

    final caseSensitive = await service.removePagesMatchingText(
      input,
      query: 'CONFIDENTIAL',
      caseSensitive: true,
    );
    expect(caseSensitive.message, contains('No pages matched'));
    expect(service.pageCount(_picked('unchanged.pdf', caseSensitive.bytes)), 4);

    final words = _picked(
      'words.pdf',
      _samplePdf(['The cat sat', 'Catalog page', 'Dog only']),
    );
    final wholeWord = await service.removePagesMatchingText(
      words,
      query: 'cat',
      wholeWord: true,
    );
    expect(wholeWord.message, contains('Removed 1 page(s)'));
    final wholeOut = _picked('whole.pdf', wholeWord.bytes);
    expect(service.pageCount(wholeOut), 2);
    final wholeText = (await service.extractText(wholeOut)).toLowerCase();
    expect(wholeText, contains('catalog page'));
    expect(wholeText, isNot(contains('the cat')));

    final numbers = _picked(
      'numbers.pdf',
      _samplePdf(['Page 1', 'Page 2', 'Page 3']),
    );
    final regex = await service.removePagesMatchingText(
      numbers,
      query: r'Page\s+[13]',
      useRegex: true,
    );
    expect(regex.message, contains('Removed 2 page(s)'));
    final regexOut = _picked('numbers-out.pdf', regex.bytes);
    expect(service.pageCount(regexOut), 1);
    expect(await service.extractText(regexOut), contains('Page 2'));

    await expectLater(
      service.removePagesMatchingText(input, query: '   '),
      throwsArgumentError,
    );
    await expectLater(
      service.removePagesMatchingText(input, query: '[', useRegex: true),
      throwsFormatException,
    );
    await expectLater(
      service.removePagesMatchingText(
        _picked('only.pdf', _samplePdf(['Only page'])),
        query: 'only',
      ),
      throwsArgumentError,
    );
  });

  test('extracts pages matching text queries and patterns', () async {
    final input = _picked(
      'extract-pages.pdf',
      _samplePdf([
        'Introduction',
        'Confidential report',
        'Public summary',
        'Confidential appendix',
      ]),
    );
    final extracted = await service.extractPagesMatchingText(
      input,
      query: 'confidential',
    );
    expect(extracted.format, PdfOutputFormat.pdf);
    expect(
      extracted.message,
      contains('Extracted 2 page(s) matching "confidential"'),
    );
    final matched = _picked('matched.pdf', extracted.bytes);
    expect(service.pageCount(matched), 2);
    final matchedText = (await service.extractText(matched)).toLowerCase();
    expect(matchedText, contains('confidential report'));
    expect(matchedText, contains('confidential appendix'));
    expect(matchedText, isNot(contains('introduction')));
    expect(matchedText, isNot(contains('public summary')));

    final caseSensitive = await service.extractPagesMatchingText(
      input,
      query: 'CONFIDENTIAL',
      caseSensitive: true,
    );
    expect(caseSensitive.message, contains('No pages matched'));
    expect(service.pageCount(_picked('unchanged.pdf', caseSensitive.bytes)), 4);

    final words = _picked(
      'words.pdf',
      _samplePdf(['The cat sat', 'Catalog page', 'Dog only']),
    );
    final wholeWord = await service.extractPagesMatchingText(
      words,
      query: 'cat',
      wholeWord: true,
    );
    expect(wholeWord.message, contains('Extracted 1 page(s)'));
    final wholeOut = _picked('whole.pdf', wholeWord.bytes);
    expect(service.pageCount(wholeOut), 1);
    final wholeText = (await service.extractText(wholeOut)).toLowerCase();
    expect(wholeText, contains('the cat sat'));
    expect(wholeText, isNot(contains('catalog page')));

    final numbers = _picked(
      'numbers.pdf',
      _samplePdf(['Page 1', 'Page 2', 'Page 3']),
    );
    final regex = await service.extractPagesMatchingText(
      numbers,
      query: r'Page\s+[13]',
      useRegex: true,
    );
    expect(regex.message, contains('Extracted 2 page(s)'));
    final regexOut = _picked('numbers-out.pdf', regex.bytes);
    expect(service.pageCount(regexOut), 2);
    final regexText = await service.extractText(regexOut);
    expect(regexText, contains('Page 1'));
    expect(regexText, contains('Page 3'));
    expect(regexText, isNot(contains('Page 2\r\n')));

    await expectLater(
      service.extractPagesMatchingText(input, query: '   '),
      throwsArgumentError,
    );
    await expectLater(
      service.extractPagesMatchingText(input, query: '[', useRegex: true),
      throwsFormatException,
    );
  });

  test('removes visually duplicate pages while keeping first copies', () async {
    final first = img.Image(width: 40, height: 40);
    img.fill(first, color: img.ColorRgb8(200, 30, 30));
    final second = img.Image(width: 40, height: 40);
    img.fill(second, color: img.ColorRgb8(30, 30, 200));
    final duplicateService = PdfOperationsService(
      rasterLoader: (_, _) async => [first, first, second, first, second],
    );
    final input = _picked(
      'duplicate-pages.pdf',
      _samplePdf(['One', 'One again', 'Two', 'One copy', 'Two again']),
    );
    final removed = await duplicateService.removeDuplicatePages(input);
    expect(removed.format, PdfOutputFormat.pdf);
    expect(
      removed.message,
      contains('Removed 3 duplicate page(s); kept 2 page(s).'),
    );
    final deduped = _picked('deduped.pdf', removed.bytes);
    expect(service.pageCount(deduped), 2);
    final text = await service.extractText(deduped);
    expect(text, contains('One'));
    expect(text, contains('Two'));
    expect(text, isNot(contains('One again')));
    expect(text, isNot(contains('Two again')));

    final uniqueService = PdfOperationsService(
      rasterLoader: (_, _) async => [first, second],
    );
    final uniqueInput = _picked(
      'unique-pages.pdf',
      _samplePdf(['First', 'Second']),
    );
    final unique = await uniqueService.removeDuplicatePages(uniqueInput);
    expect(unique.message, contains('No duplicate pages found.'));
    expect(service.pageCount(_picked('unique.pdf', unique.bytes)), 2);

    final nearA = img.Image(width: 40, height: 40);
    img.fill(nearA, color: img.ColorRgb8(120, 120, 120));
    final nearB = img.Image(width: 40, height: 40);
    img.fill(nearB, color: img.ColorRgb8(121, 121, 121));
    final nearService = PdfOperationsService(
      rasterLoader: (_, _) async => [nearA, nearB],
    );
    final nearInput = _picked('near.pdf', _samplePdf(['A', 'B']));
    final tolerant = await nearService.removeDuplicatePages(
      nearInput,
      tolerance: 2,
    );
    expect(tolerant.message, contains('kept 1 page(s)'));
    expect(service.pageCount(_picked('tolerant.pdf', tolerant.bytes)), 1);
    final strict = await nearService.removeDuplicatePages(
      nearInput,
      tolerance: 0,
    );
    expect(strict.message, contains('No duplicate pages found.'));
    expect(service.pageCount(_picked('strict.pdf', strict.bytes)), 2);
  });

  test('splits odd and even pages into a ZIP of two PDFs', () async {
    final input = _picked(
      'duplex-scan.pdf',
      _samplePdf(['Page 1', 'Page 2', 'Page 3', 'Page 4']),
    );
    final result = await service.splitOddEvenPages(input);
    expect(result.format, PdfOutputFormat.zip);
    expect(
      result.message,
      contains('Split 4 page(s) into 2 odd and 2 even page(s).'),
    );
    final archive = ZipDecoder().decodeBytes(result.bytes);
    expect(archive.files.length, 2);
    expect(
      archive.files.map((file) => file.name),
      containsAll(['duplex-scan_odd.pdf', 'duplex-scan_even.pdf']),
    );
    final oddBytes = Uint8List.fromList(
      archive.files
              .firstWhere((file) => file.name == 'duplex-scan_odd.pdf')
              .content
          as List<int>,
    );
    final evenBytes = Uint8List.fromList(
      archive.files
              .firstWhere((file) => file.name == 'duplex-scan_even.pdf')
              .content
          as List<int>,
    );
    final odd = _picked('odd.pdf', oddBytes);
    final even = _picked('even.pdf', evenBytes);
    expect(service.pageCount(odd), 2);
    expect(service.pageCount(even), 2);
    final oddText = await service.extractText(odd);
    expect(oddText, contains('Page 1'));
    expect(oddText, contains('Page 3'));
    expect(oddText, isNot(contains('Page 2\r\n')));
    expect(oddText, isNot(contains('Page 4\r\n')));
    final evenText = await service.extractText(even);
    expect(evenText, contains('Page 2'));
    expect(evenText, contains('Page 4'));
    expect(evenText, isNot(contains('Page 1\r\n')));
    expect(evenText, isNot(contains('Page 3\r\n')));

    await expectLater(
      service.splitOddEvenPages(_picked('single.pdf', _samplePdf(['Only']))),
      throwsArgumentError,
    );
  });

  test('interleaves pages from two PDFs alternating sources', () async {
    final first = _picked('first.pdf', _samplePdf(['A1', 'A2', 'A3']));
    final second = _picked('second.pdf', _samplePdf(['B1', 'B2']));
    final result = await service.interleavePdfs(first, second);
    expect(result.format, PdfOutputFormat.pdf);
    expect(
      result.message,
      contains('Interleaved 3 and 2 page(s) into 5 page(s).'),
    );
    final interleaved = _picked('interleaved.pdf', result.bytes);
    expect(service.pageCount(interleaved), 5);
    final text = await service.extractText(interleaved);
    final markers = ['A1', 'B1', 'A2', 'B2', 'A3'];
    final positions = markers.map(text.indexOf).toList();
    expect(positions.every((position) => position >= 0), isTrue);
    for (var index = 1; index < positions.length; index++) {
      expect(positions[index], greaterThan(positions[index - 1]));
    }

    final reversed = await service.interleavePdfs(second, first);
    final reversedFile = _picked('reversed.pdf', reversed.bytes);
    expect(service.pageCount(reversedFile), 5);
    final reversedText = await service.extractText(reversedFile);
    final reversedMarkers = ['B1', 'A1', 'B2', 'A2', 'A3'];
    final reversedPositions = reversedMarkers
        .map(reversedText.indexOf)
        .toList();
    expect(reversedPositions.every((position) => position >= 0), isTrue);
    for (var index = 1; index < reversedPositions.length; index++) {
      expect(
        reversedPositions[index],
        greaterThan(reversedPositions[index - 1]),
      );
    }
  });

  test('splits PDF into ZIP segments starting at matched text pages', () async {
    final input = _picked(
      'sections.pdf',
      _samplePdf(['Cover', 'Chapter 1', 'Content A', 'Chapter 2', 'Content B']),
    );
    final result = await service.splitPdfByText(input, query: 'Chapter');
    expect(result.format, PdfOutputFormat.zip);
    expect(
      result.message,
      contains('Split 5 page(s) at 2 text match(es) into 3 PDF file(s).'),
    );
    final archive = ZipDecoder().decodeBytes(result.bytes);
    expect(archive.files.map((file) => file.name).toList(), [
      '00_front_matter.pdf',
      '01_pages_2-3.pdf',
      '02_pages_4-5.pdf',
    ]);
    Uint8List bytesOf(String name) => Uint8List.fromList(
      archive.files.firstWhere((file) => file.name == name).content
          as List<int>,
    );
    final cover = _picked('cover.pdf', bytesOf('00_front_matter.pdf'));
    expect(service.pageCount(cover), 1);
    final coverText = await service.extractText(cover);
    expect(coverText, contains('Cover'));
    expect(coverText, isNot(contains('Chapter 1')));

    final partOne = _picked('part1.pdf', bytesOf('01_pages_2-3.pdf'));
    expect(service.pageCount(partOne), 2);
    final partOneText = await service.extractText(partOne);
    expect(partOneText, contains('Chapter 1'));
    expect(partOneText, contains('Content A'));
    expect(partOneText, isNot(contains('Chapter 2')));

    final partTwo = _picked('part2.pdf', bytesOf('02_pages_4-5.pdf'));
    expect(service.pageCount(partTwo), 2);
    final partTwoText = await service.extractText(partTwo);
    expect(partTwoText, contains('Chapter 2'));
    expect(partTwoText, contains('Content B'));

    final numbers = _picked(
      'numbers.pdf',
      _samplePdf(['Page 1', 'Page 2', 'Page 3']),
    );
    final regex = await service.splitPdfByText(
      numbers,
      query: r'Page\s+[13]',
      useRegex: true,
    );
    expect(
      regex.message,
      contains('Split 3 page(s) at 2 text match(es) into 2 PDF file(s).'),
    );
    final regexArchive = ZipDecoder().decodeBytes(regex.bytes);
    expect(regexArchive.files.map((file) => file.name).toList(), [
      '01_pages_1-2.pdf',
      '02_page_3.pdf',
    ]);
    final firstPart = _picked(
      'first.pdf',
      Uint8List.fromList(regexArchive.files.first.content as List<int>),
    );
    final lastPart = _picked(
      'last.pdf',
      Uint8List.fromList(regexArchive.files.last.content as List<int>),
    );
    expect(service.pageCount(firstPart), 2);
    expect(service.pageCount(lastPart), 1);
    final firstText = await service.extractText(firstPart);
    expect(firstText, contains('Page 1'));
    expect(firstText, contains('Page 2'));
    expect(firstText, isNot(contains('Page 3\r\n')));
    final lastText = await service.extractText(lastPart);
    expect(lastText, contains('Page 3'));
    expect(lastText, isNot(contains('Page 1\r\n')));

    await expectLater(
      service.splitPdfByText(input, query: '   '),
      throwsArgumentError,
    );
    await expectLater(
      service.splitPdfByText(input, query: 'NoSuchText'),
      throwsArgumentError,
    );
    await expectLater(
      service.splitPdfByText(input, query: '[', useRegex: true),
      throwsFormatException,
    );
  });

  test('reverses page order', () async {
    final input = _picked(
      'reverse.pdf',
      _samplePdf(['First', 'Second', 'Third']),
    );
    final result = await service.reversePages(input);
    expect(result.format, PdfOutputFormat.pdf);
    expect(result.message, contains('Reversed order of 3 page(s).'));
    final reversed = _picked('reversed.pdf', result.bytes);
    expect(service.pageCount(reversed), 3);
    final text = await service.extractText(reversed);
    final positions = ['Third', 'Second', 'First'].map(text.indexOf).toList();
    expect(positions.every((position) => position >= 0), isTrue);
    for (var index = 1; index < positions.length; index++) {
      expect(positions[index], greaterThan(positions[index - 1]));
    }

    final single = await service.reversePages(
      _picked('single.pdf', _samplePdf(['Only'])),
    );
    expect(single.message, contains('Reversed order of 1 page(s).'));
    final singleFile = _picked('single-out.pdf', single.bytes);
    expect(service.pageCount(singleFile), 1);
    expect(await service.extractText(singleFile), contains('Only'));
  });

  test('splits PDF into ZIP segments at blank separator pages', () async {
    img.Image whitePage() {
      final image = img.Image(width: 60, height: 80);
      img.fill(image, color: img.ColorRgb8(255, 255, 255));
      return image;
    }

    img.Image inkPage() {
      final image = whitePage();
      img.fillRect(
        image,
        x1: 10,
        y1: 10,
        x2: 49,
        y2: 69,
        color: img.ColorRgb8(20, 20, 20),
      );
      return image;
    }

    final blank = whitePage();
    final ink = inkPage();
    final blankService = PdfOperationsService(
      rasterLoader: (_, _) async => [ink, blank, ink, ink, blank],
    );
    final input = _picked(
      'separated.pdf',
      _samplePdf(['A', 'SEP1', 'B', 'C', 'SEP2']),
    );
    final result = await blankService.splitAtBlankPages(input);
    expect(result.format, PdfOutputFormat.zip);
    expect(
      result.message,
      contains('Split 5 page(s) at 2 blank separator(s) into 2 PDF file(s).'),
    );
    final archive = ZipDecoder().decodeBytes(result.bytes);
    expect(archive.files.map((file) => file.name).toList(), [
      '01_page_1.pdf',
      '02_pages_3-4.pdf',
    ]);
    final first = _picked(
      'first.pdf',
      Uint8List.fromList(archive.files.first.content as List<int>),
    );
    final second = _picked(
      'second.pdf',
      Uint8List.fromList(archive.files.last.content as List<int>),
    );
    expect(service.pageCount(first), 1);
    expect(service.pageCount(second), 2);
    final firstText = await service.extractText(first);
    expect(firstText, contains('A'));
    expect(firstText, isNot(contains('SEP1')));
    final secondText = await service.extractText(second);
    expect(secondText, contains('B'));
    expect(secondText, contains('C'));
    expect(secondText, isNot(contains('SEP2')));

    final edgeService = PdfOperationsService(
      rasterLoader: (_, _) async => [blank, ink, blank, blank, ink, blank],
    );
    final edgeInput = _picked(
      'edge.pdf',
      _samplePdf(['S0', 'P1', 'S2', 'S3', 'P4', 'S5']),
    );
    final edge = await edgeService.splitAtBlankPages(edgeInput);
    final edgeArchive = ZipDecoder().decodeBytes(edge.bytes);
    expect(edgeArchive.files.map((file) => file.name).toList(), [
      '01_page_2.pdf',
      '02_page_5.pdf',
    ]);
    expect(edge.message, contains('4 blank separator(s)'));
    final edgePage1 = _picked(
      'edge1.pdf',
      Uint8List.fromList(edgeArchive.files.first.content as List<int>),
    );
    final edgePage2 = _picked(
      'edge2.pdf',
      Uint8List.fromList(edgeArchive.files.last.content as List<int>),
    );
    expect(service.pageCount(edgePage1), 1);
    expect(service.pageCount(edgePage2), 1);
    expect(await service.extractText(edgePage1), contains('P1'));
    expect(await service.extractText(edgePage2), contains('P4'));

    final noBlanks = PdfOperationsService(
      rasterLoader: (_, _) async => [ink, ink],
    );
    await expectLater(
      noBlanks.splitAtBlankPages(
        _picked('noblank.pdf', _samplePdf(['A', 'B'])),
      ),
      throwsArgumentError,
    );
    final allBlank = PdfOperationsService(
      rasterLoader: (_, _) async => [blank, blank],
    );
    await expectLater(
      allBlank.splitAtBlankPages(
        _picked('allblank.pdf', _samplePdf(['A', 'B'])),
      ),
      throwsArgumentError,
    );
  });

  test('tiles pages into a poster grid while preserving page scale', () async {
    final input = _picked('poster.pdf', _samplePdf(['Poster page']));
    final sourceDoc = sf.PdfDocument(inputBytes: input.bytes);
    final sourceSize = sourceDoc.pages[0].size;
    sourceDoc.dispose();

    final tiled = await service.tilePages(input, columns: 2, rows: 2);
    expect(tiled.message, contains('2x2 grid (4 page(s))'));
    final doc = sf.PdfDocument(inputBytes: tiled.bytes);
    expect(doc.pages.count, 4);
    expect(doc.pages[0].size.width, closeTo(sourceSize.width / 2, 1));
    expect(doc.pages[0].size.height, closeTo(sourceSize.height / 2, 1));
    doc.dispose();

    final wide = await service.tilePages(input, columns: 3, rows: 2);
    expect(service.pageCount(_picked('poster.pdf', wide.bytes)), 6);
    await expectLater(
      service.tilePages(input, columns: 1, rows: 1),
      throwsArgumentError,
    );
  });

  test('converts PDF text into Markdown with headings and lists', () async {
    final result = await service.pdfToMarkdown(
      _picked('headings.pdf', _headingPdf()),
    );
    expect(result.format, PdfOutputFormat.md);
    expect(result.extension, 'md');
    final markdown = utf8.decode(result.bytes);
    expect(markdown, contains('# Annual Report'));
    expect(markdown, contains('## Introduction'));
    expect(markdown, contains('## Methods'));
    expect(markdown, contains('## Results'));
    expect(markdown, contains('Some body text here.'));
    expect(markdown, contains('---'));

    final noBreaks = await service.pdfToMarkdown(
      _picked('headings.pdf', _headingPdf()),
      pageBreaks: false,
    );
    expect(utf8.decode(noBreaks.bytes), isNot(contains('---')));

    final noHeadings = await service.pdfToMarkdown(
      _picked('headings.pdf', _headingPdf()),
      includeHeadings: false,
    );
    final plain = utf8.decode(noHeadings.bytes);
    expect(plain, isNot(contains('# Annual Report')));
    expect(plain, contains('Annual Report'));

    final listResult = await service.pdfToMarkdown(
      _picked('list.pdf', _samplePdf(['- Bullet item', '1. Numbered item'])),
    );
    final listMarkdown = utf8.decode(listResult.bytes);
    expect(listMarkdown, contains('- Bullet item'));
    expect(listMarkdown, contains('1. Numbered item'));
  });

  test('exports and imports form data as JSON and CSV', () async {
    final input = _picked('form.pdf', _formPdf());
    final filled = await service.fillForm(
      file: input,
      values: const {'full_name': 'Ada, Lovelace'},
      flattenAfterFill: false,
    );
    final filledFile = _picked('form.pdf', filled.bytes);

    final jsonResult = await service.exportFormData(filledFile);
    expect(jsonResult.format, PdfOutputFormat.json);
    final payload = json.decode(utf8.decode(jsonResult.bytes)) as List;
    expect(payload.single['name'], 'full_name');
    expect(payload.single['type'], 'text');
    expect(payload.single['value'], 'Ada, Lovelace');

    final csvResult = await service.exportFormData(filledFile, csv: true);
    expect(csvResult.format, PdfOutputFormat.csv);
    final csv = utf8.decode(csvResult.bytes);
    expect(csv, contains('name,type,value,options'));
    expect(csv, contains('"Ada, Lovelace"'));

    final imported = await service.importFormData(
      input,
      jsonText: '{"full_name": "Grace Hopper"}',
    );
    expect(imported.message, contains('Imported 1 form field value'));
    final importedFile = _picked('form.pdf', imported.bytes);
    expect(service.listFormFields(importedFile).single.value, 'Grace Hopper');

    final listImported = await service.importFormData(
      input,
      jsonText: jsonEncode([
        {'name': 'full_name', 'value': 'Alan Turing'},
      ]),
    );
    expect(
      service
          .listFormFields(_picked('form.pdf', listImported.bytes))
          .single
          .value,
      'Alan Turing',
    );

    await expectLater(
      service.importFormData(input, jsonText: 'not json'),
      throwsArgumentError,
    );
    await expectLater(
      service.importFormData(input, jsonText: '{}'),
      throwsArgumentError,
    );
  });

  test(
    'creates image PDFs with selectable page sizes and image zips',
    () async {
      final images = [
        _picked('scan1.jpg', _tinyPng(width: 80, height: 120)),
        _picked('scan2.jpg', _tinyPng(width: 80, height: 120)),
      ];
      final fit = await service.imagesToPdf(images);
      final fitDoc = sf.PdfDocument(inputBytes: fit.bytes);
      expect(fitDoc.pages.count, 2);
      expect(fitDoc.pages[0].size.width, closeTo(80, 1));
      expect(fitDoc.pages[0].size.height, closeTo(120, 1));
      fitDoc.dispose();

      final a4 = await service.imagesToPdf(
        images,
        pageSize: PdfScanPageSize.a4,
        jpegQuality: 80,
      );
      final a4Doc = sf.PdfDocument(inputBytes: a4.bytes);
      expect(a4Doc.pages.count, 2);
      expect(a4Doc.pages[0].size.width, closeTo(595.28, 1));
      expect(a4Doc.pages[0].size.height, closeTo(841.89, 1));
      a4Doc.dispose();

      final letter = await service.imagesToPdf(
        images,
        pageSize: PdfScanPageSize.letter,
      );
      final letterDoc = sf.PdfDocument(inputBytes: letter.bytes);
      expect(letterDoc.pages[0].size.width, closeTo(612, 1));
      expect(letterDoc.pages[0].size.height, closeTo(792, 1));
      letterDoc.dispose();

      final zip = await service.imagesToZip(images, operation: 'scan');
      expect(zip.format, PdfOutputFormat.zip);
      final archive = ZipDecoder().decodeBytes(zip.bytes);
      expect(archive.files.length, 2);
      expect(archive.files.map((file) => file.name), [
        'scan1.jpg',
        'scan2.jpg',
      ]);
    },
  );

  test('converts Markdown into a formatted PDF document', () async {
    const markdown = """
# Project Report

This is **bold** and *italic* text with `code` and [Docs](https://example.com).

## Tasks
- First item
- Second item
1. Numbered one
2. Numbered two

> Quoted note

```dart
final x = 1;
```

| Name | Role |
| --- | --- |
| Ada | Engineer |
| Grace | Admiral |

---
""";
    final result = await service.markdownToPdf(
      title: 'My Document',
      markdown: markdown,
    );
    expect(result.format, PdfOutputFormat.pdf);
    expect(result.name, contains('markdown'));
    final file = _picked('markdown.pdf', result.bytes);
    expect(service.pageCount(file), greaterThanOrEqualTo(1));
    final text = (await service.extractText(
      file,
    )).replaceAll(RegExp(r'\s+'), ' ');
    expect(text, contains('My Document'));
    expect(text, contains('Project Report'));
    expect(text, contains('bold'));
    expect(text, contains('italic'));
    expect(text, contains('Docs (https://example.com)'));
    expect(text, contains('First item'));
    expect(text, contains('Numbered one'));
    expect(text, contains('Quoted note'));
    expect(text, contains('final x = 1;'));
    expect(text, contains('Ada'));
    expect(text, contains('Engineer'));
    expect(text, contains('Grace'));
    await expectLater(
      service.markdownToPdf(markdown: '   '),
      throwsArgumentError,
    );
  });
}

PdfPickedFile _picked(String name, Uint8List bytes) {
  return PdfPickedFile(name: name, bytes: bytes);
}

Uint8List _samplePdf(List<String> pageTexts) {
  final document = sf.PdfDocument();
  for (final text in pageTexts) {
    final page = document.pages.add();
    page.graphics.drawString(
      text,
      sf.PdfStandardFont(sf.PdfFontFamily.helvetica, 16),
      bounds: const Rect.fromLTWH(40, 40, 420, 40),
    );
  }
  final bytes = Uint8List.fromList(document.saveSync());
  document.dispose();
  return bytes;
}

Uint8List _tinyPng({int width = 24, int height = 24}) {
  final image = img.Image(width: width, height: height);
  img.fill(image, color: img.ColorRgb8(255, 255, 255));
  img.fillRect(
    image,
    x1: width ~/ 4,
    y1: height ~/ 4,
    x2: width * 3 ~/ 4,
    y2: height * 3 ~/ 4,
    color: img.ColorRgb8(30, 30, 30),
  );
  return Uint8List.fromList(img.encodePng(image));
}

Uint8List _headingPdf() {
  final document = sf.PdfDocument();
  final titleFont = sf.PdfStandardFont(sf.PdfFontFamily.helvetica, 22);
  final sectionFont = sf.PdfStandardFont(sf.PdfFontFamily.helvetica, 16);
  final bodyFont = sf.PdfStandardFont(sf.PdfFontFamily.helvetica, 10);
  final first = document.pages.add();
  first.graphics.drawString(
    'Annual Report',
    titleFont,
    bounds: const Rect.fromLTWH(40, 40, 400, 32),
  );
  first.graphics.drawString(
    'Some body text here.',
    bodyFont,
    bounds: const Rect.fromLTWH(40, 84, 400, 16),
  );
  first.graphics.drawString(
    'Introduction',
    sectionFont,
    bounds: const Rect.fromLTWH(40, 120, 400, 24),
  );
  final second = document.pages.add();
  second.graphics.drawString(
    'Methods',
    sectionFont,
    bounds: const Rect.fromLTWH(40, 40, 400, 24),
  );
  second.graphics.drawString(
    'More body text.',
    bodyFont,
    bounds: const Rect.fromLTWH(40, 84, 400, 16),
  );
  second.graphics.drawString(
    'Results',
    sectionFont,
    bounds: const Rect.fromLTWH(40, 120, 400, 24),
  );
  final bytes = Uint8List.fromList(document.saveSync());
  document.dispose();
  return bytes;
}

Uint8List _formPdf() {
  final document = sf.PdfDocument();
  final page = document.pages.add();
  page.graphics.drawString(
    'Full name:',
    sf.PdfStandardFont(sf.PdfFontFamily.helvetica, 14),
    bounds: const Rect.fromLTWH(40, 40, 120, 24),
  );
  document.form.fields.add(
    sf.PdfTextBoxField(
      page,
      'full_name',
      const Rect.fromLTWH(150, 40, 220, 24),
    ),
  );
  final bytes = Uint8List.fromList(document.saveSync());
  document.dispose();
  return bytes;
}
