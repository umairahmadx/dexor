import 'dart:io';

import 'package:flutter/material.dart';

import '../../../core/services/file_service.dart';
import '../core/tools/batch_processor.dart';

class BatchProcessorScreen extends StatefulWidget {
  const BatchProcessorScreen({super.key});

  @override
  State<BatchProcessorScreen> createState() => _BatchProcessorScreenState();
}

class _BatchProcessorScreenState extends State<BatchProcessorScreen> {
  List<File> _selectedFiles = [];
  bool _isProcessing = false;
  int? _resizeWidth;
  int? _resizeHeight;
  int _maxDimension = 4096;
  int _quality = 85;
  int? _targetSizeKB;
  int? _maxFileSizeKB;
  String _outputFormat = 'jpg';
  List<BatchResult> _results = [];
  int _done = 0;
  String _currentName = '';

  Future<void> _pickFiles() async {
    final files = await FileService.pickImages();
    if (files.isNotEmpty) {
      setState(() {
        _selectedFiles = files;
        _results = [];
        _done = 0;
      });
    }
  }

  Future<void> _process() async {
    if (_selectedFiles.isEmpty) return;
    setState(() {
      _isProcessing = true;
      _results = [];
      _done = 0;
      _currentName = '';
    });

    try {
      final config = BatchConfig(
        resizeWidth: _resizeWidth,
        resizeHeight: _resizeHeight,
        maxDimension: _maxDimension,
        targetSizeKB: _targetSizeKB,
        quality: _quality,
        outputFormat: _outputFormat,
        maxFileSizeKB: _maxFileSizeKB ?? 0,
      );
      final results = await BatchProcessor.process(
        files: _selectedFiles,
        config: config,
        onProgress: (done, total, last) {
          if (!mounted) return;
          setState(() {
            _done = done;
            _currentName = last.sourceFile.path.split('/').last;
            _results = [..._results, last];
          });
        },
      );
      if (mounted) setState(() => _results = results);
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
    final successes = _results.where((r) => r.success).length;
    final failures = _results.length - successes;

    return Scaffold(
      appBar: AppBar(title: const Text('Batch Processor')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text(
            'Selected Files: ${_selectedFiles.length}',
            style: theme.textTheme.titleMedium,
          ),
          const SizedBox(height: 8),
          FilledButton.icon(
            onPressed: _isProcessing ? null : _pickFiles,
            icon: const Icon(Icons.image),
            label: const Text('Pick Multiple Images'),
          ),
          const SizedBox(height: 24),
          Text('Resize Options', style: theme.textTheme.titleMedium),
          Row(
            children: [
              Expanded(
                child: TextField(
                  decoration: const InputDecoration(
                    labelText: 'Width (optional)',
                    border: OutlineInputBorder(),
                  ),
                  keyboardType: TextInputType.number,
                  onChanged: (v) =>
                      setState(() => _resizeWidth = int.tryParse(v)),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: TextField(
                  decoration: const InputDecoration(
                    labelText: 'Height (optional)',
                    border: OutlineInputBorder(),
                  ),
                  keyboardType: TextInputType.number,
                  onChanged: (v) =>
                      setState(() => _resizeHeight = int.tryParse(v)),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Text(
            'Max dimension: $_maxDimension px',
            style: theme.textTheme.bodySmall,
          ),
          Slider(
            value: _maxDimension.toDouble(),
            min: 256,
            max: 8000,
            divisions: 31,
            label: '$_maxDimension px',
            onChanged: (v) => setState(() => _maxDimension = v.round()),
          ),
          const SizedBox(height: 8),
          Text('Quality: $_quality%', style: theme.textTheme.bodySmall),
          Slider(
            value: _quality.toDouble(),
            min: 10,
            max: 100,
            divisions: 90,
            label: '$_quality%',
            onChanged: (v) => setState(() => _quality = v.toInt()),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: TextField(
                  decoration: const InputDecoration(
                    labelText: 'Target size (KB)',
                    border: OutlineInputBorder(),
                  ),
                  keyboardType: TextInputType.number,
                  onChanged: (v) {
                    final parsed = int.tryParse(v);
                    setState(
                      () => _targetSizeKB = parsed != null && parsed > 0
                          ? parsed
                          : null,
                    );
                  },
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: TextField(
                  decoration: const InputDecoration(
                    labelText: 'Max input size (KB)',
                    border: OutlineInputBorder(),
                  ),
                  keyboardType: TextInputType.number,
                  onChanged: (v) {
                    final parsed = int.tryParse(v);
                    setState(
                      () => _maxFileSizeKB = parsed != null && parsed > 0
                          ? parsed
                          : null,
                    );
                  },
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Text('Output Format', style: theme.textTheme.bodySmall),
          SegmentedButton<String>(
            segments: const [
              ButtonSegment(value: 'jpg', label: Text('JPG')),
              ButtonSegment(value: 'png', label: Text('PNG')),
              ButtonSegment(value: 'webp', label: Text('WebP')),
            ],
            selected: {_outputFormat},
            onSelectionChanged: (v) => setState(() => _outputFormat = v.first),
          ),
          const SizedBox(height: 24),
          FilledButton(
            onPressed: _isProcessing || _selectedFiles.isEmpty
                ? null
                : _process,
            child: _isProcessing
                ? const SizedBox(
                    height: 20,
                    width: 20,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Text('Process All'),
          ),
          if (_isProcessing && _selectedFiles.isNotEmpty) ...[
            const SizedBox(height: 12),
            LinearProgressIndicator(
              value: _selectedFiles.isEmpty
                  ? null
                  : _done / _selectedFiles.length,
            ),
            const SizedBox(height: 6),
            Text(
              'Processing $_done/${_selectedFiles.length}'
              '${_currentName.isEmpty ? '' : ' · $_currentName'}',
              style: theme.textTheme.bodySmall,
            ),
          ],
          if (_results.isNotEmpty) ...[
            const SizedBox(height: 24),
            Text(
              'Results: $successes succeeded, $failures failed',
              style: theme.textTheme.titleMedium,
            ),
            const SizedBox(height: 8),
            ListView.builder(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: _results.length,
              itemBuilder: (context, i) {
                final r = _results[i];
                final outKB = r.outputFile == null
                    ? null
                    : (r.outputFile!.lengthSync() / 1024).round();
                return ListTile(
                  title: Text(r.sourceFile.path.split('/').last),
                  onTap: r.outputFile == null
                      ? null
                      : () => FileService.open(r.outputFile!),
                  trailing: Icon(
                    r.success ? Icons.check_circle : Icons.error,
                    color: r.success ? Colors.green : Colors.red,
                  ),
                  subtitle: r.error != null
                      ? Text(
                          r.error!,
                          style: const TextStyle(color: Colors.red),
                        )
                      : Text(
                          'Saved ${r.outputFile!.path.split('/').last}'
                          '${outKB == null ? '' : ' · $outKB KB'}',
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
