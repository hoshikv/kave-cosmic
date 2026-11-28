import 'package:material_ui/material_ui.dart';

import '../../core/controller/cosmic_controller.dart';
import '../../core/models/cosmic_state.dart';
import '../../theme/cosmic_theme.dart';
import '../../widgets/coloros_card.dart';
import '../../widgets/control_tiles.dart';
import '../../widgets/frosted_chrome.dart';
import '../../widgets/motion.dart';
import '../../widgets/status_pill.dart';

class ProfilerPage extends StatelessWidget {
  const ProfilerPage({super.key, required this.controller});

  final CosmicController controller;

  @override
  Widget build(BuildContext context) {
    final profiler = controller.profiler;
    final touch = controller.touch;
    final telemetry = controller.telemetry;
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;

    return CustomScrollView(
      physics: const BouncingScrollPhysics(
        parent: AlwaysScrollableScrollPhysics(),
      ),
      slivers: [
        CosmicFrostedAppBar(
          trailing: CosmicStatusPill(
            icon: telemetry.halConnected
                ? Icons.verified_rounded
                : Icons.memory_rounded,
            label: telemetry.halConnected
                ? 'ICosmic AIDL'
                : profiler.profile.label,
            highlighted:
                telemetry.halConnected ||
                profiler.profile == PerformanceProfile.performance ||
                profiler.profile == PerformanceProfile.proGamer,
          ),
        ),
        SliverPadding(
          padding: const EdgeInsets.fromLTRB(
            CosmicTheme.pagePadding,
            6,
            CosmicTheme.pagePadding,
            116,
          ),
          sliver: SliverList.list(
            children: [
              // --- Compact Live Hardware Telemetry Card ---
              _LiveTelemetryCard(telemetry: telemetry, touch: touch),

              // --- Unified kave-thermalized Group (zero extra gap) ---
              const CosmicSectionHeader(
                title: 'kave-thermalized',
                topPadding: 14,
                bottomPadding: 6,
              ),
              ColorOsCardGroup(
                children: [
                  // 4-way ColorOS-synced Performance Profile Grid (padding: EdgeInsets.zero fixes top gap!)
                  Padding(
                    padding: const EdgeInsets.all(12),
                    child: _PerformanceProfileGrid(
                      selected: profiler.profile,
                      onSelected: controller.setPerformanceProfile,
                    ),
                  ),
                  CosmicSwitchTile(
                    icon: Icons.developer_board_rounded,
                    title: 'WALT & uclamp CPU Boost',
                    subtitle: 'Boost top-app/foreground uclamp floor and WALT upmigrate',
                    value: profiler.cpuBoostEnabled,
                    onChanged: controller.setCpuBoostEnabled,
                  ),
                  CosmicSwitchTile(
                    icon: Icons.graphic_eq_rounded,
                    title: 'GPU Frequency Lock',
                    subtitle: 'Prevent shader clock down-throttling during sustained frames',
                    value: profiler.gpuFreqLockEnabled,
                    onChanged: controller.setGpuFreqLockEnabled,
                  ),
                  CosmicSwitchTile(
                    icon: Icons.slow_motion_video_rounded,
                    title: 'Idle FPS Auto-Drop',
                    subtitle: 'Drop 120 Hz → 60 Hz when idle (<25% GPU), wake <1 ms on touch',
                    badge: profiler.idleFpsEnabled
                        ? '${(profiler.idleFpsTimeoutMs / 1000).toStringAsFixed(1)}s'
                        : 'Off',
                    value: profiler.idleFpsEnabled,
                    onChanged: controller.setIdleFpsEnabled,
                    expandedChild: CosmicPillSelector<int>(
                      options: const [1500, 3000, 5000, 10000],
                      selected: profiler.idleFpsTimeoutMs,
                      labelBuilder: (ms) =>
                          '${(ms / 1000).toStringAsFixed(1)}s',
                      onSelected: controller.setIdleFpsTimeoutMs,
                    ),
                  ),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      CosmicSliderTile(
                        icon: Icons.bolt_rounded,
                        title: 'Charging Control Speed',
                        subtitle: 'Auto → 18W → 33W → MAX',
                        valueLabel: profiler.chargingSpeed.label,
                        valueLabelBuilder: (v) =>
                            ChargingSpeed.values[v.round().clamp(0, 3)].label,
                        value: profiler.chargingSpeed.index.toDouble(),
                        min: 0,
                        max: 3,
                        divisions: 3,
                        onChanged: (v) => controller.setChargingSpeed(
                          ChargingSpeed.values[v.round().clamp(0, 3)],
                        ),
                      ),
                      AnimatedCrossFade(
                        firstChild: const SizedBox.shrink(),
                        secondChild: Padding(
                          padding: const EdgeInsets.fromLTRB(16, 0, 16, 14),
                          child: Row(
                            children: [
                              Text(
                                'Apply When',
                                style: theme.textTheme.labelMedium?.copyWith(
                                  color: scheme.onSurfaceVariant,
                                ),
                              ),
                              const Spacer(),
                              CosmicPillSelector<ChargingSpeedScope>(
                                options: ChargingSpeedScope.values,
                                selected: profiler.chargingSpeedScope,
                                labelBuilder: (s) => s.label,
                                onSelected: controller.setChargingSpeedScope,
                              ),
                            ],
                          ),
                        ),
                        crossFadeState:
                            profiler.chargingSpeed == ChargingSpeed.auto
                            ? CrossFadeState.showFirst
                            : CrossFadeState.showSecond,
                        duration: const Duration(milliseconds: 220),
                        sizeCurve: Curves.easeOutCubic,
                      ),
                    ],
                  ),
                  Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            CosmicIconBadge(
                              icon: Icons.refresh_rounded,
                              active:
                                  profiler.refreshRateMode !=
                                  RefreshRateMode.auto,
                            ),
                            const SizedBox(width: 14),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    'Refresh Rate Lock',
                                    style: theme.textTheme.titleMedium
                                        ?.copyWith(fontSize: 15),
                                  ),
                                  Text(
                                    'Target display refresh rate cap',
                                    style: theme.textTheme.bodySmall?.copyWith(
                                      color: scheme.onSurfaceVariant,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 12),
                        CosmicPillSelector<RefreshRateMode>(
                          options: RefreshRateMode.values,
                          selected: profiler.refreshRateMode,
                          labelBuilder: (m) => m.label,
                          onSelected: controller.setRefreshRateMode,
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const CosmicFooter(),
            ],
          ),
        ),
      ],
    );
  }
}

class _LiveTelemetryCard extends StatelessWidget {
  const _LiveTelemetryCard({required this.telemetry, required this.touch});

  final TelemetrySnapshot telemetry;
  final TouchConfig touch;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final isDark = theme.brightness == Brightness.dark;

    Widget stat(String label, String value) {
      return Expanded(
        child: SizedBox(
          height: 52,
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Text(
                label,
                textAlign: TextAlign.center,
                style: theme.textTheme.labelSmall?.copyWith(
                  color: scheme.onSurfaceVariant,
                ),
              ),
              const SizedBox(height: 2),
              AnimatedSwitcher(
                duration: const Duration(milliseconds: 200),
                child: Text(
                  value,
                  key: ValueKey('$label-$value'),
                  textAlign: TextAlign.center,
                  style: theme.textTheme.titleMedium?.copyWith(
                    fontSize: 15.5,
                    fontWeight: FontWeight.w700,
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
                ),
              ),
            ],
          ),
        ),
      );
    }

    final boardTemp = telemetry.boardTempC > 0
        ? '${telemetry.boardTempC.toStringAsFixed(1)}°C'
        : '--';

    final blueRing = isDark ? const Color(0xFF60A5FA) : const Color(0xFF2563EB);
    final redRing = isDark ? const Color(0xFFF87171) : const Color(0xFFDC2626);

    Widget circularStat(String label, int pct) {
      final clamped = pct.clamp(0, 100);
      final ringColor = clamped > 80 ? redRing : blueRing;
      return Expanded(
        child: Column(
          children: [
            SizedBox(
              width: 48,
              height: 48,
              child: TweenAnimationBuilder<double>(
                tween: Tween<double>(end: clamped / 100.0),
                duration: const Duration(milliseconds: 420),
                curve: Curves.easeOutCubic,
                builder: (context, val, _) {
                  return Stack(
                    alignment: Alignment.center,
                    children: [
                      SizedBox.expand(
                        child: CircularProgressIndicator(
                          value: val,
                          strokeWidth: 4.5,
                          strokeCap: StrokeCap.round,
                          backgroundColor: scheme.surfaceContainerHighest,
                          valueColor: AlwaysStoppedAnimation<Color>(ringColor),
                        ),
                      ),
                      Text(
                        '$clamped%',
                        style: theme.textTheme.labelMedium?.copyWith(
                          fontSize: 11.5,
                          fontWeight: FontWeight.w700,
                          color: scheme.onSurface,
                          fontFeatures: const [FontFeature.tabularFigures()],
                        ),
                      ),
                    ],
                  );
                },
              ),
            ),
            const SizedBox(height: 6),
            Text(
              label,
              style: theme.textTheme.labelSmall?.copyWith(
                color: scheme.onSurfaceVariant,
              ),
            ),
          ],
        ),
      );
    }

    return Container(
      padding: const EdgeInsets.fromLTRB(16, 14, 18, 14),
      decoration: BoxDecoration(
        color: scheme.surfaceContainerLow,
        borderRadius: BorderRadius.circular(CosmicTheme.cardRadius),
        border: Border.all(
          color: scheme.outlineVariant.withValues(alpha: isDark ? 0.32 : 0.45),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Vitalisation',
            style: theme.textTheme.titleMedium?.copyWith(fontSize: 14.5),
          ),
          const SizedBox(height: 12),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              circularStat('CPU Load', telemetry.cpuLoadPct),
              circularStat('GPU Busy', telemetry.gpuBusyPct),
              stat('Board', boardTemp),
              stat('Touch', touch.samplingRate.label),
            ],
          ),
        ],
      ),
    );
  }
}

class _PerformanceProfileGrid extends StatelessWidget {
  const _PerformanceProfileGrid({
    required this.selected,
    required this.onSelected,
  });

  final PerformanceProfile selected;
  final ValueChanged<PerformanceProfile> onSelected;

  IconData _iconFor(PerformanceProfile profile) => switch (profile) {
    PerformanceProfile.battery => Icons.eco_outlined,
    PerformanceProfile.balanced => Icons.balance_rounded,
    PerformanceProfile.performance => Icons.flash_on_rounded,
    PerformanceProfile.proGamer => Icons.sports_esports_rounded,
  };

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final isDark = theme.brightness == Brightness.dark;

    return GridView.builder(
      padding: EdgeInsets.zero,
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 2,
        mainAxisSpacing: 8,
        crossAxisSpacing: 8,
        mainAxisExtent: 86,
      ),
      itemCount: PerformanceProfile.values.length,
      itemBuilder: (context, index) {
        final profile = PerformanceProfile.values[index];
        final active = profile == selected;
        return CosmicPressScale(
          onTap: () => onSelected(profile),
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 220),
            curve: Curves.easeOutCubic,
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: active ? scheme.primaryContainer : scheme.surfaceContainer,
              borderRadius: BorderRadius.circular(18),
              border: Border.all(
                color: active
                    ? scheme.primary.withValues(alpha: 0.65)
                    : scheme.outlineVariant.withValues(
                        alpha: isDark ? 0.25 : 0.35,
                      ),
                width: active ? 1.3 : 1,
              ),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Icon(
                      _iconFor(profile),
                      size: 18,
                      color: active
                          ? scheme.onPrimaryContainer
                          : scheme.onSurfaceVariant,
                    ),
                    const Spacer(),
                    AnimatedScale(
                      scale: active ? 1.0 : 0.0,
                      duration: const Duration(milliseconds: 200),
                      curve: Curves.easeOutBack,
                      child: Icon(
                        Icons.check_circle_rounded,
                        size: 16,
                        color: scheme.primary,
                      ),
                    ),
                  ],
                ),
                const Spacer(),
                Text(
                  profile.label,
                  style: theme.textTheme.titleMedium?.copyWith(
                    fontSize: 14,
                    color: active
                        ? scheme.onPrimaryContainer
                        : scheme.onSurface,
                  ),
                ),
                Text(
                  profile.summary,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.bodySmall?.copyWith(
                    fontSize: 11,
                    color: active
                        ? scheme.onPrimaryContainer.withValues(alpha: 0.8)
                        : scheme.onSurfaceVariant,
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}
