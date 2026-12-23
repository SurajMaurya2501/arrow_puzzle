import 'dart:math' as math;
import 'dart:ui';

import 'package:flame/components.dart';

import '../../theme/palette.dart';
import '../logic/arrow_model.dart';

/// Sleek metallic/cyan bumper/deflector mirror (`/` or `\`) rendered directly
/// on the Flame Canvas with subtle glow caps and a spark flash on bounce.
class DeflectorComponent extends PositionComponent {
  final DeflectorEntity entity;
  ArrowPalette palette;
  double cellSize;

  double _flash = 0.0;
  final Paint _glowPaint = Paint()
    ..style = PaintingStyle.stroke
    ..strokeCap = StrokeCap.round;
  final Paint _barPaint = Paint()
    ..style = PaintingStyle.stroke
    ..strokeCap = StrokeCap.round;
  final Paint _corePaint = Paint()
    ..style = PaintingStyle.stroke
    ..strokeCap = StrokeCap.round;
  final Paint _capPaint = Paint()..style = PaintingStyle.fill;

  DeflectorComponent({
    required this.entity,
    required this.palette,
    required Vector2 homePosition,
    required this.cellSize,
  }) : super(
          position: homePosition.clone(),
          size: Vector2.all(cellSize),
          anchor: Anchor.center,
          priority: 6,
        );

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

  /// Triggers a crisp spark flash when an arrow reflects off this mirror.
  void triggerSparkFlash() {
    _flash = 1.0;
  }

  @override
  void update(double dt) {
    super.update(dt);
    if (_flash > 0) {
      _flash = math.max(0.0, _flash - dt * 3.4);
    }
  }

  @override
  void render(Canvas canvas) {
    final half = cellSize * 0.5;
    final extent = cellSize * 0.30;

    final Offset p1;
    final Offset p2;
    if (entity.orientation == DeflectorOrientation.slash) {
      // `/` bottom-left to top-right
      p1 = Offset(half - extent, half + extent);
      p2 = Offset(half + extent, half - extent);
    } else {
      // `\` top-left to bottom-right
      p1 = Offset(half - extent, half - extent);
      p2 = Offset(half + extent, half + extent);
    }

    final barWidth = (cellSize * 0.082).clamp(2.6, 5.8);
    final flashBoost = _flash * _flash;

    // Subtle backing glow (brightens dramatically on bounce).
    _glowPaint
      ..color = Color.lerp(
        palette.deflectorGlow,
        palette.deflector.withValues(alpha: 0.72),
        flashBoost,
      )!
      ..strokeWidth = barWidth * (2.2 + flashBoost * 1.1)
      ..maskFilter = MaskFilter.blur(BlurStyle.normal, cellSize * (0.07 + flashBoost * 0.06));
    canvas.drawLine(p1, p2, _glowPaint);

    // Metallic/cyan main mirror segment.
    _barPaint
      ..color = Color.lerp(palette.deflector, const Color(0xFFFFFFFF), flashBoost * 0.55)!
      ..strokeWidth = barWidth;
    canvas.drawLine(p1, p2, _barPaint);

    // Crisp specular center highlight.
    _corePaint
      ..color = const Color(0xFFFFFFFF).withValues(alpha: 0.38 + flashBoost * 0.45)
      ..strokeWidth = (barWidth * 0.30).clamp(0.9, 1.8);
    canvas.drawLine(p1, p2, _corePaint);

    // Subtle glow caps at both ends so mirrors read cleanly against arrows.
    final capR = (barWidth * 0.58).clamp(1.8, 3.6);
    _capPaint.color = Color.lerp(palette.deflector, const Color(0xFFFFFFFF), 0.35 + flashBoost * 0.45)!;
    canvas.drawCircle(p1, capR, _capPaint);
    canvas.drawCircle(p2, capR, _capPaint);
  }
}
