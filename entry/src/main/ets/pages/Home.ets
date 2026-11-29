import router from '@ohos.router';
import { CatAnimation, CatState } from '../components/CatAnimation';
import { AIChatDialog } from '../components/AIChatDialog';
import { VoiceInteraction } from '../components/VoiceInteraction';
import { CameraIcon } from '../components/CameraIcon';
import { PhoneIcon } from '../components/PhoneIcon';
import { CameraPreview } from '../components/CameraPreview';
import { common } from "@kit.AbilityKit";
import { setGlobalAbilityContext } from '../utils/AbilityContextHolder';
import { networkService, NetworkState } from '../services/NetworkService';
import { MqttService, SensorData, DataListener } from '../services/MqttService';

class HomeTempListener implements DataListener {
  private owner: HomePage;
  constructor(o: HomePage) { this.owner = o; }
  private prevMode: string = 'normal';
  onSensorData(d: SensorData): void {
    if (d.temp === 0 && d.humi === 0 && d.light === 0) return;
    if (this.owner.isMoving || this.owner.isOnSofa || this.owner.showAIChat) return;

    let mode = 'normal';
    if (d.temp > 30) { this.owner.catState = CatState.HOT; mode = 'hot'; }
    else if (d.temp < 15) { this.owner.catState = CatState.COLD; mode = 'cold'; }
    else { this.owner.catState = CatState.NORMAL; }

    if (mode !== this.prevMode) {
      if (mode === 'hot') this.owner.interactionMessage = '好热啊喵！*吐舌头散热*';
      else if (mode === 'cold') this.owner.interactionMessage = '冷死喵了！*瑟瑟发抖*';
      else if (this.prevMode === 'hot') this.owner.interactionMessage = '终于凉快了~ *舒服地伸懒腰*';
      else if (this.prevMode === 'cold') this.owner.interactionMessage = '暖和起来了喵~';
      setTimeout(() => { this.owner.interactionMessage = ''; }, 4000);
      this.prevMode = mode;
    }
  }
  onConnectionStateChange(): void {}
}

interface Footprint {
  id: number;
  x: number;
  y: number;
  opacity: number;
}

@Entry
@Component
struct HomePage {
  @State catState: CatState = CatState.NORMAL;
  @State catX: number = 200;
  @State catY: number = 470;
  @State interactionMessage: string = '';
  @State isMoving: boolean = false;
  @State isDragging: boolean = false;
  @State startTouchX: number = 0;
  @State startTouchY: number = 0;
  @State footprints: Footprint[] = [];
  @State footprintId: number = 0;
  @State isOnSofa: boolean = false;
  // AI对话相关状态
  @State showAIChat: boolean = false;
  @State showCamera: boolean = false;
  @State catMood: string = '猫猫在休息';
  @State voiceBubbleText: string = '';
  @State catActionText: string = '';
  @State lastCatTap: number = 0;
  // TCP消息气泡
  @State tcpMessageText: string = '';
  @State tcpConnected: boolean = false;
  @State showTcpSend: boolean = false;
  @State tcpSendText: string = '';
  private mqtt: MqttService = MqttService.getInstance();
  private tempListener: HomeTempListener = new HomeTempListener(this);
  private tcpBubbleTimer: number = -1;
  private tcpDataHandler: (data: string) => void = (data: string) => {
    this.showTcpBubble(data);
  };
  private tcpStateHandler: (state: NetworkState, message: string) => void = (state, message) => {
    this.tcpConnected = (state === NetworkState.CONNECTED);
  };
  private abilityContext: common.UIAbilityContext = getContext(this) as common.UIAbilityContext;

  aboutToAppear(): void {
    setGlobalAbilityContext(this.abilityContext);
    networkService.onDataReceived(this.tcpDataHandler);
    networkService.onStateChange(this.tcpStateHandler);
    this.tcpConnected = networkService.getState() === NetworkState.CONNECTED;
    this.mqtt.addListener(this.tempListener);
  }

  aboutToDisappear(): void {
    networkService.offDataReceived(this.tcpDataHandler);
    networkService.offStateChange(this.tcpStateHandler);
    this.mqtt.removeListener(this.tempListener);
    if (this.tcpBubbleTimer !== -1) {
      clearTimeout(this.tcpBubbleTimer);
      this.tcpBubbleTimer = -1;
    }
  }

  /**
   * 显示TCP收到的消息气泡在猫猫头上
   */
  showTcpBubble(data: string): void {
    if (this.tcpBubbleTimer !== -1) {
      clearTimeout(this.tcpBubbleTimer);
    }
    const cleaned = data.replace(/[\r\n]+/g, ' ').trim();
    const displayText = cleaned.length > 60 ? cleaned.substring(0, 60) + '...' : cleaned;
    this.tcpMessageText = displayText;
    // 根据消息长度自动消失（每字80ms，最少3秒，最多10秒）
    const duration = Math.max(3000, Math.min(10000, displayText.length * 80));
    this.tcpBubbleTimer = setTimeout(() => {
      this.tcpMessageText = '';
      this.tcpBubbleTimer = -1;
    }, duration);
  }

  /**
   * 发送TCP消息到对端板子，同时在自己的猫猫上也显示气泡
   */
  sendTcpMessage(): void {
    const text = this.tcpSendText.trim();
    if (text.length === 0) return;
    if (!this.tcpConnected) {
      this.showTcpBubble('⚠️ 未连接，无法发送');
      this.tcpSendText = '';
      this.showTcpSend = false;
      return;
    }
    const success = networkService.sendData(text);
    if (success) {
      // 自己发送的消息也显示为气泡（绿色表示已发送）
      this.showTcpBubble('📤 ' + text);
    } else {
      this.showTcpBubble('⚠️ 发送失败');
    }
    this.tcpSendText = '';
    this.showTcpSend = false;
  }

  addFootprint(x: number, y: number): void {
    const newFootprint: Footprint = {
      id: this.footprintId++,
      x: x + (Math.random() * 15 - 7),
      y: y + 22,
      opacity: 0.5
    };
    this.footprints.push(newFootprint);
    
    setTimeout(() => {
      const index: number = this.footprints.findIndex((f: Footprint) => f.id === newFootprint.id);
      if (index !== -1) {
        this.footprints.splice(index, 1);
      }
    }, 1200);
  }

  moveCat(targetX: number, targetY: number, isJump: boolean = false): void {
    // AI对话框打开时猫不乱动
    if (this.showAIChat) return;
    if (this.isMoving && !this.isDragging) return;
    
    if (!this.isDragging) {
      this.isMoving = true;
      this.catState = CatState.HAPPY;
    }
    
    const endX: number = Math.max(30, Math.min(targetX - 35, 340));
    const endY: number = Math.max(250, Math.min(targetY - 40, 700));
    
    if (this.isDragging) {
      // 拖动模式：直接跟随手指移动
      this.catX = endX;
      this.catY = endY;
      this.addFootprint(this.catX, this.catY);
    } else {
      const startX: number = this.catX;
      const startY: number = this.catY;
      
      const duration: number = isJump ? 250 : 400;
      const steps: number = isJump ? 8 : 15;
      const stepDuration: number = duration / steps;
      let currentStep: number = 0;
      
      const animateStep = (): void => {
        currentStep++;
        const progress: number = currentStep / steps;
        
        if (isJump && currentStep <= steps / 2) {
          const jumpProgress: number = currentStep / (steps / 2);
          const jumpHeight: number = -40 * Math.sin(jumpProgress * Math.PI);
          this.catX = startX + (endX - startX) * jumpProgress;
          this.catY = startY + (endY - startY) * jumpProgress * 0.5 + jumpHeight;
        } else {
          this.catX = startX + (endX - startX) * progress;
          this.catY = startY + (endY - startY) * progress;
        }
        
        if (currentStep % 2 === 0 && currentStep < steps) {
          this.addFootprint(this.catX, this.catY);
        }
        
        if (currentStep < steps) {
          setTimeout(animateStep, stepDuration);
        } else {
          this.isMoving = false;
          this.isOnSofa = false;
        }
      };
      
      setTimeout(animateStep, stepDuration);
    }
  }

  goToRoom(roomUrl: string, message: string, targetX: number, targetY: number) {
    if (this.showAIChat) return;
    if (this.isMoving) return;
    this.interactionMessage = message;
    this.moveCat(targetX, targetY);
    setTimeout(() => {
      router.pushUrl({ url: roomUrl });
    }, 500);
  }

  goToSecondFloor() {
    if (this.showAIChat) return;
    if (this.isMoving) return;
    this.interactionMessage = '🐱 喵~ 爬楼梯上二楼！🏠';
    setTimeout(() => {
      router.pushUrl({ url: 'pages/SecondFloor' });
    }, 200);
  }

  jumpDownFromSofa(targetX: number, targetY: number) {
    if (this.isMoving || !this.isOnSofa) return;
    this.interactionMessage = '喵~ 跳下来啦！🐾';
    this.moveCat(targetX, targetY, true);
  }

  build() {
    Stack({ alignContent: Alignment.TopStart }) {
      // ===== 空气通透雾效层（轻微空气通透感）=====
      Column() {
        // 底部渐变雾气
        Row().width('100%').height('100%').backgroundColor('#F5EDE6').opacity(0.08)
      }
      .width('100%')
      .height('100%')

      // ===== 环境光晕层（顶灯微弱光晕）=====
      Stack() {
        // 窗户处光线投射
        Column() {
          Row().width('100%').height('100%').backgroundColor('#FFF8E1').opacity(0.1)
        }
        .width('40%')
        .height('30%')
        .position({ x: '30%', y: '0%' })
        // 整体柔和光晕
        Column() {
          Row().width('100%').height('100%').backgroundColor('#FFF8E7').opacity(0.06)
        }
        .width('100%')
        .height('60%')
        .position({ x: '0%', y: '0%' })
      }
      .width('100%')
      .height('100%')

      // ===== 全屋柔和自然光底层（软3D黏土卡通风 + 水彩柔光）=====
      Column() {
        // 墙壁层 - 浅米色哑光乳胶漆（多层渐变）
        Row().width('100%').height('42%').backgroundColor('#FBF7F4')
        // 墙面暖色层
        Row().width('100%').height('42%').backgroundColor('#F5EDE6').opacity(0.6)
      }
      .width('100%')
      .height('100%')

      // 墙壁光影层（窗户透进的柔和正午自然光）
      Stack() {
        Row().width('100%').height('42%').backgroundColor('#FFF8E7').opacity(0.3)
        // 光影渐变
        Row().width('100%').height('42%').linearGradient({
          angle: 45,
          colors: [['#FFF8E1', 0], ['#FFECB3', 0.3], ['#FFE0B2', 0.7], ['#FFF8F0', 1]]
        })
      }
      .width('100%')
      .height('42%')

      // 地板层 - 浅木色地板（多层渐变）
      Stack() {
        Row().width('100%').height('58%').backgroundColor('#E8DCC8')
        // 地板暖色层
        Row().width('100%').height('58%').backgroundColor('#DEC9A8').opacity(0.4)
        // 地板水彩柔光层
        Row().width('100%').height('58%').backgroundColor('#F5EDE6').opacity(0.2)
      }
      .width('100%')
      .height('58%')
      .position({ x: 0, y: '42%' })

      // 地板木纹纹理（精细木板纹 + 细微木纹）
      ForEach([0, 1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11, 12, 13, 14, 15, 16, 17, 18, 19], (i: number) => {
        Stack() {
          // 木纹底层
          Row().width('100%').height(1).backgroundColor('#D4C4A8').opacity(0.4)
          // 木纹高光
          Row().width('100%').height(1).backgroundColor('#F5EDE0').opacity(0.25)
        }
        .width('100%')
        .height('58%')
        .position({ x: 0, y: `${42 + i * 2.9}%` })
      })
      
      // 木地板高光线条（模拟光照反射）
      ForEach([0, 1, 2, 3, 4, 5, 6, 7, 8, 9], (i: number) => {
        Stack() {
          Row().width('100%').height(2).backgroundColor('#FFF8E7').opacity(0.2)
        }
        .width('100%')
        .height('58%')
        .position({ x: 0, y: `${43 + i * 5.8}%` })
      })

      // 墙角踢脚线阴影
      Stack() {
        Row().width('100%').height('42%').backgroundColor('#E8DCC8').opacity(0.3)
      }
      .width('100%')
      .height('42%')
      .position({ x: 0, y: '41%' })

      // ===== 墙壁装饰 =====
      Stack({ alignContent: Alignment.TopStart }) {
        // 大窗户（精细木框 + 通透玻璃反光 + 自然光影效果）
        Stack() {
          // 窗户阴影（渐变软阴影）
          Row().width(205).height(135).backgroundColor('#4A3728').borderRadius(14).opacity(0.2)
            .position({ x: 4, y: 4 })
          Row().width(205).height(135).backgroundColor('#5D4037').borderRadius(14).opacity(0.15)
            .position({ x: 2, y: 2 })
          // 窗框主体（浅木色）
          Row().width(200).height(130).backgroundColor('#8D7B6E').borderRadius(12)
          // 窗框木纹层
          ForEach([0, 1, 2], (i: number) => {
            Row().width(2).height(130).backgroundColor('#7D6B5E').opacity(0.4).position({ x: 50 + i * 50, y: 0 })
          })
          ForEach([0, 1, 2], (i: number) => {
            Row().width(200).height(2).backgroundColor('#7D6B5E').opacity(0.3).position({ x: 0, y: 42 + i * 34 })
          })
          // 窗框高光
          Row().width(200).height(2).backgroundColor('#A99B8E').opacity(0.3).position({ x: 0, y: 0 })
          Row().width(2).height(130).backgroundColor('#A99B8E').opacity(0.25).position({ x: 0, y: 0 })
          // 窗外天光（澄澈渐变蓝天）
          Row().width(92).height(110).backgroundColor('#C9E4F7').borderRadius(5).position({ x: 5, y: 10 })
          Row().width(92).height(110).backgroundColor('#A8D8F0').borderRadius(5).position({ x: 103, y: 10 })
          // 阳光透射效果（柔和正午光）
          Row().width(92).height(110).backgroundColor('#FFF8E1').opacity(0.2).borderRadius(5).position({ x: 5, y: 10 })
          Row().width(92).height(110).backgroundColor('#FFECB3').opacity(0.15).borderRadius(5).position({ x: 103, y: 10 })
          // 玻璃反光层（通透光泽）
          Row().width(85).height(50).backgroundColor('#FFFFFF').opacity(0.15).borderRadius(3).position({ x: 8, y: 15 })
          Row().width(85).height(50).backgroundColor('#FFFFFF').opacity(0.1).borderRadius(3).position({ x: 106, y: 15 })
          // 阳光光斑（光影效果）
          Circle().width(30).height(30).fill('#FFF8E1').opacity(0.5).position({ x: 172, y: 42 })
          Circle().width(18).height(18).fill('#FFFFFF').opacity(0.7).position({ x: 178, y: 48 })
          // 窗台（浅木色）
          Row().width(215).height(16).backgroundColor('#A99B8E').borderRadius({ bottomLeft: 5, bottomRight: 5 }).position({ x: -7, y: 120 })
          // 窗台高光
          Row().width(215).height(3).backgroundColor('#C4B5A4').opacity(0.5).position({ x: -7, y: 120 })
          // 窗台上的小盆栽阴影
          Ellipse().width(32).height(12).fill('#4A3728').opacity(0.12).position({ x: 167, y: 117 })
        }
        .position({ x: 155, y: 8 })

        // 左侧窗帘（马卡龙粉 + 布艺质感）
        Stack() {
          // 窗帘阴影
          Row().width(36).height(150).backgroundColor('#D4A5C9').opacity(0.3).borderRadius({ bottomLeft: 12 }).position({ x: 2, y: 2 })
          // 窗帘主体
          Row().width(34).height(148).backgroundColor('#FADADD').opacity(0.9).borderRadius({ bottomLeft: 10 })
          // 窗帘褶皱纹理
          ForEach([0, 1, 2, 3, 4, 5], (i: number) => {
            Row().width(30).height(1).backgroundColor('#E8C5C8').opacity(0.6).position({ x: 2, y: 8 + i * 24 })
          })
          // 窗帘顶部装饰
          Row().width(38).height(8).backgroundColor('#D4A5C9').borderRadius({ topLeft: 4, topRight: 4 }).position({ x: -2, y: -2 })
        }
        .position({ x: 118, y: 3 })

        // 右侧窗帘
        Stack() {
          // 窗帘阴影
          Row().width(36).height(150).backgroundColor('#D4A5C9').opacity(0.3).borderRadius({ bottomRight: 12 }).position({ x: -2, y: 2 })
          // 窗帘主体
          Row().width(34).height(148).backgroundColor('#FADADD').opacity(0.9).borderRadius({ bottomRight: 10 })
          // 窗帘褶皱纹理
          ForEach([0, 1, 2, 3, 4, 5], (i: number) => {
            Row().width(30).height(1).backgroundColor('#E8C5C8').opacity(0.6).position({ x: 2, y: 8 + i * 24 })
          })
          // 窗帘顶部装饰
          Row().width(38).height(8).backgroundColor('#D4A5C9').borderRadius({ topLeft: 4, topRight: 4 }).position({ x: -2, y: -2 })
        }
        .position({ x: 354, y: 3 })

        // 挂画（左侧 - 木框装饰画）
        Stack() {
          // 画框阴影
          Row().width(58).height(52).backgroundColor('#5D4037').opacity(0.3).borderRadius(8).position({ x: 2, y: 2 })
          // 画框
          Row().width(55).height(48).backgroundColor('#8D6E63').borderRadius(6)
          // 画框木纹
          Row().width(4).height(48).backgroundColor('#7D5E53').opacity(0.5).position({ x: 0, y: 0 })
          Row().width(4).height(48).backgroundColor('#9D7E73').opacity(0.4).position({ x: 51, y: 0 })
          // 画布
          Row().width(46).height(38).backgroundColor('#FFF8E1').position({ x: 4, y: 5 })
          // 画框高光
          Row().width(46).height(1).backgroundColor('#A1887F').opacity(0.4).position({ x: 4, y: 5 })
          Text('🖼️').fontSize(26).position({ x: 10, y: 4 })
        }
        .position({ x: 10, y: 55 })

        // 时钟（精细木质挂钟）
        Stack() {
          // 时钟阴影
          Circle().width(52).height(52).fill('#4A3728').opacity(0.25).position({ x: 2, y: 2 })
          // 时钟外壳
          Circle().width(48).height(48).fill('#8D6E63')
          // 时钟木纹
          Circle().width(4).height(48).fill('#7D5E53').opacity(0.4).position({ x: 22, y: 0 })
          Circle().width(48).height(4).fill('#7D5E53').opacity(0.3).position({ x: 0, y: 22 })
          // 时钟表盘
          Circle().width(40).height(40).fill('#FFF8E1').position({ x: 4, y: 4 })
          // 时钟高光
          Circle().width(15).height(10).fill('#FFFFFF').opacity(0.3).position({ x: 8, y: 6 })
          Text('🕐').fontSize(24).position({ x: 12, y: 7 })
        }
        .position({ x: 370, y: 55 })

        // 窗台绿植（马卡龙绿）
        Stack() {
          // 花盆
          Row().width(50).height(35).backgroundColor('#D4A5C9').borderRadius({ bottomLeft: 12, bottomRight: 12 }).opacity(0.9)
          Row().width(44).height(4).backgroundColor('#C89BBC').borderRadius(2).position({ x: 3, y: 5 })
          // 植物
          Text('🌿').fontSize(36).position({ x: 8, y: -18 })
          // 花盆高光
          Row().width(44).height(1).backgroundColor('#E8C5D8').opacity(0.5).position({ x: 3, y: 10 })
        }
        .position({ x: 165, y: 5 })

        // 壁灯（左侧 - 暖光）
        Stack() {
          // 灯座阴影
          Row().width(12).height(28).backgroundColor('#5D4037').opacity(0.3).position({ x: 2, y: 2 })
          // 灯座
          Row().width(10).height(26).backgroundColor('#FFB74D').borderRadius(5)
          // 灯座木纹
          Row().width(2).height(26).backgroundColor('#F57C00').opacity(0.4).position({ x: 2, y: 0 })
          // 灯罩
          Row().width(18).height(10).backgroundColor('#FFE0B2').borderRadius({ topLeft: 4, topRight: 4 }).position({ x: -4, y: -5 })
          // 灯光光晕
          Circle().width(30).height(30).fill('#FFF8E1').opacity(0.4).position({ x: -11, y: -20 })
          Circle().width(20).height(20).fill('#FFECB3').opacity(0.5).position({ x: -6, y: -15 })
        }
        .position({ x: 3, y: 130 })

        // 壁灯（右侧）
        Stack() {
          // 灯座阴影
          Row().width(12).height(28).backgroundColor('#5D4037').opacity(0.3).position({ x: 2, y: 2 })
          // 灯座
          Row().width(10).height(26).backgroundColor('#FFB74D').borderRadius(5)
          // 灯座木纹
          Row().width(2).height(26).backgroundColor('#F57C00').opacity(0.4).position({ x: 2, y: 0 })
          // 灯罩
          Row().width(18).height(10).backgroundColor('#FFE0B2').borderRadius({ topLeft: 4, topRight: 4 }).position({ x: -4, y: -5 })
          // 灯光光晕
          Circle().width(30).height(30).fill('#FFF8E1').opacity(0.4).position({ x: -11, y: -20 })
          Circle().width(20).height(20).fill('#FFECB3').opacity(0.5).position({ x: -6, y: -15 })
        }
        .position({ x: 368, y: 130 })
      }

      // ===== 楼梯（左侧 - 通透质感 + 台阶阴影）=====
      Stack({ alignContent: Alignment.Center }) {
        // 楼梯阴影（渐变软阴影）
        ForEach([0, 1, 2, 3, 4, 5], (i: number) => {
          Row().width(76 - i * 8).height(18).backgroundColor('#5D4037').opacity(0.18).position({ x: 16 + i * 8, y: 182 - i * 14 })
        })
        // 楼梯台阶（多层木纹质感）
        ForEach([0, 1, 2, 3, 4, 5], (i: number) => {
          Stack() {
            // 台阶主体
            Row().width(72 - i * 8).height(16).backgroundColor('#C9B896').position({ x: 14 + i * 8, y: 178 - i * 14 })
            // 台阶木纹层
            Row().width(72 - i * 8).height(1).backgroundColor('#B5A17E').opacity(0.5).position({ x: 0, y: 4 })
            Row().width(72 - i * 8).height(1).backgroundColor('#DEC9A8').opacity(0.4).position({ x: 0, y: 9 })
            // 台阶高光
            Row().width(72 - i * 8).height(2).backgroundColor('#E8DCC8').opacity(0.3).position({ x: 0, y: 2 })
            // 台阶底部阴影
            Row().width(72 - i * 8).height(2).backgroundColor('#8D7B6E').opacity(0.15).position({ x: 0, y: 13 })
          }
        })
        // 扶手（圆润木质）
        Row().width(8).height(88).backgroundColor('#A99B8E').borderRadius(4).position({ x: 84, y: 94 })
        Row().width(4).height(88).backgroundColor('#8D7B6E').opacity(0.4).borderRadius(4).position({ x: 86, y: 94 })
        // 扶手高光
        Row().width(2).height(88).backgroundColor('#C4B5A4').opacity(0.4).position({ x: 85, y: 94 })
        // 扶手横梁
        Row().width(74).height(8).backgroundColor('#A99B8E').borderRadius(4).position({ x: 12, y: 94 })
        Row().width(70).height(3).backgroundColor('#C4B5A4').opacity(0.3).borderRadius(4).position({ x: 14, y: 95 })
        Row().width(74).height(8).backgroundColor('#A99B8E').borderRadius(4).position({ x: 12, y: 60 })
        Row().width(70).height(3).backgroundColor('#C4B5A4').opacity(0.3).borderRadius(4).position({ x: 14, y: 61 })
        // 台阶装饰
        Row().width(42).height(16).backgroundColor('#C9B896').borderRadius(4).position({ x: 55, y: 88 })
        Row().width(40).height(2).backgroundColor('#E8DCC8').opacity(0.3).position({ x: 56, y: 90 })
        // 向上按钮（磨砂玻璃质感）
        Stack({ alignContent: Alignment.Center }) {
          // 按钮阴影
          Row().width(60).height(40).backgroundColor('#5D4037').opacity(0.15).borderRadius(12).position({ x: 2, y: 3 })
          // 按钮主体
          Row().width(58).height(38).backgroundColor('#C8E6C9').borderRadius(10)
          // 按钮磨砂效果
          Row().width(58).height(38).backgroundColor('#E8F5E9').opacity(0.3).borderRadius(10)
          // 按钮高光
          Row().width(52).height(3).backgroundColor('#FFFFFF').opacity(0.4).position({ x: 3, y: 4 })
          // 按钮阴影层
          Row().width(58).height(5).backgroundColor('#81C784').opacity(0.25).position({ x: 0, y: 32 })
          Text('🔼').fontSize(16).position({ x: 8, y: 5 })
          Text('二楼').fontSize(12).fontColor('#2E7D32').position({ x: 28, y: 7 })
        }
        .position({ x: 48, y: 68 })
      }
      .width(100)
      .height(195)
      .position({ x: 0, y: 135 })
      .onClick(() => this.goToSecondFloor())

      // ===== 书架（左侧墙 - 精细木纹）=====
      Stack() {
        // 书架阴影
        Row().width(44).height(105).backgroundColor('#5D4037').opacity(0.2).borderRadius(6).position({ x: 2, y: 2 })
        // 书架主体
        Row().width(40).height(100).backgroundColor('#A1887F').borderRadius(5)
        // 书架木纹
        Row().width(2).height(100).backgroundColor('#8D7B6E').opacity(0.5).position({ x: 10, y: 0 })
        Row().width(2).height(100).backgroundColor('#B39D8B').opacity(0.4).position({ x: 30, y: 0 })
        // 书架层板
        Row().width(32).height(4).backgroundColor('#8D7B6E').position({ x: 4, y: 26 })
        Row().width(32).height(4).backgroundColor('#8D7B6E').position({ x: 4, y: 53 })
        Row().width(32).height(4).backgroundColor('#8D7B6E').position({ x: 4, y: 80 })
        // 书籍（多彩马卡龙色）
        Row().width(32).height(20).backgroundColor('#F8BBD9').borderRadius(2).position({ x: 4, y: 7 })
        Row().width(28).height(3).backgroundColor('#F48FB1').opacity(0.6).position({ x: 6, y: 18 })
        Row().width(32).height(20).backgroundColor('#B3E5FC').borderRadius(2).position({ x: 4, y: 32 })
        Row().width(28).height(3).backgroundColor('#81D4FA').opacity(0.6).position({ x: 6, y: 43 })
        Row().width(32).height(20).backgroundColor('#C8E6C9').borderRadius(2).position({ x: 4, y: 57 })
        Row().width(28).height(3).backgroundColor('#A5D6A7').opacity(0.6).position({ x: 6, y: 68 })
        Text('📚').fontSize(14).position({ x: 14, y: 8 })
        Text('📖').fontSize(14).position({ x: 14, y: 35 })
        Text('📕').fontSize(14).position({ x: 14, y: 62 })
      }
      .position({ x: 105, y: 165 })

      // ===== 餐厅和厨房门（通透质感木门 + 玻璃）=====
      Stack({ alignContent: Alignment.TopStart }) {
        // 餐厅门（左 - 暖木色 + 通透玻璃）
        Stack({ alignContent: Alignment.Center }) {
          // 门框阴影（渐变软阴影）
          Row().width(18).height(164).backgroundColor('#5D4037').opacity(0.25).position({ x: 3, y: 3 })
          Row().width(68).height(18).backgroundColor('#5D4037').opacity(0.2).position({ x: 3, y: 3 })
          // 门框（浅木色）
          Row().width(16).height(162).backgroundColor('#8D7B6E').position({ x: 0, y: 0 })
          Row().width(66).height(16).backgroundColor('#8D7B6E').position({ x: 0, y: 0 })
          Row().width(66).height(16).backgroundColor('#8D7B6E').position({ x: 0, y: 148 })
          // 门框高光
          Row().width(2).height(162).backgroundColor('#A99B8E').opacity(0.3).position({ x: 0, y: 0 })
          Row().width(66).height(2).backgroundColor('#A99B8E').opacity(0.3).position({ x: 0, y: 0 })
          // 门板（木纹层）
          Row().width(52).height(148).backgroundColor('#C9B896').borderRadius(6).position({ x: 14, y: 14 })
          Row().width(4).height(148).backgroundColor('#B5A17E').opacity(0.4).position({ x: 18, y: 14 })
          Row().width(4).height(148).backgroundColor('#DEC9A8').opacity(0.3).position({ x: 28, y: 14 })
          Row().width(4).height(148).backgroundColor('#B5A17E').opacity(0.4).position({ x: 48, y: 14 })
          // 门板高光
          Row().width(4).height(148).backgroundColor('#E8DCC8').opacity(0.25).position({ x: 58, y: 14 })
          // 门上玻璃窗（通透质感）
          Row().width(40).height(58).backgroundColor('#E8F5E9').borderWidth(2).borderColor('#8D7B6E').borderRadius(5).position({ x: 17, y: 20 })
          // 玻璃反光层
          Row().width(16).height(22).backgroundColor('#FFFFFF').opacity(0.35).borderRadius(2).position({ x: 21, y: 24 })
          Row().width(40).height(58).backgroundColor('#A5D6A7').opacity(0.08).borderWidth(2).borderColor('#8D7B6E').borderRadius(5).position({ x: 17, y: 84 })
          // 门把手（黄铜光泽）
          Circle().width(12).height(12).fill('#D4AF37').position({ x: 51, y: 86 })
          Circle().width(8).height(8).fill('#E5C158').opacity(0.7).position({ x: 53, y: 84 })
          Circle().width(4).height(4).fill('#F5D76E').opacity(0.5).position({ x: 55, y: 86 })
          // 门牌（磨砂玻璃质感）
          Stack({ alignContent: Alignment.Center }) {
            Row().width(48).height(32).backgroundColor('#FFF8E1').borderRadius(10).opacity(0.9)
            Row().width(48).height(32).backgroundColor('#FFFFFF').opacity(0.2).borderRadius(10)
            Row().width(42).height(2).backgroundColor('#FFFFFF').opacity(0.4).position({ x: 3, y: 5 })
            Text('🍽️').fontSize(14).position({ x: 4, y: 3 })
            Text('餐厅').fontSize(10).fontColor('#6D4C41').position({ x: 24, y: 6 })
          }
          .position({ x: 14, y: 54 })
        }
        .width(66)
        .height(162)
        .position({ x: 210, y: 168 })
        .onClick(() => this.goToRoom('pages/DiningRoom', '喵~ 去餐厅找吃的！🍖', 230, 250))

        // 厨房门（右 - 清爽薄荷绿 + 通透玻璃厨房门）
        Stack({ alignContent: Alignment.Center }) {
          // 门框阴影（渐变软阴影）
          Row().width(18).height(164).backgroundColor('#5D4037').opacity(0.25).position({ x: 3, y: 3 })
          Row().width(68).height(18).backgroundColor('#5D4037').opacity(0.2).position({ x: 3, y: 3 })
          // 门框（浅木色）
          Row().width(16).height(162).backgroundColor('#8D7B6E').position({ x: 0, y: 0 })
          Row().width(66).height(16).backgroundColor('#8D7B6E').position({ x: 0, y: 0 })
          Row().width(66).height(16).backgroundColor('#8D7B6E').position({ x: 0, y: 148 })
          // 门框高光
          Row().width(2).height(162).backgroundColor('#A99B8E').opacity(0.3).position({ x: 0, y: 0 })
          Row().width(66).height(2).backgroundColor('#A99B8E').opacity(0.3).position({ x: 0, y: 0 })
          // 门板（薄荷绿木纹）
          Row().width(52).height(148).backgroundColor('#B2DFDB').borderRadius(6).position({ x: 14, y: 14 })
          Row().width(4).height(148).backgroundColor('#9AD9D5').opacity(0.4).position({ x: 18, y: 14 })
          Row().width(4).height(148).backgroundColor('#C5E1E0').opacity(0.3).position({ x: 28, y: 14 })
          Row().width(4).height(148).backgroundColor('#9AD9D5').opacity(0.4).position({ x: 48, y: 14 })
          // 门板高光
          Row().width(4).height(148).backgroundColor('#E0F2F1').opacity(0.3).position({ x: 58, y: 14 })
          // 厨房玻璃门（通透质感 - 半透明）
          Row().width(40).height(58).backgroundColor('#E0F7FA').borderWidth(2).borderColor('#80CBC4').borderRadius(5).position({ x: 17, y: 20 })
          // 玻璃反光层
          Row().width(16).height(22).backgroundColor('#FFFFFF').opacity(0.45).borderRadius(2).position({ x: 21, y: 24 })
          Row().width(40).height(58).backgroundColor('#80CBC4').opacity(0.15).borderWidth(2).borderColor('#80CBC4').borderRadius(5).position({ x: 17, y: 84 })
          // 门把手（黄铜光泽）
          Circle().width(12).height(12).fill('#D4AF37').position({ x: 51, y: 86 })
          Circle().width(8).height(8).fill('#E5C158').opacity(0.7).position({ x: 53, y: 84 })
          Circle().width(4).height(4).fill('#F5D76E').opacity(0.5).position({ x: 55, y: 86 })
          // 门牌（磨砂玻璃质感）
          Stack({ alignContent: Alignment.Center }) {
            Row().width(48).height(32).backgroundColor('#E0F2F1').borderRadius(10).opacity(0.9)
            Row().width(48).height(32).backgroundColor('#FFFFFF').opacity(0.2).borderRadius(10)
            Row().width(42).height(2).backgroundColor('#FFFFFF').opacity(0.4).position({ x: 3, y: 5 })
            Text('🍳').fontSize(14).position({ x: 4, y: 3 })
            Text('厨房').fontSize(10).fontColor('#00695C').position({ x: 24, y: 6 })
          }
          .position({ x: 14, y: 54 })
        }
        .width(65)
        .height(160)
        .position({ x: 285, y: 170 })
        .onClick(() => this.goToRoom('pages/Kitchen', '喵~ 去厨房找吃的！🥛', 305, 250))
      }

      // ===== 沙发（马卡龙蓝 + 布艺柔软褶皱质感）=====
      Stack({ alignContent: Alignment.Center }) {
        // 沙发阴影（渐变软阴影）
        Row().width(245).height(130).backgroundColor('#5D4037').opacity(0.12).borderRadius({ topLeft: 20, topRight: 20, bottomLeft: 12, bottomRight: 12 }).position({ x: -2, y: 6 })
        Row().width(245).height(130).backgroundColor('#6D4C41').opacity(0.08).borderRadius({ topLeft: 20, topRight: 20, bottomLeft: 12, bottomRight: 12 }).position({ x: -1, y: 5 })
        // 沙发靠背（布艺柔软质感）
        Row().width(240).height(50).backgroundColor('#82B1FF').borderRadius({ topLeft: 20, topRight: 20 })
        // 靠背多层布纹（柔软褶皱）
        Row().width(230).height(1).backgroundColor('#64B5F6').opacity(0.5).position({ x: 5, y: 12 })
        Row().width(230).height(1).backgroundColor('#90CAF9').opacity(0.4).position({ x: 5, y: 18 })
        Row().width(230).height(1).backgroundColor('#64B5F6').opacity(0.3).position({ x: 5, y: 24 })
        Row().width(230).height(1).backgroundColor('#90CAF9').opacity(0.2).position({ x: 5, y: 30 })
        Row().width(230).height(1).backgroundColor('#64B5F6').opacity(0.15).position({ x: 5, y: 36 })
        Row().width(230).height(1).backgroundColor('#BBDEFB').opacity(0.1).position({ x: 5, y: 42 })
        // 靠背高光
        Row().width(240).height(3).backgroundColor('#B3E5FC').opacity(0.25).position({ x: 0, y: 2 })
        // 沙发坐垫
        Row().width(240).height(82).backgroundColor('#B3E5FC').borderRadius({ bottomLeft: 12, bottomRight: 12 }).position({ x: 0, y: 46 })
        // 坐垫多层布纹（柔软褶皱）
        Row().width(230).height(1).backgroundColor('#90CAF9').opacity(0.45).position({ x: 5, y: 55 })
        Row().width(230).height(1).backgroundColor('#BBDEFB').opacity(0.35).position({ x: 5, y: 62 })
        Row().width(230).height(1).backgroundColor('#90CAF9').opacity(0.25).position({ x: 5, y: 70 })
        Row().width(230).height(1).backgroundColor('#BBDEFB').opacity(0.15).position({ x: 5, y: 78 })
        // 沙发扶手（圆润布艺）
        Row().width(26).height(92).backgroundColor('#90CAF9').borderRadius({ topLeft: 16, bottomLeft: 12 }).position({ x: -6, y: 46 })
        Row().width(20).height(88).backgroundColor('#82B1FF').opacity(0.4).position({ x: -2, y: 50 })
        Row().width(26).height(92).backgroundColor('#90CAF9').borderRadius({ topRight: 16, bottomRight: 12 }).position({ x: 240, y: 46 })
        Row().width(20).height(88).backgroundColor('#82B1FF').opacity(0.4).position({ x: 242, y: 50 })
        // 扶手高光
        Row().width(4).height(70).backgroundColor('#B3E5FC').opacity(0.3).position({ x: -4, y: 55 })
        Row().width(4).height(70).backgroundColor('#B3E5FC').opacity(0.3).position({ x: 260, y: 55 })
        // 坐垫（三个 - 布艺柔软褶皱）
        Row().width(78).height(60).backgroundColor('#E3F2FD').borderRadius(14).position({ x: 6, y: 52 })
        Row().width(72).height(1).backgroundColor('#BBDEFB').opacity(0.5).position({ x: 9, y: 60 })
        Row().width(72).height(1).backgroundColor('#90CAF9').opacity(0.3).position({ x: 9, y: 70 })
        Row().width(72).height(1).backgroundColor('#BBDEFB').opacity(0.2).position({ x: 9, y: 80 })
        Row().width(78).height(60).backgroundColor('#E3F2FD').borderRadius(14).position({ x: 80, y: 52 })
        Row().width(72).height(1).backgroundColor('#BBDEFB').opacity(0.5).position({ x: 83, y: 60 })
        Row().width(72).height(1).backgroundColor('#90CAF9').opacity(0.3).position({ x: 83, y: 70 })
        Row().width(72).height(1).backgroundColor('#BBDEFB').opacity(0.2).position({ x: 83, y: 80 })
        Row().width(78).height(60).backgroundColor('#E3F2FD').borderRadius(14).position({ x: 154, y: 52 })
        Row().width(72).height(1).backgroundColor('#BBDEFB').opacity(0.5).position({ x: 157, y: 60 })
        Row().width(72).height(1).backgroundColor('#90CAF9').opacity(0.3).position({ x: 157, y: 70 })
        Row().width(72).height(1).backgroundColor('#BBDEFB').opacity(0.2).position({ x: 157, y: 80 })
        // 沙发装饰 - 毛绒玩偶细节
        Text('🧸').fontSize(26).position({ x: 24, y: 54 })
        Text('🐰').fontSize(24).position({ x: 98, y: 55 })
        Text('🧸').fontSize(26).position({ x: 172, y: 54 })
        // 沙发底部阴影
        Row().width(240).height(8).backgroundColor('#5D4037').opacity(0.08).borderRadius({ bottomLeft: 12, bottomRight: 12 }).position({ x: 0, y: 125 })
      }
      .position({ x: 60, y: 350 })

      // ===== 沙发上下按钮（圆角半透磨砂玻璃）=====
      Stack({ alignContent: Alignment.Center }) {
        // 按钮阴影
        Row().width(50).height(76).backgroundColor('#FF9800').opacity(0.15).borderRadius(14).position({ x: 2, y: 4 })
        // 按钮主体（半透磨砂玻璃）
        Row().width(48).height(74).backgroundColor('rgba(255, 152, 0, 0.35)').borderRadius(12)
        Row().width(48).height(74).border({ width: 2, color: 'rgba(255, 183, 77, 0.5)' })
        // 磨砂效果层
        Row().width(44).height(70).backgroundColor('rgba(255, 255, 255, 0.12)').borderRadius(10)
        // 按钮高光
        Row().width(42).height(4).backgroundColor('#FFFFFF').opacity(0.3).borderRadius(2).position({ x: 3, y: 4 })
        Stack({ alignContent: Alignment.Center }) {
          Text(this.isOnSofa ? '⬇️' : '⬆️').fontSize(24)
          Text(this.isOnSofa ? '下来' : '上去').fontSize(10).fontColor('#E65100').position({ x: 0, y: 22 })
        }
      }
      .position({ x: 305, y: 365 })
      .onClick(() => {
        if (!this.isMoving) {
          if (!this.isOnSofa) {
            // 上沙发
            this.moveCat(180, 385);
            setTimeout(() => {
              this.isOnSofa = true;
              this.catState = CatState.HAPPY;
              this.interactionMessage = '喵~ 沙发好舒服！😺';
              setTimeout(() => {
                this.interactionMessage = '';
              }, 3000);
            }, 450);
          } else {
            // 下沙发（跳下来）
            this.jumpDownFromSofa(200, 500);
          }
        }
      })

      // ===== 茶几（原木桌面 + 咖啡杯/苹果细腻光影）=====
      Stack() {
        // 茶几阴影（渐变软阴影）
        Row().width(165).height(75).backgroundColor('#5D4037').opacity(0.15).borderRadius(12).position({ x: 4, y: 6 })
        Row().width(165).height(75).backgroundColor('#6D4C41').opacity(0.1).borderRadius(12).position({ x: 3, y: 5 })
        // 桌面（原木色）
        Row().width(160).height(70).backgroundColor('#DEC9A8').borderRadius(10)
        // 桌面木纹层
        Row().width(155).height(1).backgroundColor('#C9B896').opacity(0.5).position({ x: 2, y: 14 })
        Row().width(155).height(1).backgroundColor('#C9B896').opacity(0.4).position({ x: 2, y: 24 })
        Row().width(155).height(1).backgroundColor('#C9B896').opacity(0.35).position({ x: 2, y: 34 })
        Row().width(155).height(1).backgroundColor('#C9B896').opacity(0.3).position({ x: 2, y: 44 })
        Row().width(155).height(1).backgroundColor('#C9B896').opacity(0.25).position({ x: 2, y: 54 })
        Row().width(155).height(1).backgroundColor('#C9B896').opacity(0.2).position({ x: 2, y: 64 })
        // 桌面高光
        Row().width(155).height(3).backgroundColor('#F5EDE0').opacity(0.35).position({ x: 2, y: 5 })
        // 桌腿（圆润木质）
        Row().width(14).height(36).backgroundColor('#C9B896').borderRadius(3).position({ x: 10, y: 63 })
        Row().width(4).height(36).backgroundColor('#B5A17E').opacity(0.4).position({ x: 12, y: 63 })
        Row().width(14).height(36).backgroundColor('#C9B896').borderRadius(3).position({ x: 138, y: 63 })
        Row().width(4).height(36).backgroundColor('#B5A17E').opacity(0.4).position({ x: 144, y: 63 })
        // 桌面物品阴影（细腻光影）
        Circle().width(32).height(22).fill('#5D4037').opacity(0.08).position({ x: 26, y: 12 })
        Circle().width(28).height(20).fill('#5D4037').opacity(0.08).position({ x: 72, y: 14 })
        Circle().width(30).height(22).fill('#5D4037').opacity(0.08).position({ x: 106, y: 12 })
        // 桌面物品（带光影细节）
        // 咖啡杯（带光影）
        Stack() {
          Row().width(28).height(22).backgroundColor('#F5F5F5').borderRadius(6).position({ x: 0, y: 0 })
          Row().width(26).height(1).backgroundColor('#E0E0E0').opacity(0.6).position({ x: 1, y: 4 })
          Row().width(26).height(1).backgroundColor('#E0E0E0').opacity(0.4).position({ x: 1, y: 10 })
          Row().width(26).height(1).backgroundColor('#E0E0E0').opacity(0.2).position({ x: 1, y: 16 })
          // 咖啡杯手柄
          Row().width(8).height(12).backgroundColor('#F5F5F5').borderRadius(4).position({ x: 24, y: 4 })
          // 咖啡杯高光
          Circle().width(8).height(8).fill('#FFFFFF').opacity(0.4).position({ x: 4, y: 3 })
        }
        .position({ x: 30, y: 16 })
        Text('☕').fontSize(24).opacity(0).position({ x: 30, y: 16 })
        // 苹果（带光泽）
        Stack() {
          Row().width(26).height(24).backgroundColor('#E53935').borderRadius(13).position({ x: 0, y: 0 })
          Row().width(24).height(1).backgroundColor('#EF5350').opacity(0.5).position({ x: 1, y: 6 })
          Row().width(24).height(1).backgroundColor('#EF5350').opacity(0.3).position({ x: 1, y: 12 })
          // 苹果高光（通透光泽）
          Circle().width(10).height(10).fill('#FFFFFF').opacity(0.35).position({ x: 5, y: 4 })
          // 苹果柄
          Row().width(2).height(6).backgroundColor('#5D4037').position({ x: 12, y: -4 })
        }
        .position({ x: 76, y: 16 })
        Text('🍎').fontSize(20).opacity(0).position({ x: 76, y: 16 })
        // 书本
        Stack() {
          Row().width(30).height(24).backgroundColor('#5C6BC0').borderRadius(3).position({ x: 0, y: 0 })
          Row().width(28).height(1).backgroundColor('#7986CB').opacity(0.5).position({ x: 1, y: 5 })
          Row().width(28).height(1).backgroundColor('#7986CB').opacity(0.3).position({ x: 1, y: 12 })
          Row().width(28).height(1).backgroundColor('#7986CB').opacity(0.2).position({ x: 1, y: 19 })
        }
        .position({ x: 112, y: 16 })
        Text('📖').fontSize(22).opacity(0).position({ x: 112, y: 16 })
      }
      .position({ x: 80, y: 500 })

      // ===== 地毯（马卡龙珊瑚色 + 柔软质感）=====
      Stack() {
        // 地毯阴影
        Ellipse().width(225).height(135).fill('#5D4037').opacity(0.15).position({ x: 3, y: 5 })
        // 地毯底层
        Ellipse().width(220).height(130).fill('#FFCCBC').opacity(0.7)
        // 地毯中层
        Ellipse().width(185).height(105).fill('#FFAB91').opacity(0.5)
        // 地毯内层
        Ellipse().width(155).height(75).fill('#FF8A65').opacity(0.35)
        // 地毯中心
        Ellipse().width(100).height(50).fill('#FF7043').opacity(0.25)
        // 地毯纹理
        ForEach([0, 1, 2, 3, 4], (i: number) => {
          Ellipse().width(180 - i * 20).height(105 - i * 12).fill('#FFAB91').opacity(0.2 - i * 0.03).position({ x: 20 + i * 10, y: 12 + i * 6 })
        })
      }
      .position({ x: 60, y: 555 })

      // ===== 电视机（老式复古 + 实木纹理 + 精致层次感）=====
      Stack({ alignContent: Alignment.Center }) {
        // 电视阴影（渐变软阴影）
        Row().width(205).height(125).backgroundColor('#263238').opacity(0.2).borderRadius(16).position({ x: 4, y: 4 })
        Row().width(205).height(125).backgroundColor('#37474F').opacity(0.15).borderRadius(16).position({ x: 3, y: 3 })
        // 电视外壳（复古木纹）
        Row().width(200).height(120).backgroundColor('#4A4A4A').borderRadius(14)
        // 电视外壳木纹层
        Row().width(195).height(1).backgroundColor('#5A5A5A').opacity(0.3).position({ x: 2, y: 8 })
        Row().width(195).height(1).backgroundColor('#5A5A5A').opacity(0.2).position({ x: 2, y: 50 })
        Row().width(195).height(1).backgroundColor('#5A5A5A').opacity(0.15).position({ x: 2, y: 100 })
        // 电视边框高光
        Row().width(195).height(3).backgroundColor('#6A6A6A').opacity(0.3).position({ x: 2, y: 2 })
        Row().width(3).height(115).backgroundColor('#6A6A6A').opacity(0.25).position({ x: 2, y: 4 })
        // 屏幕（复古深色）
        Row().width(185).height(105).backgroundColor('#1A1A2E').borderRadius(10).position({ x: 7, y: 7 })
        // 屏幕反光层（通透光泽）
        Row().width(185).height(35).backgroundColor('#FFFFFF').opacity(0.06).borderRadius({ topLeft: 10, topRight: 10 }).position({ x: 7, y: 7 })
        // 屏幕底部渐变
        Row().width(185).height(25).backgroundColor('#3A3A5E').opacity(0.3).borderRadius({ bottomLeft: 10, bottomRight: 10 }).position({ x: 7, y: 87 })
        // 屏幕光晕（微弱）
        Circle().width(70).height(45).fill('#3F51B5').opacity(0.08).position({ x: 67, y: 38 })
        // 老式电视机旋钮
        Circle().width(10).height(10).fill('#3A3A3A').position({ x: 182, y: 25 })
        Circle().width(8).height(8).fill('#4A4A4A').position({ x: 183, y: 26 })
        Circle().width(6).height(6).fill('#5A5A5A').opacity(0.5).position({ x: 184, y: 27 })
        Circle().width(10).height(10).fill('#3A3A3A').position({ x: 182, y: 85 })
        Circle().width(8).height(8).fill('#4A4A4A').position({ x: 183, y: 86 })
        Circle().width(6).height(6).fill('#5A5A5A').opacity(0.5).position({ x: 184, y: 87 })
        Text('📺').fontSize(56).opacity(0.95).position({ x: 70, y: 20 })
      }
      .position({ x: 90, y: 600 })
      .onClick(() => {
        if (!this.isMoving) {
          this.interactionMessage = '📺 今天看什么节目呢？';
          setTimeout(() => {
            this.interactionMessage = '';
          }, 2000);
        }
      })

      // ===== 电视柜（实木柜体纹理 + 精致层次感）=====
      Stack() {
        // 电视柜阴影（渐变软阴影）
        Row().width(225).height(45).backgroundColor('#5D4037').opacity(0.15).borderRadius(12).position({ x: 4, y: 4 })
        Row().width(225).height(45).backgroundColor('#6D4C41').opacity(0.1).borderRadius(12).position({ x: 3, y: 3 })
        // 电视柜主体（实木色）
        Row().width(220).height(42).backgroundColor('#A99B8E').borderRadius(10)
        // 电视柜木纹层
        Row().width(215).height(1).backgroundColor('#8D7B6E').opacity(0.4).position({ x: 2, y: 10 })
        Row().width(215).height(1).backgroundColor('#8D7B6E').opacity(0.3).position({ x: 2, y: 22 })
        Row().width(215).height(1).backgroundColor('#8D7B6E').opacity(0.2).position({ x: 2, y: 34 })
        // 电视柜高光
        Row().width(215).height(3).backgroundColor('#C4B5A4').opacity(0.3).position({ x: 2, y: 3 })
        // 抽屉（精致层次）
        Row().width(68).height(30).backgroundColor('#8D7B6E').borderRadius(6).position({ x: 5, y: 6 })
        Row().width(64).height(1).backgroundColor('#7D6B5E').opacity(0.5).position({ x: 7, y: 12 })
        Row().width(64).height(1).backgroundColor('#7D6B5E').opacity(0.3).position({ x: 7, y: 22 })
        Row().width(68).height(30).backgroundColor('#8D7B6E').borderRadius(6).position({ x: 76, y: 6 })
        Row().width(64).height(1).backgroundColor('#7D6B5E').opacity(0.5).position({ x: 78, y: 12 })
        Row().width(64).height(1).backgroundColor('#7D6B5E').opacity(0.3).position({ x: 78, y: 22 })
        Row().width(68).height(30).backgroundColor('#8D7B6E').borderRadius(6).position({ x: 147, y: 6 })
        Row().width(64).height(1).backgroundColor('#7D6B5E').opacity(0.5).position({ x: 149, y: 12 })
        Row().width(64).height(1).backgroundColor('#7D6B5E').opacity(0.3).position({ x: 149, y: 22 })
        // 抽屉把手（金属黄铜光泽）
        Circle().width(10).height(10).fill('#D4AF37').position({ x: 33, y: 16 })
        Circle().width(7).height(7).fill('#E5C158').opacity(0.7).position({ x: 34, y: 17 })
        Circle().width(4).height(4).fill('#F5D76E').opacity(0.5).position({ x: 36, y: 19 })
        Circle().width(10).height(10).fill('#D4AF37').position({ x: 104, y: 16 })
        Circle().width(7).height(7).fill('#E5C158').opacity(0.7).position({ x: 105, y: 17 })
        Circle().width(4).height(4).fill('#F5D76E').opacity(0.5).position({ x: 107, y: 19 })
        Circle().width(10).height(10).fill('#D4AF37').position({ x: 175, y: 16 })
        Circle().width(7).height(7).fill('#E5C158').opacity(0.7).position({ x: 176, y: 17 })
        Circle().width(4).height(4).fill('#F5D76E').opacity(0.5).position({ x: 178, y: 19 })
      }
      .position({ x: 80, y: 720 })

      // ===== 装饰物品 =====
      Stack({ alignContent: Alignment.TopStart }) {
        // 落地灯（沙发左侧 - 暖光落地灯）
        Stack() {
          // 灯罩阴影
          Row().width(50).height(50).backgroundColor('#5D4037').opacity(0.2).borderRadius(25).position({ x: 2, y: 2 })
          // 灯罩
          Row().width(46).height(46).backgroundColor('#FFE0B2').borderRadius(23).position({ x: 0, y: 0 })
          // 灯罩高光
          Row().width(40).height(3).backgroundColor('#FFF8E1').opacity(0.6).position({ x: 3, y: 5 })
          // 灯光光晕
          Circle().width(70).height(70).fill('#FFF8E1').opacity(0.3).position({ x: -12, y: -12 })
          Circle().width(50).height(50).fill('#FFECB3').opacity(0.4).position({ x: -2, y: -2 })
          // 灯杆
          Row().width(8).height(130).backgroundColor('#FFB74D').position({ x: 19, y: 43 })
          Row().width(3).height(130).backgroundColor('#F57C00').opacity(0.4).position({ x: 21, y: 43 })
          // 灯座
          Row().width(45).height(10).backgroundColor('#8D6E63').borderRadius(5).position({ x: 0, y: 168 })
          Row().width(40).height(3).backgroundColor('#A1887F').opacity(0.5).position({ x: 2, y: 170 })
          Text('💡').fontSize(26).position({ x: 8, y: 2 })
        }
        .position({ x: 310, y: 390 })

        // 盆栽（电视柜左侧 - 马卡龙绿植）
        Stack() {
          // 花盆
          Row().width(45).height(40).backgroundColor('#D4A5C9').borderRadius({ bottomLeft: 10, bottomRight: 10 }).opacity(0.9)
          Row().width(40).height(5).backgroundColor('#C89BBC').borderRadius(3).position({ x: 2, y: 6 })
          // 花盆高光
          Row().width(38).height(1).backgroundColor('#E8C5D8').opacity(0.5).position({ x: 3, y: 12 })
          // 土壤
          Row().width(38).height(8).backgroundColor('#8D6E63').borderRadius({ bottomLeft: 8, bottomRight: 8 }).position({ x: 3, y: 30 })
          // 植物阴影
          Circle().width(50).height(50).fill('#5D4037').opacity(0.1).position({ x: -3, y: -20 })
          // 植物
          Text('🪴').fontSize(42).position({ x: 4, y: -28 })
        }
        .position({ x: 45, y: 700 })

        // 花瓶（电视柜右侧 - 优雅花瓶）
        Stack() {
          // 花瓶阴影
          Row().width(30).height(60).backgroundColor('#5D4037').opacity(0.15).borderRadius({ bottomLeft: 10, bottomRight: 10 }).position({ x: 2, y: 3 })
          // 花瓶主体
          Row().width(26).height(55).backgroundColor('#CE93D8').borderRadius({ bottomLeft: 10, bottomRight: 10 }).opacity(0.9)
          // 花瓶高光
          Row().width(4).height(40).backgroundColor('#E1BEE7').opacity(0.5).position({ x: 3, y: 10 })
          // 花瓶颈部
          Row().width(18).height(12).backgroundColor('#CE93D8').borderRadius({ topLeft: 4, topRight: 4 }).position({ x: 4, y: 0 })
          Row().width(14).height(4).backgroundColor('#E1BEE7').opacity(0.4).position({ x: 6, y: 2 })
          // 花卉
          Text('💐').fontSize(32).position({ x: 0, y: -12 })
        }
        .position({ x: 310, y: 710 })
      }

      // ===== 地板点击区域（支持点击和拖动跟随）=====
      Column()
        .width(340)
        .height(420)
        .backgroundColor('transparent')
        .position({ x: 30, y: 500 })
        .onTouch((event: TouchEvent) => {
          // AI对话框打开时不响应地板触摸
          if (this.showAIChat) return;
          // 获取触摸坐标
          let touchX: number = 0;
          let touchY: number = 0;
          
          if (event.touches.length > 0) {
            touchX = event.touches[0].x;
            touchY = event.touches[0].y;
          } else if (event.changedTouches.length > 0) {
            touchX = event.changedTouches[0].x;
            touchY = event.changedTouches[0].y;
          }
          
          if (event.type === TouchType.Down) {
            // 记录起始触摸位置
            this.startTouchX = touchX;
            this.startTouchY = touchY;
            this.isDragging = true;
            this.isMoving = false;
            
            if (this.isOnSofa) {
              this.isOnSofa = false;
              this.catState = CatState.NORMAL;
            }
          } else if (event.type === TouchType.Move) {
            // 拖动跟随模式
            this.isDragging = true;
            if (touchX > 0 && touchY > 0) {
              this.catState = CatState.HAPPY;
              // 直接设置小猫位置，跟随手指
              this.catX = Math.max(30, Math.min(touchX - 35, 340));
              this.catY = Math.max(250, Math.min(touchY - 40, 700));
              this.addFootprint(this.catX, this.catY);
            }
          } else if (event.type === TouchType.Up || event.type === TouchType.Cancel) {
            // 结束触摸
            if (this.isDragging) {
              this.isDragging = false;
            }
            
            // 判断是点击还是拖动（移动距离小于10像素视为点击）
            const moveDistance = Math.sqrt(
              Math.pow(touchX - this.startTouchX, 2) + 
              Math.pow(touchY - this.startTouchY, 2)
            );
            
            if (moveDistance < 10 && touchX > 0 && touchY > 0) {
              // 点击操作：平滑动画移动到目标位置
              if (this.isOnSofa) {
                this.jumpDownFromSofa(touchX, touchY);
              } else {
                // 动画移动到点击位置
                const startX = this.catX;
                const startY = this.catY;
                const endX = Math.max(30, Math.min(touchX - 35, 340));
                const endY = Math.max(250, Math.min(touchY - 40, 700));
                
                this.isMoving = true;
                this.catState = CatState.HAPPY;
                
                const duration = 400;
                const steps = 15;
                const stepDuration = duration / steps;
                let currentStep = 0;
                
                const animateStep = (): void => {
                  currentStep++;
                  const progress = currentStep / steps;
                  this.catX = startX + (endX - startX) * progress;
                  this.catY = startY + (endY - startY) * progress;
                  
                  if (currentStep % 2 === 0 && currentStep < steps) {
                    this.addFootprint(this.catX, this.catY);
                  }
                  
                  if (currentStep < steps) {
                    setTimeout(animateStep, stepDuration);
                  } else {
                    this.isMoving = false;
                  }
                };
                
                setTimeout(animateStep, stepDuration);
                this.interactionMessage = '喵~ 走走看看！🐾';
                setTimeout(() => {
                  this.interactionMessage = '';
                }, 1500);
              }
            }
          }
        })

      // ===== 小猫和脚印层 =====
      Stack({ alignContent: Alignment.TopStart }) {
        ForEach(this.footprints, (footprint: Footprint) => {
          Text('🐾')
            .fontSize(14)
            .opacity(footprint.opacity)
            .position({ x: footprint.x, y: footprint.y })
        })

        Stack() {
          if (this.isOnSofa) {
            // 小猫坐在沙发上的形象
            Text('🐱').fontSize(40).opacity(0.9)
          } else {
            CatAnimation({ catState: $catState, aiActionText: this.catActionText })
              .width(75)
              .height(60)
          }
        }
        .position({ x: this.catX, y: this.catY })
        .onClick(() => {
          if (this.isOnSofa) return;
          const now: number = Date.now();
          if (now - this.lastCatTap < 400) {
            // 对话框已打开就关闭，未打开就打开
            if (this.showAIChat) {
              this.showAIChat = false;
            } else {
              this.showAIChat = true;
            }
            this.lastCatTap = 0;
          } else {
            this.lastCatTap = now;
            // 对话框打开时不触发移动
            if (this.showAIChat) return;
            this.catState = CatState.HAPPY;
            this.interactionMessage = '喵~ 在客厅里真舒服！🏠';
            setTimeout(() => {
              this.interactionMessage = '';
            }, 2000);
          }
        })
      }

      // 语音回复气泡（猫猫头上）
      if (this.voiceBubbleText.length > 0) {
        Stack({ alignContent: Alignment.Center }) {
          Text(this.voiceBubbleText)
            .fontSize(13)
            .fontColor('#333333')
            .width(180)
            .padding(10)
            .backgroundColor('#FFFFFF')
            .borderRadius(10)
            .shadow({ radius: 4, color: '#00000020', offsetX: 0, offsetY: 2 })
        }
        .position({ x: this.catX + 40, y: this.catY - 55 })
      }

      // TCP消息气泡（猫猫头上，当voiceBubbleText同时存在时往上偏移避免重叠）
      if (this.tcpMessageText.length > 0) {
        Stack({ alignContent: Alignment.Center }) {
          Row({ space: 4 }) {
            Text('📡')
              .fontSize(12)
            Text(this.tcpMessageText)
              .fontSize(12)
              .fontColor('#FFFFFF')
              .maxLines(3)
              .textOverflow({ overflow: TextOverflow.Ellipsis })
          }
          .width(200)
          .padding({ left: 10, right: 10, top: 7, bottom: 7 })
          .backgroundColor('#42A5F5')
          .borderRadius(12)
          .shadow({ radius: 6, color: '#42A5F580', offsetX: 0, offsetY: 3 })
        }
        .position({
          x: this.catX + 30,
          y: this.voiceBubbleText.length > 0 ? this.catY - 95 : this.catY - 55
        })
      }

      // ===== 交互消息 =====
      if (this.interactionMessage.length > 0) {
        Stack({ alignContent: Alignment.Center }) {
          Text(this.interactionMessage)
            .fontSize(16)
            .fontColor('#5D4037')
            .fontWeight(FontWeight.Medium)
            .backgroundColor('#FFFFFF')
            .padding({ left: 15, right: 15, top: 8, bottom: 8 })
            .borderRadius(20)
            .shadow({ radius: 4, color: '#00000020', offsetX: 0, offsetY: 2 })
        }
        .width('100%')
        .position({ x: 0, y: 350 })
      }

      // ===== 出门按钮（圆角半透磨砂玻璃）=====
      Stack({ alignContent: Alignment.Center }) {
        // 按钮阴影
        Circle().width(56).height(56).fill('#4CAF50').opacity(0.15).position({ x: -3, y: 3 })
        // 按钮主体（半透磨砂玻璃）
        Circle().width(52).height(52).fill('rgba(76, 175, 80, 0.4)')
        Circle().width(52).height(52).border({ width: 2, color: 'rgba(129, 199, 132, 0.5)' })
        // 磨砂效果层
        Circle().width(48).height(48).fill('rgba(255, 255, 255, 0.15)')
        // 按钮高光
        Circle().width(44).height(20).fill('#FFFFFF').opacity(0.25).position({ x: 4, y: 4 })
        Text('🌳').fontSize(24).position({ x: 0, y: 0 })
      }
      .position({ x: 10, y: 10 })
      .onClick(() => {
        this.interactionMessage = '喵~ 出去玩啦！🌿';
        setTimeout(() => {
          router.back();
        }, 500);
      })

      // ===== 🐱 猫猫摄像头 =====
      if (this.showCamera) {
        CameraPreview({ showCamera: $showCamera, catMood: $catMood, onAiMsg: (msg: string) => { this.interactionMessage = msg; setTimeout(() => { this.interactionMessage = ''; }, 5000); } })
          .width('85%')
          .padding(12)
          .borderRadius(10)
          .backgroundColor("#F3E5F5")
          .border({ width: 1, color: "#CE93D8" })
          .position({ x: '7.5%', y: 240 })
      }

      // ===== 右上角图标工具栏 =====
      CameraIcon({ showCamera: $showCamera })
        .position({ x: 'calc(100% - 55vp)', y: 5 })

      // 传感器数据（摄像头旁边）
      Stack({ alignContent: Alignment.Center }) {
        Circle().width(44).height(44)
          .fill('rgba(255, 152, 0, 0.3)')
          .border({ width: 2, color: 'rgba(255, 152, 0, 0.6)' })
        Text('📊')
          .fontSize(22)
      }
      .position({ x: 'calc(100% - 130vp)', y: 5 })
      .onClick(() => { router.pushUrl({ url: 'pages/SensorData' }); })

      VoiceInteraction({ voiceBubbleText: $voiceBubbleText, catActionText: $catActionText })
        .position({ x: 'calc(100% - 55vp)', y: 60 })

      PhoneIcon()
        .position({ x: 'calc(100% - 55vp)', y: 115 })

      // TCP连接状态 + 发送按钮
      Stack({ alignContent: Alignment.Center }) {
        Circle()
          .width(44)
          .height(44)
          .fill(this.tcpConnected ? 'rgba(66, 165, 245, 0.35)' : 'rgba(158, 158, 158, 0.3)')
          .border({ width: 2, color: this.tcpConnected ? 'rgba(66, 165, 245, 0.6)' : 'rgba(158, 158, 158, 0.4)' })
          .shadow({ radius: 4, color: this.tcpConnected ? '#42A5F540' : '#00000015', offsetX: 0, offsetY: 2 })
        Text('📡')
          .fontSize(20)
          .opacity(this.tcpConnected ? 1.0 : 0.5)
      }
      .position({ x: 'calc(100% - 55vp)', y: 170 })
      .onClick(() => {
        if (this.tcpConnected) {
          this.showTcpSend = !this.showTcpSend;
          this.tcpSendText = '';
        } else {
          router.pushUrl({ url: 'pages/NetworkConfig' });
        }
      })

      // TCP快速发送对话框
      if (this.showTcpSend) {
        Stack({ alignContent: Alignment.TopStart }) {
          // 背景遮罩
          Row()
            .width('100%')
            .height('100%')
            .backgroundColor('#00000030')
            .onClick(() => {
              this.showTcpSend = false;
            })

          // 发送对话框
          Column({ space: 10 }) {
            Text('📡 发送消息到对端')
              .fontSize(16)
              .fontWeight(FontWeight.Bold)
              .fontColor('#1976D2')
              .width('100%')

            TextInput({ placeholder: '输入要发送的消息...', text: this.tcpSendText })
              .width('100%')
              .height(45)
              .fontSize(14)
              .backgroundColor('#F5F5F5')
              .borderRadius(8)
              .enterKeyType(EnterKeyType.Send)
              .onChange((value: string) => {
                this.tcpSendText = value;
              })
              .onSubmit(() => {
                this.sendTcpMessage();
              })

            Row({ space: 10 }) {
              Button('取消')
                .layoutWeight(1)
                .height(40)
                .fontSize(14)
                .backgroundColor('#BDBDBD')
                .fontColor(Color.White)
                .borderRadius(8)
                .onClick(() => {
                  this.showTcpSend = false;
                  this.tcpSendText = '';
                })

              Button('发送 📨')
                .layoutWeight(1)
                .height(40)
                .fontSize(14)
                .backgroundColor('#42A5F5')
                .fontColor(Color.White)
                .borderRadius(8)
                .enabled(this.tcpSendText.trim().length > 0)
                .opacity(this.tcpSendText.trim().length > 0 ? 1 : 0.5)
                .onClick(() => {
                  this.sendTcpMessage();
                })
            }
            .width('100%')
          }
          .width(280)
          .padding(20)
          .backgroundColor('#FFFFFF')
          .borderRadius(16)
          .shadow({ radius: 12, color: '#00000030', offsetX: 0, offsetY: 6 })
          .position({ x: 80, y: 200 })
        }
      }

      // ===== AI对话对话框 =====
      AIChatDialog({ showDialog: $showAIChat })

      // ===== 提示文字 =====
      Text('点击楼梯上二楼，点击沙发休息，点击地板移动')
        .fontSize(11)
        .fontColor('#8D6E63')
        .opacity(0.6)
        .position({ x: 70, y: 950 })

    }
    .width('100%')
    .height('100%')
  }
}