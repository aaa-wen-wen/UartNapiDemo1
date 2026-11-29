import router from '@ohos.router';
import { CatAnimation, CatState } from '../components/CatAnimation';
import { AIChatDialog, AIChatButton } from '../components/AIChatDialog';

interface Footprint {
  id: number;
  x: number;
  y: number;
  opacity: number;
}

@Entry
@Component
struct SecondFloor {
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
  @State isOnBed: boolean = false;
  // AI对话相关状态
  @State showAIChat: boolean = false;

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

  moveCat(targetX: number, targetY: number): void {
    if (this.isMoving && !this.isDragging) return;
    
    if (!this.isDragging) {
      this.isMoving = true;
      this.catState = CatState.HAPPY;
      this.isOnBed = false;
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
      
      const duration: number = 400;
      const steps: number = 15;
      const stepDuration: number = duration / steps;
      let currentStep: number = 0;
      
      const animateStep = (): void => {
        currentStep++;
        const progress: number = currentStep / steps;
        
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
    }
  }

  goToRoom(roomUrl: string, message: string, targetX: number, targetY: number) {
    if (this.isMoving) return;
    this.interactionMessage = message;
    this.moveCat(targetX, targetY);
    setTimeout(() => {
      router.pushUrl({ url: roomUrl });
    }, 500);
  }

  goDownstairs() {
    if (this.isMoving) return;
    this.interactionMessage = '🐱 喵~ 下楼梯回一楼！🏠';
    setTimeout(() => {
      router.back();
    }, 200);
  }

  build() {
    Stack({ alignContent: Alignment.TopStart }) {
      // ===== 空气通透雾效层（夜间静谧氛围）=====
      Column() {
        Row().width('100%').height('100%').backgroundColor('#2D2D3A').opacity(0.06)
      }
      .width('100%')
      .height('100%')

      // ===== 冷月光晕层（微弱冷月光透过窗户）=====
      Stack() {
        // 窗户处冷白月光
        Column() {
          Row().width('100%').height('100%').backgroundColor('#E3F2FD').opacity(0.08)
        }
        .width('25%')
        .height('35%')
        .position({ x: '32%', y: '2%' })
        // 整体柔和月光芒
        Column() {
          Row().width('100%').height('100%').backgroundColor('#BBDEFB').opacity(0.04)
        }
        .width('50%')
        .height('50%')
        .position({ x: '25%', y: '0%' })
      }
      .width('100%')
      .height('100%')

      // ===== 二楼背景（夜晚卧室风格 - C4D软黏土卡通渲染）=====
      Column() {
        // 墙壁层 - 温暖淡紫粉色调（哑光浅米色乳胶漆质感）
        Stack({ alignContent: Alignment.Center }) {
          // 墙壁底层
          Row().width('100%').height('42%').backgroundColor('#F5E6F5')
          // 墙壁光影层（窗外冷月光反射）
          Row().width('100%').height('42%').backgroundColor('#E8D4E8').opacity(0.4)
          // 墙壁柔和光效（室内暖光源漫反射）
          Row().width('100%').height('20%').backgroundColor('#FFF8F0').opacity(0.25).position({ x: 0, y: 0 })
          // 墙面哑光肌理（细微颗粒感）
          Row().width('100%').height('42%').backgroundColor('#FAF0FA').opacity(0.15)
        }
        // 地板层 - 浅木纹理地板
        Stack({ alignContent: Alignment.TopStart }) {
          // 地板底层（浅木色）
          Row().width('100%').height('58%').backgroundColor('#DEC9A8')
          // 地板暖色层
          Row().width('100%').height('58%').backgroundColor('#D4B896').opacity(0.5)
          // 多层木纹纹理（细微木纹）
          ForEach([0, 1, 2, 3, 4, 5, 6, 7, 8, 9], (i: number) => {
            Row().width('100%').height(2).backgroundColor('#C9B896').opacity(0.3).position({ x: 0, y: `${i * 6.4}%` })
          })
          // 木纹高光（光照反射）
          ForEach([0, 1, 2], (i: number) => {
            Row().width('100%').height(1).backgroundColor('#E8DCC8').opacity(0.35).position({ x: 0, y: `${12 + i * 22}%` })
          })
          // 地板踢脚线阴影
          Row().width('100%').height(3).backgroundColor('#8D7B6E').opacity(0.2).position({ x: 0, y: '0%' })
        }
      }
      .width('100%')
      .height('100%')

      // ===== 全屋柔和室内灯光效果（落地灯 + 电视屏幕暖光源）=====
      Stack({ alignContent: Alignment.Center }) {
        // 顶部柔和光晕（壁灯照射效果）
        Row().width('100%').height(120).backgroundColor('#FFF8E1').opacity(0.12).position({ x: 0, y: 100 })
        // 中部柔和光晕（落地灯照射效果）- 增强暖光扩散
        Row().width(160).height(140).backgroundColor('#FFECB3').opacity(0.3).position({ x: 260, y: 400 })
        Row().width(120).height(110).backgroundColor('#FFE082').opacity(0.25).position({ x: 270, y: 410 })
        Row().width(80).height(80).backgroundColor('#FFD54F').opacity(0.2).position({ x: 280, y: 420 })
        // 电视屏幕暖光投射 - 增强暖光扩散
        Row().width(200).height(120).backgroundColor('#FFF8E1').opacity(0.15).position({ x: 100, y: 530 })
        Row().width(160).height(90).backgroundColor('#FFECB3').opacity(0.12).position({ x: 110, y: 540 })
        Row().width(120).height(70).backgroundColor('#FFE082').opacity(0.1).position({ x: 120, y: 550 })
        // 整体漫反射柔光层
        Row().width('100%').height('100%').backgroundColor('#FFF8E1').opacity(0.04)
      }

      // ===== 落地灯暖光光晕层（增强投射效果）=====
      Stack() {
        // 落地灯向外扩散的暖光光晕（多层渐变）
        Row().width(200).height(180).backgroundColor('#FFF8E1').opacity(0.12).borderRadius(100).position({ x: 210, y: 310 })
        Row().width(160).height(150).backgroundColor('#FFECB3').opacity(0.15).borderRadius(80).position({ x: 220, y: 320 })
        Row().width(120).height(120).backgroundColor('#FFE082').opacity(0.2).borderRadius(60).position({ x: 230, y: 330 })
        Row().width(80).height(80).backgroundColor('#FFD54F').opacity(0.25).borderRadius(40).position({ x: 240, y: 340 })
        // 落地灯附近墙面光影
        Row().width(50).height(100).backgroundColor('#FFF8E1').opacity(0.1).borderRadius(25).position({ x: 295, y: 250 })
      }
      .width('100%')
      .height('100%')

      // ===== 电视屏幕暖光光晕层（增强扩散效果）=====
      Stack() {
        // 电视屏幕向外扩散的暖光（多层渐变）
        Row().width(180).height(140).backgroundColor('#FFF8E1').opacity(0.1).borderRadius(90).position({ x: 90, y: 580 })
        Row().width(140).height(110).backgroundColor('#FFECB3').opacity(0.12).borderRadius(70).position({ x: 100, y: 585 })
        Row().width(100).height(80).backgroundColor('#FFE082').opacity(0.15).borderRadius(50).position({ x: 110, y: 590 })
        // 电视柜区域暖光反射
        Row().width(180).height(40).backgroundColor('#FFF8E1').opacity(0.08).borderRadius(20).position({ x: 90, y: 730 })
      }
      .width('100%')
      .height('100%')

      // ===== 墙角和家具底部渐变阴影层 ======
      Stack() {
        // 墙角阴影（左上）
        Row().width(80).height(120).backgroundColor('#000000').opacity(0.04).borderRadius(40).position({ x: 0, y: 0 })
        // 墙角阴影（右上）
        Row().width(80).height(120).backgroundColor('#000000').opacity(0.04).borderRadius(40).position({ x: 380, y: 0 })
        // 沙发下方阴影
        Row().width(220).height(25).backgroundColor('#000000').opacity(0.06).borderRadius(12).position({ x: 105, y: 525 })
        // 电视柜下方阴影
        Row().width(230).height(15).backgroundColor('#000000').opacity(0.06).borderRadius(8).position({ x: 85, y: 755 })
        // 梳妆台下方阴影
        Row().width(175).height(15).backgroundColor('#000000').opacity(0.06).borderRadius(8).position({ x: 320, y: 755 })
        // 楼梯口阴影
        Row().width(60).height(200).backgroundColor('#000000').opacity(0.04).borderRadius(30).position({ x: 0, y: 300 })
      }
      .width('100%')
      .height('100%')

      // ===== 墙壁装饰（夜晚卧室风格）=====
      Stack({ alignContent: Alignment.TopStart }) {
        // 大窗户（夜晚月牙夜景 - 深蓝色星空 + 柔和弯月）
        Stack() {
          // 窗户框架阴影（软3D效果）
          Row().width(204).height(134).backgroundColor('#5D4037').opacity(0.25).borderRadius(16).position({ x: 2, y: 3 })
          Row().width(202).height(132).backgroundColor('#6D4C41').opacity(0.2).borderRadius(14).position({ x: 1, y: 2 })
          // 窗户框架（浅木色）
          Row().width(200).height(130).backgroundColor('#A1887F').borderRadius(12)
          // 木纹纹理
          Row().width(196).height(2).backgroundColor('#8D6E63').opacity(0.5).position({ x: 2, y: 3 })
          Row().width(196).height(2).backgroundColor('#BCAAA4').opacity(0.3).position({ x: 2, y: 120 })
          
          // 四格玻璃（夜晚深蓝色星空天空）
          Stack({ alignContent: Alignment.Center }) {
            // 玻璃底层（深邃夜空蓝）
            Row().width(90).height(108).backgroundColor('#0D1B3E').borderRadius(6).position({ x: 6, y: 11 })
            // 星空渐变层
            Row().width(90).height(108).backgroundColor('#1A237E').opacity(0.6).borderRadius(6).position({ x: 6, y: 11 })
            // 星星装饰（闪烁效果）
            Circle().width(4).height(4).fill('#FFFFFF').opacity(0.9).position({ x: 20, y: 35 })
            Circle().width(3).height(3).fill('#FFF9C4').opacity(0.95).position({ x: 22, y: 37 })
            Circle().width(2).height(2).fill('#FFFFFF').opacity(0.7).position({ x: 55, y: 25 })
            Circle().width(2).height(2).fill('#FFFFFF').opacity(0.8).position({ x: 70, y: 55 })
            Circle().width(3).height(3).fill('#FFF9C4').opacity(0.85).position({ x: 35, y: 65 })
            Circle().width(2).height(2).fill('#FFFFFF').opacity(0.6).position({ x: 15, y: 80 })
            Circle().width(2).height(2).fill('#FFFFFF').opacity(0.5).position({ x: 75, y: 85 })
            // 玻璃反光（通透光泽）
            Row().width(20).height(50).backgroundColor('#FFFFFF').opacity(0.08).borderRadius(50).position({ x: 60, y: 20 })
          }
          Stack({ alignContent: Alignment.Center }) {
            // 玻璃底层（深邃夜空蓝）
            Row().width(90).height(108).backgroundColor('#0D1B3E').borderRadius(6).position({ x: 104, y: 11 })
            // 星空渐变层
            Row().width(90).height(108).backgroundColor('#1A237E').opacity(0.5).borderRadius(6).position({ x: 104, y: 11 })
            // 弯月（柔和金黄色）
            Row().width(28).height(28).backgroundColor('#FFF8E1').borderRadius(14).position({ x: 58, y: 22 })
            Row().width(24).height(24).backgroundColor('#0D1B3E').borderRadius(12).position({ x: 64, y: 18 })
            // 月光光晕
            Row().width(35).height(35).backgroundColor('#FFF9C4').opacity(0.15).borderRadius(50).position({ x: 52, y: 18 })
            // 星星装饰
            Circle().width(2).height(2).fill('#FFFFFF').opacity(0.8).position({ x: 25, y: 40 })
            Circle().width(3).height(3).fill('#FFF9C4').opacity(0.9).position({ x: 27, y: 42 })
            Circle().width(2).height(2).fill('#FFFFFF').opacity(0.6).position({ x: 45, y: 70 })
            Circle().width(3).height(3).fill('#FFFFFF').opacity(0.7).position({ x: 15, y: 60 })
            Circle().width(2).height(2).fill('#FFF9C4').opacity(0.8).position({ x: 80, y: 90 })
            // 玻璃反光（通透光泽）
            Row().width(15).height(40).backgroundColor('#FFFFFF').opacity(0.1).borderRadius(50).position({ x: 110, y: 25 })
          }
          
          // 窗格分割线（圆润木框）
          Row().width(86).height(3).backgroundColor('#8D6E63').opacity(0.8).borderRadius(1).position({ x: 8, y: 43 })
          Row().width(86).height(3).backgroundColor('#8D6E63').opacity(0.8).borderRadius(1).position({ x: 8, y: 76 })
          Row().width(3).height(108).backgroundColor('#8D6E63').position({ x: 50, y: 11 })
          Row().width(86).height(3).backgroundColor('#8D6E63').opacity(0.8).borderRadius(1).position({ x: 106, y: 43 })
          Row().width(86).height(3).backgroundColor('#8D6E63').opacity(0.8).borderRadius(1).position({ x: 106, y: 76 })
          Row().width(3).height(108).backgroundColor('#8D6E63').position({ x: 152, y: 11 })
          
          // 窗台（圆润木质）
          Row().width(212).height(12).backgroundColor('#8D6E63').borderRadius(4).position({ x: -6, y: 124 })
          Row().width(200).height(4).backgroundColor('#A1887F').opacity(0.5).position({ x: 0, y: 125 })
          Row().width(210).height(2).backgroundColor('#BCAAA4').opacity(0.3).position({ x: 1, y: 128 })
          
          // 窗台上的小盆栽（多肉植物）
          Stack() {
            // 花盆阴影
            Row().width(22).height(16).backgroundColor('#5D4037').opacity(0.15).borderRadius({ bottomLeft: 5, bottomRight: 5 }).position({ x: 2, y: 2 })
            // 花盆
            Row().width(20).height(14).backgroundColor('#E8C5D8').borderRadius({ bottomLeft: 4, bottomRight: 4 })
            // 花盆高光
            Row().width(16).height(2).backgroundColor('#F5D6E6').opacity(0.5).position({ x: 2, y: 4 })
            // 土壤
            Row().width(16).height(4).backgroundColor('#8D6E63').borderRadius({ bottomLeft: 3, bottomRight: 3 }).position({ x: 2, y: 8 })
            // 多肉植物（手绘风格）
            Text('🪴').fontSize(14).position({ x: 2, y: -10 })
          }
          .position({ x: 18, y: 113 })
        }
        .position({ x: 155, y: 8 })

        // 左侧窗帘（马卡龙粉紫色 + 布艺褶皱）
        Stack() {
          // 窗帘阴影
          Row().width(34).height(147).backgroundColor('#5D4037').opacity(0.15).borderRadius({ bottomLeft: 10 }).position({ x: 2, y: 2 })
          // 窗帘主体
          Row().width(32).height(145).backgroundColor('#E8C5D8').borderRadius({ bottomLeft: 10 })
          // 布艺褶皱纹理
          ForEach([0, 1, 2, 3, 4], (i: number) => {
            Row().width(28).height(3).backgroundColor('#D4A5C9').opacity(0.4).position({ x: 2, y: 8 + i * 28 })
          })
          // 窗帘高光
          Row().width(4).height(140).backgroundColor('#F5D6E6').opacity(0.3).position({ x: 2, y: 3 })
        }
        .position({ x: 120, y: 3 })

        // 右侧窗帘（马卡龙粉紫色 + 布艺褶皱）
        Stack() {
          // 窗帘阴影
          Row().width(34).height(147).backgroundColor('#5D4037').opacity(0.15).borderRadius({ bottomRight: 10 }).position({ x: 0, y: 2 })
          // 窗帘主体
          Row().width(32).height(145).backgroundColor('#E8C5D8').borderRadius({ bottomRight: 10 })
          // 布艺褶皱纹理
          ForEach([0, 1, 2, 3, 4], (i: number) => {
            Row().width(28).height(3).backgroundColor('#D4A5C9').opacity(0.4).position({ x: 2, y: 8 + i * 28 })
          })
          // 窗帘高光
          Row().width(4).height(140).backgroundColor('#F5D6E6').opacity(0.3).position({ x: 26, y: 3 })
        }
        .position({ x: 352, y: 3 })

        // 挂画（左侧 - 柔和水彩风格）
        Stack() {
          // 画框阴影
          Row().width(57).height(50).backgroundColor('#5D4037').opacity(0.2).borderRadius(8).position({ x: 2, y: 2 })
          // 画框
          Row().width(55).height(48).backgroundColor('#A1887F').borderRadius(6)
          // 木纹纹理
          Row().width(51).height(2).backgroundColor('#8D6E63').opacity(0.4).position({ x: 2, y: 2 })
          // 画布
          Stack({ alignContent: Alignment.Center }) {
            Row().width(46).height(38).backgroundColor('#FFEBEE').opacity(0.9).position({ x: 4, y: 5 })
            // 水彩质感效果
            Row().width(42).height(34).backgroundColor('#F8BBD9').opacity(0.2).position({ x: 6, y: 7 })
          }
          Text('🌸').fontSize(24).position({ x: 11, y: 6 })
        }
        .position({ x: 10, y: 55 })

        // 时钟（圆角半透磨砂玻璃 - 小巧圆润）
        Stack() {
          // 时钟阴影
          Circle().width(52).height(52).fill('#5D4037').opacity(0.12).position({ x: 2, y: 3 })
          // 时钟主体（半透磨砂玻璃）
          Circle().width(50).height(50).fill('rgba(255, 253, 231, 0.55)')
          Circle().width(50).height(50).border({ width: 2, color: 'rgba(255, 236, 179, 0.6)' })
          // 磨砂效果层
          Circle().width(46).height(46).fill('rgba(255, 255, 255, 0.15)').position({ x: 2, y: 2 })
          // 表盘（柔和）
          Circle().width(42).height(42).fill('#FFFDE7').position({ x: 4, y: 4 })
          // 表盘高光
          Circle().width(38).height(38).fill('#FFFFFF').opacity(0.25).position({ x: 6, y: 6 })
          // 时钟图标
          Text('🕐').fontSize(22).position({ x: 13, y: 8 })
        }
        .position({ x: 370, y: 55 })

        // 星空装饰（夜晚氛围）
        Stack({ alignContent: Alignment.TopStart }) {
          ForEach([0, 1, 2, 3, 4, 5, 6], (i: number) => {
            Text('✨').fontSize(8 + Math.random() * 6).opacity(0.5 + Math.random() * 0.4)
              .position({ x: 200 + Math.random() * 100, y: 20 + Math.random() * 50 })
          })
        }

        // 蝴蝶装饰（柔和粉色调）
        Text('🦋').fontSize(18).opacity(0.8).position({ x: 80, y: 150 })
        Text('🦋').fontSize(16).opacity(0.7).position({ x: 280, y: 130 })

        // 壁灯（左侧 - 温暖黄光效果）
        Stack() {
          // 灯光光晕
          Circle().width(35).height(35).fill('#FFF8E1').opacity(0.4).position({ x: -10, y: -15 })
          // 底座
          Row().width(15).height(8).backgroundColor('#795548').borderRadius(4).position({ x: -3, y: -3 })
          // 灯杆
          Row().width(8).height(25).backgroundColor('#FFB74D').borderRadius(4)
          // 灯杆高光
          Row().width(3).height(23).backgroundColor('#FFE082').opacity(0.5).position({ x: 1, y: 1 })
          // 灯光点
          Circle().width(4).height(4).fill('#FFEB3B').position({ x: 2, y: 20 })
        }
        .position({ x: 3, y: 130 })

        // 壁灯（右侧 - 温暖黄光效果）
        Stack() {
          // 灯光光晕
          Circle().width(35).height(35).fill('#FFF8E1').opacity(0.4).position({ x: -10, y: -15 })
          // 底座
          Row().width(15).height(8).backgroundColor('#795548').borderRadius(4).position({ x: -3, y: -3 })
          // 灯杆
          Row().width(8).height(25).backgroundColor('#FFB74D').borderRadius(4)
          // 灯杆高光
          Row().width(3).height(23).backgroundColor('#FFE082').opacity(0.5).position({ x: 1, y: 1 })
          // 灯光点
          Circle().width(4).height(4).fill('#FFEB3B').position({ x: 2, y: 20 })
        }
        .position({ x: 368, y: 130 })
      }

      // ===== 楼梯（下楼，与一楼位置对应 - 光影立体感）=====
      Stack({ alignContent: Alignment.Center }) {
        // 楼梯阴影（加深）
        ForEach([0, 1, 2, 3, 4, 5], (i: number) => {
          Row().width(74 - i * 8).height(18).backgroundColor('#5D4037').opacity(0.28).position({ x: 12 + i * 8, y: 184 - i * 14 })
        })
        // 楼梯台阶（木纹质感 + 光影）
        ForEach([0, 1, 2, 3, 4, 5], (i: number) => {
          // 台阶主体
          Row().width(70 - i * 8).height(14).backgroundColor('#A1887F').position({ x: 15 + i * 8, y: 180 - i * 14 })
          // 台阶木纹纹理
          Row().width(66 - i * 8).height(1).backgroundColor('#8D6E63').opacity(0.5).position({ x: 17 + i * 8, y: 182 - i * 14 })
          Row().width(64 - i * 8).height(1).backgroundColor('#BCAAA4').opacity(0.3).position({ x: 18 + i * 8, y: 185 - i * 14 })
          // 台阶边缘高光
          Row().width(68 - i * 8).height(2).backgroundColor('#C4B5A5').opacity(0.5).position({ x: 16 + i * 8, y: 180 - i * 14 })
          // 台阶侧面阴影
          Row().width(2).height(12).backgroundColor('#795548').opacity(0.4).position({ x: 83 - i * 8, y: 181 - i * 14 })
        })
        // 扶手（木质 + 光影）
        Row().width(8).height(86).backgroundColor('#6D4C41').position({ x: 84, y: 94 })
        // 扶手高光
        Row().width(3).height(82).backgroundColor('#8D6E63').opacity(0.5).position({ x: 86, y: 95 })
        // 扶手侧面阴影
        Row().width(2).height(82).backgroundColor('#5D4037').opacity(0.4).position({ x: 91, y: 95 })
        // 扶手顶部（横栏）
        Row().width(72).height(8).backgroundColor('#6D4C41').position({ x: 14, y: 94 })
        // 顶部高光
        Row().width(68).height(2).backgroundColor('#8D6E63').opacity(0.5).position({ x: 16, y: 95 })
        // 顶层平台
        Row().width(42).height(16).backgroundColor('#A1887F').position({ x: 56, y: 88 })
        // 平台木纹
        Row().width(38).height(1).backgroundColor('#8D6E63').opacity(0.5).position({ x: 58, y: 91 })
        Row().width(36).height(1).backgroundColor('#BCAAA4').opacity(0.3).position({ x: 59, y: 94 })
        // 平台边缘高光
        Row().width(40).height(2).backgroundColor('#C4B5A5').opacity(0.5).position({ x: 57, y: 88 })
        // 下楼按钮（圆角半透磨砂玻璃 - 夜间温暖色调）
        Stack({ alignContent: Alignment.Center }) {
          // 按钮阴影
          Row().width(62).height(42).backgroundColor('#5D4037').opacity(0.15).borderRadius(14).position({ x: 2, y: 4 })
          // 按钮主体（半透磨砂玻璃）
          Row().width(60).height(40).backgroundColor('rgba(239, 154, 154, 0.4)').borderRadius(12)
          Row().width(60).height(40).border({ width: 2, color: 'rgba(255, 183, 197, 0.5)' })
          // 磨砂效果层
          Row().width(56).height(36).backgroundColor('rgba(255, 255, 255, 0.1)').borderRadius(10)
          // 按钮高光
          Row().width(50).height(4).backgroundColor('#FFFFFF').opacity(0.3).borderRadius(2).position({ x: 5, y: 4 })
          // 按钮文字
          Text('🔽').fontSize(16).position({ x: 6, y: 4 })
          Text('一楼').fontSize(11).fontColor('#880E4F').position({ x: 26, y: 6 })
        }
        .position({ x: 48, y: 68 })
      }
      .width(100)
      .height(195)
      .position({ x: 0, y: 135 })
      .onClick(() => this.goDownstairs())

      // ===== 书架（更换位置，放在左侧墙）=====
      Stack() {
        // 书架阴影
        Row().width(42).height(102).backgroundColor('#5D4037').opacity(0.2).borderRadius(7).position({ x: 2, y: 2 })
        // 书架主体
        Row().width(40).height(100).backgroundColor('#A1887F').borderRadius(5)
        // 木纹纹理
        Row().width(36).height(2).backgroundColor('#8D6E63').opacity(0.4).position({ x: 2, y: 2 })
        // 层板
        Row().width(32).height(22).backgroundColor('#8D6E63').opacity(0.6).position({ x: 4, y: 5 })
        Row().width(32).height(22).backgroundColor('#8D6E63').opacity(0.6).position({ x: 4, y: 32 })
        Row().width(32).height(22).backgroundColor('#8D6E63').opacity(0.6).position({ x: 4, y: 59 })
        // 书籍
        Text('📚').fontSize(14).position({ x: 14, y: 8 })
        Text('📖').fontSize(14).position({ x: 14, y: 35 })
        Text('📕').fontSize(14).position({ x: 14, y: 62 })
      }
      .position({ x: 105, y: 165 })

      // ===== 卧室和游戏室门（向右向上移动，与一楼一致）=====
      Stack({ alignContent: Alignment.TopStart }) {
        // 卧室门（左 - 哑光木门）
        Stack({ alignContent: Alignment.Center }) {
          // 门阴影
          Row().width(69).height(164).backgroundColor('#5D4037').opacity(0.25).borderRadius(8).position({ x: 3, y: 3 })
          // 门框（深木纹）
          Row().width(16).height(160).backgroundColor('#6D4C41').position({ x: 0, y: 0 })
          Row().width(65).height(15).backgroundColor('#6D4C41').position({ x: 0, y: 0 })
          Row().width(65).height(15).backgroundColor('#6D4C41').position({ x: 0, y: 145 })
          // 门框木纹细节
          Row().width(12).height(2).backgroundColor('#5D4037').opacity(0.5).position({ x: 2, y: 10 })
          Row().width(12).height(2).backgroundColor('#5D4037').opacity(0.5).position({ x: 2, y: 140 })
          // 门板（哑光粉色木纹）
          Row().width(50).height(146).backgroundColor('#E8C5D8').borderRadius(5).position({ x: 15, y: 14 })
          // 哑光木纹纹理
          Row().width(46).height(2).backgroundColor('#D4A5C9').opacity(0.35).position({ x: 17, y: 18 })
          Row().width(46).height(1).backgroundColor('#C89BBC').opacity(0.25).position({ x: 17, y: 35 })
          Row().width(46).height(1).backgroundColor('#D4A5C9').opacity(0.25).position({ x: 17, y: 52 })
          Row().width(46).height(2).backgroundColor('#D4A5C9').opacity(0.35).position({ x: 17, y: 148 })
          // 哑光质感（无高光）
          Row().width(46).height(1).backgroundColor('#F5D6E6').opacity(0.2).position({ x: 17, y: 25 })
          // 门牌（圆角半透磨砂玻璃 - 小巧柔和）
          Stack({ alignContent: Alignment.Center }) {
            // 门牌阴影
            Row().width(48).height(32).backgroundColor('#5D4037').opacity(0.12).borderRadius(10).position({ x: 2, y: 2 })
            // 门牌主体（半透磨砂玻璃）
            Row().width(46).height(30).backgroundColor('rgba(245, 214, 230, 0.5)').borderRadius(8)
            Row().width(46).height(30).border({ width: 2, color: 'rgba(232, 197, 216, 0.6)' })
            // 磨砂效果层
            Row().width(42).height(26).backgroundColor('rgba(255, 255, 255, 0.15)').borderRadius(6).position({ x: 2, y: 2 })
            // 门牌高光
            Row().width(36).height(3).backgroundColor('#FFFFFF').opacity(0.35).borderRadius(1).position({ x: 5, y: 4 })
            Text('🛏️').fontSize(13).position({ x: 5, y: 3 })
            Text('卧室').fontSize(10).fontColor('#880E4F').position({ x: 23, y: 5 })
          }
          .position({ x: 14, y: 56 })
        }
        .width(65)
        .height(160)
        .position({ x: 210, y: 170 })
        .onClick(() => this.goToRoom('pages/Bedroom', '喵~ 去卧室睡觉！💤', 230, 250))

        // 游戏室门（右，与卧室门并排 - 透明玻璃门）
        Stack({ alignContent: Alignment.Center }) {
          // 门阴影
          Row().width(69).height(164).backgroundColor('#5D4037').opacity(0.25).borderRadius(8).position({ x: 3, y: 3 })
          // 门框（金属质感）
          Row().width(16).height(160).backgroundColor('#78909C').position({ x: 0, y: 0 })
          Row().width(65).height(15).backgroundColor('#78909C').position({ x: 0, y: 0 })
          Row().width(65).height(15).backgroundColor('#78909C').position({ x: 0, y: 145 })
          // 门框金属高光
          Row().width(4).height(156).backgroundColor('#90A4AE').opacity(0.5).position({ x: 2, y: 2 })
          Row().width(60).height(3).backgroundColor('#90A4AE').opacity(0.4).position({ x: 2, y: 2 })
          // 玻璃门板（半透明玻璃效果）
          Row().width(50).height(146).backgroundColor('#E1F5FE').opacity(0.55).borderRadius(5).position({ x: 15, y: 14 })
          // 玻璃渐变层（通透光泽）
          Row().width(50).height(146).backgroundColor('#FFFFFF').opacity(0.1).borderRadius(5).position({ x: 15, y: 14 })
          // 玻璃格条
          Row().width(1).height(142).backgroundColor('#90A4AE').opacity(0.6).position({ x: 40, y: 16 })
          Row().width(46).height(1).backgroundColor('#90A4AE').opacity(0.6).position({ x: 17, y: 87 })
          // 玻璃反光效果（柔和）
          Row().width(8).height(60).backgroundColor('#FFFFFF').opacity(0.35).position({ x: 18, y: 20 })
          Row().width(60).height(2).backgroundColor('#FFFFFF').opacity(0.25).position({ x: 17, y: 25 })
          Row().width(15).height(30).backgroundColor('#FFFFFF').opacity(0.15).borderRadius(50).position({ x: 45, y: 95 })
          // 门牌（圆角半透磨砂玻璃 - 小巧柔和）
          Stack({ alignContent: Alignment.Center }) {
            // 门牌阴影
            Row().width(48).height(32).backgroundColor('#5D4037').opacity(0.1).borderRadius(10).position({ x: 2, y: 2 })
            // 门牌主体（半透磨砂玻璃）
            Row().width(46).height(30).backgroundColor('rgba(225, 245, 254, 0.5)').borderRadius(8)
            Row().width(46).height(30).border({ width: 2, color: 'rgba(179, 229, 252, 0.6)' })
            // 磨砂效果层
            Row().width(42).height(26).backgroundColor('rgba(255, 255, 255, 0.18)').borderRadius(6).position({ x: 2, y: 2 })
            // 门牌高光
            Row().width(36).height(3).backgroundColor('#FFFFFF').opacity(0.4).borderRadius(1).position({ x: 5, y: 4 })
            Text('🎮').fontSize(13).position({ x: 5, y: 3 })
            Text('游戏室').fontSize(9).fontColor('#006064').position({ x: 23, y: 5 })
          }
          .position({ x: 14, y: 56 })
        }
        .width(65)
        .height(160)
        .position({ x: 285, y: 170 })
        .onClick(() => this.goToRoom('pages/Playroom', '喵~ 去游戏室玩！🎲', 305, 250))
      }

      // ===== 大床（向后移动 - 马卡龙紫布艺质感）=====
      Stack({ alignContent: Alignment.Center }) {
        // 床阴影
        Row().width(244).height(130).backgroundColor('#5D4037').opacity(0.2).borderRadius(16).position({ x: 2, y: 5 })
        // 床头靠背
        Row().width(240).height(45).backgroundColor('#CE93D8').borderRadius({ topLeft: 15, topRight: 15 })
        // 床头木纹装饰
        Row().width(234).height(3).backgroundColor('#B39DDB').opacity(0.4).position({ x: 3, y: 8 })
        Row().width(234).height(3).backgroundColor('#B39DDB').opacity(0.3).position({ x: 3, y: 32 })
        // 床垫
        Row().width(240).height(78).backgroundColor('#D4A5C9').borderRadius({ bottomLeft: 8, bottomRight: 8 }).position({ x: 0, y: 45 })
        // 床品褶皱纹理
        ForEach([0, 1, 2], (i: number) => {
          Row().width(230).height(2).backgroundColor('#C89BBC').opacity(0.3).position({ x: 5, y: 60 + i * 20 })
        })
        // 枕头
        Row().width(76).height(55).backgroundColor('#E8C5D8').borderRadius(10).position({ x: 8, y: 53 })
        Row().width(76).height(55).backgroundColor('#E8C5D8').borderRadius(10).position({ x: 82, y: 53 })
        Row().width(76).height(55).backgroundColor('#E8C5D8').borderRadius(10).position({ x: 156, y: 53 })
        // 枕头高光
        Row().width(70).height(2).backgroundColor('#F5D6E6').opacity(0.5).position({ x: 11, y: 60 })
        Row().width(70).height(2).backgroundColor('#F5D6E6').opacity(0.5).position({ x: 85, y: 60 })
        Row().width(70).height(2).backgroundColor('#F5D6E6').opacity(0.5).position({ x: 159, y: 60 })
        // 床侧板
        Row().width(22).height(88).backgroundColor('#CE93D8').borderRadius({ topLeft: 12, bottomLeft: 8 }).position({ x: -5, y: 45 })
        Row().width(22).height(88).backgroundColor('#CE93D8').borderRadius({ topRight: 12, bottomRight: 8 }).position({ x: 240, y: 45 })
        Text('🛏️').fontSize(22).position({ x: 30, y: 58 })
        Text('👑').fontSize(18).position({ x: 106, y: 62 })
        Text('🛏️').fontSize(22).position({ x: 176, y: 58 })
      }
      .position({ x: 60, y: 380 })
      .onClick(() => {
        if (!this.isMoving && !this.isOnBed) {
          this.moveCat(180, 455);
          setTimeout(() => {
            this.isOnBed = true;
            this.catState = CatState.SLEEPY;
            this.interactionMessage = '喵~ 床好软好舒服！💤';
            setTimeout(() => {
              this.interactionMessage = '';
            }, 3000);
          }, 450);
        } else if (this.isOnBed) {
          this.interactionMessage = '喵~ 别打扰我睡觉！😾';
          setTimeout(() => {
            this.interactionMessage = '';
          }, 2000);
        }
      })

      // ===== 地毯（床下方 - 马卡龙色系）=====
      Stack() {
        // 地毯阴影
        Ellipse().width(224).height(134).fill('#5D4037').opacity(0.15).position({ x: 2, y: 2 })
        // 地毯主体
        Ellipse().width(220).height(130).fill('#E8C5D8').opacity(0.6)
        Ellipse().width(185).height(100).fill('#D4A5C9').opacity(0.4)
        Ellipse().width(155).height(70).fill('#C89BBC').opacity(0.3)
        // 同心圆纹理
        Ellipse().width(120).height(50).fill('#CE93D8').opacity(0.2)
        Ellipse().width(80).height(35).fill('#D4A5C9').opacity(0.25)
      }
      .position({ x: 60, y: 620 })

      // ===== 复古老式电视机（实木纹理 + 暖光屏幕）=====
      Stack({ alignContent: Alignment.Center }) {
        // 电视阴影（多层渐变软阴影）
        Row().width(212).height(132).backgroundColor('#5D4037').opacity(0.2).borderRadius(16).position({ x: 3, y: 4 })
        Row().width(210).height(130).backgroundColor('#6D4C41').opacity(0.15).borderRadius(14).position({ x: 2, y: 3 })
        // 电视外壳（复古米白 + 实木纹理）
        Row().width(206).height(126).backgroundColor('#E8D4C4').borderRadius(12)
        // 外壳边缘装饰线（实木质感）
        Row().width(202).height(2).backgroundColor('#D4C4B4').opacity(0.6).position({ x: 2, y: 3 })
        Row().width(202).height(2).backgroundColor('#D4C4B4').opacity(0.6).position({ x: 2, y: 119 })
        Row().width(2).height(120).backgroundColor('#D4C4B4').opacity(0.4).position({ x: 2, y: 3 })
        Row().width(2).height(120).backgroundColor('#D4C4B4').opacity(0.4).position({ x: 200, y: 3 })
        // 屏幕边框（深棕色实木）
        Row().width(192).height(118).backgroundColor('#5D4037').borderRadius(8).position({ x: 7, y: 5 })
        // 屏幕（夜晚感 - 深蓝夜空色）
        Row().width(184).height(110).backgroundColor('#1A237E').borderRadius(6).position({ x: 11, y: 9 })
        // 屏幕暖光效果（电视屏幕投射暖光）
        Row().width(184).height(110).backgroundColor('#FFF8E1').opacity(0.08).borderRadius(6).position({ x: 11, y: 9 })
        // 屏幕扫描线效果（复古电视感）
        ForEach([0, 1, 2, 3, 4, 5, 6, 7, 8, 9], (i: number) => {
          Row().width(178).height(1).backgroundColor('#000000').opacity(0.12).position({ x: 14, y: 14 + i * 10 })
        })
        // 屏幕反光（柔和光泽）
        Row().width(90).height(45).backgroundColor('#FFFFFF').opacity(0.06).borderRadius(50).position({ x: 95, y: 18 })
        Row().width(40).height(20).backgroundColor('#FFFFFF').opacity(0.08).borderRadius(50).position({ x: 25, y: 25 })
        // 屏幕上的星星和月亮
        Circle().width(3).height(3).fill('#FFFFFF').opacity(0.9).position({ x: 40, y: 35 })
        Circle().width(2).height(2).fill('#FFF9C4').opacity(0.95).position({ x: 42, y: 37 })
        Circle().width(3).height(3).fill('#FFFFFF').opacity(0.8).position({ x: 90, y: 50 })
        Circle().width(2).height(2).fill('#FFFFFF').opacity(0.7).position({ x: 140, y: 40 })
        Circle().width(2).height(2).fill('#FFFFFF').opacity(0.6).position({ x: 70, y: 80 })
        Circle().width(2).height(2).fill('#FFF9C4').opacity(0.85).position({ x: 160, y: 70 })
        // 复古按钮面板（实木质感）
        Row().width(182).height(13).backgroundColor('#8B7355').borderRadius(4).position({ x: 12, y: 118 })
        Row().width(178).height(2).backgroundColor('#A68B5B').opacity(0.4).position({ x: 14, y: 120 })
        // 复古旋钮（黄铜金属质感）
        Circle().width(11).height(11).fill('#CD853F').position({ x: 25, y: 119 })
        Circle().width(9).height(9).fill('#DEB887').opacity(0.65).position({ x: 26, y: 120 })
        Circle().width(3).height(3).fill('#FFE4B5').opacity(0.7).position({ x: 28, y: 122 })
        Circle().width(11).height(11).fill('#CD853F').position({ x: 45, y: 119 })
        Circle().width(9).height(9).fill('#DEB887').opacity(0.65).position({ x: 46, y: 120 })
        Circle().width(3).height(3).fill('#FFE4B5').opacity(0.7).position({ x: 48, y: 122 })
        // 电视图标
        Text('📺').fontSize(48).opacity(0.8).position({ x: 75, y: 30 })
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

      // ===== 原木电视柜（复古风格 - 实木纹理）=====
      Stack() {
        // 电视柜阴影（多层渐变软阴影）
        Row().width(226).height(44).backgroundColor('#5D4037').opacity(0.2).borderRadius(12).position({ x: 3, y: 4 })
        Row().width(224).height(42).backgroundColor('#6D4C41').opacity(0.15).borderRadius(10).position({ x: 2, y: 3 })
        // 电视柜主体（原木色 + 多层实木纹理）
        Row().width(220).height(40).backgroundColor('#C4A77D').borderRadius(8)
        // 多层木纹纹理（细腻木纹）
        Row().width(216).height(2).backgroundColor('#A68B5B').opacity(0.55).position({ x: 2, y: 4 })
        Row().width(212).height(1).backgroundColor('#B8956E').opacity(0.45).position({ x: 4, y: 10 })
        Row().width(208).height(1).backgroundColor('#A68B5B').opacity(0.35).position({ x: 6, y: 16 })
        Row().width(205).height(1).backgroundColor('#B8956E').opacity(0.4).position({ x: 8, y: 22 })
        Row().width(202).height(1).backgroundColor('#A68B5B').opacity(0.3).position({ x: 10, y: 28 })
        Row().width(216).height(2).backgroundColor('#8B7355').opacity(0.45).position({ x: 2, y: 34 })
        // 台面高光（木质光泽）
        Row().width(200).height(2).backgroundColor('#D4B896').opacity(0.4).position({ x: 10, y: 5 })
        // 抽屉（复古木纹 + 立体感）
        Row().width(66).height(31).backgroundColor('#B8956E').borderRadius(6).position({ x: 5, y: 5 })
        Row().width(66).height(31).backgroundColor('#B8956E').borderRadius(6).position({ x: 77, y: 5 })
        Row().width(66).height(31).backgroundColor('#B8956E').borderRadius(6).position({ x: 149, y: 5 })
        // 抽屉木纹细节
        Row().width(62).height(1).backgroundColor('#C4A77D').opacity(0.65).position({ x: 7, y: 10 })
        Row().width(62).height(1).backgroundColor('#C4A77D').opacity(0.65).position({ x: 79, y: 10 })
        Row().width(62).height(1).backgroundColor('#C4A77D').opacity(0.65).position({ x: 151, y: 10 })
        Row().width(62).height(1).backgroundColor('#C4A77D').opacity(0.65).position({ x: 7, y: 22 })
        Row().width(62).height(1).backgroundColor('#C4A77D').opacity(0.65).position({ x: 79, y: 22 })
        Row().width(62).height(1).backgroundColor('#C4A77D').opacity(0.65).position({ x: 151, y: 22 })
        // 抽屉高光
        Row().width(60).height(2).backgroundColor('#D4C4B4').opacity(0.35).position({ x: 8, y: 6 })
        Row().width(60).height(2).backgroundColor('#D4C4B4').opacity(0.35).position({ x: 80, y: 6 })
        Row().width(60).height(2).backgroundColor('#D4C4B4').opacity(0.35).position({ x: 152, y: 6 })
        // 复古铜质把手（黄铜金属质感）
        Row().width(9).height(13).backgroundColor('#CD853F').borderRadius(5).position({ x: 34, y: 12 })
        Row().width(9).height(13).backgroundColor('#CD853F').borderRadius(5).position({ x: 106, y: 12 })
        Row().width(9).height(13).backgroundColor('#CD853F').borderRadius(5).position({ x: 178, y: 12 })
        // 把手高光（复古金属质感）
        Row().width(4).height(9).backgroundColor('#DEB887').opacity(0.75).position({ x: 36, y: 13 })
        Row().width(4).height(9).backgroundColor('#DEB887').opacity(0.75).position({ x: 108, y: 13 })
        Row().width(4).height(9).backgroundColor('#DEB887').opacity(0.75).position({ x: 180, y: 13 })
        Row().width(3).height(3).backgroundColor('#FFE4B5').opacity(0.6).position({ x: 37, y: 14 })
        Row().width(3).height(3).backgroundColor('#FFE4B5').opacity(0.6).position({ x: 109, y: 14 })
        Row().width(3).height(3).backgroundColor('#FFE4B5').opacity(0.6).position({ x: 181, y: 14 })
        // 柜腿（复古木纹 + 立体感）
        Row().width(13).height(9).backgroundColor('#8B7355').borderRadius(4).position({ x: 14, y: 38 })
        Row().width(13).height(9).backgroundColor('#8B7355').borderRadius(4).position({ x: 194, y: 38 })
        // 柜腿木纹
        Row().width(9).height(7).backgroundColor('#A68B5B').opacity(0.4).borderRadius(3).position({ x: 16, y: 39 })
        Row().width(9).height(7).backgroundColor('#A68B5B').opacity(0.4).borderRadius(3).position({ x: 196, y: 39 })
      }
      .position({ x: 80, y: 720 })

      // ===== 紫色布艺沙发（柔软布料褶皱 + 立体毛绒质感）=====
      Stack({ alignContent: Alignment.TopStart }) {
        // 沙发阴影（多层渐变软阴影）
        Row().width(205).height(85).backgroundColor('#5D4037').opacity(0.15).borderRadius({ topLeft: 22, topRight: 22, bottomLeft: 14, bottomRight: 14 }).position({ x: 4, y: 6 })
        Row().width(202).height(82).backgroundColor('#6D4C41').opacity(0.1).borderRadius({ topLeft: 20, topRight: 20, bottomLeft: 12, bottomRight: 12 }).position({ x: 3, y: 5 })
        // 沙发底座
        Row().width(200).height(78).backgroundColor('#9575CD').borderRadius({ topLeft: 20, topRight: 20, bottomLeft: 12, bottomRight: 12 }).position({ x: 0, y: 0 })
        // 沙发布料纹理（多层细腻褶皱）
        ForEach([0, 1, 2, 3, 4, 5, 6], (i: number) => {
          Row().width(185).height(1).backgroundColor('#7E57C2').opacity(0.3 - i * 0.03).position({ x: 8, y: 6 + i * 10 })
        })
        // 沙发坐垫（柔软立体）
        Row().width(185).height(52).backgroundColor('#B39DDB').borderRadius({ topLeft: 14, topRight: 14, bottomLeft: 10, bottomRight: 10 }).position({ x: 8, y: 14 })
        // 坐垫布料褶皱纹理（更细腻）
        ForEach([0, 1, 2, 3, 4], (i: number) => {
          Row().width(170).height(1).backgroundColor('#9575CD').opacity(0.45 - i * 0.08).position({ x: 15, y: 20 + i * 12 })
        })
        // 坐垫高光（柔和布艺光泽）
        Row().width(120).height(2).backgroundColor('#E1BEE7').opacity(0.5).position({ x: 22, y: 17 })
        Row().width(80).height(1).backgroundColor('#FFFFFF').opacity(0.25).position({ x: 40, y: 19 })
        // 沙发靠背（圆润立体）
        Row().width(200).height(38).backgroundColor('#CE93D8').borderRadius({ topLeft: 20, topRight: 20 }).position({ x: 0, y: -20 })
        // 靠背布料褶皱（柔软质感）
        ForEach([0, 1, 2, 3], (i: number) => {
          Row().width(185).height(1).backgroundColor('#AB47BC').opacity(0.35 - i * 0.07).position({ x: 8, y: -16 + i * 9 })
        })
        // 靠背高光（布艺柔和光泽）
        Row().width(140).height(2).backgroundColor('#E1BEE7').opacity(0.45).position({ x: 22, y: -18 })
        Row().width(100).height(1).backgroundColor('#FFFFFF').opacity(0.2).position({ x: 40, y: -16 })
        // 沙发扶手（左 - 圆润立体）
        Row().width(20).height(68).backgroundColor('#CE93D8').borderRadius({ topLeft: 12, bottomLeft: 10 }).position({ x: -10, y: -10 })
        Row().width(16).height(62).backgroundColor('#E8C5D8').opacity(0.45).borderRadius(8).position({ x: -6, y: -7 })
        Row().width(4).height(55).backgroundColor('#F5D6E6').opacity(0.3).position({ x: -4, y: -4 })
        // 沙发扶手（右 - 圆润立体）
        Row().width(20).height(68).backgroundColor('#CE93D8').borderRadius({ topRight: 12, bottomRight: 10 }).position({ x: 195, y: -10 })
        Row().width(16).height(62).backgroundColor('#E8C5D8').opacity(0.45).borderRadius(8).position({ x: 196, y: -7 })
        Row().width(4).height(55).backgroundColor('#F5D6E6').opacity(0.3).position({ x: 206, y: -4 })

        // ===== 沙发内小摆件（立体毛绒质感） =====
        // 靠垫（小猫形状 - 立体毛绒）
        Stack() {
          // 阴影
          Row().width(32).height(28).backgroundColor('#5D4037').opacity(0.15).borderRadius(10).position({ x: 2, y: 3 })
          // 主体
          Row().width(30).height(26).backgroundColor('#FFCC80').borderRadius(9)
          // 毛绒纹理
          Row().width(28).height(1).backgroundColor('#FFE0B2').opacity(0.6).position({ x: 1, y: 6 })
          Row().width(28).height(1).backgroundColor('#FFE0B2').opacity(0.5).position({ x: 1, y: 12 })
          Row().width(28).height(1).backgroundColor('#FFE0B2').opacity(0.4).position({ x: 1, y: 18 })
          // 高光
          Row().width(24).height(2).backgroundColor('#FFF8E1').opacity(0.5).position({ x: 3, y: 4 })
          Text('🐱').fontSize(16).position({ x: 5, y: 3 })
        }
        .position({ x: 28, y: 6 })

        // 书籍摆件（立体书堆）
        Stack() {
          // 阴影
          Row().width(24).height(20).backgroundColor('#5D4037').opacity(0.12).borderRadius(3).position({ x: 2, y: 3 })
          // 书本1
          Row().width(22).height(18).backgroundColor('#EF9A9A').borderRadius(2).position({ x: 0, y: 4 })
          Row().width(20).height(1).backgroundColor('#FFCDD2').opacity(0.5).position({ x: 1, y: 8 })
          // 书本2
          Row().width(20).height(16).backgroundColor('#F48FB1').borderRadius(2).position({ x: 2, y: 6 })
          Row().width(18).height(1).backgroundColor('#F8BBD9').opacity(0.5).position({ x: 3, y: 12 })
          // 书本3
          Row().width(18).height(14).backgroundColor('#CE93D8').borderRadius(2).position({ x: 4, y: 8 })
          Row().width(16).height(1).backgroundColor('#E1BEE7').opacity(0.5).position({ x: 5, y: 14 })
        }
        .position({ x: 62, y: 20 })

        // 装饰小熊（立体毛绒）
        Stack() {
          // 身体阴影
          Row().width(22).height(26).backgroundColor('#5D4037').opacity(0.12).borderRadius(11).position({ x: 2, y: 3 })
          // 身体
          Row().width(20).height(24).backgroundColor('#BCAAA4').borderRadius(10)
          // 毛绒纹理
          Row().width(18).height(1).backgroundColor('#D7CCC8').opacity(0.6).position({ x: 1, y: 8 })
          Row().width(18).height(1).backgroundColor('#D7CCC8').opacity(0.5).position({ x: 1, y: 16 })
          // 头部
          Row().width(16).height(16).backgroundColor('#BCAAA4').borderRadius(8).position({ x: 2, y: -8 })
          // 头部高光
          Row().width(12).height(2).backgroundColor('#D7CCC8').opacity(0.5).position({ x: 4, y: -6 })
          Text('🧸').fontSize(12).position({ x: 3, y: -7 })
        }
        .position({ x: 115, y: 8 })

        // 毛线球（立体毛绒）
        Stack() {
          // 阴影
          Circle().width(20).height(20).fill('#5D4037').opacity(0.1).position({ x: 2, y: 3 })
          // 毛线球主体（多层渐变）
          Circle().width(18).height(18).fill('#FFAB91').opacity(0.9)
          Circle().width(16).height(16).fill('#FF8A65').opacity(0.7)
          Circle().width(12).height(12).fill('#FF7043').opacity(0.5)
          // 毛绒纹理
          Row().width(14).height(1).backgroundColor('#FFCCBC').opacity(0.6).position({ x: 2, y: 6 })
          Row().width(10).height(1).backgroundColor('#FFCCBC').opacity(0.5).position({ x: 4, y: 10 })
          // 高光
          Circle().width(6).height(6).fill('#FFE0B2').opacity(0.5).position({ x: 4, y: 4 })
          Text('🧶').fontSize(10).position({ x: 3, y: 3 })
        }
        .position({ x: 150, y: 16 })
      }
      .position({ x: 110, y: 450 })

      // ===== 装饰物品（精致手绘纹理）=====
      Stack({ alignContent: Alignment.TopStart }) {
        // 落地灯（向右移 - 温暖黄光效果）
        Stack() {
          // 灯光光晕
          Circle().width(60).height(60).fill('#FFF8E1').opacity(0.35).position({ x: -10, y: -20 })
          Circle().width(45).height(45).fill('#FFECB3').opacity(0.4).position({ x: -2, y: -12 })
          // 灯罩阴影
          Row().width(44).height(44).backgroundColor('#5D4037').opacity(0.2).borderRadius(22).position({ x: -18, y: -36 })
          // 灯罩
          Row().width(42).height(42).backgroundColor('#FFE0B2').borderRadius(21).position({ x: -17, y: -35 })
          // 灯罩高光
          Row().width(36).height(3).backgroundColor('#FFF8E1').opacity(0.6).position({ x: -14, y: -30 })
          // 灯杆
          Row().width(8).height(130).backgroundColor('#FFB74D').position({ x: 0, y: 0 })
          Row().width(3).height(128).backgroundColor('#F57C00').opacity(0.4).position({ x: 2, y: 1 })
          // 灯座
          Row().width(40).height(10).backgroundColor('#8D6E63').borderRadius(5).position({ x: -16, y: 125 })
          Row().width(35).height(3).backgroundColor('#A1887F').opacity(0.5).position({ x: -13, y: 127 })
          Text('💡').fontSize(22).position({ x: -7, y: -26 })
        }
        .position({ x: 310, y: 390 })

        // 侧边绿植（精致手绘纹理）
        Stack() {
          // 花盆阴影
          Row().width(45).height(40).backgroundColor('#5D4037').opacity(0.2).borderRadius({ bottomLeft: 10, bottomRight: 10 }).position({ x: 3, y: 4 })
          // 花盆（手绘质感）
          Row().width(42).height(36).backgroundColor('#D4A5C9').borderRadius({ bottomLeft: 8, bottomRight: 8 })
          // 手绘纹理线条
          Row().width(38).height(2).backgroundColor('#C89BBC').opacity(0.5).position({ x: 2, y: 10 })
          Row().width(35).height(1).backgroundColor('#E8C5D8').opacity(0.4).position({ x: 4, y: 18 })
          Row().width(32).height(1).backgroundColor('#C89BBC').opacity(0.3).position({ x: 5, y: 25 })
          // 花盆口沿
          Row().width(44).height(6).backgroundColor('#C89BBC').borderRadius({ topLeft: 4, topRight: 4 }).position({ x: -1, y: -2 })
          // 土壤
          Row().width(36).height(8).backgroundColor('#8D6E63').borderRadius({ bottomLeft: 6, bottomRight: 6 }).position({ x: 3, y: 26 })
          // 植物阴影
          Circle().width(50).height(50).fill('#5D4037').opacity(0.1).position({ x: -3, y: -30 })
          // 植物（手绘风格）
          Text('🪴').fontSize(42).position({ x: 3, y: -35 })
          // 叶片手绘纹理
          Row().width(20).height(2).backgroundColor('#81C784').opacity(0.4).position({ x: 10, y: -15 })
          Row().width(15).height(2).backgroundColor('#A5D6A7').opacity(0.3).position({ x: 20, y: -20 })
        }
        .position({ x: 45, y: 700 })

        // 插花（精致手绘纹理）
        Stack() {
          // 花瓶阴影
          Row().width(35).height(65).backgroundColor('#5D4037').opacity(0.15).borderRadius({ bottomLeft: 12, bottomRight: 12 }).position({ x: 2, y: 3 })
          // 花瓶主体（手绘质感）
          Row().width(32).height(60).backgroundColor('#E8C5D8').borderRadius({ bottomLeft: 10, bottomRight: 10 })
          // 手绘纹理
          Row().width(28).height(2).backgroundColor('#D4A5C9').opacity(0.5).position({ x: 2, y: 12 })
          Row().width(25).height(1).backgroundColor('#F5D6E6').opacity(0.4).position({ x: 3, y: 22 })
          Row().width(28).height(2).backgroundColor('#D4A5C9').opacity(0.5).position({ x: 2, y: 32 })
          Row().width(22).height(1).backgroundColor('#F5D6E6').opacity(0.3).position({ x: 5, y: 42 })
          // 花瓶高光
          Row().width(5).height(45).backgroundColor('#F5D6E6').opacity(0.4).position({ x: 3, y: 10 })
          // 花瓶颈部
          Row().width(22).height(14).backgroundColor('#E8C5D8').borderRadius({ topLeft: 6, topRight: 6 }).position({ x: 5, y: -4 })
          Row().width(18).height(4).backgroundColor('#F5D6E6').opacity(0.5).position({ x: 7, y: -2 })
          // 花卉（手绘风格）
          Text('💐').fontSize(32).position({ x: 2, y: -18 })
          // 花卉茎秆（手绘线条）
          Row().width(2).height(20).backgroundColor('#81C784').opacity(0.6).position({ x: 14, y: 5 })
          Row().width(2).height(15).backgroundColor('#A5D6A7').opacity(0.5).position({ x: 20, y: 8 })
        }
        .position({ x: 310, y: 710 })

        // 梳妆台（右侧梳妆台 - 实木纹理 + 通透质感）
        Stack() {
          // 梳妆台阴影（多层渐变软阴影）
          Row().width(170).height(80).backgroundColor('#5D4037').opacity(0.2).borderRadius(16).position({ x: 4, y: 5 })
          Row().width(168).height(78).backgroundColor('#6D4C41').opacity(0.15).borderRadius(14).position({ x: 3, y: 4 })
          // 梳妆台主体（木质台面 + 多层实木纹理）
          Row().width(160).height(70).backgroundColor('#A1887F').borderRadius(10)
          // 多层木纹纹理（细腻木纹）
          Row().width(156).height(2).backgroundColor('#8D6E63').opacity(0.55).position({ x: 2, y: 4 })
          Row().width(152).height(1).backgroundColor('#BCAAA4').opacity(0.45).position({ x: 4, y: 10 })
          Row().width(148).height(1).backgroundColor('#8D6E63').opacity(0.35).position({ x: 6, y: 16 })
          Row().width(145).height(1).backgroundColor('#BCAAA4').opacity(0.3).position({ x: 8, y: 22 })
          // 台面高光（木质光泽）
          Row().width(142).height(2).backgroundColor('#D4C4B4').opacity(0.45).position({ x: 9, y: 6 })
          // 桌腿（立体感）
          Row().width(13).height(35).backgroundColor('#795548').borderRadius(5).position({ x: 9, y: 62 })
          Row().width(13).height(35).backgroundColor('#795548').borderRadius(5).position({ x: 138, y: 62 })
          // 桌腿木纹
          Row().width(9).height(31).backgroundColor('#8D6E63').opacity(0.35).position({ x: 11, y: 64 })
          Row().width(9).height(31).backgroundColor('#8D6E63').opacity(0.35).position({ x: 140, y: 64 })
          // 桌腿高光
          Row().width(3).height(29).backgroundColor('#9E7B5D').opacity(0.45).position({ x: 12, y: 65 })
          Row().width(3).height(29).backgroundColor('#9E7B5D').opacity(0.45).position({ x: 143, y: 65 })

          // ===== 镜子（通透真实质感）=====
          Stack() {
            // 镜子边框阴影
            Row().width(44).height(44).backgroundColor('#5D4037').opacity(0.18).borderRadius(8).position({ x: 2, y: 3 })
            // 镜子边框（金属质感）
            Row().width(42).height(42).backgroundColor('#795548').borderRadius(6)
            Row().width(38).height(2).backgroundColor('#8D7B6E').opacity(0.5).position({ x: 2, y: 2 })
            // 镜面（通透玻璃质感）
            Row().width(36).height(36).backgroundColor('#ECEFF1').borderRadius(4).position({ x: 3, y: 3 })
            // 镜面渐变（玻璃通透感）
            Row().width(36).height(36).backgroundColor('#FFFFFF').opacity(0.1).borderRadius(4).position({ x: 3, y: 3 })
            // 镜面高光（模拟玻璃反光 - 柔和）
            Row().width(32).height(2).backgroundColor('#FFFFFF').opacity(0.65).position({ x: 5, y: 5 })
            Row().width(22).height(16).backgroundColor('#FFFFFF').opacity(0.12).borderRadius(50).position({ x: 18, y: 8 })
            Row().width(12).height(8).backgroundColor('#FFFFFF').opacity(0.15).borderRadius(50).position({ x: 6, y: 20 })
            // 镜子图标
            Text('🪞').fontSize(26).position({ x: 7, y: 7 })
          }
          .position({ x: 26, y: 12 })

          // ===== 口红（立体通透质感）=====
          Stack() {
            // 口红阴影
            Row().width(15).height(24).backgroundColor('#5D4037').opacity(0.15).borderRadius(4).position({ x: 2, y: 3 })
            // 口红管身（金属质感）
            Row().width(14).height(22).backgroundColor('#E8C5D8').borderRadius({ bottomLeft: 4, bottomRight: 4 })
            // 管身渐变
            Row().width(14).height(22).backgroundColor('#F5D6E6').opacity(0.3).borderRadius({ bottomLeft: 4, bottomRight: 4 })
            // 管身高光（金属光泽）
            Row().width(4).height(20).backgroundColor('#FFFFFF').opacity(0.45).position({ x: 2, y: 1 })
            // 口红膏体（立体）
            Row().width(11).height(7).backgroundColor('#EF9A9A').borderRadius({ topLeft: 4, topRight: 4 }).position({ x: 2, y: -5 })
            // 膏体高光
            Row().width(5).height(5).backgroundColor('#FFCDD2').opacity(0.75).position({ x: 3, y: -4 })
            // 口红图标
            Text('💄').fontSize(20).opacity(0.9).position({ x: 0, y: 0 })
          }
          .position({ x: 72, y: 14 })

          // ===== 分装瓶（通透真实质感）=====
          Stack() {
            // 瓶子阴影
            Row().width(18).height(28).backgroundColor('#5D4037').opacity(0.15).borderRadius(5).position({ x: 2, y: 3 })
            // 瓶盖（金属质感）
            Row().width(13).height(7).backgroundColor('#FFB74D').borderRadius({ topLeft: 4, topRight: 4 }).position({ x: 2, y: -1 })
            // 瓶盖高光
            Row().width(7).height(2).backgroundColor('#FFE082').opacity(0.7).position({ x: 5, y: 0 })
            Row().width(4).height(3).backgroundColor('#FFE082').opacity(0.5).position({ x: 6, y: 1 })
            // 瓶身（透明玻璃质感 - 多层）
            Row().width(17).height(22).backgroundColor('#B2EBF2').opacity(0.65).borderRadius({ bottomLeft: 5, bottomRight: 5 }).position({ x: 1, y: 5 })
            Row().width(17).height(22).backgroundColor('#FFFFFF').opacity(0.1).borderRadius({ bottomLeft: 5, bottomRight: 5 }).position({ x: 1, y: 5 })
            // 瓶身高光（玻璃反光 - 柔和）
            Row().width(5).height(18).backgroundColor('#E1F5FE').opacity(0.85).position({ x: 2, y: 6 })
            Row().width(3).height(10).backgroundColor('#FFFFFF').opacity(0.4).position({ x: 3, y: 8 })
            // 液体效果（通透）
            Row().width(13).height(15).backgroundColor('#80DEEA').opacity(0.5).borderRadius(4).position({ x: 3, y: 10 })
            // 液体高光
            Row().width(8).height(2).backgroundColor('#B2EBF2').opacity(0.6).position({ x: 5, y: 12 })
            // 分装瓶图标
            Text('🧴').fontSize(20).opacity(0.9).position({ x: 0, y: 3 })
          }
          .position({ x: 106, y: 10 })
        }
        .position({ x: 330, y: 650 })
      }

      // ===== 地板点击区域（支持点击和拖动跟随）=====
      Column()
        .width(340)
        .height(420)
        .backgroundColor('transparent')
        .position({ x: 30, y: 500 })
        .onTouch((event: TouchEvent) => {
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
            
            if (this.isOnBed) {
              this.isOnBed = false;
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
              this.interactionMessage = '喵~ 在二楼逛逛！🐾';
              setTimeout(() => {
                this.interactionMessage = '';
              }, 1500);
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
          if (this.isOnBed) {
            Text('😺').fontSize(45).opacity(0.8)
          } else {
            CatAnimation({ catState: $catState })
              .width(75)
              .height(60)
          }
        }
        .position({ x: this.catX, y: this.catY })
        .onClick(() => {
          if (!this.isOnBed) {
            this.catState = CatState.HAPPY;
            this.interactionMessage = '喵~ 在二楼真开心！🏠';
            setTimeout(() => {
              this.interactionMessage = '';
            }, 2000);
          }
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

      // ===== AI对话按钮 =====
      AIChatButton({ showDialog: $showAIChat, catX: this.catX, catY: this.catY })

      // ===== AI对话对话框 =====
      AIChatDialog({ showDialog: $showAIChat })

      // ===== 提示文字 =====
      Text('二楼：卧室和游戏室，点击楼梯下楼')
        .fontSize(11)
        .fontColor('#8D6E63')
        .opacity(0.6)
        .position({ x: 70, y: 950 })

    }
    .width('100%')
    .height('100%')
  }
}