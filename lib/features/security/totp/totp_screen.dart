import 'dart:async';
import 'dart:math' as math;
import 'package:crypto/crypto.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../core/widgets/shared_widgets.dart';
import '../../encoding_tools/base32/base32_screen.dart';

enum TotpAlgorithm { sha1, sha256, sha512 }

extension TotpAlgorithmX on TotpAlgorithm {
  String get label => switch (this) {
    TotpAlgorithm.sha1 => 'SHA-1',
    TotpAlgorithm.sha256 => 'SHA-256',
    TotpAlgorithm.sha512 => 'SHA-512',
  };
}

/// Returns the 8-byte big-endian moving factor for [time].
Uint8List totpCounterBytes(DateTime time, {int period = 30}) {
  if (period <= 0) {
    throw ArgumentError.value(period, 'period', 'Must be greater than zero.');
  }
  final seconds = time.toUtc().millisecondsSinceEpoch ~/ 1000;
  final counter = seconds ~/ period;
  final bytes = Uint8List(8);
  var value = counter;
  for (var index = 7; index >= 0; index--) {
    bytes[index] = value & 0xFF;
    value >>= 8;
  }
  return bytes;
}

/// Generates an RFC 6238 TOTP code from a Base32 secret.
String generateTotp({
  required String secret,
  DateTime? time,
  int period = 30,
  int digits = 6,
  TotpAlgorithm algorithm = TotpAlgorithm.sha1,
}) {
  if (period <= 0) {
    throw ArgumentError.value(period, 'period', 'Must be greater than zero.');
  }
  if (digits < 6 || digits > 10) {
    throw ArgumentError.value(digits, 'digits', 'Must be between 6 and 10.');
  }
  final secretBytes = base32Decode(secret);
  if (secretBytes.isEmpty) {
    throw const FormatException('Secret is empty.');
  }
  final hmac = Hmac(switch (algorithm) {
    TotpAlgorithm.sha1 => sha1,
    TotpAlgorithm.sha256 => sha256,
    TotpAlgorithm.sha512 => sha512,
  }, secretBytes);
  final digest = hmac
      .convert(totpCounterBytes(time ?? DateTime.now(), period: period))
      .bytes;
  final offset = digest.last & 0x0F;
  final binary =
      ((digest[offset] & 0x7F) << 24) |
      ((digest[offset + 1] & 0xFF) << 16) |
      ((digest[offset + 2] & 0xFF) << 8) |
      (digest[offset + 3] & 0xFF);
  final modulo = math.pow(10, digits).toInt();
  return (binary % modulo).toString().padLeft(digits, '0');
}

/// Remaining validity duration for the code at [time].
Duration totpRemaining(DateTime time, {int period = 30}) {
  if (period <= 0) {
    throw ArgumentError.value(period, 'period', 'Must be greater than zero.');
  }
  final seconds = time.toUtc().millisecondsSinceEpoch ~/ 1000;
  return Duration(seconds: period - (seconds % period));
}

class TotpScreen extends StatefulWidget {
  const TotpScreen({super.key});

  @override
  State<TotpScreen> createState() => _TotpScreenState();
}

class _TotpScreenState extends State<TotpScreen> {
  final _secretController = TextEditingController();
  final _periodController = TextEditingController(text: '30');
  Timer? _timer;
  int _digits = 6;
  TotpAlgorithm _algorithm = TotpAlgorithm.sha1;
  String _code = '';
  String _error = '';
  int _remaining = 30;

  void _ensureTimer() {
    _timer ??= Timer.periodic(const Duration(seconds: 1), (_) => _refresh());
  }

  @override
  void dispose() {
    _timer?.cancel();
    _secretController.dispose();
    _periodController.dispose();
    super.dispose();
  }

  void _refresh() {
    if (!mounted) return;
    final now = DateTime.now();
    final period = int.tryParse(_periodController.text.trim()) ?? 30;
    if (_secretController.text.trim().isEmpty) {
      _timer?.cancel();
      _timer = null;
      setState(() {
        _code = '';
        _error = '';
        _remaining = period > 0
            ? totpRemaining(now, period: period).inSeconds
            : 0;
      });
      return;
    }
    _ensureTimer();
    try {
      final code = generateTotp(
        secret: _secretController.text,
        time: now,
        period: period,
        digits: _digits,
        algorithm: _algorithm,
      );
      setState(() {
        _code = code;
        _error = '';
        _remaining = totpRemaining(now, period: period).inSeconds;
      });
    } catch (error) {
      setState(() {
        _code = '';
        _error = error is FormatException
            ? 'Invalid secret: ${error.message}'
            : error is ArgumentError
            ? 'Invalid option: ${error.message}'
            : 'Error: $error';
        _remaining = period > 0
            ? totpRemaining(now, period: period).inSeconds
            : 0;
      });
    }
  }

  Future<void> _pasteSecret() async {
    final data = await Clipboard.getData(Clipboard.kTextPlain);
    final text = data?.text?.trim();
    if (text == null || text.isEmpty) return;
    _secretController.text = text;
    _refresh();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final period = int.tryParse(_periodController.text.trim()) ?? 30;
    final progress = period > 0 ? _remaining / period : 0.0;
    return Scaffold(
      appBar: AppBar(
        title: const Text('TOTP Generator'),
        actions: [if (_code.isNotEmpty) CopyButton(text: _code, label: 'Copy')],
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          TextField(
            controller: _secretController,
            decoration: InputDecoration(
              labelText: 'Base32 secret',
              hintText: 'JBSWY3DPEHPK3PXP',
              helperText: 'Spaces and padding are ignored.',
              border: const OutlineInputBorder(),
              suffixIcon: IconButton(
                tooltip: 'Paste secret',
                onPressed: _pasteSecret,
                icon: const Icon(Icons.paste),
              ),
            ),
            autocorrect: false,
            enableSuggestions: false,
            onChanged: (_) => _refresh(),
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(
                child: TextField(
                  controller: _periodController,
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(
                    labelText: 'Period (seconds)',
                    border: OutlineInputBorder(),
                  ),
                  onChanged: (_) => _refresh(),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: DropdownButtonFormField<int>(
                  initialValue: _digits,
                  isExpanded: true,
                  decoration: const InputDecoration(
                    labelText: 'Digits',
                    border: OutlineInputBorder(),
                  ),
                  items: const [
                    DropdownMenuItem(value: 6, child: Text('6 digits')),
                    DropdownMenuItem(value: 7, child: Text('7 digits')),
                    DropdownMenuItem(value: 8, child: Text('8 digits')),
                    DropdownMenuItem(value: 10, child: Text('10 digits')),
                  ],
                  onChanged: (value) {
                    setState(() => _digits = value ?? 6);
                    _refresh();
                  },
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          DropdownButtonFormField<TotpAlgorithm>(
            initialValue: _algorithm,
            isExpanded: true,
            decoration: const InputDecoration(
              labelText: 'Algorithm',
              border: OutlineInputBorder(),
            ),
            items: [
              for (final algorithm in TotpAlgorithm.values)
                DropdownMenuItem(
                  value: algorithm,
                  child: Text(algorithm.label),
                ),
            ],
            onChanged: (value) {
              setState(() => _algorithm = value ?? TotpAlgorithm.sha1);
              _refresh();
            },
          ),
          const SizedBox(height: 24),
          if (_error.isNotEmpty)
            Card(
              color: theme.colorScheme.errorContainer,
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Text(
                  _error,
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: theme.colorScheme.onErrorContainer,
                  ),
                ),
              ),
            )
          else if (_code.isEmpty)
            Text(
              'Enter a Base32 secret to generate a time-based one-time password.',
              style: theme.textTheme.bodyMedium,
            )
          else ...[
            Card(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  children: [
                    Text('Current code', style: theme.textTheme.labelLarge),
                    const SizedBox(height: 12),
                    SelectableText(
                      _digits == 6
                          ? '${_code.substring(0, 3)} ${_code.substring(3)}'
                          : _code,
                      style: theme.textTheme.displaySmall?.copyWith(
                        fontFamily: 'monospace',
                        fontWeight: FontWeight.w700,
                        letterSpacing: 4,
                      ),
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: 20),
                    LinearProgressIndicator(value: progress),
                    const SizedBox(height: 8),
                    Text(
                      'Expires in ${_remaining}s',
                      style: theme.textTheme.bodyMedium,
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 16),
            Text(
              'Algorithm: ${_algorithm.label} · Period: $period s · Digits: $_digits',
              style: theme.textTheme.bodySmall,
              textAlign: TextAlign.center,
            ),
          ],
        ],
      ),
    );
  }
}
