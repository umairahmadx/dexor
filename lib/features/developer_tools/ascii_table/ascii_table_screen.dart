import 'package:flutter/material.dart';

import '../../../core/widgets/shared_widgets.dart';

class AsciiEntry {
  const AsciiEntry({
    required this.code,
    required this.char,
    required this.abbreviation,
    required this.description,
  });

  final int code;
  final String char;
  final String abbreviation;
  final String description;

  bool get isControl => code < 32 || code == 127;
  String get display {
    if (code == 32) return 'SP';
    if (isControl) return abbreviation;
    return char;
  }

  String get hex => code.toRadixString(16).toUpperCase().padLeft(2, '0');
  String get octal => code.toRadixString(8).padLeft(3, '0');
  String get binary => code.toRadixString(2).padLeft(7, '0');
  String get htmlEntity => '&#$code;';
}

const _controlAbbreviations = <int, String>{
  0: 'NUL',
  1: 'SOH',
  2: 'STX',
  3: 'ETX',
  4: 'EOT',
  5: 'ENQ',
  6: 'ACK',
  7: 'BEL',
  8: 'BS',
  9: 'HT',
  10: 'LF',
  11: 'VT',
  12: 'FF',
  13: 'CR',
  14: 'SO',
  15: 'SI',
  16: 'DLE',
  17: 'DC1',
  18: 'DC2',
  19: 'DC3',
  20: 'DC4',
  21: 'NAK',
  22: 'SYN',
  23: 'ETB',
  24: 'CAN',
  25: 'EM',
  26: 'SUB',
  27: 'ESC',
  28: 'FS',
  29: 'GS',
  30: 'RS',
  31: 'US',
};

const _controlDescriptions = <int, String>{
  0: 'Null',
  1: 'Start of Heading',
  2: 'Start of Text',
  3: 'End of Text',
  4: 'End of Transmission',
  5: 'Enquiry',
  6: 'Acknowledge',
  7: 'Bell',
  8: 'Backspace',
  9: 'Horizontal Tab',
  10: 'Line Feed',
  11: 'Vertical Tab',
  12: 'Form Feed',
  13: 'Carriage Return',
  14: 'Shift Out',
  15: 'Shift In',
  16: 'Data Link Escape',
  17: 'Device Control 1',
  18: 'Device Control 2',
  19: 'Device Control 3',
  20: 'Device Control 4',
  21: 'Negative Acknowledge',
  22: 'Synchronous Idle',
  23: 'End of Transmission Block',
  24: 'Cancel',
  25: 'End of Medium',
  26: 'Substitute',
  27: 'Escape',
  28: 'File Separator',
  29: 'Group Separator',
  30: 'Record Separator',
  31: 'Unit Separator',
};

const _punctuationDescriptions = <int, String>{
  32: 'Space',
  33: 'Exclamation Mark',
  34: 'Quotation Mark',
  35: 'Number Sign',
  36: 'Dollar Sign',
  37: 'Percent Sign',
  38: 'Ampersand',
  39: 'Apostrophe',
  40: 'Left Parenthesis',
  41: 'Right Parenthesis',
  42: 'Asterisk',
  43: 'Plus Sign',
  44: 'Comma',
  45: 'Hyphen-Minus',
  46: 'Period',
  47: 'Slash',
  58: 'Colon',
  59: 'Semicolon',
  60: 'Less-Than Sign',
  61: 'Equals Sign',
  62: 'Greater-Than Sign',
  63: 'Question Mark',
  64: 'Commercial At',
  91: 'Left Square Bracket',
  92: 'Reverse Solidus',
  93: 'Right Square Bracket',
  94: 'Circumflex Accent',
  95: 'Low Line',
  96: 'Grave Accent',
  123: 'Left Curly Bracket',
  124: 'Vertical Line',
  125: 'Right Curly Bracket',
  126: 'Tilde',
};

List<AsciiEntry> _buildAsciiTable() {
  final entries = <AsciiEntry>[];
  for (var code = 0; code < 128; code++) {
    final char = String.fromCharCode(code);
    late final String abbreviation;
    late final String description;
    if (code < 32) {
      abbreviation = _controlAbbreviations[code]!;
      description = _controlDescriptions[code]!;
    } else if (code == 32) {
      abbreviation = '';
      description = 'Space';
    } else if (code == 127) {
      abbreviation = 'DEL';
      description = 'Delete';
    } else if (code >= 48 && code <= 57) {
      abbreviation = '';
      description = 'Digit $char';
    } else if (code >= 65 && code <= 90) {
      abbreviation = '';
      description = 'Uppercase Letter $char';
    } else if (code >= 97 && code <= 122) {
      abbreviation = '';
      description = 'Lowercase Letter $char';
    } else {
      abbreviation = '';
      description = _punctuationDescriptions[code]!;
    }
    entries.add(
      AsciiEntry(
        code: code,
        char: char,
        abbreviation: abbreviation,
        description: description,
      ),
    );
  }
  return List<AsciiEntry>.unmodifiable(entries);
}

final asciiTableEntries = _buildAsciiTable();

/// Filters ASCII table entries by code, hex/binary, character, or name.
List<AsciiEntry> searchAsciiEntries(String query) {
  final cleaned = query.trim().toLowerCase();
  if (cleaned.isEmpty) return asciiTableEntries;
  int? numeric;
  if (cleaned.startsWith('0x')) {
    numeric = int.tryParse(cleaned.substring(2), radix: 16);
  } else {
    numeric = int.tryParse(cleaned);
  }
  if (numeric != null && numeric >= 0 && numeric < asciiTableEntries.length) {
    return List<AsciiEntry>.unmodifiable(
      asciiTableEntries.where((entry) => entry.code == numeric),
    );
  }
  return asciiTableEntries.where((entry) {
    return entry.code.toString().contains(cleaned) ||
        entry.hex.toLowerCase().contains(cleaned) ||
        entry.octal.contains(cleaned) ||
        entry.binary.contains(cleaned) ||
        entry.char.toLowerCase() == cleaned ||
        entry.abbreviation.toLowerCase().contains(cleaned) ||
        entry.description.toLowerCase().contains(cleaned);
  }).toList();
}

class AsciiTableScreen extends StatefulWidget {
  const AsciiTableScreen({super.key});

  @override
  State<AsciiTableScreen> createState() => _AsciiTableScreenState();
}

class _AsciiTableScreenState extends State<AsciiTableScreen> {
  final _searchController = TextEditingController();

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final entries = searchAsciiEntries(_searchController.text);
    final mono = theme.textTheme.bodySmall?.copyWith(fontFamily: 'monospace');
    return Scaffold(
      appBar: AppBar(title: const Text('ASCII Table')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text(
            'Browse the 128 ASCII characters with decimal, hexadecimal, octal, '
            'binary, HTML entity, symbol, and name values.',
            style: theme.textTheme.bodyMedium,
          ),
          const SizedBox(height: 16),
          TextField(
            controller: _searchController,
            onChanged: (_) => setState(() {}),
            decoration: const InputDecoration(
              labelText: 'Search',
              helperText: 'Code, hex (0x41), binary, character, or name.',
              border: OutlineInputBorder(),
            ),
          ),
          const SizedBox(height: 12),
          Text(
            '${entries.length} character(s)',
            style: theme.textTheme.bodySmall,
          ),
          const SizedBox(height: 8),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    children: [
                      SizedBox(width: 34, child: Text('Dec', style: mono)),
                      SizedBox(width: 32, child: Text('Hex', style: mono)),
                      SizedBox(width: 62, child: Text('Bin', style: mono)),
                      SizedBox(width: 40, child: Text('Char', style: mono)),
                      Expanded(child: Text('Name', style: mono)),
                    ],
                  ),
                  const Divider(),
                  for (final entry in entries)
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 4),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          SizedBox(
                            width: 34,
                            child: Text('${entry.code}', style: mono),
                          ),
                          SizedBox(
                            width: 32,
                            child: Text(entry.hex, style: mono),
                          ),
                          SizedBox(
                            width: 62,
                            child: Text(entry.binary, style: mono),
                          ),
                          SizedBox(
                            width: 40,
                            child: Text(
                              entry.display,
                              style: mono?.copyWith(
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  entry.description,
                                  style: theme.textTheme.bodySmall,
                                ),
                                SelectableText(
                                  entry.htmlEntity,
                                  style: mono?.copyWith(fontSize: 11),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),
          ToolStatusBar(
            info: ['${entries.length}/128 characters', '7-bit ASCII'],
          ),
        ],
      ),
    );
  }
}
