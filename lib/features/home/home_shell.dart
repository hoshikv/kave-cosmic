import 'dart:async';
import 'dart:ui';

import 'package:material_ui/material_ui.dart';

import '../../core/controller/cosmic_controller.dart';
import '../profiler/profiler_page.dart';
import '../system/system_page.dart';
import '../touch/touch_page.dart';

class HomeShell extends StatefulWidget {
  const HomeShell({
    super.key,
    required this.controller,
    this.enableTelemetryPolling = true,
  });

  final CosmicController controller;
  final bool enableTelemetryPolling;

  @override
  State<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends State<HomeShell> with WidgetsBindingObserver {
  int _selectedIndex = 1;
  Timer? _telemetryTimer;

  void _syncPolling() {
    if (!widget.enableTelemetryPolling || !_isResumed || _selectedIndex != 1) {
      _stopPolling();
      return;
    }
    if (_telemetryTimer != null) return;
    _telemetryTimer = Timer.periodic(const Duration(seconds: 2), (_) {
      widget.controller.refreshTelemetry();
    });
  }

  void _stopPolling() {
    _telemetryTimer?.cancel();
    _telemetryTimer = null;
  }

  bool _isResumed = true;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    widget.controller.syncFromColorOs();
    _syncPolling();
  }

  @override
  void dispose() {
    _stopPolling();
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      _isResumed = true;
      widget.controller.syncFromColorOs();
      widget.controller.refreshTelemetry();
      _syncPolling();
    } else if (state == AppLifecycleState.inactive ||
        state == AppLifecycleState.hidden ||
        state == AppLifecycleState.paused) {
      _isResumed = false;
      _stopPolling();
    }
  }

  Widget _buildPage(int index) {
    return switch (index) {
      0 => TouchPage(
        key: const ValueKey('touch_tab'),
        controller: widget.controller,
      ),
      1 => ProfilerPage(
        key: const ValueKey('thermal_tab'),
        controller: widget.controller,
      ),
      _ => SystemPage(
        key: const ValueKey('system_tab'),
        controller: widget.controller,
      ),
    };
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final isDark = theme.brightness == Brightness.dark;

    return ListenableBuilder(
      listenable: widget.controller,
      builder: (context, _) {
        return Scaffold(
          extendBody: true,
          body: AnimatedSwitcher(
            duration: const Duration(milliseconds: 240),
            switchInCurve: Curves.easeOutCubic,
            switchOutCurve: Curves.easeInCubic,
            transitionBuilder: (child, animation) {
              final slide = Tween<Offset>(
                begin: const Offset(0, 0.02),
                end: Offset.zero,
              ).animate(animation);
              return FadeTransition(
                opacity: animation,
                child: SlideTransition(position: slide, child: child),
              );
            },
            child: _buildPage(_selectedIndex),
          ),
          bottomNavigationBar: ClipRect(
            child: BackdropFilter(
              filter: ImageFilter.blur(
                sigmaX: 14,
                sigmaY: 14,
                tileMode: TileMode.clamp,
              ),
              child: DecoratedBox(
                decoration: BoxDecoration(
                  color: scheme.surfaceContainerLow.withValues(
                    alpha: isDark ? 0.78 : 0.84,
                  ),
                  border: Border(
                    top: BorderSide(
                      color: scheme.outlineVariant.withValues(alpha: 0.35),
                    ),
                  ),
                ),
                child: NavigationBar(
                  backgroundColor: Colors.transparent,
                  selectedIndex: _selectedIndex,
                  onDestinationSelected: (idx) {
                    setState(() => _selectedIndex = idx);
                    if (idx == 1) {
                      widget.controller.refreshTelemetry();
                    }
                    _syncPolling();
                  },
                  destinations: const [
                    NavigationDestination(
                      icon: Icon(Icons.touch_app_outlined),
                      selectedIcon: Icon(Icons.touch_app_rounded),
                      label: 'Touch',
                    ),
                    NavigationDestination(
                      icon: Icon(Icons.local_fire_department_outlined),
                      selectedIcon: Icon(Icons.local_fire_department_rounded),
                      label: 'Thermal',
                    ),
                    NavigationDestination(
                      icon: Icon(Icons.tune_outlined),
                      selectedIcon: Icon(Icons.tune_rounded),
                      label: 'System',
                    ),
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}
