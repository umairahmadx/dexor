import 'dart:io';

import 'package:flutter/material.dart';

import '../../../core/services/file_service.dart';
import '../core/audio_helpers.dart';
import '../core/tools/wav_tools.dart';

class WavMixerScreen extends StatefulWidget {
  const WavMixerScreen({super.key});

  @override
  State<WavMixerScreen> createState() => _WavMixerScreenState();
}

class _WavMixerScreenState extends State<WavMixerScreen> {
  final _gainAController = TextEditingController(text: '1.0');
  final _gainBController = TextEditingController(text: '1.0');
  File? _firstFile;
  File? _secondFile;
  WavInfo? _firstInfo;
  WavInfo? _secondInfo;
  File? _resultFile;
  bool _normalize = false;
  bool _isLoadingFirst = false;
  bool _isLoadingSecond = false;
  bool _isProcessing = false;
  String _error = '';

  @override
  void dispose() {
    _gainAController.dispose();
    _gainBController.dispose();
    super.dispose();
  }

  Future<void> _pickFirst() async {
    final file = await FileService.pickWav();
    if (file == null) return;
    setState(() {
      _isLoadingFirst = true;
      _error = '';
      _resultFile = null;
    });
    try {
      final info = inspectWav(await file.readAsBytes());
      if (!mounted) return;
      setState(() {
        _firstFile = file;
        _firstInfo = info;
      });
    } on FormatException catch (error) {
      if (mounted) setState(() => _error = error.message);
    } catch (error) {
      if (mounted) setState(() => _error = 'Error: $error');
    } finally {
      if (mounted) setState(() => _isLoadingFirst = false);
    }
  }

  Future<void> _pickSecond() async {
    final file = await FileService.pickWav();
    if (file == null) return;
    setState(() {
      _isLoadingSecond = true;
      _error = '';
      _resultFile = null;
    });
    try {
      final info = inspectWav(await file.readAsBytes());
      if (!mounted) return;
      setState(() {
        _secondFile = file;
        _secondInfo = info;
      });
    } on FormatException catch (error) {
      if (mounted) setState(() => _error = error.message);
    } catch (error) {
      if (mounted) setState(() => _error = 'Error: $error');
    } finally {
      if (mounted) setState(() => _isLoadingSecond = false);
    }
  }

  Future<void> _mix() async {
    final firstFile = _firstFile;
    final secondFile = _secondFile;
    if (firstFile == null || secondFile == null) return;
    final gainA = double.tryParse(_gainAController.text.trim());
    final gainB = double.tryParse(_gainBController.text.trim());
    if (gainA == null ||
        gainB == null ||
        gainA < 0 ||
        gainA > 10 ||
        gainB < 0 ||
        gainB > 10) {
      setState(() => _error = 'Enter track gains between 0 and 10.');
      return;
    }
    setState(() {
      _isProcessing = true;
      _error = '';
    });
    try {
      final firstBytes = await firstFile.readAsBytes();
      final secondBytes = await secondFile.readAsBytes();
      final output = mixWavs(
        firstBytes,
        secondBytes,
        firstGain: gainA,
        secondGain: gainB,
        normalize: _normalize,
      );
      final result = await saveAudioOutput(output, 'mixed', extension: 'wav');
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
      appBar: AppBar(title: const Text('WAV Mixer')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text(
            'Mix two compatible PCM or IEEE float WAV tracks sample-by-sample '
            'with per-track gain and optional peak normalization. The shorter '
            'track is padded with silence.',
            style: theme.textTheme.bodyMedium,
          ),
          const SizedBox(height: 16),
          if (_firstFile != null)
            _MixTrackCard(
              title: 'Track A',
              file: _firstFile!,
              info: _firstInfo,
            ),
          FilledButton.icon(
            onPressed: _isLoadingFirst ? null : _pickFirst,
            icon: _isLoadingFirst
                ? const SizedBox(
                    width: 16,
                    height: 16,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Icon(Icons.graphic_eq),
            label: Text(_firstFile == null ? 'Pick track A' : 'Change track A'),
          ),
          const SizedBox(height: 12),
          if (_secondFile != null)
            _MixTrackCard(
              title: 'Track B',
              file: _secondFile!,
              info: _secondInfo,
            ),
          FilledButton.icon(
            onPressed: _isLoadingSecond ? null : _pickSecond,
            icon: _isLoadingSecond
                ? const SizedBox(
                    width: 16,
                    height: 16,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Icon(Icons.graphic_eq),
            label: Text(
              _secondFile == null ? 'Pick track B' : 'Change track B',
            ),
          ),
          const SizedBox(height: 20),
          Row(
            children: [
              Expanded(
                child: TextField(
                  controller: _gainAController,
                  keyboardType: const TextInputType.numberWithOptions(
                    decimal: true,
                  ),
                  onChanged: (_) {
                    if (_error.isNotEmpty) setState(() => _error = '');
                  },
                  decoration: const InputDecoration(
                    labelText: 'Track A gain',
                    border: OutlineInputBorder(),
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: TextField(
                  controller: _gainBController,
                  keyboardType: const TextInputType.numberWithOptions(
                    decimal: true,
                  ),
                  onChanged: (_) {
                    if (_error.isNotEmpty) setState(() => _error = '');
                  },
                  decoration: const InputDecoration(
                    labelText: 'Track B gain',
                    border: OutlineInputBorder(),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 6,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              FilterChip(
                label: const Text('Normalize peak'),
                selected: _normalize,
                onSelected: (value) {
                  setState(() {
                    _normalize = value;
                    _error = '';
                  });
                },
              ),
              Text(
                'Scale mixed output to full scale',
                style: theme.textTheme.bodySmall,
              ),
            ],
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
            onPressed:
                _isProcessing || _firstFile == null || _secondFile == null
                ? null
                : _mix,
            icon: _isProcessing
                ? const SizedBox(
                    width: 16,
                    height: 16,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Icon(Icons.call_merge),
            label: const Text('Mix WAVs'),
          ),
          if (_resultFile != null) ...[
            const SizedBox(height: 16),
            AudioOutputCard(title: 'Mixed WAV', file: _resultFile!),
          ],
        ],
      ),
    );
  }
}

class _MixTrackCard extends StatelessWidget {
  const _MixTrackCard({
    required this.title,
    required this.file,
    required this.info,
  });

  final String title;
  final File file;
  final WavInfo? info;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(title, style: theme.textTheme.labelMedium),
            Text(file.path.split(RegExp(r'[\\/]')).last),
            if (info != null) ...[
              const SizedBox(height: 6),
              Text('Duration: ${info!.durationLabel}'),
              Text(
                '${info!.formatLabel} · ${info!.sampleRate} Hz · '
                '${info!.channelLabel} · ${info!.bitrateLabel}',
                style: theme.textTheme.bodySmall,
              ),
            ],
          ],
        ),
      ),
    );
  }
}
