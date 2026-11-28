import 'package:material_ui/material_ui.dart';

import '../../core/controller/cosmic_controller.dart';
import '../../core/models/cosmic_state.dart';
import '../../theme/cosmic_theme.dart';
import '../../widgets/coloros_card.dart';
import '../../widgets/control_tiles.dart';
import '../../widgets/frosted_chrome.dart';
import '../../widgets/motion.dart';
import '../../widgets/touch_visualizer.dart';

class TouchPage extends StatelessWidget {
  const TouchPage({super.key, required this.controller});

  final CosmicController controller;

  @override
  Widget build(BuildContext context) {
    final touch = controller.touch;
    final theme = Theme.of(context);

    return CustomScrollView(
      physics: const BouncingScrollPhysics(
        parent: AlwaysScrollableScrollPhysics(),
      ),
      slivers: [
        const CosmicFrostedAppBar(),
        SliverPadding(
          padding: const EdgeInsets.fromLTRB(
            CosmicTheme.pagePadding,
            6,
            CosmicTheme.pagePadding,
            116,
          ),
          sliver: SliverList.list(
            children: [
              // --- Unified Touch Engine Group ---
              const CosmicSectionHeader(
                title: 'Touch Engine',
                topPadding: 6,
                bottomPadding: 6,
              ),
              ColorOsCardGroup(
                children: [
                  _CompactSamplingRateRow(
                    touch: touch,
                    onRateChanged: controller.setSamplingRate,
                  ),
                  CosmicSwitchTile(
                    icon: Icons.power_settings_new_rounded,
                    title: 'Double Tap to Wake',
                    subtitle:
                        'Wake screen with two quick taps while display is off',
                    value: touch.doubleTapToWake,
                    onChanged: controller.setDoubleTapToWake,
                  ),
                  CosmicSwitchTile(
                    icon: Icons.sports_esports_rounded,
                    title: 'Touch Game',
                    subtitle: 'Low-latency gaming touch synced with 240/500 Hz polling',
                    value: touch.touchGameEnabled,
                    onChanged: controller.setTouchGameEnabled,
                  ),
                  CosmicSliderTile(
                    icon: Icons.gps_fixed_rounded,
                    title: 'Touch Aim',
                    subtitle: 'Micro-aim interpolation and fine crosshair stabilization',
                    valueLabel: touch.touchAimStrength == 0
                        ? 'Off'
                        : '${touch.touchAimStrength}%',
                    valueLabelBuilder: (v) =>
                        v.round() == 0 ? 'Off' : '${v.round()}%',
                    value: touch.touchAimStrength.toDouble(),
                    min: 0,
                    max: 100,
                    divisions: 20,
                    onChanged: (v) => controller.setTouchAimStrength(v.round()),
                  ),
                  CosmicSliderTile(
                    icon: Icons.radar_rounded,
                    title: 'Touch Tolerance',
                    subtitle: 'Movement deadband before micro-drift registers as swipe',
                    valueLabel: '${touch.touchTolerance} px',
                    valueLabelBuilder: (v) => '${v.round()} px',
                    value: touch.touchTolerance.toDouble(),
                    min: 0,
                    max: 10,
                    divisions: 10,
                    onChanged: (v) => controller.setTouchTolerance(v.round()),
                  ),
                  CosmicSliderTile(
                    icon: Icons.tune_rounded,
                    title: 'Tracking Sensitivity',
                    subtitle: 'Touch up-threshold responsiveness level',
                    valueLabel: 'Lv ${touch.expertSensitivity}',
                    valueLabelBuilder: (v) => 'Lv ${v.round()}',
                    value: touch.expertSensitivity.toDouble(),
                    min: 1,
                    max: 5,
                    divisions: 4,
                    onChanged: (v) =>
                        controller.setExpertSensitivity(v.round()),
                  ),
                  Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            CosmicIconBadge(
                              icon: Icons.ads_click_rounded,
                              active: touch.tapMode != TapMode.standard,
                            ),
                            const SizedBox(width: 14),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    'Tap Mode',
                                    style: theme.textTheme.titleMedium
                                        ?.copyWith(fontSize: 15),
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    touch.tapMode.description,
                                    style: theme.textTheme.bodySmall,
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 12),
                        CosmicPillSelector<TapMode>(
                          options: TapMode.values,
                          selected: touch.tapMode,
                          labelBuilder: (m) => m.label,
                          onSelected: controller.setTapMode,
                        ),
                      ],
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            CosmicIconBadge(
                              icon: Icons.border_vertical_rounded,
                              active:
                                  touch.edgeFilterLevel != EdgeFilterLevel.off,
                            ),
                            const SizedBox(width: 14),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    'Edge Filter',
                                    style: theme.textTheme.titleMedium
                                        ?.copyWith(fontSize: 15),
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    'Palm and bezel mistouch rejection along curved screen edges',
                                    style: theme.textTheme.bodySmall,
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 12),
                        CosmicPillSelector<EdgeFilterLevel>(
                          options: EdgeFilterLevel.values,
                          selected: touch.edgeFilterLevel,
                          labelBuilder: (e) => e.label,
                          onSelected: controller.setEdgeFilterLevel,
                        ),
                      ],
                    ),
                  ),
                ],
              ),

              // --- Live Touch Pad ---
              const CosmicSectionHeader(title: 'Live Calibration Pad'),
              ColorOsCardGroup(
                padding: const EdgeInsets.all(16),
                children: [TouchVisualizerPad(touch: touch)],
              ),
              const CosmicFooter(),
            ],
          ),
        ),
      ],
    );
  }
}

class _CompactSamplingRateRow extends StatelessWidget {
  const _CompactSamplingRateRow({
    required this.touch,
    required this.onRateChanged,
  });

  final TouchConfig touch;
  final ValueChanged<TouchSamplingRate> onRateChanged;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 13),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              CosmicIconBadge(
                icon: Icons.speed_rounded,
                active: touch.samplingRate == TouchSamplingRate.hz500,
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Touch Sampling Rate',
                      style: theme.textTheme.titleMedium?.copyWith(
                        fontSize: 15,
                      ),
                    ),
                    Text(
                      '${touch.samplingRate.interval} · ${touch.samplingRate.subtitle}',
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: scheme.onSurfaceVariant,
                        fontFeatures: const [FontFeature.tabularFigures()],
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Row(
            children: TouchSamplingRate.values.map((rate) {
              final selected = touch.samplingRate == rate;
              return Expanded(
                child: Padding(
                  padding: EdgeInsets.only(
                    right: rate == TouchSamplingRate.hz240 ? 6 : 0,
                    left: rate == TouchSamplingRate.hz500 ? 6 : 0,
                  ),
                  child: CosmicPressScale(
                    onTap: () => onRateChanged(rate),
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 200),
                      curve: Curves.easeOutCubic,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 10,
                      ),
                      decoration: BoxDecoration(
                        color: selected
                            ? scheme.primaryContainer
                            : scheme.surfaceContainer,
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(
                          color: selected
                              ? scheme.primary.withValues(alpha: 0.6)
                              : Colors.transparent,
                          width: 1.2,
                        ),
                      ),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Text(
                            rate.label,
                            style: theme.textTheme.labelLarge?.copyWith(
                              fontSize: 13.5,
                              fontFeatures: const [
                                FontFeature.tabularFigures(),
                              ],
                              color: selected
                                  ? scheme.onPrimaryContainer
                                  : scheme.onSurface,
                            ),
                          ),
                          const SizedBox(width: 6),
                          Text(
                            rate.interval,
                            style: theme.textTheme.labelSmall?.copyWith(
                              fontFeatures: const [
                                FontFeature.tabularFigures(),
                              ],
                              color: selected
                                  ? scheme.onPrimaryContainer.withValues(
                                      alpha: 0.78,
                                    )
                                  : scheme.onSurfaceVariant,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              );
            }).toList(),
          ),
        ],
      ),
    );
  }
}
