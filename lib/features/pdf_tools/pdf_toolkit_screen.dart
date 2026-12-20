import 'dart:convert';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:pdfx/pdfx.dart' as pdfx;
import 'package:signature/signature.dart';

import 'pdf_file_service.dart';
import 'pdf_operations_service.dart';
import 'document_scanner_screen.dart';
import 'pdf_toolkit_models.dart';

class PdfToolkitScreen extends StatefulWidget {
  const PdfToolkitScreen({super.key, this.initialTool = PdfToolId.create});

  final PdfToolId initialTool;

  @override
  State<PdfToolkitScreen> createState() => _PdfToolkitScreenState();
}

class _PdfToolkitScreenState extends State<PdfToolkitScreen>
    with SingleTickerProviderStateMixin {
  static const _sections = PdfToolkitSection.values;

  final PdfFileService _files = const PdfFileService();
  final PdfOperationsService _pdf = const PdfOperationsService();
  late final TabController _tabController;
  late PdfToolId _selectedTool;

  PdfPickedFile? _primaryPdf;
  PdfPickedFile? _comparePdf;
  List<PdfPickedFile> _pdfs = const <PdfPickedFile>[];
  List<PdfPickedFile> _images = const <PdfPickedFile>[];
  List<PdfPickedFile> _attachments = const <PdfPickedFile>[];
  PdfOperationResult? _result;
  String _textOutput = '';
  String _status = '';
  bool _busy = false;

  PdfFidelityMode _mode = PdfFidelityMode.preserveStructure;
  PdfOutputFormat _imageFormat = PdfOutputFormat.png;
  bool _allPages = true;
  bool _flattenAfterFill = true;
  bool _searchableOcr = false;
  PdfOcrScript _ocrScript = PdfOcrScript.latin;
  PdfAConformance _pdfAConformance = PdfAConformance.a2b;
  bool _allowPrinting = true;
  bool _allowCopying = false;
  bool _allowEditing = false;
  bool _allowAnnotations = false;
  bool _allowForms = true;
  bool _allowAssembling = false;
  bool _allowAccessibility = false;
  bool _allowFullQualityPrinting = true;
  int _degrees = 90;
  PdfAnnotationType _annotationType = PdfAnnotationType.highlight;
  String _annotationColorHex = 'FFEB3B';
  PdfStampPreset _stampPreset = PdfStampPreset.approved;
  String _stampColorHex = 'D32F2F';
  double _stampOpacity = 0.82;
  double _stampRotation = -8;
  bool _searchUseRegex = false;
  bool _textPagesUseRegex = false;
  bool _textPagesCaseSensitive = false;
  bool _textPagesWholeWord = false;
  bool _searchCaseSensitive = false;
  bool _searchWholeWord = false;
  PdfFidelityMode _searchMode = PdfFidelityMode.rasterized;
  PdfBatchOperation _batchOperation = PdfBatchOperation.compress;
  int _batchDegrees = 90;
  PdfPageOperation _pageOperation = PdfPageOperation.insertBlank;
  PdfFormEditorAction _formAction = PdfFormEditorAction.add;
  PdfFormFieldType _formFieldType = PdfFormFieldType.text;
  PdfScanPageSize _imageToPdfPageSize = PdfScanPageSize.fitImage;
  PdfNUpLayout _nUpLayout = PdfNUpLayout.fourUp;
  PdfScanPageSize _nUpPageSize = PdfScanPageSize.a4;
  PdfPageResizeMode _resizeMode = PdfPageResizeMode.fitA4;
  PdfSplitMode _splitFilesMode = PdfSplitMode.everyNPages;
  PdfAttachmentAction _attachmentAction = PdfAttachmentAction.add;
  PdfAnnotationManagerAction _annotationAction =
      PdfAnnotationManagerAction.list;
  bool _formFieldReadOnly = false;
  bool _formFieldUpdateBounds = true;
  bool _batesSkipFirstPage = false;
  PdfPageNumberPosition _pageNumberPosition =
      PdfPageNumberPosition.bottomCenter;
  bool _pageNumberSkipFirst = false;
  int _splitBookmarkLevel = 0;
  bool _autoLinkUrls = true;
  bool _autoLinkEmails = true;
  PdfGrayscaleMode _grayscaleMode = PdfGrayscaleMode.grayscale;
  bool _tocIncludeNested = true;
  bool _sanitizeMetadata = true;
  bool _sanitizeAnnotations = true;
  bool _sanitizeAttachments = true;
  bool _sanitizeForms = false;
  bool _sanitizeBookmarks = false;
  bool _markdownHeadings = true;
  bool _markdownPageBreaks = true;
  PdfFormDataAction _formDataAction = PdfFormDataAction.exportJson;
  PdfPickedFile? _formDataFile;
  int _newBookmarkLevel = 0;
  List<PdfBookmarkEntry> _bookmarks = <PdfBookmarkEntry>[];
  bool _skipFirstPage = false;
  PdfPlacement _placement = const PdfPlacement(
    pageIndex: 0,
    bounds: Rect.fromLTWH(72, 96, 220, 90),
  );
  List<PdfFormFieldInfo> _formFields = const <PdfFormFieldInfo>[];

  final _titleController = TextEditingController(text: 'Dexor PDF');
  final _markdownController = TextEditingController(
    text:
        '# Project Report\n\nThis PDF was created from **Markdown**.\n\n'
        '- Fast\n- Offline\n\n> Written locally with Dexor.',
  );
  final _bodyController = TextEditingController(
    text: 'This PDF was created fully on device.',
  );
  final _toolTextController = TextEditingController(text: 'Draft');
  final _passwordController = TextEditingController();
  final _ownerPasswordController = TextEditingController();
  final _layerController = TextEditingController(text: 'dexor_watermark_text');
  final _pagesController = TextEditingController(text: '1');
  final _orderController = TextEditingController(text: '1,2,3');
  final _startPageController = TextEditingController(text: '1');
  final _endPageController = TextEditingController(text: '1');
  final _targetPageController = TextEditingController(text: '1');
  final _fontSizeController = TextEditingController(text: '16');
  final _formValuesController = TextEditingController();
  final _metadataTitleController = TextEditingController();
  final _metadataAuthorController = TextEditingController();
  final _metadataSubjectController = TextEditingController();
  final _metadataKeywordsController = TextEditingController();
  final _metadataCreatorController = TextEditingController(text: 'Dexor');
  final _headerLeftController = TextEditingController();
  final _headerCenterController = TextEditingController();
  final _headerRightController = TextEditingController();
  final _footerLeftController = TextEditingController();
  final _footerCenterController = TextEditingController(
    text: 'Page {page} of {pages}',
  );
  final _footerRightController = TextEditingController();
  final _searchQueryController = TextEditingController();
  final _textPagesQueryController = TextEditingController();
  final _batchWatermarkController = TextEditingController(text: 'DEXOR');
  final _bookmarkTitleController = TextEditingController();
  final _bookmarkPageController = TextEditingController(text: '1');
  final _blankCountController = TextEditingController(text: '1');
  final _formFieldNameController = TextEditingController();
  final _formFieldValueController = TextEditingController();
  final _formFieldOptionsController = TextEditingController();
  final _formOldNameController = TextEditingController();
  final _formNewNameController = TextEditingController();
  final _headerFooterMarginController = TextEditingController(text: '24');
  final _headerFooterFontSizeController = TextEditingController(text: '10');
  final _resizePercentController = TextEditingController(text: '100');
  final _splitChunkController = TextEditingController(text: '1');
  final _splitRangesController = TextEditingController(text: '1-2,3-4');
  final _trimThresholdController = TextEditingController(text: '96');
  final _trimPaddingController = TextEditingController(text: '12');
  final _bwThresholdController = TextEditingController(text: '170');
  final _tocTitleController = TextEditingController(text: 'Table of Contents');
  final _headingMinFontController = TextEditingController(text: '14');
  final _headingMaxLengthController = TextEditingController(text: '90');
  final _headingMaxLevelsController = TextEditingController(text: '3');
  final _inspectionPasswordController = TextEditingController();
  final _tileColumnsController = TextEditingController(text: '2');
  final _tileRowsController = TextEditingController(text: '2');
  final _blankThresholdController = TextEditingController(text: '96');
  final _blankToleranceController = TextEditingController(text: '0.5');
  final _targetCompressKbController = TextEditingController(text: '500');
  final _formDataJsonController = TextEditingController();
  final _annotationPageController = TextEditingController(text: '1');
  final _formFieldTooltipController = TextEditingController();
  final _formFieldMaxLengthController = TextEditingController(text: '0');
  final _batesPrefixController = TextEditingController();
  final _batesSuffixController = TextEditingController();
  final _batesStartController = TextEditingController(text: '1');
  final _batesDigitsController = TextEditingController(text: '6');
  final _batesFontSizeController = TextEditingController(text: '10');
  final _insertPdfPagesController = TextEditingController();
  final _linkUrlController = TextEditingController();
  final _linkLabelController = TextEditingController();
  final _pageNumberFormatController = TextEditingController(
    text: 'Page {page} of {pages}',
  );
  final _pageNumberStartController = TextEditingController(text: '1');
  final _pageNumberFontSizeController = TextEditingController(text: '10');
  final _pageNumberMarginController = TextEditingController(text: '25');
  final Map<String, TextEditingController> _fillControllers = {};
  final Map<String, bool> _fillCheckValues = {};
  final Map<String, String> _fillComboValues = {};
  final _signatureController = SignatureController(
    penStrokeWidth: 3,
    penColor: Colors.black,
    exportBackgroundColor: Colors.transparent,
  );

  @override
  void initState() {
    super.initState();
    _selectedTool = widget.initialTool;
    _tabController = TabController(
      length: _sections.length,
      vsync: this,
      initialIndex: toolForId(widget.initialTool).section.index,
    )..addListener(_syncSelectedToolToTab);
  }

  @override
  void dispose() {
    _tabController
      ..removeListener(_syncSelectedToolToTab)
      ..dispose();
    _titleController.dispose();
    _markdownController.dispose();
    _bodyController.dispose();
    _toolTextController.dispose();
    _passwordController.dispose();
    _ownerPasswordController.dispose();
    _layerController.dispose();
    _pagesController.dispose();
    _orderController.dispose();
    _startPageController.dispose();
    _endPageController.dispose();
    _targetPageController.dispose();
    _fontSizeController.dispose();
    _formValuesController.dispose();
    _metadataTitleController.dispose();
    _metadataAuthorController.dispose();
    _metadataSubjectController.dispose();
    _metadataKeywordsController.dispose();
    _metadataCreatorController.dispose();
    _headerLeftController.dispose();
    _headerCenterController.dispose();
    _headerRightController.dispose();
    _footerLeftController.dispose();
    _footerCenterController.dispose();
    _footerRightController.dispose();
    _searchQueryController.dispose();
    _textPagesQueryController.dispose();
    _batchWatermarkController.dispose();
    _bookmarkTitleController.dispose();
    _bookmarkPageController.dispose();
    _blankCountController.dispose();
    _formFieldNameController.dispose();
    _formFieldValueController.dispose();
    _formFieldOptionsController.dispose();
    _formOldNameController.dispose();
    _formNewNameController.dispose();
    _headerFooterMarginController.dispose();
    _headerFooterFontSizeController.dispose();
    _resizePercentController.dispose();
    _splitChunkController.dispose();
    _splitRangesController.dispose();
    _trimThresholdController.dispose();
    _trimPaddingController.dispose();
    _bwThresholdController.dispose();
    _tocTitleController.dispose();
    _headingMinFontController.dispose();
    _headingMaxLengthController.dispose();
    _headingMaxLevelsController.dispose();
    _inspectionPasswordController.dispose();
    _tileColumnsController.dispose();
    _tileRowsController.dispose();
    _blankThresholdController.dispose();
    _blankToleranceController.dispose();
    _targetCompressKbController.dispose();
    _formDataJsonController.dispose();
    _annotationPageController.dispose();
    _formFieldTooltipController.dispose();
    _formFieldMaxLengthController.dispose();
    _batesPrefixController.dispose();
    _batesSuffixController.dispose();
    _batesStartController.dispose();
    _batesDigitsController.dispose();
    _batesFontSizeController.dispose();
    _insertPdfPagesController.dispose();
    _linkUrlController.dispose();
    _linkLabelController.dispose();
    _pageNumberFormatController.dispose();
    _pageNumberStartController.dispose();
    _pageNumberFontSizeController.dispose();
    _pageNumberMarginController.dispose();
    for (final controller in _fillControllers.values) {
      controller.dispose();
    }
    _signatureController.dispose();
    super.dispose();
  }

  void _syncSelectedToolToTab() {
    if (_tabController.indexIsChanging) return;
    final section = _sections[_tabController.index];
    if (toolForId(_selectedTool).section == section) return;
    setState(() {
      _selectedTool = pdfToolkitTools
          .firstWhere((tool) => tool.section == section)
          .id;
    });
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(
        title: const Text('PDF Toolkit'),
        bottom: TabBar(
          controller: _tabController,
          isScrollable: true,
          tabs: const [
            Tab(text: 'Organize'),
            Tab(text: 'Edit'),
            Tab(text: 'Security'),
            Tab(text: 'Convert/OCR'),
            Tab(text: 'Forms/Metadata'),
            Tab(text: 'Viewer/Share'),
          ],
        ),
      ),
      body: SafeArea(
        child: TabBarView(
          controller: _tabController,
          physics: const NeverScrollableScrollPhysics(),
          children: [
            for (final section in _sections) _buildSection(context, section),
          ],
        ),
      ),
      bottomNavigationBar: _busy
          ? LinearProgressIndicator(color: theme.colorScheme.primary)
          : null,
    );
  }

  Widget _buildSection(BuildContext context, PdfToolkitSection section) {
    final tools = pdfToolkitTools
        .where((tool) => tool.section == section)
        .toList(growable: false);
    final activeTool = toolForId(_selectedTool).section == section
        ? toolForId(_selectedTool)
        : tools.first;
    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 1120),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  for (final tool in tools)
                    ChoiceChip(
                      label: Text(tool.label),
                      selected: _selectedTool == tool.id,
                      onSelected: _busy
                          ? null
                          : (_) => setState(() {
                              _selectedTool = tool.id;
                              _result = null;
                              _textOutput = '';
                              _status = '';
                            }),
                    ),
                ],
              ),
              const SizedBox(height: 16),
              LayoutBuilder(
                builder: (context, constraints) {
                  final wide = constraints.maxWidth >= 900;
                  if (!wide) {
                    return Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        _buildControls(context, activeTool),
                        const SizedBox(height: 16),
                        _buildPreviewAndOutput(context, activeTool),
                      ],
                    );
                  }
                  return Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        flex: 5,
                        child: _buildControls(context, activeTool),
                      ),
                      const SizedBox(width: 16),
                      Expanded(
                        flex: 4,
                        child: _buildPreviewAndOutput(context, activeTool),
                      ),
                    ],
                  );
                },
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildControls(BuildContext context, PdfToolkitTool tool) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _Panel(
          title: tool.label,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(tool.description),
              const SizedBox(height: 12),
              _buildFilePickers(tool.id),
              const SizedBox(height: 12),
              _buildToolOptions(tool.id),
              const SizedBox(height: 16),
              FilledButton.icon(
                onPressed: _busy || !_canRun(tool.id) ? null : _runSelectedTool,
                icon: Icon(_runIcon(tool.id)),
                label: Text(_runLabel(tool.id)),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildPreviewAndOutput(BuildContext context, PdfToolkitTool tool) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (_usesPlacement(tool.id))
          _Panel(
            title: 'Preview Placement',
            child: Column(
              children: [
                _PlacementEditor(
                  placement: _placement,
                  onChanged: (placement) =>
                      setState(() => _placement = placement),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: _targetPageController,
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(
                    labelText: 'Target page',
                    border: OutlineInputBorder(),
                  ),
                ),
              ],
            ),
          ),
        if (tool.id == PdfToolId.eSign ||
            (tool.id == PdfToolId.annotate &&
                _annotationType == PdfAnnotationType.freehand))
          _Panel(
            title: tool.id == PdfToolId.eSign
                ? 'Signature'
                : 'Freehand drawing',
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Container(
                  height: 180,
                  decoration: BoxDecoration(
                    border: Border.all(
                      color: Theme.of(context).colorScheme.outlineVariant,
                    ),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Signature(
                    controller: _signatureController,
                    backgroundColor: Theme.of(context).colorScheme.surface,
                  ),
                ),
                const SizedBox(height: 8),
                Align(
                  alignment: Alignment.centerRight,
                  child: TextButton.icon(
                    onPressed: _signatureController.clear,
                    icon: const Icon(Icons.backspace_outlined),
                    label: const Text('Clear'),
                  ),
                ),
              ],
            ),
          ),
        if (tool.id == PdfToolId.viewer && _primaryPdf?.path != null)
          _Panel(
            title: 'Viewer',
            child: SizedBox(
              height: 520,
              child: _PdfxFileViewer(path: _primaryPdf!.path!),
            ),
          ),
        _Panel(title: 'Output', child: _buildOutput(context)),
      ],
    );
  }

  Widget _buildFilePickers(PdfToolId tool) {
    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: [
        if (_needsPrimaryPdf(tool))
          FilledButton.tonalIcon(
            onPressed: _busy ? null : _pickPrimaryPdf,
            icon: const Icon(Icons.picture_as_pdf_outlined),
            label: Text(_primaryPdf == null ? 'Select PDF' : _primaryPdf!.name),
          ),
        if (_needsMultiplePdfs(tool))
          FilledButton.tonalIcon(
            onPressed: _busy ? null : _pickPdfs,
            icon: const Icon(Icons.library_books_outlined),
            label: Text(
              _pdfs.isEmpty ? 'Select PDFs' : '${_pdfs.length} PDFs selected',
            ),
          ),
        if (_needsImages(tool))
          FilledButton.tonalIcon(
            onPressed: _busy ? null : _pickImages,
            icon: const Icon(Icons.image_outlined),
            label: Text(
              _images.isEmpty
                  ? 'Select images'
                  : '${_images.length} image(s) selected',
            ),
          ),
        if (_needsSecondPdf(tool))
          FilledButton.tonalIcon(
            onPressed: _busy ? null : _pickComparePdf,
            icon: Icon(
              tool == PdfToolId.insertPdf
                  ? Icons.picture_as_pdf_outlined
                  : tool == PdfToolId.interleavePdf
                  ? Icons.swap_horiz
                  : Icons.compare_outlined,
            ),
            label: Text(
              _comparePdf == null
                  ? (tool == PdfToolId.insertPdf
                        ? 'Select source PDF'
                        : tool == PdfToolId.interleavePdf
                        ? 'Select second PDF'
                        : 'Select compare PDF')
                  : _comparePdf!.name,
            ),
          ),
      ],
    );
  }

  Widget _buildToolOptions(PdfToolId tool) {
    final commonPageInput = TextField(
      controller: _pagesController,
      decoration: const InputDecoration(
        labelText: 'Pages',
        helperText: 'Use 1,3-5. Leave as 1 for one-page tools.',
        border: OutlineInputBorder(),
      ),
    );

    switch (tool) {
      case PdfToolId.create:
        return Column(
          children: [
            TextField(
              controller: _titleController,
              decoration: const InputDecoration(
                labelText: 'Title',
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _bodyController,
              minLines: 4,
              maxLines: 8,
              decoration: const InputDecoration(
                labelText: 'Body',
                border: OutlineInputBorder(),
              ),
            ),
          ],
        );
      case PdfToolId.markdownToPdf:
        return Column(
          children: [
            TextField(
              controller: _titleController,
              decoration: const InputDecoration(
                labelText: 'Title',
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _markdownController,
              minLines: 8,
              maxLines: 16,
              decoration: const InputDecoration(
                labelText: 'Markdown content',
                border: OutlineInputBorder(),
              ),
            ),
          ],
        );
      case PdfToolId.merge:
        return _FileList(
          files: _pdfs,
          onReorder: _reorderPickedPdf,
          onRemove: _removePickedPdf,
        );
      case PdfToolId.split:
        return Row(
          children: [
            Expanded(child: _numberField(_startPageController, 'Start page')),
            const SizedBox(width: 12),
            Expanded(child: _numberField(_endPageController, 'End page')),
          ],
        );
      case PdfToolId.deletePages:
        return commonPageInput;
      case PdfToolId.rotate:
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SwitchListTile(
              value: _allPages,
              onChanged: (value) => setState(() => _allPages = value),
              title: const Text('Rotate all pages'),
              contentPadding: EdgeInsets.zero,
            ),
            if (!_allPages) commonPageInput,
            const SizedBox(height: 12),
            DropdownButtonFormField<int>(
              initialValue: _degrees,
              decoration: const InputDecoration(
                labelText: 'Rotation',
                border: OutlineInputBorder(),
              ),
              items: const [
                DropdownMenuItem(value: 90, child: Text('90 degrees')),
                DropdownMenuItem(value: 180, child: Text('180 degrees')),
                DropdownMenuItem(value: 270, child: Text('270 degrees')),
              ],
              onChanged: (value) => setState(() => _degrees = value ?? 90),
            ),
          ],
        );
      case PdfToolId.rearrange:
        return TextField(
          controller: _orderController,
          decoration: const InputDecoration(
            labelText: 'New page order',
            helperText: 'Example: 3,1,2',
            border: OutlineInputBorder(),
          ),
        );
      case PdfToolId.crop:
      case PdfToolId.redact:
      case PdfToolId.compress:
        return _modePicker(tool);
      case PdfToolId.compressTarget:
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _numberField(_targetCompressKbController, 'Target size (KB)'),
            const SizedBox(height: 8),
            Text(
              'Renders pages locally and tunes JPEG quality and resolution to fit the target size.',
              style: Theme.of(context).textTheme.bodySmall,
            ),
          ],
        );
      case PdfToolId.addText:
        return Column(
          children: [
            TextField(
              controller: _toolTextController,
              decoration: const InputDecoration(
                labelText: 'Text',
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _fontSizeController,
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(
                labelText: 'Font size',
                border: OutlineInputBorder(),
              ),
            ),
          ],
        );
      case PdfToolId.addImage:
        return const Text(
          'Select an image, then drag the placement box to position it.',
        );
      case PdfToolId.imageWatermark:
        return const Text(
          'Select a watermark image. It will be centered on every page.',
        );
      case PdfToolId.textWatermark:
        return Column(
          children: [
            TextField(
              controller: _toolTextController,
              decoration: const InputDecoration(
                labelText: 'Watermark text',
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _layerController,
              decoration: const InputDecoration(
                labelText: 'Layer name',
                border: OutlineInputBorder(),
              ),
            ),
          ],
        );
      case PdfToolId.pageNumbers:
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            TextField(
              controller: _pageNumberFormatController,
              decoration: const InputDecoration(
                labelText: 'Number format',
                helperText: 'Placeholders: {page}, {pages}, {start}, {end}',
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 10),
            Row(
              children: [
                Expanded(
                  child: _numberField(
                    _pageNumberStartController,
                    'Start number',
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: _numberField(
                    _pageNumberFontSizeController,
                    'Font size',
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            Row(
              children: [
                Expanded(
                  child: DropdownButtonFormField<PdfPageNumberPosition>(
                    initialValue: _pageNumberPosition,
                    isExpanded: true,
                    decoration: const InputDecoration(
                      labelText: 'Position',
                      border: OutlineInputBorder(),
                    ),
                    items: [
                      for (final position in PdfPageNumberPosition.values)
                        DropdownMenuItem(
                          value: position,
                          child: Text(position.label),
                        ),
                    ],
                    onChanged: (value) => setState(
                      () => _pageNumberPosition =
                          value ?? PdfPageNumberPosition.bottomCenter,
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: _numberField(_pageNumberMarginController, 'Margin'),
                ),
              ],
            ),
            CheckboxListTile(
              value: _pageNumberSkipFirst,
              onChanged: (value) =>
                  setState(() => _pageNumberSkipFirst = value ?? false),
              title: const Text('Skip first page'),
              contentPadding: EdgeInsets.zero,
            ),
          ],
        );
      case PdfToolId.annotate:
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            DropdownButtonFormField<PdfAnnotationType>(
              initialValue: _annotationType,
              decoration: const InputDecoration(
                labelText: 'Annotation type',
                border: OutlineInputBorder(),
              ),
              items: [
                for (final type in PdfAnnotationType.values)
                  DropdownMenuItem(
                    value: type,
                    child: Text(_annotationLabel(type)),
                  ),
              ],
              onChanged: (value) => setState(
                () => _annotationType = value ?? PdfAnnotationType.highlight,
              ),
            ),
            const SizedBox(height: 12),
            DropdownButtonFormField<String>(
              initialValue: _annotationColorHex,
              decoration: const InputDecoration(
                labelText: 'Color',
                border: OutlineInputBorder(),
              ),
              items: const [
                DropdownMenuItem(
                  value: 'FFEB3B',
                  child: Text('Yellow (highlight)'),
                ),
                DropdownMenuItem(value: '4CAF50', child: Text('Green')),
                DropdownMenuItem(value: '2196F3', child: Text('Blue')),
                DropdownMenuItem(value: 'F44336', child: Text('Red')),
                DropdownMenuItem(value: '9C27B0', child: Text('Purple')),
                DropdownMenuItem(value: '000000', child: Text('Black')),
              ],
              onChanged: (value) =>
                  setState(() => _annotationColorHex = value ?? 'FFEB3B'),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _toolTextController,
              decoration: const InputDecoration(
                labelText: 'Annotation text / note',
                helperText: 'For freehand, draw in the panel on the right.',
                border: OutlineInputBorder(),
              ),
            ),
          ],
        );
      case PdfToolId.eSign:
        return const Text(
          'Draw a visual signature and place it with the preview box.',
        );
      case PdfToolId.protect:
        return Column(
          children: [
            TextField(
              controller: _passwordController,
              obscureText: true,
              decoration: const InputDecoration(
                labelText: 'Open password',
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _ownerPasswordController,
              obscureText: true,
              decoration: const InputDecoration(
                labelText: 'Owner password (optional)',
                border: OutlineInputBorder(),
              ),
            ),
            CheckboxListTile(
              value: _allowPrinting,
              onChanged: (value) =>
                  setState(() => _allowPrinting = value ?? true),
              title: const Text('Allow printing'),
              contentPadding: EdgeInsets.zero,
            ),
            CheckboxListTile(
              value: _allowCopying,
              onChanged: (value) =>
                  setState(() => _allowCopying = value ?? false),
              title: const Text('Allow copying text'),
              contentPadding: EdgeInsets.zero,
            ),
            CheckboxListTile(
              value: _allowEditing,
              onChanged: (value) =>
                  setState(() => _allowEditing = value ?? false),
              title: const Text('Allow editing content'),
              contentPadding: EdgeInsets.zero,
            ),
            CheckboxListTile(
              value: _allowAnnotations,
              onChanged: (value) =>
                  setState(() => _allowAnnotations = value ?? false),
              title: const Text('Allow annotations'),
              contentPadding: EdgeInsets.zero,
            ),
            CheckboxListTile(
              value: _allowForms,
              onChanged: (value) => setState(() => _allowForms = value ?? true),
              title: const Text('Allow filling forms'),
              contentPadding: EdgeInsets.zero,
            ),
            CheckboxListTile(
              value: _allowAssembling,
              onChanged: (value) =>
                  setState(() => _allowAssembling = value ?? false),
              title: const Text('Allow page assembling'),
              contentPadding: EdgeInsets.zero,
            ),
            CheckboxListTile(
              value: _allowAccessibility,
              onChanged: (value) =>
                  setState(() => _allowAccessibility = value ?? false),
              title: const Text('Allow accessibility extraction'),
              contentPadding: EdgeInsets.zero,
            ),
            CheckboxListTile(
              value: _allowFullQualityPrinting,
              onChanged: (value) =>
                  setState(() => _allowFullQualityPrinting = value ?? true),
              title: const Text('Allow high-quality printing'),
              contentPadding: EdgeInsets.zero,
            ),
          ],
        );
      case PdfToolId.unlock:
        return TextField(
          controller: _passwordController,
          obscureText: true,
          decoration: const InputDecoration(
            labelText: 'Current password',
            border: OutlineInputBorder(),
          ),
        );
      case PdfToolId.removeWatermark:
        return TextField(
          controller: _layerController,
          decoration: const InputDecoration(
            labelText: 'Layer name',
            border: OutlineInputBorder(),
          ),
        );
      case PdfToolId.extractText:
      case PdfToolId.extractImages:
        return const Text(
          'Output stays local. Multi-page images are returned as a ZIP.',
        );
      case PdfToolId.pdfToImages:
        return DropdownButtonFormField<PdfOutputFormat>(
          initialValue: _imageFormat,
          decoration: const InputDecoration(
            labelText: 'Image format',
            border: OutlineInputBorder(),
          ),
          items: const [
            DropdownMenuItem(value: PdfOutputFormat.png, child: Text('PNG')),
            DropdownMenuItem(value: PdfOutputFormat.jpg, child: Text('JPG')),
          ],
          onChanged: (value) =>
              setState(() => _imageFormat = value ?? PdfOutputFormat.png),
        );
      case PdfToolId.imagesToPdf:
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            DropdownButtonFormField<PdfScanPageSize>(
              initialValue: _imageToPdfPageSize,
              decoration: const InputDecoration(
                labelText: 'Page size',
                border: OutlineInputBorder(),
              ),
              items: const [
                DropdownMenuItem(
                  value: PdfScanPageSize.fitImage,
                  child: Text('Fit to image'),
                ),
                DropdownMenuItem(
                  value: PdfScanPageSize.a4,
                  child: Text('A4 page'),
                ),
                DropdownMenuItem(
                  value: PdfScanPageSize.letter,
                  child: Text('US Letter page'),
                ),
              ],
              onChanged: (value) => setState(
                () => _imageToPdfPageSize = value ?? PdfScanPageSize.fitImage,
              ),
            ),
            const SizedBox(height: 12),
            _FileList(
              files: _images,
              onReorder: _reorderPickedImage,
              onRemove: _removePickedImage,
            ),
          ],
        );
      case PdfToolId.pdfToTextFile:
        return const Text('Extracted selectable text is saved as a TXT file.');
      case PdfToolId.pdfToDocx:
        return const Text(
          'Extracts PDF text lines into an editable Word (.docx) document with page breaks and heading sizes.',
        );
      case PdfToolId.grayscale:
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            DropdownButtonFormField<PdfGrayscaleMode>(
              initialValue: _grayscaleMode,
              decoration: const InputDecoration(
                labelText: 'Conversion mode',
                border: OutlineInputBorder(),
              ),
              items: [
                for (final mode in PdfGrayscaleMode.values)
                  DropdownMenuItem(value: mode, child: Text(mode.label)),
              ],
              onChanged: (value) => setState(
                () => _grayscaleMode = value ?? PdfGrayscaleMode.grayscale,
              ),
            ),
            if (_grayscaleMode == PdfGrayscaleMode.blackAndWhite) ...[
              const SizedBox(height: 12),
              _numberField(
                _bwThresholdController,
                'Black/white threshold (0-255)',
              ),
            ],
            const SizedBox(height: 8),
            Text(
              'Pages are rasterized and converted pixel-by-pixel for consistent output.',
              style: Theme.of(context).textTheme.bodySmall,
            ),
          ],
        );
      case PdfToolId.trimMargins:
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _numberField(_trimThresholdController, 'Content threshold (%)'),
            const SizedBox(height: 8),
            Text(
              'Pixels darker than this percentage count as content. Default 96 also removes off-white scans; lower it for tinted paper.',
              style: Theme.of(context).textTheme.bodySmall,
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _trimPaddingController,
              keyboardType: const TextInputType.numberWithOptions(
                decimal: true,
              ),
              decoration: const InputDecoration(
                labelText: 'Padding (pt)',
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 8),
            Text(
              'Pages are rasterized so each page is cropped tightly around its content.',
              style: Theme.of(context).textTheme.bodySmall,
            ),
          ],
        );
      case PdfToolId.autoLink:
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            CheckboxListTile(
              value: _autoLinkUrls,
              onChanged: (value) =>
                  setState(() => _autoLinkUrls = value ?? true),
              title: const Text('Include website URLs'),
              subtitle: const Text('http://, https://, and www. links'),
              contentPadding: EdgeInsets.zero,
            ),
            CheckboxListTile(
              value: _autoLinkEmails,
              onChanged: (value) =>
                  setState(() => _autoLinkEmails = value ?? true),
              title: const Text('Include email addresses'),
              subtitle: const Text('Creates mailto: links'),
              contentPadding: EdgeInsets.zero,
            ),
            const SizedBox(height: 8),
            Text(
              'Scans every page for link text and adds clickable annotations over matching words.',
              style: Theme.of(context).textTheme.bodySmall,
            ),
          ],
        );
      case PdfToolId.ocr:
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Text(
              'Select a PDF scan or one image. OCR uses on-device ML Kit.',
            ),
            CheckboxListTile(
              value: _searchableOcr,
              onChanged: (value) =>
                  setState(() => _searchableOcr = value ?? false),
              title: const Text('Create searchable PDF'),
              subtitle: const Text(
                'Keeps the page image and adds an invisible selectable text layer.',
              ),
              contentPadding: EdgeInsets.zero,
            ),
            const SizedBox(height: 8),
            DropdownButtonFormField<PdfOcrScript>(
              initialValue: _ocrScript,
              decoration: const InputDecoration(
                labelText: 'OCR script / language',
                border: OutlineInputBorder(),
              ),
              items: [
                for (final script in PdfOcrScript.values)
                  DropdownMenuItem(value: script, child: Text(script.label)),
              ],
              onChanged: (value) =>
                  setState(() => _ocrScript = value ?? PdfOcrScript.latin),
            ),
          ],
        );
      case PdfToolId.compare:
        return const Text(
          'Visual differences are highlighted in red and bundled as PNG files in a ZIP.',
        );
      case PdfToolId.fillForm:
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            OutlinedButton.icon(
              onPressed: _primaryPdf == null || _busy ? null : _loadFormFields,
              icon: const Icon(Icons.list_alt),
              label: const Text('List form fields'),
            ),
            if (_formFields.isNotEmpty) ...[
              const SizedBox(height: 12),
              for (final field in _formFields) _buildFormFieldEditor(field),
            ],
            const SizedBox(height: 12),
            TextField(
              controller: _formValuesController,
              minLines: 3,
              maxLines: 6,
              decoration: const InputDecoration(
                labelText: 'Additional field values',
                helperText: 'Optional fallback: one per line fieldName=value',
                border: OutlineInputBorder(),
              ),
            ),
            CheckboxListTile(
              value: _flattenAfterFill,
              onChanged: (value) =>
                  setState(() => _flattenAfterFill = value ?? true),
              title: const Text('Flatten after fill'),
              contentPadding: EdgeInsets.zero,
            ),
          ],
        );
      case PdfToolId.metadata:
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            OutlinedButton.icon(
              onPressed: _primaryPdf == null || _busy ? null : _readMetadata,
              icon: const Icon(Icons.manage_search),
              label: const Text('Read metadata'),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _metadataTitleController,
              decoration: const InputDecoration(
                labelText: 'Title',
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _metadataAuthorController,
              decoration: const InputDecoration(
                labelText: 'Author',
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _metadataSubjectController,
              decoration: const InputDecoration(
                labelText: 'Subject',
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _metadataKeywordsController,
              decoration: const InputDecoration(
                labelText: 'Keywords',
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _metadataCreatorController,
              decoration: const InputDecoration(
                labelText: 'Creator',
                border: OutlineInputBorder(),
              ),
            ),
          ],
        );
      case PdfToolId.headerFooter:
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              'Placeholders: {page}, {pages}, {date}, {title}.',
              style: Theme.of(context).textTheme.bodySmall,
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _headerLeftController,
              decoration: const InputDecoration(
                labelText: 'Header left',
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: _headerCenterController,
              decoration: const InputDecoration(
                labelText: 'Header center',
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: _headerRightController,
              decoration: const InputDecoration(
                labelText: 'Header right',
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: _footerLeftController,
              decoration: const InputDecoration(
                labelText: 'Footer left',
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: _footerCenterController,
              decoration: const InputDecoration(
                labelText: 'Footer center',
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: _footerRightController,
              decoration: const InputDecoration(
                labelText: 'Footer right',
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 10),
            Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _headerFooterMarginController,
                    keyboardType: TextInputType.number,
                    decoration: const InputDecoration(
                      labelText: 'Margin (pt)',
                      border: OutlineInputBorder(),
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: TextField(
                    controller: _headerFooterFontSizeController,
                    keyboardType: TextInputType.number,
                    decoration: const InputDecoration(
                      labelText: 'Font size',
                      border: OutlineInputBorder(),
                    ),
                  ),
                ),
              ],
            ),
            CheckboxListTile(
              value: _skipFirstPage,
              onChanged: (value) =>
                  setState(() => _skipFirstPage = value ?? false),
              title: const Text('Skip first page'),
              contentPadding: EdgeInsets.zero,
            ),
          ],
        );
      case PdfToolId.stamp:
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            DropdownButtonFormField<PdfStampPreset>(
              initialValue: _stampPreset,
              decoration: const InputDecoration(
                labelText: 'Stamp preset',
                border: OutlineInputBorder(),
              ),
              items: [
                for (final preset in PdfStampPreset.values)
                  DropdownMenuItem(
                    value: preset,
                    child: Text(_stampPresetLabel(preset)),
                  ),
              ],
              onChanged: (value) => setState(
                () => _stampPreset = value ?? PdfStampPreset.approved,
              ),
            ),
            const SizedBox(height: 12),
            if (_stampPreset == PdfStampPreset.custom)
              TextField(
                controller: _toolTextController,
                decoration: const InputDecoration(
                  labelText: 'Custom stamp text',
                  border: OutlineInputBorder(),
                ),
              )
            else
              Text(
                'Stamp text: ${_stampPresetLabel(_stampPreset).toUpperCase()}',
              ),
            const SizedBox(height: 12),
            DropdownButtonFormField<String>(
              initialValue: _stampColorHex,
              decoration: const InputDecoration(
                labelText: 'Stamp color',
                border: OutlineInputBorder(),
              ),
              items: const [
                DropdownMenuItem(value: 'D32F2F', child: Text('Red')),
                DropdownMenuItem(value: '1976D2', child: Text('Blue')),
                DropdownMenuItem(value: '388E3C', child: Text('Green')),
                DropdownMenuItem(value: 'EF6C00', child: Text('Orange')),
                DropdownMenuItem(value: '455A64', child: Text('Slate')),
              ],
              onChanged: (value) =>
                  setState(() => _stampColorHex = value ?? 'D32F2F'),
            ),
            const SizedBox(height: 8),
            Text('Opacity: ${(_stampOpacity * 100).round()}%'),
            Slider(
              value: _stampOpacity.clamp(0.1, 1.0),
              min: 0.1,
              max: 1.0,
              divisions: 18,
              onChanged: (value) => setState(() => _stampOpacity = value),
            ),
            Text('Rotation: ${_stampRotation.round()}°'),
            Slider(
              value: _stampRotation.clamp(-45.0, 45.0),
              min: -45,
              max: 45,
              divisions: 18,
              onChanged: (value) => setState(() => _stampRotation = value),
            ),
          ],
        );
      case PdfToolId.searchRedact:
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            TextField(
              controller: _searchQueryController,
              onChanged: (_) => setState(() {}),
              decoration: const InputDecoration(
                labelText: 'Search text or pattern',
                border: OutlineInputBorder(),
              ),
            ),
            CheckboxListTile(
              value: _searchUseRegex,
              onChanged: (value) =>
                  setState(() => _searchUseRegex = value ?? false),
              title: const Text('Use regular expression'),
              contentPadding: EdgeInsets.zero,
            ),
            CheckboxListTile(
              value: _searchCaseSensitive,
              onChanged: (value) =>
                  setState(() => _searchCaseSensitive = value ?? false),
              title: const Text('Case sensitive'),
              contentPadding: EdgeInsets.zero,
            ),
            CheckboxListTile(
              value: _searchWholeWord,
              onChanged: (value) =>
                  setState(() => _searchWholeWord = value ?? false),
              title: const Text('Whole words only'),
              contentPadding: EdgeInsets.zero,
            ),
            const SizedBox(height: 8),
            DropdownButtonFormField<PdfFidelityMode>(
              initialValue: _searchMode,
              decoration: const InputDecoration(
                labelText: 'Redaction mode',
                border: OutlineInputBorder(),
              ),
              items: const [
                DropdownMenuItem(
                  value: PdfFidelityMode.rasterized,
                  child: Text('Rasterized / permanent'),
                ),
                DropdownMenuItem(
                  value: PdfFidelityMode.preserveStructure,
                  child: Text('Overlay only (keep text)'),
                ),
              ],
              onChanged: (value) => setState(
                () => _searchMode = value ?? PdfFidelityMode.rasterized,
              ),
            ),
          ],
        );
      case PdfToolId.batch:
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            DropdownButtonFormField<PdfBatchOperation>(
              initialValue: _batchOperation,
              decoration: const InputDecoration(
                labelText: 'Batch operation',
                border: OutlineInputBorder(),
              ),
              items: [
                for (final operation in PdfBatchOperation.values)
                  DropdownMenuItem(
                    value: operation,
                    child: Text(_batchOperationLabel(operation)),
                  ),
              ],
              onChanged: (value) => setState(
                () => _batchOperation = value ?? PdfBatchOperation.compress,
              ),
            ),
            const SizedBox(height: 12),
            if (_batchOperation == PdfBatchOperation.compress)
              DropdownButtonFormField<PdfFidelityMode>(
                initialValue: _mode,
                decoration: const InputDecoration(
                  labelText: 'Compression mode',
                  border: OutlineInputBorder(),
                ),
                items: const [
                  DropdownMenuItem(
                    value: PdfFidelityMode.preserveStructure,
                    child: Text('Preserve structure'),
                  ),
                  DropdownMenuItem(
                    value: PdfFidelityMode.rasterized,
                    child: Text('Rasterized'),
                  ),
                ],
                onChanged: (value) => setState(
                  () => _mode = value ?? PdfFidelityMode.preserveStructure,
                ),
              ),
            if (_batchOperation == PdfBatchOperation.rotate)
              DropdownButtonFormField<int>(
                initialValue: _batchDegrees,
                decoration: const InputDecoration(
                  labelText: 'Rotation',
                  border: OutlineInputBorder(),
                ),
                items: const [
                  DropdownMenuItem(value: 90, child: Text('90 degrees')),
                  DropdownMenuItem(value: 180, child: Text('180 degrees')),
                  DropdownMenuItem(value: 270, child: Text('270 degrees')),
                ],
                onChanged: (value) =>
                    setState(() => _batchDegrees = value ?? 90),
              ),
            if (_batchOperation == PdfBatchOperation.watermark)
              TextField(
                controller: _batchWatermarkController,
                decoration: const InputDecoration(
                  labelText: 'Watermark text',
                  border: OutlineInputBorder(),
                ),
              ),
            if (_batchOperation == PdfBatchOperation.protect) ...[
              TextField(
                controller: _passwordController,
                obscureText: true,
                decoration: const InputDecoration(
                  labelText: 'Open password',
                  border: OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: _ownerPasswordController,
                obscureText: true,
                decoration: const InputDecoration(
                  labelText: 'Owner password',
                  border: OutlineInputBorder(),
                ),
              ),
            ],
            if (_batchOperation == PdfBatchOperation.unlock)
              TextField(
                controller: _passwordController,
                obscureText: true,
                decoration: const InputDecoration(
                  labelText: 'Current password',
                  border: OutlineInputBorder(),
                ),
              ),
            if (_batchOperation == PdfBatchOperation.grayscale)
              DropdownButtonFormField<PdfGrayscaleMode>(
                initialValue: _grayscaleMode,
                decoration: const InputDecoration(
                  labelText: 'Conversion mode',
                  border: OutlineInputBorder(),
                ),
                items: [
                  for (final mode in PdfGrayscaleMode.values)
                    DropdownMenuItem(value: mode, child: Text(mode.label)),
                ],
                onChanged: (value) => setState(
                  () => _grayscaleMode = value ?? PdfGrayscaleMode.grayscale,
                ),
              ),
            if (_batchOperation == PdfBatchOperation.trimMargins) ...[
              _numberField(_trimThresholdController, 'Content threshold (%)'),
              const SizedBox(height: 10),
              TextField(
                controller: _trimPaddingController,
                keyboardType: const TextInputType.numberWithOptions(
                  decimal: true,
                ),
                decoration: const InputDecoration(
                  labelText: 'Padding (pt)',
                  border: OutlineInputBorder(),
                ),
              ),
            ],
            if (_batchOperation == PdfBatchOperation.removeBlankPages) ...[
              _numberField(
                _blankThresholdController,
                'Background threshold (%)',
              ),
              const SizedBox(height: 10),
              TextField(
                controller: _blankToleranceController,
                keyboardType: const TextInputType.numberWithOptions(
                  decimal: true,
                ),
                decoration: const InputDecoration(
                  labelText: 'Blank page ink tolerance (%)',
                  border: OutlineInputBorder(),
                ),
              ),
            ],
            if (_batchOperation == PdfBatchOperation.pdfToDocx)
              const Text(
                'Each PDF becomes an editable Word (.docx) file in the ZIP.',
              ),
            const SizedBox(height: 12),
            Text(
              'Output is a ZIP containing each processed file or text file.',
              style: Theme.of(context).textTheme.bodySmall,
            ),
            const SizedBox(height: 8),
            _FileList(
              files: _pdfs,
              onReorder: _reorderPickedPdf,
              onRemove: _removePickedPdf,
            ),
          ],
        );
      case PdfToolId.bookmarks:
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                OutlinedButton.icon(
                  onPressed: _primaryPdf == null || _busy
                      ? null
                      : _loadBookmarks,
                  icon: const Icon(Icons.bookmarks_outlined),
                  label: const Text('Load bookmarks'),
                ),
                FilledButton.tonalIcon(
                  onPressed: _busy ? null : _addBookmarkFromFields,
                  icon: const Icon(Icons.add),
                  label: const Text('Add bookmark'),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _bookmarkTitleController,
                    decoration: const InputDecoration(
                      labelText: 'Bookmark title',
                      border: OutlineInputBorder(),
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                SizedBox(
                  width: 110,
                  child: _numberField(_bookmarkPageController, 'Page'),
                ),
              ],
            ),
            const SizedBox(height: 10),
            DropdownButtonFormField<int>(
              initialValue: _newBookmarkLevel,
              decoration: const InputDecoration(
                labelText: 'New bookmark level',
                helperText: 'Level 1+ becomes a child of the previous level.',
                border: OutlineInputBorder(),
              ),
              items: [
                for (var level = 0; level < 5; level++)
                  DropdownMenuItem(
                    value: level,
                    child: Text(
                      level == 0 ? 'Level 0 (top level)' : 'Level $level',
                    ),
                  ),
              ],
              onChanged: (value) =>
                  setState(() => _newBookmarkLevel = value ?? 0),
            ),
            const SizedBox(height: 8),
            if (_bookmarks.isEmpty)
              const Text('No bookmarks loaded or added yet.')
            else
              for (var index = 0; index < _bookmarks.length; index++)
                Padding(
                  padding: EdgeInsets.only(
                    left: _bookmarks[index].level.clamp(0, 5) * 14.0,
                  ),
                  child: ListTile(
                    contentPadding: EdgeInsets.zero,
                    dense: true,
                    title: Text(_bookmarks[index].title),
                    subtitle: Text(
                      'Page ${_bookmarks[index].pageIndex + 1} · Level ${_bookmarks[index].level}',
                    ),
                    trailing: Wrap(
                      spacing: 0,
                      children: [
                        IconButton(
                          tooltip: 'Move up',
                          onPressed: index == 0 || _busy
                              ? null
                              : () => setState(() {
                                  final item = _bookmarks.removeAt(index);
                                  _bookmarks.insert(index - 1, item);
                                }),
                          icon: const Icon(Icons.keyboard_arrow_up),
                        ),
                        IconButton(
                          tooltip: 'Move down',
                          onPressed: index == _bookmarks.length - 1 || _busy
                              ? null
                              : () => setState(() {
                                  final item = _bookmarks.removeAt(index);
                                  _bookmarks.insert(index + 1, item);
                                }),
                          icon: const Icon(Icons.keyboard_arrow_down),
                        ),
                        IconButton(
                          tooltip: 'Edit',
                          onPressed: _busy
                              ? null
                              : () => _editBookmarkDialog(index),
                          icon: const Icon(Icons.edit_outlined),
                        ),
                        IconButton(
                          tooltip: 'Delete',
                          onPressed: _busy
                              ? null
                              : () =>
                                    setState(() => _bookmarks.removeAt(index)),
                          icon: const Icon(Icons.delete_outline),
                        ),
                      ],
                    ),
                  ),
                ),
            const SizedBox(height: 8),
            const Text(
              'Levels create nested parent/child bookmarks in listed order.',
            ),
          ],
        );
      case PdfToolId.pageTools:
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            DropdownButtonFormField<PdfPageOperation>(
              initialValue: _pageOperation,
              decoration: const InputDecoration(
                labelText: 'Page operation',
                border: OutlineInputBorder(),
              ),
              items: [
                for (final operation in PdfPageOperation.values)
                  DropdownMenuItem(
                    value: operation,
                    child: Text(_pageOperationLabel(operation)),
                  ),
              ],
              onChanged: (value) => setState(
                () => _pageOperation = value ?? PdfPageOperation.insertBlank,
              ),
            ),
            const SizedBox(height: 12),
            if (_pageOperation == PdfPageOperation.insertBlank) ...[
              Row(
                children: [
                  Expanded(
                    child: _numberField(
                      _targetPageController,
                      'Insert before page',
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: _numberField(_blankCountController, 'Blank pages'),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              const Text('Enter a page past the end to append blank pages.'),
            ] else
              commonPageInput,
          ],
        );
      case PdfToolId.nUp:
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            DropdownButtonFormField<PdfNUpLayout>(
              initialValue: _nUpLayout,
              decoration: const InputDecoration(
                labelText: 'Pages per sheet',
                border: OutlineInputBorder(),
              ),
              items: [
                for (final layout in PdfNUpLayout.values)
                  DropdownMenuItem(value: layout, child: Text(layout.label)),
              ],
              onChanged: (value) =>
                  setState(() => _nUpLayout = value ?? PdfNUpLayout.fourUp),
            ),
            const SizedBox(height: 12),
            DropdownButtonFormField<PdfScanPageSize>(
              initialValue: _nUpPageSize,
              decoration: const InputDecoration(
                labelText: 'Output sheet size',
                border: OutlineInputBorder(),
              ),
              items: const [
                DropdownMenuItem(value: PdfScanPageSize.a4, child: Text('A4')),
                DropdownMenuItem(
                  value: PdfScanPageSize.letter,
                  child: Text('US Letter'),
                ),
              ],
              onChanged: (value) => setState(
                () => _nUpPageSize = value == PdfScanPageSize.letter
                    ? PdfScanPageSize.letter
                    : PdfScanPageSize.a4,
              ),
            ),
            const SizedBox(height: 12),
            Text(
              'Pages are scaled to fit evenly with margins and gaps.',
              style: Theme.of(context).textTheme.bodySmall,
            ),
          ],
        );
      case PdfToolId.resizePages:
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            DropdownButtonFormField<PdfPageResizeMode>(
              initialValue: _resizeMode,
              decoration: const InputDecoration(
                labelText: 'Resize mode',
                border: OutlineInputBorder(),
              ),
              items: [
                for (final mode in PdfPageResizeMode.values)
                  DropdownMenuItem(value: mode, child: Text(mode.label)),
              ],
              onChanged: (value) => setState(
                () => _resizeMode = value ?? PdfPageResizeMode.fitA4,
              ),
            ),
            if (_resizeMode == PdfPageResizeMode.scalePercent) ...[
              const SizedBox(height: 12),
              TextField(
                controller: _resizePercentController,
                keyboardType: const TextInputType.numberWithOptions(
                  decimal: true,
                ),
                decoration: const InputDecoration(
                  labelText: 'Scale percentage',
                  helperText: '10% to 400%',
                  border: OutlineInputBorder(),
                ),
              ),
            ] else
              Padding(
                padding: const EdgeInsets.only(top: 12),
                child: Text(
                  'Page content is scaled proportionally and centered on the new page size.',
                  style: Theme.of(context).textTheme.bodySmall,
                ),
              ),
          ],
        );
      case PdfToolId.splitFiles:
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            DropdownButtonFormField<PdfSplitMode>(
              initialValue: _splitFilesMode,
              decoration: const InputDecoration(
                labelText: 'Split method',
                border: OutlineInputBorder(),
              ),
              items: [
                for (final mode in PdfSplitMode.values)
                  DropdownMenuItem(value: mode, child: Text(mode.label)),
              ],
              onChanged: (value) => setState(
                () => _splitFilesMode = value ?? PdfSplitMode.everyNPages,
              ),
            ),
            const SizedBox(height: 12),
            if (_splitFilesMode == PdfSplitMode.ranges)
              TextField(
                controller: _splitRangesController,
                decoration: const InputDecoration(
                  labelText: 'Page ranges',
                  helperText: 'Example: 1-2,4,6-8',
                  border: OutlineInputBorder(),
                ),
              )
            else
              _numberField(_splitChunkController, 'Pages per file'),
            const SizedBox(height: 8),
            Text(
              'Each resulting PDF is bundled into a single ZIP.',
              style: Theme.of(context).textTheme.bodySmall,
            ),
          ],
        );
      case PdfToolId.splitByBookmarks:
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            DropdownButtonFormField<int>(
              initialValue: _splitBookmarkLevel,
              decoration: const InputDecoration(
                labelText: 'Bookmark level',
                border: OutlineInputBorder(),
              ),
              items: [
                for (var level = 0; level < 4; level++)
                  DropdownMenuItem(
                    value: level,
                    child: Text(
                      level == 0 ? 'Level 1 (top level)' : 'Level ${level + 1}',
                    ),
                  ),
              ],
              onChanged: (value) =>
                  setState(() => _splitBookmarkLevel = value ?? 0),
            ),
            const SizedBox(height: 8),
            Text(
              'Each bookmark starts a new PDF ending before the next one. Pages before the first bookmark become front matter. Output is zipped.',
              style: Theme.of(context).textTheme.bodySmall,
            ),
          ],
        );
      case PdfToolId.formEditor:
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            DropdownButtonFormField<PdfFormEditorAction>(
              initialValue: _formAction,
              decoration: const InputDecoration(
                labelText: 'Action',
                border: OutlineInputBorder(),
              ),
              items: [
                for (final action in PdfFormEditorAction.values)
                  DropdownMenuItem(
                    value: action,
                    child: Text(_formActionLabel(action)),
                  ),
              ],
              onChanged: (value) => setState(
                () => _formAction = value ?? PdfFormEditorAction.add,
              ),
            ),
            const SizedBox(height: 12),
            if (_formAction == PdfFormEditorAction.add) ...[
              TextField(
                controller: _formFieldNameController,
                decoration: const InputDecoration(
                  labelText: 'Field name',
                  border: OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 10),
              DropdownButtonFormField<PdfFormFieldType>(
                initialValue: _formFieldType,
                decoration: const InputDecoration(
                  labelText: 'Field type',
                  border: OutlineInputBorder(),
                ),
                items: [
                  for (final type in PdfFormFieldType.values)
                    DropdownMenuItem(value: type, child: Text(type.name)),
                ],
                onChanged: (value) => setState(
                  () => _formFieldType = value ?? PdfFormFieldType.text,
                ),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: _formFieldValueController,
                decoration: InputDecoration(
                  labelText: _formFieldType == PdfFormFieldType.checkbox
                      ? 'Checked (true/false)'
                      : 'Default value',
                  border: const OutlineInputBorder(),
                ),
              ),
              if (_formFieldType == PdfFormFieldType.combo) ...[
                const SizedBox(height: 10),
                TextField(
                  controller: _formFieldOptionsController,
                  decoration: const InputDecoration(
                    labelText: 'Options',
                    helperText: 'Comma separated, e.g. Yes, No, Maybe',
                    border: OutlineInputBorder(),
                  ),
                ),
              ],
              const SizedBox(height: 8),
              const Text(
                'Position the field using the placement box on the right.',
              ),
            ] else if (_formAction == PdfFormEditorAction.rename) ...[
              TextField(
                controller: _formOldNameController,
                decoration: const InputDecoration(
                  labelText: 'Existing field name',
                  border: OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: _formNewNameController,
                decoration: const InputDecoration(
                  labelText: 'New field name',
                  border: OutlineInputBorder(),
                ),
              ),
            ] else if (_formAction == PdfFormEditorAction.editProperties) ...[
              TextField(
                controller: _formFieldNameController,
                decoration: const InputDecoration(
                  labelText: 'Field name',
                  border: OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: _formFieldTooltipController,
                decoration: const InputDecoration(
                  labelText: 'Tooltip',
                  border: OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: _formFieldMaxLengthController,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(
                  labelText: 'Max length (text fields, 0 = unlimited)',
                  border: OutlineInputBorder(),
                ),
              ),
              CheckboxListTile(
                value: _formFieldReadOnly,
                onChanged: (value) =>
                    setState(() => _formFieldReadOnly = value ?? false),
                title: const Text('Read-only field'),
                contentPadding: EdgeInsets.zero,
              ),
              CheckboxListTile(
                value: _formFieldUpdateBounds,
                onChanged: (value) =>
                    setState(() => _formFieldUpdateBounds = value ?? true),
                title: const Text('Move/resize using placement box'),
                contentPadding: EdgeInsets.zero,
              ),
            ] else
              TextField(
                controller: _formFieldNameController,
                decoration: const InputDecoration(
                  labelText: 'Field name to delete',
                  border: OutlineInputBorder(),
                ),
              ),
            const SizedBox(height: 8),
            OutlinedButton.icon(
              onPressed: _primaryPdf == null || _busy ? null : _loadFormFields,
              icon: const Icon(Icons.list_alt),
              label: const Text('List current form fields'),
            ),
            if (_formFields.isNotEmpty) ...[
              const SizedBox(height: 8),
              for (final field in _formFields)
                Text('${field.name} (${field.type}) = ${field.value}'),
            ],
          ],
        );
      case PdfToolId.attachments:
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            DropdownButtonFormField<PdfAttachmentAction>(
              initialValue: _attachmentAction,
              decoration: const InputDecoration(
                labelText: 'Attachment action',
                border: OutlineInputBorder(),
              ),
              items: const [
                DropdownMenuItem(
                  value: PdfAttachmentAction.add,
                  child: Text('Add files to PDF'),
                ),
                DropdownMenuItem(
                  value: PdfAttachmentAction.list,
                  child: Text('List attachments'),
                ),
                DropdownMenuItem(
                  value: PdfAttachmentAction.extract,
                  child: Text('Extract all to ZIP'),
                ),
              ],
              onChanged: (value) => setState(
                () => _attachmentAction = value ?? PdfAttachmentAction.add,
              ),
            ),
            const SizedBox(height: 12),
            if (_attachmentAction == PdfAttachmentAction.add) ...[
              OutlinedButton.icon(
                onPressed: _busy ? null : _pickAttachments,
                icon: const Icon(Icons.attach_file),
                label: Text(
                  _attachments.isEmpty
                      ? 'Select files to attach'
                      : '${_attachments.length} file(s) selected',
                ),
              ),
              const SizedBox(height: 8),
              _FileList(
                files: _attachments,
                onReorder: _reorderPickedAttachment,
                onRemove: _removePickedAttachment,
              ),
            ] else
              Text(
                _attachmentAction == PdfAttachmentAction.list
                    ? 'Lists embedded file attachments in the output panel.'
                    : 'Bundles all embedded attachments into a ZIP file.',
                style: Theme.of(context).textTheme.bodySmall,
              ),
          ],
        );
      case PdfToolId.annotationManager:
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            DropdownButtonFormField<PdfAnnotationManagerAction>(
              initialValue: _annotationAction,
              decoration: const InputDecoration(
                labelText: 'Action',
                border: OutlineInputBorder(),
              ),
              items: const [
                DropdownMenuItem(
                  value: PdfAnnotationManagerAction.list,
                  child: Text('List annotations'),
                ),
                DropdownMenuItem(
                  value: PdfAnnotationManagerAction.exportJson,
                  child: Text('Export JSON'),
                ),
                DropdownMenuItem(
                  value: PdfAnnotationManagerAction.exportCsv,
                  child: Text('Export CSV'),
                ),
                DropdownMenuItem(
                  value: PdfAnnotationManagerAction.deleteAll,
                  child: Text('Delete all annotations'),
                ),
                DropdownMenuItem(
                  value: PdfAnnotationManagerAction.deletePage,
                  child: Text('Delete annotations on page'),
                ),
              ],
              onChanged: (value) => setState(
                () => _annotationAction =
                    value ?? PdfAnnotationManagerAction.list,
              ),
            ),
            const SizedBox(height: 12),
            if (_annotationAction == PdfAnnotationManagerAction.deletePage)
              _numberField(_annotationPageController, 'Page number')
            else
              Text(switch (_annotationAction) {
                PdfAnnotationManagerAction.list =>
                  'Lists annotation type, page, author, and note text.',
                PdfAnnotationManagerAction.exportJson ||
                PdfAnnotationManagerAction.exportCsv =>
                  'Exports every annotation page, type, author, and text as a downloadable file.',
                PdfAnnotationManagerAction.deleteAll =>
                  'Removes comments and markup from every page.',
                PdfAnnotationManagerAction.deletePage => '',
              }, style: Theme.of(context).textTheme.bodySmall),
          ],
        );
      case PdfToolId.bates:
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _batesPrefixController,
                    decoration: const InputDecoration(
                      labelText: 'Prefix',
                      border: OutlineInputBorder(),
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: TextField(
                    controller: _batesSuffixController,
                    decoration: const InputDecoration(
                      labelText: 'Suffix',
                      border: OutlineInputBorder(),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            Row(
              children: [
                Expanded(
                  child: _numberField(_batesStartController, 'Start number'),
                ),
                const SizedBox(width: 12),
                Expanded(child: _numberField(_batesDigitsController, 'Digits')),
              ],
            ),
            const SizedBox(height: 10),
            TextField(
              controller: _batesFontSizeController,
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(
                labelText: 'Font size',
                border: OutlineInputBorder(),
              ),
            ),
            CheckboxListTile(
              value: _batesSkipFirstPage,
              onChanged: (value) =>
                  setState(() => _batesSkipFirstPage = value ?? false),
              title: const Text('Skip first page (cover)'),
              contentPadding: EdgeInsets.zero,
            ),
          ],
        );
      case PdfToolId.insertPdf:
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            TextField(
              controller: _insertPdfPagesController,
              decoration: const InputDecoration(
                labelText: 'Source pages to insert',
                helperText: 'Use 1,3-5. Leave blank to insert all pages.',
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 12),
            _numberField(_targetPageController, 'Insert before page'),
            const SizedBox(height: 8),
            Text(
              'Select the source PDF using the second file picker above.',
              style: Theme.of(context).textTheme.bodySmall,
            ),
          ],
        );
      case PdfToolId.addLink:
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            TextField(
              controller: _linkUrlController,
              keyboardType: TextInputType.url,
              decoration: const InputDecoration(
                labelText: 'Link URL',
                helperText: 'Example: example.com or https://example.com',
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _linkLabelController,
              decoration: const InputDecoration(
                labelText: 'Link label / note (optional)',
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 8),
            Text(
              'The clickable area uses the placement box.',
              style: Theme.of(context).textTheme.bodySmall,
            ),
          ],
        );
      case PdfToolId.pdfA:
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            DropdownButtonFormField<PdfAConformance>(
              initialValue: _pdfAConformance,
              decoration: const InputDecoration(
                labelText: 'PDF/A conformance level',
                border: OutlineInputBorder(),
              ),
              items: [
                for (final level in PdfAConformance.values)
                  DropdownMenuItem(value: level, child: Text(level.label)),
              ],
              onChanged: (value) => setState(
                () => _pdfAConformance = value ?? PdfAConformance.a2b,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              'Creates an archival PDF with an embedded sRGB output intent.',
              style: Theme.of(context).textTheme.bodySmall,
            ),
          ],
        );
      case PdfToolId.scan:
        return const Text(
          'Open the full-screen Office Lens-style scanner: capture or import pages, auto-crop, apply filters, crop, rotate, reorder, OCR, and export PDF or JPG ZIP.',
        );
      case PdfToolId.flatten:
        return const Text(
          'Flattening burns form fields and annotations into the page content.',
        );
      case PdfToolId.flattenForms:
        return const Text(
          'Flattens form field values into the page content while leaving annotations editable.',
        );
      case PdfToolId.flattenAnnotations:
        return const Text(
          'Burns comments, markup, and notes into page content while keeping form fields editable.',
        );
      case PdfToolId.removeBlankPages:
      case PdfToolId.splitAtBlank:
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _numberField(_blankThresholdController, 'Background threshold (%)'),
            const SizedBox(height: 12),
            TextField(
              controller: _blankToleranceController,
              keyboardType: const TextInputType.numberWithOptions(
                decimal: true,
              ),
              decoration: InputDecoration(
                labelText: 'Blank page ink tolerance (%)',
                helperText: tool == PdfToolId.removeBlankPages
                    ? 'Pages with less ink coverage than this are removed.'
                    : 'Blank pages with less ink coverage become split boundaries.',
                border: const OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 8),
            Text(
              tool == PdfToolId.removeBlankPages
                  ? 'Pages are rendered locally and checked for non-background pixels.'
                  : 'Blank pages are used as separators and omitted from the ZIP segments.',
              style: Theme.of(context).textTheme.bodySmall,
            ),
          ],
        );
      case PdfToolId.reversePages:
        return const Text(
          'Save the pages from last to first without changing page content.',
        );
      case PdfToolId.interleavePdf:
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Text(
              'Alternates pages from the primary PDF and the second PDF, starting with the primary PDF.',
            ),
            const SizedBox(height: 8),
            Text(
              'Remaining pages from a longer document are appended at the end. Select the second PDF using the file picker above.',
              style: Theme.of(context).textTheme.bodySmall,
            ),
          ],
        );
      case PdfToolId.splitOddEven:
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Text(
              'Odd-numbered pages go into one PDF and even-numbered pages into another, bundled in a ZIP for duplex scanning.',
            ),
            const SizedBox(height: 8),
            Text(
              'Page 1, 3, 5… are saved as *_odd.pdf and page 2, 4, 6… as *_even.pdf.',
              style: Theme.of(context).textTheme.bodySmall,
            ),
          ],
        );
      case PdfToolId.removeDuplicatePages:
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Text(
              'Pages are rendered locally and compared visually. Exact duplicate pages are removed, keeping the first occurrence of each.',
            ),
            const SizedBox(height: 8),
            Text(
              'Pages with different content or layout are kept unchanged.',
              style: Theme.of(context).textTheme.bodySmall,
            ),
          ],
        );
      case PdfToolId.removeTextPages:
      case PdfToolId.extractTextPages:
      case PdfToolId.splitByText:
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            TextField(
              controller: _textPagesQueryController,
              onChanged: (_) => setState(() {}),
              decoration: InputDecoration(
                labelText: 'Text or pattern',
                helperText: switch (tool) {
                  PdfToolId.removeTextPages =>
                    'Every page whose text matches will be removed from the PDF.',
                  PdfToolId.extractTextPages =>
                    'Only pages whose text matches will be kept in the new PDF.',
                  _ =>
                    'Each matching page starts a new PDF segment in the ZIP.',
                },
                border: const OutlineInputBorder(),
              ),
            ),
            CheckboxListTile(
              value: _textPagesUseRegex,
              onChanged: (value) =>
                  setState(() => _textPagesUseRegex = value ?? false),
              title: const Text('Use regular expression'),
              contentPadding: EdgeInsets.zero,
            ),
            CheckboxListTile(
              value: _textPagesCaseSensitive,
              onChanged: (value) =>
                  setState(() => _textPagesCaseSensitive = value ?? false),
              title: const Text('Case sensitive'),
              contentPadding: EdgeInsets.zero,
            ),
            CheckboxListTile(
              value: _textPagesWholeWord,
              onChanged: (value) =>
                  setState(() => _textPagesWholeWord = value ?? false),
              title: const Text('Whole words only'),
              contentPadding: EdgeInsets.zero,
            ),
          ],
        );
      case PdfToolId.tilePages:
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Expanded(
                  child: _numberField(_tileColumnsController, 'Grid columns'),
                ),
                const SizedBox(width: 12),
                Expanded(child: _numberField(_tileRowsController, 'Grid rows')),
              ],
            ),
            const SizedBox(height: 8),
            Text(
              'Each source page is split into a grid of vector-preserving tile pages sized for poster printing.',
              style: Theme.of(context).textTheme.bodySmall,
            ),
          ],
        );
      case PdfToolId.pdfToMarkdown:
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            CheckboxListTile(
              value: _markdownHeadings,
              onChanged: (value) =>
                  setState(() => _markdownHeadings = value ?? true),
              title: const Text('Detect headings'),
              subtitle: const Text(
                'Uses larger font sizes for Markdown heading levels',
              ),
              contentPadding: EdgeInsets.zero,
            ),
            CheckboxListTile(
              value: _markdownPageBreaks,
              onChanged: (value) =>
                  setState(() => _markdownPageBreaks = value ?? true),
              title: const Text('Insert page separators'),
              contentPadding: EdgeInsets.zero,
            ),
            const SizedBox(height: 8),
            Text(
              'Body lines become paragraphs and bullet or numbered lines become Markdown lists.',
              style: Theme.of(context).textTheme.bodySmall,
            ),
          ],
        );
      case PdfToolId.formData:
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            DropdownButtonFormField<PdfFormDataAction>(
              initialValue: _formDataAction,
              decoration: const InputDecoration(
                labelText: 'Form data action',
                border: OutlineInputBorder(),
              ),
              items: [
                for (final action in PdfFormDataAction.values)
                  DropdownMenuItem(value: action, child: Text(action.label)),
              ],
              onChanged: (value) => setState(
                () => _formDataAction = value ?? PdfFormDataAction.exportJson,
              ),
            ),
            const SizedBox(height: 12),
            if (_formDataAction == PdfFormDataAction.importJson) ...[
              FilledButton.tonalIcon(
                onPressed: _busy ? null : _pickFormDataFile,
                icon: const Icon(Icons.upload_file),
                label: Text(
                  _formDataFile == null
                      ? 'Select JSON file'
                      : _formDataFile!.name,
                ),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: _formDataJsonController,
                minLines: 4,
                maxLines: 8,
                decoration: const InputDecoration(
                  labelText: 'JSON values',
                  helperText:
                      'Paste field JSON or a name-to-value object, or select a JSON file above.',
                  border: OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 8),
              Text(
                'Imported values fill matching form fields without flattening by default.',
                style: Theme.of(context).textTheme.bodySmall,
              ),
            ] else
              Text(
                'Exports every form field name, type, value, and available options.',
                style: Theme.of(context).textTheme.bodySmall,
              ),
          ],
        );
      case PdfToolId.mergeBookmarks:
        return const Text(
          'Combines selected PDFs in order. Each source file becomes a top-level bookmark and its existing outline is nested beneath it.',
        );
      case PdfToolId.autoBookmarks:
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            TextField(
              controller: _headingMinFontController,
              keyboardType: const TextInputType.numberWithOptions(
                decimal: true,
              ),
              decoration: const InputDecoration(
                labelText: 'Minimum heading font size (pt)',
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 12),
            _numberField(_headingMaxLengthController, 'Max heading length'),
            const SizedBox(height: 12),
            _numberField(_headingMaxLevelsController, 'Max bookmark levels'),
            const SizedBox(height: 8),
            Text(
              'Larger font sizes become higher bookmark levels. Existing bookmarks are replaced when saved.',
              style: Theme.of(context).textTheme.bodySmall,
            ),
          ],
        );
      case PdfToolId.toc:
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            TextField(
              controller: _tocTitleController,
              decoration: const InputDecoration(
                labelText: 'Contents title',
                border: OutlineInputBorder(),
              ),
            ),
            CheckboxListTile(
              value: _tocIncludeNested,
              onChanged: (value) =>
                  setState(() => _tocIncludeNested = value ?? true),
              title: const Text('Include nested bookmarks'),
              contentPadding: EdgeInsets.zero,
            ),
            const SizedBox(height: 8),
            Text(
              'A clickable contents page is prepended from the PDF outline. Long contents paginate automatically.',
              style: Theme.of(context).textTheme.bodySmall,
            ),
          ],
        );
      case PdfToolId.sanitize:
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            CheckboxListTile(
              value: _sanitizeMetadata,
              onChanged: (value) =>
                  setState(() => _sanitizeMetadata = value ?? true),
              title: const Text('Remove metadata'),
              contentPadding: EdgeInsets.zero,
            ),
            CheckboxListTile(
              value: _sanitizeAnnotations,
              onChanged: (value) =>
                  setState(() => _sanitizeAnnotations = value ?? true),
              title: const Text('Remove annotations'),
              contentPadding: EdgeInsets.zero,
            ),
            CheckboxListTile(
              value: _sanitizeAttachments,
              onChanged: (value) =>
                  setState(() => _sanitizeAttachments = value ?? true),
              title: const Text('Remove attachments'),
              contentPadding: EdgeInsets.zero,
            ),
            CheckboxListTile(
              value: _sanitizeForms,
              onChanged: (value) =>
                  setState(() => _sanitizeForms = value ?? false),
              title: const Text('Remove form fields'),
              contentPadding: EdgeInsets.zero,
            ),
            CheckboxListTile(
              value: _sanitizeBookmarks,
              onChanged: (value) =>
                  setState(() => _sanitizeBookmarks = value ?? false),
              title: const Text('Remove bookmarks'),
              contentPadding: EdgeInsets.zero,
            ),
            const SizedBox(height: 8),
            Text(
              'Runs locally and saves a cleaned copy with the selected items removed.',
              style: Theme.of(context).textTheme.bodySmall,
            ),
          ],
        );
      case PdfToolId.inspector:
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            TextField(
              controller: _inspectionPasswordController,
              obscureText: true,
              decoration: const InputDecoration(
                labelText: 'Password (if encrypted)',
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 8),
            Text(
              'Generates a local report of page sizes, encryption, permissions, metadata, annotations, bookmarks, attachments, forms, and text statistics.',
              style: Theme.of(context).textTheme.bodySmall,
            ),
          ],
        );
      case PdfToolId.viewer:
        return const Text(
          'Select a PDF with a file path to preview it inside Dexor.',
        );
      case PdfToolId.pickShare:
        return const Text(
          'Use output actions here after any PDF operation: save, share, or open.',
        );
    }
  }

  Widget _modePicker(PdfToolId tool) {
    final label = tool == PdfToolId.redact
        ? 'Redaction mode'
        : tool == PdfToolId.compress
        ? 'Compression mode'
        : 'Crop mode';
    return Column(
      children: [
        DropdownButtonFormField<PdfFidelityMode>(
          initialValue: _mode,
          decoration: InputDecoration(
            labelText: label,
            border: const OutlineInputBorder(),
          ),
          items: const [
            DropdownMenuItem(
              value: PdfFidelityMode.preserveStructure,
              child: Text('Preserve structure'),
            ),
            DropdownMenuItem(
              value: PdfFidelityMode.rasterized,
              child: Text('Rasterized / destructive'),
            ),
          ],
          onChanged: (value) => setState(
            () => _mode = value ?? PdfFidelityMode.preserveStructure,
          ),
        ),
        if (tool == PdfToolId.redact)
          Padding(
            padding: const EdgeInsets.only(top: 12),
            child: TextField(
              controller: _pagesController,
              decoration: const InputDecoration(
                labelText: 'Redaction page',
                helperText: 'Uses the first page number entered here.',
                border: OutlineInputBorder(),
              ),
            ),
          ),
      ],
    );
  }

  Widget _buildOutput(BuildContext context) {
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (_status.isNotEmpty)
          Text(
            _status,
            style: theme.textTheme.bodyMedium?.copyWith(
              fontWeight: FontWeight.w600,
            ),
          ),
        if (_result != null) ...[
          const SizedBox(height: 8),
          Text(
            '${_result!.saveName} - ${_formatBytes(_result!.bytes.lengthInBytes)}',
          ),
          if (_result!.message != null) Text(_result!.message!),
          const SizedBox(height: 12),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              if (_result!.format == PdfOutputFormat.pdf)
                FilledButton.tonalIcon(
                  onPressed: _busy ? null : () => _printResult(_result!),
                  icon: const Icon(Icons.print_outlined),
                  label: const Text('Print'),
                ),
              FilledButton.tonalIcon(
                onPressed: _busy ? null : () => _files.saveResult(_result!),
                icon: const Icon(Icons.save_alt),
                label: const Text('Save'),
              ),
              FilledButton.tonalIcon(
                onPressed: _busy ? null : () => _files.shareResult(_result!),
                icon: const Icon(Icons.ios_share),
                label: const Text('Share'),
              ),
              FilledButton.tonalIcon(
                onPressed: _busy ? null : () => _files.openResult(_result!),
                icon: const Icon(Icons.open_in_new),
                label: const Text('Open'),
              ),
            ],
          ),
        ],
        if (_textOutput.isNotEmpty) ...[
          const SizedBox(height: 12),
          TextField(
            controller: TextEditingController(text: _textOutput),
            readOnly: true,
            minLines: 8,
            maxLines: 16,
            decoration: const InputDecoration(border: OutlineInputBorder()),
            style: theme.textTheme.bodyMedium?.copyWith(
              fontFamily: 'monospace',
            ),
          ),
          const SizedBox(height: 8),
          Align(
            alignment: Alignment.centerRight,
            child: TextButton.icon(
              onPressed: () {
                Clipboard.setData(ClipboardData(text: _textOutput));
                ScaffoldMessenger.of(
                  context,
                ).showSnackBar(const SnackBar(content: Text('Text copied.')));
              },
              icon: const Icon(Icons.copy),
              label: const Text('Copy text'),
            ),
          ),
        ],
        if (_result == null && _textOutput.isEmpty && _status.isEmpty)
          const Text(
            'Run a tool to see generated files, text, or status here.',
          ),
      ],
    );
  }

  Widget _numberField(TextEditingController controller, String label) {
    return TextField(
      controller: controller,
      keyboardType: TextInputType.number,
      inputFormatters: [FilteringTextInputFormatter.digitsOnly],
      decoration: InputDecoration(
        labelText: label,
        border: const OutlineInputBorder(),
      ),
    );
  }

  Future<void> _pickPrimaryPdf() async {
    final picked = await _files.pickPdf();
    if (picked == null) return;
    setState(() {
      _primaryPdf = picked;
      _result = null;
      _status = 'Selected ${picked.name}.';
      try {
        _endPageController.text = _pdf.pageCount(picked).toString();
      } catch (_) {
        _endPageController.text = '1';
      }
      _bookmarks = <PdfBookmarkEntry>[];
      _formFields = const <PdfFormFieldInfo>[];
    });
  }

  Future<void> _pickComparePdf() async {
    final picked = await _files.pickPdf();
    if (picked == null) return;
    setState(() => _comparePdf = picked);
  }

  Future<void> _pickPdfs() async {
    final picked = await _files.pickPdfs();
    if (picked.isEmpty) return;
    setState(() => _pdfs = picked);
  }

  Future<void> _pickImages() async {
    final picked = await _files.pickImages();
    if (picked.isEmpty) return;
    setState(() => _images = picked);
  }

  void _reorderPickedPdf(int oldIndex, int newIndex) {
    setState(() => _pdfs = _moved(_pdfs, oldIndex, newIndex));
  }

  void _removePickedPdf(int index) {
    setState(() => _pdfs = [..._pdfs]..removeAt(index));
  }

  void _reorderPickedImage(int oldIndex, int newIndex) {
    setState(() => _images = _moved(_images, oldIndex, newIndex));
  }

  void _removePickedImage(int index) {
    setState(() => _images = [..._images]..removeAt(index));
  }

  Future<void> _pickAttachments() async {
    final picked = await _files.pickAnyFiles();
    if (picked.isEmpty) return;
    setState(() => _attachments = picked);
  }

  Future<void> _pickFormDataFile() async {
    final picked = await _files.pickAnyFiles();
    if (picked.isEmpty) return;
    setState(() => _formDataFile = picked.first);
  }

  void _reorderPickedAttachment(int oldIndex, int newIndex) {
    setState(() => _attachments = _moved(_attachments, oldIndex, newIndex));
  }

  void _removePickedAttachment(int index) {
    setState(() => _attachments = [..._attachments]..removeAt(index));
  }

  List<PdfPickedFile> _moved(
    List<PdfPickedFile> files,
    int oldIndex,
    int newIndex,
  ) {
    final copy = [...files];
    final item = copy.removeAt(oldIndex);
    copy.insert(newIndex.clamp(0, copy.length).toInt(), item);
    return copy;
  }

  Future<void> _runSelectedTool() async {
    final tool = _selectedTool;
    if (tool == PdfToolId.scan) {
      final result = await Navigator.of(context).push<PdfOperationResult>(
        MaterialPageRoute<PdfOperationResult>(
          builder: (_) =>
              const DocumentScannerScreen(returnResultOnExport: true),
        ),
      );
      if (!mounted || result == null) return;
      setState(() {
        _result = result;
        _status = result.message ?? 'Scan exported.';
      });
      return;
    }
    setState(() {
      _busy = true;
      _result = null;
      _textOutput = '';
      _status = '';
    });
    try {
      final output = await _runTool(tool);
      if (!mounted) return;
      setState(() {
        if (output != null) {
          _result = output;
          _status = output.message ?? 'Done.';
        }
      });
    } catch (error) {
      if (!mounted) return;
      setState(() => _status = 'Error: $error');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<PdfOperationResult?> _runTool(PdfToolId tool) async {
    switch (tool) {
      case PdfToolId.create:
        return _pdf.createPdf(
          title: _titleController.text,
          body: _bodyController.text,
        );
      case PdfToolId.markdownToPdf:
        return _pdf.markdownToPdf(
          title: _titleController.text,
          markdown: _markdownController.text,
        );
      case PdfToolId.merge:
        return _pdf.mergePdfs(_pdfs);
      case PdfToolId.mergeBookmarks:
        return _pdf.mergePdfsWithBookmarks(_pdfs);
      case PdfToolId.split:
        return _pdf.splitPdf(
          _requirePdf(),
          startPage:
              _parsePositiveInt(_startPageController.text, fallback: 1) - 1,
          endPage: _parsePositiveInt(_endPageController.text, fallback: 1) - 1,
        );
      case PdfToolId.deletePages:
        return _pdf.deletePages(
          _requirePdf(),
          _parsePageList(_pagesController.text),
        );
      case PdfToolId.removeBlankPages:
        return _pdf.removeBlankPages(
          _requirePdf(),
          thresholdPercent: _parsePositiveInt(
            _blankThresholdController.text,
            fallback: 96,
          ),
          inkTolerancePercent: _parseDouble(
            _blankToleranceController.text,
            fallback: 0.5,
          ),
        );
      case PdfToolId.splitAtBlank:
        return _pdf.splitAtBlankPages(
          _requirePdf(),
          thresholdPercent: _parsePositiveInt(
            _blankThresholdController.text,
            fallback: 96,
          ),
          inkTolerancePercent: _parseDouble(
            _blankToleranceController.text,
            fallback: 0.5,
          ),
        );
      case PdfToolId.removeTextPages:
        return _pdf.removePagesMatchingText(
          _requirePdf(),
          query: _textPagesQueryController.text,
          useRegex: _textPagesUseRegex,
          caseSensitive: _textPagesCaseSensitive,
          wholeWord: _textPagesWholeWord,
        );
      case PdfToolId.extractTextPages:
        return _pdf.extractPagesMatchingText(
          _requirePdf(),
          query: _textPagesQueryController.text,
          useRegex: _textPagesUseRegex,
          caseSensitive: _textPagesCaseSensitive,
          wholeWord: _textPagesWholeWord,
        );
      case PdfToolId.splitByText:
        return _pdf.splitPdfByText(
          _requirePdf(),
          query: _textPagesQueryController.text,
          useRegex: _textPagesUseRegex,
          caseSensitive: _textPagesCaseSensitive,
          wholeWord: _textPagesWholeWord,
        );
      case PdfToolId.removeDuplicatePages:
        return _pdf.removeDuplicatePages(_requirePdf());
      case PdfToolId.splitOddEven:
        return _pdf.splitOddEvenPages(_requirePdf());
      case PdfToolId.interleavePdf:
        return _pdf.interleavePdfs(
          _requirePdf(),
          _comparePdf ??
              (throw ArgumentError('Select a second PDF to interleave.')),
        );
      case PdfToolId.reversePages:
        return _pdf.reversePages(_requirePdf());
      case PdfToolId.rotate:
        return _pdf.rotatePages(
          _requirePdf(),
          selection: PdfPageSelection(
            allPages: _allPages,
            indices: _parsePageList(_pagesController.text),
          ),
          degrees: _degrees,
        );
      case PdfToolId.rearrange:
        return _pdf.rearrangePages(
          _requirePdf(),
          _parsePageList(_orderController.text),
        );
      case PdfToolId.crop:
        return _pdf.cropPdf(
          _requirePdf(),
          cropRect: _placement.bounds,
          mode: _mode,
        );
      case PdfToolId.addText:
        return _pdf.addText(
          file: _requirePdf(),
          text: _toolTextController.text,
          placement: _currentPlacement(),
          fontSize: _parseDouble(_fontSizeController.text, fallback: 16),
        );
      case PdfToolId.addImage:
        return _pdf.addImage(
          file: _requirePdf(),
          image: _requireImage(),
          placement: _currentPlacement(),
        );
      case PdfToolId.imageWatermark:
        return _pdf.addImageWatermark(
          file: _requirePdf(),
          image: _requireImage(),
        );
      case PdfToolId.textWatermark:
        return _pdf.addTextWatermark(
          file: _requirePdf(),
          text: _toolTextController.text,
          layerName: _layerController.text.trim().isEmpty
              ? 'dexor_watermark_text'
              : _layerController.text.trim(),
        );
      case PdfToolId.pageNumbers:
        return _pdf.addPageNumbers(
          _requirePdf(),
          format: _pageNumberFormatController.text,
          startNumber: _parsePositiveInt(
            _pageNumberStartController.text,
            fallback: 1,
          ),
          skipFirstPage: _pageNumberSkipFirst,
          position: _pageNumberPosition,
          fontSize: _parseDouble(
            _pageNumberFontSizeController.text,
            fallback: 10,
          ),
          margin: _parseDouble(_pageNumberMarginController.text, fallback: 25),
        );
      case PdfToolId.annotate:
        Uint8List? drawingPng;
        if (_annotationType == PdfAnnotationType.freehand) {
          drawingPng = await _signatureController.toPngBytes();
          if (drawingPng == null || drawingPng.isEmpty) {
            throw ArgumentError('Draw a freehand mark first.');
          }
        }
        return _pdf.annotatePdf(
          file: _requirePdf(),
          note: _toolTextController.text,
          placement: _currentPlacement(),
          type: _annotationType,
          drawingPng: drawingPng,
          colorHex: _annotationColorHex,
        );
      case PdfToolId.eSign:
        final signature = await _signatureController.toPngBytes();
        if (signature == null || signature.isEmpty) {
          throw ArgumentError('Draw a signature first.');
        }
        return _pdf.eSignPdf(
          file: _requirePdf(),
          signaturePng: signature,
          placement: _currentPlacement(),
        );
      case PdfToolId.protect:
        return _pdf.protectPdf(
          file: _requirePdf(),
          userPassword: _passwordController.text,
          ownerPassword: _ownerPasswordController.text,
          allowPrinting: _allowPrinting,
          allowCopying: _allowCopying,
          allowEditing: _allowEditing,
          allowAnnotations: _allowAnnotations,
          allowForms: _allowForms,
          allowAssembling: _allowAssembling,
          allowAccessibility: _allowAccessibility,
          allowFullQualityPrinting: _allowFullQualityPrinting,
        );
      case PdfToolId.unlock:
        return _pdf.unlockPdf(
          file: _requirePdf(),
          password: _passwordController.text,
        );
      case PdfToolId.redact:
        return _pdf.redactPdf(
          file: _requirePdf(),
          areas: [_currentPlacement(pageFallback: _firstParsedPage())],
          mode: _mode,
        );
      case PdfToolId.removeWatermark:
        return _pdf.removeWatermarkLayer(
          file: _requirePdf(),
          layerName: _layerController.text.trim().isEmpty
              ? 'dexor_watermark_text'
              : _layerController.text.trim(),
        );
      case PdfToolId.compress:
        return _pdf.compressPdf(_requirePdf(), mode: _mode);
      case PdfToolId.compressTarget:
        return _pdf.compressPdfToTarget(
          _requirePdf(),
          targetKB: _parsePositiveInt(
            _targetCompressKbController.text,
            fallback: 500,
          ),
        );
      case PdfToolId.extractText:
        final text = await _pdf.extractText(_requirePdf());
        setState(() => _textOutput = text);
        return null;
      case PdfToolId.extractImages:
        return _pdf.extractImages(_requirePdf());
      case PdfToolId.fillForm:
        return _pdf.fillForm(
          file: _requirePdf(),
          values: _collectFormValues(),
          flattenAfterFill: _flattenAfterFill,
        );
      case PdfToolId.formData:
        switch (_formDataAction) {
          case PdfFormDataAction.exportJson:
            return _pdf.exportFormData(_requirePdf());
          case PdfFormDataAction.exportCsv:
            return _pdf.exportFormData(_requirePdf(), csv: true);
          case PdfFormDataAction.importJson:
            var jsonText = _formDataJsonController.text.trim();
            if (jsonText.isEmpty && _formDataFile != null) {
              jsonText = utf8.decode(_formDataFile!.bytes);
            }
            return _pdf.importFormData(_requirePdf(), jsonText: jsonText);
        }
      case PdfToolId.pdfToImages:
        return _pdf.pdfToImages(_requirePdf(), format: _imageFormat);
      case PdfToolId.imagesToPdf:
        return _pdf.imagesToPdf(_images, pageSize: _imageToPdfPageSize);
      case PdfToolId.pdfToTextFile:
        return _pdf.pdfToTextFile(_requirePdf());
      case PdfToolId.pdfToDocx:
        return _pdf.pdfToDocx(_requirePdf());
      case PdfToolId.pdfToMarkdown:
        return _pdf.pdfToMarkdown(
          _requirePdf(),
          includeHeadings: _markdownHeadings,
          pageBreaks: _markdownPageBreaks,
        );
      case PdfToolId.grayscale:
        return _pdf.convertToGrayscale(
          _requirePdf(),
          mode: _grayscaleMode,
          threshold: _parsePositiveInt(
            _bwThresholdController.text,
            fallback: 170,
          ),
        );
      case PdfToolId.trimMargins:
        return _pdf.trimMargins(
          _requirePdf(),
          thresholdPercent: _parsePositiveInt(
            _trimThresholdController.text,
            fallback: 96,
          ),
          padding: _parseDouble(_trimPaddingController.text, fallback: 12),
        );
      case PdfToolId.autoLink:
        return _pdf.autoDetectLinks(
          _requirePdf(),
          includeUrls: _autoLinkUrls,
          includeEmails: _autoLinkEmails,
        );
      case PdfToolId.ocr:
        if (_searchableOcr) {
          if (_primaryPdf != null) {
            return _pdf.ocrPdfToSearchablePdf(_primaryPdf!, script: _ocrScript);
          }
          return _pdf.ocrImageToSearchablePdf(
            _requireImage(),
            script: _ocrScript,
          );
        }
        if (_primaryPdf != null) {
          final text = await _pdf.ocrPdf(_primaryPdf!, script: _ocrScript);
          setState(() => _textOutput = text);
          return null;
        }
        final text = await _pdf.ocrImage(_requireImage(), script: _ocrScript);
        setState(() => _textOutput = text);
        return null;
      case PdfToolId.metadata:
        return _pdf.editMetadata(
          file: _requirePdf(),
          metadata: _metadataFromControllers(),
        );
      case PdfToolId.compare:
        return _pdf.comparePdfs(
          _requirePdf(),
          _comparePdf ?? (throw ArgumentError('Select a compare PDF.')),
        );
      case PdfToolId.flatten:
        return _pdf.flattenPdf(_requirePdf());
      case PdfToolId.flattenForms:
        return _pdf.flattenForms(_requirePdf());
      case PdfToolId.flattenAnnotations:
        return _pdf.flattenAnnotations(_requirePdf());
      case PdfToolId.viewer:
        setState(
          () => _status = _primaryPdf?.path == null
              ? 'Select a file-backed PDF to view.'
              : 'Viewer loaded.',
        );
        return null;
      case PdfToolId.pickShare:
        setState(
          () =>
              _status = 'Use Save, Share, or Open after generating an output.',
        );
        return null;
      case PdfToolId.headerFooter:
        return _pdf.addHeadersFooters(
          file: _requirePdf(),
          config: PdfHeaderFooterConfig(
            headerLeft: _headerLeftController.text,
            headerCenter: _headerCenterController.text,
            headerRight: _headerRightController.text,
            footerLeft: _footerLeftController.text,
            footerCenter: _footerCenterController.text,
            footerRight: _footerRightController.text,
            skipFirstPage: _skipFirstPage,
            margin: _parseDouble(
              _headerFooterMarginController.text,
              fallback: 24,
            ),
            fontSize: _parseDouble(
              _headerFooterFontSizeController.text,
              fallback: 10,
            ),
          ),
        );
      case PdfToolId.stamp:
        return _pdf.addStamp(
          file: _requirePdf(),
          text: _stampText(),
          placement: _currentPlacement(),
          colorHex: _stampColorHex,
          opacity: _stampOpacity,
          rotation: _stampRotation,
        );
      case PdfToolId.searchRedact:
        return _pdf.searchAndRedact(
          file: _requirePdf(),
          query: _searchQueryController.text,
          useRegex: _searchUseRegex,
          caseSensitive: _searchCaseSensitive,
          wholeWord: _searchWholeWord,
          mode: _searchMode,
        );
      case PdfToolId.batch:
        return _pdf.batchPdfs(
          files: _pdfs,
          operation: _batchOperation,
          password: _passwordController.text,
          ownerPassword: _ownerPasswordController.text,
          watermarkText: _batchWatermarkController.text,
          degrees: _batchDegrees,
          mode: _mode,
          grayscaleMode: _grayscaleMode,
          grayscaleThreshold: _parsePositiveInt(
            _bwThresholdController.text,
            fallback: 170,
          ),
          trimThresholdPercent: _parsePositiveInt(
            _trimThresholdController.text,
            fallback: 96,
          ),
          trimPadding: _parseDouble(_trimPaddingController.text, fallback: 12),
          blankInkTolerancePercent: _parseDouble(
            _blankToleranceController.text,
            fallback: 0.5,
          ),
          onProgress: (done, total, name) {
            if (!mounted) return;
            setState(() => _status = 'Batching $done/$total: $name');
          },
        );
      case PdfToolId.bookmarks:
        return _pdf.writeBookmarks(file: _requirePdf(), bookmarks: _bookmarks);
      case PdfToolId.autoBookmarks:
        return _pdf.generateBookmarksFromHeadings(
          _requirePdf(),
          minFontSize: _parseDouble(
            _headingMinFontController.text,
            fallback: 14,
          ),
          maxTitleLength: _parsePositiveInt(
            _headingMaxLengthController.text,
            fallback: 90,
          ),
          maxLevels: _parsePositiveInt(
            _headingMaxLevelsController.text,
            fallback: 3,
          ),
        );
      case PdfToolId.toc:
        return _pdf.createTableOfContents(
          _requirePdf(),
          title: _tocTitleController.text,
          includeNested: _tocIncludeNested,
        );
      case PdfToolId.sanitize:
        return _pdf.sanitizePdf(
          _requirePdf(),
          removeMetadata: _sanitizeMetadata,
          removeAnnotations: _sanitizeAnnotations,
          removeAttachments: _sanitizeAttachments,
          removeForms: _sanitizeForms,
          removeBookmarks: _sanitizeBookmarks,
        );
      case PdfToolId.inspector:
        final report = await _pdf.inspectPdf(
          _requirePdf(),
          password: _inspectionPasswordController.text,
        );
        setState(() => _textOutput = utf8.decode(report.bytes));
        return report;
      case PdfToolId.pageTools:
        switch (_pageOperation) {
          case PdfPageOperation.insertBlank:
            return _pdf.insertBlankPages(
              file: _requirePdf(),
              beforePage:
                  _parsePositiveInt(_targetPageController.text, fallback: 1) -
                  1,
              count: _parsePositiveInt(_blankCountController.text, fallback: 1),
            );
          case PdfPageOperation.duplicate:
            return _pdf.duplicatePages(
              file: _requirePdf(),
              pageIndices: _parsePageList(_pagesController.text),
            );
          case PdfPageOperation.extract:
            return _pdf.extractPages(
              file: _requirePdf(),
              pageIndices: _parsePageList(_pagesController.text),
            );
        }
      case PdfToolId.nUp:
        return _pdf.imposeNUp(
          file: _requirePdf(),
          layout: _nUpLayout,
          pageSize: _nUpPageSize,
        );
      case PdfToolId.resizePages:
        return _pdf.resizePages(
          file: _requirePdf(),
          mode: _resizeMode,
          percent: _parseDouble(_resizePercentController.text, fallback: 100),
        );
      case PdfToolId.splitFiles:
        return _pdf.splitPdfIntoFiles(
          file: _requirePdf(),
          mode: _splitFilesMode,
          ranges: _parsePageRanges(_splitRangesController.text),
          chunkSize: _parsePositiveInt(_splitChunkController.text, fallback: 1),
        );
      case PdfToolId.splitByBookmarks:
        return _pdf.splitByBookmarks(_requirePdf(), level: _splitBookmarkLevel);
      case PdfToolId.tilePages:
        return _pdf.tilePages(
          _requirePdf(),
          columns: _parsePositiveInt(_tileColumnsController.text, fallback: 2),
          rows: _parsePositiveInt(_tileRowsController.text, fallback: 2),
        );
      case PdfToolId.formEditor:
        switch (_formAction) {
          case PdfFormEditorAction.add:
            final placement = _currentPlacement();
            return _pdf.addFormField(
              file: _requirePdf(),
              field: PdfFormFieldDraft(
                name: _formFieldNameController.text,
                type: _formFieldType,
                pageIndex: placement.pageIndex,
                bounds: placement.bounds,
                value: _formFieldValueController.text.trim(),
                options: _formFieldOptionsController.text
                    .split(',')
                    .map((option) => option.trim())
                    .where((option) => option.isNotEmpty)
                    .toList(growable: false),
              ),
            );
          case PdfFormEditorAction.rename:
            return _pdf.renameFormField(
              file: _requirePdf(),
              oldName: _formOldNameController.text,
              newName: _formNewNameController.text,
            );
          case PdfFormEditorAction.editProperties:
            return _pdf.updateFormField(
              file: _requirePdf(),
              update: PdfFormFieldUpdate(
                name: _formFieldNameController.text,
                bounds: _formFieldUpdateBounds ? _placement.bounds : null,
                readOnly: _formFieldReadOnly,
                tooltip: _formFieldTooltipController.text,
                maxLength:
                    int.tryParse(_formFieldMaxLengthController.text.trim()) ??
                    0,
              ),
            );
          case PdfFormEditorAction.delete:
            return _pdf.deleteFormField(
              file: _requirePdf(),
              name: _formFieldNameController.text,
            );
        }
      case PdfToolId.attachments:
        switch (_attachmentAction) {
          case PdfAttachmentAction.list:
            final items = _pdf.listAttachments(_requirePdf());
            setState(() {
              _textOutput = items.isEmpty
                  ? 'No attachments found in this PDF.'
                  : items
                        .map(
                          (item) =>
                              '${item.name} (${_formatBytes(item.size)})${item.description.isEmpty ? '' : ' - ${item.description}'}',
                        )
                        .join('\n');
            });
            return null;
          case PdfAttachmentAction.add:
            return _pdf.addAttachments(
              file: _requirePdf(),
              attachments: _attachments,
            );
          case PdfAttachmentAction.extract:
            return _pdf.extractAttachments(_requirePdf());
        }
      case PdfToolId.annotationManager:
        switch (_annotationAction) {
          case PdfAnnotationManagerAction.list:
            final items = _pdf.listAnnotations(_requirePdf());
            setState(() {
              _textOutput = items.isEmpty
                  ? 'No annotations found in this PDF.'
                  : items
                        .map(
                          (item) =>
                              'Page ${item.pageIndex + 1} · ${item.type}${item.author.isEmpty ? '' : ' by ${item.author}'}${item.text.trim().isEmpty ? '' : ': ${item.text.trim()}'}',
                        )
                        .join('\n');
            });
            return null;
          case PdfAnnotationManagerAction.exportJson:
            return _pdf.exportAnnotations(_requirePdf());
          case PdfAnnotationManagerAction.exportCsv:
            return _pdf.exportAnnotations(_requirePdf(), csv: true);
          case PdfAnnotationManagerAction.deleteAll:
            return _pdf.deleteAnnotations(file: _requirePdf());
          case PdfAnnotationManagerAction.deletePage:
            return _pdf.deleteAnnotations(
              file: _requirePdf(),
              allPages: false,
              pageIndex:
                  _parsePositiveInt(
                    _annotationPageController.text,
                    fallback: 1,
                  ) -
                  1,
            );
        }
      case PdfToolId.bates:
        return _pdf.addBatesNumbering(
          file: _requirePdf(),
          prefix: _batesPrefixController.text,
          suffix: _batesSuffixController.text,
          startNumber: _parsePositiveInt(
            _batesStartController.text,
            fallback: 1,
          ),
          digits: _parsePositiveInt(_batesDigitsController.text, fallback: 6),
          fontSize: _parseDouble(_batesFontSizeController.text, fallback: 10),
          skipFirstPage: _batesSkipFirstPage,
        );
      case PdfToolId.insertPdf:
        return _pdf.insertPdfPages(
          file: _requirePdf(),
          source: _comparePdf ?? (throw ArgumentError('Select a source PDF.')),
          beforePage:
              _parsePositiveInt(_targetPageController.text, fallback: 1) - 1,
          pageIndices: _parsePageList(_insertPdfPagesController.text),
        );
      case PdfToolId.addLink:
        return _pdf.addLink(
          file: _requirePdf(),
          url: _linkUrlController.text,
          placement: _currentPlacement(),
          label: _linkLabelController.text,
        );
      case PdfToolId.pdfA:
        return _pdf.exportPdfA(
          file: _requirePdf(),
          conformance: _pdfAConformance,
        );
      case PdfToolId.scan:
        return null;
    }
  }

  String _stampText() {
    final preset = switch (_stampPreset) {
      PdfStampPreset.approved => 'APPROVED',
      PdfStampPreset.confidential => 'CONFIDENTIAL',
      PdfStampPreset.draft => 'DRAFT',
      PdfStampPreset.reviewed => 'REVIEWED',
      PdfStampPreset.custom => _toolTextController.text,
    };
    return preset.trim();
  }

  Future<void> _loadBookmarks() async {
    if (_primaryPdf == null) return;
    setState(() => _busy = true);
    try {
      final bookmarks = _pdf.listBookmarks(_requirePdf());
      setState(() {
        _bookmarks = [...bookmarks];
        _status = bookmarks.isEmpty
            ? 'No bookmarks found.'
            : 'Loaded ${bookmarks.length} bookmark(s).';
      });
    } catch (error) {
      setState(() => _status = 'Error: $error');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  void _addBookmarkFromFields() {
    final title = _bookmarkTitleController.text.trim();
    if (title.isEmpty) {
      setState(() => _status = 'Enter a bookmark title first.');
      return;
    }
    final page =
        _parsePositiveInt(_bookmarkPageController.text, fallback: 1) - 1;
    setState(() {
      _bookmarks.add(
        PdfBookmarkEntry(
          title: title,
          pageIndex: page,
          level: _newBookmarkLevel.clamp(0, 5),
        ),
      );
      _bookmarkTitleController.clear();
      _status = 'Bookmark added. Save bookmarks to write it to the PDF.';
    });
  }

  Future<void> _editBookmarkDialog(int index) async {
    var title = _bookmarks[index].title;
    var page = _bookmarks[index].pageIndex + 1;
    var level = _bookmarks[index].level;
    final saved = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Edit bookmark'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextFormField(
              initialValue: title,
              decoration: const InputDecoration(
                labelText: 'Title',
                border: OutlineInputBorder(),
              ),
              onChanged: (value) => title = value,
            ),
            const SizedBox(height: 12),
            TextFormField(
              initialValue: page.toString(),
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(
                labelText: 'Page',
                border: OutlineInputBorder(),
              ),
              onChanged: (value) => page = int.tryParse(value) ?? page,
            ),
            const SizedBox(height: 12),
            TextFormField(
              initialValue: level.toString(),
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(
                labelText: 'Level (0 = top level)',
                border: OutlineInputBorder(),
              ),
              onChanged: (value) => level = int.tryParse(value) ?? level,
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: const Text('Save'),
          ),
        ],
      ),
    );
    if (saved == true && mounted) {
      setState(() {
        _bookmarks[index] = PdfBookmarkEntry(
          title: title.trim(),
          pageIndex: (page - 1).clamp(0, 100000),
          level: level.clamp(0, 5),
        );
      });
    }
  }

  String _stampPresetLabel(PdfStampPreset preset) {
    return switch (preset) {
      PdfStampPreset.approved => 'Approved',
      PdfStampPreset.confidential => 'Confidential',
      PdfStampPreset.draft => 'Draft',
      PdfStampPreset.reviewed => 'Reviewed',
      PdfStampPreset.custom => 'Custom text',
    };
  }

  String _annotationLabel(PdfAnnotationType type) {
    return switch (type) {
      PdfAnnotationType.highlight => 'Highlight',
      PdfAnnotationType.underline => 'Underline',
      PdfAnnotationType.strikethrough => 'Strikethrough',
      PdfAnnotationType.note => 'Sticky note',
      PdfAnnotationType.rectangle => 'Rectangle',
      PdfAnnotationType.ellipse => 'Ellipse',
      PdfAnnotationType.line => 'Line',
      PdfAnnotationType.arrow => 'Arrow',
      PdfAnnotationType.freehand => 'Freehand drawing',
    };
  }

  String _batchOperationLabel(PdfBatchOperation operation) {
    return switch (operation) {
      PdfBatchOperation.compress => 'Compress',
      PdfBatchOperation.rotate => 'Rotate',
      PdfBatchOperation.watermark => 'Watermark',
      PdfBatchOperation.protect => 'Protect',
      PdfBatchOperation.unlock => 'Unlock',
      PdfBatchOperation.extractText => 'Extract text',
      PdfBatchOperation.pdfToDocx => 'PDF to Word',
      PdfBatchOperation.grayscale => 'Grayscale',
      PdfBatchOperation.trimMargins => 'Trim margins',
      PdfBatchOperation.removeBlankPages => 'Remove blank pages',
    };
  }

  String _pageOperationLabel(PdfPageOperation operation) {
    return switch (operation) {
      PdfPageOperation.insertBlank => 'Insert blank pages',
      PdfPageOperation.duplicate => 'Duplicate pages',
      PdfPageOperation.extract => 'Extract selected pages',
    };
  }

  String _formActionLabel(PdfFormEditorAction action) {
    return switch (action) {
      PdfFormEditorAction.add => 'Add field',
      PdfFormEditorAction.rename => 'Rename field',
      PdfFormEditorAction.editProperties => 'Edit properties',
      PdfFormEditorAction.delete => 'Delete field',
    };
  }

  Future<void> _loadFormFields() async {
    setState(() => _busy = true);
    try {
      final fields = _pdf.listFormFields(_requirePdf());
      _prepareFormInputs(fields);
      setState(() {
        _formFields = fields;
        _status = fields.isEmpty
            ? 'No fillable form fields found.'
            : 'Found ${fields.length} form field(s).';
      });
    } catch (error) {
      setState(() => _status = 'Error: $error');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  void _prepareFormInputs(List<PdfFormFieldInfo> fields) {
    for (final controller in _fillControllers.values) {
      controller.dispose();
    }
    _fillControllers.clear();
    _fillCheckValues.clear();
    _fillComboValues.clear();
    for (final field in fields) {
      if (field.type == 'checkbox') {
        final value = field.value.toLowerCase();
        _fillCheckValues[field.name] =
            value == 'true' || value == '1' || value == 'yes';
      } else if (field.options.isNotEmpty &&
          (field.type == 'combo' ||
              field.type == 'list' ||
              field.type == 'radio')) {
        _fillComboValues[field.name] = field.value;
      } else {
        _fillControllers[field.name] = TextEditingController(text: field.value);
      }
    }
  }

  Widget _buildFormFieldEditor(PdfFormFieldInfo field) {
    if (field.type == 'checkbox') {
      final checked = _fillCheckValues[field.name] ?? false;
      return CheckboxListTile(
        value: checked,
        onChanged: (value) =>
            setState(() => _fillCheckValues[field.name] = value ?? false),
        title: Text(field.name),
        subtitle: const Text('Checkbox'),
        contentPadding: EdgeInsets.zero,
      );
    }
    if (field.options.isNotEmpty &&
        (field.type == 'combo' ||
            field.type == 'list' ||
            field.type == 'radio')) {
      final selected = _fillComboValues[field.name] ?? field.value;
      final active = field.options.contains(selected) ? selected : null;
      return Padding(
        padding: const EdgeInsets.only(bottom: 10),
        child: DropdownButtonFormField<String>(
          key: ValueKey('${field.name}-$active-${field.options.length}'),
          initialValue: active,
          decoration: InputDecoration(
            labelText: field.name,
            helperText: field.type,
            border: const OutlineInputBorder(),
          ),
          items: [
            for (final option in field.options)
              DropdownMenuItem(value: option, child: Text(option)),
          ],
          onChanged: (value) =>
              setState(() => _fillComboValues[field.name] = value ?? ''),
        ),
      );
    }
    final controller = _fillControllers.putIfAbsent(
      field.name,
      () => TextEditingController(text: field.value),
    );
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: TextField(
        controller: controller,
        decoration: InputDecoration(
          labelText: field.name,
          helperText: field.type,
          border: const OutlineInputBorder(),
        ),
      ),
    );
  }

  Map<String, String> _collectFormValues() {
    final values = _parseKeyValues(_formValuesController.text);
    for (final field in _formFields) {
      if (field.type == 'checkbox' &&
          _fillCheckValues.containsKey(field.name)) {
        values[field.name] = (_fillCheckValues[field.name] ?? false).toString();
      } else if (_fillComboValues.containsKey(field.name)) {
        values[field.name] = _fillComboValues[field.name] ?? '';
      } else if (_fillControllers.containsKey(field.name)) {
        values[field.name] = _fillControllers[field.name]!.text;
      }
    }
    return values;
  }

  Future<void> _readMetadata() async {
    setState(() => _busy = true);
    try {
      final metadata = _pdf.readMetadata(_requirePdf());
      _metadataTitleController.text = metadata.title;
      _metadataAuthorController.text = metadata.author;
      _metadataSubjectController.text = metadata.subject;
      _metadataKeywordsController.text = metadata.keywords;
      _metadataCreatorController.text = metadata.creator;
      setState(() => _status = 'Metadata loaded.');
    } catch (error) {
      setState(() => _status = 'Error: $error');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  PdfPickedFile _requirePdf() {
    final file = _primaryPdf;
    if (file == null) throw ArgumentError('Select a PDF first.');
    return file;
  }

  PdfPickedFile _requireImage() {
    if (_images.isEmpty) throw ArgumentError('Select at least one image.');
    return _images.first;
  }

  bool _canRun(PdfToolId tool) {
    if (tool == PdfToolId.scan) return true;
    if (tool == PdfToolId.attachments) {
      if (_primaryPdf == null) return false;
      return _attachmentAction != PdfAttachmentAction.add ||
          _attachments.isNotEmpty;
    }
    if (tool == PdfToolId.merge || tool == PdfToolId.mergeBookmarks) {
      return _pdfs.length >= 2;
    }
    if (tool == PdfToolId.sanitize) {
      if (_primaryPdf == null) return false;
      return _sanitizeMetadata ||
          _sanitizeAnnotations ||
          _sanitizeAttachments ||
          _sanitizeForms ||
          _sanitizeBookmarks;
    }
    if (tool == PdfToolId.batch) return _pdfs.isNotEmpty;
    if (tool == PdfToolId.imagesToPdf) return _images.isNotEmpty;
    if (tool == PdfToolId.searchRedact) {
      return _primaryPdf != null &&
          _searchQueryController.text.trim().isNotEmpty;
    }
    if (tool == PdfToolId.removeTextPages ||
        tool == PdfToolId.extractTextPages ||
        tool == PdfToolId.splitByText) {
      return _primaryPdf != null &&
          _textPagesQueryController.text.trim().isNotEmpty;
    }
    if (tool == PdfToolId.autoLink) {
      return _primaryPdf != null && (_autoLinkUrls || _autoLinkEmails);
    }
    if (tool == PdfToolId.formData &&
        _formDataAction == PdfFormDataAction.importJson) {
      if (_primaryPdf == null) return false;
      return _formDataFile != null ||
          _formDataJsonController.text.trim().isNotEmpty;
    }
    if (tool == PdfToolId.ocr) return _primaryPdf != null || _images.isNotEmpty;
    if (_needsSecondPdf(tool) && _comparePdf == null) return false;
    if (_needsPrimaryPdf(tool) && _primaryPdf == null) return false;
    if (_needsImages(tool) && _images.isEmpty && tool != PdfToolId.ocr) {
      return false;
    }
    return true;
  }

  bool _needsPrimaryPdf(PdfToolId tool) {
    return switch (tool) {
      PdfToolId.create ||
      PdfToolId.markdownToPdf ||
      PdfToolId.merge ||
      PdfToolId.mergeBookmarks ||
      PdfToolId.imagesToPdf ||
      PdfToolId.batch ||
      PdfToolId.scan ||
      PdfToolId.pickShare => false,
      PdfToolId.ocr => _images.isEmpty,
      _ => true,
    };
  }

  bool _needsMultiplePdfs(PdfToolId tool) =>
      tool == PdfToolId.merge ||
      tool == PdfToolId.mergeBookmarks ||
      tool == PdfToolId.batch;

  bool _needsImages(PdfToolId tool) {
    return switch (tool) {
      PdfToolId.addImage ||
      PdfToolId.imageWatermark ||
      PdfToolId.imagesToPdf ||
      PdfToolId.ocr => true,
      _ => false,
    };
  }

  bool _needsSecondPdf(PdfToolId tool) =>
      tool == PdfToolId.compare ||
      tool == PdfToolId.insertPdf ||
      tool == PdfToolId.interleavePdf;

  bool _usesPlacement(PdfToolId tool) {
    return switch (tool) {
      PdfToolId.crop ||
      PdfToolId.addText ||
      PdfToolId.addImage ||
      PdfToolId.annotate ||
      PdfToolId.addLink ||
      PdfToolId.stamp ||
      PdfToolId.eSign ||
      PdfToolId.formEditor ||
      PdfToolId.redact => true,
      _ => false,
    };
  }

  IconData _runIcon(PdfToolId tool) {
    return switch (tool) {
      PdfToolId.viewer => Icons.visibility,
      PdfToolId.scan => Icons.document_scanner_outlined,
      PdfToolId.extractText || PdfToolId.ocr => Icons.text_snippet_outlined,
      PdfToolId.metadata => Icons.edit_document,
      PdfToolId.bookmarks => Icons.bookmarks_outlined,
      PdfToolId.nUp => Icons.grid_view,
      PdfToolId.resizePages => Icons.aspect_ratio,
      PdfToolId.splitFiles => Icons.call_split,
      PdfToolId.splitOddEven => Icons.vertical_split,
      PdfToolId.interleavePdf => Icons.swap_horiz,
      PdfToolId.reversePages => Icons.swap_vert,
      PdfToolId.splitByBookmarks => Icons.bookmarks_outlined,
      PdfToolId.splitByText => Icons.content_cut,
      PdfToolId.removeBlankPages => Icons.layers_clear_outlined,
      PdfToolId.splitAtBlank => Icons.call_split,
      PdfToolId.removeTextPages => Icons.delete_sweep_outlined,
      PdfToolId.extractTextPages => Icons.filter_list_alt,
      PdfToolId.removeDuplicatePages => Icons.content_copy,
      PdfToolId.markdownToPdf => Icons.article_outlined,
      PdfToolId.tilePages => Icons.grid_on,
      PdfToolId.formData => Icons.data_object,
      PdfToolId.pdfToMarkdown => Icons.code,
      PdfToolId.trimMargins => Icons.crop_free,
      PdfToolId.autoLink => Icons.link,
      PdfToolId.pdfToDocx => Icons.description_outlined,
      PdfToolId.grayscale => Icons.contrast,
      PdfToolId.compressTarget => Icons.compress,
      PdfToolId.mergeBookmarks => Icons.bookmarks_outlined,
      PdfToolId.autoBookmarks => Icons.auto_awesome,
      PdfToolId.toc => Icons.toc,
      PdfToolId.sanitize => Icons.cleaning_services_outlined,
      PdfToolId.inspector => Icons.fact_check_outlined,
      PdfToolId.attachments => Icons.attach_file,
      PdfToolId.annotationManager => Icons.comment_outlined,
      PdfToolId.bates => Icons.numbers,
      PdfToolId.insertPdf => Icons.playlist_add,
      PdfToolId.addLink => Icons.link,
      PdfToolId.pdfA => Icons.verified_outlined,
      PdfToolId.flattenForms => Icons.check_box_outlined,
      PdfToolId.flattenAnnotations => Icons.auto_fix_high,
      _ => Icons.play_arrow,
    };
  }

  String _runLabel(PdfToolId tool) {
    return switch (tool) {
      PdfToolId.viewer => 'Load viewer',
      PdfToolId.scan => 'Open scanner',
      PdfToolId.metadata => 'Save metadata',
      PdfToolId.extractText => 'Extract text',
      PdfToolId.ocr => 'Run OCR',
      PdfToolId.nUp => 'Impose pages',
      PdfToolId.resizePages => 'Resize pages',
      PdfToolId.splitFiles => 'Split to ZIP',
      PdfToolId.splitOddEven => 'Split odd/even pages',
      PdfToolId.interleavePdf => 'Interleave PDFs',
      PdfToolId.reversePages => 'Reverse page order',
      PdfToolId.splitByBookmarks => 'Split by bookmarks',
      PdfToolId.splitByText => 'Split by text',
      PdfToolId.removeBlankPages => 'Remove blank pages',
      PdfToolId.splitAtBlank => 'Split at blank pages',
      PdfToolId.removeTextPages => 'Remove matching pages',
      PdfToolId.extractTextPages => 'Extract matching pages',
      PdfToolId.removeDuplicatePages => 'Remove duplicate pages',
      PdfToolId.markdownToPdf => 'Create PDF from Markdown',
      PdfToolId.tilePages => 'Tile pages',
      PdfToolId.formData => 'Run form data task',
      PdfToolId.pdfToMarkdown => 'Convert to Markdown',
      PdfToolId.trimMargins => 'Trim margins',
      PdfToolId.autoLink => 'Detect links',
      PdfToolId.pdfToDocx => 'Convert to Word',
      PdfToolId.grayscale => 'Convert colors',
      PdfToolId.compressTarget => 'Compress to target',
      PdfToolId.mergeBookmarks => 'Merge with bookmarks',
      PdfToolId.autoBookmarks => 'Generate bookmarks',
      PdfToolId.toc => 'Create table of contents',
      PdfToolId.sanitize => 'Sanitize PDF',
      PdfToolId.inspector => 'Inspect PDF',
      PdfToolId.attachments => 'Run attachment task',
      PdfToolId.annotationManager => 'Run annotation task',
      PdfToolId.bates => 'Add Bates numbers',
      PdfToolId.insertPdf => 'Insert pages',
      PdfToolId.addLink => 'Add link',
      PdfToolId.pdfA => 'Export PDF/A',
      PdfToolId.flattenForms => 'Flatten forms',
      PdfToolId.flattenAnnotations => 'Flatten annotations',
      PdfToolId.pickShare => 'Ready',
      _ => 'Run ${toolForId(tool).label}',
    };
  }

  PdfPlacement _currentPlacement({int? pageFallback}) {
    return PdfPlacement(
      pageIndex:
          pageFallback ??
          _parsePositiveInt(_targetPageController.text, fallback: 1) - 1,
      bounds: _placement.bounds,
    );
  }

  int _firstParsedPage() {
    final pages = _parsePageList(_pagesController.text);
    return pages.isEmpty ? 0 : pages.first;
  }

  List<int> _parsePageList(String raw) {
    final pages = <int>{};
    for (final token in raw.split(',')) {
      final part = token.trim();
      if (part.isEmpty) continue;
      if (part.contains('-')) {
        final halves = part.split('-');
        final start = _parsePositiveInt(halves.first, fallback: 1);
        final end = _parsePositiveInt(
          halves.length > 1 ? halves.last : halves.first,
          fallback: start,
        );
        for (
          var page = math.min(start, end);
          page <= math.max(start, end);
          page++
        ) {
          pages.add(page - 1);
        }
      } else {
        pages.add(_parsePositiveInt(part, fallback: 1) - 1);
      }
    }
    return pages.where((page) => page >= 0).toList(growable: false)..sort();
  }

  List<PdfPageRange> _parsePageRanges(String raw) {
    final ranges = <PdfPageRange>[];
    for (final token in raw.split(',')) {
      final part = token.trim();
      if (part.isEmpty) continue;
      if (part.contains('-')) {
        final halves = part.split('-');
        final start = _parsePositiveInt(halves.first, fallback: 1);
        final end = _parsePositiveInt(
          halves.length > 1 ? halves.last : halves.first,
          fallback: start,
        );
        ranges.add(
          PdfPageRange(
            start: math.min(start, end) - 1,
            end: math.max(start, end) - 1,
          ),
        );
      } else {
        final page = _parsePositiveInt(part, fallback: 1) - 1;
        ranges.add(PdfPageRange(start: page, end: page));
      }
    }
    return ranges;
  }

  Map<String, String> _parseKeyValues(String raw) {
    final values = <String, String>{};
    for (final line in raw.split('\n')) {
      final trimmed = line.trim();
      if (trimmed.isEmpty) continue;
      final separator = trimmed.contains('=')
          ? trimmed.indexOf('=')
          : trimmed.indexOf(':');
      if (separator <= 0) continue;
      values[trimmed.substring(0, separator).trim()] = trimmed
          .substring(separator + 1)
          .trim();
    }
    return values;
  }

  PdfMetadata _metadataFromControllers() {
    return PdfMetadata(
      title: _metadataTitleController.text,
      author: _metadataAuthorController.text,
      subject: _metadataSubjectController.text,
      keywords: _metadataKeywordsController.text,
      creator: _metadataCreatorController.text,
    );
  }

  int _parsePositiveInt(String raw, {required int fallback}) {
    final parsed = int.tryParse(raw.trim());
    if (parsed == null || parsed <= 0) return fallback;
    return parsed;
  }

  double _parseDouble(String raw, {required double fallback}) {
    return double.tryParse(raw.trim()) ?? fallback;
  }

  Future<void> _printResult(PdfOperationResult result) async {
    try {
      final printed = await _files.printResult(result);
      if (!mounted) return;
      if (!printed) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Printing was cancelled.')),
        );
      }
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Print failed: $error')));
    }
  }

  String _formatBytes(int bytes) {
    if (bytes < 1024) return '$bytes B';
    if (bytes < 1024 * 1024) return '${(bytes / 1024).toStringAsFixed(1)} KB';
    return '${(bytes / (1024 * 1024)).toStringAsFixed(1)} MB';
  }
}

class _Panel extends StatelessWidget {
  const _Panel({required this.title, required this.child});

  final String title;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Card(
      margin: const EdgeInsets.only(bottom: 16),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              title,
              style: theme.textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 12),
            child,
          ],
        ),
      ),
    );
  }
}

class _FileList extends StatelessWidget {
  const _FileList({
    required this.files,
    required this.onReorder,
    required this.onRemove,
  });

  final List<PdfPickedFile> files;
  final void Function(int oldIndex, int newIndex) onReorder;
  final ValueChanged<int> onRemove;

  @override
  Widget build(BuildContext context) {
    if (files.isEmpty) {
      return const Text('No files selected.');
    }
    return Column(
      children: [
        for (var index = 0; index < files.length; index++)
          ListTile(
            contentPadding: EdgeInsets.zero,
            leading: const Icon(Icons.drag_indicator),
            title: Text(files[index].name),
            subtitle: Text(
              '${(files[index].size / 1024).toStringAsFixed(1)} KB',
            ),
            trailing: Wrap(
              spacing: 2,
              children: [
                IconButton(
                  onPressed: index == 0
                      ? null
                      : () => onReorder(index, index - 1),
                  icon: const Icon(Icons.keyboard_arrow_up),
                ),
                IconButton(
                  onPressed: index == files.length - 1
                      ? null
                      : () => onReorder(index, index + 1),
                  icon: const Icon(Icons.keyboard_arrow_down),
                ),
                IconButton(
                  onPressed: () => onRemove(index),
                  icon: const Icon(Icons.delete_outline),
                ),
              ],
            ),
          ),
      ],
    );
  }
}

class _PlacementEditor extends StatelessWidget {
  const _PlacementEditor({required this.placement, required this.onChanged});

  static const _pageWidth = 595.0;
  static const _pageHeight = 842.0;

  final PdfPlacement placement;
  final ValueChanged<PdfPlacement> onChanged;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return LayoutBuilder(
      builder: (context, constraints) {
        final width = math.min(constraints.maxWidth, 360.0);
        final height = width * _pageHeight / _pageWidth;
        final scale = width / _pageWidth;
        final rect = placement.bounds;
        return Center(
          child: GestureDetector(
            onPanUpdate: (details) {
              final next = rect.shift(
                Offset(details.delta.dx / scale, details.delta.dy / scale),
              );
              onChanged(
                PdfPlacement(
                  pageIndex: placement.pageIndex,
                  bounds: Rect.fromLTWH(
                    next.left.clamp(0, _pageWidth - rect.width).toDouble(),
                    next.top.clamp(0, _pageHeight - rect.height).toDouble(),
                    rect.width,
                    rect.height,
                  ),
                ),
              );
            },
            child: Container(
              width: width,
              height: height,
              decoration: BoxDecoration(
                color: theme.colorScheme.surfaceContainerHighest.withValues(
                  alpha: 0.45,
                ),
                border: Border.all(color: theme.colorScheme.outlineVariant),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Stack(
                children: [
                  Positioned.fill(
                    child: CustomPaint(
                      painter: _PageGridPainter(
                        theme.colorScheme.outlineVariant,
                      ),
                    ),
                  ),
                  Positioned(
                    left: rect.left * scale,
                    top: rect.top * scale,
                    width: rect.width * scale,
                    height: rect.height * scale,
                    child: Container(
                      decoration: BoxDecoration(
                        color: theme.colorScheme.primary.withValues(
                          alpha: 0.16,
                        ),
                        border: Border.all(
                          color: theme.colorScheme.primary,
                          width: 2,
                        ),
                        borderRadius: BorderRadius.circular(6),
                      ),
                      alignment: Alignment.center,
                      child: Text(
                        '${rect.left.round()}, ${rect.top.round()}\n${rect.width.round()} x ${rect.height.round()} pt',
                        textAlign: TextAlign.center,
                        style: theme.textTheme.bodySmall,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}

class _PageGridPainter extends CustomPainter {
  const _PageGridPainter(this.color);

  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color.withValues(alpha: 0.35)
      ..strokeWidth = 1;
    for (var x = size.width / 4; x < size.width; x += size.width / 4) {
      canvas.drawLine(Offset(x, 0), Offset(x, size.height), paint);
    }
    for (var y = size.height / 4; y < size.height; y += size.height / 4) {
      canvas.drawLine(Offset(0, y), Offset(size.width, y), paint);
    }
  }

  @override
  bool shouldRepaint(covariant _PageGridPainter oldDelegate) =>
      oldDelegate.color != color;
}

class _PdfxFileViewer extends StatefulWidget {
  const _PdfxFileViewer({required this.path});

  final String path;

  @override
  State<_PdfxFileViewer> createState() => _PdfxFileViewerState();
}

class _PdfxFileViewerState extends State<_PdfxFileViewer> {
  late pdfx.PdfControllerPinch _controller;

  @override
  void initState() {
    super.initState();
    _controller = pdfx.PdfControllerPinch(
      document: pdfx.PdfDocument.openFile(widget.path),
    );
  }

  @override
  void didUpdateWidget(covariant _PdfxFileViewer oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.path != widget.path) {
      _controller.dispose();
      _controller = pdfx.PdfControllerPinch(
        document: pdfx.PdfDocument.openFile(widget.path),
      );
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return pdfx.PdfViewPinch(controller: _controller);
  }
}
