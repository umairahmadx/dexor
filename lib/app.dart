import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'core/registry/tool_registry.dart';
import 'core/routing/app_router.dart';
import 'core/settings/app_settings.dart';
import 'core/theme/app_theme.dart';
import 'core/widgets/app_experience_frame.dart';
import 'core/widgets/command_palette.dart';

class DevToolsHubApp extends StatefulWidget {
  const DevToolsHubApp({super.key});

  @override
  State<DevToolsHubApp> createState() => _DevToolsHubAppState();
}

class _DevToolsHubAppState extends State<DevToolsHubApp> {
  final GlobalKey<NavigatorState> _navigatorKey = GlobalKey<NavigatorState>();
  final _UsageRouteObserver _routeObserver = _UsageRouteObserver();

  void _openCommandPalette() {
    final context = _navigatorKey.currentContext;
    if (context == null) return;
    showSearch<void>(context: context, delegate: ToolSearchDelegate());
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: AppSettings.instance,
      builder: (context, _) {
        return MaterialApp(
          title: 'Dexor',
          debugShowCheckedModeBanner: false,
          navigatorKey: _navigatorKey,
          navigatorObservers: [_routeObserver],
          theme: AppTheme.light(
            seedColor: AppSettings.instance.accentColor,
            compactMode: AppSettings.instance.compactMode,
          ),
          darkTheme: AppTheme.dark(
            seedColor: AppSettings.instance.accentColor,
            compactMode: AppSettings.instance.compactMode,
          ),
          themeMode: AppSettings.instance.themeMode,
          initialRoute: ToolRegistry.homeRoute,
          onGenerateRoute: AppRouter.onGenerateRoute,
          builder: (context, child) {
            final mediaQuery = MediaQuery.of(context);
            return CallbackShortcuts(
              bindings: <ShortcutActivator, VoidCallback>{
                const SingleActivator(LogicalKeyboardKey.keyK, control: true):
                    _openCommandPalette,
                const SingleActivator(LogicalKeyboardKey.keyK, meta: true):
                    _openCommandPalette,
              },
              child: Focus(
                autofocus: true,
                child: MediaQuery(
                  data: mediaQuery.copyWith(
                    textScaler: TextScaler.linear(
                      AppSettings.instance.fontScale,
                    ),
                  ),
                  child: AppExperienceFrame(
                    child: child ?? const SizedBox.shrink(),
                  ),
                ),
              ),
            );
          },
        );
      },
    );
  }
}

class _UsageRouteObserver extends NavigatorObserver {
  @override
  void didPush(Route<dynamic> route, Route<dynamic>? previousRoute) {
    final name = route.settings.name;
    if (name != null && ToolRegistry.byRoute(name) != null) {
      AppSettings.instance.recordRecentRoute(name);
    }
    super.didPush(route, previousRoute);
  }
}
