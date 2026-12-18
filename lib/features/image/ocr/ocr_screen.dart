import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../core/services/file_service.dart';
import '../core/tools/ocr_tool.dart';

class OcrScreen extends StatefulWidget {
  const OcrScreen({super.key});

  @override
  State<OcrScreen> createState() => _OcrScreenState();
}

class _OcrScreenState extends State<OcrScreen> {
  File? _selectedFile;
  bool _isProcessing = false;
  String _recognizedText = '';
  int _blockCount = 0;

  Future<void> _pickFile() async {
    final file = await FileService.pickImage();
    if (file != null) {
      setState(() {
        _selectedFile = file;
        _recognizedText = '';
        _blockCount = 0;
      });
    }
  }

  Future<void> _recognize() async {
    if (_selectedFile == null) return;
    setState(() => _isProcessing = true);

    try {
      final result = await OcrTool.recognise(_selectedFile!);
      if (!mounted) return;
      setState(() {
        _recognizedText = result.fullText;
        _blockCount = result.blocks.length;
      });
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text('Error: $e')));
      }
    } finally {
      if (mounted) setState(() => _isProcessing = false);
    }
  }

  Future<void> _shareText() async {
    if (_selectedFile == null || _recognizedText.isEmpty) return;
    try {
      final file = await OcrTool.toTextFile(_selectedFile!);
      await FileService.share(file, subject: 'OCR text');
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text('Error: $e')));
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(title: const Text('OCR - Text Recognition')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          if (_selectedFile != null)
            Card(
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Selected File', style: theme.textTheme.labelMedium),
                    Text(_selectedFile!.path.split('/').last),
                  ],
                ),
              ),
            ),
          const SizedBox(height: 16),
          FilledButton.icon(
            onPressed: _isProcessing ? null : _pickFile,
            icon: const Icon(Icons.image),
            label: const Text('Pick Image'),
          ),
          const SizedBox(height: 16),
          FilledButton(
            onPressed: _isProcessing || _selectedFile == null
                ? null
                : _recognize,
            child: _isProcessing
                ? const SizedBox(
                    height: 20,
                    width: 20,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Text('Recognize Text'),
          ),
          if (_recognizedText.isNotEmpty) ...[
            const SizedBox(height: 24),
            Row(
              children: [
                Expanded(
                  child: Text(
                    'Recognized Text',
                    style: theme.textTheme.titleMedium,
                  ),
                ),
                IconButton(
                  tooltip: 'Copy text',
                  icon: const Icon(Icons.copy),
                  onPressed: () {
                    Clipboard.setData(ClipboardData(text: _recognizedText));
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(content: Text('Text copied!')),
                    );
                  },
                ),
                IconButton(
                  tooltip: 'Share as text file',
                  icon: const Icon(Icons.share),
                  onPressed: _shareText,
                ),
              ],
            ),
            const SizedBox(height: 8),
            Card(
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: SelectableText(_recognizedText),
              ),
            ),
            const SizedBox(height: 8),
            Text(
              '${_recognizedText.length} characters · $_blockCount text blocks',
              style: theme.textTheme.bodySmall,
            ),
          ],
        ],
      ),
    );
  }
}
