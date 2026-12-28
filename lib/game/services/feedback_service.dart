import 'dart:async';
import 'dart:math' as math;

import 'package:flame_audio/flame_audio.dart';
import 'package:flutter/services.dart';

/// Selectable arrow-escape sound effects backed by preloaded files in
/// `assets/audio/`.
enum ArrowSoundStyle {
  zip(
    label: 'Fast Zip',
    subtitle: 'Tight rapid zip',
    assetFile: 'escape_zip.wav',
    durationMs: 260,
    poolSize: 4,
  ),
  snap(
    label: 'Zip + Snap',
    subtitle: 'Crisp punchy snap',
    assetFile: 'escape_snap.wav',
    durationMs: 320,
    poolSize: 3,
  ),
  bubble(
    label: 'Bubble Bloop',
    subtitle: 'Soft bubbly pop',
    assetFile: 'escape_bubble_bloop.wav',
    durationMs: 230,
    poolSize: 4,
  ),
  laser(
    label: 'Laser Zoop',
    subtitle: 'Sleek synth glide',
    assetFile: 'escape_laser_zoop.wav',
    durationMs: 240,
    poolSize: 4,
  ),
  whistle(
    label: 'Whistle Bye',
    subtitle: 'Playful breezy slide',
    assetFile: 'escape_whistle_bye.wav',
    durationMs: 310,
    poolSize: 3,
  ),
  boing(
    label: 'Boing Pop',
    subtitle: 'Bouncy cartoon pop',
    assetFile: 'cartoon_boing_pop.wav',
    durationMs: 260,
    poolSize: 3,
  ),
  zipZing(
    label: 'Zip Zing',
    subtitle: 'Energetic zing',
    assetFile: 'cartoon_zip_zing.wav',
    durationMs: 280,
    poolSize: 3,
  ),
  plop(
    label: 'Plop Shoot',
    subtitle: 'Light snappy plop',
    assetFile: 'cartoon_plop_shoot.wav',
    durationMs: 240,
    poolSize: 4,
  ),
  twang(
    label: 'Twang Fly',
    subtitle: 'Springy bow flick',
    assetFile: 'cartoon_twang_fly.wav',
    durationMs: 300,
    poolSize: 3,
  );

  final String label;
  final String subtitle;
  final String assetFile;
  final int durationMs;
  final int poolSize;

  const ArrowSoundStyle({
    required this.label,
    required this.subtitle,
    required this.assetFile,
    required this.durationMs,
    required this.poolSize,
  });

  /// Stable persistence key for `shared_preferences`.
  String get id => name;

  /// Resolves a stored ID back to an [ArrowSoundStyle], defaulting to [zip].
  static ArrowSoundStyle fromId(String? id) {
    if (id == null || id.isEmpty) return ArrowSoundStyle.zip;
    for (final style in values) {
      if (style.name == id) return style;
    }
    return ArrowSoundStyle.zip;
  }
}

/// Handles minimalist tactile haptics and zero-lag preloaded `AudioPool` SFX
/// tied directly to ArrowFlow's Flow Combo, Deflector Mirrors, Twin Arrows,
/// Keys, and Pivots. Gracefully falls back silently on unsupported devices.
class FeedbackService {
  bool soundEnabled;
  bool hapticsEnabled;
  ArrowSoundStyle soundStyle;

  bool _initialized = false;
  int _comboScaleIndex = 0;
  int _lastEscapeMs = 0;
  int _lastDeflectorMs = 0;

  final Map<String, AudioPool> _pools = {};
  final Set<String> _availableAssets = {};

  /// C-major / A-minor pentatonic 8-note scale used for celebratory win/star
  /// chimes (never triggered on standard arrow escapes).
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

  static const _mirrorTingAsset = 'mirror_ting.wav';
  static const _blockedAsset = 'sfx_blocked.wav';
  static const _hintAsset = 'sfx_hint.wav';

  /// Pre-computed durations (ms) + tiny buffer so `PlayerMode.lowLatency`
  /// `AudioPool` players recycle cleanly back into the pool after playback.
  static final Map<String, int> _assetDurationsMs = {
    for (final style in ArrowSoundStyle.values) style.assetFile: style.durationMs,
    for (final note in pentatonicAssets) note: 380,
    _mirrorTingAsset: 180,
    _blockedAsset: 240,
    _hintAsset: 320,
  };

  /// Assets paired with `maxPlayers` tuned for rapid tapping with zero clipping.
  static final Map<String, int> _poolSizes = {
    for (final style in ArrowSoundStyle.values) style.assetFile: style.poolSize,
    for (final note in pentatonicAssets) note: 2,
    _mirrorTingAsset: 4,
    _blockedAsset: 2,
    _hintAsset: 2,
  };

  static final Set<String> _lowLatencyPools = {};

  /// Current 0-based index into [pentatonicAssets] for the active flow streak.
  int get comboScaleIndex => _comboScaleIndex;

  FeedbackService({
    this.soundEnabled = true,
    this.hapticsEnabled = true,
    this.soundStyle = ArrowSoundStyle.zip,
  });

  /// Preloads all audio pools once during `ArrowFlowGame.onLoad()` so the
  /// first tap, style switching, and rapid streaks have zero frame drops or
  /// startup delay.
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

  /// Resets the flow streak index back to 0.
  void resetCombo() {
    _comboScaleIndex = 0;
  }

  /// Plays the player's selected [ArrowSoundStyle] consistently on arrow
  /// escape, with safe volume capping so rapid taps stay crisp and never clip.
  Future<void> playArrowEscape({
    required int combo,
    bool isTwin = false,
    bool isPivot = false,
    bool isKeyUnlock = false,
    bool isFinalArrow = false,
    bool isCascade = false,
    bool isDeflectorBoost = false,
  }) async {
    final nowMs = DateTime.now().millisecondsSinceEpoch;
    final elapsedSinceLast = nowMs - _lastEscapeMs;
    final isRapidStreak = _lastEscapeMs > 0 && elapsedSinceLast < 320;
    // Skip ultra-tight duplicate frame triggers (< 28ms) to avoid clipping.
    final shouldPlayAudio = soundEnabled && (_lastEscapeMs == 0 || elapsedSinceLast >= 28);
    _lastEscapeMs = nowMs;

    final clampedStep = (combo <= 0 ? 0 : combo - 1).clamp(
      0,
      pentatonicAssets.length - 1,
    );
    _comboScaleIndex = clampedStep;

    final isBigPayoff = isFinalArrow || combo >= 8 || isDeflectorBoost || isTwin || isKeyUnlock;

    // Fire audio FIRST before awaiting haptics so the platform haptic call
    // never adds latency to the escape sound.
    if (shouldPlayAudio) {
      final baseVol = isBigPayoff
          ? 0.86
          : (0.72 + math.min(combo, 6) * 0.015).clamp(0.72, 0.82);
      // Slightly attenuate overlapping rapid taps so stacked waveforms stay clean.
      final safeVol = isRapidStreak ? (baseVol * 0.90) : baseVol;
      unawaited(_tryPlay(soundStyle.assetFile, volume: safeVol));
    }

    if (hapticsEnabled) {
      if (isBigPayoff) {
        unawaited(_safeHaptic(HapticFeedback.mediumImpact));
      } else if (isRapidStreak) {
        unawaited(_safeHaptic(HapticFeedback.selectionClick));
      } else {
        unawaited(_safeHaptic(HapticFeedback.lightImpact));
      }
    }
  }

  /// Plays a single live preview of [style] when selected in the Sound Picker,
  /// respecting the master [soundEnabled] toggle.
  Future<void> playSoundPreview(ArrowSoundStyle style) async {
    if (!soundEnabled) return;
    unawaited(_tryPlay(style.assetFile, volume: 0.82));
  }

  /// Crisp glassy "ting" synced to a Deflector Mirror bounce (`/` or `\`).
  Future<void> playDeflectorBounce() async {
    final nowMs = DateTime.now().millisecondsSinceEpoch;
    // Prevent duplicate audio clipping when twins bounce on the same frame.
    if (nowMs - _lastDeflectorMs < 24) return;
    _lastDeflectorMs = nowMs;

    if (soundEnabled) {
      unawaited(_tryPlay(_mirrorTingAsset, volume: 0.62));
    }
    if (hapticsEnabled) {
      unawaited(_safeHaptic(HapticFeedback.selectionClick));
    }
  }

  /// Faint soft shatter tick + subtle haptic when a fragile mirror breaks.
  Future<void> playFragileShatter() async {
    if (soundEnabled) {
      unawaited(_tryPlay(_mirrorTingAsset, volume: 0.36));
    }
    if (hapticsEnabled) {
      unawaited(_safeHaptic(HapticFeedback.lightImpact));
    }
  }

  /// Crisp toggle snap sound + light haptic when linked toggle gates flip.
  Future<void> playToggleGateFlip() async {
    if (soundEnabled) {
      unawaited(_tryPlay(_hintAsset, volume: 0.42));
    }
    if (hapticsEnabled) {
      unawaited(_safeHaptic(HapticFeedback.selectionClick));
    }
  }

  /// Low, muted soft thud + heavy impact when a tapped arrow is blocked,
  /// resetting the Flow Combo index back to 0.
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

  /// Subtle haptic tick when a pivot arrow rotates 90°.
  Future<void> playPivotRotate() async {
    if (hapticsEnabled) {
      unawaited(_safeHaptic(HapticFeedback.selectionClick));
    }
  }

  /// Subtle crisp glassy ping layered right after the Key escapes.
  Future<void> playUnlock({bool delayed = false}) async {
    if (delayed) {
      await Future<void>.delayed(const Duration(milliseconds: 35));
    }
    if (soundEnabled) {
      unawaited(_tryPlay(_mirrorTingAsset, volume: 0.44));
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

  /// Crisp coin tick + light haptic when the `+X Coins` badge pops in.
  Future<void> playCoinTick() async {
    if (soundEnabled) {
      unawaited(_tryPlay(_mirrorTingAsset, volume: 0.48));
    }
    if (hapticsEnabled) {
      unawaited(_safeHaptic(HapticFeedback.selectionClick));
    }
  }

  /// Celebratory unlock chime + medium haptic when purchasing a new arrow skin.
  Future<void> playSkinUnlock() async {
    if (soundEnabled) {
      const notes = [4, 7]; // A4, E5
      for (var i = 0; i < notes.length; i++) {
        final asset = pentatonicAssets[notes[i]];
        if (i == 0) {
          unawaited(_tryPlay(asset, volume: 0.54));
        } else {
          Future<void>.delayed(const Duration(milliseconds: 80), () {
            unawaited(_tryPlay(asset, volume: 0.62));
          });
        }
      }
    }
    if (hapticsEnabled) {
      unawaited(_safeHaptic(HapticFeedback.mediumImpact));
    }
  }

  /// Subtle cue when undoing a move (also resets Flow Combo scale index).
  Future<void> playUndo() async {
    resetCombo();
    if (hapticsEnabled) {
      unawaited(_safeHaptic(HapticFeedback.lightImpact));
    }
  }

  /// Gentle ascending 3-note pentatonic chime arpeggio celebrating a board clear.
  Future<void> playLevelClear() async {
    if (soundEnabled) {
      const notes = [2, 4, 7]; // E4, A4, E5
      for (var i = 0; i < notes.length; i++) {
        final asset = pentatonicAssets[notes[i]];
        final vol = (0.50 + i * 0.08).clamp(0.45, 0.68);
        if (i == 0) {
          unawaited(_tryPlay(asset, volume: vol));
        } else {
          Future<void>.delayed(Duration(milliseconds: i * 95), () {
            unawaited(_tryPlay(asset, volume: vol));
          });
        }
      }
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
