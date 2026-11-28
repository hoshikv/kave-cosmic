import 'package:material_ui/material_ui.dart';

import '../core/models/cosmic_state.dart';

/// Live interactive touch pad that visually demonstrates the current
/// Edge Filter rejection bands and Touch Tolerance deadband radius.
class TouchVisualizerPad extends StatefulWidget {
  const TouchVisualizerPad({super.key, required this.touch});

  final TouchConfig touch;

  @override
  State<TouchVisualizerPad> createState() => _TouchVisualizerPadState();
}

class _TouchVisualizerPadState extends State<TouchVisualizerPad> {
  Offset? _downPos;
  Offset? _currentPos;
  final List<Offset> _trail = [];
  bool _rejectedByEdge = false;

  void _updatePointer(Offset local, Size size, {bool isDown = false}) {
    final edgeFrac = widget.touch.edgeFilterEnabled
        ? widget.touch.edgeFilterLevel.edgeFraction
        : 0.0;
    final edgePx = size.width * edgeFrac;
    final inEdge = local.dx < edgePx || local.dx > (size.width - edgePx);

    setState(() {
      if (isDown) {
        _downPos = local;
        _trail
          ..clear()
          ..add(local);
      } else {
        _trail.add(local);
        if (_trail.length > 28) {
          _trail.removeAt(0);
        }
      }
      _currentPos = local;
      _rejectedByEdge = inEdge;
    });
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final edgeFrac = widget.touch.edgeFilterEnabled
        ? widget.touch.edgeFilterLevel.edgeFraction
        : 0.0;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Text(
              'Interactive Touch Canvas',
              style: theme.textTheme.titleMedium?.copyWith(fontSize: 15),
            ),
            const Spacer(),
            Text(
              _currentPos == null
                  ? 'Drag inside pad'
                  : _rejectedByEdge
                  ? 'Edge Rejected'
                  : 'X ${_currentPos!.dx.round()} · Y ${_currentPos!.dy.round()}',
              style: theme.textTheme.labelSmall?.copyWith(
                fontWeight: FontWeight.w700,
                fontFeatures: const [FontFeature.tabularFigures()],
                color: _rejectedByEdge ? scheme.error : scheme.primary,
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),
        LayoutBuilder(
          builder: (context, constraints) {
            final size = Size(constraints.maxWidth, 148);
            return GestureDetector(
              onPanDown: (d) =>
                  _updatePointer(d.localPosition, size, isDown: true),
              onPanUpdate: (d) => _updatePointer(d.localPosition, size),
              onPanEnd: (_) => setState(() {
                _currentPos = null;
                _downPos = null;
                _rejectedByEdge = false;
              }),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(18),
                child: Container(
                  width: size.width,
                  height: size.height,
                  decoration: BoxDecoration(
                    color: scheme.surfaceContainer,
                    border: Border.all(
                      color: scheme.outlineVariant.withValues(alpha: 0.5),
                    ),
                    borderRadius: BorderRadius.circular(18),
                  ),
                  child: CustomPaint(
                    painter: _TouchPadPainter(
                      edgeFraction: edgeFrac,
                      toleranceRadius: 6.0 + widget.touch.touchTolerance * 3.0,
                      downPos: _downPos,
                      currentPos: _currentPos,
                      trail: _trail,
                      rejected: _rejectedByEdge,
                      primary: scheme.primary,
                      error: scheme.error,
                      gridColor: scheme.outlineVariant.withValues(alpha: 0.25),
                      edgeFill: scheme.tertiary.withValues(alpha: 0.16),
                      edgeStroke: scheme.tertiary.withValues(alpha: 0.55),
                    ),
                  ),
                ),
              ),
            );
          },
        ),
        const SizedBox(height: 8),
        Row(
          children: [
            Text(
              'Edge zone: ${widget.touch.edgeFilterEnabled ? widget.touch.edgeFilterLevel.label : 'Off'}',
              style: theme.textTheme.bodySmall,
            ),
            const Spacer(),
            Text(
              'Deadband: ${widget.touch.touchTolerance} px · ${widget.touch.samplingRate.label}',
              style: theme.textTheme.bodySmall?.copyWith(
                fontFeatures: const [FontFeature.tabularFigures()],
              ),
            ),
          ],
        ),
      ],
    );
  }
}

class _TouchPadPainter extends CustomPainter {
  const _TouchPadPainter({
    required this.edgeFraction,
    required this.toleranceRadius,
    required this.downPos,
    required this.currentPos,
    required this.trail,
    required this.rejected,
    required this.primary,
    required this.error,
    required this.gridColor,
    required this.edgeFill,
    required this.edgeStroke,
  });

  final double edgeFraction;
  final double toleranceRadius;
  final Offset? downPos;
  final Offset? currentPos;
  final List<Offset> trail;
  final bool rejected;
  final Color primary;
  final Color error;
  final Color gridColor;
  final Color edgeFill;
  final Color edgeStroke;

  @override
  void paint(Canvas canvas, Size size) {
    // Subtle precision grid
    final gridPaint = Paint()
      ..color = gridColor
      ..strokeWidth = 1;
    const step = 24.0;
    for (double x = step; x < size.width; x += step) {
      canvas.drawLine(Offset(x, 0), Offset(x, size.height), gridPaint);
    }
    for (double y = step; y < size.height; y += step) {
      canvas.drawLine(Offset(0, y), Offset(size.width, y), gridPaint);
    }

    // Edge filter rejection zones
    if (edgeFraction > 0) {
      final w = size.width * edgeFraction;
      final fill = Paint()..color = edgeFill;
      final stroke = Paint()
        ..color = edgeStroke
        ..strokeWidth = 1.4;
      canvas.drawRect(Rect.fromLTWH(0, 0, w, size.height), fill);
      canvas.drawRect(Rect.fromLTWH(size.width - w, 0, w, size.height), fill);
      canvas.drawLine(Offset(w, 0), Offset(w, size.height), stroke);
      canvas.drawLine(
        Offset(size.width - w, 0),
        Offset(size.width - w, size.height),
        stroke,
      );
    }

    // Trail path
    if (trail.length > 1) {
      final path = Path()..moveTo(trail.first.dx, trail.first.dy);
      for (var i = 1; i < trail.length; i++) {
        path.lineTo(trail[i].dx, trail[i].dy);
      }
      canvas.drawPath(
        path,
        Paint()
          ..color = (rejected ? error : primary).withValues(alpha: 0.45)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2.5
          ..strokeCap = StrokeCap.round
          ..strokeJoin = StrokeJoin.round,
      );
    }

    // Tolerance deadband circle around initial contact
    if (downPos != null) {
      canvas.drawCircle(
        downPos!,
        toleranceRadius,
        Paint()
          ..color = primary.withValues(alpha: 0.12)
          ..style = PaintingStyle.fill,
      );
      canvas.drawCircle(
        downPos!,
        toleranceRadius,
        Paint()
          ..color = primary.withValues(alpha: 0.55)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.2,
      );
    }

    // Active pointer indicator
    if (currentPos != null) {
      final color = rejected ? error : primary;
      canvas.drawCircle(
        currentPos!,
        9,
        Paint()..color = color.withValues(alpha: 0.22),
      );
      canvas.drawCircle(currentPos!, 4.5, Paint()..color = color);
    }
  }

  @override
  bool shouldRepaint(covariant _TouchPadPainter oldDelegate) => true;
}
