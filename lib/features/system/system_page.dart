import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/controller/cosmic_controller.dart';
import '../../theme/cosmic_theme.dart';
import '../../widgets/coloros_card.dart';
import '../../widgets/control_tiles.dart';
import '../../widgets/frosted_chrome.dart';
import '../../widgets/motion.dart';
import '../../widgets/status_pill.dart';

class SystemPage extends StatefulWidget {
  const SystemPage({super.key, required this.controller});

  final CosmicController controller;

  @override
  State<SystemPage> createState() => _SystemPageState();
}

class _SystemPageState extends State<SystemPage> {
  bool _showJsonInspector = false;

  Future<void> _exportConfig(BuildContext context) async {
    await Clipboard.setData(
      ClipboardData(text: widget.controller.prettyStateJson),
    );
    if (!context.mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Config JSON copied to clipboard'),
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  Future<void> _showImportDialog(BuildContext context) async {
    final textController = TextEditingController();
    final imported = await showDialog<bool>(
      context: context,
      builder: (ctx) {
        return AlertDialog(
          title: const Text('Import Config JSON'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: textController,
                maxLines: 6,
                style: const TextStyle(fontFamily: 'monospace', fontSize: 12),
                decoration: const InputDecoration(
                  hintText: 'Paste exported Kave Cosmic JSON...',
                  border: OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 8),
              Align(
                alignment: Alignment.centerRight,
                child: TextButton.icon(
                  onPressed: () async {
                    final clip = await Clipboard.getData(Clipboard.kTextPlain);
                    if (clip?.text != null) {
                      textController.text = clip!.text!;
                    }
                  },
                  icon: const Icon(Icons.content_paste_rounded, size: 16),
                  label: const Text('Paste'),
                ),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(ctx).pop(false),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: () {
                final ok = widget.controller.importConfigJson(
                  textController.text.trim(),
                );
                Navigator.of(ctx).pop(ok);
              },
              child: const Text('Import'),
            ),
          ],
        );
      },
    );
    textController.dispose();
    if (!context.mounted || imported == null) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          imported
              ? 'Config imported and applied'
              : 'Invalid config JSON format',
        ),
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final controller = widget.controller;
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;

    return CustomScrollView(
      physics: const BouncingScrollPhysics(
        parent: AlwaysScrollableScrollPhysics(),
      ),
      slivers: [
        CosmicFrostedAppBar(
          trailing: CosmicStatusPill(
            icon: controller.isNativeRustActive
                ? Icons.verified_outlined
                : Icons.code_rounded,
            label: controller.isNativeRustActive ? 'FFI' : 'UI Preview',
            highlighted: controller.isNativeRustActive,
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
              // --- Quick Presets (2x2 compact grid) ---
              const CosmicSectionHeader(title: 'Quick Presets'),
              ColorOsCardGroup(
                padding: const EdgeInsets.all(12),
                children: [
                  Column(
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: _PresetTile(
                              icon: Icons.wb_sunny_outlined,
                              label: 'Daily Balanced',
                              onTap: () => controller.applyPreset('daily'),
                            ),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: _PresetTile(
                              icon: Icons.gps_fixed_rounded,
                              label: 'Competitive FPS',
                              onTap: () =>
                                  controller.applyPreset('competitive_fps'),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      Row(
                        children: [
                          Expanded(
                            child: _PresetTile(
                              icon: Icons.sports_esports_outlined,
                              label: 'MOBA Control',
                              onTap: () =>
                                  controller.applyPreset('moba_control'),
                            ),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: _PresetTile(
                              icon: Icons.eco_outlined,
                              label: 'Battery Saver',
                              onTap: () =>
                                  controller.applyPreset('battery_saver'),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ],
              ),

              // --- Material You x ColorOS Appearance ---
              const CosmicSectionHeader(title: 'Appearance'),
              ColorOsCardGroup(
                children: [
                  Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Theme Mode',
                          style: theme.textTheme.titleMedium?.copyWith(
                            fontSize: 15,
                          ),
                        ),
                        const SizedBox(height: 10),
                        SizedBox(
                          width: double.infinity,
                          child: SegmentedButton<ThemeMode>(
                            showSelectedIcon: false,
                            segments: const [
                              ButtonSegment(
                                value: ThemeMode.system,
                                label: Text('System'),
                              ),
                              ButtonSegment(
                                value: ThemeMode.light,
                                label: Text('Light'),
                              ),
                              ButtonSegment(
                                value: ThemeMode.dark,
                                label: Text('Dark'),
                              ),
                            ],
                            selected: {controller.themeMode},
                            onSelectionChanged: (set) =>
                                controller.setThemeMode(set.first),
                          ),
                        ),
                      ],
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Material You Accent Seed',
                          style: theme.textTheme.titleMedium?.copyWith(
                            fontSize: 15,
                          ),
                        ),
                        const SizedBox(height: 12),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: CosmicAccent.values.map((accent) {
                            final selected = controller.accent == accent;
                            return GestureDetector(
                              onTap: () => controller.setAccent(accent),
                              child: Column(
                                children: [
                                  AnimatedContainer(
                                    duration: const Duration(milliseconds: 200),
                                    width: 40,
                                    height: 40,
                                    decoration: BoxDecoration(
                                      color: accent.seed,
                                      shape: BoxShape.circle,
                                      border: Border.all(
                                        color: selected
                                            ? scheme.onSurface
                                            : Colors.transparent,
                                        width: 2.5,
                                      ),
                                    ),
                                    child: selected
                                        ? const Icon(
                                            Icons.check_rounded,
                                            size: 20,
                                            color: Colors.white,
                                          )
                                        : null,
                                  ),
                                  const SizedBox(height: 6),
                                  Text(
                                    accent.label.split(' ').first,
                                    style: theme.textTheme.labelSmall?.copyWith(
                                      fontWeight: selected
                                          ? FontWeight.w700
                                          : FontWeight.w500,
                                    ),
                                  ),
                                ],
                              ),
                            );
                          }).toList(),
                        ),
                      ],
                    ),
                  ),
                  CosmicSwitchTile(
                    icon: Icons.vibration_rounded,
                    title: 'Tactile Haptics',
                    subtitle:
                        'Crisp haptic feedback on toggles and profile switches',
                    value: controller.hapticsEnabled,
                    onChanged: controller.setHapticsEnabled,
                  ),
                ],
              ),

              // --- Core & Backend Diagnostics ---
              const CosmicSectionHeader(title: 'Core'),
              ColorOsCardGroup(
                children: [
                  _InfoRow(
                    icon: Icons.hub_outlined,
                    title: 'Runtime',
                    value: controller.isNativeRustActive
                        ? 'libkave_cosmic_core.so (FFI)'
                        : 'Dart Mirror Fallback',
                  ),
                  _InfoRow(
                    icon: Icons.layers_outlined,
                    title: 'Hardware Backend',
                    value:
                        '${controller.state.backendMode} (rev ${controller.state.revision})',
                  ),
                  const _InfoRow(
                    icon: Icons.dns_outlined,
                    title: 'Core',
                    value: 'vendor.hoshikv.cosmic.ICosmic/default',
                  ),
                  _InfoRow(
                    icon: Icons.tag_rounded,
                    title: 'Core Version',
                    value: 'v${controller.coreVersion}',
                  ),
                  const _InfoRow(
                    icon: Icons.person_outline_rounded,
                    title: 'Maintainer',
                    value: '@hoshikv',
                  ),
                  InkWell(
                    onTap: () => setState(
                      () => _showJsonInspector = !_showJsonInspector,
                    ),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 14,
                      ),
                      child: Row(
                        children: [
                          CosmicIconBadge(
                            icon: Icons.data_object_rounded,
                            active: _showJsonInspector,
                          ),
                          const SizedBox(width: 14),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'Inspect Rust State Payload',
                                  style: theme.textTheme.titleMedium?.copyWith(
                                    fontSize: 15,
                                  ),
                                ),
                                Text(
                                  'Live JSON snapshot ready for kernel / sysfs binding',
                                  style: theme.textTheme.bodySmall,
                                ),
                              ],
                            ),
                          ),
                          Icon(
                            _showJsonInspector
                                ? Icons.expand_less_rounded
                                : Icons.expand_more_rounded,
                            color: scheme.onSurfaceVariant,
                          ),
                        ],
                      ),
                    ),
                  ),
                  if (_showJsonInspector)
                    Container(
                      width: double.infinity,
                      color: scheme.surfaceContainer,
                      padding: const EdgeInsets.all(14),
                      child: SelectableText(
                        controller.prettyStateJson,
                        style: theme.textTheme.bodySmall?.copyWith(
                          fontFamily: 'monospace',
                          fontSize: 11.5,
                          color: scheme.onSurface,
                        ),
                      ),
                    ),
                ],
              ),

              const SizedBox(height: 14),
              Row(
                children: [
                  Expanded(
                    child: FilledButton.tonalIcon(
                      onPressed: () => _exportConfig(context),
                      icon: const Icon(Icons.upload_rounded, size: 18),
                      label: const Text('Export Config'),
                      style: FilledButton.styleFrom(
                        minimumSize: const Size.fromHeight(48),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(16),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: FilledButton.tonalIcon(
                      onPressed: () => _showImportDialog(context),
                      icon: const Icon(Icons.download_rounded, size: 18),
                      label: const Text('Import Config'),
                      style: FilledButton.styleFrom(
                        minimumSize: const Size.fromHeight(48),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(16),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              FilledButton.tonalIcon(
                onPressed: controller.resetDefaults,
                icon: const Icon(Icons.restart_alt_rounded),
                label: const Text('Reset All Controls to Defaults'),
                style: FilledButton.styleFrom(
                  minimumSize: const Size.fromHeight(52),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(18),
                  ),
                ),
              ),
              const CosmicFooter(),
            ],
          ),
        ),
      ],
    );
  }
}

class _PresetTile extends StatelessWidget {
  const _PresetTile({
    required this.icon,
    required this.label,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    return CosmicPressScale(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        decoration: BoxDecoration(
          color: scheme.surfaceContainer,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: scheme.outlineVariant.withValues(alpha: 0.4),
          ),
        ),
        child: Row(
          children: [
            Icon(icon, size: 18, color: scheme.primary),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: theme.textTheme.labelLarge?.copyWith(
                  fontSize: 13,
                  color: scheme.onSurface,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _InfoRow extends StatelessWidget {
  const _InfoRow({
    required this.icon,
    required this.title,
    required this.value,
  });

  final IconData icon;
  final String title;
  final String value;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 13),
      child: Row(
        children: [
          CosmicIconBadge(icon: icon),
          const SizedBox(width: 14),
          Text(
            title,
            style: theme.textTheme.titleMedium?.copyWith(fontSize: 14.5),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              value,
              textAlign: TextAlign.end,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: theme.textTheme.bodySmall?.copyWith(
                fontWeight: FontWeight.w600,
                fontFeatures: const [FontFeature.tabularFigures()],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
