import 'dart:io';

import 'package:flutter/material.dart';

import '../../../core/services/file_service.dart';
import '../core/audio_helpers.dart';
import '../core/tools/midi_csv.dart';
import '../core/tools/midi_transpose.dart';

class MidiTransposeScreen extends StatefulWidget {
  const MidiTransposeScreen({super.key});

  @override
  State<MidiTransposeScreen> createState() => _MidiTransposeScreenState();
}

class _MidiTransposeScreenState extends State<MidiTransposeScreen> {
  File? _selectedFile;
  List<int>? _midiBytes;
  MidiCsvResult? _midiInfo;
  MidiTransposeResult? _result;
  File? _resultFile;
  final _semitonesController = TextEditingController(text: '12');
  final _tempoController = TextEditingController(text: '120');
  final _ticksController = TextEditingController(text: '480');
  bool _isLoading = false;
  bool _isProcessing = false;
  String _error = '';

  @override
  void dispose() {
    _semitonesController.dispose();
    _tempoController.dispose();
    _ticksController.dispose();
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

  Future<void> _transpose() async {
    final bytes = _midiBytes;
    if (bytes == null) return;
    final semitones = int.tryParse(_semitonesController.text.trim());
    if (semitones == null) {
      setState(() => _error = 'Semitones must be an integer.');
      return;
    }
    final tempo = double.tryParse(_tempoController.text.trim());
    if (tempo == null) {
      setState(() => _error = 'Output tempo must be a number.');
      return;
    }
    final ticks = int.tryParse(_ticksController.text.trim());
    if (ticks == null) {
      setState(() => _error = 'Ticks per quarter must be an integer.');
      return;
    }
    setState(() {
      _isProcessing = true;
      _error = '';
    });
    try {
      final result = transposeMidi(
        bytes,
        semitones: semitones,
        tempoBpm: tempo,
        ticksPerQuarter: ticks,
      );
      final file = await saveAudioOutput(
        result.bytes,
        'transposed',
        extension: 'mid',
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
      appBar: AppBar(title: const Text('MIDI Transposer')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text(
            'Transpose all notes in a Standard MIDI File by a semitone offset. '
            'Notes that would fall outside MIDI 0–127 are skipped. The output '
            'is a format 1 MIDI file with the note timings preserved at the '
            'chosen tempo.',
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
          TextField(
            controller: _semitonesController,
            onChanged: (_) => setState(() {}),
            keyboardType: const TextInputType.numberWithOptions(signed: true),
            style: const TextStyle(fontFamily: 'monospace'),
            decoration: const InputDecoration(
              labelText: 'Semitones',
              helperText: 'Offset from -48 to +48, for example -12 or 7.',
              border: OutlineInputBorder(),
            ),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _tempoController,
            onChanged: (_) => setState(() {}),
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            style: const TextStyle(fontFamily: 'monospace'),
            decoration: const InputDecoration(
              labelText: 'Output tempo (BPM)',
              helperText: '20 to 400 BPM.',
              border: OutlineInputBorder(),
            ),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _ticksController,
            onChanged: (_) => setState(() {}),
            keyboardType: TextInputType.number,
            style: const TextStyle(fontFamily: 'monospace'),
            decoration: const InputDecoration(
              labelText: 'Ticks per quarter',
              helperText: 'MIDI PPQ resolution, default 480.',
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
            onPressed: _isProcessing || _midiBytes == null ? null : _transpose,
            icon: _isProcessing
                ? const SizedBox(
                    width: 16,
                    height: 16,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Icon(Icons.swap_vert),
            label: const Text('Transpose MIDI'),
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
                      'Transposed MIDI',
                      style: theme.textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text('Notes: ${result.noteCount}'),
                    Text('Skipped out-of-range notes: ${result.skippedNotes}'),
                    Text('Semitones: ${result.semitoneLabel}'),
                    Text('Duration: ${result.durationLabel}'),
                    Text(
                      'Tempo: ${result.tempoBpm.toStringAsFixed(2)} BPM · '
                      '${result.ticksPerQuarter} PPQ',
                    ),
                    Text('MIDI size: ${formatByteSize(result.bytes.length)}'),
                  ],
                ),
              ),
            ),
          ],
          if (resultFile != null) ...[
            const SizedBox(height: 12),
            AudioOutputCard(title: 'Generated MIDI', file: resultFile),
          ],
        ],
      ),
    );
  }
}
