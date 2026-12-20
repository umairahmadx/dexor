import 'dart:io';

import 'package:flutter/material.dart';

import '../../../core/services/file_service.dart';
import '../core/audio_helpers.dart';
import '../core/tools/mp3_tools.dart';

class Mp3CutterScreen extends StatefulWidget {
  const Mp3CutterScreen({super.key});

  @override
  State<Mp3CutterScreen> createState() => _Mp3CutterScreenState();
}

class _Mp3CutterScreenState extends State<Mp3CutterScreen> {
  final _startController = TextEditingController(text: '0');
  final _endController = TextEditingController();
  File? _selectedFile;
  Mp3AudioInfo? _info;
  File? _resultFile;
  bool _isProcessing = false;
  String _error = '';

  @override
  void dispose() {
    _startController.dispose();
    _endController.dispose();
    super.dispose();
  }

  Future<void> _pickFile() async {
    final file = await FileService.pickAudio();
    if (file == null) return;
    setState(() {
      _selectedFile = file;
      _resultFile = null;
      _error = '';
    });
    try {
      final info = inspectMp3(await file.readAsBytes());
      if (!mounted) return;
      setState(() {
        _info = info;
        _startController.text = '0';
        _endController.text = formatMp3Duration(info.durationSeconds);
      });
    } on FormatException catch (error) {
      if (mounted) {
        setState(() {
          _info = null;
          _error = error.message;
        });
      }
    } catch (error) {
      if (mounted) {
        setState(() {
          _info = null;
          _error = 'Error: $error';
        });
      }
    }
  }

  Future<void> _cut() async {
    final file = _selectedFile;
    if (file == null) return;
    final double start;
    final double end;
    try {
      start = parseMp3Time(_startController.text);
      end = parseMp3Time(_endController.text);
    } on FormatException catch (error) {
      setState(() => _error = error.message);
      return;
    }
    setState(() {
      _isProcessing = true;
      _error = '';
    });
    try {
      final bytes = await file.readAsBytes();
      final output = cutMp3(bytes, startSeconds: start, endSeconds: end);
      final result = await saveAudioOutput(output, 'cut');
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
      appBar: AppBar(title: const Text('MP3 Cutter')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          if (_selectedFile != null) _fileCard(theme, _selectedFile!, info),
          const SizedBox(height: 16),
          FilledButton.icon(
            onPressed: _isProcessing ? null : _pickFile,
            icon: const Icon(Icons.audio_file_outlined),
            label: Text(_selectedFile == null ? 'Pick MP3' : 'Change MP3'),
          ),
          const SizedBox(height: 20),
          TextField(
            controller: _startController,
            keyboardType: TextInputType.datetime,
            onChanged: (_) => setState(() => _error = ''),
            decoration: const InputDecoration(
              labelText: 'Start time',
              helperText: 'Seconds or mm:ss',
              border: OutlineInputBorder(),
            ),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _endController,
            keyboardType: TextInputType.datetime,
            onChanged: (_) => setState(() => _error = ''),
            decoration: const InputDecoration(
              labelText: 'End time',
              helperText: 'Seconds or mm:ss',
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
            onPressed: _isProcessing || _selectedFile == null ? null : _cut,
            icon: _isProcessing
                ? const SizedBox(
                    width: 16,
                    height: 16,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Icon(Icons.content_cut),
            label: const Text('Cut MP3'),
          ),
          if (_resultFile != null) ...[
            const SizedBox(height: 16),
            AudioOutputCard(title: 'Cut result', file: _resultFile!),
          ],
        ],
      ),
    );
  }

  Widget _fileCard(ThemeData theme, File file, Mp3AudioInfo? info) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Selected MP3', style: theme.textTheme.labelMedium),
            Text(file.path.split(RegExp(r'[\\/]')).last),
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
    );
  }
}
