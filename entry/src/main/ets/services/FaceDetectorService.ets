/**
 * 人脸检测服务
 * 有人脸 → 😊 没人脸 → 🥺
 * 设备不支持时自动降级为运动检测
 */

import { image } from '@kit.ImageKit';

export interface FaceResult { hasFace: boolean; faceCount: number; }

export class FaceDetectorService {
  private static instance: FaceDetectorService;
  private available: boolean = false;
  private initDone: boolean = false;

  static getInstance(): FaceDetectorService {
    if (!FaceDetectorService.instance) FaceDetectorService.instance = new FaceDetectorService();
    return FaceDetectorService.instance;
  }

  get isAvailable(): boolean { return this.available; }

  async init(): Promise<void> {
    if (this.initDone) return;
    this.initDone = true;
    this.available = false; // 当前开发板暂不支持VisionKit，使用运动检测
    console.info('[FaceDetector] 使用运动检测模式（人脸检测暂不可用）');
  }

  async detect(_pixelMap: image.PixelMap): Promise<FaceResult> {
    return { hasFace: false, faceCount: -1 }; // -1 = 检测器不可用
  }

  release(): void {
    this.available = false;
    this.initDone = false;
  }
}

export const faceDetectorService = FaceDetectorService.getInstance();
