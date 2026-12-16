import 'dart:convert';

import 'package:flutter/material.dart';

import '../../core/settings/app_settings.dart';
import '../../core/registry/tool_registry.dart';
import '../../core/widgets/shared_widgets.dart';

class PreferencesScreen extends StatefulWidget {
  const PreferencesScreen({super.key});

  @override
  State<PreferencesScreen> createState() => _PreferencesScreenState();
}

class _PreferencesScreenState extends State<PreferencesScreen> {
  final AppSettings _settings = AppSettings.instance;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final compactMode = _settings.compactMode;
    final pagePadding = compactMode ? 16.0 : 24.0;
    final sectionGap = compactMode ? 16.0 : 24.0;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Preferences'),
        actions: [
          TextButton(
            onPressed: () =>
                Navigator.of(context).pushNamed(ToolRegistry.homeRoute),
            child: const Text('Home'),
          ),
          const SizedBox(width: 8),
        ],
      ),
      body: ListView(
        padding: EdgeInsets.all(pagePadding),
        children: [
          Text(
            'App Preferences',
            style: theme.textTheme.headlineSmall?.copyWith(
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'Theme and layout changes take effect instantly across the app.',
            style: theme.textTheme.bodyLarge,
          ),
          SizedBox(height: sectionGap),
          _SectionCard(
            title: 'Appearance',
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Wrap(
                  spacing: 12,
                  runSpacing: 12,
                  children: [
                    _ThemeChoice(
                      label: 'System',
                      selected: _settings.themeMode == ThemeMode.system,
                      onSelected: () =>
                          _settings.setThemeMode(ThemeMode.system),
                    ),
                    _ThemeChoice(
                      label: 'Light',
                      selected: _settings.themeMode == ThemeMode.light,
                      onSelected: () => _settings.setThemeMode(ThemeMode.light),
                    ),
                    _ThemeChoice(
                      label: 'Dark',
                      selected: _settings.themeMode == ThemeMode.dark,
                      onSelected: () => _settings.setThemeMode(ThemeMode.dark),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                Text(
                  'Accent color',
                  style: theme.textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 12,
                  runSpacing: 12,
                  children: [
                    for (
                      var index = 0;
                      index < AppSettings.accentSwatches.length;
                      index++
                    )
                      _AccentChoice(
                        label: AppSettings.accentLabels[index],
                        color: AppSettings.accentSwatches[index],
                        selected: _settings.accentIndex == index,
                        onSelected: () =>
                            setState(() => _settings.setAccentIndex(index)),
                      ),
                  ],
                ),
                const SizedBox(height: 16),
                Text(
                  'Font scale',
                  style: theme.textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
                Slider(
                  value: _settings.fontScale,
                  min: 0.9,
                  max: 1.2,
                  divisions: 3,
                  label: _settings.fontScale.toStringAsFixed(2),
                  onChanged: (value) =>
                      setState(() => _settings.setFontScale(value)),
                ),
                SwitchListTile.adaptive(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('Compact mode'),
                  subtitle: const Text(
                    'Tightens cards and panels for denser layouts.',
                  ),
                  value: _settings.compactMode,
                  onChanged: (value) =>
                      setState(() => _settings.toggleCompactMode(value)),
                ),
              ],
            ),
          ),
          _SectionCard(
            title: 'Editor',
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: const [
                _BulletedList([
                  'Indent size and tab settings',
                  'Word wrap and line numbers',
                  'Auto-format on paste',
                ]),
              ],
            ),
          ),
          _SectionCard(
            title: 'Settings',
            child: Wrap(
              spacing: 12,
              runSpacing: 12,
              children: [
                OutlinedButton.icon(
                  onPressed: () => _exportSettings(context),
                  icon: const Icon(Icons.upload_outlined),
                  label: const Text('Export settings'),
                ),
                OutlinedButton.icon(
                  onPressed: () => _importSettings(context),
                  icon: const Icon(Icons.download_outlined),
                  label: const Text('Import settings'),
                ),
              ],
            ),
          ),
          _SectionCard(
            title: 'Offline Mode',
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                SwitchListTile.adaptive(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('Offline mode'),
                  subtitle: const Text(
                    'Every utility processes files on your device. '
                    'This app makes no network requests; your data never leaves the app.',
                  ),
                  value: _settings.offlineMode,
                  onChanged: (value) =>
                      setState(() => _settings.setOfflineMode(value)),
                ),
                const SizedBox(height: 8),
                Row(
                  children: [
                    Icon(
                      _settings.offlineMode
                          ? Icons.cloud_off_outlined
                          : Icons.cloud_outlined,
                      size: 18,
                      color: _settings.offlineMode
                          ? theme.colorScheme.primary
                          : theme.colorScheme.outline,
                    ),
                    const SizedBox(width: 8),
                    Text(
                      _settings.offlineMode
                          ? 'Active: all utilities run offline.'
                          : 'Inactive: utilities still run offline (no network features yet).',
                      style: theme.textTheme.bodySmall,
                    ),
                  ],
                ),
              ],
            ),
          ),
          _SectionCard(
            title: 'About',
            child: const _BulletedList([
              'Version and build number',
              'Changelog and licenses',
              'Offline-first processing only',
            ]),
          ),
          _SectionCard(
            title: 'Keyboard shortcuts',
            child: const _BulletedList([
              'Ctrl/Cmd+K to open the command palette',
              'Esc to close overlays',
              'Enter to open selected tool',
            ]),
          ),
          _SectionCard(
            title: 'Platform-specific',
            child: const _BulletedList([
              'Web drag-and-drop and PWA support',
              'Desktop keyboard shortcuts and window integration',
              'Mobile share intents and navigation bar',
            ]),
          ),
          SizedBox(height: compactMode ? 8 : 12),
          Align(
            alignment: Alignment.centerLeft,
            child: FilledButton.icon(
              onPressed: () {
                setState(() {
                  _settings.reset();
                });
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('Settings reset to defaults.')),
                );
              },
              icon: const Icon(Icons.restart_alt),
              label: const Text('Reset all preferences'),
            ),
          ),
        ],
      ),
    );
  }

  void _exportSettings(BuildContext context) {
    final json = const JsonEncoder.withIndent('  ').convert(_settings.toJson());
    showDialog<void>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Export settings'),
        content: SizedBox(
          width: double.maxFinite,
          child: SingleChildScrollView(child: SelectableText(json)),
        ),
        actions: [
          CopyButton(text: json, label: 'Copy'),
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(),
            child: const Text('Close'),
          ),
        ],
      ),
    );
  }

  Future<void> _importSettings(BuildContext context) async {
    final controller = TextEditingController();
    final messenger = ScaffoldMessenger.of(context);
    final result = await showDialog<Map<String, dynamic>?>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Import settings'),
        content: TextField(
          controller: controller,
          minLines: 4,
          maxLines: 12,
          decoration: const InputDecoration(
            hintText: 'Paste exported settings JSON...',
            border: OutlineInputBorder(),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () {
              try {
                final decoded = jsonDecode(controller.text);
                if (decoded is Map<String, dynamic>) {
                  Navigator.of(dialogContext).pop(decoded);
                } else {
                  throw const FormatException('Expected a JSON object');
                }
              } catch (e) {
                messenger.showSnackBar(
                  SnackBar(content: Text('Invalid JSON: $e')),
                );
              }
            },
            child: const Text('Apply'),
          ),
        ],
      ),
    );
    if (result != null) {
      _settings.applyJson(result);
      if (mounted) {
        setState(() {});
        messenger.showSnackBar(
          const SnackBar(content: Text('Settings imported.')),
        );
      }
    }
  }
}

class _SectionCard extends StatelessWidget {
  const _SectionCard({required this.title, required this.child});

  final String title;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: Card(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: Theme.of(
                  context,
                ).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700),
              ),
              const SizedBox(height: 12),
              child,
            ],
          ),
        ),
      ),
    );
  }
}

class _ThemeChoice extends StatelessWidget {
  const _ThemeChoice({
    required this.label,
    required this.selected,
    required this.onSelected,
  });

  final String label;
  final bool selected;
  final VoidCallback onSelected;

  @override
  Widget build(BuildContext context) {
    return ChoiceChip(
      label: Text(label),
      selected: selected,
      selectedColor: Theme.of(
        context,
      ).colorScheme.primary.withValues(alpha: 0.14),
      onSelected: (_) => onSelected(),
    );
  }
}

class _AccentChoice extends StatelessWidget {
  const _AccentChoice({
    required this.label,
    required this.color,
    required this.selected,
    required this.onSelected,
  });

  final String label;
  final Color color;
  final bool selected;
  final VoidCallback onSelected;

  @override
  Widget build(BuildContext context) {
    return ChoiceChip(
      label: Text(label),
      avatar: CircleAvatar(radius: 5, backgroundColor: color),
      selected: selected,
      selectedColor: color.withValues(alpha: 0.18),
      onSelected: (_) => onSelected(),
    );
  }
}

class _BulletedList extends StatelessWidget {
  const _BulletedList(this.items);

  final List<String> items;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        for (final item in items)
          Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('•  '),
                Expanded(child: Text(item)),
              ],
            ),
          ),
      ],
    );
  }
}
