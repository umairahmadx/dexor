import 'dart:io';

import 'package:flutter/material.dart';

import '../../../core/services/file_service.dart';
import '../core/tools/image_convolution.dart';

class ImageConvolutionScreen extends StatefulWidget {
  const ImageConvolutionScreen({super.key});

  @override
  State<ImageConvolutionScreen> createState() => _ImageConvolutionScreenState();
}

class _ImageConvolutionScreenState extends State<ImageConvolutionScreen> {
  final _kernelController = TextEditingController(
    text: '0, -1, 0\n-1, 5, -1\n0, -1, 0',
  );
  final _divisorController = TextEditingController(text: '1');
  final _biasController = TextEditingController(text: '0');
  File? _selectedFile;
  File? _resultFile;
  bool _isProcessing = false;
  String _preset = 'Sharpen';
  String _outputFormat = 'png';
  String _error = '';

  @override
  void dispose() {
    _kernelController.dispose();
    _divisorController.dispose();
    _biasController.dispose();
    super.dispose();
  }

  Future<void> _pickFile() async {
    final file = await FileService.pickImage();
    if (file == null) return;
    setState(() {
      _selectedFile = file;
      _resultFile = null;
      _error = '';
    });
  }

  String _numberText(double value) {
    if (value == value.roundToDouble()) return value.toInt().toString();
    return value.toString();
  }

  void _selectPreset(String? name) {
    if (name == null) return;
    setState(() => _preset = name);
    if (name == 'Custom') return;
    final preset = imageConvolutionPresets.firstWhere(
      (item) => item.name == name,
    );
    _kernelController.text = formatImageKernel(preset.kernel);
    _divisorController.text = _numberText(preset.divisor);
    _biasController.text = _numberText(preset.bias);
    setState(() {});
  }

  double? _parseFinite(String input) {
    final value = double.tryParse(input.trim());
    if (value == null || !value.isFinite) return null;
    return value;
  }

  Future<void> _apply() async {
    if (_selectedFile == null) return;
    final List<double> kernel;
    try {
      kernel = parseImageKernel(_kernelController.text);
    } on FormatException catch (caught) {
      setState(() => _error = caught.message);
      return;
    }
    final divisor = _parseFinite(_divisorController.text);
    if (divisor == null) {
      setState(() => _error = 'Divisor must be a finite number.');
      return;
    }
    final bias = _parseFinite(_biasController.text);
    if (bias == null) {
      setState(() => _error = 'Bias must be a finite number.');
      return;
    }
    setState(() {
      _isProcessing = true;
      _error = '';
    });
    try {
      final outputFile = await ImageConvolution.applyFile(
        _selectedFile!,
        kernel: kernel,
        divisor: divisor,
        bias: bias,
        outputFormat: _outputFormat,
      );
      if (!mounted) return;
      setState(() => _resultFile = outputFile);
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Saved: ${outputFile.path}')));
    } on FormatException catch (caught) {
      if (mounted) setState(() => _error = caught.message);
    } on ArgumentError catch (caught) {
      if (mounted) setState(() => _error = '${caught.message}');
    } catch (error) {
      if (mounted) setState(() => _error = 'Error: $error');
    } finally {
      if (mounted) setState(() => _isProcessing = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final resultFile = _resultFile;
    return Scaffold(
      appBar: AppBar(title: const Text('Image Convolution Matrix')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text(
            'Filter images with an editable 3×3 convolution kernel, divisor, '
            'and bias, or start from a preset such as sharpen, blur, edge, or '
            'emboss.',
            style: theme.textTheme.bodyMedium,
          ),
          const SizedBox(height: 16),
          FilledButton.icon(
            onPressed: _isProcessing ? null : _pickFile,
            icon: const Icon(Icons.image),
            label: Text(_selectedFile == null ? 'Pick Image' : 'Change Image'),
          ),
          if (_selectedFile != null) ...[
            const SizedBox(height: 12),
            Card(
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text('Selected Image', style: theme.textTheme.labelMedium),
                    Text(_selectedFile!.path.split(RegExp(r'[\\/]')).last),
                    const SizedBox(height: 8),
                    Image.file(
                      _selectedFile!,
                      height: 140,
                      fit: BoxFit.contain,
                      errorBuilder: (_, _, _) => const SizedBox.shrink(),
                    ),
                  ],
                ),
              ),
            ),
          ],
          const SizedBox(height: 16),
          DropdownButtonFormField<String>(
            initialValue: _preset,
            isExpanded: true,
            decoration: const InputDecoration(
              labelText: 'Preset',
              border: OutlineInputBorder(),
            ),
            items: [
              const DropdownMenuItem(value: 'Custom', child: Text('Custom')),
              for (final preset in imageConvolutionPresets)
                DropdownMenuItem(value: preset.name, child: Text(preset.name)),
            ],
            onChanged: _selectPreset,
          ),
          const SizedBox(height: 16),
          TextField(
            controller: _kernelController,
            minLines: 3,
            maxLines: 4,
            onChanged: (_) => setState(() => _preset = 'Custom'),
            style: const TextStyle(fontFamily: 'monospace'),
            decoration: const InputDecoration(
              labelText: 'Kernel (3×3)',
              helperText: '9 values, row by row. Spaces, commas, or newlines.',
              alignLabelWithHint: true,
              border: OutlineInputBorder(),
            ),
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(
                child: TextField(
                  controller: _divisorController,
                  onChanged: (_) => setState(() => _preset = 'Custom'),
                  keyboardType: const TextInputType.numberWithOptions(
                    decimal: true,
                    signed: true,
                  ),
                  style: const TextStyle(fontFamily: 'monospace'),
                  decoration: const InputDecoration(
                    labelText: 'Divisor',
                    border: OutlineInputBorder(),
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: TextField(
                  controller: _biasController,
                  onChanged: (_) => setState(() => _preset = 'Custom'),
                  keyboardType: const TextInputType.numberWithOptions(
                    decimal: true,
                    signed: true,
                  ),
                  style: const TextStyle(fontFamily: 'monospace'),
                  decoration: const InputDecoration(
                    labelText: 'Bias',
                    border: OutlineInputBorder(),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          DropdownButtonFormField<String>(
            initialValue: _outputFormat,
            isExpanded: true,
            decoration: const InputDecoration(
              labelText: 'Output format',
              border: OutlineInputBorder(),
            ),
            items: const [
              DropdownMenuItem(value: 'png', child: Text('PNG')),
              DropdownMenuItem(value: 'jpg', child: Text('JPEG')),
            ],
            onChanged: (value) =>
                setState(() => _outputFormat = value ?? 'png'),
          ),
          const SizedBox(height: 8),
          if (_error.isNotEmpty) ...[
            Text(
              _error,
              style: theme.textTheme.bodySmall?.copyWith(
                color: theme.colorScheme.error,
              ),
            ),
            const SizedBox(height: 8),
          ],
          FilledButton.icon(
            onPressed: _selectedFile == null || _isProcessing ? null : _apply,
            icon: _isProcessing
                ? const SizedBox(
                    width: 16,
                    height: 16,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Icon(Icons.blur_on),
            label: const Text('Apply Convolution'),
          ),
          if (resultFile != null) ...[
            const SizedBox(height: 16),
            Card(
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text(
                      'Convolution result',
                      style: theme.textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text('Output format: ${_outputFormat.toUpperCase()}'),
                    const SizedBox(height: 8),
                    Image.file(
                      resultFile,
                      height: 140,
                      fit: BoxFit.contain,
                      errorBuilder: (_, _, _) => const SizedBox.shrink(),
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
