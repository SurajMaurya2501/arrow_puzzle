import 'dart:math' as math;
import 'dart:ui';

import 'package:flame/components.dart';
import 'package:flame/effects.dart';
import 'package:flame/events.dart';
import 'package:flutter/animation.dart' show Curves;

import '../../theme/arrow_skins.dart';
import '../../theme/palette.dart';
import '../logic/arrow_model.dart';

/// Callback fired when the player taps an active [ArrowComponent].
typedef ArrowTapHandler = void Function(String arrowId);

/// Vector-drawn arrow tile rendered on the Flame Canvas with smooth
/// entrance, escape, shake, flash, rotation, and hint animations.
class ArrowComponent extends PositionComponent with TapCallbacks, HasPaint {
  ArrowEntity entity;
  ArrowPalette palette;
  ArrowSkin skin;
  final ArrowTapHandler onTapArrow;

  Vector2 homePosition;
  double cellSize;

  bool isEscaping = false;
  bool isHinted = false;
  bool _hintRequiresRotation = false;
  bool isSpotlighted = false;
  Color? _spotlightColor;
  double _animTime = 0;
  double _visualAngle;
  double _targetAngle;
  double _trailAlpha = 0;
  double _unlockPulse = 0;
  Color _flashTint = const Color(0x00000000);
  // Active escape path points in world space for bent mirror trails.
  final List<Offset> _escapePathHistory = [];
  static const int _maxTrailPoints = 18;

  final Paint _strokePaint = Paint()
    ..style = PaintingStyle.stroke
    ..strokeCap = StrokeCap.round
    ..strokeJoin = StrokeJoin.round;
  final Paint _fillPaint = Paint()..style = PaintingStyle.fill;
  final Paint _glowPaint = Paint()..style = PaintingStyle.stroke;
  final Path _arrowPath = Path();
  final Path _pivotHeadPath = Path();
  final Path _trailPath = Path();

  Effect? _shakeEffect;
  Effect? _flashEffect;
  Effect? _pulseEffect;

  // Driven directly in update() instead of ScaleEffect(startDelay: ...) so a
  // frame-time spike (e.g. during daily puzzle generation) can never skip
  // apply(1.0) and leave an arrow permanently stuck at scale zero.
  static const double _entranceDuration = 0.30;
  final double _entranceDelay;
  double _entranceElapsed = 0;
  bool _isEntering = true;

  ArrowComponent({
    required this.entity,
    required this.palette,
    this.skin = ArrowSkin.classicSlate,
    required this.homePosition,
    required this.cellSize,
    required this.onTapArrow,
    required double entranceDelay,
  }) : _visualAngle = entity.direction.angleRadians,
       _targetAngle = entity.direction.angleRadians,
       _entranceDelay = entranceDelay,
       super(
         position: homePosition.clone(),
         size: Vector2.all(cellSize),
         anchor: Anchor.center,
         scale: Vector2.zero(),
         priority: 10,
       ) {
    // Initialize HasPaint color with full white so ColorEffect tints cleanly.
    paint = Paint()..color = const Color(0x00000000);
  }

  /// Syncs layout metrics when the viewport resizes.
  void updateLayout({
    required Vector2 newHomePosition,
    required double newCellSize,
  }) {
    homePosition = newHomePosition.clone();
    cellSize = newCellSize;
    size = Vector2.all(cellSize);
    if (!isEscaping) {
      // Cancel any stale shake before snapping to new layout center.
      children.whereType<MoveEffect>().forEach((e) => e.removeFromParent());
      position.setFrom(homePosition);
    }
  }

  void updatePalette(ArrowPalette newPalette) {
    palette = newPalette;
  }

  void updateSkin(ArrowSkin newSkin) {
    skin = newSkin;
  }

  void syncEntity(ArrowEntity updated, {bool animateUnlock = false}) {
    final wasLocked = entity.isLocked;
    final dirChanged = entity.direction != updated.direction;
    entity = updated;

    if (dirChanged) {
      _targetAngle =
          _visualAngle +
          _shortestClockwiseDelta(_visualAngle, updated.direction.angleRadians);
    }

    if (animateUnlock && wasLocked && !updated.isLocked) {
      _unlockPulse = 1.0;
      _replacePulseEffect(
        ScaleEffect.to(
          Vector2.all(1.18),
          EffectController(
            duration: 0.14,
            reverseDuration: 0.18,
            curve: Curves.easeOutCubic,
          ),
        ),
      );
    }
  }

  /// Smoothly rotates this pivot arrow clockwise (or backwards on undo).
  void rotateTo(ArrowEntity updated, {bool counterClockwise = false}) {
    entity = updated;
    if (counterClockwise) {
      _targetAngle -= math.pi / 2;
    } else {
      _targetAngle += math.pi / 2;
    }

    _replacePulseEffect(
      ScaleEffect.to(
        Vector2.all(1.12),
        EffectController(
          duration: 0.08,
          reverseDuration: 0.12,
          curve: Curves.easeOutCubic,
        ),
      ),
    );
  }

  /// Highlights this arrow with a calm breathing glow.
  void setHint(bool hinted, {bool requiresRotation = false}) {
    isHinted = hinted;
    _hintRequiresRotation = requiresRotation;
  }

  /// Displays a soft first-encounter spotlight breathing ring around the arrow.
  void setSpotlight(bool active, {Color? color}) {
    isSpotlighted = active;
    _spotlightColor = color;
  }

  /// Launches the arrow off-board using `Curves.easeInCubic`.
  void playEscapeAnimation({
    required Vector2 exitPosition,
    required void Function() onComplete,
  }) {
    playEscapeAlongPath(
      waypoints: [exitPosition],
      segmentDirections: [entity.direction],
      hitDeflectorIds: const [],
      onHitDeflector: null,
      onComplete: onComplete,
    );
  }

  /// Launches the arrow smoothly along a segmented polyline path bending at
  /// deflector mirrors, firing [onHitDeflector] as each mirror is reached.
  void playEscapeAlongPath({
    required List<Vector2> waypoints,
    required List<Direction> segmentDirections,
    required List<String> hitDeflectorIds,
    void Function(String deflectorId)? onHitDeflector,
    required void Function() onComplete,
  }) {
    isEscaping = true;
    isHinted = false;
    _isEntering = false;
    priority = 20;
    _trailAlpha = 1.0;
    _escapePathHistory
      ..clear()
      ..add(Offset(homePosition.x, homePosition.y));

    // Remove pending entrance/shake effects for crisp liftoff.
    children.whereType<MoveEffect>().forEach((e) => e.removeFromParent());
    children.whereType<ScaleEffect>().forEach((e) => e.removeFromParent());
    scale.setValues(1.0, 1.0);
    position.setFrom(homePosition);

    final effects = <Effect>[
      ScaleEffect.to(
        Vector2.all(1.08),
        EffectController(duration: 0.045, curve: Curves.easeOut),
      ),
    ];

    var prev = homePosition.clone();
    final isBounced = waypoints.length > 1;

    // Compute proportional durations so speed feels fluid and brisk.
    final distances = <double>[];
    var totalDist = 0.0;
    for (final wp in waypoints) {
      final d = prev.distanceTo(wp);
      distances.add(d);
      totalDist += d;
      prev = wp;
    }
    final totalDuration = isBounced
        ? (0.28 + (waypoints.length - 1) * 0.08).clamp(0.32, 0.56)
        : 0.30;

    for (var i = 0; i < waypoints.length; i++) {
      final wp = waypoints[i];
      final segFrac = totalDist > 0.001
          ? distances[i] / totalDist
          : 1.0 / waypoints.length;
      final segDur = math.max(0.055, totalDuration * segFrac);
      final isFirst = i == 0;
      final isLast = i == waypoints.length - 1;
      final curve = !isBounced
          ? Curves.easeInCubic
          : (isFirst
                ? Curves.easeInQuad
                : (isLast ? Curves.easeInQuad : Curves.linear));

      final nextDir = (i + 1 < segmentDirections.length)
          ? segmentDirections[i + 1]
          : null;
      final deflId = (i < hitDeflectorIds.length) ? hitDeflectorIds[i] : null;

      effects.add(
        MoveEffect.to(
          wp.clone(),
          EffectController(duration: segDur, curve: curve),
          onComplete: () {
            if (deflId != null && onHitDeflector != null) {
              onHitDeflector(deflId);
            }
            if (nextDir != null) {
              _targetAngle = nextDir.angleRadians;
              _visualAngle = _shortestSnapAngle(
                _visualAngle,
                nextDir.angleRadians,
              );
            }
            if (isLast) {
              onComplete();
            }
          },
        ),
      );
    }

    add(SequenceEffect(effects));
  }

  double _shortestSnapAngle(double from, double to) {
    // Keep visual angle close to target so interpolation snaps cleanly around mirror corners.
    var diff = (to - from) % (math.pi * 2);
    if (diff > math.pi) diff -= math.pi * 2;
    if (diff < -math.pi) diff += math.pi * 2;
    return from + diff * 0.35;
  }

  /// Plays a crisp directional shake + coral-red [ColorEffect] flash.
  void playBlockedAnimation() {
    if (isEscaping) return;
    _shakeEffect?.removeFromParent();
    _flashEffect?.removeFromParent();
    position.setFrom(homePosition);

    final dx = entity.direction.dCol.toDouble();
    final dy = entity.direction.dRow.toDouble();
    // Blend slight forward bump with crisp lateral shake.
    final bump = cellSize * 0.11;
    final shake = cellSize * 0.085;
    final perpX = dy;
    final perpY = -dx;

    final shakeSequence = SequenceEffect([
      MoveEffect.by(
        Vector2(dx * bump, dy * bump),
        EffectController(duration: 0.045, curve: Curves.easeOut),
      ),
      MoveEffect.to(
        Vector2(homePosition.x + perpX * shake, homePosition.y + perpY * shake),
        EffectController(duration: 0.045),
      ),
      MoveEffect.to(
        Vector2(homePosition.x - perpX * shake, homePosition.y - perpY * shake),
        EffectController(duration: 0.05),
      ),
      MoveEffect.to(
        Vector2(
          homePosition.x + perpX * shake * 0.55,
          homePosition.y + perpY * shake * 0.55,
        ),
        EffectController(duration: 0.045),
      ),
      MoveEffect.to(
        homePosition.clone(),
        EffectController(duration: 0.055, curve: Curves.easeOut),
      ),
    ]);
    _shakeEffect = shakeSequence;
    add(shakeSequence);

    // Use Flame's ColorEffect to flash coral-red smoothly via tint().
    _flashTint = const Color(0x00000000);
    final flash = ColorEffect(
      palette.error,
      EffectController(
        duration: 0.09,
        reverseDuration: 0.18,
        curve: Curves.easeOut,
      ),
      opacityFrom: 0.0,
      opacityTo: 0.92,
      onComplete: () => _flashTint = const Color(0x00000000),
    );
    _flashEffect = flash;
    add(flash);
  }

  @override
  void tint(Color color, {Object? paintId}) {
    _flashTint = color;
    super.tint(color, paintId: paintId);
  }

  /// Gentle empathy pulse (used on blockers and matching keys when locked).
  void playSubtlePulse({bool emphasizeKey = false}) {
    if (isEscaping) return;
    _replacePulseEffect(
      ScaleEffect.to(
        Vector2.all(emphasizeKey ? 1.24 : 1.11),
        EffectController(
          duration: emphasizeKey ? 0.12 : 0.07,
          reverseDuration: emphasizeKey ? 0.18 : 0.10,
          curve: Curves.easeOutCubic,
        ),
      ),
    );
    if (emphasizeKey) {
      _unlockPulse = 0.9;
    }
  }

  /// Restores an arrow onto the board during Undo.
  void playRestoreAnimation() {
    isEscaping = false;
    _isEntering = false;
    position.setFrom(homePosition);
    scale.setValues(0.25, 0.25);
    add(
      ScaleEffect.to(
        Vector2.all(1.0),
        EffectController(duration: 0.22, curve: Curves.easeOutBack),
      ),
    );
  }

  @override
  void onTapDown(TapDownEvent event) {
    if (isEscaping) return;
    onTapArrow(entity.id);
  }

  @override
  void update(double dt) {
    super.update(dt);
    _animTime += dt;

    if (_isEntering) {
      _entranceElapsed += dt;
      final activeTime = _entranceElapsed - _entranceDelay;
      if (activeTime >= _entranceDuration) {
        scale.setValues(1.0, 1.0);
        _isEntering = false;
      } else if (activeTime > 0) {
        final s = Curves.easeOutBack.transform(activeTime / _entranceDuration);
        scale.setValues(s, s);
      }
    }

    // Smoothly interpolate visual angle toward target angle (for pivot turns).
    final diff = _targetAngle - _visualAngle;
    if (diff.abs() > 0.001) {
      final step = 1.0 - math.exp(-18.0 * dt);
      _visualAngle += diff * step;
    } else {
      _visualAngle = _targetAngle;
    }

    if (_unlockPulse > 0) {
      _unlockPulse = math.max(0.0, _unlockPulse - dt * 2.1);
    }

    if (isEscaping) {
      if (_trailAlpha > 0) {
        _trailAlpha = math.max(0.0, _trailAlpha - dt * 1.9);
      }
      final current = Offset(position.x, position.y);
      if (_escapePathHistory.isEmpty ||
          (current - _escapePathHistory.last).distance > cellSize * 0.08) {
        _escapePathHistory.add(current);
        if (_escapePathHistory.length > _maxTrailPoints) {
          _escapePathHistory.removeAt(0);
        }
      }
    }
  }

  @override
  void render(Canvas canvas) {
    final half = cellSize * 0.5;
    final center = Offset(half, half);

    // Soft first-encounter spotlight breathing ring (subtle onboarding polish).
    if (isSpotlighted && !isEscaping && !isHinted) {
      final pulse = 0.5 + 0.5 * math.sin(_animTime * 3.4);
      final ringColor = _spotlightColor ?? palette.accent;
      _fillPaint.color = ringColor.withValues(alpha: 0.08 + pulse * 0.14);
      canvas.drawCircle(center, cellSize * (0.39 + pulse * 0.08), _fillPaint);

      _glowPaint
        ..color = ringColor.withValues(alpha: 0.40 + pulse * 0.45)
        ..strokeWidth = (cellSize * (0.038 + pulse * 0.012)).clamp(1.8, 3.2);
      canvas.drawCircle(center, cellSize * (0.41 + pulse * 0.07), _glowPaint);
    }

    // Subtle hint breathing halo behind the arrow.
    if (isHinted && !isEscaping) {
      final pulse = 0.5 + 0.5 * math.sin(_animTime * 4.8);
      final haloColor = _hintRequiresRotation
          ? palette.pivot
          : palette.hintGlow;
      _fillPaint.color = haloColor.withValues(alpha: 0.10 + pulse * 0.14);
      canvas.drawCircle(center, cellSize * (0.37 + pulse * 0.06), _fillPaint);

      _glowPaint
        ..color = haloColor.withValues(alpha: 0.35 + pulse * 0.45)
        ..strokeWidth = cellSize * 0.04;
      canvas.drawCircle(center, cellSize * (0.39 + pulse * 0.05), _glowPaint);
    }

    // Unlock / Key emphasis expanding ring.
    if (_unlockPulse > 0) {
      final progress = 1.0 - _unlockPulse;
      final ringColor = entity.lockId != null
          ? palette.keyLockColorFor(entity.lockId)
          : palette.accent;
      _glowPaint
        ..color = ringColor.withValues(alpha: _unlockPulse * 0.65)
        ..strokeWidth = cellSize * 0.045 * _unlockPulse;
      canvas.drawCircle(
        center,
        cellSize * (0.30 + progress * 0.28),
        _glowPaint,
      );
    }

    // Subtle twin outer ring tint (soft violet/magenta) so linked pairs stand out instantly.
    if (entity.isTwin && !isEscaping) {
      final twinColor = _flashTint.a > 0.05
          ? Color.lerp(
              palette.twin,
              _flashTint.withValues(alpha: 1.0),
              _flashTint.a.clamp(0.0, 1.0),
            )!
          : palette.twin;
      _glowPaint
        ..color = twinColor.withValues(alpha: 0.42)
        ..strokeWidth = (cellSize * 0.036).clamp(1.6, 2.6);
      canvas.drawCircle(center, cellSize * 0.39, _glowPaint);
    }

    // Resolve base arrow ink color + any active ColorEffect flash tint.
    final baseColor = _baseColor();
    final effectiveColor = _flashTint.a > 0.01
        ? Color.lerp(
            baseColor,
            _flashTint.withValues(alpha: 1.0),
            _flashTint.a.clamp(0.0, 1.0),
          )!
        : baseColor;

    // Render bent polyline trail behind escaping arrows (especially visible around mirrors).
    if (isEscaping && _trailAlpha > 0 && _escapePathHistory.length >= 2) {
      _trailPath.reset();
      final localOrigin = Offset(position.x - half, position.y - half);
      final firstPt = _escapePathHistory.first - localOrigin;
      _trailPath.moveTo(firstPt.dx, firstPt.dy);
      for (var i = 1; i < _escapePathHistory.length; i++) {
        final pt = _escapePathHistory[i] - localOrigin;
        _trailPath.lineTo(pt.dx, pt.dy);
      }
      _trailPath.lineTo(half, half);

      final isStandard = entity.type == ArrowType.standard;
      final trailColor = isStandard
          ? skin.resolveTrailColor(palette)
          : effectiveColor;
      final isNeonComet =
          isStandard && skin.shapeStyle == ArrowShapeStyle.neonBar;

      _strokePaint
        ..color = trailColor.withValues(
          alpha: (isNeonComet ? 0.42 : 0.28) * _trailAlpha,
        )
        ..strokeWidth =
            (cellSize * (isNeonComet ? 0.095 : 0.072)).clamp(2.2, 6.2);
      canvas.drawPath(_trailPath, _strokePaint);

      _strokePaint
        ..color = trailColor.withValues(
          alpha: (isNeonComet ? 0.22 : 0.14) * _trailAlpha,
        )
        ..strokeWidth =
            (cellSize * (isNeonComet ? 0.185 : 0.14)).clamp(4.0, 11.0);
      canvas.drawPath(_trailPath, _strokePaint);
    }

    canvas.save();
    canvas.translate(half, half);
    canvas.rotate(_visualAngle);

    if (entity.type == ArrowType.standard) {
      drawStandardArrowVector(
        canvas: canvas,
        cellSize: cellSize,
        skin: skin,
        palette: palette,
        color: effectiveColor,
        glowOverride: _flashTint.a > 0.05 ? _flashTint.withValues(alpha: 1.0) : null,
        opacity: entity.isLocked ? 0.56 : 1.0,
      );
    } else {
      final shaftStart = -cellSize * 0.29;
      final shaftEnd = cellSize * 0.27;
      final headBack = cellSize * 0.06;
      final headSpread = cellSize * 0.20;
      final strokeW = (cellSize * 0.095).clamp(2.8, 7.2);

      _strokePaint
        ..color = effectiveColor
        ..strokeWidth = strokeW;

      if (entity.isLocked) {
        _strokePaint.color = effectiveColor.withValues(alpha: 0.56);
      }

      if (entity.type == ArrowType.key) {
        canvas.drawLine(
          Offset(shaftStart + cellSize * 0.13, 0),
          Offset(shaftEnd, 0),
          _strokePaint,
        );
        _strokePaint.strokeWidth = strokeW * 0.82;
        canvas.drawCircle(
          Offset(shaftStart + cellSize * 0.06, 0),
          cellSize * 0.075,
          _strokePaint,
        );
        _strokePaint.strokeWidth = strokeW;
      } else {
        canvas.drawLine(Offset(shaftStart, 0), Offset(shaftEnd, 0), _strokePaint);
      }

      _arrowPath
        ..reset()
        ..moveTo(headBack, -headSpread)
        ..lineTo(shaftEnd, 0)
        ..lineTo(headBack, headSpread);
      canvas.drawPath(_arrowPath, _strokePaint);
    }

    canvas.restore();

    if (entity.type == ArrowType.pivot) {
      _drawPivotBadge(canvas, center, effectiveColor);
    }

    if (entity.isLocked) {
      _drawLockBadge(canvas, center, effectiveColor);
    }

    if (entity.isToggleArrow && !isEscaping) {
      final toggleColor = entity.toggleGroup == ToggleGroup.blue
          ? const Color(0xFF42A5F5)
          : const Color(0xFFFFB74D);
      final dotR = (cellSize * 0.088).clamp(3.0, 5.4);
      final badgePos = Offset(center.dx + cellSize * 0.24, center.dy - cellSize * 0.24);
      _fillPaint.color = palette.boardSurface;
      canvas.drawCircle(badgePos, dotR * 1.32, _fillPaint);
      _fillPaint.color = toggleColor;
      canvas.drawCircle(badgePos, dotR, _fillPaint);
    }
  }

  void _drawPivotBadge(Canvas canvas, Offset center, Color color) {
    // Subtle dashed outer ring for immediate "rotatable" affordance.
    final ringRadius = cellSize * 0.36;
    const dashCount = 8;
    const dashSweep = (math.pi * 2 / dashCount) * 0.42;
    _glowPaint
      ..color = color.withValues(alpha: 0.28)
      ..strokeWidth = (cellSize * 0.026).clamp(1.2, 2.0)
      ..strokeCap = StrokeCap.round;
    final ringRect = Rect.fromCircle(center: center, radius: ringRadius);
    for (var i = 0; i < dashCount; i++) {
      final startAngle = i * (math.pi * 2 / dashCount) + dashSweep * 0.25;
      canvas.drawArc(ringRect, startAngle, dashSweep, false, _glowPaint);
    }

    // Solid center disk masking the shaft behind the rotation glyph.
    final diskR = cellSize * 0.16;
    _fillPaint.color = palette.boardSurface;
    canvas.drawCircle(center, diskR, _fillPaint);

    // Crisp circular clockwise arrow glyph inside the disk.
    final glyphR = cellSize * 0.095;
    final startA = -math.pi * 0.72;
    const sweepA = math.pi * 1.48;
    final glyphStroke = (cellSize * 0.036).clamp(1.5, 2.6);
    _glowPaint
      ..color = color
      ..strokeWidth = glyphStroke
      ..strokeCap = StrokeCap.round;
    canvas.drawArc(
      Rect.fromCircle(center: center, radius: glyphR),
      startA,
      sweepA,
      false,
      _glowPaint,
    );

    final tipAngle = startA + sweepA;
    final tipX = center.dx + math.cos(tipAngle) * glyphR;
    final tipY = center.dy + math.sin(tipAngle) * glyphR;
    final headLen = cellSize * 0.068;
    final tangentAngle = tipAngle + math.pi * 0.5;
    _pivotHeadPath
      ..reset()
      ..moveTo(
        tipX + math.cos(tangentAngle + 2.45) * headLen,
        tipY + math.sin(tangentAngle + 2.45) * headLen,
      )
      ..lineTo(tipX, tipY)
      ..lineTo(
        tipX + math.cos(tangentAngle - 2.25) * headLen,
        tipY + math.sin(tangentAngle - 2.25) * headLen,
      );
    _glowPaint
      ..strokeJoin = StrokeJoin.round
      ..strokeCap = StrokeCap.round;
    canvas.drawPath(_pivotHeadPath, _glowPaint);
  }

  void _drawLockBadge(Canvas canvas, Offset center, Color color) {
    final badgeR = cellSize * 0.135;
    final badgeCenter = Offset(center.dx, center.dy);

    _fillPaint.color = palette.boardSurface;
    canvas.drawCircle(badgeCenter, badgeR * 1.15, _fillPaint);

    // Shackle arc.
    _strokePaint
      ..color = color
      ..strokeWidth = (cellSize * 0.035).clamp(1.5, 2.6);
    canvas.drawArc(
      Rect.fromCenter(
        center: Offset(badgeCenter.dx, badgeCenter.dy - badgeR * 0.22),
        width: badgeR * 0.85,
        height: badgeR * 0.90,
      ),
      math.pi,
      math.pi,
      false,
      _strokePaint,
    );

    // Lock body.
    _fillPaint.color = color;
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromCenter(
          center: Offset(badgeCenter.dx, badgeCenter.dy + badgeR * 0.25),
          width: badgeR * 1.35,
          height: badgeR * 1.0,
        ),
        Radius.circular(badgeR * 0.28),
      ),
      _fillPaint,
    );
  }

  Color _baseColor() {
    switch (entity.type) {
      case ArrowType.standard:
        return skin.resolvePrimaryColor(palette);
      case ArrowType.key:
      case ArrowType.locked:
        return palette.keyLockColorFor(entity.lockId);
      case ArrowType.pivot:
        return palette.pivot;
    }
  }

  double _shortestClockwiseDelta(double from, double to) {
    var diff = (to - from) % (math.pi * 2);
    if (diff < 0) diff += math.pi * 2;
    return diff;
  }

  void _replacePulseEffect(Effect effect) {
    _pulseEffect?.removeFromParent();
    _pulseEffect = effect;
    add(effect);
  }
}
