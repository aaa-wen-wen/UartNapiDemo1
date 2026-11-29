import { camera } from '@kit.CameraKit';
import { common } from '@kit.AbilityKit';
import { image } from '@kit.ImageKit';
import { PetMood } from '../model/DetectionSignal';
import { FrameActivityAnalyzer, FrameAnalysisResult } from './FrameActivityAnalyzer';
import { faceDetectorService, FaceResult } from './FaceDetectorService';

export interface CameraDetectionResult {
  signal: string;
  message: string;
}

/**
 * 宠物互动摄像头服务
 * 采集画面 → 分析主人活动 → 通知猫咪心情变化
 */
export class CameraPreviewService {
  private cameraInput: camera.CameraInput | null = null;
  private previewOutput: camera.PreviewOutput | null = null;
  private photoOutput: camera.PhotoOutput | null = null;
  private captureSession: camera.CaptureSession | null = null;
  private detectionCallback: ((result: CameraDetectionResult) => void) | null = null;
  private frameAnalyzer: FrameActivityAnalyzer = new FrameActivityAnalyzer();
  private frameProcessing: boolean = false;
  private photoTimerId: number = -1;

  async startPreview(context: common.UIAbilityContext, surfaceId: string,
    detectionCallback?: (result: CameraDetectionResult) => void): Promise<string> {
    if (surfaceId.length === 0) {
      return 'surface not ready';
    }

    await this.stopPreview();
    this.detectionCallback = detectionCallback ?? null;
    this.frameAnalyzer.reset();
    faceDetectorService.init(); // 初始化人脸检测

    let cameraManager: camera.CameraManager;
    let cameras: camera.CameraDevice[];
    try {
      cameraManager = camera.getCameraManager(context);
      cameras = cameraManager.getSupportedCameras();
    } catch (error) {
      return 'cam mgr fail';
    }
    if (cameras.length === 0) {
      return 'no cam';
    }

    const camDevice: camera.CameraDevice = this.pickFrontCam(cameras);
    const cap: camera.CameraOutputCapability = cameraManager.getSupportedOutputCapability(camDevice);
    if (cap.previewProfiles.length === 0) {
      return 'no preview';
    }
    const profile: camera.Profile = this.pickProfile(cap.previewProfiles);

    let camInput: camera.CameraInput;
    let preOut: camera.PreviewOutput;
    try {
      camInput = cameraManager.createCameraInput(camDevice);
      preOut = cameraManager.createPreviewOutput(profile, surfaceId);
    } catch (error) {
      return 'create fail';
    }

    try {
      await camInput.open();
    } catch (error) {
      return 'open fail';
    }

    let photoOut: camera.PhotoOutput | null = null;
    try {
      const p = this.pickPhotoProfile(cap.photoProfiles);
      photoOut = cameraManager.createPhotoOutput(p);
      photoOut.on('photoAvailable', (_err, photo) => {
        if (this.frameProcessing) { return; }
        this.frameProcessing = true;
        this.analyzeFrame(photo.main, (succeeded: boolean) => {
          this.frameProcessing = false;
          try { photo.release(); } catch (_) {}
        });
      });
    } catch (error) {
      photoOut = null;
    }

    let session: camera.CaptureSession;
    try {
      session = cameraManager.createCaptureSession();
    } catch (error) {
      try { await camInput.close(); } catch (_) {}
      return 'session fail';
    }

    try {
      session.beginConfig();
      session.addInput(camInput);
      session.addOutput(preOut);
      if (photoOut !== null) {
        session.addOutput(photoOut);
      }
      await session.commitConfig();
      await session.start();
    } catch (error) {
      try { await camInput.close(); } catch (_) {}
      return 'start fail';
    }

    if (photoOut !== null) {
      this.startSampling(photoOut);
    }

    this.cameraInput = camInput;
    this.previewOutput = preOut;
    this.photoOutput = photoOut;
    this.captureSession = session;

    return `Camera preview started ${profile.size.width}x${profile.size.height}`;
  }

  async stopPreview(): Promise<void> {
    this.stopSampling();
    faceDetectorService.release(); // 释放人脸检测器
    if (this.photoOutput !== null) {
      try { this.photoOutput.off('photoAvailable'); } catch (_) {}
      try { await this.photoOutput.release(); } catch (_) {}
      this.photoOutput = null;
    }
    if (this.captureSession !== null) {
      try { await this.captureSession.stop(); } catch (_) {}
      try { await this.captureSession.release(); } catch (_) {}
      this.captureSession = null;
    }
    if (this.previewOutput !== null) {
      try { await this.previewOutput.release(); } catch (_) {}
      this.previewOutput = null;
    }
    if (this.cameraInput !== null) {
      try { await this.cameraInput.close(); } catch (_) {}
      this.cameraInput = null;
    }
    this.detectionCallback = null;
    this.frameAnalyzer.reset();
  }

  private startSampling(po: camera.PhotoOutput): void {
    this.stopSampling();
    this.photoTimerId = setInterval(() => {
      if (this.frameProcessing) { return; }
      po.capture();
    }, 500);
  }

  private stopSampling(): void {
    if (this.photoTimerId >= 0) {
      clearInterval(this.photoTimerId);
      this.photoTimerId = -1;
    }
  }

  private analyzeFrame(img: image.Image, onDone: (succeeded: boolean) => void): void {
    this.doAnalyze(img, onDone);
  }

  private async doAnalyze(img: image.Image, onDone: (succeeded: boolean) => void): Promise<void> {
    try {
      const comp: image.Component = await img.getComponent(image.ComponentType.YUV_Y);
      const result = this.frameAnalyzer.analyzeLuma(
        comp.byteBuffer, comp.rowStride, img.size.width, img.size.height);
      // YUV路径不支持人脸检测，用运动检测结果
      this.reportWithFaceCheck(result, null);
      onDone(true);
      return;
    } catch (error) {
      try {
        const jpegComp: image.Component = await img.getComponent(image.ComponentType.JPEG);
        const src: image.ImageSource = image.createImageSource(jpegComp.byteBuffer);
        const decodeOpts: image.DecodingOptions = {
          desiredPixelFormat: image.PixelMapFormat.RGBA_8888,
          desiredSize: { width: 160, height: 120 }
        };
        const pix: image.PixelMap = await src.createPixelMap(decodeOpts);
        src.release();

        // 人脸检测
        const faceResult = await faceDetectorService.detect(pix);

        const w: number = 160;
        const h: number = 120;
        const bufSize: number = w * h;
        const rgbaBuf: ArrayBuffer = new ArrayBuffer(bufSize * 4);
        await pix.readPixelsToBuffer(rgbaBuf);
        const grayBuf: ArrayBuffer = new ArrayBuffer(bufSize);
        const grayView: Uint8Array = new Uint8Array(grayBuf);
        const srcPixels: Uint8Array = new Uint8Array(rgbaBuf);
        for (let i: number = 0; i < bufSize; i += 1) {
          grayView[i] = srcPixels[i * 4];
        }
        pix.release();
        const result = this.frameAnalyzer.analyzeLuma(grayBuf, w, w, h);
        // 用人脸检测修正结果
        this.reportWithFaceCheck(result, faceResult);
        onDone(true);
        return;
      } catch (inner) {
        // 降级：不依赖人脸检测
        const fallback = this.frameAnalyzer.analyzeLuma(new ArrayBuffer(0), 160, 160, 120);
        this.reportWithFaceCheck(fallback, null);
        onDone(false);
        return;
      }
    }
  }

  /** 结合运动检测和人脸检测，给出最终结果 */
  private reportWithFaceCheck(motionResult: FrameAnalysisResult, faceResult: FaceResult | null): void {
    // 人脸检测可用时，用它来判断有人/没人
    if (faceResult && faceResult.faceCount >= 0) {
      // WAVE 检测优先级最高（挥手不受人脸影响）
      if (motionResult.signal === PetMood.WAVE) {
        this.report(PetMood.WAVE, motionResult.message);
        return;
      }
      if (faceResult.hasFace) {
        // 有人脸 + 有运动 = 兴奋
        if (motionResult.signal === PetMood.EXCITED || motionResult.signal === PetMood.WAVE) {
          this.report(PetMood.EXCITED, '🥳 主人和猫猫在玩耍！');
        } else {
          this.report(PetMood.HAPPY, '😊 猫猫看到主人啦~');
        }
      } else {
        this.report(PetMood.LONELY, '🥺 猫猫没看到主人...');
      }
      return;
    }
    // 人脸检测不可用，用原来的运动检测结果
    this.report(motionResult.signal, motionResult.message);
  }

  private report(signal: string, msg: string): void {
    if (this.detectionCallback !== null) {
      this.detectionCallback({ signal, message: msg });
    }
  }

  private pickFrontCam(cams: camera.CameraDevice[]): camera.CameraDevice {
    for (let i = 0; i < cams.length; i += 1) {
      if (cams[i].cameraPosition === camera.CameraPosition.CAMERA_POSITION_FRONT) {
        return cams[i];
      }
    }
    return cams[0];
  }

  private pickProfile(list: camera.Profile[]): camera.Profile {
    let best = list[0];
    let bestScore = 9999;
    for (let i = 1; i < list.length; i += 1) {
      const w = list[i].size.width;
      const h = list[i].size.height;
      if (w <= 0) { continue; }
      const s = Math.abs(w / h - 4 / 3) + Math.abs(w - 640) / 10000;
      if (s < bestScore) { bestScore = s; best = list[i]; }
    }
    return best;
  }

  private pickPhotoProfile(list: camera.Profile[]): camera.Profile {
    if (list.length === 0) { throw new Error('no photo'); }
    let best = list[0];
    let bestScore = 99999;
    for (let i = 0; i < list.length; i += 1) {
      const w = list[i].size.width;
      const h = list[i].size.height;
      if (w <= 0) { continue; }
      const fs: number = list[i].format === camera.CameraFormat.CAMERA_FORMAT_YUV_420_SP ? 0 : 10;
      const ps: number = Math.abs(w * h - 640 * 480) / 100000;
      const s = fs + ps;
      if (s < bestScore) { bestScore = s; best = list[i]; }
    }
    return best;
  }
}
