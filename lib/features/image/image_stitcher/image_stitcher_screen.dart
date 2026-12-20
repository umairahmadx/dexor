import 'dart:io';

import 'package:flutter/material.dart';

import '../../../core/services/file_service.dart';
import '../core/tools/image_stitcher.dart';

class ImageStitcherScreen extends StatefulWidget {
  const ImageStitcherScreen({super.key});

  @override
  State<ImageStitcherScreen> createState() => _ImageStitcherScreenState();
}

class _ImageStitcherScreenState extends State<ImageStitcherScreen> {
  final _backgroundController = TextEditingController(text: '#FFFFFF');
  List<File> _files = <File>[];
  File? _resultFile;
  StitchAxis _axis = StitchAxis.vertical;
  StitchAlignment _alignment = StitchAlignment.center;
  double _spacing = 0;
  String _outputFormat = 'png';
  bool _isProcessing = false;
  String _error = '';

  @override
  void dispose() {
    _backgroundController.dispose();
    super.dispose();
  }

  Future<void> _pickFiles() async {
    final picked = await FileService.pickImages();
    if (picked.isEmpty) return;
    setState(() {
      final existing = _files.map((file) => file.path).toSet();
      _files = [
        ..._files,
        ...picked.where((file) => !existing.contains(file.path)),
      ];
      _resultFile = null;
      _error = '';
    });
  }

  void _move(int index, int delta) {
    final target = index + delta;
    if (target < 0 || target >= _files.length) return;
    setState(() {
      final updated = [..._files];
      final item = updated.removeAt(index);
      updated.insert(target, item);
      _files = updated;
      _resultFile = null;
    });
  }

  void _remove(int index) {
    setState(() {
      _files = [..._files]..removeAt(index);
      _resultFile = null;
    });
  }

  (int, int, int)? _parseColor() {
    var hex = _backgroundController.text.trim().replaceFirst('#', '');
    if (hex.length == 3) {
      hex = '${hex[0]}${hex[0]}${hex[1]}${hex[1]}${hex[2]}${hex[2]}';
    }
    if (!RegExp(r'^[0-9a-fA-F]{6}$').hasMatch(hex)) return null;
    return (
      int.parse(hex.substring(0, 2), radix: 16),
      int.parse(hex.substring(2, 4), radix: 16),
      int.parse(hex.substring(4, 6), radix: 16),
    );
  }

  Future<void> _stitch() async {
    if (_files.isEmpty) return;
    final color = _parseColor();
    if (color == null) {
      setState(() => _error = 'Enter a valid background hex color.');
      return;
    }
    setState(() {
      _isProcessing = true;
      _error = '';
    });
    try {
      final result = await ImageStitcher.stitchFiles(
        _files,
        axis: _axis,
        spacing: _spacing.round(),
        red: color.$1,
        green: color.$2,
        blue: color.$3,
        alignment: _alignment,
        outputFormat: _outputFormat,
      );
      if (!mounted) return;
      setState(() => _resultFile = result);
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Saved: ${result.path}')));
    } on FormatException catch (error) {
      if (mounted) setState(() => _error = error.message);
    } on ArgumentError catch (error) {
      if (mounted) setState(() => _error = '${error.message}');
    } catch (error) {
      if (mounted) setState(() => _error = 'Error: $error');
    } finally {
      if (mounted) setState(() => _isProcessing = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(title: const Text('Image Stitcher')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Row(
            children: [
              FilledButton.icon(
                onPressed: _isProcessing ? null : _pickFiles,
                icon: const Icon(Icons.add_photo_alternate_outlined),
                label: const Text('Pick Images'),
              ),
              const SizedBox(width: 8),
              if (_files.isNotEmpty)
                TextButton.icon(
                  onPressed: () => setState(() {
                    _files = <File>[];
                    _resultFile = null;
                  }),
                  icon: const Icon(Icons.clear_all),
                  label: const Text('Clear'),
                ),
            ],
          ),
          if (_files.isNotEmpty) ...[
            const SizedBox(height: 8),
            Card(
              child: Column(
                children: [
                  for (var index = 0; index < _files.length; index++)
                    ListTile(
                      dense: true,
                      leading: CircleAvatar(
                        radius: 14,
                        child: Text('${index + 1}'),
                      ),
                      title: Text(
                        _files[index].path.split('/').last,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      trailing: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          IconButton(
                            tooltip: 'Move up',
                            onPressed: index == 0
                                ? null
                                : () => _move(index, -1),
                            icon: const Icon(Icons.arrow_upward, size: 20),
                          ),
                          IconButton(
                            tooltip: 'Move down',
                            onPressed: index == _files.length - 1
                                ? null
                                : () => _move(index, 1),
                            icon: const Icon(Icons.arrow_downward, size: 20),
                          ),
                          IconButton(
                            tooltip: 'Remove',
                            onPressed: () => _remove(index),
                            icon: const Icon(Icons.close, size: 20),
                          ),
                        ],
                      ),
                    ),
                ],
              ),
            ),
          ],
          const SizedBox(height: 16),
          Text('Direction', style: theme.textTheme.titleSmall),
          const SizedBox(height: 8),
          SegmentedButton<StitchAxis>(
            segments: [
              for (final axis in StitchAxis.values)
                ButtonSegment(value: axis, label: Text(axis.label)),
            ],
            selected: {_axis},
            onSelectionChanged: (selection) => setState(() {
              _axis = selection.first;
              _resultFile = null;
            }),
          ),
          const SizedBox(height: 16),
          Text(
            'Spacing: ${_spacing.round()} px',
            style: theme.textTheme.titleSmall,
          ),
          Slider(
            value: _spacing,
            min: 0,
            max: 64,
            divisions: 64,
            label: '${_spacing.round()} px',
            onChanged: (value) => setState(() {
              _spacing = value;
              _resultFile = null;
            }),
          ),
          Row(
            children: [
              Expanded(
                child: TextField(
                  controller: _backgroundController,
                  decoration: const InputDecoration(
                    labelText: 'Background color (hex)',
                    border: OutlineInputBorder(),
                  ),
                  onChanged: (_) => setState(() => _resultFile = null),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: DropdownButtonFormField<StitchAlignment>(
                  initialValue: _alignment,
                  isExpanded: true,
                  decoration: const InputDecoration(
                    labelText: 'Alignment',
                    border: OutlineInputBorder(),
                  ),
                  items: [
                    for (final alignment in StitchAlignment.values)
                      DropdownMenuItem(
                        value: alignment,
                        child: Text(alignment.label),
                      ),
                  ],
                  onChanged: (value) => setState(() {
                    _alignment = value ?? StitchAlignment.center;
                    _resultFile = null;
                  }),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Text('Output Format', style: theme.textTheme.titleMedium),
          const SizedBox(height: 8),
          SegmentedButton<String>(
            segments: const [
              ButtonSegment(value: 'png', label: Text('PNG')),
              ButtonSegment(value: 'jpg', label: Text('JPG')),
            ],
            selected: {_outputFormat},
            onSelectionChanged: (selection) => setState(() {
              _outputFormat = selection.first;
              _resultFile = null;
            }),
          ),
          if (_error.isNotEmpty) ...[
            const SizedBox(height: 12),
            Text(
              _error,
              style: theme.textTheme.bodySmall?.copyWith(color: Colors.red),
            ),
          ],
          const SizedBox(height: 20),
          FilledButton.icon(
            onPressed: _isProcessing || _files.isEmpty ? null : _stitch,
            icon: _isProcessing
                ? const SizedBox(
                    height: 18,
                    width: 18,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Icon(Icons.merge_type),
            label: const Text('Stitch Images'),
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
                    Image.file(
                      _resultFile!,
                      height: 240,
                      fit: BoxFit.contain,
                      errorBuilder: (_, _, _) => const SizedBox(
                        height: 120,
                        child: Center(child: Text('Preview unavailable')),
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      _resultFile!.path.split('/').last,
                      style: theme.textTheme.bodySmall,
                    ),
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
