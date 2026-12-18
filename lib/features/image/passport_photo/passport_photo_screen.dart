import 'dart:io';

import 'package:flutter/material.dart';
import 'package:image/image.dart' as img;

import '../../../core/services/file_service.dart';
import '../core/tools/passport_photo_maker.dart';

class PassportPhotoScreen extends StatefulWidget {
  const PassportPhotoScreen({super.key});

  @override
  State<PassportPhotoScreen> createState() => _PassportPhotoScreenState();
}

class _PassportPhotoScreenState extends State<PassportPhotoScreen> {
  File? _selectedFile;
  File? _resultFile;
  bool _isProcessing = false;
  PassportStandard _standard = PassportStandard.standards.first;
  Color _background = Colors.white;

  static const _backgroundChoices = [
    Colors.white,
    Color(0xFFDCEBFF),
    Color(0xFFF0F0F0),
  ];

  Future<void> _pickFile() async {
    final file = await FileService.pickImage();
    if (file != null) {
      setState(() {
        _selectedFile = file;
        _resultFile = null;
      });
    }
  }

  Future<void> _makePhoto() async {
    if (_selectedFile == null) return;
    setState(() => _isProcessing = true);
    try {
      final result = await PassportPhotoMaker.makePhoto(
        inputFile: _selectedFile!,
        standard: _standard,
        backgroundColor: img.ColorRgb8(
          (_background.r * 255).round(),
          (_background.g * 255).round(),
          (_background.b * 255).round(),
        ),
      );
      if (mounted) {
        setState(() => _resultFile = result);
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text('Error: $e')));
      }
    } finally {
      if (mounted) setState(() => _isProcessing = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(title: const Text('Passport Photo Maker')),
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
          const SizedBox(height: 24),
          Text('Passport standard', style: theme.textTheme.titleMedium),
          const SizedBox(height: 8),
          DropdownButtonFormField<PassportStandard>(
            initialValue: _standard,
            isExpanded: true,
            decoration: const InputDecoration(
              border: OutlineInputBorder(),
              contentPadding: EdgeInsets.all(12),
            ),
            items: [
              for (final standard in PassportStandard.standards)
                DropdownMenuItem(
                  value: standard,
                  child: Text(
                    '${standard.country} · ${standard.name} '
                    '(${standard.widthMm}×${standard.heightMm} mm, '
                    '${standard.widthPx}×${standard.heightPx} px)',
                  ),
                ),
            ],
            onChanged: (value) {
              if (value != null) setState(() => _standard = value);
            },
          ),
          const SizedBox(height: 16),
          Text('Sheet background', style: theme.textTheme.titleSmall),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            children: [
              for (final color in _backgroundChoices)
                InkWell(
                  customBorder: const CircleBorder(),
                  onTap: () => setState(() => _background = color),
                  child: Container(
                    width: 40,
                    height: 40,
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
          FilledButton(
            onPressed: _isProcessing || _selectedFile == null
                ? null
                : _makePhoto,
            child: _isProcessing
                ? const SizedBox(
                    height: 20,
                    width: 20,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Text('Create Photo Sheet'),
          ),
          if (_resultFile != null) ...[
            const SizedBox(height: 24),
            Text('Print-ready sheet', style: theme.textTheme.titleMedium),
            const SizedBox(height: 8),
            Card(
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Image.file(
                      _resultFile!,
                      height: 320,
                      fit: BoxFit.contain,
                      errorBuilder: (_, _, _) => const SizedBox.shrink(),
                    ),
                    const SizedBox(height: 8),
                    Text(_resultFile!.path.split('/').last),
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
