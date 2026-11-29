/**
 * 猫猫摄像头 - 宠物互动摄像头组件
 *
 * 让赛博猫咪通过镜头感知主人：
 *   - 看到主人 → 😊 开心
 *   - 主人在玩耍 → 🥳 兴奋
 *   - 看不到人 → 🥺 孤单
 *   - 👋 主人挥手 → 猫猫挥手回应！
 *
 * 注意：abilityContext 通过全局 AbilityContextHolder 获取，
 *       因为非 @Entry 组件中 getContext(this) 返回的不是 UIAbilityContext，
 *       且 @Prop 传递系统原生对象会导致原生句柄丢失，
 *       引发 "Parameter Error: The type of 'context'" 错误。
 */
import { abilityAccessCtrl, PermissionRequestResult } from '@kit.AbilityKit';
import { CameraPreviewService, CameraDetectionResult } from '../services/CameraPreviewService';
import { PetMood } from '../model/DetectionSignal';
import { getGlobalAbilityContext } from '../utils/AbilityContextHolder';
import { cameraAiService, CameraAiCallback } from '../services/CameraAiService';

class CamAiCb implements CameraAiCallback {
  private owner: CameraPreview;
  constructor(o: CameraPreview) { this.owner = o; }
  onCatSay(msg: string, _action: string): void { this.owner.onAiMessage(msg); }
}

@Component
export struct CameraPreview {
  @Link showCamera: boolean;
  @Link catMood: string;
  onAiMsg?: (msg: string) => void; // 可选回调，AI消息传给父页面

  @State cameraPermissionReady: boolean = false;
  @State previewReady: boolean = false;
  @State isStarting: boolean = false;
  @State statusText: string = '📷 摄像头待机';
  @State moodText: string = '🐱 猫猫在等你...';
  @State currentSignal: string = PetMood.CURIOUS;

  // ── 挥手动画状态 ──
  @State waveActive: boolean = false;
  @State showWaveHand: boolean = false;
  @State catWaveAnim: boolean = false;
  @State waveMessage: string = '';
  private waveTimerId: number = -1;
  private messageTimerId: number = -1;

  // ── XComponent 表面就绪标志 ──
  private surfaceLoaded: boolean = false;

  private cameraService: CameraPreviewService = new CameraPreviewService();
  private xComponentController: XComponentController = new XComponentController();
  private surfaceId: string = '';
  private isRequestingPermission: boolean = false;

  private aiCb: CamAiCb = new CamAiCb(this);

  aboutToAppear(): void {
    cameraAiService.setCallback(this.aiCb);
    if (this.showCamera) {
      this.autoStartCamera();
    }
  }

  aboutToDisappear(): void {
    this.clearTimers();
    this.stopCamera();
    cameraAiService.reset();
  }

  onAiMessage(msg: string): void {
    if (this.onAiMsg) this.onAiMsg(msg);
  }

  /** 自动启动摄像头（处理 surface 和权限的依赖链） */
  private autoStartCamera(): void {
    if (this.isStarting || this.previewReady || this.isRequestingPermission) {
      return;
    }
    if (this.cameraPermissionReady && this.surfaceLoaded && this.surfaceId.length > 0) {
      // 权限和 surface 都就绪了，直接启动
      this.startCamera();
    } else if (this.cameraPermissionReady && !this.surfaceLoaded) {
      // 权限已有，等 surface 就绪（onLoad 中会触发 startCamera）
      this.statusText = '🐱 等镜头加载...';
    } else {
      // 还没有权限，发起权限请求
      this.requestAndStartCamera();
    }
  }

  clearTimers(): void {
    if (this.waveTimerId >= 0) {
      clearTimeout(this.waveTimerId);
      this.waveTimerId = -1;
    }
    if (this.messageTimerId >= 0) {
      clearTimeout(this.messageTimerId);
      this.messageTimerId = -1;
    }
  }

  build() {
    Stack() {
      if (this.showCamera) {
        // ===== 摄像头预览区域 =====
        Stack() {
          XComponent({
            id: 'cameraPreview',
            type: XComponentType.SURFACE,
            controller: this.xComponentController
          })
            .width('100%')
            .height('100%')
            .onLoad(() => {
              this.surfaceLoaded = true;
              this.surfaceId = this.xComponentController.getXComponentSurfaceId();
              // 表面一旦就绪，尝试自动启动
              if (this.showCamera && !this.previewReady) {
                this.autoStartCamera();
              }
            })

          // 未就绪时在底部显示提示
          if (!this.previewReady) {
            Column({ space: 6 }) {
              Text(this.statusText)
                .fontSize(16)
                .fontColor('#D1D5DB')

              Text(this.moodText)
                .fontSize(11)
                .fontColor('#9CA3AF')
            }
            .width('100%')
            .padding({ top: 12, bottom: 14, left: 12, right: 12 })
            .backgroundColor('rgba(26, 26, 46, 0.92)')
            .borderRadius({ bottomLeft: 12, bottomRight: 12 })
            .position({ x: 0, y: '100%' })
            .translate({ y: '-100%' })
          }

          // ── 🚨 挥手检测叠加层 ──
          if (this.showWaveHand) {
            Stack() {
              Row().width('100%').height('100%')
                .backgroundColor('rgba(255,200,50,0.15)')
            }
            .width('100%')
            .height('100%')

            Text('👋')
              .fontSize(64)
              .position({ x: this.waveActive ? 20 : 280, y: 40 })
              .rotate({ angle: this.waveActive ? -20 : 20 })
              .animation({
                duration: 600,
                curve: Curve.EaseInOut,
                iterations: 3,
                tempo: 1.2
              })

            Text('🐱')
              .fontSize(56)
              .position({ x: 20, y: this.catWaveAnim ? 60 : 50 })
              .rotate({ angle: this.catWaveAnim ? -15 : 15 })
              .animation({
                duration: 500,
                curve: Curve.EaseInOut,
                iterations: 4,
                tempo: 1.0
              })

            Text(this.waveMessage)
              .fontSize(16)
              .fontColor('#FFD700')
              .fontWeight(FontWeight.Bold)
              .textAlign(TextAlign.Center)
              .backgroundColor('rgba(0,0,0,0.5)')
              .padding({ left: 16, right: 16, top: 8, bottom: 8 })
              .borderRadius(20)
              .position({ x: 50, y: 130 })
          }

          // 画面运行时显示猫咪心情浮层
          if (this.previewReady) {
            Row({ space: 6 }) {
              Text(this.getMoodEmoji())
                .fontSize(18)

              Text(this.getMoodLabel())
                .fontSize(12)
                .fontColor('#FFFFFF')
                .fontWeight(FontWeight.Medium)
            }
            .padding({ left: 10, right: 12, top: 4, bottom: 4 })
            .backgroundColor(this.getMoodBgColor())
            .borderRadius(14)
            .position({ x: 8, y: 8 })

            // 底部心情解说
            Row() {
              Text(this.moodText)
                .fontSize(10)
                .fontColor('#FFFFFF')
                .textAlign(TextAlign.Center)
                .width('100%')
            }
            .padding({ left: 8, right: 8, top: 4, bottom: 4 })
            .backgroundColor('rgba(0,0,0,0.4)')
            .width('100%')
            .position({ y: '100%' })
            .translate({ y: -28 })
          }
        }
        .width('100%')
        .aspectRatio(4 / 3)
        .borderRadius(12)
        .backgroundColor('#1a1a2e')
        .clip(true)

        // ===== 控制按钮 =====
        Row({ space: 8 }) {
          Button() {
            Row({ space: 4 }) {
              Text(this.previewReady ? '🔴' : '📷')
                .fontSize(14)
              Text(this.previewReady ? '关闭猫猫摄像头' : '打开猫猫摄像头')
                .fontSize(12)
            }
          }
          .height(34)
          .layoutWeight(1)
          .backgroundColor(this.previewReady ? '#DC2626' : '#9C27B0')
          .borderRadius(8)
          .onClick(() => {
            if (this.previewReady) {
              this.stopCamera();
            } else {
              this.autoStartCamera();
            }
          })
        }
        .width('100%')
        .padding({ top: 24 })
      }
    }
    .width('100%')
  }

  /** 根据检测信号返回猫咪心情 emoji */
  private getMoodEmoji(): string {
    switch (this.currentSignal) {
      case PetMood.HAPPY:
        return '😊';
      case PetMood.EXCITED:
        return '🥳';
      case PetMood.LONELY:
        return '🥺';
      case PetMood.WAVE:
        return '👋';
      case PetMood.CURIOUS:
      default:
        return '🤔';
    }
  }

  /** 根据检测信号返回心情标签 */
  private getMoodLabel(): string {
    switch (this.currentSignal) {
      case PetMood.HAPPY:
        return '猫猫开心';
      case PetMood.EXCITED:
        return '猫猫兴奋';
      case PetMood.LONELY:
        return '猫猫孤单';
      case PetMood.WAVE:
        return '👋 猫猫也在挥手！';
      case PetMood.CURIOUS:
      default:
        return '猫猫好奇';
    }
  }

  /** 心情对应的背景色 */
  private getMoodBgColor(): string {
    switch (this.currentSignal) {
      case PetMood.HAPPY:
        return 'rgba(34,197,94,0.7)';
      case PetMood.EXCITED:
        return 'rgba(249,115,22,0.7)';
      case PetMood.LONELY:
        return 'rgba(99,102,241,0.7)';
      case PetMood.WAVE:
        return 'rgba(255,200,50,0.8)';
      case PetMood.CURIOUS:
      default:
        return 'rgba(168,85,247,0.7)';
    }
  }

  /** 触发挥手动画 */
  private triggerWaveAnimation(): void {
    this.clearTimers();
    this.showWaveHand = true;
    this.waveActive = true;
    this.catWaveAnim = true;
    this.waveMessage = '👋 你好呀~ 猫猫看到你啦！';

    this.waveTimerId = setTimeout(() => {
      this.showWaveHand = false;
      this.waveActive = false;
      this.catWaveAnim = false;
      this.waveMessage = '';
      this.waveTimerId = -1;
    }, 2500);
  }

  /** 请求摄像头权限并启动 */
  private async requestAndStartCamera(): Promise<void> {
    if (this.isRequestingPermission) { return; }
    this.isRequestingPermission = true;
    try {
      const ctx = getGlobalAbilityContext();
      if (!ctx) {
        this.statusText = '😿 能力上下文无效';
        return;
      }

      const manager = abilityAccessCtrl.createAtManager();
      const result: PermissionRequestResult = await manager.requestPermissionsFromUser(
        ctx,
        ['ohos.permission.CAMERA']
      );
      this.cameraPermissionReady = result.authResults.length > 0 && result.authResults[0] === 0;
      if (this.cameraPermissionReady) {
        this.statusText = '📷 权限已就绪~';
        this.startCamera();
      } else {
        this.statusText = '😿 猫猫需要相机权限';
      }
    } catch (error) {
      this.cameraPermissionReady = false;
      const errorMsg = error instanceof Error ? error.message : JSON.stringify(error);
      this.statusText = `😿 权限请求失败: ${errorMsg}`;
    } finally {
      this.isRequestingPermission = false;
    }
  }

  /** 启动摄像头 */
  private async startCamera(): Promise<void> {
    if (!this.cameraPermissionReady || this.isStarting || this.previewReady) {
      return;
    }

    try {
      this.isStarting = true;
      this.statusText = '🐱 猫猫正在看...';

      // 如果 XComponent 表面还没加载好，等待 onLoad 回调再试
      if (!this.surfaceLoaded || this.surfaceId.length === 0) {
        this.surfaceId = this.xComponentController.getXComponentSurfaceId();
      }

      if (this.surfaceId.length === 0) {
        this.statusText = '😿 猫猫还在准备镜头...';
        this.isStarting = false;
        return;
      }

      const result: string = await this.cameraService.startPreview(
        getGlobalAbilityContext()!,
        this.surfaceId,
        (detectionResult: CameraDetectionResult) => {
          this.currentSignal = detectionResult.signal;
          this.moodText = detectionResult.message;
          this.catMood = this.getMoodLabel();
          cameraAiService.onDetection(detectionResult.signal);

          if (detectionResult.signal === PetMood.WAVE) {
            this.triggerWaveAnimation();
          }
        }
      );

      this.previewReady = result.startsWith('Camera preview started');
      this.isStarting = false;

      if (this.previewReady) {
        this.statusText = '🐱 猫猫在看着你哦~';
        this.moodText = '🤔 猫猫在观察...';
      } else {
        this.statusText = '😿 摄像头启动不太对';
        this.moodText = result;
      }
    } catch (error) {
      this.previewReady = false;
      this.isStarting = false;
      this.statusText = '😿 摄像头罢工了...';
    }
  }

  /** 关闭摄像头 */
  private stopCamera(): void {
    this.cameraService.stopPreview();
    this.clearTimers();
    this.previewReady = false;
    this.isStarting = false;
    this.showWaveHand = false;
    this.waveActive = false;
    this.catWaveAnim = false;
    this.waveMessage = '';
    this.statusText = '📷 摄像头已关闭';
    this.moodText = '🐱 猫猫在等你下次打开~';
    this.catMood = '猫猫在休息';
  }
}
