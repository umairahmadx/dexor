import 'dart:io';

import 'package:flutter/material.dart';

import '../../../core/services/file_service.dart';
import '../core/audio_helpers.dart';
import '../core/tools/mp3_tools.dart';

class Mp3LooperScreen extends StatefulWidget {
  const Mp3LooperScreen({super.key});

  @override
  State<Mp3LooperScreen> createState() => _Mp3LooperScreenState();
}

class _Mp3LooperScreenState extends State<Mp3LooperScreen> {
  final _repeatController = TextEditingController(text: '2');
  File? _selectedFile;
  Mp3AudioInfo? _info;
  File? _resultFile;
  bool _isLoading = false;
  bool _isProcessing = false;
  String _error = '';

  @override
  void dispose() {
    _repeatController.dispose();
    super.dispose();
  }

  Future<void> _pickFile() async {
    final file = await FileService.pickAudio();
    if (file == null) return;
    setState(() {
      _isLoading = true;
      _error = '';
      _resultFile = null;
    });
    try {
      final info = inspectMp3(await file.readAsBytes());
      if (!mounted) return;
      setState(() {
        _selectedFile = file;
        _info = info;
      });
    } on FormatException catch (error) {
      if (mounted) setState(() => _error = error.message);
    } catch (error) {
      if (mounted) setState(() => _error = 'Error: $error');
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Future<void> _loop() async {
    final file = _selectedFile;
    if (file == null) return;
    final repeats = int.tryParse(_repeatController.text.trim());
    if (repeats == null || repeats < 1 || repeats > 100) {
      setState(() => _error = 'Enter a repeat count between 1 and 100.');
      return;
    }
    setState(() {
      _isProcessing = true;
      _error = '';
    });
    try {
      final bytes = await file.readAsBytes();
      final output = loopMp3(bytes, repeats: repeats);
      final result = await saveAudioOutput(output, 'looped');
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
    final info = _info;
    return Scaffold(
      appBar: AppBar(title: const Text('MP3 Looper')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text(
            'Repeat the full audio track a chosen number of times without '
            're-encoding.',
            style: theme.textTheme.bodyMedium,
          ),
          const SizedBox(height: 16),
          if (_selectedFile != null)
            Card(
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Selected MP3', style: theme.textTheme.labelMedium),
                    Text(_selectedFile!.path.split(RegExp(r'[\\/]')).last),
                    if (info != null) ...[
                      const SizedBox(height: 6),
                      Text('Duration: ${info.durationLabel}'),
                      Text(
                        '${info.bitrateLabel} · ${info.sampleRate} Hz · '
                        '${info.channels == 1 ? 'Mono' : 'Stereo'}',
                        style: theme.textTheme.bodySmall,
                      ),
                    ],
                  ],
                ),
              ),
            ),
          const SizedBox(height: 16),
          FilledButton.icon(
            onPressed: _isLoading ? null : _pickFile,
            icon: _isLoading
                ? const SizedBox(
                    width: 16,
                    height: 16,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Icon(Icons.audio_file_outlined),
            label: Text(_selectedFile == null ? 'Pick MP3' : 'Change MP3'),
          ),
          const SizedBox(height: 20),
          TextField(
            controller: _repeatController,
            keyboardType: TextInputType.number,
            onChanged: (_) => setState(() => _error = ''),
            decoration: const InputDecoration(
              labelText: 'Repeat count',
              helperText: 'Number of times to repeat the full track (1–100)',
              border: OutlineInputBorder(),
            ),
          ),
          const SizedBox(height: 16),
          if (_error.isNotEmpty)
            Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: Text(
                _error,
                style: theme.textTheme.bodySmall?.copyWith(color: Colors.red),
              ),
            ),
          FilledButton.icon(
            onPressed: _isProcessing || _selectedFile == null ? null : _loop,
            icon: _isProcessing
                ? const SizedBox(
                    width: 16,
                    height: 16,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Icon(Icons.repeat),
            label: const Text('Loop MP3'),
          ),
          if (_resultFile != null) ...[
            const SizedBox(height: 16),
            AudioOutputCard(title: 'Looped MP3', file: _resultFile!),
          ],
        ],
      ),
    );
  }
}
