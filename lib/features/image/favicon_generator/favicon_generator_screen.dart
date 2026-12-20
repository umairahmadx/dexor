import 'dart:io';

import 'package:flutter/material.dart';

import '../../../core/services/file_service.dart';
import '../core/tools/favicon_generator.dart';

class FaviconGeneratorScreen extends StatefulWidget {
  const FaviconGeneratorScreen({super.key});

  @override
  State<FaviconGeneratorScreen> createState() => _FaviconGeneratorScreenState();
}

class _FaviconGeneratorScreenState extends State<FaviconGeneratorScreen> {
  File? _selectedFile;
  File? _resultFile;
  bool _isProcessing = false;
  bool _includeIco = true;

  Future<void> _pickFile() async {
    final file = await FileService.pickImage();
    if (file == null) return;
    setState(() {
      _selectedFile = file;
      _resultFile = null;
    });
  }

  Future<void> _generate() async {
    if (_selectedFile == null) return;
    setState(() => _isProcessing = true);
    try {
      final result = await FaviconGenerator.generateFile(
        _selectedFile!,
        includeIco: _includeIco,
      );
      if (!mounted) return;
      setState(() => _resultFile = result);
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Saved: ${result.path}')));
    } catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text('Error: $error')));
      }
    } finally {
      if (mounted) setState(() => _isProcessing = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final resultKB = _resultFile == null
        ? null
        : (_resultFile!.lengthSync() / 1024).toStringAsFixed(1);
    return Scaffold(
      appBar: AppBar(title: const Text('Favicon Generator')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          if (_selectedFile != null)
            Card(
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text('Selected File', style: theme.textTheme.labelMedium),
                    Text(_selectedFile!.path.split('/').last),
                    const SizedBox(height: 8),
                    Image.file(
                      _selectedFile!,
                      height: 160,
                      fit: BoxFit.contain,
                      errorBuilder: (_, _, _) => const SizedBox.shrink(),
                    ),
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
          const SizedBox(height: 24),
          Text('Icon Sizes', style: theme.textTheme.titleMedium),
          const SizedBox(height: 8),
          Text(
            'Generates PNG icons at 16, 32, 48, 64, 128, 180, 192, 256, and 512 px, plus favicon.ico and site.webmanifest in a ZIP.',
            style: theme.textTheme.bodySmall,
          ),
          CheckboxListTile(
            value: _includeIco,
            onChanged: (value) => setState(() => _includeIco = value ?? true),
            title: const Text('Include favicon.ico'),
            contentPadding: EdgeInsets.zero,
          ),
          const SizedBox(height: 16),
          FilledButton(
            onPressed: _isProcessing || _selectedFile == null
                ? null
                : _generate,
            child: _isProcessing
                ? const SizedBox(
                    height: 20,
                    width: 20,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Text('Generate Icon ZIP'),
          ),
          if (_resultFile != null) ...[
            const SizedBox(height: 24),
            Text('Result', style: theme.textTheme.titleMedium),
            const SizedBox(height: 8),
            Card(
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text(_resultFile!.path.split('/').last),
                    if (resultKB != null)
                      Text('$resultKB KB', style: theme.textTheme.bodySmall),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 8,
                      children: [
                        FilledButton.tonalIcon(
                          onPressed: () => FileService.share(_resultFile!),
                          icon: const Icon(Icons.share),
                          label: const Text('Share'),
                        ),
                        FilledButton.tonalIcon(
                          onPressed: () => FileService.open(_resultFile!),
                          icon: const Icon(Icons.open_in_new),
                          label: const Text('Open'),
                        ),
                      ],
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
