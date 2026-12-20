import 'dart:typed_data';
import 'dart:ui';

enum PdfToolId {
  create,
  markdownToPdf,
  merge,
  mergeBookmarks,
  interleavePdf,
  split,
  splitFiles,
  splitOddEven,
  splitByBookmarks,
  splitByText,
  splitAtBlank,
  insertPdf,
  deletePages,
  removeBlankPages,
  removeTextPages,
  extractTextPages,
  removeDuplicatePages,
  rotate,
  rearrange,
  reversePages,
  crop,
  trimMargins,
  addText,
  addImage,
  imageWatermark,
  textWatermark,
  pageNumbers,
  headerFooter,
  annotate,
  addLink,
  autoLink,
  bates,
  stamp,
  eSign,
  protect,
  unlock,
  redact,
  searchRedact,
  removeWatermark,
  sanitize,
  compress,
  compressTarget,
  extractText,
  extractImages,
  fillForm,
  formData,
  formEditor,
  attachments,
  annotationManager,
  pdfToImages,
  imagesToPdf,
  pdfA,
  pdfToTextFile,
  pdfToDocx,
  pdfToMarkdown,
  grayscale,
  ocr,
  scan,
  batch,
  metadata,
  compare,
  flatten,
  flattenForms,
  flattenAnnotations,
  bookmarks,
  autoBookmarks,
  toc,
  pageTools,
  nUp,
  resizePages,
  tilePages,
  viewer,
  inspector,
  pickShare,
}

enum PdfToolkitSection { organize, edit, security, convert, forms, viewer }

enum PdfOutputFormat { pdf, png, jpg, txt, zip, docx, md, json, csv }

enum PdfFidelityMode { preserveStructure, rasterized }

enum PdfScanPageSize { fitImage, a4, letter }

enum PdfOcrScript { latin, devanagari, chinese, japanese, korean }

extension PdfOcrScriptX on PdfOcrScript {
  String get label => switch (this) {
    PdfOcrScript.latin => 'Latin',
    PdfOcrScript.devanagari => 'Devanagari',
    PdfOcrScript.chinese => 'Chinese',
    PdfOcrScript.japanese => 'Japanese',
    PdfOcrScript.korean => 'Korean',
  };
}

enum PdfAConformance { a1b, a2b, a3b }

extension PdfAConformanceX on PdfAConformance {
  String get label => switch (this) {
    PdfAConformance.a1b => 'PDF/A-1b',
    PdfAConformance.a2b => 'PDF/A-2b',
    PdfAConformance.a3b => 'PDF/A-3b',
  };
}

enum PdfBatchOperation {
  compress,
  rotate,
  watermark,
  protect,
  unlock,
  extractText,
  pdfToDocx,
  grayscale,
  trimMargins,
  removeBlankPages,
}

enum PdfFormDataAction { exportJson, exportCsv, importJson }

extension PdfFormDataActionX on PdfFormDataAction {
  String get label => switch (this) {
    PdfFormDataAction.exportJson => 'Export JSON',
    PdfFormDataAction.exportCsv => 'Export CSV',
    PdfFormDataAction.importJson => 'Import JSON',
  };
}

enum PdfAnnotationType {
  highlight,
  underline,
  strikethrough,
  note,
  rectangle,
  ellipse,
  line,
  arrow,
  freehand,
}

enum PdfPageOperation { insertBlank, duplicate, extract }

enum PdfPageNumberPosition {
  topLeft,
  topCenter,
  topRight,
  bottomLeft,
  bottomCenter,
  bottomRight,
}

extension PdfPageNumberPositionX on PdfPageNumberPosition {
  String get label => switch (this) {
    PdfPageNumberPosition.topLeft => 'Top left',
    PdfPageNumberPosition.topCenter => 'Top center',
    PdfPageNumberPosition.topRight => 'Top right',
    PdfPageNumberPosition.bottomLeft => 'Bottom left',
    PdfPageNumberPosition.bottomCenter => 'Bottom center',
    PdfPageNumberPosition.bottomRight => 'Bottom right',
  };

  bool get isTop =>
      this == PdfPageNumberPosition.topLeft ||
      this == PdfPageNumberPosition.topCenter ||
      this == PdfPageNumberPosition.topRight;
}

enum PdfNUpLayout { twoUpHorizontal, twoUpVertical, fourUp, nineUp, booklet }

extension PdfNUpLayoutX on PdfNUpLayout {
  String get label => switch (this) {
    PdfNUpLayout.twoUpHorizontal => '2-up (landscape)',
    PdfNUpLayout.twoUpVertical => '2-up (portrait)',
    PdfNUpLayout.fourUp => '4-up (2 × 2)',
    PdfNUpLayout.nineUp => '9-up (3 × 3)',
    PdfNUpLayout.booklet => 'Booklet (2-up, folded)',
  };

  int get columns => switch (this) {
    PdfNUpLayout.twoUpHorizontal => 2,
    PdfNUpLayout.twoUpVertical => 1,
    PdfNUpLayout.fourUp => 2,
    PdfNUpLayout.nineUp => 3,
    PdfNUpLayout.booklet => 2,
  };

  int get rows => switch (this) {
    PdfNUpLayout.twoUpHorizontal => 1,
    PdfNUpLayout.twoUpVertical => 2,
    PdfNUpLayout.fourUp => 2,
    PdfNUpLayout.nineUp => 3,
    PdfNUpLayout.booklet => 1,
  };

  bool get landscape =>
      this == PdfNUpLayout.twoUpHorizontal || this == PdfNUpLayout.booklet;
}

enum PdfGrayscaleMode { grayscale, blackAndWhite }

extension PdfGrayscaleModeX on PdfGrayscaleMode {
  String get label => switch (this) {
    PdfGrayscaleMode.grayscale => 'Grayscale',
    PdfGrayscaleMode.blackAndWhite => 'Black & white (high contrast)',
  };
}

enum PdfPageResizeMode { fitA4, fitLetter, scalePercent }

extension PdfPageResizeModeX on PdfPageResizeMode {
  String get label => switch (this) {
    PdfPageResizeMode.fitA4 => 'Fit pages to A4',
    PdfPageResizeMode.fitLetter => 'Fit pages to US Letter',
    PdfPageResizeMode.scalePercent => 'Scale by percentage',
  };
}

enum PdfSplitMode { ranges, everyNPages }

extension PdfSplitModeX on PdfSplitMode {
  String get label => switch (this) {
    PdfSplitMode.ranges => 'Custom page ranges',
    PdfSplitMode.everyNPages => 'Every N pages',
  };
}

class PdfFormFieldUpdate {
  const PdfFormFieldUpdate({
    required this.name,
    this.bounds,
    this.readOnly,
    this.tooltip,
    this.maxLength,
  });

  final String name;
  final Rect? bounds;
  final bool? readOnly;
  final String? tooltip;
  final int? maxLength;
}

class PdfAttachmentInfo {
  const PdfAttachmentInfo({
    required this.name,
    required this.size,
    this.description = '',
  });

  final String name;
  final int size;
  final String description;
}

class PdfAnnotationInfo {
  const PdfAnnotationInfo({
    required this.pageIndex,
    required this.type,
    required this.text,
    required this.author,
  });

  final int pageIndex;
  final String type;
  final String text;
  final String author;
}

class PdfPageRange {
  const PdfPageRange({required this.start, required this.end});

  /// Zero-based inclusive start page.
  final int start;

  /// Zero-based inclusive end page.
  final int end;
}

enum PdfStampPreset { approved, confidential, draft, reviewed, custom }

enum PdfFormFieldType { text, checkbox, combo }

enum PdfFormEditorAction { add, rename, editProperties, delete }

enum PdfAttachmentAction { list, add, extract }

enum PdfAnnotationManagerAction {
  list,
  exportJson,
  exportCsv,
  deleteAll,
  deletePage,
}

class PdfToolkitTool {
  const PdfToolkitTool({
    required this.id,
    required this.label,
    required this.description,
    required this.section,
    required this.tags,
  });

  final PdfToolId id;
  final String label;
  final String description;
  final PdfToolkitSection section;
  final List<String> tags;
}

class PdfPickedFile {
  const PdfPickedFile({required this.name, required this.bytes, this.path});

  final String name;
  final Uint8List bytes;
  final String? path;

  int get size => bytes.lengthInBytes;
}

class PdfOperationResult {
  const PdfOperationResult({
    required this.name,
    required this.bytes,
    required this.format,
    this.message,
  });

  final String name;
  final Uint8List bytes;
  final PdfOutputFormat format;
  final String? message;

  String get extension => switch (format) {
    PdfOutputFormat.pdf => 'pdf',
    PdfOutputFormat.png => 'png',
    PdfOutputFormat.jpg => 'jpg',
    PdfOutputFormat.txt => 'txt',
    PdfOutputFormat.zip => 'zip',
    PdfOutputFormat.docx => 'docx',
    PdfOutputFormat.md => 'md',
    PdfOutputFormat.json => 'json',
    PdfOutputFormat.csv => 'csv',
  };

  String get saveName {
    final lower = name.toLowerCase();
    return lower.endsWith('.$extension') ? name : '$name.$extension';
  }
}

class PdfPageSelection {
  const PdfPageSelection({
    this.pageIndex = 0,
    this.allPages = false,
    this.indices = const <int>[],
  });

  final int pageIndex;
  final bool allPages;
  final List<int> indices;

  bool contains(int index) {
    if (allPages) return true;
    if (indices.isEmpty) return index == pageIndex;
    return indices.contains(index);
  }
}

class PdfPlacement {
  const PdfPlacement({required this.pageIndex, required this.bounds});

  final int pageIndex;
  final Rect bounds;
}

class PdfFormFieldInfo {
  const PdfFormFieldInfo({
    required this.name,
    required this.type,
    required this.value,
    this.options = const <String>[],
  });

  final String name;
  final String type;
  final String value;
  final List<String> options;
}

class PdfMetadata {
  const PdfMetadata({
    this.title = '',
    this.author = '',
    this.subject = '',
    this.keywords = '',
    this.creator = '',
  });

  final String title;
  final String author;
  final String subject;
  final String keywords;
  final String creator;
}

class PdfHeaderFooterConfig {
  const PdfHeaderFooterConfig({
    this.headerLeft = '',
    this.headerCenter = '',
    this.headerRight = '',
    this.footerLeft = '',
    this.footerCenter = 'Page {page} of {pages}',
    this.footerRight = '',
    this.skipFirstPage = false,
    this.margin = 24,
    this.fontSize = 10,
  });

  final String headerLeft;
  final String headerCenter;
  final String headerRight;
  final String footerLeft;
  final String footerCenter;
  final String footerRight;
  final bool skipFirstPage;
  final double margin;
  final double fontSize;
}

class PdfBookmarkEntry {
  const PdfBookmarkEntry({
    required this.title,
    required this.pageIndex,
    this.level = 0,
  });

  final String title;

  /// Zero-based page index.
  final int pageIndex;

  /// Nesting depth in the bookmark tree (0 = top level).
  final int level;
}

class PdfFormFieldDraft {
  const PdfFormFieldDraft({
    required this.name,
    required this.type,
    required this.pageIndex,
    required this.bounds,
    this.value = '',
    this.options = const <String>[],
  });

  final String name;
  final PdfFormFieldType type;
  final int pageIndex;
  final Rect bounds;
  final String value;
  final List<String> options;
}

class PdfOcrTextLine {
  const PdfOcrTextLine({required this.text, required this.bounds});

  final String text;

  /// Pixel bounding box in the source page image.
  final Rect bounds;
}

class PdfSearchablePage {
  const PdfSearchablePage({required this.image, required this.lines});

  final PdfPickedFile image;
  final List<PdfOcrTextLine> lines;
}

class PdfAnnotationOptions {
  const PdfAnnotationOptions({
    this.type = PdfAnnotationType.highlight,
    this.colorHex = 'FFEB3B',
  });

  final PdfAnnotationType type;
  final String colorHex;
}

const pdfToolkitTools = <PdfToolkitTool>[
  PdfToolkitTool(
    id: PdfToolId.create,
    label: 'Create PDF',
    description: 'Build a text PDF with a table.',
    section: PdfToolkitSection.organize,
    tags: ['create', 'new'],
  ),
  PdfToolkitTool(
    id: PdfToolId.markdownToPdf,
    label: 'Markdown to PDF',
    description:
        'Create a formatted PDF document from Markdown headings, lists, code blocks, quotes, and tables.',
    section: PdfToolkitSection.convert,
    tags: ['markdown', 'pdf', 'create', 'convert', 'document', 'md'],
  ),
  PdfToolkitTool(
    id: PdfToolId.merge,
    label: 'Merge PDFs',
    description: 'Combine multiple PDFs in order.',
    section: PdfToolkitSection.organize,
    tags: ['merge', 'combine'],
  ),
  PdfToolkitTool(
    id: PdfToolId.mergeBookmarks,
    label: 'Merge with Bookmarks',
    description:
        'Merge PDFs while preserving each source outline under a file bookmark.',
    section: PdfToolkitSection.organize,
    tags: ['merge', 'bookmarks', 'outline', 'combine', 'chapters'],
  ),
  PdfToolkitTool(
    id: PdfToolId.split,
    label: 'Split PDF',
    description: 'Extract a page range or chunks.',
    section: PdfToolkitSection.organize,
    tags: ['split', 'extract pages'],
  ),
  PdfToolkitTool(
    id: PdfToolId.tilePages,
    label: 'Tile Pages (Poster)',
    description:
        'Split each PDF page into a grid of tiles for large-format poster printing.',
    section: PdfToolkitSection.organize,
    tags: ['tile', 'poster', 'split page', 'grid', 'print', 'enlarge'],
  ),
  PdfToolkitTool(
    id: PdfToolId.splitOddEven,
    label: 'Split Odd & Even Pages',
    description:
        'Separate odd-numbered and even-numbered pages into two PDFs bundled in a ZIP.',
    section: PdfToolkitSection.organize,
    tags: ['split', 'odd', 'even', 'duplex', 'scan', 'zip', 'pages'],
  ),
  PdfToolkitTool(
    id: PdfToolId.interleavePdf,
    label: 'Interleave PDFs',
    description:
        'Alternate pages from two PDFs into one document, starting with the primary PDF.',
    section: PdfToolkitSection.organize,
    tags: ['interleave', 'alternate', 'merge', 'combine', 'duplex', 'pages'],
  ),
  PdfToolkitTool(
    id: PdfToolId.splitByBookmarks,
    label: 'Split by Bookmarks',
    description:
        'Split a PDF into separate files at outline bookmarks and bundle them in a ZIP.',
    section: PdfToolkitSection.organize,
    tags: ['split', 'bookmarks', 'chapters', 'sections', 'zip'],
  ),
  PdfToolkitTool(
    id: PdfToolId.splitByText,
    label: 'Split by Text',
    description:
        'Start a new PDF segment whenever a page matches a query, whole word, or regular expression and bundle segments in a ZIP.',
    section: PdfToolkitSection.organize,
    tags: ['split', 'text', 'query', 'regex', 'chapters', 'sections', 'zip'],
  ),
  PdfToolkitTool(
    id: PdfToolId.insertPdf,
    label: 'Insert PDF Pages',
    description: 'Insert selected pages from another PDF at any position.',
    section: PdfToolkitSection.organize,
    tags: ['insert', 'import', 'pages', 'another pdf', 'merge'],
  ),
  PdfToolkitTool(
    id: PdfToolId.splitAtBlank,
    label: 'Split at Blank Pages',
    description:
        'Split a PDF into ZIP segments at blank separator pages using ink-coverage detection.',
    section: PdfToolkitSection.organize,
    tags: ['split', 'blank', 'separator', 'scan', 'chapters', 'zip'],
  ),
  PdfToolkitTool(
    id: PdfToolId.deletePages,
    label: 'Delete Pages',
    description: 'Remove selected pages.',
    section: PdfToolkitSection.organize,
    tags: ['delete', 'remove pages'],
  ),
  PdfToolkitTool(
    id: PdfToolId.removeBlankPages,
    label: 'Remove Blank Pages',
    description:
        'Automatically detect and delete blank or nearly blank pages from scanned PDFs.',
    section: PdfToolkitSection.organize,
    tags: ['blank', 'remove', 'delete', 'scan', 'cleanup', 'pages'],
  ),
  PdfToolkitTool(
    id: PdfToolId.removeTextPages,
    label: 'Remove Pages by Text',
    description:
        'Delete every page whose text matches a query, whole word, or regular expression.',
    section: PdfToolkitSection.organize,
    tags: ['remove', 'delete', 'pages', 'text', 'search', 'regex', 'cleanup'],
  ),
  PdfToolkitTool(
    id: PdfToolId.extractTextPages,
    label: 'Extract Pages by Text',
    description:
        'Keep only pages whose text matches a query, whole word, or regular expression.',
    section: PdfToolkitSection.organize,
    tags: ['extract', 'keep', 'pages', 'text', 'search', 'regex', 'filter'],
  ),
  PdfToolkitTool(
    id: PdfToolId.removeDuplicatePages,
    label: 'Remove Duplicate Pages',
    description:
        'Detect visually identical repeated pages and keep only the first copy of each.',
    section: PdfToolkitSection.organize,
    tags: ['duplicate', 'dedupe', 'remove', 'pages', 'cleanup', 'repeat'],
  ),
  PdfToolkitTool(
    id: PdfToolId.rotate,
    label: 'Rotate Pages',
    description: 'Rotate selected or all pages.',
    section: PdfToolkitSection.organize,
    tags: ['rotate'],
  ),
  PdfToolkitTool(
    id: PdfToolId.rearrange,
    label: 'Rearrange Pages',
    description: 'Save pages in a new order.',
    section: PdfToolkitSection.organize,
    tags: ['reorder', 'organize'],
  ),
  PdfToolkitTool(
    id: PdfToolId.reversePages,
    label: 'Reverse Pages',
    description: 'Save the pages in reverse order, from last page to first.',
    section: PdfToolkitSection.organize,
    tags: ['reverse', 'order', 'pages', 'flip', 'organize'],
  ),
  PdfToolkitTool(
    id: PdfToolId.crop,
    label: 'Crop PDF',
    description: 'Crop pages using preserve or raster mode.',
    section: PdfToolkitSection.edit,
    tags: ['crop'],
  ),
  PdfToolkitTool(
    id: PdfToolId.trimMargins,
    label: 'Trim Margins',
    description: 'Automatically detect and crop blank margins from every page.',
    section: PdfToolkitSection.edit,
    tags: ['trim', 'margin', 'whitespace', 'auto crop', 'scan'],
  ),
  PdfToolkitTool(
    id: PdfToolId.addText,
    label: 'Add Text',
    description: 'Place text on a page.',
    section: PdfToolkitSection.edit,
    tags: ['text'],
  ),
  PdfToolkitTool(
    id: PdfToolId.addImage,
    label: 'Add Image',
    description: 'Place an image on a page.',
    section: PdfToolkitSection.edit,
    tags: ['image'],
  ),
  PdfToolkitTool(
    id: PdfToolId.imageWatermark,
    label: 'Image Watermark',
    description: 'Add a centered image watermark.',
    section: PdfToolkitSection.edit,
    tags: ['watermark'],
  ),
  PdfToolkitTool(
    id: PdfToolId.textWatermark,
    label: 'Text Watermark',
    description: 'Add a removable named text layer.',
    section: PdfToolkitSection.edit,
    tags: ['watermark'],
  ),
  PdfToolkitTool(
    id: PdfToolId.pageNumbers,
    label: 'Page Numbers',
    description:
        'Add custom page numbering with templates, positions, start number, and cover skip.',
    section: PdfToolkitSection.edit,
    tags: ['number', 'page number', 'format', 'position'],
  ),
  PdfToolkitTool(
    id: PdfToolId.annotate,
    label: 'Annotate PDF',
    description:
        'Highlight, underline, strike through, add notes, shapes, arrows, stamps, and freehand marks.',
    section: PdfToolkitSection.edit,
    tags: ['annotate', 'highlight', 'note', 'draw', 'shape'],
  ),
  PdfToolkitTool(
    id: PdfToolId.addLink,
    label: 'Add Link',
    description: 'Add a clickable web link over the selected placement area.',
    section: PdfToolkitSection.edit,
    tags: ['link', 'url', 'hyperlink', 'annotation', 'clickable'],
  ),
  PdfToolkitTool(
    id: PdfToolId.autoLink,
    label: 'Auto-Detect Links',
    description:
        'Find URLs and email addresses in page text and turn them into clickable links.',
    section: PdfToolkitSection.edit,
    tags: ['link', 'auto link', 'url', 'email', 'hyperlink', 'clickable'],
  ),
  PdfToolkitTool(
    id: PdfToolId.bates,
    label: 'Bates Numbering',
    description:
        'Stamp sequential Bates numbers with prefix, suffix, start value, and digit padding.',
    section: PdfToolkitSection.edit,
    tags: ['bates', 'numbering', 'legal', 'index', 'stamp'],
  ),
  PdfToolkitTool(
    id: PdfToolId.eSign,
    label: 'eSign PDF',
    description: 'Draw and place a visual signature.',
    section: PdfToolkitSection.edit,
    tags: ['sign', 'signature'],
  ),
  PdfToolkitTool(
    id: PdfToolId.protect,
    label: 'Password Protect',
    description: 'Encrypt with open and owner passwords.',
    section: PdfToolkitSection.security,
    tags: ['password', 'encrypt'],
  ),
  PdfToolkitTool(
    id: PdfToolId.unlock,
    label: 'Unlock PDF',
    description: 'Save a decrypted copy when password is known.',
    section: PdfToolkitSection.security,
    tags: ['password', 'decrypt'],
  ),
  PdfToolkitTool(
    id: PdfToolId.redact,
    label: 'Redact PDF',
    description: 'Overlay or securely rasterize redactions.',
    section: PdfToolkitSection.security,
    tags: ['redact'],
  ),
  PdfToolkitTool(
    id: PdfToolId.removeWatermark,
    label: 'Remove Watermark',
    description: 'Remove Dexor-created named layers.',
    section: PdfToolkitSection.security,
    tags: ['watermark', 'remove'],
  ),
  PdfToolkitTool(
    id: PdfToolId.sanitize,
    label: 'Sanitize PDF',
    description:
        'Remove metadata, annotations, attachments, form fields, or bookmarks before sharing.',
    section: PdfToolkitSection.security,
    tags: ['sanitize', 'privacy', 'metadata', 'strip', 'clean', 'redact'],
  ),
  PdfToolkitTool(
    id: PdfToolId.compress,
    label: 'Compress PDF',
    description: 'Compress streams or rasterize pages.',
    section: PdfToolkitSection.security,
    tags: ['compress'],
  ),
  PdfToolkitTool(
    id: PdfToolId.compressTarget,
    label: 'Compress to Size',
    description:
        'Compress a PDF to fit a target size in KB using image quality and scale tuning.',
    section: PdfToolkitSection.security,
    tags: ['compress', 'target', 'size', 'upload', 'limit', 'kb'],
  ),
  PdfToolkitTool(
    id: PdfToolId.extractText,
    label: 'Extract Text',
    description: 'Extract selectable PDF text.',
    section: PdfToolkitSection.convert,
    tags: ['extract', 'text'],
  ),
  PdfToolkitTool(
    id: PdfToolId.extractImages,
    label: 'Extract Page Images',
    description: 'Rasterize pages to PNG files.',
    section: PdfToolkitSection.convert,
    tags: ['image', 'extract'],
  ),
  PdfToolkitTool(
    id: PdfToolId.pdfToImages,
    label: 'PDF to JPG/PNG',
    description: 'Render pages to image files.',
    section: PdfToolkitSection.convert,
    tags: ['convert', 'jpg', 'png'],
  ),
  PdfToolkitTool(
    id: PdfToolId.imagesToPdf,
    label: 'Images to PDF',
    description: 'Create one PDF from images.',
    section: PdfToolkitSection.convert,
    tags: ['image', 'pdf'],
  ),
  PdfToolkitTool(
    id: PdfToolId.pdfA,
    label: 'PDF/A Export',
    description:
        'Convert a PDF to an archival PDF/A-1b, PDF/A-2b, or PDF/A-3b file.',
    section: PdfToolkitSection.convert,
    tags: ['pdfa', 'archive', 'iso', 'compliance', 'long term'],
  ),
  PdfToolkitTool(
    id: PdfToolId.pdfToTextFile,
    label: 'PDF to Text File',
    description: 'Export extracted text as TXT.',
    section: PdfToolkitSection.convert,
    tags: ['txt', 'text'],
  ),
  PdfToolkitTool(
    id: PdfToolId.pdfToDocx,
    label: 'PDF to Word',
    description:
        'Convert extracted PDF text into an editable Microsoft Word (.docx) document.',
    section: PdfToolkitSection.convert,
    tags: ['docx', 'word', 'convert', 'editable'],
  ),
  PdfToolkitTool(
    id: PdfToolId.pdfToMarkdown,
    label: 'PDF to Markdown',
    description:
        'Convert PDF text into Markdown with headings, lists, paragraphs, and page breaks.',
    section: PdfToolkitSection.convert,
    tags: ['markdown', 'md', 'convert', 'text', 'headings'],
  ),
  PdfToolkitTool(
    id: PdfToolId.grayscale,
    label: 'Grayscale PDF',
    description:
        'Convert PDF pages to grayscale or high-contrast black and white.',
    section: PdfToolkitSection.convert,
    tags: ['grayscale', 'black and white', 'mono', 'print', 'convert'],
  ),
  PdfToolkitTool(
    id: PdfToolId.ocr,
    label: 'OCR',
    description:
        'Recognize text from scans or images in multiple scripts, with optional searchable PDF output.',
    section: PdfToolkitSection.convert,
    tags: ['ocr', 'scan', 'searchable pdf', 'text layer', 'language', 'script'],
  ),
  PdfToolkitTool(
    id: PdfToolId.compare,
    label: 'Compare PDFs',
    description: 'Generate raster visual diffs.',
    section: PdfToolkitSection.convert,
    tags: ['diff', 'compare'],
  ),
  PdfToolkitTool(
    id: PdfToolId.fillForm,
    label: 'Fill PDF Form',
    description:
        'Fill forms interactively with per-field text, checkbox, and dropdown controls.',
    section: PdfToolkitSection.forms,
    tags: ['form', 'fill', 'interactive', 'checkbox', 'dropdown'],
  ),
  PdfToolkitTool(
    id: PdfToolId.formData,
    label: 'Form Data',
    description:
        'Export PDF form fields to JSON or CSV, or import JSON values into a form.',
    section: PdfToolkitSection.forms,
    tags: ['form', 'data', 'json', 'csv', 'export', 'import', 'fill'],
  ),
  PdfToolkitTool(
    id: PdfToolId.metadata,
    label: 'Metadata Editor',
    description: 'Read and edit document metadata.',
    section: PdfToolkitSection.forms,
    tags: ['metadata'],
  ),
  PdfToolkitTool(
    id: PdfToolId.flatten,
    label: 'Flatten PDF',
    description: 'Flatten forms and annotations.',
    section: PdfToolkitSection.forms,
    tags: ['flatten'],
  ),
  PdfToolkitTool(
    id: PdfToolId.flattenForms,
    label: 'Flatten Forms',
    description:
        'Flatten form fields into page content while leaving annotations editable.',
    section: PdfToolkitSection.forms,
    tags: ['form', 'flatten', 'fields', 'lock'],
  ),
  PdfToolkitTool(
    id: PdfToolId.flattenAnnotations,
    label: 'Flatten Annotations',
    description:
        'Burn comments, markup, and notes into page content while keeping form fields editable.',
    section: PdfToolkitSection.edit,
    tags: ['flatten', 'annotations', 'comments', 'markup', 'burn'],
  ),
  PdfToolkitTool(
    id: PdfToolId.viewer,
    label: 'PDF Viewer',
    description: 'Preview PDFs with pinch zoom.',
    section: PdfToolkitSection.viewer,
    tags: ['viewer', 'preview'],
  ),
  PdfToolkitTool(
    id: PdfToolId.inspector,
    label: 'PDF Inspector',
    description:
        'Generate a local report of pages, sizes, encryption, permissions, metadata, annotations, bookmarks, attachments, forms, and text stats.',
    section: PdfToolkitSection.viewer,
    tags: ['inspect', 'report', 'security', 'info', 'properties', 'audit'],
  ),
  PdfToolkitTool(
    id: PdfToolId.pickShare,
    label: 'Pick & Share',
    description: 'Open, save, and share outputs.',
    section: PdfToolkitSection.viewer,
    tags: ['share', 'open'],
  ),
  PdfToolkitTool(
    id: PdfToolId.headerFooter,
    label: 'Headers & Footers',
    description:
        'Add custom headers, footers, dates, document titles, and Page X of Y.',
    section: PdfToolkitSection.edit,
    tags: ['header', 'footer', 'page numbers', 'date'],
  ),
  PdfToolkitTool(
    id: PdfToolId.stamp,
    label: 'Stamp',
    description:
        'Apply Approved, Confidential, Draft, Reviewed, or custom text stamps.',
    section: PdfToolkitSection.edit,
    tags: ['stamp', 'approved', 'confidential', 'draft', 'reviewed'],
  ),
  PdfToolkitTool(
    id: PdfToolId.searchRedact,
    label: 'Search & Redact',
    description:
        'Find and redact every text or regex match across the document.',
    section: PdfToolkitSection.security,
    tags: ['redact', 'search', 'regex', 'privacy'],
  ),
  PdfToolkitTool(
    id: PdfToolId.batch,
    label: 'Batch PDFs',
    description:
        'Compress, rotate, watermark, protect, unlock, or OCR multiple PDFs at once.',
    section: PdfToolkitSection.organize,
    tags: ['batch', 'multiple', 'bulk', 'compress', 'ocr'],
  ),
  PdfToolkitTool(
    id: PdfToolId.bookmarks,
    label: 'Bookmarks',
    description:
        'View, add, rename, reorder, nest, and remove PDF outline bookmarks.',
    section: PdfToolkitSection.organize,
    tags: ['bookmark', 'outline', 'toc', 'nested', 'hierarchy'],
  ),
  PdfToolkitTool(
    id: PdfToolId.autoBookmarks,
    label: 'Auto Bookmarks',
    description:
        'Generate nested outline bookmarks automatically from heading-sized text.',
    section: PdfToolkitSection.organize,
    tags: ['bookmarks', 'auto', 'headings', 'outline', 'toc'],
  ),
  PdfToolkitTool(
    id: PdfToolId.toc,
    label: 'Table of Contents',
    description:
        'Prepend a clickable table of contents page built from PDF bookmarks.',
    section: PdfToolkitSection.organize,
    tags: ['toc', 'table of contents', 'bookmarks', 'links', 'navigation'],
  ),
  PdfToolkitTool(
    id: PdfToolId.pageTools,
    label: 'Page Tools',
    description:
        'Insert blank pages, duplicate pages, or extract selected pages into a new PDF.',
    section: PdfToolkitSection.organize,
    tags: ['insert', 'blank page', 'duplicate', 'extract pages'],
  ),
  PdfToolkitTool(
    id: PdfToolId.nUp,
    label: 'N-Up Impose',
    description:
        'Arrange PDF pages on sheets with 2-up, 4-up, 9-up, or print-ready booklet imposition.',
    section: PdfToolkitSection.organize,
    tags: ['n-up', 'impose', 'multiple pages', 'sheet', '4-up'],
  ),
  PdfToolkitTool(
    id: PdfToolId.resizePages,
    label: 'Resize Pages',
    description: 'Scale PDF pages to A4, US Letter, or a custom percentage.',
    section: PdfToolkitSection.organize,
    tags: ['resize', 'scale', 'a4', 'letter', 'page size'],
  ),
  PdfToolkitTool(
    id: PdfToolId.splitFiles,
    label: 'Split to Files',
    description:
        'Split a PDF by page ranges or every N pages into a ZIP of PDF files.',
    section: PdfToolkitSection.organize,
    tags: ['split', 'ranges', 'chunks', 'zip', 'batch'],
  ),
  PdfToolkitTool(
    id: PdfToolId.formEditor,
    label: 'Form Field Editor',
    description:
        'Create, rename, edit properties (position/size, read-only, tooltip, max length), and delete interactive form fields.',
    section: PdfToolkitSection.forms,
    tags: ['form', 'field', 'create', 'rename', 'delete'],
  ),
  PdfToolkitTool(
    id: PdfToolId.attachments,
    label: 'Attachments',
    description: 'List, add, and extract embedded PDF file attachments.',
    section: PdfToolkitSection.organize,
    tags: ['attach', 'attachment', 'embedded', 'files', 'extract'],
  ),
  PdfToolkitTool(
    id: PdfToolId.annotationManager,
    label: 'Annotation Manager',
    description:
        'List annotations, export them to JSON or CSV, and delete all or by page.',
    section: PdfToolkitSection.edit,
    tags: [
      'annotation',
      'comments',
      'export',
      'json',
      'csv',
      'remove',
      'delete',
      'markup',
    ],
  ),
  PdfToolkitTool(
    id: PdfToolId.scan,
    label: 'Scan to PDF',
    description:
        'Capture multi-page documents with perspective flattening, auto-crop, book spread split, ID card merge, QR/barcode detection, OCR scripts, searchable PDF, and JPG export.',
    section: PdfToolkitSection.convert,
    tags: [
      'scan',
      'camera',
      'document scanner',
      'perspective',
      'book split',
      'id card',
      'two-sided',
      'qr',
      'barcode',
      'ocr',
      'searchable pdf',
      'pdf',
    ],
  ),
];

PdfToolkitTool toolForId(PdfToolId id) {
  return pdfToolkitTools.firstWhere((tool) => tool.id == id);
}
