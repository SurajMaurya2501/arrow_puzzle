import 'dart:math' as math;
import 'dart:ui';

import 'package:flame/components.dart';

import '../../theme/palette.dart';
import '../logic/arrow_model.dart';

/// Vector-rendered Linked Toggle Gate (Blue / Amber) sitting inside a grid cell.
///
/// - **Open:** dashed/ghosted translucent lane outline (arrows pass freely).
/// - **Closed:** solid glowing barrier bar with subtle lock chevron notches.
/// - Smoothly animates between open and closed states with fade + subtle scale.
class ToggleGateComponent extends PositionComponent {
  final ToggleGateEntity entity;
  ArrowPalette palette;
  double cellSize;
  bool _isOpen;

  /// `0.0` = closed, `1.0` = open.
  double _openProgress;

  final Paint _fillPaint = Paint()..style = PaintingStyle.fill;
  final Paint _strokePaint = Paint()
    ..style = PaintingStyle.stroke
    ..strokeCap = StrokeCap.round
    ..strokeJoin = StrokeJoin.round;
  final Path _chevronPath = Path();

  static const Color blueGateColor = Color(0xFF42A5F5);
  static const Color amberGateColor = Color(0xFFFFB74D);

  static Color colorForGroup(ToggleGroup group) => switch (group) {
        ToggleGroup.blue => blueGateColor,
        ToggleGroup.amber => amberGateColor,
        ToggleGroup.none => const Color(0xFF90A4AE),
      };

  ToggleGateComponent({
    required this.entity,
    required this.palette,
    required Vector2 homePosition,
    required this.cellSize,
    required bool isOpen,
  })  : _isOpen = isOpen,
        _openProgress = isOpen ? 1.0 : 0.0,
        super(
          position: homePosition.clone(),
          size: Vector2.all(cellSize),
          anchor: Anchor.center,
          priority: 5,
        );

  bool get isOpen => _isOpen;

  void setOpen(bool open) {
    _isOpen = open;
  }

  void updateLayout({
    required Vector2 newHomePosition,
    required double newCellSize,
  }) {
    position.setFrom(newHomePosition);
    cellSize = newCellSize;
    size = Vector2.all(cellSize);
  }

  void updatePalette(ArrowPalette newPalette) {
    palette = newPalette;
  }

  @override
  void update(double dt) {
    super.update(dt);
    final target = _isOpen ? 1.0 : 0.0;
    final diff = target - _openProgress;
    if (diff.abs() > 0.002) {
      final step = 1.0 - math.exp(-14.0 * dt);
      _openProgress += diff * step;
    } else {
      _openProgress = target;
    }
  }

  @override
  void render(Canvas canvas) {
    final gateColor = colorForGroup(entity.group);
    final half = cellSize * 0.5;
    final boxExtent = cellSize * 0.34;
    final rect = Rect.fromCenter(
      center: Offset(half, half),
      width: boxExtent * 2,
      height: boxExtent * 2,
    );
    final rrect = RRect.fromRectAndRadius(
      rect,
      Radius.circular((cellSize * 0.14).clamp(5.0, 9.0)),
    );

    final closedStrength = (1.0 - _openProgress).clamp(0.0, 1.0);
    final openStrength = _openProgress.clamp(0.0, 1.0);

    // Ghosted dashed outline (always subtle when open, fades out as closed bar fills).
    if (openStrength > 0.02) {
      _strokePaint
        ..color = gateColor.withValues(alpha: 0.36 * openStrength)
        ..strokeWidth = (cellSize * 0.036).clamp(1.4, 2.4);
      _drawDashedRRect(canvas, rrect, _strokePaint);

      _fillPaint.color = gateColor.withValues(alpha: 0.055 * openStrength);
      canvas.drawRRect(rrect, _fillPaint);
    }

    // Closed barrier bar + subtle chevron lock notches.
    if (closedStrength > 0.02) {
      final barHalfH = (cellSize * (0.14 + 0.06 * closedStrength)).clamp(6.0, 12.0);
      final barRect = RRect.fromRectAndRadius(
        Rect.fromCenter(
          center: Offset(half, half),
          width: boxExtent * 2 * (0.76 + 0.24 * closedStrength),
          height: barHalfH * 2,
        ),
        Radius.circular((cellSize * 0.10).clamp(4.0, 8.0)),
      );

      // Soft ambient glow behind the closed barrier.
      _fillPaint
        ..color = gateColor.withValues(alpha: 0.24 * closedStrength)
        ..maskFilter = MaskFilter.blur(BlurStyle.normal, cellSize * 0.08);
      canvas.drawRRect(barRect, _fillPaint);

      // Crisp solid body.
      _fillPaint
        ..maskFilter = null
        ..color = gateColor.withValues(
          alpha: (palette.isDark ? 0.88 : 0.84) * closedStrength,
        );
      canvas.drawRRect(barRect, _fillPaint);

      // Subtle lock chevron notches on both sides.
      final chevSize = (cellSize * 0.075).clamp(2.8, 5.0);
      _strokePaint
        ..color = const Color(0xFFFFFFFF).withValues(alpha: 0.85 * closedStrength)
        ..strokeWidth = (cellSize * 0.032).clamp(1.3, 2.2);

      _chevronPath
        ..reset()
        ..moveTo(half - chevSize * 1.15, half - chevSize * 0.7)
        ..lineTo(half - chevSize * 0.45, half)
        ..lineTo(half - chevSize * 1.15, half + chevSize * 0.7)
        ..moveTo(half + chevSize * 1.15, half - chevSize * 0.7)
        ..lineTo(half + chevSize * 0.45, half)
        ..lineTo(half + chevSize * 1.15, half + chevSize * 0.7);
      canvas.drawPath(_chevronPath, _strokePaint);
    }
  }

  void _drawDashedRRect(Canvas canvas, RRect rrect, Paint paint) {
    final path = Path()..addRRect(rrect);
    final metrics = path.computeMetrics();
    final dash = (cellSize * 0.13).clamp(4.0, 8.0);
    final gap = (cellSize * 0.10).clamp(3.0, 6.0);
    for (final metric in metrics) {
      var dist = 0.0;
      while (dist < metric.length) {
        final next = math.min(dist + dash, metric.length);
        canvas.drawPath(metric.extractPath(dist, next), paint);
        dist += dash + gap;
      }
    }
  }
}
