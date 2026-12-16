import 'package:flutter/material.dart';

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

  ThemeMode _themeMode = ThemeMode.system;
  bool _compactMode = false;
  double _fontScale = 1.0;
  int _accentIndex = 0;
  bool _offlineMode = true;

  ThemeMode get themeMode => _themeMode;
  bool get compactMode => _compactMode;
  double get fontScale => _fontScale;
  int get accentIndex => _accentIndex;
  Color get accentColor => accentSwatches[_accentIndex % accentSwatches.length];
  String get accentLabel => accentLabels[_accentIndex % accentLabels.length];
  bool get offlineMode => _offlineMode;

  void setThemeMode(ThemeMode value) {
    if (_themeMode == value) return;
    _themeMode = value;
    notifyListeners();
  }

  void toggleCompactMode(bool value) {
    if (_compactMode == value) return;
    _compactMode = value;
    notifyListeners();
  }

  void setFontScale(double value) {
    final next = value.clamp(0.9, 1.2);
    if (_fontScale == next) return;
    _fontScale = next;
    notifyListeners();
  }

  void setAccentIndex(int value) {
    if (_accentIndex == value) return;
    _accentIndex = value;
    notifyListeners();
  }

  void setOfflineMode(bool value) {
    if (_offlineMode == value) return;
    _offlineMode = value;
    notifyListeners();
  }

  void reset() {
    _themeMode = ThemeMode.system;
    _compactMode = false;
    _fontScale = 1.0;
    _accentIndex = 0;
    _offlineMode = true;
    notifyListeners();
  }

  Map<String, dynamic> toJson() => {
        'themeMode': _themeMode.name,
        'compactMode': _compactMode,
        'fontScale': _fontScale,
        'accentIndex': _accentIndex,
        'offlineMode': _offlineMode,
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
      _fontScale = f.toDouble().clamp(0.9, 1.2);
    }
    if (json case {'accentIndex': final num a}) {
      final i = a.toInt();
      if (i >= 0 && i < accentSwatches.length) _accentIndex = i;
    }
    if (json case {'offlineMode': final bool o}) _offlineMode = o;
    notifyListeners();
  }
}
