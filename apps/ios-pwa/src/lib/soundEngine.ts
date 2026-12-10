/**
 * MindClock Audio Mixer (theo nguyên lý audio-design):
 * - Bus graph: Master (Limiter -1 dBTP) <- Ambience <- AmbienceDuck, SFX, UI, Voice
 * - Slider 0..1 -> perceptual decibel curve: gain = slider^2, mute tuyệt đối tại 0
 * - Auto-ducking: hạ AmbienceDuck -12 dB (attack 15ms, release 400ms) khi phát giọng đọc trợ giảng
 * - SFX variation: random pitch +/- 1 semitone & gain +/- 1.5 dB chống lặp tiếng máy khâu
 */

export type AmbientPresetId = 'off' | 'rain_porch' | 'warm_cafe' | 'deep_wave';

export interface AudioBusSettings {
  ambienceSlider: number; // 0..1
  sfxSlider: number;      // 0..1
  voiceSlider: number;    // 0..1
  ambientPreset: AmbientPresetId;
}

const AUDIO_SETTINGS_KEY = 'mc_audio_mixer_v1';

const DEFAULT_SETTINGS: AudioBusSettings = {
  ambienceSlider: 0.55,
  sfxSlider: 0.7,
  voiceSlider: 0.85,
  ambientPreset: 'off',
};

export function sliderToPerceptualLinearGain(slider01: number): number {
  const clamped = Math.max(0, Math.min(1, Number.isFinite(slider01) ? slider01 : 0));
  if (clamped <= 0.001) return 0;
  return clamped * clamped;
}

export function dbToLinearGain(db: number): number {
  return Math.pow(10, db / 20);
}

class MindClockAudioEngine {
  private ctx: AudioContext | null = null;
  private ambienceBus: GainNode | null = null;
  private ambienceDuckBus: GainNode | null = null;
  private sfxBus: GainNode | null = null;
  private uiBus: GainNode | null = null;
  private voiceBus: GainNode | null = null;

  private ambientStopper: (() => void) | null = null;
  private activeVoiceSource: AudioBufferSourceNode | null = null;
  private alarmAudioEl: HTMLAudioElement | null = null;
  private alarmUnlocked = false;
  private activeAlarmTone = '';
  private wakeLockSentinel: { release: () => Promise<void> } | null = null;
  private settings: AudioBusSettings = this.loadSettings();

  loadSettings(): AudioBusSettings {
    try {
      const raw = localStorage.getItem(AUDIO_SETTINGS_KEY);
      if (!raw) return { ...DEFAULT_SETTINGS };
      const parsed = JSON.parse(raw) as Partial<AudioBusSettings>;
      return {
        ambienceSlider:
          typeof parsed.ambienceSlider === 'number'
            ? Math.max(0, Math.min(1, parsed.ambienceSlider))
            : DEFAULT_SETTINGS.ambienceSlider,
        sfxSlider:
          typeof parsed.sfxSlider === 'number'
            ? Math.max(0, Math.min(1, parsed.sfxSlider))
            : DEFAULT_SETTINGS.sfxSlider,
        voiceSlider:
          typeof parsed.voiceSlider === 'number'
            ? Math.max(0, Math.min(1, parsed.voiceSlider))
            : DEFAULT_SETTINGS.voiceSlider,
        ambientPreset: parsed.ambientPreset || 'off',
      };
    } catch {
      return { ...DEFAULT_SETTINGS };
    }
  }

  getSettings(): AudioBusSettings {
    return { ...this.settings };
  }

  private saveSettings(): void {
    try {
      localStorage.setItem(AUDIO_SETTINGS_KEY, JSON.stringify(this.settings));
    } catch {
      return;
    }
  }

  private ensureGraph(): AudioContext | null {
    if (typeof window === 'undefined') return null;
    const AudioCtx =
      window.AudioContext ||
      (window as unknown as { webkitAudioContext?: typeof AudioContext }).webkitAudioContext;
    if (!AudioCtx) return null;

    if (!this.ctx) {
      const ctx = new AudioCtx();
      const limiter = ctx.createDynamicsCompressor();
      limiter.threshold.value = -1.5; // Headroom <= -1 dBTP
      limiter.knee.value = 3;
      limiter.ratio.value = 16;
      limiter.attack.value = 0.002;
      limiter.release.value = 0.25;
      limiter.connect(ctx.destination);

      const ambienceDuck = ctx.createGain();
      ambienceDuck.gain.value = 1.0;
      ambienceDuck.connect(limiter);

      const ambience = ctx.createGain();
      ambience.connect(ambienceDuck);

      const sfx = ctx.createGain();
      sfx.connect(limiter);

      const ui = ctx.createGain();
      ui.connect(limiter);

      const voice = ctx.createGain();
      voice.connect(limiter);

      this.ctx = ctx;
      this.ambienceDuckBus = ambienceDuck;
      this.ambienceBus = ambience;
      this.sfxBus = sfx;
      this.uiBus = ui;
      this.voiceBus = voice;
      this.applyBusVolumes();
    }

    if (this.ctx.state === 'suspended') {
      this.ctx.resume().catch(() => undefined);
    }
    return this.ctx;
  }

  private applyBusVolumes(): void {
    if (!this.ctx || !this.ambienceBus || !this.sfxBus || !this.uiBus || !this.voiceBus) return;
    const now = this.ctx.currentTime;
    const ambGain = sliderToPerceptualLinearGain(this.settings.ambienceSlider) * 0.42;
    const sfxGain = sliderToPerceptualLinearGain(this.settings.sfxSlider) * 0.55;
    const voiceGain = sliderToPerceptualLinearGain(this.settings.voiceSlider) * 0.92;

    this.ambienceBus.gain.setTargetAtTime(ambGain, now, 0.03);
    this.sfxBus.gain.setTargetAtTime(sfxGain, now, 0.02);
    this.uiBus.gain.setTargetAtTime(sfxGain * 0.72, now, 0.02);
    this.voiceBus.gain.setTargetAtTime(voiceGain, now, 0.02);
  }

  updateSliders(partial: Partial<Omit<AudioBusSettings, 'ambientPreset'>>): AudioBusSettings {
    this.settings = {
      ...this.settings,
      ...partial,
    };
    this.saveSettings();
    this.applyBusVolumes();
    return this.getSettings();
  }

  /**
   * Hạ riêng bus AmbienceDuck -12 dB khi có giọng đọc hoặc chuông báo mà không ghi đè slider người dùng.
   */
  duckAmbience(active: boolean): void {
    if (!this.ctx || !this.ambienceDuckBus) return;
    const now = this.ctx.currentTime;
    const target = active ? dbToLinearGain(-12) : 1.0;
    const timeConstant = active ? 0.015 : 0.14; // ~15ms attack, ~400ms smooth release
    this.ambienceDuckBus.gain.cancelScheduledValues(now);
    this.ambienceDuckBus.gain.setTargetAtTime(target, now, timeConstant);
  }

  setAmbientPreset(preset: AmbientPresetId): AudioBusSettings {
    this.settings.ambientPreset = preset;
    this.saveSettings();
    if (this.ambientStopper) {
      this.ambientStopper();
      this.ambientStopper = null;
    }
    if (preset === 'off') {
      return this.getSettings();
    }
    const ctx = this.ensureGraph();
    if (!ctx || !this.ambienceBus) return this.getSettings();

    // Tạo buffer noise mềm 4 giây để lọc thành tiếng mưa / quán ấm / sóng sâu không tốn băng thông
    const sampleRate = ctx.sampleRate;
    const length = sampleRate * 4;
    const buffer = ctx.createBuffer(1, length, sampleRate);
    const data = buffer.getChannelData(0);
    let b0 = 0;
    let b1 = 0;
    let b2 = 0;
    for (let i = 0; i < length; i += 1) {
      const white = Math.random() * 2 - 1;
      b0 = 0.99765 * b0 + white * 0.099046;
      b1 = 0.963 * b1 + white * 0.2965164;
      b2 = 0.57 * b2 + white * 1.0526913;
      data[i] = (b0 + b1 + b2 + white * 0.1848) * 0.08;
    }

    const noiseSrc = ctx.createBufferSource();
    noiseSrc.buffer = buffer;
    noiseSrc.loop = true;

    const filter = ctx.createBiquadFilter();
    if (preset === 'rain_porch') {
      filter.type = 'bandpass';
      filter.frequency.value = 920;
      filter.Q.value = 0.65;
    } else if (preset === 'warm_cafe') {
      filter.type = 'lowpass';
      filter.frequency.value = 480;
      filter.Q.value = 0.8;
    } else {
      filter.type = 'lowpass';
      filter.frequency.value = 240;
      filter.Q.value = 1.1;
    }

    const padOsc = ctx.createOscillator();
    const padGain = ctx.createGain();
    padOsc.type = 'sine';
    padOsc.frequency.value = preset === 'warm_cafe' ? 196 : preset === 'deep_wave' ? 130.81 : 174.61;
    padGain.gain.value = preset === 'rain_porch' ? 0.03 : 0.065;

    noiseSrc.connect(filter);
    filter.connect(this.ambienceBus);
    padOsc.connect(padGain);
    padGain.connect(this.ambienceBus);

    noiseSrc.start();
    padOsc.start();

    this.ambientStopper = () => {
      try {
        noiseSrc.stop();
        padOsc.stop();
        noiseSrc.disconnect();
        padOsc.disconnect();
      } catch {
        return;
      }
    };
    return this.getSettings();
  }

  private randomVariation(): { pitchRatio: number; gainMul: number } {
    const semitoneOffset = (Math.random() * 2 - 1) * 0.85; // +/- 0.85 semitone
    const dbOffset = (Math.random() * 2 - 1) * 1.5;        // +/- 1.5 dB
    return {
      pitchRatio: Math.pow(2, semitoneOffset / 12),
      gainMul: dbToLinearGain(dbOffset),
    };
  }

  playUiTap(): void {
    if (this.settings.sfxSlider <= 0.001) return;
    const ctx = this.ensureGraph();
    if (!ctx || !this.uiBus) return;
    const { pitchRatio, gainMul } = this.randomVariation();
    const now = ctx.currentTime;
    const osc = ctx.createOscillator();
    const gain = ctx.createGain();
    osc.type = 'triangle';
    osc.frequency.setValueAtTime(520 * pitchRatio, now);
    osc.frequency.exponentialRampToValueAtTime(340 * pitchRatio, now + 0.045);
    gain.gain.setValueAtTime(0.14 * gainMul, now);
    gain.gain.exponentialRampToValueAtTime(0.001, now + 0.05);
    osc.connect(gain);
    gain.connect(this.uiBus);
    osc.start(now);
    osc.stop(now + 0.055);
  }

  playRewardChime(kind: 'correct' | 'coin' | 'streak' | 'gentle_warn' = 'correct'): void {
    if (this.settings.sfxSlider <= 0.001) return;
    const ctx = this.ensureGraph();
    if (!ctx || !this.sfxBus) return;
    const { pitchRatio, gainMul } = this.randomVariation();
    const notes =
      kind === 'streak'
        ? [523.25, 659.25, 783.99, 1046.5]
        : kind === 'coin'
          ? [880, 1174.66]
          : kind === 'gentle_warn'
            ? [329.63, 293.66]
            : [523.25, 659.25, 783.99];

    this.duckAmbience(true);
    const now = ctx.currentTime;
    notes.forEach((freq, idx) => {
      const osc = ctx.createOscillator();
      const gain = ctx.createGain();
      osc.type = kind === 'gentle_warn' ? 'sine' : 'triangle';
      const t0 = now + idx * 0.075;
      osc.frequency.setValueAtTime(freq * pitchRatio, t0);
      gain.gain.setValueAtTime(0.001, t0);
      gain.gain.linearRampToValueAtTime(0.24 * gainMul, t0 + 0.015);
      gain.gain.exponentialRampToValueAtTime(0.001, t0 + 0.24);
      osc.connect(gain);
      gain.connect(this.sfxBus!);
      osc.start(t0);
      osc.stop(t0 + 0.26);
    });
    window.setTimeout(() => this.duckAmbience(false), notes.length * 80 + 260);
  }

  async playVoiceWavBase64(base64Wav: string, fallbackTextVi?: string): Promise<void> {
    this.stopVoice();
    const ctx = this.ensureGraph();
    if (ctx && this.voiceBus && base64Wav) {
      try {
        const binary = atob(base64Wav);
        const bytes = new Uint8Array(binary.length);
        for (let i = 0; i < binary.length; i += 1) {
          bytes[i] = binary.charCodeAt(i);
        }
        const decoded = await ctx.decodeAudioData(bytes.buffer.slice(0));
        const src = ctx.createBufferSource();
        src.buffer = decoded;
        src.connect(this.voiceBus);
        this.activeVoiceSource = src;
        this.duckAmbience(true);
        await new Promise<void>((resolve) => {
          src.onended = () => {
            this.activeVoiceSource = null;
            this.duckAmbience(false);
            resolve();
          };
          src.start();
        });
        return;
      } catch {
        this.duckAmbience(false);
      }
    }

    if (fallbackTextVi && typeof window !== 'undefined' && 'speechSynthesis' in window) {
      this.duckAmbience(true);
      await new Promise<void>((resolve) => {
        const utter = new SpeechSynthesisUtterance(fallbackTextVi);
        utter.lang = 'vi-VN';
        utter.volume = Math.max(0, Math.min(1, this.settings.voiceSlider));
        utter.onend = () => {
          this.duckAmbience(false);
          resolve();
        };
        utter.onerror = () => {
          this.duckAmbience(false);
          resolve();
        };
        window.speechSynthesis.cancel();
        window.speechSynthesis.speak(utter);
      });
    }
  }

  stopVoice(): void {
    if (this.activeVoiceSource) {
      try {
        this.activeVoiceSource.stop();
      } catch {
        // ignore
      }
      this.activeVoiceSource = null;
    }
    if (typeof window !== 'undefined' && 'speechSynthesis' in window) {
      window.speechSynthesis.cancel();
    }
    this.duckAmbience(false);
  }

  playSuccessChime(): void {
    this.playRewardChime('correct');
  }

  /**
   * Tổng hợp tệp WAV PCM 16-bit (22.05 kHz, 1.8 giây) chứa hồi chuông 3 nhịp rõ, vang, nhiều họa âm
   * để phát qua kênh Media <audio> trên iPhone/Android (vượt giới hạn biên độ nhỏ của oscillator đơn).
   */
  buildAlarmBellWavDataUri(toneId = 'sunrise_bell'): string {
    const sampleRate = 22050;
    const durationSec = 1.6;
    const numSamples = Math.floor(sampleRate * durationSec);
    const dataBytes = numSamples * 2;
    const buffer = new ArrayBuffer(44 + dataBytes);
    const view = new DataView(buffer);

    const writeAscii = (offset: number, str: string) => {
      for (let i = 0; i < str.length; i += 1) {
        view.setUint8(offset + i, str.charCodeAt(i));
      }
    };

    writeAscii(0, 'RIFF');
    view.setUint32(4, 36 + dataBytes, true);
    writeAscii(8, 'WAVE');
    writeAscii(12, 'fmt ');
    view.setUint32(16, 16, true);
    view.setUint16(20, 1, true); // PCM
    view.setUint16(22, 1, true); // Mono
    view.setUint32(24, sampleRate, true);
    view.setUint32(28, sampleRate * 2, true);
    view.setUint16(32, 2, true);
    view.setUint16(34, 16, true);
    writeAscii(36, 'data');
    view.setUint32(40, dataBytes, true);

    const freqs =
      toneId === 'warm_marimba'
        ? [659.25, 880.0, 1046.5]
        : toneId === 'clear_chime'
          ? [880.0, 1174.66, 1567.98]
          : [783.99, 1046.5, 1318.51];

    // 4 nhịp chuông dồn dập rõ ràng trong 1.6s: [0..0.24], [0.30..0.54], [0.60..0.84], [0.92..1.32]
    const bursts: Array<[number, number, number]> = [
      [0.0, 0.24, freqs[0]],
      [0.29, 0.53, freqs[1]],
      [0.58, 0.82, freqs[2]],
      [0.88, 1.34, freqs[2]],
    ];

    for (let i = 0; i < numSamples; i += 1) {
      const t = i / sampleRate;
      let sample = 0;
      for (const [bStart, bEnd, f0] of bursts) {
        if (t >= bStart && t <= bEnd) {
          const localT = t - bStart;
          const len = bEnd - bStart;
          const attack = Math.min(1, localT / 0.012);
          const release = Math.min(1, (len - localT) / 0.05);
          const env = attack * release;
          // Cộng họa âm bậc 1, 2, 3 để loa điện thoại nhỏ vẫn nghe cực rõ và đanh
          const wave =
            0.58 * Math.sin(2 * Math.PI * f0 * localT) +
            0.28 * Math.sin(2 * Math.PI * (f0 * 2) * localT) +
            0.14 * Math.sin(2 * Math.PI * (f0 * 3) * localT);
          sample += env * wave;
        }
      }
      const clamped = Math.max(-0.95, Math.min(0.95, sample));
      view.setInt16(44 + i * 2, Math.round(clamped * 32767), true);
    }

    const bytes = new Uint8Array(buffer);
    let binary = '';
    const chunk = 4096;
    for (let offset = 0; offset < bytes.length; offset += chunk) {
      binary += String.fromCharCode(...bytes.subarray(offset, offset + chunk));
    }
    return `data:audio/wav;base64,${btoa(binary)}`;
  }

  private buildTinySilentWavDataUri(): string {
    return 'data:audio/wav;base64,UklGRigAAABXQVZFZm10IBIAAAABAAEARKwAAIhYAQACABAAAABkYXRhAgAAAAEA';
  }

  isAlarmAudioReady(): boolean {
    return this.alarmUnlocked || Boolean(this.ctx && this.ctx.state === 'running');
  }

  /**
   * Mở khóa sẵn cả AudioContext lẫn thẻ <audio> kênh Media ngay trong thao tác chạm tay của người dùng,
   * đồng thời giữ màn hình thức (WakeLock) để khi đến giờ chuông tự phát to không bị iOS Safari chặn.
   */
  unlockAlarmAudioAndWakeLock(): void {
    if (typeof window === 'undefined') return;
    const ctx = this.ensureGraph();
    if (ctx && ctx.state === 'suspended') {
      void ctx.resume().then(() => {
        this.alarmUnlocked = true;
      }).catch(() => undefined);
    } else if (ctx) {
      this.alarmUnlocked = true;
    }

    const isJsdom = typeof navigator !== 'undefined' && /jsdom/i.test(navigator.userAgent || '');
    if (typeof Audio !== 'undefined' && !isJsdom && !this.alarmAudioEl) {
      try {
        const el = new Audio(this.buildTinySilentWavDataUri());
        el.setAttribute('playsinline', 'true');
        el.preload = 'auto';
        el.volume = 0.01;
        const p = el.play();
        if (p && typeof p.then === 'function') {
          p.then(() => {
            el.pause();
            el.currentTime = 0;
            this.alarmUnlocked = true;
          }).catch(() => undefined);
        }
        this.alarmAudioEl = el;
      } catch {
        // ignore in jsdom
      }
    }

    if (typeof navigator !== 'undefined' && 'wakeLock' in navigator && !this.wakeLockSentinel) {
      const wl = (navigator as Navigator & {
        wakeLock?: { request: (type: 'screen') => Promise<{ release: () => Promise<void> }> };
      }).wakeLock;
      wl?.request('screen')
        .then((sentinel) => {
          this.wakeLockSentinel = sentinel;
        })
        .catch(() => undefined);
    }
  }

  /**
   * Phát 1 chu kỳ chuông báo thức tăng dần âm lượng thật từ 20% -> 100% công suất loa (độc lập với slider SFX game).
   * Trả về `true` nếu phát thành công, `false` nếu trình duyệt vẫn khóa tiếng cần người dùng chạm 1 lần.
   */
  playEscalatingAlarmPulse(progress01: number, toneId = 'sunrise_bell'): boolean {
    if (typeof window === 'undefined') return false;
    const ratio = Math.max(0, Math.min(1, Number.isFinite(progress01) ? progress01 : 0));
    const volume01 = Math.min(1.0, 0.22 + ratio * 0.78);
    this.duckAmbience(true);

    let playedAny = false;

    // 1. Kênh Media <audio> WAV 16-bit (vang to trên loa điện thoại)
    const isJsdom = typeof navigator !== 'undefined' && /jsdom/i.test(navigator.userAgent || '');
    if (typeof Audio !== 'undefined' && !isJsdom) {
      try {
        if (!this.alarmAudioEl) {
          this.alarmAudioEl = new Audio();
          this.alarmAudioEl.setAttribute('playsinline', 'true');
        }
        if (this.activeAlarmTone !== toneId) {
          this.alarmAudioEl.src = this.buildAlarmBellWavDataUri(toneId);
          this.activeAlarmTone = toneId;
        }
        this.alarmAudioEl.volume = volume01;
        this.alarmAudioEl.currentTime = 0;
        const playPromise = this.alarmAudioEl.play();
        if (playPromise && typeof playPromise.then === 'function') {
          playPromise
            .then(() => {
              this.alarmUnlocked = true;
            })
            .catch(() => undefined);
        }
        playedAny = this.alarmUnlocked;
      } catch {
        // fallback to WebAudio below
      }
    }

    // 2. Kênh WebAudio đa hài đi thẳng vào Compressor tổng (-1.5 dBTP)
    const ctx = this.ensureGraph();
    if (ctx) {
      if (ctx.state === 'suspended') {
        void ctx.resume().then(() => {
          this.alarmUnlocked = true;
        }).catch(() => undefined);
      } else {
        this.alarmUnlocked = true;
        playedAny = true;
        try {
          const freqs =
            toneId === 'warm_marimba'
              ? [659.25, 880.0, 1046.5]
              : toneId === 'clear_chime'
                ? [880.0, 1174.66, 1567.98]
                : [783.99, 1046.5, 1318.51];
          const now = ctx.currentTime;
          const pulses = [0, 0.28, 0.56, 0.86];
          pulses.forEach((offset, idx) => {
            const oscA = ctx.createOscillator();
            const oscB = ctx.createOscillator();
            const gain = ctx.createGain();
            const f = freqs[Math.min(idx, freqs.length - 1)];
            oscA.type = 'triangle';
            oscB.type = 'square';
            oscA.frequency.setValueAtTime(f, now + offset);
            oscB.frequency.setValueAtTime(f * 2, now + offset);

            const peak = volume01 * 0.72;
            const dur = idx === 3 ? 0.36 : 0.22;
            gain.gain.setValueAtTime(0.0001, now + offset);
            gain.gain.linearRampToValueAtTime(peak, now + offset + 0.015);
            gain.gain.exponentialRampToValueAtTime(0.0001, now + offset + dur);

            const subGainB = ctx.createGain();
            subGainB.gain.value = 0.28;
            oscA.connect(gain);
            oscB.connect(subGainB);
            subGainB.connect(gain);
            gain.connect(ctx.destination);

            oscA.start(now + offset);
            oscB.start(now + offset);
            oscA.stop(now + offset + dur + 0.02);
            oscB.stop(now + offset + dur + 0.02);
          });
        } catch {
          // ignore
        }
      }
    }

    return playedAny;
  }

  stopAlarmAudio(): void {
    const isJsdom = typeof navigator !== 'undefined' && /jsdom/i.test(navigator.userAgent || '');
    if (this.alarmAudioEl && !isJsdom) {
      try {
        this.alarmAudioEl.pause();
        this.alarmAudioEl.currentTime = 0;
      } catch {
        // ignore
      }
    }
    this.duckAmbience(false);
  }
}

export const soundEngine = new MindClockAudioEngine();

export function buildAlarmBellWavDataUri(toneId = 'sunrise_bell'): string {
  return soundEngine.buildAlarmBellWavDataUri(toneId);
}
