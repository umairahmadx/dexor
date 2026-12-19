import 'dart:io';

import 'package:camera/camera.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:mobile_scanner/mobile_scanner.dart';
import 'package:path_provider/path_provider.dart';

import 'pdf_file_service.dart';
import 'pdf_operations_service.dart';
import 'pdf_toolkit_models.dart';
import 'scan_processor.dart';

class ScanPageItem {
  ScanPageItem({
    required this.baseBytes,
    required this.filter,
    required this.autoCrop,
  }) : displayBytes = baseBytes;

  Uint8List baseBytes;
  Uint8List displayBytes;
  ScanFilter filter;
  bool autoCrop;
  String? ocrText;
}

class DocumentScannerScreen extends StatefulWidget {
  const DocumentScannerScreen({super.key, this.returnResultOnExport = false});

  /// When true, the exported result is returned to the caller via pop.
  final bool returnResultOnExport;

  @override
  State<DocumentScannerScreen> createState() => _DocumentScannerScreenState();
}

class _DocumentScannerScreenState extends State<DocumentScannerScreen> {
  final PdfFileService _files = const PdfFileService();
  final PdfOperationsService _pdf = const PdfOperationsService();

  final List<ScanPageItem> _pages = <ScanPageItem>[];
  List<CameraDescription> _cameras = const <CameraDescription>[];
  CameraController? _controller;
  int _cameraIndex = 0;
  bool _initializingCamera = true;
  String? _cameraError;
  bool _flashOn = false;
  bool _capturing = false;
  bool _busy = false;
  bool _showReview = false;
  String _status = '';

  ScanMode _mode = ScanMode.document;
  ScanFilter _filter = ScanFilter.magicColor;
  bool _autoCrop = true;
  bool _autoPerspective = true;
  PdfScanPageSize _pageSize = PdfScanPageSize.a4;
  PdfOcrScript _ocrScript = PdfOcrScript.latin;
  int _jpegQuality = 88;

  @override
  void initState() {
    super.initState();
    _initCamera();
  }

  @override
  void dispose() {
    _controller?.dispose();
    super.dispose();
  }

  Future<void> _initCamera() async {
    if (mounted) {
      setState(() {
        _initializingCamera = true;
        _cameraError = null;
      });
    }
    CameraController? next;
    try {
      final granted = await _files.requestCamera();
      if (!granted) {
        throw Exception('Camera permission was denied.');
      }
      final cameras = await availableCameras();
      if (cameras.isEmpty) {
        throw Exception('No camera found on this device.');
      }
      final index = _cameraIndex % cameras.length;
      next = CameraController(
        cameras[index],
        ResolutionPreset.high,
        enableAudio: false,
      );
      await next.initialize();
      if (!mounted) {
        await next.dispose();
        return;
      }
      final old = _controller;
      _controller = next;
      await old?.dispose();
      setState(() {
        _cameras = cameras;
        _cameraError = null;
        _initializingCamera = false;
        _flashOn = false;
      });
    } catch (error) {
      await next?.dispose();
      if (mounted) {
        setState(() {
          _controller = null;
          _initializingCamera = false;
          _cameraError = error.toString();
        });
      }
    }
  }

  Future<void> _toggleFlash() async {
    final controller = _controller;
    if (controller == null || !controller.value.isInitialized) return;
    final next = _flashOn ? FlashMode.off : FlashMode.torch;
    try {
      await controller.setFlashMode(next);
      if (mounted) setState(() => _flashOn = !_flashOn);
    } catch (error) {
      _snack('Could not switch flash: $error');
    }
  }

  Future<void> _switchCamera() async {
    if (_cameras.length < 2 || _capturing || _busy) return;
    _cameraIndex = (_cameraIndex + 1) % _cameras.length;
    final old = _controller;
    _controller = null;
    await old?.dispose();
    await _initCamera();
  }

  Future<void> _capture() async {
    final controller = _controller;
    if (controller == null ||
        !controller.value.isInitialized ||
        _capturing ||
        _busy) {
      return;
    }
    setState(() => _capturing = true);
    try {
      final shot = await controller.takePicture();
      final bytes = await shot.readAsBytes();
      await _addPageBytes(bytes);
      if (mounted) {
        setState(() => _status = 'Captured page ${_pages.length}.');
      }
    } catch (error) {
      _snack('Capture failed: $error');
    } finally {
      if (mounted) setState(() => _capturing = false);
    }
  }

  Future<void> _addPageBytes(Uint8List bytes) async {
    var prepared = ScanProcessor.prepare(bytes);
    var flattened = false;
    if (_autoPerspective) {
      final quad = ScanProcessor.detectNormalizedQuad(prepared);
      if (quad != null) {
        prepared = ScanProcessor.warpPerspective(prepared, quad);
        flattened = true;
      }
    }
    final item = ScanPageItem(
      baseBytes: prepared,
      filter: _filter,
      autoCrop: _autoCrop && !flattened,
    );
    item.displayBytes = ScanProcessor.process(
      prepared,
      filter: _filter,
      autoCrop: item.autoCrop,
    );
    if (mounted) {
      setState(() => _pages.add(item));
    }
  }

  Future<void> _importImages() async {
    if (_busy || _capturing) return;
    setState(() => _busy = true);
    try {
      final picked = await _files.pickImages();
      if (picked.isEmpty) return;
      for (final image in picked) {
        await _addPageBytes(image.bytes);
      }
      if (mounted) {
        setState(() {
          _showReview = true;
          _status = 'Imported ${picked.length} image(s).';
        });
      }
    } catch (error) {
      _snack('Could not import images: $error');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  void _setMode(ScanMode mode) {
    setState(() {
      _mode = mode;
      _filter = mode.defaultFilter;
    });
  }

  void _reprocess(int index) {
    final page = _pages[index];
    page.displayBytes = ScanProcessor.process(
      page.baseBytes,
      filter: page.filter,
      autoCrop: page.autoCrop,
    );
  }

  void _setPageFilter(int index, ScanFilter filter) {
    setState(() {
      _pages[index].filter = filter;
      _reprocess(index);
    });
  }

  void _setPageAutoCrop(int index, bool enabled) {
    setState(() {
      _pages[index].autoCrop = enabled;
      _reprocess(index);
    });
  }

  void _rotatePage(int index, {required int quarterTurns}) {
    setState(() {
      final page = _pages[index];
      page.baseBytes = ScanProcessor.rotate(
        page.baseBytes,
        quarterTurns: quarterTurns,
      );
      _reprocess(index);
    });
  }

  void _removePage(int index) {
    setState(() {
      _pages.removeAt(index);
      if (_pages.isEmpty) _showReview = false;
    });
  }

  void _movePage(int index, int delta) {
    final target = index + delta;
    if (target < 0 || target >= _pages.length) return;
    setState(() {
      final item = _pages.removeAt(index);
      _pages.insert(target, item);
    });
  }

  void _applyFilterAll(ScanFilter filter) {
    setState(() {
      _filter = filter;
      for (var index = 0; index < _pages.length; index++) {
        _pages[index].filter = filter;
        _reprocess(index);
      }
    });
  }

  void _autoCropAll() {
    setState(() {
      for (var index = 0; index < _pages.length; index++) {
        _pages[index].autoCrop = true;
        _reprocess(index);
      }
    });
  }

  Future<void> _showCropDialog(int index) async {
    final page = _pages[index];
    var bounds = ScanProcessor.detectNormalizedCrop(page.baseBytes);
    var left = bounds.$1;
    var top = bounds.$2;
    var right = bounds.$3;
    var bottom = bounds.$4;
    final applied = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        return StatefulBuilder(
          builder: (context, setDialogState) {
            return AlertDialog(
              title: const Text('Crop page'),
              content: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    ClipRRect(
                      borderRadius: BorderRadius.circular(8),
                      child: Image.memory(
                        page.displayBytes,
                        height: 220,
                        fit: BoxFit.contain,
                      ),
                    ),
                    const SizedBox(height: 12),
                    _cropSlider(
                      'Left',
                      left,
                      (value) => setDialogState(() {
                        left = value.clamp(0.0, right - 0.05);
                      }),
                    ),
                    _cropSlider(
                      'Top',
                      top,
                      (value) => setDialogState(() {
                        top = value.clamp(0.0, bottom - 0.05);
                      }),
                    ),
                    _cropSlider(
                      'Right',
                      right,
                      (value) => setDialogState(() {
                        right = value.clamp(left + 0.05, 1.0);
                      }),
                    ),
                    _cropSlider(
                      'Bottom',
                      bottom,
                      (value) => setDialogState(() {
                        bottom = value.clamp(top + 0.05, 1.0);
                      }),
                    ),
                  ],
                ),
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.of(dialogContext).pop(false),
                  child: const Text('Cancel'),
                ),
                FilledButton(
                  onPressed: () => Navigator.of(dialogContext).pop(true),
                  child: const Text('Apply crop'),
                ),
              ],
            );
          },
        );
      },
    );
    if (applied == true && mounted) {
      setState(() {
        page.baseBytes = ScanProcessor.cropNormalized(
          page.baseBytes,
          left: left,
          top: top,
          right: right,
          bottom: bottom,
        );
        page.autoCrop = false;
        _reprocess(index);
      });
    }
  }

  Widget _cropSlider(
    String label,
    double value,
    ValueChanged<double> onChanged,
  ) {
    return Row(
      children: [
        SizedBox(width: 52, child: Text(label)),
        Expanded(
          child: Slider(
            value: value.clamp(0.0, 1.0),
            divisions: 20,
            label: '${(value * 100).round()}%',
            onChanged: onChanged,
          ),
        ),
        SizedBox(
          width: 42,
          child: Text('${(value * 100).round()}%', textAlign: TextAlign.end),
        ),
      ],
    );
  }

  Future<void> _showPerspectiveDialog(int index) async {
    final page = _pages[index];
    final initial =
        ScanProcessor.detectNormalizedQuad(page.baseBytes) ??
        ScanQuad.fullFrame;
    final quad = await showDialog<ScanQuad>(
      context: context,
      builder: (_) =>
          _PerspectiveDialog(imageBytes: page.baseBytes, initial: initial),
    );
    if (quad == null || !mounted) return;
    setState(() => _busy = true);
    try {
      final warped = ScanProcessor.warpPerspective(page.baseBytes, quad);
      if (!mounted) return;
      setState(() {
        page.baseBytes = warped;
        page.autoCrop = false;
        _reprocess(index);
        _status = 'Perspective flattened for page ${index + 1}.';
      });
    } catch (error) {
      _snack('Could not flatten perspective: $error');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _showSplitSpreadDialog(int index) async {
    var gutter = 0.5;
    final page = _pages[index];
    final ratio = await showDialog<double>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          title: const Text('Split book spread'),
          content: SizedBox(
            width: 320,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  'Drag to align the gutter, then split into two pages.',
                  style: Theme.of(context).textTheme.bodySmall,
                ),
                const SizedBox(height: 12),
                ClipRRect(
                  borderRadius: BorderRadius.circular(8),
                  child: Image.memory(
                    page.displayBytes,
                    height: 200,
                    fit: BoxFit.contain,
                  ),
                ),
                const SizedBox(height: 12),
                Text('Gutter position: ${(gutter * 100).round()}%'),
                Slider(
                  value: gutter,
                  min: 0.25,
                  max: 0.75,
                  divisions: 50,
                  onChanged: (value) => setDialogState(() => gutter = value),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: () => Navigator.of(dialogContext).pop(gutter),
              child: const Text('Split into 2 pages'),
            ),
          ],
        ),
      ),
    );
    if (ratio == null || !mounted) return;
    setState(() => _busy = true);
    try {
      final parts = ScanProcessor.splitBookSpread(
        page.baseBytes,
        gutter: ratio,
      );
      final left = ScanPageItem(
        baseBytes: parts.$1,
        filter: page.filter,
        autoCrop: false,
      );
      final right = ScanPageItem(
        baseBytes: parts.$2,
        filter: page.filter,
        autoCrop: false,
      );
      left.displayBytes = ScanProcessor.process(
        left.baseBytes,
        filter: left.filter,
        autoCrop: false,
      );
      right.displayBytes = ScanProcessor.process(
        right.baseBytes,
        filter: right.filter,
        autoCrop: false,
      );
      if (!mounted) return;
      setState(() {
        _pages[index] = left;
        _pages.insert(index + 1, right);
        _status = 'Split page ${index + 1} into two pages.';
      });
      _snack('Split page ${index + 1} into two pages.');
    } catch (error) {
      _snack('Could not split spread: $error');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _showMergeIdCardDialog() async {
    if (_pages.length < 2) {
      _snack('Capture or import at least two pages (front and back).');
      return;
    }
    var front = 0;
    var back = 1;
    final selected = await showDialog<List<int>>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          title: const Text('Merge ID card sides'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text(
                'Choose the front and back captures to combine on one sheet.',
              ),
              const SizedBox(height: 12),
              DropdownButtonFormField<int>(
                initialValue: front,
                decoration: const InputDecoration(
                  labelText: 'Front page',
                  border: OutlineInputBorder(),
                ),
                items: [
                  for (var i = 0; i < _pages.length; i++)
                    DropdownMenuItem(value: i, child: Text('Page ${i + 1}')),
                ],
                onChanged: (value) =>
                    setDialogState(() => front = value ?? front),
              ),
              const SizedBox(height: 12),
              DropdownButtonFormField<int>(
                initialValue: back,
                decoration: const InputDecoration(
                  labelText: 'Back page',
                  border: OutlineInputBorder(),
                ),
                items: [
                  for (var i = 0; i < _pages.length; i++)
                    DropdownMenuItem(value: i, child: Text('Page ${i + 1}')),
                ],
                onChanged: (value) =>
                    setDialogState(() => back = value ?? back),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: front == back
                  ? null
                  : () => Navigator.of(dialogContext).pop([front, back]),
              child: const Text('Merge sides'),
            ),
          ],
        ),
      ),
    );
    if (selected == null || !mounted) return;
    final frontIndex = selected[0];
    final backIndex = selected[1];
    setState(() => _busy = true);
    try {
      final frontPage = _pages[frontIndex];
      final backPage = _pages[backIndex];
      final merged = ScanProcessor.mergeIdCardSides(
        frontPage.baseBytes,
        backPage.baseBytes,
      );
      final item = ScanPageItem(
        baseBytes: merged,
        filter: frontPage.filter,
        autoCrop: false,
      );
      item.displayBytes = ScanProcessor.process(
        item.baseBytes,
        filter: item.filter,
        autoCrop: false,
      );
      if (!mounted) return;
      final low = frontIndex < backIndex ? frontIndex : backIndex;
      final high = frontIndex < backIndex ? backIndex : frontIndex;
      setState(() {
        _pages.removeAt(high);
        _pages.removeAt(low);
        _pages.insert(low, item);
        _status = 'Merged ID card front and back.';
      });
      _snack('Merged ID card front and back onto one page.');
    } catch (error) {
      _snack('Could not merge ID card pages: $error');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _detectBarcodes(int index) async {
    if (_busy) return;
    setState(() => _busy = true);
    final tempDir = await getTemporaryDirectory();
    final file = File(
      '${tempDir.path}/dexor_barcode_${DateTime.now().microsecondsSinceEpoch}.jpg',
    );
    final controller = MobileScannerController(autoStart: false);
    try {
      await file.writeAsBytes(_pages[index].displayBytes, flush: true);
      final capture = await controller.analyzeImage(file.path);
      final barcodes = capture?.barcodes ?? const <Barcode>[];
      if (!mounted) return;
      final lines = <String>[];
      for (final barcode in barcodes) {
        final value = (barcode.rawValue ?? barcode.displayValue ?? '').trim();
        if (value.isEmpty) continue;
        lines.add('${barcode.format.name}: $value');
      }
      if (lines.isEmpty) {
        _snack('No QR code or barcode found on page ${index + 1}.');
        return;
      }
      final output = lines.join('\n');
      await showDialog<void>(
        context: context,
        builder: (dialogContext) => AlertDialog(
          title: const Text('QR / barcode result'),
          content: SizedBox(
            width: double.maxFinite,
            child: SingleChildScrollView(child: SelectableText(output)),
          ),
          actions: [
            TextButton.icon(
              onPressed: () {
                Clipboard.setData(ClipboardData(text: output));
                Navigator.of(dialogContext).pop();
                _snack('Barcode text copied.');
              },
              icon: const Icon(Icons.copy),
              label: const Text('Copy'),
            ),
            FilledButton(
              onPressed: () => Navigator.of(dialogContext).pop(),
              child: const Text('Close'),
            ),
          ],
        ),
      );
    } catch (error) {
      _snack('Barcode scan failed: $error');
    } finally {
      if (await file.exists()) await file.delete();
      await controller.dispose();
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _ocrPage(int index) async {
    if (_busy) return;
    setState(() => _busy = true);
    try {
      final page = _pages[index];
      final text = await _pdf.ocrImage(
        PdfPickedFile(
          name: 'scan_page_${index + 1}.jpg',
          bytes: page.displayBytes,
        ),
        script: _ocrScript,
      );
      if (!mounted) return;
      setState(() {
        page.ocrText = text;
        _status = text.trim().isEmpty
            ? 'No text recognized on page ${index + 1}.'
            : 'Recognized text on page ${index + 1}.';
      });
    } catch (error) {
      _snack('OCR failed: $error');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _ocrAll() async {
    if (_pages.isEmpty || _busy) return;
    setState(() => _busy = true);
    try {
      final buffer = StringBuffer();
      for (var index = 0; index < _pages.length; index++) {
        final page = _pages[index];
        final text = await _pdf.ocrImage(
          PdfPickedFile(
            name: 'scan_page_${index + 1}.jpg',
            bytes: page.displayBytes,
          ),
          script: _ocrScript,
        );
        if (!mounted) return;
        setState(() => page.ocrText = text);
        buffer.writeln('--- Page ${index + 1} ---');
        buffer.writeln(text.trim());
        buffer.writeln();
      }
      final combined = buffer.toString().trim();
      if (!mounted) return;
      setState(() => _status = 'OCR finished for ${_pages.length} page(s).');
      await showDialog<void>(
        context: context,
        builder: (dialogContext) => AlertDialog(
          title: const Text('Recognized text'),
          content: SizedBox(
            width: double.maxFinite,
            child: SingleChildScrollView(
              child: SelectableText(
                combined.isEmpty ? 'No text recognized.' : combined,
              ),
            ),
          ),
          actions: [
            TextButton.icon(
              onPressed: combined.isEmpty
                  ? null
                  : () {
                      Clipboard.setData(ClipboardData(text: combined));
                      Navigator.of(dialogContext).pop();
                      _snack('Recognized text copied.');
                    },
              icon: const Icon(Icons.copy),
              label: const Text('Copy'),
            ),
            FilledButton(
              onPressed: () => Navigator.of(dialogContext).pop(),
              child: const Text('Close'),
            ),
          ],
        ),
      );
    } catch (error) {
      _snack('OCR failed: $error');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _exportPdf() async {
    if (_pages.isEmpty || _busy) return;
    setState(() => _busy = true);
    try {
      final files = <PdfPickedFile>[
        for (var index = 0; index < _pages.length; index++)
          PdfPickedFile(
            name: 'scan_page_${index + 1}.jpg',
            bytes: _pages[index].displayBytes,
          ),
      ];
      final result = await _pdf.imagesToPdf(
        files,
        pageSize: _pageSize,
        jpegQuality: _jpegQuality,
      );
      if (!mounted) return;
      await _handleResult(result);
    } catch (error) {
      _snack('Could not create PDF: $error');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _exportImages() async {
    if (_pages.isEmpty || _busy) return;
    setState(() => _busy = true);
    try {
      final files = <PdfPickedFile>[
        for (var index = 0; index < _pages.length; index++)
          PdfPickedFile(
            name: 'scan_page_${index + 1}.jpg',
            bytes: _pages[index].displayBytes,
          ),
      ];
      final result = await _pdf.imagesToZip(files, operation: 'scan_pages');
      if (!mounted) return;
      await _handleResult(result);
    } catch (error) {
      _snack('Could not save images: $error');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _exportSearchablePdf() async {
    if (_pages.isEmpty || _busy) return;
    setState(() {
      _busy = true;
      _status = 'Recognizing text for searchable PDF…';
    });
    try {
      final files = <PdfPickedFile>[
        for (var index = 0; index < _pages.length; index++)
          PdfPickedFile(
            name: 'scan_page_${index + 1}.jpg',
            bytes: _pages[index].displayBytes,
          ),
      ];
      final result = await _pdf.ocrImagesToSearchablePdf(
        files,
        pageSize: _pageSize,
        jpegQuality: _jpegQuality,
        script: _ocrScript,
      );
      if (!mounted) return;
      setState(() => _status = result.message ?? 'Searchable PDF ready.');
      await _handleResult(result);
    } catch (error) {
      _snack('Could not create searchable PDF: $error');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _handleResult(PdfOperationResult result) async {
    if (widget.returnResultOnExport) {
      Navigator.of(context).pop(result);
      return;
    }
    setState(() => _status = result.message ?? 'Scan export ready.');
    await showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      builder: (sheetContext) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                result.saveName,
                style: Theme.of(sheetContext).textTheme.titleMedium,
              ),
              const SizedBox(height: 4),
              Text(
                '${(result.bytes.lengthInBytes / 1024).toStringAsFixed(1)} KB',
              ),
              const SizedBox(height: 16),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  if (result.format == PdfOutputFormat.pdf)
                    FilledButton.icon(
                      onPressed: () => _files.printResult(result),
                      icon: const Icon(Icons.print_outlined),
                      label: const Text('Print'),
                    ),
                  FilledButton.icon(
                    onPressed: () => _files.saveResult(result),
                    icon: const Icon(Icons.save_alt),
                    label: const Text('Save'),
                  ),
                  FilledButton.tonalIcon(
                    onPressed: () => _files.shareResult(result),
                    icon: const Icon(Icons.ios_share),
                    label: const Text('Share'),
                  ),
                  FilledButton.tonalIcon(
                    onPressed: () => _files.openResult(result),
                    icon: const Icon(Icons.open_in_new),
                    label: const Text('Open'),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _snack(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text(message)));
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(
        title: const Text('Scan to PDF'),
        actions: [
          if (_showReview)
            TextButton.icon(
              onPressed: _busy
                  ? null
                  : () => setState(() => _showReview = false),
              icon: const Icon(Icons.camera_alt_outlined),
              label: const Text('Camera'),
            )
          else ...[
            IconButton(
              tooltip: _flashOn ? 'Flash off' : 'Flash on',
              onPressed: _controller == null ? null : _toggleFlash,
              icon: Icon(_flashOn ? Icons.flash_on : Icons.flash_off),
            ),
            IconButton(
              tooltip: 'Switch camera',
              onPressed: _cameras.length < 2 ? null : _switchCamera,
              icon: const Icon(Icons.flip_camera_ios_outlined),
            ),
          ],
        ],
      ),
      body: SafeArea(
        child: Column(
          children: [
            if (_busy || _capturing)
              LinearProgressIndicator(color: theme.colorScheme.primary),
            Expanded(
              child: _showReview
                  ? _buildReviewView(context)
                  : _buildCameraView(context),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildCameraView(BuildContext context) {
    final theme = Theme.of(context);
    final controller = _controller;
    final cameraReady = controller != null && controller.value.isInitialized;
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(12, 10, 12, 6),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  children: [
                    for (final mode in ScanMode.values)
                      Padding(
                        padding: const EdgeInsets.only(right: 8),
                        child: ChoiceChip(
                          label: Text(mode.label),
                          selected: _mode == mode,
                          onSelected: _busy ? null : (_) => _setMode(mode),
                        ),
                      ),
                  ],
                ),
              ),
              const SizedBox(height: 4),
              Text(
                '${_mode.hint} · ${_filter.label}',
                style: theme.textTheme.bodySmall,
              ),
            ],
          ),
        ),
        Expanded(
          child: Container(
            margin: const EdgeInsets.symmetric(horizontal: 12),
            decoration: BoxDecoration(
              color: Colors.black,
              borderRadius: BorderRadius.circular(16),
            ),
            clipBehavior: Clip.antiAlias,
            child: cameraReady
                ? Stack(
                    fit: StackFit.expand,
                    children: [
                      CameraPreview(controller),
                      IgnorePointer(
                        child: CustomPaint(
                          painter: _ScannerOverlayPainter(
                            color: theme.colorScheme.primary,
                          ),
                        ),
                      ),
                      if (_capturing)
                        const Center(child: CircularProgressIndicator()),
                    ],
                  )
                : _cameraFallback(context),
          ),
        ),
        const SizedBox(height: 10),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [
                FilterChip(
                  avatar: Icon(
                    _autoCrop ? Icons.crop_free : Icons.crop_original,
                    size: 18,
                  ),
                  label: const Text('Auto crop'),
                  selected: _autoCrop,
                  onSelected: _busy
                      ? null
                      : (value) => setState(() => _autoCrop = value),
                ),
                const SizedBox(width: 8),
                FilterChip(
                  avatar: const Icon(Icons.transform, size: 18),
                  label: const Text('Auto flatten'),
                  selected: _autoPerspective,
                  onSelected: _busy
                      ? null
                      : (value) => setState(() => _autoPerspective = value),
                ),
                const SizedBox(width: 8),
                for (final filter in ScanFilter.values)
                  Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: ChoiceChip(
                      label: Text(filter.label),
                      selected: _filter == filter,
                      onSelected: _busy
                          ? null
                          : (_) => setState(() {
                              _filter = filter;
                            }),
                    ),
                  ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 10),
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 0, 20, 16),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              IconButton.filledTonal(
                tooltip: 'Import from gallery',
                onPressed: _busy || _capturing ? null : _importImages,
                icon: const Icon(Icons.photo_library_outlined),
              ),
              SizedBox(
                width: 78,
                height: 78,
                child: FilledButton(
                  onPressed: cameraReady && !_busy && !_capturing
                      ? _capture
                      : null,
                  style: FilledButton.styleFrom(
                    shape: const CircleBorder(),
                    padding: EdgeInsets.zero,
                  ),
                  child: Icon(
                    Icons.camera_alt,
                    size: 34,
                    color: cameraReady
                        ? theme.colorScheme.onPrimary
                        : theme.colorScheme.outline,
                  ),
                ),
              ),
              Badge(
                isLabelVisible: _pages.isNotEmpty,
                label: Text('${_pages.length}'),
                child: IconButton.filledTonal(
                  tooltip: 'Review pages',
                  onPressed: _busy || _capturing
                      ? null
                      : () {
                          if (_pages.isEmpty) {
                            _snack('Capture or import a page first.');
                          } else {
                            setState(() => _showReview = true);
                          }
                        },
                  icon: const Icon(Icons.collections_outlined),
                ),
              ),
            ],
          ),
        ),
        if (_status.isNotEmpty && !_showReview)
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: Text(_status, style: theme.textTheme.bodySmall),
          ),
      ],
    );
  }

  Widget _cameraFallback(BuildContext context) {
    final theme = Theme.of(context);
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              _initializingCamera
                  ? Icons.camera_alt_outlined
                  : Icons.no_photography_outlined,
              size: 56,
              color: Colors.white70,
            ),
            const SizedBox(height: 12),
            Text(
              _initializingCamera
                  ? 'Starting camera…'
                  : 'Camera unavailable on this device.',
              textAlign: TextAlign.center,
              style: theme.textTheme.titleMedium?.copyWith(color: Colors.white),
            ),
            if (!_initializingCamera) ...[
              const SizedBox(height: 8),
              Text(
                _cameraError ?? 'Use gallery import to add pages.',
                textAlign: TextAlign.center,
                style: theme.textTheme.bodySmall?.copyWith(
                  color: Colors.white70,
                ),
              ),
              const SizedBox(height: 16),
              FilledButton.icon(
                onPressed: _busy ? null : _importImages,
                icon: const Icon(Icons.photo_library_outlined),
                label: const Text('Import document images'),
              ),
              const SizedBox(height: 8),
              TextButton.icon(
                onPressed: _busy ? null : _initCamera,
                icon: const Icon(Icons.refresh),
                label: const Text('Retry camera'),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildReviewView(BuildContext context) {
    final theme = Theme.of(context);
    if (_pages.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                Icons.document_scanner_outlined,
                size: 56,
                color: theme.colorScheme.primary,
              ),
              const SizedBox(height: 12),
              const Text('No scanned pages yet.'),
              const SizedBox(height: 12),
              FilledButton.icon(
                onPressed: _busy ? null : _importImages,
                icon: const Icon(Icons.photo_library_outlined),
                label: const Text('Import images'),
              ),
            ],
          ),
        ),
      );
    }
    return Column(
      children: [
        Expanded(
          child: ListView(
            padding: const EdgeInsets.all(12),
            children: [
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(12),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Export settings',
                        style: theme.textTheme.titleSmall?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 10),
                      DropdownButtonFormField<PdfScanPageSize>(
                        initialValue: _pageSize,
                        decoration: const InputDecoration(
                          labelText: 'PDF page size',
                          border: OutlineInputBorder(),
                        ),
                        items: const [
                          DropdownMenuItem(
                            value: PdfScanPageSize.a4,
                            child: Text('A4'),
                          ),
                          DropdownMenuItem(
                            value: PdfScanPageSize.letter,
                            child: Text('US Letter'),
                          ),
                          DropdownMenuItem(
                            value: PdfScanPageSize.fitImage,
                            child: Text('Fit to image'),
                          ),
                        ],
                        onChanged: (value) => setState(
                          () => _pageSize = value ?? PdfScanPageSize.a4,
                        ),
                      ),
                      const SizedBox(height: 12),
                      DropdownButtonFormField<PdfOcrScript>(
                        initialValue: _ocrScript,
                        decoration: const InputDecoration(
                          labelText: 'OCR script / language',
                          border: OutlineInputBorder(),
                        ),
                        items: [
                          for (final script in PdfOcrScript.values)
                            DropdownMenuItem(
                              value: script,
                              child: Text(script.label),
                            ),
                        ],
                        onChanged: (value) => setState(
                          () => _ocrScript = value ?? PdfOcrScript.latin,
                        ),
                      ),
                      const SizedBox(height: 12),
                      Text('JPEG quality: $_jpegQuality%'),
                      Slider(
                        value: _jpegQuality.toDouble(),
                        min: 55,
                        max: 98,
                        divisions: 43,
                        label: '$_jpegQuality%',
                        onChanged: (value) =>
                            setState(() => _jpegQuality = value.round()),
                      ),
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        children: [
                          const Text('Apply filter to all:'),
                          DropdownButton<ScanFilter>(
                            value: _filter,
                            onChanged: (value) {
                              if (value != null) _applyFilterAll(value);
                            },
                            items: [
                              for (final filter in ScanFilter.values)
                                DropdownMenuItem(
                                  value: filter,
                                  child: Text(filter.label),
                                ),
                            ],
                          ),
                          OutlinedButton.icon(
                            onPressed: _busy ? null : _autoCropAll,
                            icon: const Icon(Icons.crop_free),
                            label: const Text('Auto-crop all'),
                          ),
                          OutlinedButton.icon(
                            onPressed: _busy ? null : _importImages,
                            icon: const Icon(
                              Icons.add_photo_alternate_outlined,
                            ),
                            label: const Text('Add images'),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 8),
              for (var index = 0; index < _pages.length; index++)
                _buildPageCard(context, index),
            ],
          ),
        ),
        SafeArea(
          top: false,
          child: Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: theme.colorScheme.surface,
              border: Border(
                top: BorderSide(color: theme.colorScheme.outlineVariant),
              ),
            ),
            child: Wrap(
              spacing: 8,
              runSpacing: 8,
              alignment: WrapAlignment.center,
              children: [
                FilledButton.icon(
                  onPressed: _busy ? null : _exportPdf,
                  icon: const Icon(Icons.picture_as_pdf_outlined),
                  label: Text('Create PDF (${_pages.length})'),
                ),
                FilledButton.tonalIcon(
                  onPressed: _busy ? null : _exportSearchablePdf,
                  icon: const Icon(Icons.find_in_page_outlined),
                  label: const Text('Searchable PDF'),
                ),
                FilledButton.tonalIcon(
                  onPressed: _busy ? null : _exportImages,
                  icon: const Icon(Icons.image_outlined),
                  label: const Text('Save JPGs'),
                ),
                FilledButton.tonalIcon(
                  onPressed: _busy ? null : _showMergeIdCardDialog,
                  icon: const Icon(Icons.badge_outlined),
                  label: const Text('ID card merge'),
                ),
                OutlinedButton.icon(
                  onPressed: _busy ? null : _ocrAll,
                  icon: const Icon(Icons.text_snippet_outlined),
                  label: const Text('OCR all'),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildPageCard(BuildContext context, int index) {
    final theme = Theme.of(context);
    final page = _pages[index];
    return Card(
      margin: const EdgeInsets.only(bottom: 10),
      child: Padding(
        padding: const EdgeInsets.all(10),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                ClipRRect(
                  borderRadius: BorderRadius.circular(8),
                  child: Image.memory(
                    page.displayBytes,
                    width: 108,
                    height: 140,
                    fit: BoxFit.cover,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              'Page ${index + 1}',
                              style: theme.textTheme.titleSmall?.copyWith(
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                          IconButton(
                            tooltip: 'Move up',
                            visualDensity: VisualDensity.compact,
                            onPressed: index == 0 || _busy
                                ? null
                                : () => _movePage(index, -1),
                            icon: const Icon(Icons.arrow_upward, size: 18),
                          ),
                          IconButton(
                            tooltip: 'Move down',
                            visualDensity: VisualDensity.compact,
                            onPressed: index == _pages.length - 1 || _busy
                                ? null
                                : () => _movePage(index, 1),
                            icon: const Icon(Icons.arrow_downward, size: 18),
                          ),
                          IconButton(
                            tooltip: 'Delete page',
                            visualDensity: VisualDensity.compact,
                            onPressed: _busy ? null : () => _removePage(index),
                            icon: const Icon(Icons.delete_outline, size: 18),
                          ),
                        ],
                      ),
                      DropdownButton<ScanFilter>(
                        value: page.filter,
                        isExpanded: true,
                        isDense: true,
                        onChanged: _busy
                            ? null
                            : (value) {
                                if (value != null) {
                                  _setPageFilter(index, value);
                                }
                              },
                        items: [
                          for (final filter in ScanFilter.values)
                            DropdownMenuItem(
                              value: filter,
                              child: Text(filter.label),
                            ),
                        ],
                      ),
                      const SizedBox(height: 6),
                      Wrap(
                        spacing: 4,
                        runSpacing: 4,
                        children: [
                          FilterChip(
                            label: const Text('Auto crop'),
                            selected: page.autoCrop,
                            onSelected: _busy
                                ? null
                                : (value) => _setPageAutoCrop(index, value),
                          ),
                          IconButton.outlined(
                            tooltip: 'Flatten perspective',
                            onPressed: _busy
                                ? null
                                : () => _showPerspectiveDialog(index),
                            icon: const Icon(Icons.transform, size: 18),
                          ),
                          IconButton.outlined(
                            tooltip: 'Split book spread',
                            onPressed: _busy
                                ? null
                                : () => _showSplitSpreadDialog(index),
                            icon: const Icon(
                              Icons.menu_book_outlined,
                              size: 18,
                            ),
                          ),
                          IconButton.outlined(
                            tooltip: 'Rotate left',
                            onPressed: _busy
                                ? null
                                : () => _rotatePage(index, quarterTurns: 3),
                            icon: const Icon(Icons.rotate_left, size: 18),
                          ),
                          IconButton.outlined(
                            tooltip: 'Rotate right',
                            onPressed: _busy
                                ? null
                                : () => _rotatePage(index, quarterTurns: 1),
                            icon: const Icon(Icons.rotate_right, size: 18),
                          ),
                          IconButton.outlined(
                            tooltip: 'Crop',
                            onPressed: _busy
                                ? null
                                : () => _showCropDialog(index),
                            icon: const Icon(Icons.crop, size: 18),
                          ),
                          IconButton.outlined(
                            tooltip: 'Recognize text',
                            onPressed: _busy ? null : () => _ocrPage(index),
                            icon: const Icon(
                              Icons.text_fields_outlined,
                              size: 18,
                            ),
                          ),
                          IconButton.outlined(
                            tooltip: 'Detect QR / barcode',
                            onPressed: _busy
                                ? null
                                : () => _detectBarcodes(index),
                            icon: const Icon(Icons.qr_code_scanner, size: 18),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ],
            ),
            if (page.ocrText != null) ...[
              const SizedBox(height: 8),
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: theme.colorScheme.surfaceContainerHighest,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  page.ocrText!.trim().isEmpty
                      ? 'No text recognized.'
                      : page.ocrText!.trim(),
                  style: theme.textTheme.bodySmall,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _PerspectiveDialog extends StatefulWidget {
  const _PerspectiveDialog({required this.imageBytes, required this.initial});

  final Uint8List imageBytes;
  final ScanQuad initial;

  @override
  State<_PerspectiveDialog> createState() => _PerspectiveDialogState();
}

class _PerspectiveDialogState extends State<_PerspectiveDialog> {
  late ScanQuad _quad = widget.initial;
  double? _aspectRatio;

  @override
  void initState() {
    super.initState();
    final dims = ScanProcessor.imageDimensions(widget.imageBytes);
    if (dims != null && dims.$1 > 0 && dims.$2 > 0) {
      _aspectRatio = dims.$1 / dims.$2;
    } else {
      _aspectRatio = 1;
    }
  }

  void _moveCorner(int index, Offset delta, Size boxSize) {
    if (boxSize.width <= 0 || boxSize.height <= 0) return;
    final point = _quad.points[index];
    final moved = Offset(
      (point.dx + delta.dx / boxSize.width).clamp(0.0, 1.0),
      (point.dy + delta.dy / boxSize.height).clamp(0.0, 1.0),
    );
    setState(() {
      _quad = switch (index) {
        0 => _quad.copyWith(topLeft: moved),
        1 => _quad.copyWith(topRight: moved),
        2 => _quad.copyWith(bottomRight: moved),
        _ => _quad.copyWith(bottomLeft: moved),
      };
    });
  }

  void _autoDetect() {
    setState(() {
      _quad =
          ScanProcessor.detectNormalizedQuad(widget.imageBytes) ??
          ScanQuad.fullFrame;
    });
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return AlertDialog(
      title: const Text('Flatten perspective'),
      content: SizedBox(
        width: 320,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              'Drag the four corners to match the document edges.',
              style: theme.textTheme.bodySmall,
            ),
            const SizedBox(height: 12),
            ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 320, maxHeight: 340),
              child: AspectRatio(
                aspectRatio: _aspectRatio ?? 1,
                child: LayoutBuilder(
                  builder: (context, constraints) {
                    final size = Size(
                      constraints.maxWidth,
                      constraints.maxHeight,
                    );
                    final points = _quad.points;
                    return Stack(
                      clipBehavior: Clip.none,
                      children: [
                        Positioned.fill(
                          child: ClipRRect(
                            borderRadius: BorderRadius.circular(8),
                            child: Image.memory(
                              widget.imageBytes,
                              fit: BoxFit.fill,
                              gaplessPlayback: true,
                            ),
                          ),
                        ),
                        Positioned.fill(
                          child: IgnorePointer(
                            child: CustomPaint(
                              painter: _PerspectiveOverlayPainter(_quad),
                            ),
                          ),
                        ),
                        for (var index = 0; index < points.length; index++)
                          Positioned(
                            left: points[index].dx * size.width - 14,
                            top: points[index].dy * size.height - 14,
                            child: GestureDetector(
                              onPanUpdate: (details) =>
                                  _moveCorner(index, details.delta, size),
                              child: Container(
                                width: 28,
                                height: 28,
                                decoration: BoxDecoration(
                                  color: theme.colorScheme.primary,
                                  shape: BoxShape.circle,
                                  border: Border.all(
                                    color: theme.colorScheme.onPrimary,
                                    width: 2,
                                  ),
                                  boxShadow: const [
                                    BoxShadow(
                                      blurRadius: 4,
                                      color: Colors.black38,
                                    ),
                                  ],
                                ),
                                child: Icon(
                                  Icons.open_with,
                                  size: 14,
                                  color: theme.colorScheme.onPrimary,
                                ),
                              ),
                            ),
                          ),
                      ],
                    );
                  },
                ),
              ),
            ),
            const SizedBox(height: 12),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                OutlinedButton.icon(
                  onPressed: _autoDetect,
                  icon: const Icon(Icons.auto_fix_high, size: 18),
                  label: const Text('Auto detect'),
                ),
                OutlinedButton.icon(
                  onPressed: () => setState(() => _quad = ScanQuad.fullFrame),
                  icon: const Icon(Icons.crop_free, size: 18),
                  label: const Text('Reset'),
                ),
              ],
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Cancel'),
        ),
        FilledButton(
          onPressed: () => Navigator.of(context).pop(_quad),
          child: const Text('Apply flatten'),
        ),
      ],
    );
  }
}

class _PerspectiveOverlayPainter extends CustomPainter {
  const _PerspectiveOverlayPainter(this.quad);

  final ScanQuad quad;

  @override
  void paint(Canvas canvas, Size size) {
    final points = [
      for (final point in quad.points)
        Offset(point.dx * size.width, point.dy * size.height),
    ];
    final path = Path()..addPolygon(points, true);
    final outer = Path()
      ..addRect(Offset.zero & size)
      ..addPath(path, Offset.zero)
      ..fillType = PathFillType.evenOdd;
    canvas.drawPath(
      outer,
      Paint()..color = Colors.black.withValues(alpha: 0.38),
    );
    final line = Paint()
      ..color = Colors.white
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2;
    canvas.drawPath(path, line);
    final guide = Paint()
      ..color = Colors.white24
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1;
    canvas.drawLine(points[0], points[1], guide);
    canvas.drawLine(points[1], points[2], guide);
    canvas.drawLine(points[2], points[3], guide);
    canvas.drawLine(points[3], points[0], guide);
  }

  @override
  bool shouldRepaint(covariant _PerspectiveOverlayPainter oldDelegate) =>
      oldDelegate.quad != quad;
}

class _ScannerOverlayPainter extends CustomPainter {
  const _ScannerOverlayPainter({required this.color});

  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final overlay = Paint()..color = Colors.black.withValues(alpha: 0.22);
    final margin = size.shortestSide * 0.07;
    final rect = Rect.fromLTWH(
      margin,
      margin,
      size.width - margin * 2,
      size.height - margin * 2,
    );

    final outer = Path()
      ..addRect(Offset.zero & size)
      ..addRect(rect)
      ..fillType = PathFillType.evenOdd;
    canvas.drawPath(outer, overlay);

    final line = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3
      ..strokeCap = StrokeCap.round;
    final corner = size.shortestSide * 0.08;
    final r = rect;
    final path = Path()
      ..moveTo(r.left, r.top + corner)
      ..lineTo(r.left, r.top)
      ..lineTo(r.left + corner, r.top)
      ..moveTo(r.right - corner, r.top)
      ..lineTo(r.right, r.top)
      ..lineTo(r.right, r.top + corner)
      ..moveTo(r.right, r.bottom - corner)
      ..lineTo(r.right, r.bottom)
      ..lineTo(r.right - corner, r.bottom)
      ..moveTo(r.left + corner, r.bottom)
      ..lineTo(r.left, r.bottom)
      ..lineTo(r.left, r.bottom - corner);
    canvas.drawPath(path, line);
  }

  @override
  bool shouldRepaint(covariant _ScannerOverlayPainter oldDelegate) =>
      oldDelegate.color != color;
}
