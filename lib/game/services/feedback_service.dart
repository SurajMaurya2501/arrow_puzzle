import 'dart:async';
import 'dart:math' as math;

import 'package:flame_audio/flame_audio.dart';
import 'package:flutter/services.dart';

/// Handles minimalist tactile haptics and zero-lag preloaded `AudioPool` SFX
/// tied directly to ArrowFlow's Flow Combo, Deflector Mirrors, Twin Arrows,
/// Keys, and Pivots. Gracefully falls back silently on unsupported devices.
class FeedbackService {
  bool soundEnabled;
  bool hapticsEnabled;

  bool _initialized = false;
  int _comboScaleIndex = 0;
  int _lastEscapeMs = 0;
  int _lastDeflectorMs = 0;

  final Map<String, AudioPool> _pools = {};
  final Set<String> _availableAssets = {};

  /// C-major / A-minor pentatonic 8-note scale:
  /// C4, D4, E4, G4, A4, C5, D5, E5
  static const List<String> pentatonicAssets = [
    'sfx_chime_0.wav', // C4
    'sfx_chime_1.wav', // D4
    'sfx_chime_2.wav', // E4
    'sfx_chime_3.wav', // G4
    'sfx_chime_4.wav', // A4
    'sfx_chime_5.wav', // C5
    'sfx_chime_6.wav', // D5
    'sfx_chime_7.wav', // E5
  ];

  static const _shimmerAsset = 'sfx_shimmer.wav';
  static const _twinBodyAsset = 'sfx_twin_body.wav';
  static const _twinFifthAsset = 'sfx_twin_fifth.wav';
  static const _deflectorAsset = 'sfx_deflector_ting.wav';
  static const _unlockAsset = 'sfx_unlock.wav';
  static const _rotateAsset = 'sfx_rotate.wav';
  static const _blockedAsset = 'sfx_blocked.wav';
  static const _hintAsset = 'sfx_hint.wav';
  static const _winAsset = 'sfx_win.wav';

  /// Pre-computed durations (ms) + tiny buffer so `PlayerMode.lowLatency`
  /// `AudioPool` players recycle cleanly back into the pool after playback.
  static const Map<String, int> _assetDurationsMs = {
    'sfx_chime_0.wav': 380,
    'sfx_chime_1.wav': 380,
    'sfx_chime_2.wav': 380,
    'sfx_chime_3.wav': 380,
    'sfx_chime_4.wav': 380,
    'sfx_chime_5.wav': 380,
    'sfx_chime_6.wav': 380,
    'sfx_chime_7.wav': 380,
    _shimmerAsset: 460,
    _twinBodyAsset: 400,
    _twinFifthAsset: 420,
    _deflectorAsset: 260,
    _unlockAsset: 300,
    _rotateAsset: 130,
    _blockedAsset: 240,
    _hintAsset: 320,
    _winAsset: 1000,
  };

  /// Assets paired with `maxPlayers` tuned for rapid tapping with zero clipping.
  static final Map<String, int> _poolSizes = {
    for (final note in pentatonicAssets) note: 3,
    _shimmerAsset: 2,
    _twinBodyAsset: 2,
    _twinFifthAsset: 2,
    _deflectorAsset: 4,
    _unlockAsset: 2,
    _rotateAsset: 3,
    _blockedAsset: 2,
    _hintAsset: 2,
    _winAsset: 1,
  };

  static final Set<String> _lowLatencyPools = {};

  /// Current 0-based index into [pentatonicAssets] for the active flow streak.
  int get comboScaleIndex => _comboScaleIndex;

  FeedbackService({
    this.soundEnabled = true,
    this.hapticsEnabled = true,
  });

  /// Preloads all audio pools once during `ArrowFlowGame.onLoad()` so the
  /// first tap and rapid streaks have zero frame drops or startup delay.
  Future<void> initialize() async {
    if (_initialized) return;
    _initialized = true;

    for (final entry in _poolSizes.entries) {
      final file = entry.key;
      try {
        await rootBundle.load('assets/audio/$file');
        _availableAssets.add(file);
      } catch (_) {
        // Optional asset not bundled; silently skip.
      }
    }

    if (_availableAssets.isEmpty) return;

    try {
      await FlameAudio.audioCache.loadAll(_availableAssets.toList());
    } catch (_) {
      _availableAssets.clear();
      return;
    }

    // Create low-latency AudioPools (Android SoundPool) concurrently so taps
    // respond almost instantaneously with zero MediaPlayer startup lag.
    await Future.wait(
      _availableAssets.map((file) async {
        final maxPlayers = _poolSizes[file] ?? 2;
        final minPlayers = math.min(2, maxPlayers);
        try {
          _pools[file] = await AudioPool.create(
            source: AssetSource(file),
            audioCache: FlameAudio.audioCache,
            minPlayers: minPlayers,
            maxPlayers: maxPlayers,
            playerMode: PlayerMode.lowLatency,
          );
          _lowLatencyPools.add(file);
        } catch (_) {
          // Fall back to standard pool if low-latency mode isn't supported.
          try {
            _pools[file] = await FlameAudio.createPool(
              file,
              minPlayers: 1,
              maxPlayers: maxPlayers,
            );
          } catch (_) {
            // Unsupported audio backend (e.g., headless tests or emulator):
            // fall back gracefully to silent/non-pooled playback.
          }
        }
      }),
    );
  }

  /// Resets the pentatonic melody index back to `C4` (index 0).
  void resetCombo() {
    _comboScaleIndex = 0;
  }

  /// Plays the pentatonic Flow Combo chime on valid arrow clear.
  ///
  /// When [isTwin] is true, layers a deeper warm harmonic body with a
  /// fifth-above chime staggered by ~40ms and triggers `mediumImpact()`.
  /// For streaks > 8, clamps cleanly at `E5` and adds a subtle airy shimmer.
  Future<void> playArrowEscape({
    required int combo,
    bool isTwin = false,
  }) async {
    final nowMs = DateTime.now().millisecondsSinceEpoch;
    final isRapidStreak = _lastEscapeMs > 0 && (nowMs - _lastEscapeMs) < 320;
    _lastEscapeMs = nowMs;

    final clampedStep = (combo <= 0 ? 0 : combo - 1).clamp(
      0,
      pentatonicAssets.length - 1,
    );
    _comboScaleIndex = clampedStep;

    // Fire audio FIRST before awaiting haptics so the platform haptic call
    // never adds latency to the escape chime.
    if (soundEnabled) {
      final noteAsset = pentatonicAssets[_comboScaleIndex];
      final baseVolume = (0.50 + math.min(combo, 8) * 0.045).clamp(0.50, 0.86);

      if (isTwin) {
        // Deeper dual-layered harmonic chord: warm body + current root immediately,
        // then a pentatonic fifth above staggered by ~40ms.
        final fifthAsset = _comboScaleIndex + 3 < pentatonicAssets.length
            ? pentatonicAssets[_comboScaleIndex + 3]
            : _twinFifthAsset;

        unawaited(_tryPlay(noteAsset, volume: (baseVolume * 0.88).clamp(0.45, 0.80)));
        unawaited(_tryPlay(_twinBodyAsset, volume: 0.62));
        Future<void>.delayed(const Duration(milliseconds: 40), () {
          if (!soundEnabled) return;
          unawaited(_tryPlay(fifthAsset, volume: 0.56));
        });
      } else {
        unawaited(_tryPlay(noteAsset, volume: baseVolume));
        if (combo > pentatonicAssets.length) {
          // Subtle shimmer layer for streaks above the 8-note top octave.
          unawaited(_tryPlay(_shimmerAsset, volume: 0.24));
        }
      }
    }

    if (hapticsEnabled) {
      if (isTwin) {
        unawaited(_safeHaptic(HapticFeedback.mediumImpact));
      } else if (isRapidStreak) {
        unawaited(_safeHaptic(HapticFeedback.selectionClick));
      } else {
        unawaited(_safeHaptic(HapticFeedback.lightImpact));
      }
    }
  }

  /// Crisp glass/metallic "ting" synced to a Deflector Mirror bounce (`/` or `\`).
  Future<void> playDeflectorBounce() async {
    final nowMs = DateTime.now().millisecondsSinceEpoch;
    // Prevent duplicate audio clipping when twins bounce on the same frame.
    if (nowMs - _lastDeflectorMs < 24) return;
    _lastDeflectorMs = nowMs;

    if (soundEnabled) {
      unawaited(_tryPlay(_deflectorAsset, volume: 0.52));
    }
    if (hapticsEnabled) {
      unawaited(_safeHaptic(HapticFeedback.selectionClick));
    }
  }

  /// Low, muted soft thud + heavy impact when a tapped arrow is blocked,
  /// resetting the pentatonic Flow Combo index back to 0.
  Future<void> playBlocked() async {
    resetCombo();
    if (soundEnabled) {
      unawaited(_tryPlay(_blockedAsset, volume: 0.68));
    }
    if (hapticsEnabled) {
      unawaited(_safeHaptic(HapticFeedback.heavyImpact));
    }
  }

  /// Subtle click when a locked arrow is tapped.
  Future<void> playLockedTap() async {
    if (soundEnabled) {
      unawaited(_tryPlay(_blockedAsset, volume: 0.34));
    }
    if (hapticsEnabled) {
      unawaited(_safeHaptic(HapticFeedback.selectionClick));
    }
  }

  /// Soft mechanical wooden/tick click when a pivot arrow rotates 90°.
  Future<void> playPivotRotate() async {
    if (soundEnabled) {
      unawaited(_tryPlay(_rotateAsset, volume: 0.60));
    }
    if (hapticsEnabled) {
      unawaited(_safeHaptic(HapticFeedback.selectionClick));
    }
  }

  /// Subtle crisp metallic "unlock" click layered right after the Key escapes.
  Future<void> playUnlock({bool delayed = false}) async {
    if (delayed) {
      await Future<void>.delayed(const Duration(milliseconds: 35));
    }
    if (soundEnabled) {
      unawaited(_tryPlay(_unlockAsset, volume: 0.66));
    }
    if (hapticsEnabled) {
      unawaited(_safeHaptic(HapticFeedback.selectionClick));
    }
  }

  /// Subtle airy bell cue when revealing a hint arrow.
  Future<void> playHint() async {
    if (soundEnabled) {
      unawaited(_tryPlay(_hintAsset, volume: 0.48));
    }
    if (hapticsEnabled) {
      unawaited(_safeHaptic(HapticFeedback.selectionClick));
    }
  }

  /// Tiny ascending pentatonic chime + light haptic tick when an earned star
  /// pops into gold on the Win overlay.
  Future<void> playStarPop(int starIndex) async {
    const starNoteIndices = [2, 4, 7]; // E4, A4, E5
    final noteIdx = starNoteIndices[starIndex.clamp(0, starNoteIndices.length - 1)];
    if (soundEnabled) {
      final asset = pentatonicAssets[noteIdx];
      final vol = (0.44 + starIndex * 0.10).clamp(0.40, 0.72);
      unawaited(_tryPlay(asset, volume: vol));
    }
    if (hapticsEnabled) {
      unawaited(_safeHaptic(HapticFeedback.lightImpact));
    }
  }

  /// Subtle cue when undoing a move (also resets Flow Combo scale index).
  Future<void> playUndo() async {
    resetCombo();
    if (soundEnabled) {
      unawaited(_tryPlay(_rotateAsset, volume: 0.42));
    }
    if (hapticsEnabled) {
      unawaited(_safeHaptic(HapticFeedback.lightImpact));
    }
  }

  /// Gentle ascending 3-note pentatonic chord arpeggio celebrating a board clear.
  Future<void> playLevelClear() async {
    if (soundEnabled) {
      unawaited(_tryPlay(_winAsset, volume: 0.80));
    }
    if (hapticsEnabled) {
      unawaited(_safeHaptic(HapticFeedback.mediumImpact));
      Future<void>.delayed(const Duration(milliseconds: 110), () {
        unawaited(_safeHaptic(HapticFeedback.lightImpact));
      });
    }
  }

  /// Firm soft thud + heavy impact on Game Over / Time Out.
  Future<void> playGameOver() async {
    resetCombo();
    if (soundEnabled) {
      unawaited(_tryPlay(_blockedAsset, volume: 0.78));
    }
    if (hapticsEnabled) {
      unawaited(_safeHaptic(HapticFeedback.heavyImpact));
    }
  }

  /// Releases preloaded audio pools when the game is disposed.
  Future<void> dispose() async {
    for (final pool in _pools.values) {
      try {
        await pool.dispose();
      } catch (_) {}
    }
    _pools.clear();
    _lowLatencyPools.clear();
  }

  Future<void> _tryPlay(String asset, {double volume = 0.6}) async {
    if (!soundEnabled) return;
    final pool = _pools[asset];
    if (pool != null) {
      try {
        final stop = await pool.start(volume: volume);
        if (_lowLatencyPools.contains(asset)) {
          final recycleMs = _assetDurationsMs[asset] ?? 380;
          Timer(Duration(milliseconds: recycleMs), () {
            unawaited(stop());
          });
        }
        return;
      } catch (_) {
        // Fall through to one-shot playback or silent skip.
      }
    }
    if (!_availableAssets.contains(asset)) return;
    try {
      await FlameAudio.play(asset, volume: volume);
    } catch (_) {
      // Gracefully ignore playback errors (e.g., headless tests or muted OS).
    }
  }

  Future<void> _safeHaptic(Future<void> Function() action) async {
    try {
      await action();
    } catch (_) {
      // Ignore on platforms without haptic engines.
    }
  }
}
