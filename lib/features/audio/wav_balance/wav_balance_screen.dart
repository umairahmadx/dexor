import 'dart:io';

import 'package:flutter/material.dart';

import '../../../core/services/file_service.dart';
import '../core/audio_helpers.dart';
import '../core/tools/wav_tools.dart';

class WavBalanceScreen extends StatefulWidget {
  const WavBalanceScreen({super.key});

  @override
  State<WavBalanceScreen> createState() => _WavBalanceScreenState();
}

class _WavBalanceScreenState extends State<WavBalanceScreen> {
  File? _selectedFile;
  WavInfo? _info;
  File? _resultFile;
  double _balance = 0;
  bool _isLoading = false;
  bool _isProcessing = false;
  String _error = '';

  Future<void> _pickFile() async {
    final file = await FileService.pickWav();
    if (file == null) return;
    setState(() {
      _isLoading = true;
      _error = '';
      _resultFile = null;
    });
    try {
      final info = inspectWav(await file.readAsBytes());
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

  Future<void> _applyBalance() async {
    final file = _selectedFile;
    if (file == null) return;
    setState(() {
      _isProcessing = true;
      _error = '';
    });
    try {
      final bytes = await file.readAsBytes();
      final output = applyWavBalance(bytes, balance: _balance);
      final result = await saveAudioOutput(
        output,
        'balanced',
        extension: 'wav',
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

  String get _balanceLabel {
    final percent = (_balance * 100).round();
    if (percent == 0) return 'Center';
    if (percent < 0) return '${-percent}% left';
    return '$percent% right';
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final info = _info;
    return Scaffold(
      appBar: AppBar(title: const Text('WAV Stereo Balance')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text(
            'Shift the stereo image left or right by attenuating the opposite '
            'channel without boosting the other side.',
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
            onPressed: _isLoading ? null : _pickFile,
            icon: _isLoading
                ? const SizedBox(
                    width: 16,
                    height: 16,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Icon(Icons.graphic_eq),
            label: Text(_selectedFile == null ? 'Pick WAV' : 'Change WAV'),
          ),
          const SizedBox(height: 16),
          Text('Balance: $_balanceLabel', style: theme.textTheme.labelLarge),
          Slider(
            value: _balance,
            min: -1,
            max: 1,
            divisions: 40,
            label: _balanceLabel,
            onChanged: (value) => setState(() {
              _balance = value;
              _error = '';
            }),
          ),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text('Left', style: theme.textTheme.bodySmall),
              Text('Center', style: theme.textTheme.bodySmall),
              Text('Right', style: theme.textTheme.bodySmall),
            ],
          ),
          if (_error.isNotEmpty) ...[
            const SizedBox(height: 12),
            Text(
              _error,
              style: theme.textTheme.bodySmall?.copyWith(color: Colors.red),
            ),
          ],
          const SizedBox(height: 8),
          FilledButton.icon(
            onPressed: _isProcessing || _selectedFile == null
                ? null
                : _applyBalance,
            icon: _isProcessing
                ? const SizedBox(
                    width: 16,
                    height: 16,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Icon(Icons.balance),
            label: const Text('Apply Balance'),
          ),
          if (_resultFile != null) ...[
            const SizedBox(height: 16),
            AudioOutputCard(title: 'Balanced WAV', file: _resultFile!),
          ],
        ],
      ),
    );
  }
}
