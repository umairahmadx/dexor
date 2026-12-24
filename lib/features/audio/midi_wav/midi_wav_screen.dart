import 'dart:io';

import 'package:flutter/material.dart';

import '../../../core/services/file_service.dart';
import '../core/audio_helpers.dart';
import '../core/tools/midi_csv.dart';
import '../core/tools/midi_wav.dart';

class MidiWavScreen extends StatefulWidget {
  const MidiWavScreen({super.key});

  @override
  State<MidiWavScreen> createState() => _MidiWavScreenState();
}

class _MidiWavScreenState extends State<MidiWavScreen> {
  File? _selectedFile;
  List<int>? _midiBytes;
  MidiCsvResult? _midiInfo;
  MidiWavResult? _result;
  File? _resultFile;
  MidiWaveform _waveform = MidiWaveform.sine;
  final _sampleRateController = TextEditingController(text: '44100');
  final _gainController = TextEditingController(text: '0.8');
  bool _isLoading = false;
  bool _isProcessing = false;
  String _error = '';

  @override
  void dispose() {
    _sampleRateController.dispose();
    _gainController.dispose();
    super.dispose();
  }

  Future<void> _pickFile() async {
    final file = await FileService.pickMidi();
    if (file == null) return;
    setState(() {
      _selectedFile = file;
      _midiBytes = null;
      _midiInfo = null;
      _result = null;
      _resultFile = null;
      _isLoading = true;
      _error = '';
    });
    try {
      final bytes = await file.readAsBytes();
      final info = parseMidiCsv(bytes);
      if (!mounted) return;
      setState(() {
        _midiBytes = bytes;
        _midiInfo = info;
      });
    } on FormatException catch (caught) {
      if (mounted) setState(() => _error = caught.message);
    } on ArgumentError catch (caught) {
      if (mounted) setState(() => _error = '${caught.message}');
    } catch (error) {
      if (mounted) setState(() => _error = 'Error: $error');
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Future<void> _render() async {
    final bytes = _midiBytes;
    if (bytes == null) return;
    final sampleRate = int.tryParse(_sampleRateController.text.trim());
    if (sampleRate == null) {
      setState(() => _error = 'Sample rate must be an integer.');
      return;
    }
    final gain = double.tryParse(_gainController.text.trim());
    if (gain == null) {
      setState(() => _error = 'Gain must be a number.');
      return;
    }
    setState(() {
      _isProcessing = true;
      _error = '';
    });
    try {
      final result = renderMidiToWav(
        bytes,
        sampleRate: sampleRate,
        waveform: _waveform,
        gain: gain,
      );
      final file = await saveAudioOutput(
        result.bytes,
        'midi_render',
        extension: 'wav',
      );
      if (!mounted) return;
      setState(() {
        _result = result;
        _resultFile = file;
      });
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Saved: ${file.path}')));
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
    final file = _selectedFile;
    final info = _midiInfo;
    final result = _result;
    final resultFile = _resultFile;
    return Scaffold(
      appBar: AppBar(title: const Text('MIDI to WAV Renderer')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text(
            'Render Standard MIDI Files offline into mono 16-bit PCM WAV using '
            'a simple polyphonic tone synthesizer. Choose the waveform, sample '
            'rate, and output gain.',
            style: theme.textTheme.bodyMedium,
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
            label: Text(file == null ? 'Pick MIDI file' : 'Change MIDI file'),
          ),
          if (file != null) ...[
            const SizedBox(height: 8),
            Text(
              file.path.split(RegExp(r'[\\/]')).last,
              style: theme.textTheme.bodySmall,
            ),
            if (info != null)
              Text(
                '${info.notes.length} note(s) · ${info.trackCount} track(s) · '
                '${info.divisionLabel}',
                style: theme.textTheme.bodySmall,
              ),
          ],
          const SizedBox(height: 16),
          DropdownButtonFormField<MidiWaveform>(
            initialValue: _waveform,
            isExpanded: true,
            decoration: const InputDecoration(
              labelText: 'Waveform',
              border: OutlineInputBorder(),
            ),
            items: [
              for (final waveform in MidiWaveform.values)
                DropdownMenuItem(value: waveform, child: Text(waveform.label)),
            ],
            onChanged: (value) {
              setState(() {
                _waveform = value ?? MidiWaveform.sine;
                _result = null;
                _resultFile = null;
                _error = '';
              });
            },
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _sampleRateController,
            onChanged: (_) => setState(() {}),
            keyboardType: TextInputType.number,
            style: const TextStyle(fontFamily: 'monospace'),
            decoration: const InputDecoration(
              labelText: 'Sample rate',
              helperText: '8000 to 96000 Hz. Default: 44100 Hz.',
              border: OutlineInputBorder(),
            ),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _gainController,
            onChanged: (_) => setState(() {}),
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            style: const TextStyle(fontFamily: 'monospace'),
            decoration: const InputDecoration(
              labelText: 'Gain',
              helperText: 'Output gain between 0 and 1. Default: 0.8.',
              border: OutlineInputBorder(),
            ),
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
          const SizedBox(height: 16),
          FilledButton.icon(
            onPressed: _isProcessing || _midiBytes == null ? null : _render,
            icon: _isProcessing
                ? const SizedBox(
                    width: 16,
                    height: 16,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Icon(Icons.graphic_eq),
            label: const Text('Render WAV'),
          ),
          if (result != null) ...[
            const SizedBox(height: 16),
            Card(
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Rendered audio',
                      style: theme.textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text('Notes: ${result.noteCount}'),
                    Text('Duration: ${result.durationLabel}'),
                    Text('Waveform: ${result.waveform.label}'),
                    Text('Format: mono 16-bit PCM · ${result.sampleRate} Hz'),
                    Text('WAV size: ${formatByteSize(result.bytes.length)}'),
                  ],
                ),
              ),
            ),
          ],
          if (resultFile != null) ...[
            const SizedBox(height: 12),
            AudioOutputCard(title: 'Rendered WAV', file: resultFile),
          ],
        ],
      ),
    );
  }
}
