/**
 * 语音服务 v4 - 百度云方案（不依赖电脑）
 *
 * 架构:
 *   SC3568HA开发板 (APP)                        百度云
 *   ┌─────────────────────────────┐      ┌──────────────────┐
 *   │ AudioCapturer 录音 → PCM    │ POST │ 语音识别 API     │
 *   │ → 拼WAV → HTTP POST         │─────→│ → 返回文字       │
 *   │                             │      └──────────────────┘
 *   │ DeepSeek → 得到回答         │
 *   │                             │      ┌──────────────────┐
 *   │ HTTP POST 文字              │─────→│ 语音合成 API     │
 *   │ ← MP3音频                   │      │ → 返回MP3        │
 *   │ AVPlayer 播放               │      └──────────────────┘
 *   └─────────────────────────────┘
 *
 * 配置:
 *   去 https://console.bce.baidu.com/ai/#/ai/speech/overview
 *   创建应用 → 获取 API Key 和 Secret Key → 填到下方
 */

import { audio } from '@kit.AudioKit';
import { media } from '@kit.MediaKit';
import http from '@ohos.net.http';
import { BusinessError } from '@ohos.base';
import fs from '@ohos.file.fs';

// ==================== 配置 ====================
const BAIDU_API_KEY = 'YOUR_BAIDU_API_KEY';
const BAIDU_SECRET_KEY = 'YOUR_BAIDU_SECRET_KEY';
const BAIDU_TOKEN_URL = 'https://aip.baidubce.com/oauth/2.0/token';
const BAIDU_ASR_URL = 'https://vop.baidu.com/server_api';

// TTS用局域网Python Server（edge-tts，能出声）
const TTS_SERVER = 'http://10.237.102.206:8765/tts';

// ==================== 录音参数 ====================
const SAMPLE_RATE: number = 16000;
const CHANNELS: number = 1;
const SAMPLE_BITS: number = 16;
const MAX_RECORD_DURATION_MS: number = 60000;
const BYTES_PER_SAMPLE: number = SAMPLE_BITS / 8;
const BYTES_PER_SEC: number = SAMPLE_RATE * CHANNELS * BYTES_PER_SAMPLE;

// ==================== Token 缓存 ====================
let cachedToken: string = '';
let tokenExpireTime: number = 0;

// ==================== 百度发音人 ====================
export const VOICE_OPTIONS: string[] = [
  '度小宇',  // 男声
  '度小美',  // 女声
  '度逍遥',  // 活泼男声
  '度丫丫',  // 可爱女童声
];

// ==================== 接口 ====================
export interface SpeechResultListener {
  onResult(text: string): void;
  onError(error: string): void;
  onStart(): void;
  onStop(): void;
}

export interface ParsedAIResponse {
  speak: string;
  action: string;
}

export function parseAIResponse(text: string): ParsedAIResponse {
  const actionRegex: RegExp = /\*([^*]+)\*/g;
  let action: string = '';
  let match: RegExpExecArray | null;
  while ((match = actionRegex.exec(text)) !== null) {
    action = match[1];
  }
  const speak: string = text.replace(/\*[^*]+\*/g, '').trim();
  return { speak: speak, action: action };
}

// ==================== Base64 ====================
const CHARS: string = 'ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789+/';

function uint8ArrayToBase64(bytes: Uint8Array): string {
  let result: string = '';
  for (let i: number = 0; i < bytes.length; i += 3) {
    const b0: number = bytes[i];
    const b1: number = i + 1 < bytes.length ? bytes[i + 1] : 0;
    const b2: number = i + 2 < bytes.length ? bytes[i + 2] : 0;
    result += CHARS.charAt(b0 >> 2);
    result += CHARS.charAt(((b0 & 3) << 4) | (b1 >> 4));
    result += i + 1 < bytes.length ? CHARS.charAt(((b1 & 15) << 2) | (b2 >> 6)) : '=';
    result += i + 2 < bytes.length ? CHARS.charAt(b2 & 63) : '=';
  }
  return result;
}

// ==================== WAV 封装 ====================
function pcmToWav(pcmData: ArrayBuffer): ArrayBuffer {
  const pcmBytes: Uint8Array = new Uint8Array(pcmData);
  const dataLength: number = pcmBytes.length;
  const wav: Uint8Array = new Uint8Array(44 + dataLength);
  const v: DataView = new DataView(wav.buffer);

  v.setUint8(0, 0x52); v.setUint8(1, 0x49); v.setUint8(2, 0x46); v.setUint8(3, 0x46);
  v.setUint32(4, 36 + dataLength, true);
  v.setUint8(8, 0x57); v.setUint8(9, 0x41); v.setUint8(10, 0x56); v.setUint8(11, 0x45);
  v.setUint8(12, 0x66); v.setUint8(13, 0x6D); v.setUint8(14, 0x74); v.setUint8(15, 0x20);
  v.setUint32(16, 16, true);
  v.setUint16(20, 1, true);
  v.setUint16(22, CHANNELS, true);
  v.setUint32(24, SAMPLE_RATE, true);
  v.setUint32(28, SAMPLE_RATE * CHANNELS * BYTES_PER_SAMPLE, true);
  v.setUint16(32, CHANNELS * BYTES_PER_SAMPLE, true);
  v.setUint16(34, SAMPLE_BITS, true);
  v.setUint8(36, 0x64); v.setUint8(37, 0x61); v.setUint8(38, 0x74); v.setUint8(39, 0x61);
  v.setUint32(40, dataLength, true);

  wav.set(pcmBytes, 44);
  return wav.buffer as ArrayBuffer;
}

// ==================== 语音服务 ====================
export class SpeechService {
  private static instance: SpeechService;
  private audioCapturer: audio.AudioCapturer | null = null;
  private resultListener: SpeechResultListener | null = null;
  private _isRecording: boolean = false;
  private _isPlaying: boolean = false;
  private recordedChunks: ArrayBuffer[] = [];
  private _voice: string = '度小宇'; // 百度发音人

  private constructor() {}

  static getInstance(): SpeechService {
    if (!SpeechService.instance) SpeechService.instance = new SpeechService();
    return SpeechService.instance;
  }

  get isRecording(): boolean { return this._isRecording; }
  get isPlaying(): boolean { return this._isPlaying; }
  get isAvailable(): boolean { return true; }

  getVoice(): string { return this._voice; }
  setVoice(voice: string): void { this._voice = voice; }

  // ==================== 百度 Token ====================
  private async getBaiduToken(): Promise<string> {
    if (cachedToken && Date.now() < tokenExpireTime) return cachedToken;

    const resp: string = await this.httpGet(
      BAIDU_TOKEN_URL + '?grant_type=client_credentials&client_id=' +
      BAIDU_API_KEY + '&client_secret=' + BAIDU_SECRET_KEY,
      10000
    );
    const json: Record<string, Object> = JSON.parse(resp);
    cachedToken = json['access_token'] as string;
    tokenExpireTime = Date.now() + ((json['expires_in'] as number) - 300) * 1000;
    return cachedToken;
  }

  // ==================== HTTP 请求 ====================
  private httpGet(url: string, timeout: number): Promise<string> {
    return new Promise<string>((resolve, reject) => {
      const req: http.HttpRequest = http.createHttp();
      req.request(url, { method: http.RequestMethod.GET, connectTimeout: timeout, readTimeout: timeout },
        (err: BusinessError, data: http.HttpResponse) => {
          req.destroy();
          if (!err) resolve(data.result as string);
          else reject(err.message || '请求失败');
        });
    });
  }

  private httpPost(url: string, body: string, contentType: string, timeout: number): Promise<string> {
    return new Promise<string>((resolve, reject) => {
      const req: http.HttpRequest = http.createHttp();
      req.request(url, {
        method: http.RequestMethod.POST,
        header: { 'Content-Type': contentType },
        extraData: body,
        connectTimeout: timeout,
        readTimeout: timeout
      }, (err: BusinessError, data: http.HttpResponse) => {
        req.destroy();
        if (!err) resolve(data.result as string);
        else reject(err.message || '请求失败');
      });
    });
  }

  // ==================== 语音识别 ASR ====================
  private async doAsr(wavBase64: string, wavLen: number): Promise<string> {
    const token: string = await this.getBaiduToken();
    const body: string = JSON.stringify({
      format: 'wav',
      rate: SAMPLE_RATE,
      channel: CHANNELS,
      cuid: 'huaiwei_cat',
      token: token,
      speech: wavBase64,
      len: wavLen
    });
    const resp: string = await this.httpPost(BAIDU_ASR_URL, body, 'application/json', 15000);
    const json: Record<string, Object> = JSON.parse(resp);
    const errNo: number = json['err_no'] as number;
    if (errNo === 0) {
      const results: string[] = json['result'] as string[];
      return (results && results.length > 0) ? results[0] : '';
    }
    throw new Error('识别失败: ' + (json['err_msg'] as string));
  }

  // ==================== 语音合成 TTS ====================
  private async doTts(text: string): Promise<ArrayBuffer> {
    const resp: string = await this.httpPost(TTS_SERVER,
      JSON.stringify({ text: text, voice: 'zh-CN-XiaoxiaoNeural', rate: '+30%' }),
      'application/json',
      30000
    );
    const json: Record<string, Object> = JSON.parse(resp);
    if ((json['code'] as number) === 0) {
      // base64 → ArrayBuffer
      const b64: string = json['mp3'] as string;
      return this.base64ToBuffer(b64);
    }
    throw new Error((json['message'] as string) || 'TTS失败');
  }

  private base64ToBuffer(b64: string): ArrayBuffer {
    const cleaned: string = b64.replace(/=+$/, '');
    const bytes: number[] = [];
    for (let i: number = 0; i < cleaned.length; i += 4) {
      const c0: number = CHARS.indexOf(cleaned[i]);
      const c1: number = CHARS.indexOf(cleaned[i + 1]);
      const c2: number = i + 2 < cleaned.length ? CHARS.indexOf(cleaned[i + 2]) : 64;
      const c3: number = i + 3 < cleaned.length ? CHARS.indexOf(cleaned[i + 3]) : 64;
      bytes.push((c0 << 2) | (c1 >> 4));
      if (c2 !== 64) bytes.push(((c1 & 15) << 4) | (c2 >> 2));
      if (c3 !== 64) bytes.push(((c2 & 3) << 6) | c3);
    }
    const buf: ArrayBuffer = new ArrayBuffer(bytes.length);
    const arr: Uint8Array = new Uint8Array(buf);
    for (let i: number = 0; i < bytes.length; i++) arr[i] = bytes[i];
    return buf;
  }

  // ==================== 录音 ====================
  async startListening(listener: SpeechResultListener): Promise<void> {
    if (this._isRecording) return;
    this.resultListener = listener;
    this.recordedChunks = [];

    try {
      const capturerOptsList: audio.AudioCapturerOptions[] = [
        {
          streamInfo: {
            samplingRate: audio.AudioSamplingRate.SAMPLE_RATE_16000,
            channels: audio.AudioChannel.CHANNEL_1,
            sampleFormat: audio.AudioSampleFormat.SAMPLE_FORMAT_S16LE,
            encodingType: audio.AudioEncodingType.ENCODING_TYPE_RAW
          },
          capturerInfo: { source: audio.SourceType.SOURCE_TYPE_MIC, capturerFlags: 0 }
        },
        {
          streamInfo: {
            samplingRate: audio.AudioSamplingRate.SAMPLE_RATE_8000,
            channels: audio.AudioChannel.CHANNEL_1,
            sampleFormat: audio.AudioSampleFormat.SAMPLE_FORMAT_S16LE,
            encodingType: audio.AudioEncodingType.ENCODING_TYPE_RAW
          },
          capturerInfo: { source: audio.SourceType.SOURCE_TYPE_MIC, capturerFlags: 0 }
        },
        {
          streamInfo: {
            samplingRate: audio.AudioSamplingRate.SAMPLE_RATE_48000,
            channels: audio.AudioChannel.CHANNEL_1,
            sampleFormat: audio.AudioSampleFormat.SAMPLE_FORMAT_S16LE,
            encodingType: audio.AudioEncodingType.ENCODING_TYPE_RAW
          },
          capturerInfo: { source: audio.SourceType.SOURCE_TYPE_VOICE_COMMUNICATION, capturerFlags: 0 }
        }
      ];

      let lastError: string = '';
      let created: boolean = false;

      for (let i = 0; i < capturerOptsList.length; i++) {
        try {
          this.audioCapturer = await audio.createAudioCapturer(capturerOptsList[i]);
          await this.audioCapturer.start();
          created = true;
          break;
        } catch (e) {
          lastError = JSON.stringify(e);
          if (this.audioCapturer) { try { this.audioCapturer.release(); } catch (r) {} }
          this.audioCapturer = null;
        }
      }

      if (!created) throw new Error('所有音频配置均失败: ' + lastError);

      this._isRecording = true;
      listener.onStart();

      const startTime: number = Date.now();
      this.pollReadAudio(startTime);
    } catch (e) {
      this._isRecording = false;
      const errMsg: string = e instanceof Error ? e.message : JSON.stringify(e);
      if (errMsg.includes('Permission') || errMsg.includes('permission')) {
        listener.onError('请授予麦克风权限后重试');
      } else if (errMsg.includes('device') || errMsg.includes('Device')) {
        listener.onError('未检测到麦克风设备');
      } else {
        listener.onError('麦克风启动失败: ' + errMsg.substring(0, 40));
      }
    }
  }

  private pollReadAudio(startTime: number): void {
    if (!this._isRecording || !this.audioCapturer) return;

    const bufSize: number = 1280;
    this.audioCapturer.read(bufSize, false).then((buf: ArrayBuffer) => {
      if (!this._isRecording) return;
      if (buf.byteLength > 0) this.recordedChunks.push(buf.slice(0));

      if (Date.now() - startTime >= MAX_RECORD_DURATION_MS) {
        this.finishRecording();
      } else {
        setTimeout(() => { this.pollReadAudio(startTime); }, 50);
      }
    }).catch(() => {
      if (this._isRecording) {
        setTimeout(() => { this.pollReadAudio(startTime); }, 50);
      }
    });
  }

  private mergeBuffers(): ArrayBuffer {
    let total: number = 0;
    for (const buf of this.recordedChunks) total += buf.byteLength;
    const merged: Uint8Array = new Uint8Array(total);
    let offset: number = 0;
    for (const buf of this.recordedChunks) {
      merged.set(new Uint8Array(buf), offset);
      offset += buf.byteLength;
    }
    return merged.buffer as ArrayBuffer;
  }

  private async finishRecording(): Promise<void> {
    if (!this._isRecording) return;
    this._isRecording = false;

    try {
      if (this.audioCapturer) {
        await this.audioCapturer.stop();
        this.audioCapturer.release();
        this.audioCapturer = null;
      }
    } catch (e) {}

    if (this.recordedChunks.length === 0) {
      this.resultListener?.onError('没有录到声音');
      this.resultListener?.onStop();
      return;
    }

    try {
      const pcm: ArrayBuffer = this.mergeBuffers();
      const wav: ArrayBuffer = pcmToWav(pcm);
      const wavBytes: Uint8Array = new Uint8Array(wav);
      const b64: string = uint8ArrayToBase64(wavBytes);

      this.resultListener?.onStart();

      const text: string = await this.doAsr(b64, wav.byteLength);
      if (text && text.length > 0) {
        this.resultListener?.onResult(text);
      } else {
        this.resultListener?.onError('没有识别到语音');
      }
    } catch (e) {
      const msg = e instanceof Error ? e.message : JSON.stringify(e);
      this.resultListener?.onError(msg);
    }
    this.resultListener?.onStop();
  }

  async stopListening(): Promise<void> {
    if (!this._isRecording) return;
    await this.finishRecording();
  }

  // ==================== 语音播放 ====================
  async speak(text: string): Promise<void> {
    if (!text || text.trim().length === 0) return;
    try {
      this._isPlaying = true;
      const audioData: ArrayBuffer = await this.doTts(text);
      if (!audioData || audioData.byteLength < 100) {
        console.error('[TTS] 音频数据太小: ' + (audioData ? audioData.byteLength : 0));
        this._isPlaying = false;
        return;
      }

      const ctx = getContext();
      const tmpFile: string = ctx.cacheDir + '/tts_temp.mp3';
      const file: fs.File = fs.openSync(tmpFile, fs.OpenMode.CREATE | fs.OpenMode.WRITE_ONLY);
      fs.writeSync(file.fd, audioData);
      fs.closeSync(file);

      const avPlayer: media.AVPlayer = await media.createAVPlayer();
      await new Promise<void>((resolve: () => void) => {
        let done: boolean = false;
        const finish = () => {
          if (!done) { done = true; avPlayer.release(); try { fs.unlinkSync(tmpFile); } catch (e) {}; resolve(); }
        };
        avPlayer.on('stateChange', (state: string) => {
          if (state === 'initialized') avPlayer.prepare().catch(() => {});
          if (state === 'prepared') avPlayer.play().catch(() => {});
          if (state === 'completed' || state === 'stopped' || state === 'error') finish();
        });
        avPlayer.on('error', () => finish());
        const rf: fs.File = fs.openSync(tmpFile, fs.OpenMode.READ_ONLY);
        avPlayer.fdSrc = { fd: rf.fd, offset: 0, length: audioData.byteLength };
      });
      this._isPlaying = false;
    } catch (e) {
      console.error('[TTS] 播放失败: ' + (e instanceof Error ? e.message : ''));
      this._isPlaying = false;
    }
  }

  async stopSpeaking(): Promise<void> {
    this._isPlaying = false;
  }

  async destroy(): Promise<void> {
    await this.stopListening();
    await this.stopSpeaking();
  }
}

export const speechService = SpeechService.getInstance();
