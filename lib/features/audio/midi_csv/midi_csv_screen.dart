import 'dart:io';

import 'package:flutter/material.dart';

import '../../../core/services/file_service.dart';
import '../../../core/widgets/shared_widgets.dart';
import '../core/tools/midi_csv.dart';

class MidiCsvScreen extends StatefulWidget {
  const MidiCsvScreen({super.key});

  @override
  State<MidiCsvScreen> createState() => _MidiCsvScreenState();
}

class _MidiCsvScreenState extends State<MidiCsvScreen> {
  File? _selectedFile;
  MidiCsvResult? _result;
  bool _isLoading = false;
  String _error = '';

  Future<void> _pickFile() async {
    final file = await FileService.pickMidi();
    if (file == null) return;
    setState(() {
      _selectedFile = file;
      _result = null;
      _isLoading = true;
      _error = '';
    });
    try {
      final result = parseMidiCsv(await file.readAsBytes());
      if (!mounted) return;
      setState(() => _result = result);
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

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final result = _result;
    final file = _selectedFile;
    return Scaffold(
      appBar: AppBar(title: const Text('MIDI to CSV Converter')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text(
            'Convert Standard MIDI Files into CSV note events with track, '
            'channel, note names, velocity, program, ticks, and tempo-aware '
            'times in seconds. Track indices are zero-based and channels are '
            '1–16.',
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
          ],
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
                          'MIDI notes CSV',
                          style: theme.textTheme.titleSmall?.copyWith(
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                      CopyButton(text: result?.csv ?? '', label: 'Copy CSV'),
                    ],
                  ),
                  const SizedBox(height: 8),
                  if (result == null)
                    Text(
                      'Pick a MIDI file to export note events as CSV.',
                      style: theme.textTheme.bodyMedium,
                    )
                  else ...[
                    _detailRow(theme, 'Format', '${result.format}'),
                    _detailRow(theme, 'Tracks', '${result.trackCount}'),
                    _detailRow(theme, 'Notes', '${result.notes.length}'),
                    _detailRow(theme, 'Time division', result.divisionLabel),
                    const SizedBox(height: 8),
                    ThemedCodeEditor(
                      initialValue: result.csv,
                      onChanged: (_) {},
                      readOnly: true,
                      minLines: 8,
                      maxLines: 20,
                    ),
                  ],
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _detailRow(ThemeData theme, String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 3),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 120,
            child: Text(
              label,
              style: theme.textTheme.bodySmall?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
          ),
          Expanded(
            child: Text(
              value,
              style: theme.textTheme.bodyMedium?.copyWith(
                fontFamily: 'monospace',
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
