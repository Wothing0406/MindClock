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
}

export const soundEngine = new MindClockAudioEngine();
