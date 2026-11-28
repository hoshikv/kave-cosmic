import 'package:material_ui/material_ui.dart';

/// Squircle icon container matching ColorOS settings rhythm with Material You tones.
class CosmicIconBadge extends StatelessWidget {
  const CosmicIconBadge({
    super.key,
    required this.icon,
    this.active = false,
    this.tint,
  });

  final IconData icon;
  final bool active;
  final Color? tint;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final bg = active
        ? (tint ?? scheme.primaryContainer)
        : scheme.surfaceContainerHigh;
    final fg = active
        ? (tint != null ? scheme.onPrimary : scheme.onPrimaryContainer)
        : scheme.onSurfaceVariant;

    return AnimatedContainer(
      duration: const Duration(milliseconds: 200),
      curve: Curves.easeOutCubic,
      width: 38,
      height: 38,
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Icon(icon, size: 20, color: fg),
    );
  }
}

/// Tactile switch row with optional expandable tuning body underneath.
class CosmicSwitchTile extends StatelessWidget {
  const CosmicSwitchTile({
    super.key,
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.value,
    required this.onChanged,
    this.badge,
    this.expandedChild,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final bool value;
  final ValueChanged<bool> onChanged;
  final String? badge;
  final Widget? expandedChild;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        InkWell(
          onTap: () => onChanged(!value),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 13),
            child: Row(
              children: [
                CosmicIconBadge(icon: icon, active: value),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Flexible(
                            child: Text(
                              title,
                              style: theme.textTheme.titleMedium?.copyWith(
                                fontSize: 15,
                              ),
                            ),
                          ),
                          if (badge != null) ...[
                            const SizedBox(width: 8),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 7,
                                vertical: 2,
                              ),
                              decoration: BoxDecoration(
                                color: value
                                    ? scheme.primaryContainer
                                    : scheme.surfaceContainerHighest,
                                borderRadius: BorderRadius.circular(6),
                              ),
                              child: Text(
                                badge!,
                                style: theme.textTheme.labelSmall?.copyWith(
                                  fontWeight: FontWeight.w700,
                                  fontFeatures: const [
                                    FontFeature.tabularFigures(),
                                  ],
                                  color: value
                                      ? scheme.onPrimaryContainer
                                      : scheme.onSurfaceVariant,
                                ),
                              ),
                            ),
                          ],
                        ],
                      ),
                      const SizedBox(height: 2),
                      Text(
                        subtitle,
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: scheme.onSurfaceVariant,
                          height: 1.3,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 10),
                Switch.adaptive(value: value, onChanged: onChanged),
              ],
            ),
          ),
        ),
        if (expandedChild != null)
          AnimatedCrossFade(
            firstChild: const SizedBox.shrink(),
            secondChild: Container(
              width: double.infinity,
              color: scheme.surfaceContainer.withValues(alpha: 0.45),
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 14),
              child: expandedChild!,
            ),
            crossFadeState: value
                ? CrossFadeState.showSecond
                : CrossFadeState.showFirst,
            duration: const Duration(milliseconds: 220),
            sizeCurve: Curves.easeOutCubic,
          ),
      ],
    );
  }
}

/// Buttery-smooth precision slider tile: tracks drag locally at 120fps and
/// commits to the Rust/HAL backend on release (`onChangeEnd`) so dragging
/// never stutters on IPC.
class CosmicSliderTile extends StatefulWidget {
  const CosmicSliderTile({
    super.key,
    required this.title,
    required this.valueLabel,
    required this.value,
    required this.min,
    required this.max,
    required this.onChanged,
    this.valueLabelBuilder,
    this.divisions,
    this.subtitle,
    this.icon,
    this.compact = false,
  });

  final String title;
  final String valueLabel;
  final String Function(double)? valueLabelBuilder;
  final double value;
  final double min;
  final double max;
  final int? divisions;
  final ValueChanged<double> onChanged;
  final String? subtitle;
  final IconData? icon;
  final bool compact;

  @override
  State<CosmicSliderTile> createState() => _CosmicSliderTileState();
}

class _CosmicSliderTileState extends State<CosmicSliderTile> {
  double? _dragValue;
  bool _isDragging = false;
  int _changeEvents = 0;
  late double _targetValue;

  @override
  void initState() {
    super.initState();
    _targetValue = widget.value.clamp(widget.min, widget.max);
  }

  @override
  void didUpdateWidget(covariant CosmicSliderTile oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!_isDragging) {
      _targetValue = widget.value.clamp(widget.min, widget.max);
    }
  }

  double _snap(double raw) {
    final clamped = raw.clamp(widget.min, widget.max);
    final divs = widget.divisions;
    if (divs == null || divs <= 0) return clamped;
    final step = (widget.max - widget.min) / divs;
    if (step <= 0) return clamped;
    return (widget.min + ((clamped - widget.min) / step).round() * step).clamp(
      widget.min,
      widget.max,
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final displayTarget = _isDragging
        ? (_dragValue ?? _targetValue)
        : _targetValue;

    return Padding(
      padding: EdgeInsets.symmetric(
        horizontal: widget.compact ? 0 : 16,
        vertical: widget.compact ? 6 : 12,
      ),
      child: TweenAnimationBuilder<double>(
        tween: Tween<double>(end: displayTarget),
        duration: _isDragging
            ? Duration.zero
            : const Duration(milliseconds: 220),
        curve: Curves.easeOutCubic,
        builder: (context, animatedVal, _) {
          final snappedForLabel = _snap(animatedVal);
          final label = widget.valueLabelBuilder != null
              ? widget.valueLabelBuilder!(snappedForLabel)
              : widget.valueLabel;

          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  if (widget.icon != null) ...[
                    CosmicIconBadge(
                      icon: widget.icon!,
                      active: snappedForLabel > widget.min,
                    ),
                    const SizedBox(width: 14),
                  ],
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          widget.title,
                          style: widget.compact
                              ? theme.textTheme.labelLarge?.copyWith(
                                  color: scheme.onSurface,
                                )
                              : theme.textTheme.titleMedium?.copyWith(
                                  fontSize: 15,
                                ),
                        ),
                        if (widget.subtitle != null)
                          Text(
                            widget.subtitle!,
                            style: theme.textTheme.bodySmall?.copyWith(
                              color: scheme.onSurfaceVariant,
                            ),
                          ),
                      ],
                    ),
                  ),
                  AnimatedContainer(
                    duration: const Duration(milliseconds: 160),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: scheme.primaryContainer,
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Text(
                      label,
                      style: theme.textTheme.labelMedium?.copyWith(
                        color: scheme.onPrimaryContainer,
                        fontWeight: FontWeight.w700,
                        fontFeatures: const [FontFeature.tabularFigures()],
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 4),
              SliderTheme(
                data: theme.sliderTheme.copyWith(
                  trackHeight: 6,
                  thumbShape: const RoundSliderThumbShape(
                    enabledThumbRadius: 9,
                  ),
                  overlayShape: const RoundSliderOverlayShape(
                    overlayRadius: 18,
                  ),
                ),
                child: Slider(
                  value: animatedVal.clamp(widget.min, widget.max),
                  min: widget.min,
                  max: widget.max,
                  // Keep Slider continuous for liquid-smooth 120fps drag & tap glide;
                  // snap cleanly with easeOutCubic animation on release.
                  onChangeStart: (_) {
                    _changeEvents = 0;
                  },
                  onChanged: (v) {
                    _changeEvents++;
                    setState(() {
                      // First onChanged is often a direct tap; animate smoothly unless user actually drags.
                      if (_changeEvents > 1) {
                        _isDragging = true;
                        _dragValue = v;
                      } else {
                        _targetValue = v;
                      }
                    });
                  },
                  onChangeEnd: (v) {
                    final snapped = _snap(v);
                    setState(() {
                      _isDragging = false;
                      _dragValue = null;
                      _changeEvents = 0;
                      _targetValue = snapped;
                    });
                    widget.onChanged(snapped);
                  },
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}

/// Clean wrapping pill selector for multi-option modes (Tap Mode, Edge Filter, etc.).
class CosmicPillSelector<T> extends StatelessWidget {
  const CosmicPillSelector({
    super.key,
    required this.options,
    required this.selected,
    required this.labelBuilder,
    required this.onSelected,
  });

  final List<T> options;
  final T selected;
  final String Function(T) labelBuilder;
  final ValueChanged<T> onSelected;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;

    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: options.map((opt) {
        final isSelected = opt == selected;
        return Material(
          color: isSelected
              ? scheme.primaryContainer
              : scheme.surfaceContainerHigh,
          borderRadius: BorderRadius.circular(12),
          child: InkWell(
            borderRadius: BorderRadius.circular(12),
            onTap: () => onSelected(opt),
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 180),
              curve: Curves.easeOutCubic,
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(12),
                border: Border.all(
                  color: isSelected
                      ? scheme.primary.withValues(alpha: 0.55)
                      : Colors.transparent,
                ),
              ),
              child: Text(
                labelBuilder(opt),
                style: theme.textTheme.labelMedium?.copyWith(
                  fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
                  color: isSelected
                      ? scheme.onPrimaryContainer
                      : scheme.onSurfaceVariant,
                ),
              ),
            ),
          ),
        );
      }).toList(),
    );
  }
}
