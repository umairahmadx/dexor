import 'dart:io';

import 'package:flutter/material.dart';

import '../core/audio_helpers.dart';
import '../core/tools/midi_writer.dart';

class CsvMidiScreen extends StatefulWidget {
  const CsvMidiScreen({super.key});

  @override
  State<CsvMidiScreen> createState() => _CsvMidiScreenState();
}

class _CsvMidiScreenState extends State<CsvMidiScreen> {
  final _csvController = TextEditingController(
    text:
        'track,track_name,channel,note,velocity,start_seconds,'
        'duration_seconds,program\n'
        '0,Piano,1,60,100,0,0.5,0\n'
        '0,Piano,1,64,90,0,0.5,0\n'
        '0,Piano,1,67,80,0.5,0.5,0\n',
  );
  final _tempoController = TextEditingController(text: '120');
  final _ticksController = TextEditingController(text: '480');
  File? _savedFile;
  bool _saving = false;
  String _error = '';

  @override
  void dispose() {
    _csvController.dispose();
    _tempoController.dispose();
    _ticksController.dispose();
    super.dispose();
  }

  MidiWriteResult _compute() {
    final tempo = double.tryParse(_tempoController.text.trim());
    if (tempo == null) {
      throw const FormatException('Tempo must be a number.');
    }
    final ticks = int.tryParse(_ticksController.text.trim());
    if (ticks == null) {
      throw const FormatException('Ticks per quarter must be an integer.');
    }
    return midiCsvToMidi(
      _csvController.text,
      ticksPerQuarter: ticks,
      tempoBpm: tempo,
    );
  }

  Future<void> _save() async {
    setState(() {
      _saving = true;
      _error = '';
    });
    try {
      final result = _compute();
      final file = await saveAudioOutput(
        result.bytes,
        'converted',
        extension: 'mid',
      );
      if (!mounted) return;
      setState(() => _savedFile = file);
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
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    MidiWriteResult? result;
    var error = _error;
    if (error.isEmpty) {
      try {
        result = _compute();
      } on FormatException catch (caught) {
        error = caught.message;
      } on ArgumentError catch (caught) {
        error = '${caught.message}';
      }
    }
    final savedFile = _savedFile;
    return Scaffold(
      appBar: AppBar(title: const Text('CSV to MIDI Converter')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text(
            'Convert CSV note events with columns for note, velocity, channel, '
            'start_seconds or start_tick, duration_seconds, end_seconds, or '
            'tick durations, and optional track, track_name, and program into '
            'a format 1 Standard MIDI File.',
            style: theme.textTheme.bodyMedium,
          ),
          const SizedBox(height: 16),
          TextField(
            controller: _csvController,
            minLines: 10,
            maxLines: 18,
            onChanged: (_) => setState(() {
              _savedFile = null;
              _error = '';
            }),
            style: const TextStyle(fontFamily: 'monospace', fontSize: 12),
            decoration: const InputDecoration(
              labelText: 'Note events CSV',
              alignLabelWithHint: true,
              border: OutlineInputBorder(),
            ),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: TextField(
                  controller: _tempoController,
                  onChanged: (_) => setState(() {
                    _savedFile = null;
                    _error = '';
                  }),
                  keyboardType: const TextInputType.numberWithOptions(
                    decimal: true,
                  ),
                  style: const TextStyle(fontFamily: 'monospace'),
                  decoration: const InputDecoration(
                    labelText: 'Tempo (BPM)',
                    border: OutlineInputBorder(),
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: TextField(
                  controller: _ticksController,
                  onChanged: (_) => setState(() {
                    _savedFile = null;
                    _error = '';
                  }),
                  keyboardType: TextInputType.number,
                  style: const TextStyle(fontFamily: 'monospace'),
                  decoration: const InputDecoration(
                    labelText: 'Ticks per quarter',
                    border: OutlineInputBorder(),
                  ),
                ),
              ),
            ],
          ),
          if (error.isNotEmpty) ...[
            const SizedBox(height: 12),
            Text(
              error,
              style: theme.textTheme.bodySmall?.copyWith(
                color: theme.colorScheme.error,
              ),
            ),
          ],
          const SizedBox(height: 16),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    'MIDI summary',
                    style: theme.textTheme.titleSmall?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 8),
                  if (result == null)
                    Text(
                      'Enter valid note events to create a MIDI file.',
                      style: theme.textTheme.bodyMedium,
                    )
                  else ...[
                    Text('Notes: ${result.noteCount}'),
                    Text(
                      'Tracks: ${result.totalTrackCount} '
                      '(1 tempo + ${result.noteTrackCount} note)',
                    ),
                    Text(
                      'Format: SMF format 1 · '
                      '${result.ticksPerQuarter} PPQ',
                    ),
                    Text('Tempo: ${result.tempoBpm.toStringAsFixed(2)} BPM'),
                    Text('Duration: ${result.durationLabel}'),
                    Text('MIDI size: ${formatByteSize(result.bytes.length)}'),
                  ],
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),
          FilledButton.icon(
            onPressed: _saving || result == null ? null : _save,
            icon: _saving
                ? const SizedBox(
                    width: 16,
                    height: 16,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Icon(Icons.music_note),
            label: const Text('Create MIDI file'),
          ),
          if (savedFile != null) ...[
            const SizedBox(height: 12),
            AudioOutputCard(title: 'Generated MIDI', file: savedFile),
          ],
        ],
      ),
    );
  }
}
