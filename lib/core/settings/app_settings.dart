import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:path_provider/path_provider.dart';

import '../theme/app_colors.dart';

class AppSettings extends ChangeNotifier {
  AppSettings._();

  static final AppSettings instance = AppSettings._();

  static const accentSwatches = <Color>[
    AppColors.cyan,
    AppColors.blue,
    AppColors.green,
    AppColors.amber,
    AppColors.pink,
  ];

  static const accentLabels = <String>[
    'Cyan',
    'Blue',
    'Green',
    'Amber',
    'Pink',
  ];

  static const int maxRecentTools = 8;

  ThemeMode _themeMode = ThemeMode.system;
  bool _compactMode = false;
  double _fontScale = 1.0;
  int _accentIndex = 0;
  bool _offlineMode = true;
  bool _editorLineNumbers = true;
  bool _editorWordWrap = true;
  double _editorFontSize = 14.0;
  final List<String> _recentRoutes = <String>[];
  final Set<String> _favoriteRoutes = <String>{};

  bool _restored = false;

  ThemeMode get themeMode => _themeMode;
  bool get compactMode => _compactMode;
  double get fontScale => _fontScale;
  int get accentIndex => _accentIndex;
  Color get accentColor => accentSwatches[_accentIndex % accentSwatches.length];
  String get accentLabel => accentLabels[_accentIndex % accentLabels.length];
  bool get offlineMode => _offlineMode;
  bool get editorLineNumbers => _editorLineNumbers;
  bool get editorWordWrap => _editorWordWrap;
  double get editorFontSize => _editorFontSize;
  bool get restored => _restored;
  List<String> get recentRoutes => List.unmodifiable(_recentRoutes);
  Set<String> get favoriteRoutes => Set.unmodifiable(_favoriteRoutes);

  void setThemeMode(ThemeMode value) {
    if (_themeMode == value) return;
    _themeMode = value;
    _changed();
  }

  void toggleCompactMode(bool value) {
    if (_compactMode == value) return;
    _compactMode = value;
    _changed();
  }

  void setFontScale(double value) {
    final next = value.clamp(0.9, 1.2).toDouble();
    if (_fontScale == next) return;
    _fontScale = next;
    _changed();
  }

  void setAccentIndex(int value) {
    if (_accentIndex == value) return;
    _accentIndex = value;
    _changed();
  }

  void setOfflineMode(bool value) {
    if (_offlineMode == value) return;
    _offlineMode = value;
    _changed();
  }

  void setEditorLineNumbers(bool value) {
    if (_editorLineNumbers == value) return;
    _editorLineNumbers = value;
    _changed();
  }

  void setEditorWordWrap(bool value) {
    if (_editorWordWrap == value) return;
    _editorWordWrap = value;
    _changed();
  }

  void setEditorFontSize(double value) {
    final next = value.clamp(11.0, 20.0).toDouble();
    if (_editorFontSize == next) return;
    _editorFontSize = next;
    _changed();
  }

  void recordRecentRoute(String route) {
    if (route.isEmpty || route == '/' || route == '/preferences') return;
    _recentRoutes.remove(route);
    _recentRoutes.insert(0, route);
    if (_recentRoutes.length > maxRecentTools) {
      _recentRoutes.removeRange(maxRecentTools, _recentRoutes.length);
    }
    _changed();
  }

  void toggleFavoriteRoute(String route) {
    if (route.isEmpty || route == '/' || route == '/preferences') return;
    if (!_favoriteRoutes.add(route)) {
      _favoriteRoutes.remove(route);
    }
    _changed();
  }

  bool isFavoriteRoute(String route) => _favoriteRoutes.contains(route);

  void clearRecentRoutes() {
    if (_recentRoutes.isEmpty) return;
    _recentRoutes.clear();
    _changed();
  }

  void reset() {
    _themeMode = ThemeMode.system;
    _compactMode = false;
    _fontScale = 1.0;
    _accentIndex = 0;
    _offlineMode = true;
    _editorLineNumbers = true;
    _editorWordWrap = true;
    _editorFontSize = 14.0;
    _recentRoutes.clear();
    _favoriteRoutes.clear();
    _changed();
  }

  Map<String, dynamic> toJson() => {
    'themeMode': _themeMode.name,
    'compactMode': _compactMode,
    'fontScale': _fontScale,
    'accentIndex': _accentIndex,
    'offlineMode': _offlineMode,
    'editorLineNumbers': _editorLineNumbers,
    'editorWordWrap': _editorWordWrap,
    'editorFontSize': _editorFontSize,
    'recentRoutes': _recentRoutes,
    'favoriteRoutes': _favoriteRoutes.toList()..sort(),
  };

  void applyJson(Map<String, dynamic> json) {
    if (json case {'themeMode': final String name}) {
      _themeMode = ThemeMode.values.firstWhere(
        (m) => m.name == name,
        orElse: () => _themeMode,
      );
    }
    if (json case {'compactMode': final bool c}) _compactMode = c;
    if (json case {'fontScale': final num f}) {
      _fontScale = f.toDouble().clamp(0.9, 1.2).toDouble();
    }
    if (json case {'accentIndex': final num a}) {
      final i = a.toInt();
      if (i >= 0 && i < accentSwatches.length) _accentIndex = i;
    }
    if (json case {'offlineMode': final bool o}) _offlineMode = o;
    if (json case {'editorLineNumbers': final bool l}) {
      _editorLineNumbers = l;
    }
    if (json case {'editorWordWrap': final bool w}) _editorWordWrap = w;
    if (json case {'editorFontSize': final num s}) {
      _editorFontSize = s.toDouble().clamp(11.0, 20.0).toDouble();
    }
    if (json case {'recentRoutes': final List<dynamic> list}) {
      _recentRoutes
        ..clear()
        ..addAll(list.whereType<String>().take(maxRecentTools));
    }
    if (json case {'favoriteRoutes': final List<dynamic> list}) {
      _favoriteRoutes
        ..clear()
        ..addAll(list.whereType<String>());
    }
    _restored = true;
    _changed();
  }

  /// Loads persisted settings from the app support directory.
  ///
  /// Silently falls back to defaults on platforms without file storage (e.g.
  /// web) or when no settings file exists yet.
  Future<void> load() async {
    if (kIsWeb) return;
    try {
      final file = await _settingsFile();
      if (file == null || !await file.exists()) return;
      final raw = await file.readAsString();
      final decoded = jsonDecode(raw);
      if (decoded is Map<String, dynamic>) {
        applyJson(decoded);
      }
    } catch (_) {
      // Corrupt or inaccessible settings should never block app startup.
    }
  }

  Future<void> save() async {
    if (kIsWeb) return;
    try {
      final file = await _settingsFile();
      if (file == null) return;
      await file.writeAsString(jsonEncode(toJson()), flush: true);
    } catch (_) {
      // Persistence is best effort; the app remains usable in memory.
    }
  }

  Future<File?> _settingsFile() async {
    try {
      final dir = await getApplicationSupportDirectory();
      return File('${dir.path}/dexor_settings.json');
    } catch (_) {
      return null;
    }
  }

  void _changed() {
    notifyListeners();
    unawaited(save());
  }
}
