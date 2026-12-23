import 'dart:io';
import 'dart:math' as math;
import 'dart:typed_data';

/// Generates clean, minimalist 16-bit PCM mono 44.1 kHz `.wav` assets
/// for ArrowFlow directly into `assets/audio/` with gentle attack/decay
/// envelopes so there are zero audio pops or clicks.
///
/// Run once with: `dart run tool/generate_audio.dart`
const int sampleRate = 44100;

void main() {
  final outDir = Directory('assets/audio');
  if (!outDir.existsSync()) {
    outDir.createSync(recursive: true);
  }

  // C-major / A-minor pentatonic 8-note scale: C4, D4, E4, G4, A4, C5, D5, E5
  const pentatonicFreqs = <double>[
    261.63, // C4
    293.66, // D4
    329.63, // E4
    392.00, // G4
    440.00, // A4
    523.25, // C5
    587.33, // D5
    659.25, // E5
  ];

  for (var i = 0; i < pentatonicFreqs.length; i++) {
    final freq = pentatonicFreqs[i];
    final samples = _synthPentatonicChime(
      freq,
      durationSec: 0.34,
      brightness: i / (pentatonicFreqs.length - 1),
    );
    _writeWav('${outDir.path}/sfx_chime_$i.wav', samples);
  }

  // High airy shimmer layered softly when streak > 8.
  _writeWav('${outDir.path}/sfx_shimmer.wav', _synthShimmer());

  // Twin arrow deeper harmonic body (G3 warm triangle/sine) + fifth-above accent.
  _writeWav('${outDir.path}/sfx_twin_body.wav', _synthTwinBody(196.00));
  _writeWav('${outDir.path}/sfx_twin_fifth.wav', _synthPentatonicChime(783.99, durationSec: 0.38, brightness: 0.85));

  // Crisp glass/metallic "ting" for deflector mirror bounce (`/` or `\`).
  _writeWav('${outDir.path}/sfx_deflector_ting.wav', _synthDeflectorTing());

  // Subtle crisp metallic "unlock" double-click + tiny bright chime.
  _writeWav('${outDir.path}/sfx_unlock.wav', _synthUnlock());

  // Soft mechanical wooden tick click for pivot arrow rotation.
  _writeWav('${outDir.path}/sfx_rotate.wav', _synthPivotTick());

  // Low, muted soft thud (not harsh or jarring) for blocked/error/heart loss.
  _writeWav('${outDir.path}/sfx_blocked.wav', _synthSoftThud());

  // Subtle airy bell cue for hint reveal.
  _writeWav('${outDir.path}/sfx_hint.wav', _synthHint());

  // Gentle ascending 3-note pentatonic chord arpeggio (C5 → E5 → G5) for win.
  _writeWav('${outDir.path}/sfx_win.wav', _synthWinArpeggio());

  stdout.writeln('Generated ArrowFlow audio assets in ${outDir.path}/');
}

/// Soft sine + subtle triangle harmonic chime with a tiny airy click onset.
List<double> _synthPentatonicChime(
  double freq, {
  required double durationSec,
  double brightness = 0.3,
}) {
  final count = (sampleRate * durationSec).round();
  final out = List<double>.filled(count, 0.0);
  final rng = math.Random(freq.round());

  for (var i = 0; i < count; i++) {
    final t = i / sampleRate;
    final phase = 2 * math.pi * freq * t;

    // Gentle cosine attack (~4.5ms) avoids pops completely.
    final attack = t < 0.0045 ? 0.5 * (1 - math.cos(math.pi * t / 0.0045)) : 1.0;
    // Smooth exponential decay.
    final decay = math.exp(-t * (8.5 - brightness * 1.4));

    // Fundamental sine + gentle triangle warmth + subtle octave harmonic.
    final sine = math.sin(phase);
    final tri = (2 / math.pi) * math.asin(math.sin(phase));
    final overtone = math.sin(phase * 2) * (0.09 + brightness * 0.08) * math.exp(-t * 14.0);
    final thirdHarm = math.sin(phase * 3) * (0.025 + brightness * 0.02) * math.exp(-t * 20.0);

    // Very soft airy whoosh puff in the first 35ms.
    final whooshEnv = math.exp(-t * 58.0);
    final noise = (rng.nextDouble() * 2 - 1) * 0.045 * whooshEnv;

    out[i] = (sine * 0.62 + tri * 0.24 + overtone + thirdHarm + noise) * attack * decay * 0.78;
  }
  return out;
}

/// Subtle airy top-octave shimmer layered softly on streaks > 8.
List<double> _synthShimmer() {
  const durationSec = 0.42;
  final count = (sampleRate * durationSec).round();
  final out = List<double>.filled(count, 0.0);

  for (var i = 0; i < count; i++) {
    final t = i / sampleRate;
    final attack = t < 0.012 ? 0.5 * (1 - math.cos(math.pi * t / 0.012)) : 1.0;
    final decay = math.exp(-t * 6.2);
    final s1 = math.sin(2 * math.pi * 1318.51 * t); // E6
    final s2 = math.sin(2 * math.pi * 1975.53 * t) * 0.45; // B6
    out[i] = (s1 + s2) * attack * decay * 0.28;
  }
  return out;
}

/// Warm deeper triangle/sine harmonic bed for Twin Arrow clears.
List<double> _synthTwinBody(double freq) {
  const durationSec = 0.36;
  final count = (sampleRate * durationSec).round();
  final out = List<double>.filled(count, 0.0);

  for (var i = 0; i < count; i++) {
    final t = i / sampleRate;
    final attack = t < 0.008 ? 0.5 * (1 - math.cos(math.pi * t / 0.008)) : 1.0;
    final decay = math.exp(-t * 7.8);
    final phase = 2 * math.pi * freq * t;
    final sine = math.sin(phase);
    final tri = (2 / math.pi) * math.asin(math.sin(phase));
    final sub = math.sin(phase * 0.5) * 0.22;
    out[i] = (sine * 0.58 + tri * 0.25 + sub) * attack * decay * 0.55;
  }
  return out;
}

/// Tiny crisp glass/metallic "ting" for Deflector Mirror bounces.
List<double> _synthDeflectorTing() {
  const durationSec = 0.22;
  final count = (sampleRate * durationSec).round();
  final out = List<double>.filled(count, 0.0);

  for (var i = 0; i < count; i++) {
    final t = i / sampleRate;
    final attack = t < 0.002 ? 0.5 * (1 - math.cos(math.pi * t / 0.002)) : 1.0;
    final p1 = math.sin(2 * math.pi * 1567.98 * t) * math.exp(-t * 18.0); // G6
    final p2 = math.sin(2 * math.pi * 2349.32 * t) * 0.42 * math.exp(-t * 25.0); // D7
    final p3 = math.sin(2 * math.pi * 3520.00 * t) * 0.18 * math.exp(-t * 36.0); // A7
    out[i] = (p1 + p2 + p3) * attack * 0.52;
  }
  return out;
}

/// Subtle crisp metallic "unlock" click followed by a gentle latch release tone.
List<double> _synthUnlock() {
  const durationSec = 0.26;
  final count = (sampleRate * durationSec).round();
  final out = List<double>.filled(count, 0.0);

  for (var i = 0; i < count; i++) {
    final t = i / sampleRate;
    var val = 0.0;

    // First micro-click (pin latch lift) at t = 0.0.
    if (t < 0.03) {
      final a1 = t < 0.0015 ? t / 0.0015 : 1.0;
      val += math.sin(2 * math.pi * 1180 * t) * a1 * math.exp(-t * 150.0) * 0.42;
      val += math.sin(2 * math.pi * 2420 * t) * a1 * math.exp(-t * 210.0) * 0.18;
    }

    // Second crisp unlock chime at t = 0.042s.
    final t2 = t - 0.042;
    if (t2 >= 0) {
      final a2 = t2 < 0.002 ? 0.5 * (1 - math.cos(math.pi * t2 / 0.002)) : 1.0;
      val += math.sin(2 * math.pi * 1046.50 * t2) * a2 * math.exp(-t2 * 16.0) * 0.46; // C6
      val += math.sin(2 * math.pi * 1567.98 * t2) * a2 * math.exp(-t2 * 22.0) * 0.26; // G6
    }

    out[i] = val * 0.72;
  }
  return out;
}

/// Soft mechanical wooden/tick click for Pivot Arrow rotation.
List<double> _synthPivotTick() {
  const durationSec = 0.085;
  final count = (sampleRate * durationSec).round();
  final out = List<double>.filled(count, 0.0);

  for (var i = 0; i < count; i++) {
    final t = i / sampleRate;
    final attack = t < 0.002 ? t / 0.002 : 1.0;
    // Woodblock-like quick pitch drop + crisp body resonance.
    final freq = 520.0 + 180.0 * math.exp(-t * 110.0);
    final body = math.sin(2 * math.pi * freq * t) * math.exp(-t * 72.0);
    final knock = math.sin(2 * math.pi * 1080.0 * t) * 0.28 * math.exp(-t * 140.0);
    out[i] = (body + knock) * attack * 0.65;
  }
  return out;
}

/// Low, muted soft thud (not harsh or jarring) for blocked/error/heart loss.
List<double> _synthSoftThud() {
  const durationSec = 0.19;
  final count = (sampleRate * durationSec).round();
  final out = List<double>.filled(count, 0.0);

  for (var i = 0; i < count; i++) {
    final t = i / sampleRate;
    final attack = t < 0.005 ? 0.5 * (1 - math.cos(math.pi * t / 0.005)) : 1.0;
    final decay = math.exp(-t * 18.0);
    // Gentle downward pitch glide from 132 Hz → 72 Hz.
    final phase = 2 * math.pi * (72.0 * t + (60.0 / 28.0) * (1 - math.exp(-28.0 * t)));
    final fundamental = math.sin(phase);
    final warmth = math.sin(phase * 2) * 0.16 * math.exp(-t * 32.0);
    out[i] = (fundamental + warmth) * attack * decay * 0.72;
  }
  return out;
}

/// Soft airy bell whisper for hint reveal.
List<double> _synthHint() {
  const durationSec = 0.28;
  final count = (sampleRate * durationSec).round();
  final out = List<double>.filled(count, 0.0);

  for (var i = 0; i < count; i++) {
    final t = i / sampleRate;
    final attack = t < 0.015 ? 0.5 * (1 - math.cos(math.pi * t / 0.015)) : 1.0;
    final decay = math.exp(-t * 10.5);
    final s1 = math.sin(2 * math.pi * 880.0 * t); // A5
    final s2 = math.sin(2 * math.pi * 1318.51 * t) * 0.28; // E6
    out[i] = (s1 + s2) * attack * decay * 0.36;
  }
  return out;
}

/// Gentle ascending 3-note pentatonic chord arpeggio (C5 → E5 → G5) for Board Clear.
List<double> _synthWinArpeggio() {
  const durationSec = 0.95;
  final count = (sampleRate * durationSec).round();
  final out = List<double>.filled(count, 0.0);

  final notes = <(double start, double freq, double gain)>[
    (0.00, 523.25, 0.42), // C5
    (0.11, 659.25, 0.46), // E5
    (0.22, 783.99, 0.52), // G5
    (0.22, 1046.50, 0.18), // subtle C6 bloom on top
  ];

  for (var i = 0; i < count; i++) {
    final t = i / sampleRate;
    var sum = 0.0;
    for (final note in notes) {
      final nt = t - note.$1;
      if (nt < 0) continue;
      final attack = nt < 0.008 ? 0.5 * (1 - math.cos(math.pi * nt / 0.008)) : 1.0;
      final decay = math.exp(-nt * 4.6);
      final phase = 2 * math.pi * note.$2 * nt;
      final body = math.sin(phase) * 0.72 +
          ((2 / math.pi) * math.asin(math.sin(phase))) * 0.18 +
          math.sin(phase * 2) * 0.10 * math.exp(-nt * 9.0);
      sum += body * attack * decay * note.$3;
    }
    out[i] = sum.clamp(-0.92, 0.92);
  }
  return out;
}

/// Writes a 16-bit PCM mono WAV file.
void _writeWav(String path, List<double> samples) {
  final numSamples = samples.length;
  final dataSize = numSamples * 2;
  final byteData = ByteData(44 + dataSize);

  void writeAscii(int offset, String value) {
    for (var i = 0; i < value.length; i++) {
      byteData.setUint8(offset + i, value.codeUnitAt(i));
    }
  }

  // RIFF header
  writeAscii(0, 'RIFF');
  byteData.setUint32(4, 36 + dataSize, Endian.little);
  writeAscii(8, 'WAVE');

  // fmt chunk
  writeAscii(12, 'fmt ');
  byteData.setUint32(16, 16, Endian.little); // PCM chunk size
  byteData.setUint16(20, 1, Endian.little); // PCM format
  byteData.setUint16(22, 1, Endian.little); // mono
  byteData.setUint32(24, sampleRate, Endian.little);
  byteData.setUint32(28, sampleRate * 2, Endian.little); // byte rate
  byteData.setUint16(32, 2, Endian.little); // block align
  byteData.setUint16(34, 16, Endian.little); // bits per sample

  // data chunk
  writeAscii(36, 'data');
  byteData.setUint32(40, dataSize, Endian.little);

  for (var i = 0; i < numSamples; i++) {
    final clamped = samples[i].clamp(-1.0, 1.0);
    final pcm = (clamped * 32767.0).round();
    byteData.setInt16(44 + i * 2, pcm, Endian.little);
  }

  File(path).writeAsBytesSync(byteData.buffer.asUint8List());
}
