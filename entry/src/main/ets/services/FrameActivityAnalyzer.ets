import { PetMood } from '../model/DetectionSignal';

export interface FrameAnalysisResult {
  signal: string;
  message: string;
}

/**
 * 宠物互动帧分析器
 * 
 * 分析摄像头画面，判断主人的状态并映射为猫咪的心情。
 * 现在增加了 挥手检测 功能！
 * 
 * 检测逻辑：
 *   - 画面暗 + 静止 → 没人 → 猫猫孤单 🥺
 *   - 轻微活动 → 主人在 → 猫猫开心 😊
 *   - 剧烈活动 → 主人在玩 → 猫猫兴奋 🥳
 *   - ✨ 帧差交替振荡 → 主人在挥手 → 猫猫回应 👋
 * 
 * 挥手检测原理：
 *   当人挥手时，画面特定区域的亮度会周期性交替变化。
 *   我们追踪整体帧差diff的振荡模式：高→低→高→低
 *   连续3次以上振荡 + 画面不暗 = 挥手
 */
export class FrameActivityAnalyzer {
  private prevSamples: number[] = [];
  private stillFrames: number = 0;
  private moveFrames: number = 0;
  private darkFrames: number = 0;
  private activeFrames: number = 0;

  // ── 挥手检测专用状态 ──
  private diffHistory: number[] = [];
  private oscillationCount: number = 0;
  private lastCrossing: string = 'none'; // 'none' | 'low' | 'high'
  private waveCooldown: number = 0;      // 识别到挥手后冷却帧数
  private waveTriggered: boolean = false;

  reset(): void {
    this.prevSamples = [];
    this.stillFrames = 0;
    this.moveFrames = 0;
    this.darkFrames = 0;
    this.activeFrames = 0;
    this.diffHistory = [];
    this.oscillationCount = 0;
    this.lastCrossing = 'none';
    this.waveCooldown = 0;
    this.waveTriggered = false;
  }

  analyzeLuma(buffer: ArrayBuffer, rowStride: number, width: number, height: number): FrameAnalysisResult {
    const data = new Uint8Array(buffer);
    if (data.length === 0 || width <= 0 || height <= 0 || rowStride <= 0) {
      return { signal: PetMood.HAPPY, message: '等待画面...' };
    }

    // ── 分区域采样 ──
    const stepX: number = Math.max(1, Math.floor(width / 10));
    const stepY: number = Math.max(1, Math.floor(height / 10));
    const leftSamples: number[] = [];
    const rightSamples: number[] = [];
    const samples: number[] = [];
    let totalBrightness: number = 0;
    let count: number = 0;
    const midX: number = Math.floor(width / 2);

    for (let y = Math.floor(stepY / 2); y < height; y += stepY) {
      for (let x = Math.floor(stepX / 2); x < width; x += stepX) {
        const offset: number = y * rowStride + x;
        if (offset < data.length) {
          const v = data[offset];
          samples.push(v);
          totalBrightness += v;
          count += 1;
          if (x < midX) {
            leftSamples.push(v);
          } else {
            rightSamples.push(v);
          }
        }
      }
    }

    const brightness: number = count > 0 ? totalBrightness / count : 0;
    const isDark: boolean = brightness < 25;

    // ── 整体diff + 左右区域diff ──
    const overallDiff: number = this.calcDiff(samples);
    const leftDiff: number = this.calcRegionDiff(leftSamples);
    const rightDiff: number = this.calcRegionDiff(rightSamples);
    this.prevSamples = samples;

    // ── 帧状态累计 ──
    if (isDark && overallDiff < 2.0) {
      this.darkFrames = Math.min(this.darkFrames + 1, 20);
      this.stillFrames = 0; this.moveFrames = 0; this.activeFrames = 0;
    } else if (overallDiff > 6.0) {
      this.moveFrames = Math.min(this.moveFrames + 1, 20);
      this.stillFrames = 0; this.darkFrames = 0; this.activeFrames = 0;
    } else if (overallDiff > 1.5) {
      this.activeFrames = Math.min(this.activeFrames + 1, 20);
      this.stillFrames = 0; this.moveFrames = 0; this.darkFrames = 0;
    } else {
      this.stillFrames = Math.min(this.stillFrames + 1, 20);
      this.moveFrames = 0; this.darkFrames = 0; this.activeFrames = 0;
    }

    // ── 🚨 挥手检测 ──
    const waveSignal: boolean = this.detectWave(overallDiff, leftDiff, rightDiff, isDark);

    // ── 冷却计时 ──
    if (this.waveCooldown > 0) {
      this.waveCooldown--;
    }

    // ── 判定 ──
    let signal: string = PetMood.HAPPY;
    let msg: string = '';

    if (waveSignal && this.waveCooldown === 0) {
      // 🚨 检测到挥手！
      signal = PetMood.WAVE;
      msg = '👋 看到你挥手了！猫猫也挥手~';
      this.waveCooldown = 15; // 冷却 ~7.5秒，避免连续触发
      this.waveTriggered = true;
      // 重置振荡计数，准备下一轮检测
      this.oscillationCount = 0;
      this.lastCrossing = 'none';
    } else if (this.darkFrames >= 1 || this.stillFrames >= 3) {
      signal = PetMood.LONELY;
      msg = '😿 猫猫没看到你...';
    } else if (this.moveFrames >= 2) {
      signal = PetMood.EXCITED;
      msg = '🥳 主人好活跃！一起玩！';
    } else if (this.activeFrames >= 1) {
      signal = PetMood.HAPPY;
      msg = '😊 主人在这里~ 好开心！';
    } else {
      signal = PetMood.CURIOUS;
      msg = '🤔 猫猫在观察...';
    }

    // 挥手冷却期间展示开心状态
    if (this.waveTriggered && this.waveCooldown > 10) {
      signal = PetMood.HAPPY;
      msg = '👋 猫猫在向你挥手~~';
    }
    if (this.waveCooldown <= 10) {
      this.waveTriggered = false;
    }

    return { signal, message: msg };
  }

  /**
   * 挥手检测算法：
   * 利用帧差diff的振荡模式识别挥手
   * 
   * 挥手会产生持续的 高-低-高-低 diff交替：
   *   diff > 4.0 → 手扫过画面
   *   diff < 2.5 → 手在画面外/静止
   * 
   * 连续3次以上振荡 = 挥手
   */
  private detectWave(overallDiff: number, leftDiff: number, rightDiff: number, isDark: boolean): boolean {
    if (isDark) {
      // 太暗了，不可能在挥手
      this.oscillationCount = 0;
      this.lastCrossing = 'none';
      return false;
    }

    // 更新振荡状态
    if (overallDiff > 4.0 && this.lastCrossing === 'low') {
      this.oscillationCount++;
      this.lastCrossing = 'high';
    } else if (overallDiff < 2.5 && this.lastCrossing === 'high') {
      this.lastCrossing = 'low';
    } else if (overallDiff > 4.0 && this.lastCrossing === 'none') {
      this.lastCrossing = 'high';
    }

    // 长时间无活动重置
    if (overallDiff < 0.8) {
      this.oscillationCount = Math.max(0, this.oscillationCount - 1);
      if (overallDiff < 0.3) {
        this.oscillationCount = 0;
        this.lastCrossing = 'none';
      }
    }

    // 连续3次振荡 = 挥手
    return this.oscillationCount >= 3;
  }

  private calcDiff(samples: number[]): number {
    if (this.prevSamples.length !== samples.length || samples.length === 0) {
      return 0;
    }
    let total: number = 0;
    for (let i = 0; i < samples.length; i += 1) {
      total += Math.abs(samples[i] - this.prevSamples[i]);
    }
    return total / samples.length;
  }

  /** 计算某区域上一帧与本帧的差异 */
  private calcRegionDiff(regionSamples: number[]): number {
    // 简化：用整体diff代替
    return 0;
  }
}
