import 'dart:io';

import 'package:flutter/material.dart';

import '../../../core/services/file_service.dart';
import '../core/tools/image_splitter.dart';

class ImageSplitterScreen extends StatefulWidget {
  const ImageSplitterScreen({super.key});

  @override
  State<ImageSplitterScreen> createState() => _ImageSplitterScreenState();
}

class _ImageSplitterScreenState extends State<ImageSplitterScreen> {
  final _xCutsController = TextEditingController();
  final _yCutsController = TextEditingController();
  File? _selectedFile;
  bool _isProcessing = false;
  String _mode = 'grid';
  int _cols = 3;
  int _rows = 3;
  List<File> _tiles = const [];

  @override
  void dispose() {
    _xCutsController.dispose();
    _yCutsController.dispose();
    super.dispose();
  }

  Future<void> _pickFile() async {
    final file = await FileService.pickImage();
    if (file != null) {
      setState(() {
        _selectedFile = file;
        _tiles = const [];
      });
    }
  }

  List<int> _parseCuts(String raw) {
    return raw
        .split(',')
        .map((part) => int.tryParse(part.trim()))
        .whereType<int>()
        .toList();
  }

  Future<void> _split() async {
    if (_selectedFile == null) return;
    setState(() => _isProcessing = true);
    try {
      late final List<File> tiles;
      if (_mode == 'instagram') {
        final result = await ImageSplitter.splitInstagramGrid(_selectedFile!);
        tiles = result.tiles;
      } else if (_mode == 'custom') {
        tiles = await ImageSplitter.splitCustom(
          inputFile: _selectedFile!,
          xCuts: _parseCuts(_xCutsController.text),
          yCuts: _parseCuts(_yCutsController.text),
        );
      } else {
        final result = await ImageSplitter.splitGrid(
          inputFile: _selectedFile!,
          cols: _cols,
          rows: _rows,
        );
        tiles = result.tiles;
      }
      if (mounted) {
        setState(() => _tiles = tiles);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Created ${tiles.length} tiles.')),
        );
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
      appBar: AppBar(title: const Text('Image Splitter')),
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
          Text('Split Mode', style: theme.textTheme.titleMedium),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            children: [
              ChoiceChip(
                label: const Text('Grid'),
                selected: _mode == 'grid',
                onSelected: (_) => setState(() => _mode = 'grid'),
              ),
              ChoiceChip(
                label: const Text('Instagram 3×3'),
                selected: _mode == 'instagram',
                onSelected: (_) => setState(() => _mode = 'instagram'),
              ),
              ChoiceChip(
                label: const Text('Custom cuts'),
                selected: _mode == 'custom',
                onSelected: (_) => setState(() => _mode = 'custom'),
              ),
            ],
          ),
          const SizedBox(height: 16),
          if (_mode == 'grid') ...[
            Text('Columns: $_cols', style: theme.textTheme.titleSmall),
            Slider(
              value: _cols.toDouble(),
              min: 1,
              max: 10,
              divisions: 9,
              label: '$_cols',
              onChanged: (v) => setState(() => _cols = v.round()),
            ),
            Text('Rows: $_rows', style: theme.textTheme.titleSmall),
            Slider(
              value: _rows.toDouble(),
              min: 1,
              max: 10,
              divisions: 9,
              label: '$_rows',
              onChanged: (v) => setState(() => _rows = v.round()),
            ),
          ] else if (_mode == 'custom') ...[
            TextField(
              controller: _xCutsController,
              decoration: const InputDecoration(
                labelText: 'Vertical cut positions (px, comma-separated)',
                hintText: '500, 1000',
                border: OutlineInputBorder(),
              ),
              keyboardType: TextInputType.number,
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _yCutsController,
              decoration: const InputDecoration(
                labelText: 'Horizontal cut positions (px, comma-separated)',
                hintText: '500, 1000',
                border: OutlineInputBorder(),
              ),
              keyboardType: TextInputType.number,
            ),
          ] else
            Text(
              'Crops to a centered square and splits it into 9 Instagram tiles.',
              style: theme.textTheme.bodySmall,
            ),
          const SizedBox(height: 24),
          FilledButton(
            onPressed: _isProcessing || _selectedFile == null ? null : _split,
            child: _isProcessing
                ? const SizedBox(
                    height: 20,
                    width: 20,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Text('Split Image'),
          ),
          if (_tiles.isNotEmpty) ...[
            const SizedBox(height: 24),
            Row(
              children: [
                Expanded(
                  child: Text(
                    'Tiles (${_tiles.length})',
                    style: theme.textTheme.titleMedium,
                  ),
                ),
                TextButton.icon(
                  onPressed: () => FileService.shareMultiple(_tiles),
                  icon: const Icon(Icons.share),
                  label: const Text('Share all'),
                ),
              ],
            ),
            const SizedBox(height: 8),
            GridView.builder(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 3,
                crossAxisSpacing: 8,
                mainAxisSpacing: 8,
              ),
              itemCount: _tiles.length,
              itemBuilder: (context, index) {
                final tile = _tiles[index];
                return Card(
                  clipBehavior: Clip.antiAlias,
                  child: InkWell(
                    onTap: () => FileService.open(tile),
                    child: Image.file(
                      tile,
                      fit: BoxFit.cover,
                      errorBuilder: (_, _, _) => const SizedBox.shrink(),
                    ),
                  ),
                );
              },
            ),
          ],
        ],
      ),
    );
  }
}
