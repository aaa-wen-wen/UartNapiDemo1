/**
 * 摄像头 AI 响应服务
 * 监听摄像头检测信号，在重要事件时触发 AI 对话
 *
 * 免费部分（本地）：主人挥手 → 猫回应
 * AI 部分（DeepSeek）：
 *   - 连续 10 秒没人 → 猫想念主人
 *   - 主人出现 → 猫开心打招呼
 */
import { PetMood } from '../model/DetectionSignal';
import { deepSeekService } from './DeepSeekService';

export interface CameraAiCallback {
  onCatSay(msg: string, action: string): void; // 说话 + 动作
}

export class CameraAiService {
  private static instance: CameraAiService;
  private callback: CameraAiCallback | null = null;
  private lastMood: string = PetMood.CURIOUS;
  private lonelyStart: number = 0;
  private lonelyTriggered: boolean = false;
  private cooldownUntil: number = 0;

  static getInstance(): CameraAiService {
    if (!CameraAiService.instance) CameraAiService.instance = new CameraAiService();
    return CameraAiService.instance;
  }

  setCallback(cb: CameraAiCallback): void { this.callback = cb; }

  /** 每帧检测结果进来时调用 */
  onDetection(signal: string): void {
    const now = Date.now();
    if (now < this.cooldownUntil) return;

    // === 10秒没人 → 触发 AI ===
    if (signal === PetMood.LONELY) {
      if (this.lastMood !== PetMood.LONELY) {
        this.lonelyStart = now;
        this.lonelyTriggered = false;
      }
      if (!this.lonelyTriggered && now - this.lonelyStart > 10000) {
        this.lonelyTriggered = true;
        this.cooldownUntil = now + 60000; // 1分钟内不重复
        this.callAi('主人好像不见了...你已经离开10秒了，用可怜巴巴的语气说一句话，30字以内，带喵~和*动作*');
      }
    }

    // === 主人出现 ===
    if (this.lastMood === PetMood.LONELY &&
        (signal === PetMood.HAPPY || signal === PetMood.EXCITED)) {
      this.cooldownUntil = now + 30000;
      this.callAi('主人回来了！用开心兴奋的语气说一句话欢迎主人，30字以内，带喵~和*动作*');
    }

    // === 挥手 → 本地回应（免费）===
    if (signal === PetMood.WAVE && this.lastMood !== PetMood.WAVE) {
      if (this.callback) {
        this.callback.onCatSay('喵！主人在叫我！*开心地挥手*', 'wave');
      }
    }

    this.lastMood = signal;
  }

  private async callAi(prompt: string): Promise<void> {
    try {
      const reply = await deepSeekService.sendMessage(prompt);
      deepSeekService.clearHistory();
      if (this.callback) {
        this.callback.onCatSay(reply, 'talk');
      }
    } catch (_e) {
      // 静默失败
    }
  }

  reset(): void {
    this.lastMood = PetMood.CURIOUS;
    this.lonelyStart = 0;
    this.lonelyTriggered = false;
    this.cooldownUntil = 0;
  }
}

export const cameraAiService = CameraAiService.getInstance();
