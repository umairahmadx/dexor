import 'dart:io';

import 'package:flutter/material.dart';

import '../../../core/services/file_service.dart';
import '../../../core/widgets/shared_widgets.dart';
import '../core/tools/wav_tools.dart';

class WavSilenceFinderScreen extends StatefulWidget {
  const WavSilenceFinderScreen({super.key});

  @override
  State<WavSilenceFinderScreen> createState() => _WavSilenceFinderScreenState();
}

class _WavSilenceFinderScreenState extends State<WavSilenceFinderScreen> {
  final _thresholdController = TextEditingController(text: '-50');
  final _durationController = TextEditingController(text: '0.2');
  File? _selectedFile;
  WavInfo? _info;
  List<WavSilenceRegion> _regions = const [];
  bool _isLoading = false;
  bool _isScanning = false;
  String _error = '';

  @override
  void dispose() {
    _thresholdController.dispose();
    _durationController.dispose();
    super.dispose();
  }

  Future<void> _pickFile() async {
    final file = await FileService.pickWav();
    if (file == null) return;
    setState(() {
      _isLoading = true;
      _error = '';
      _regions = const [];
    });
    try {
      final info = inspectWav(await file.readAsBytes());
      if (!mounted) return;
      setState(() {
        _selectedFile = file;
        _info = info;
      });
      await _scan();
    } on FormatException catch (error) {
      if (mounted) setState(() => _error = error.message);
    } catch (error) {
      if (mounted) setState(() => _error = 'Error: $error');
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Future<void> _scan() async {
    final file = _selectedFile;
    if (file == null) return;
    final threshold = double.tryParse(_thresholdController.text.trim());
    final minDuration = double.tryParse(_durationController.text.trim());
    if (threshold == null || minDuration == null) {
      setState(() => _error = 'Enter threshold and minimum duration numbers.');
      return;
    }
    setState(() {
      _isScanning = true;
      _error = '';
    });
    try {
      final bytes = await file.readAsBytes();
      final regions = findWavSilenceRegions(
        bytes,
        thresholdDb: threshold,
        minDurationSeconds: minDuration,
      );
      if (!mounted) return;
      setState(() => _regions = regions);
    } on FormatException catch (error) {
      if (mounted) setState(() => _error = error.message);
    } on ArgumentError catch (error) {
      if (mounted) setState(() => _error = '${error.message}');
    } catch (error) {
      if (mounted) setState(() => _error = 'Error: $error');
    } finally {
      if (mounted) setState(() => _isScanning = false);
    }
  }

  String _formatRegion(WavSilenceRegion region) =>
      '${region.startSeconds.toStringAsFixed(2)}s - '
      '${region.endSeconds.toStringAsFixed(2)}s '
      '(${region.durationSeconds.toStringAsFixed(2)}s)';

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final info = _info;
    final output = _regions.map(_formatRegion).join('\n');
    return Scaffold(
      appBar: AppBar(title: const Text('WAV Silence Finder')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text(
            'Find leading, internal, and trailing silent regions in PCM or '
            'IEEE float WAV audio below a dB threshold.',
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
                    Text('Selected WAV', style: theme.textTheme.labelMedium),
                    Text(_selectedFile!.path.split(RegExp(r'[\\/]')).last),
                    if (info != null) ...[
                      const SizedBox(height: 6),
                      Text('Duration: ${info.durationLabel}'),
                      Text(
                        '${info.formatLabel} · ${info.sampleRate} Hz · '
                        '${info.channelLabel} · ${info.bitrateLabel}',
                        style: theme.textTheme.bodySmall,
                      ),
                    ],
                  ],
                ),
              ),
            ),
          const SizedBox(height: 16),
          FilledButton.icon(
            onPressed: _isLoading || _isScanning ? null : _pickFile,
            icon: _isLoading
                ? const SizedBox(
                    width: 16,
                    height: 16,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Icon(Icons.search),
            label: Text(_selectedFile == null ? 'Pick WAV' : 'Change WAV'),
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(
                child: TextField(
                  controller: _thresholdController,
                  keyboardType: const TextInputType.numberWithOptions(
                    decimal: true,
                    signed: true,
                  ),
                  onChanged: (_) {
                    if (_error.isNotEmpty) setState(() => _error = '');
                  },
                  decoration: const InputDecoration(
                    labelText: 'Threshold (dB)',
                    helperText: '-120 to 0 dBFS.',
                    border: OutlineInputBorder(),
                    isDense: true,
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: TextField(
                  controller: _durationController,
                  keyboardType: const TextInputType.numberWithOptions(
                    decimal: true,
                  ),
                  onChanged: (_) {
                    if (_error.isNotEmpty) setState(() => _error = '');
                  },
                  decoration: const InputDecoration(
                    labelText: 'Minimum duration (s)',
                    helperText: '0–600 seconds.',
                    border: OutlineInputBorder(),
                    isDense: true,
                  ),
                ),
              ),
            ],
          ),
          if (_error.isNotEmpty) ...[
            const SizedBox(height: 12),
            Text(
              _error,
              style: theme.textTheme.bodySmall?.copyWith(
                color: theme.colorScheme.error,
              ),
            ),
          ],
          const SizedBox(height: 12),
          FilledButton.tonalIcon(
            onPressed: _isScanning || _selectedFile == null ? null : _scan,
            icon: _isScanning
                ? const SizedBox(
                    width: 16,
                    height: 16,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Icon(Icons.refresh),
            label: const Text('Scan Regions'),
          ),
          const SizedBox(height: 16),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          'Silent regions',
                          style: theme.textTheme.titleSmall?.copyWith(
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                      CopyButton(text: output),
                    ],
                  ),
                  const SizedBox(height: 8),
                  ThemedCodeEditor(
                    initialValue: output,
                    onChanged: (_) {},
                    readOnly: true,
                    minLines: 6,
                    maxLines: 16,
                    hint: 'No silent regions below the threshold.',
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),
          ToolStatusBar(
            info: [
              '${_regions.length} region(s)',
              'Threshold ${_thresholdController.text.trim()} dB',
              info == null ? 'Awaiting WAV' : info.durationLabel,
            ],
          ),
        ],
      ),
    );
  }
}
