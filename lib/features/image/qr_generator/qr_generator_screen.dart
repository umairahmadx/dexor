import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../core/services/file_service.dart';
import '../core/tools/qr_generator.dart';
import '../core/tools/qr_scanner.dart';

class QrGeneratorScreen extends StatefulWidget {
  const QrGeneratorScreen({super.key});

  @override
  State<QrGeneratorScreen> createState() => _QrGeneratorScreenState();
}

class _QrGeneratorScreenState extends State<QrGeneratorScreen> {
  final _qrWidgetKey = GlobalKey<QrGeneratorWidgetState>();
  final _dataController = TextEditingController(text: 'https://example.com');
  double _size = 280;
  Color _foreground = Colors.black;
  Color _background = Colors.white;
  File? _savedFile;
  bool _saving = false;

  static const _foregroundChoices = [
    Colors.black,
    Color(0xFF4D9FFF),
    Color(0xFF00A884),
    Color(0xFFE53935),
    Color(0xFF7B1FA2),
  ];

  static const _backgroundChoices = [
    Colors.white,
    Color(0xFFF5F5F5),
    Color(0xFFFFF8E1),
    Color(0xFFE3F2FD),
    Colors.transparent,
  ];

  @override
  void dispose() {
    _dataController.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (_dataController.text.trim().isEmpty || _saving) return;
    setState(() => _saving = true);
    try {
      final state = _qrWidgetKey.currentState;
      if (state == null) throw StateError('QR code is not ready yet.');
      final file = await state.saveToFile();
      if (mounted) {
        setState(() => _savedFile = file);
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text('QR saved: ${file.path}')));
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text('Error: $e')));
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Future<void> _scan() async {
    String? scanned;
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => QrScannerScreen(
          onDetected: (value, format) {
            scanned = value;
          },
        ),
      ),
    );
    if (!mounted || scanned == null) return;
    final value = scanned!;
    await showDialog<void>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Scanned result'),
        content: SingleChildScrollView(child: SelectableText(value)),
        actions: [
          TextButton.icon(
            onPressed: () {
              Clipboard.setData(ClipboardData(text: value));
              Navigator.of(dialogContext).pop();
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(content: Text('Scanned value copied!')),
              );
            },
            icon: const Icon(Icons.copy),
            label: const Text('Copy'),
          ),
          FilledButton(
            onPressed: () {
              Navigator.of(dialogContext).pop();
              setState(() {
                _dataController.text = value;
                _savedFile = null;
              });
            },
            child: const Text('Use as QR data'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final data = _dataController.text;
    final isEmpty = data.trim().isEmpty;

    return Scaffold(
      appBar: AppBar(
        title: const Text('QR Generator'),
        actions: [
          IconButton(
            tooltip: 'Scan QR / barcode with camera',
            onPressed: _scan,
            icon: const Icon(Icons.qr_code_scanner),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text('QR Code Data', style: theme.textTheme.titleMedium),
          const SizedBox(height: 8),
          TextField(
            controller: _dataController,
            decoration: InputDecoration(
              hintText: 'Enter text or URL',
              errorText: isEmpty ? 'Enter some text or a URL.' : null,
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(8),
              ),
            ),
            onChanged: (v) {
              setState(() => _savedFile = null);
            },
            maxLines: 3,
          ),
          const SizedBox(height: 16),
          Text('Size: ${_size.round()} px', style: theme.textTheme.titleSmall),
          Slider(
            value: _size,
            min: 160,
            max: 520,
            divisions: 36,
            label: '${_size.round()} px',
            onChanged: (v) => setState(() => _size = v),
          ),
          Text('Foreground', style: theme.textTheme.titleSmall),
          const SizedBox(height: 6),
          Wrap(
            spacing: 8,
            children: [
              for (final color in _foregroundChoices)
                InkWell(
                  customBorder: const CircleBorder(),
                  onTap: () => setState(() => _foreground = color),
                  child: Container(
                    width: 36,
                    height: 36,
                    decoration: BoxDecoration(
                      color: color,
                      shape: BoxShape.circle,
                      border: Border.all(
                        color: _foreground == color
                            ? theme.colorScheme.primary
                            : theme.colorScheme.outlineVariant,
                        width: _foreground == color ? 3 : 1,
                      ),
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 12),
          Text('Background', style: theme.textTheme.titleSmall),
          const SizedBox(height: 6),
          Wrap(
            spacing: 8,
            children: [
              for (final color in _backgroundChoices)
                InkWell(
                  customBorder: const CircleBorder(),
                  onTap: () => setState(() => _background = color),
                  child: Container(
                    width: 36,
                    height: 36,
                    decoration: BoxDecoration(
                      color: color,
                      shape: BoxShape.circle,
                      border: Border.all(
                        color: _background == color
                            ? theme.colorScheme.primary
                            : theme.colorScheme.outlineVariant,
                        width: _background == color ? 3 : 1,
                      ),
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 24),
          Center(
            child: Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: _background == Colors.transparent
                    ? theme.colorScheme.surfaceContainerHighest
                    : _background,
                border: Border.all(color: theme.colorScheme.outline),
                borderRadius: BorderRadius.circular(12),
              ),
              child: isEmpty
                  ? SizedBox(
                      width: _size,
                      height: _size,
                      child: const Center(
                        child: Text('Enter data to generate a QR code'),
                      ),
                    )
                  : QrGeneratorWidget(
                      key: _qrWidgetKey,
                      data: data,
                      size: _size,
                      foreground: _foreground,
                      background: _background,
                    ),
            ),
          ),
          const SizedBox(height: 24),
          FilledButton.icon(
            onPressed: isEmpty || _saving ? null : _save,
            icon: _saving
                ? const SizedBox(
                    height: 18,
                    width: 18,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Icon(Icons.download),
            label: const Text('Save QR Code'),
          ),
          if (_savedFile != null) ...[
            const SizedBox(height: 12),
            Wrap(
              spacing: 8,
              children: [
                FilledButton.tonalIcon(
                  onPressed: () => FileService.share(_savedFile!),
                  icon: const Icon(Icons.share),
                  label: const Text('Share'),
                ),
                FilledButton.tonalIcon(
                  onPressed: () => FileService.open(_savedFile!),
                  icon: const Icon(Icons.open_in_new),
                  label: const Text('Open'),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}
