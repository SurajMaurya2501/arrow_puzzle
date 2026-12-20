import 'dart:math' as math;

import 'package:flame_audio/flame_audio.dart';
import 'package:flutter/services.dart';

/// Handles tactile haptics and optional FlameAudio SFX with graceful silent
/// fallback when audio assets are not bundled yet.
class FeedbackService {
  bool soundEnabled;
  bool hapticsEnabled;

  bool _audioAssetsChecked = false;
  final Set<String> _availableAssets = {};

  static const _escapeAsset = 'sfx_escape.wav';
  static const _blockedAsset = 'sfx_blocked.wav';
  static const _rotateAsset = 'sfx_rotate.wav';
  static const _unlockAsset = 'sfx_unlock.wav';
  static const _winAsset = 'sfx_win.wav';
  static const _hintAsset = 'sfx_hint.wav';

  FeedbackService({
    this.soundEnabled = true,
    this.hapticsEnabled = true,
  });

  /// Probes the asset bundle once so missing audio files fail silently
  /// without spamming exceptions on every tap.
  Future<void> initialize() async {
    if (_audioAssetsChecked) return;
    _audioAssetsChecked = true;

    const candidates = [
      _escapeAsset,
      _blockedAsset,
      _rotateAsset,
      _unlockAsset,
      _winAsset,
      _hintAsset,
    ];

    for (final file in candidates) {
      try {
        await rootBundle.load('assets/audio/$file');
        _availableAssets.add(file);
      } catch (_) {
        // Optional asset not bundled yet; silently skip.
      }
    }

    if (_availableAssets.isNotEmpty) {
      try {
        await FlameAudio.audioCache.loadAll(_availableAssets.toList());
      } catch (_) {
        _availableAssets.clear();
      }
    }
  }

  /// Soft rising chime + light tap when an arrow escapes successfully.
  Future<void> playArrowEscape({required int combo}) async {
    if (hapticsEnabled) {
      if (combo > 0 && combo % 5 == 0) {
        await HapticFeedback.mediumImpact();
      } else {
        await HapticFeedback.lightImpact();
      }
    }
    if (!soundEnabled) return;
    // Scale volume gently as flow streak builds (0.45 → 0.85).
    final volume = (0.45 + math.min(combo, 8) * 0.05).clamp(0.45, 0.85);
    await _tryPlay(_escapeAsset, volume: volume);
  }

  /// Crisp negative bump when a tapped arrow is blocked.
  Future<void> playBlocked() async {
    if (hapticsEnabled) {
      await HapticFeedback.mediumImpact();
    }
    if (!soundEnabled) return;
    await _tryPlay(_blockedAsset, volume: 0.65);
  }

  /// Subtle click when a locked arrow is tapped or a key unlocks targets.
  Future<void> playLockedTap() async {
    if (hapticsEnabled) {
      await HapticFeedback.selectionClick();
    }
    if (!soundEnabled) return;
    await _tryPlay(_blockedAsset, volume: 0.35);
  }

  /// Light snap when a pivot arrow rotates 90° clockwise.
  Future<void> playPivotRotate() async {
    if (hapticsEnabled) {
      await HapticFeedback.selectionClick();
    }
    if (!soundEnabled) return;
    await _tryPlay(_rotateAsset, volume: 0.55);
  }

  /// Gentle harmonic confirmation when a key unlocks matching arrows.
  Future<void> playUnlock() async {
    if (hapticsEnabled) {
      await HapticFeedback.lightImpact();
    }
    if (!soundEnabled) return;
    await _tryPlay(_unlockAsset, volume: 0.70);
  }

  /// Subtle cue when revealing a hint arrow.
  Future<void> playHint() async {
    if (hapticsEnabled) {
      await HapticFeedback.selectionClick();
    }
    if (!soundEnabled) return;
    await _tryPlay(_hintAsset, volume: 0.50);
  }

  /// Subtle cue when undoing a move.
  Future<void> playUndo() async {
    if (hapticsEnabled) {
      await HapticFeedback.lightImpact();
    }
    if (!soundEnabled) return;
    await _tryPlay(_rotateAsset, volume: 0.40);
  }

  /// Celebratory confirmation when a level is cleared.
  Future<void> playLevelClear() async {
    if (hapticsEnabled) {
      await HapticFeedback.heavyImpact();
      await Future<void>.delayed(const Duration(milliseconds: 90));
      await HapticFeedback.lightImpact();
    }
    if (!soundEnabled) return;
    await _tryPlay(_winAsset, volume: 0.80);
  }

  /// Firm bump on Game Over / Time Out.
  Future<void> playGameOver() async {
    if (hapticsEnabled) {
      await HapticFeedback.heavyImpact();
    }
    if (!soundEnabled) return;
    await _tryPlay(_blockedAsset, volume: 0.80);
  }

  Future<void> _tryPlay(String asset, {double volume = 0.6}) async {
    if (!_availableAssets.contains(asset)) return;
    try {
      await FlameAudio.play(asset, volume: volume);
    } catch (_) {
      // Gracefully ignore playback errors (e.g. headless tests or muted OS).
    }
  }
}
