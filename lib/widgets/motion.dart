import 'package:material_ui/material_ui.dart';

/// Tactile press-scale wrapper giving cards & selectors a crisp spring response.
class CosmicPressScale extends StatefulWidget {
  const CosmicPressScale({
    super.key,
    required this.child,
    required this.onTap,
    this.pressedScale = 0.965,
  });

  final Widget child;
  final VoidCallback onTap;
  final double pressedScale;

  @override
  State<CosmicPressScale> createState() => _CosmicPressScaleState();
}

class _CosmicPressScaleState extends State<CosmicPressScale> {
  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTapDown: (_) => setState(() => _pressed = true),
      onTapUp: (_) => setState(() => _pressed = false),
      onTapCancel: () => setState(() => _pressed = false),
      onTap: widget.onTap,
      child: AnimatedScale(
        scale: _pressed ? widget.pressedScale : 1.0,
        duration: const Duration(milliseconds: 140),
        curve: Curves.easeOutCubic,
        child: widget.child,
      ),
    );
  }
}
