import 'dart:ui';

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../theme/cosmic_theme.dart';

/// Progressive ColorOS-style smooth-blur pinned SliverAppBar: single-pass GPU
/// fragment shader (`ImageFilter.shader` on Impeller) that feathers smoothly
/// from full frosted glass at the top to exact 0px blur at the bottom edge
/// with minimal GPU cost at 120Hz.
class CosmicFrostedAppBar extends StatefulWidget {
  const CosmicFrostedAppBar({super.key, this.trailing});

  final Widget? trailing;

  @override
  State<CosmicFrostedAppBar> createState() => _CosmicFrostedAppBarState();
}

class _CosmicFrostedAppBarState extends State<CosmicFrostedAppBar> {
  static FragmentProgram? _cachedProgram;
  static Future<FragmentProgram?>? _programLoad;

  FragmentShader? _shaderH;
  FragmentShader? _shaderV;

  @override
  void initState() {
    super.initState();
    if (ImageFilter.isShaderFilterSupported) {
      if (_cachedProgram != null) {
        _shaderH = _cachedProgram!.fragmentShader();
        _shaderV = _cachedProgram!.fragmentShader();
      } else {
        _loadShader();
      }
    }
  }

  Future<void> _loadShader() async {
    _programLoad ??= FragmentProgram.fromAsset('shaders/progressive_blur.frag')
        .then<FragmentProgram?>((p) => p, onError: (_) => null);
    final program = await _programLoad;
    if (program == null) return;
    _cachedProgram = program;
    if (!mounted) return;
    setState(() {
      _shaderH = program.fragmentShader();
      _shaderV = program.fragmentShader();
    });
  }

  @override
  void dispose() {
    _shaderH?.dispose();
    _shaderV?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final isDark = theme.brightness == Brightness.dark;
    final dpr = MediaQuery.devicePixelRatioOf(context);
    final overlayStyle = SystemUiOverlayStyle(
      statusBarColor: Colors.transparent,
      statusBarIconBrightness: isDark ? Brightness.light : Brightness.dark,
      statusBarBrightness: isDark ? Brightness.dark : Brightness.light,
      systemNavigationBarColor: Colors.transparent,
      systemNavigationBarIconBrightness: isDark
          ? Brightness.light
          : Brightness.dark,
      systemNavigationBarContrastEnforced: false,
    );

    return SliverAppBar(
      pinned: true,
      toolbarHeight: 74,
      systemOverlayStyle: overlayStyle,
      backgroundColor: Colors.transparent,
      surfaceTintColor: Colors.transparent,
      scrolledUnderElevation: 0,
      elevation: 0,
      titleSpacing: CosmicTheme.pagePadding,
      flexibleSpace: LayoutBuilder(
        builder: (context, constraints) {
          final headerHeightPx = constraints.maxHeight * dpr;
          final ImageFilter blurFilter;
          if (_shaderH != null &&
              _shaderV != null &&
              ImageFilter.isShaderFilterSupported) {
            // Indices 0..1 are uSize (auto-populated by Impeller).
            _shaderH!
              ..setFloat(2, headerHeightPx)
              ..setFloat(3, 1.0)
              ..setFloat(4, 0.0);
            _shaderV!
              ..setFloat(2, headerHeightPx)
              ..setFloat(3, 0.0)
              ..setFloat(4, 1.0);
            blurFilter = ImageFilter.compose(
              outer: ImageFilter.shader(_shaderV!),
              inner: ImageFilter.shader(_shaderH!),
            );
          } else {
            blurFilter = ImageFilter.blur(
              sigmaX: 10,
              sigmaY: 10,
              tileMode: TileMode.clamp,
            );
          }

          return ClipRect(
            child: BackdropFilter(
              filter: blurFilter,
              child: SizedBox.expand(
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      stops: const [0.0, 0.35, 0.58, 0.76, 0.88, 0.96, 1.0],
                      colors: [
                        scheme.surface.withValues(alpha: isDark ? 0.88 : 0.92),
                        scheme.surface.withValues(alpha: isDark ? 0.76 : 0.82),
                        scheme.surface.withValues(alpha: isDark ? 0.56 : 0.62),
                        scheme.surface.withValues(alpha: isDark ? 0.30 : 0.34),
                        scheme.surface.withValues(alpha: isDark ? 0.12 : 0.14),
                        scheme.surface.withValues(alpha: isDark ? 0.03 : 0.04),
                        scheme.surface.withValues(alpha: 0.0),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          );
        },
      ),
      title: Padding(
        padding: const EdgeInsets.only(bottom: 12),
        child: Text(
          'Kave Cosmic',
          style: theme.textTheme.headlineMedium?.copyWith(
            fontSize: 25,
            fontWeight: FontWeight.w800,
            letterSpacing: -0.7,
          ),
        ),
      ),
      actions: [
        if (widget.trailing != null)
          Padding(
            padding: const EdgeInsets.only(right: 16, bottom: 12),
            child: widget.trailing!,
          ),
      ],
    );
  }
}

class CosmicNavItem {
  const CosmicNavItem({
    required this.label,
    required this.icon,
    required this.selectedIcon,
  });

  final String label;
  final IconData icon;
  final IconData selectedIcon;
}

/// Floating frosted-glass pill navigation bar (ColorOS 15 / DSU Extended style).
class CosmicFloatingNavBar extends StatelessWidget {
  const CosmicFloatingNavBar({
    super.key,
    required this.items,
    required this.selectedIndex,
    required this.onSelected,
  });

  final List<CosmicNavItem> items;
  final int selectedIndex;
  final ValueChanged<int> onSelected;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final isDark = theme.brightness == Brightness.dark;
    final bottomInset = MediaQuery.paddingOf(context).bottom;

    return Padding(
      padding: EdgeInsets.fromLTRB(20, 0, 20, bottomInset + 12),
      child: DecoratedBox(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(30),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: isDark ? 0.32 : 0.08),
              blurRadius: 24,
              offset: const Offset(0, 8),
            ),
          ],
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(30),
          child: BackdropFilter(
            filter: ImageFilter.blur(sigmaX: 24, sigmaY: 24),
            child: Container(
              height: 64,
              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 6),
              decoration: BoxDecoration(
                color: scheme.surfaceContainerLow.withValues(
                  alpha: isDark ? 0.76 : 0.82,
                ),
                borderRadius: BorderRadius.circular(30),
                border: Border.all(
                  color: scheme.outlineVariant.withValues(
                    alpha: isDark ? 0.35 : 0.48,
                  ),
                  width: 1,
                ),
              ),
              child: Row(
                children: List.generate(items.length, (index) {
                  final item = items[index];
                  final selected = index == selectedIndex;
                  return Expanded(
                    child: GestureDetector(
                      behavior: HitTestBehavior.opaque,
                      onTap: () => onSelected(index),
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 240),
                        curve: Curves.easeOutCubic,
                        decoration: BoxDecoration(
                          color: selected
                              ? scheme.primaryContainer.withValues(alpha: 0.92)
                              : Colors.transparent,
                          borderRadius: BorderRadius.circular(24),
                        ),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            AnimatedScale(
                              scale: selected ? 1.06 : 0.96,
                              duration: const Duration(milliseconds: 220),
                              curve: Curves.easeOutCubic,
                              child: Icon(
                                selected ? item.selectedIcon : item.icon,
                                size: 21,
                                color: selected
                                    ? scheme.onPrimaryContainer
                                    : scheme.onSurfaceVariant,
                              ),
                            ),
                            const SizedBox(width: 6),
                            AnimatedDefaultTextStyle(
                              duration: const Duration(milliseconds: 200),
                              curve: Curves.easeOutCubic,
                              style:
                                  (theme.textTheme.labelMedium ??
                                          const TextStyle())
                                      .copyWith(
                                        fontSize: 13,
                                        fontWeight: selected
                                            ? FontWeight.w700
                                            : FontWeight.w500,
                                        color: selected
                                            ? scheme.onPrimaryContainer
                                            : scheme.onSurfaceVariant,
                                      ),
                              child: Text(item.label),
                            ),
                          ],
                        ),
                      ),
                    ),
                  );
                }),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
