import router from '@ohos.router';
import { CatAnimation, CatState } from '../components/CatAnimation';
import { CameraPreview } from '../components/CameraPreview';
import { common } from '@kit.AbilityKit';
import { AIChatDialog } from '../components/AIChatDialog';
import { VoiceInteraction } from '../components/VoiceInteraction';  
import { CameraIcon } from '../components/CameraIcon';
import { PhoneIcon } from '../components/PhoneIcon';
import { setGlobalAbilityContext } from '../utils/AbilityContextHolder';
import { MqttService, SensorData, DataListener } from '../services/MqttService';

interface Footprint {
  id: number;
  x: number;
  y: number;
  opacity: number;
}

class TempListener implements DataListener {
  private owner: IndexPage;
  private prevMode: string = 'normal';
  constructor(o: IndexPage) { this.owner = o; }
  onSensorData(d: SensorData): void {
    if (d.temp === 0 && d.humi === 0 && d.light === 0) return;
    this.owner.realTemp = d.temp;
    if (this.owner.isMoving || this.owner.isOnSwing || this.owner.isFishing || this.owner.showAIChat) return;

    let mode = 'normal';
    if (d.temp > 30) { this.owner.catState = CatState.HOT; mode = 'hot'; }
    else if (d.temp < 15) { this.owner.catState = CatState.COLD; mode = 'cold'; }
    else { this.owner.catState = CatState.NORMAL; }

    // 阈值跨越异常提醒
    if (mode !== this.prevMode) {
      if (mode === 'hot') this.owner.showCatMsg('好热啊喵！*吐舌头散热*');
      else if (mode === 'cold') this.owner.showCatMsg('冷死喵了！*瑟瑟发抖*');
      else if (this.prevMode === 'hot') this.owner.showCatMsg('终于凉快了~ *舒服地伸懒腰*');
      else if (this.prevMode === 'cold') this.owner.showCatMsg('暖和起来了喵~');
      this.prevMode = mode;
    }
  }
  onConnectionStateChange(): void {}
}

@Entry
@Component
struct IndexPage {
  @State catState: CatState = CatState.NORMAL;
  @State catX: number = 200;
  @State catY: number = 480;
  @State isMoving: boolean = false;
  @State interactionMessage: string = '';
  @State footprints: Footprint[] = [];
  @State footprintId: number = 0;
  @State isOnSwing: boolean = false;
  @State swingAngle: number = 0;
  @State isFishing: boolean = false;
  @State fishCaught: number = 0;
  @State cloudOffsetX: number = 0;
  @State cloudOffsetY: number = 0;
  // AI对话相关状态
  @State showAIChat: boolean = false;
  @State showCamera: boolean = false;
  @State catMood: string = '狗狗在休息';
  @State voiceBubbleText: string = '';
  @State catActionText: string = '';
  @State lastCatTap: number = 0;
  @State realTemp: number = 0;
  private mqtt: MqttService = MqttService.getInstance();
  private tempListener: TempListener = new TempListener(this);
  private abilityContext: common.UIAbilityContext = getContext(this) as common.UIAbilityContext;

  // 预定义数组
  private sunRayArray: number[] = [0, 1, 2, 3, 4, 5, 6, 7];
  private cloudArray: number[] = [0, 1, 2];
  private flowerArray: number[] = [0, 1, 2, 3, 4];

  aboutToAppear() {
    setGlobalAbilityContext(this.abilityContext);
    this.animateClouds();
    this.mqtt.addListener(this.tempListener);
  }

  aboutToDisappear() {
    this.mqtt.removeListener(this.tempListener);
  }

  showCatMsg(msg: string): void {
    this.interactionMessage = msg;
    setTimeout(() => { this.interactionMessage = ''; }, 4000);
  }

  animateClouds() {
    let time = 0;
    const animate = () => {
      time += 0.02;
      this.cloudOffsetX = Math.sin(time) * 15;
      this.cloudOffsetY = Math.cos(time * 0.7) * 8;
      setTimeout(animate, 16);
    };
    animate();
  }

  addFootprint(x: number, y: number): void {
    const newFootprint: Footprint = {
      id: this.footprintId++,
      x: x + (Math.random() * 30 - 15),
      y: y + 30,
      opacity: 0.8
    };
    this.footprints.push(newFootprint);
    
    setTimeout(() => {
      const index: number = this.footprints.findIndex((f: Footprint) => f.id === newFootprint.id);
      if (index !== -1) {
        this.footprints.splice(index, 1);
      }
    }, 2000);
  }

  moveCat(targetX: number, targetY: number): void {
    // AI对话框打开时猫不乱动
    if (this.showAIChat) return;
    if (this.isMoving) return;
    
    this.isMoving = true;
    this.catState = CatState.HAPPY;
    
    const startX: number = this.catX;
    const startY: number = this.catY;
    const endX: number = Math.max(0, Math.min(targetX - 35, 360));
    const endY: number = Math.max(400, Math.min(targetY - 40, 620));
    
    const duration: number = 600;
    const steps: number = 25;
    const stepDuration: number = duration / steps;
    let currentStep: number = 0;
    
    const animateStep = (): void => {
      currentStep++;
      const progress: number = currentStep / steps;
      
      this.catX = startX + (endX - startX) * progress;
      this.catY = startY + (endY - startY) * progress;
      
      if (currentStep % 4 === 0 && currentStep < steps) {
        this.addFootprint(this.catX, this.catY);
      }
      
      if (currentStep < steps) {
        setTimeout(animateStep, stepDuration);  
      } else {
        this.isMoving = false;
        this.catState = CatState.NORMAL;
        this.interactionMessage = '喵~ 走累啦！🐱';
        setTimeout(() => {
          this.interactionMessage = '';
        }, 1500);
      }
    };
    
    setTimeout(animateStep, stepDuration);
  }

  goHome(): void {
    this.interactionMessage = '喵~ 回家啦！🏠';
    setTimeout(() => {
      this.interactionMessage = '';
      router.pushUrl({ url: 'pages/Home' });
    }, 1500);
  }

  playSwing(): void {
    if (this.isOnSwing) {
      this.isOnSwing = false;
      this.swingAngle = 0;
      
      // 跳跃动画
      this.catState = CatState.PLAYING;
      this.interactionMessage = '喵~ 跳下来啦！�';
      
      // 设置小猫位置到秋千位置
      this.catX = 305;
      this.catY = 510;
      
      // 跳跃动画：向上跳再落下
      const jumpDuration = 400;
      const jumpSteps = 15;
      const jumpStepDuration = jumpDuration / jumpSteps;
      let jumpStep = 0;
      const startY = this.catY;
      
      const animateJump = () => {
        jumpStep++;
        const progress = jumpStep / jumpSteps;
        // 抛物线跳跃
        const jumpHeight = Math.sin(progress * Math.PI) * 40;
        this.catY = startY - jumpHeight;
        
        if (jumpStep < jumpSteps) {
          setTimeout(animateJump, jumpStepDuration);
        } else {
          this.catY = 500;
          this.catState = CatState.NORMAL;
          setTimeout(() => {
            this.interactionMessage = '';
          }, 1500);
        }
      };
      
      animateJump();
      return;
    }
    
    this.isOnSwing = true;
    this.catState = CatState.PLAYING;
    this.interactionMessage = '喵~ 荡秋千啦！🎠';
    
    const swing = () => {
      if (!this.isOnSwing) return;
      
      const duration = 800;
      const steps = 20;
      const stepDuration = duration / steps;
      let currentStep = 0;
      
      const animateSwing = () => {
        currentStep++;
        const progress = currentStep / steps;
        this.swingAngle = Math.sin(progress * Math.PI) * 25;
        
        if (currentStep < steps) {
          setTimeout(animateSwing, stepDuration);
        } else if (this.isOnSwing) {
          setTimeout(swing, 100);
        }
      };
      
      animateSwing();
    };
    
    swing();
  }

  goFishing(): void {
    if (this.isFishing) {
      this.isFishing = false;
      this.catState = CatState.NORMAL;
      this.interactionMessage = `喵~ 钓到 ${this.fishCaught} 条鱼！🐟`;
      setTimeout(() => {
        this.interactionMessage = '';
        this.fishCaught = 0;
      }, 2000);
      return;
    }
    
    this.isFishing = true;
    this.catState = CatState.PLAYING;
    this.interactionMessage = '喵~ 开始钓鱼！🎣';
    
    // 钓鱼动画循环
    const fishLoop = () => {
      if (!this.isFishing) return;
      
      // 随机时间后钓到鱼
      const waitTime = 1500 + Math.random() * 2000;
      
      setTimeout(() => {
        if (this.isFishing) {
          this.fishCaught++;
          this.interactionMessage = `喵~ 钓到鱼啦！🐟 (${this.fishCaught})`;
          setTimeout(() => {
            if (this.isFishing) {
              this.interactionMessage = '喵~ 继续钓！🎣';
              fishLoop();
            }
          }, 800);
        }
      }, waitTime);
    };
    
    fishLoop();
  }

  build() {
    Stack({ alignContent: Alignment.TopStart }) {
      // 第一层：渐变蓝天（澄澈渐变，水彩柔光）
      Stack() {
        // 底部淡蓝渐变
        Row()
          .width('100%')
          .height('100%')
          .backgroundColor('#87CEEB')
        // 顶部深蓝渐变层
        Row()
          .width('100%')
          .height('60%')
          .backgroundColor('#5BB5E0')
          .opacity(0.6)
        // 柔光层
        Row()
          .width('100%')
          .height('100%')
          .backgroundColor('#B3E5FC')
          .opacity(0.3)
      }
      .width('100%')
      .height('100%')

      // 第二层：渐变绿色草地（渐变嫩绿，带细微草纹）
      Stack() {
        // 草地主体
        Row()
          .width('100%')
          .height('100%')
          .backgroundColor('#81C784')
        // 上层渐变（更嫩绿）
        Row()
          .width('100%')
          .height('70%')
          .backgroundColor('#A5D6A7')
          .opacity(0.5)
        // 柔光层
        Row()
          .width('100%')
          .height('100%')
          .backgroundColor('#C8E6C9')
          .opacity(0.3)
        // 细微草纹
        ForEach([0, 1, 2, 3, 4, 5, 6, 7, 8, 9], (i: number) => {
          ForEach([0, 1, 2, 3, 4, 5, 6, 7], (j: number) => {
            Ellipse()
              .width(3 + Math.random() * 4)
              .height(8 + Math.random() * 6)
              .fill('#66BB6A')
              .opacity(0.3 + Math.random() * 0.3)
              .position({ 
                x: 15 + i * 45 + Math.random() * 10, 
                y: 20 + j * 35 + Math.random() * 15 
              })
          })
        })
        // 散落小花
        Stack({ alignContent: Alignment.Center }) {
          Circle().width(8).height(8).fill('#F8BBD9').opacity(0.7)
          Circle().width(4).height(4).fill('#F48FB1').opacity(0.8)
        }
        .position({ x: 80, y: 200 })
        Stack({ alignContent: Alignment.Center }) {
          Circle().width(7).height(7).fill('#FFE0B2').opacity(0.7)
          Circle().width(3).height(3).fill('#FFCC80').opacity(0.8)
        }
        .position({ x: 180, y: 150 })
        Stack({ alignContent: Alignment.Center }) {
          Circle().width(9).height(9).fill('#E1BEE7').opacity(0.65)
          Circle().width(4).height(4).fill('#CE93D8').opacity(0.75)
        }
        .position({ x: 280, y: 180 })
        Stack({ alignContent: Alignment.Center }) {
          Circle().width(6).height(6).fill('#B2EBF2').opacity(0.7)
          Circle().width(3).height(3).fill('#80DEEA').opacity(0.8)
        }
        .position({ x: 350, y: 120 })
        // 小蘑菇
        Stack({ alignContent: Alignment.Center }) {
          Ellipse().width(12).height(6).fill('#F5F5F5')
          Column().width(6).height(8).backgroundColor('#BDBDBD').position({ x: 3, y: 6 })
        }
        .position({ x: 220, y: 280 })
        Stack({ alignContent: Alignment.Center }) {
          Ellipse().width(10).height(5).fill('#FCE4EC')
          Column().width(5).height(7).backgroundColor('#E91E63').opacity(0.6).position({ x: 2.5, y: 5 })
        }
        .position({ x: 320, y: 250 })
      }
      .width('100%')
      .height('40%')
      .position({ x: 0, y: '60%' })

      // 太阳 - 右上角（柔和放射光晕）
      Stack({ alignContent: Alignment.Center }) {
        // 最外层光晕
        Circle().width(200).height(200).fill('#FFEB3B').opacity(0.12)
        Circle().width(180).height(180).fill('#FFE082').opacity(0.15)
        // 放射光线
        ForEach(this.sunRayArray, (i: number) => {
          Row()
            .width(80)
            .height(3)
            .backgroundColor('#FFEB3B')
            .opacity(0.2)
            .position({ x: -25, y: -1 })
            .rotate({ angle: i * 45 })
        })
        // 太阳主体
        Circle().width(100).height(100).fill('#FFEB3B')
        Circle().width(80).height(80).fill('#FFF59D')
        Circle().width(60).height(60).fill('#FFFFFF').opacity(0.6)
        Text('☀️').fontSize(45).opacity(0.9)
      }
      .position({ x: 260, y: 40 })

      // 云朵（蓬松立体，飘动动画）
      ForEach(this.cloudArray, (i: number) => {
        Stack({ alignContent: Alignment.Center }) {
          // 多层云朵叠加形成蓬松感
          Circle().width(60).height(40).fill('#FFFFFF').opacity(0.95)
          Circle().width(45).height(35).fill('#FFFFFF').opacity(0.95).position({ x: -25, y: 5 })
          Circle().width(50).height(38).fill('#FFFFFF').opacity(0.95).position({ x: 20, y: 0 })
          Circle().width(35).height(28).fill('#FFFFFF').opacity(0.9).position({ x: -15, y: -8 })
          Circle().width(40).height(30).fill('#FFFFFF').opacity(0.9).position({ x: 15, y: -5 })
          // 云朵阴影层
          Circle().width(55).height(35).fill('#E3F2FD').opacity(0.5).position({ x: 0, y: 5 })
        }
        .position({ 
          x: 10 + i * 150 + this.cloudOffsetX * (i + 1) * 0.4, 
          y: 25 + i * 45 + this.cloudOffsetY * (i + 1) * 0.4 
        })
      })

      // 左侧建筑 - 红瓦木屋（米白色哑光墙面，红屋顶分层瓦片质感）
      Stack() {
        // 屋顶底座
        Stack({ alignContent: Alignment.Center }) {
          Row().width(220).height(70).backgroundColor('#8B4513')
        }
        .width(220)
        .height(70)
        .position({ x: 0, y: 0 })

        // 红瓦屋顶 - 分层瓦片质感（水彩风格，柔和渐变）
        Stack({ alignContent: Alignment.Center }) {
          Row().width(220).height(85).backgroundColor('#D44A4A').opacity(0.95)
        }
        .width(220)
        .height(85)
        .position({ x: 0, y: 0 })
        
        // 屋顶第一层瓦片（最底层）
        ForEach([0, 1, 2, 3, 4, 5, 6, 7, 8, 9], (i: number) => {
          Stack({ alignContent: Alignment.Center }) {
            Row().width(22).height(10).backgroundColor('#C73E3E').borderRadius({ topLeft: 3, topRight: 3 })
            // 瓦片高光
            Row().width(18).height(3).backgroundColor('#E57373').opacity(0.4).position({ x: 2, y: 1 })
          }
          .position({ x: 8 + i * 22, y: 70 })
        })
        
        // 屋顶第二层瓦片（交错排列）
        ForEach([0, 1, 2, 3, 4, 5, 6, 7, 8], (i: number) => {
          Stack({ alignContent: Alignment.Center }) {
            Row().width(22).height(9).backgroundColor('#B83535').borderRadius({ topLeft: 3, topRight: 3 }).opacity(0.95)
            Row().width(18).height(2).backgroundColor('#E57373').opacity(0.35).position({ x: 2, y: 1 })
          }
          .position({ x: 19 + i * 22, y: 58 })
        })
        
        // 屋顶第三层瓦片
        ForEach([0, 1, 2, 3, 4, 5, 6, 7, 8, 9], (i: number) => {
          Stack({ alignContent: Alignment.Center }) {
            Row().width(20).height(8).backgroundColor('#A93030').borderRadius({ topLeft: 2, topRight: 2 }).opacity(0.9)
            Row().width(16).height(2).backgroundColor('#D32F2F').opacity(0.3).position({ x: 2, y: 1 })
          }
          .position({ x: 10 + i * 22, y: 46 })
        })
        
        // 屋顶第四层瓦片（靠近屋脊）
        ForEach([0, 1, 2, 3, 4, 5, 6, 7, 8], (i: number) => {
          Stack({ alignContent: Alignment.Center }) {
            Row().width(20).height(7).backgroundColor('#9A2B2B').borderRadius({ topLeft: 2, topRight: 2 }).opacity(0.85)
            Row().width(16).height(2).backgroundColor('#C62828').opacity(0.25).position({ x: 2, y: 1 })
          }
          .position({ x: 20 + i * 22, y: 35 })
        })
        
        // 屋顶第五层瓦片（最顶层）
        ForEach([0, 1, 2, 3, 4, 5, 6, 7, 8, 9], (i: number) => {
          Stack({ alignContent: Alignment.Center }) {
            Row().width(18).height(6).backgroundColor('#8B2626').borderRadius({ topLeft: 2, topRight: 2 }).opacity(0.8)
            Row().width(14).height(2).backgroundColor('#B71C1C').opacity(0.2).position({ x: 2, y: 1 })
          }
          .position({ x: 11 + i * 22, y: 25 })
        })
        
        // 屋顶脊线（水彩渐变效果）
        Stack({ alignContent: Alignment.Center }) {
          Row().width(14).height(85).backgroundColor('#7A1F1F')
        }
        .position({ x: 103, y: 0 })
        Stack({ alignContent: Alignment.Center }) {
          Row().width(8).height(85).backgroundColor('#8B2626').opacity(0.6)
        }
        .position({ x: 106, y: 0 })

        // 烟囱（放到房顶上，带质感）
        Stack({ alignContent: Alignment.Center }) {
          Column() {
            Row().width('100%').height('100%').backgroundColor('#8B4513')
          }
          .width(28)
          .height(45)
          .shadow({ radius: 4, color: '#00000030', offsetX: 2, offsetY: 2 })
        }
        .position({ x: 165, y: 5 })
        // 烟囱纹理
        ForEach([0, 1, 2, 3], (i: number) => {
          Row().width(24).height(1).backgroundColor('#6D4C41').opacity(0.4).position({ x: 2, y: 8 + i * 10 })
        })

        // 烟囱顶部
        Stack({ alignContent: Alignment.Center }) {
          Row().width(34).height(8).backgroundColor('#654321')
        }
        .position({ x: 162, y: 0 })

        // 烟雾（柔和飘散效果）
        Stack({ alignContent: Alignment.Center }) {
          Circle().width(18).height(12).fill('#ECEFF1').opacity(0.4)
          Circle().width(14).height(10).fill('#F5F5F5').opacity(0.5).position({ x: 4, y: -2 })
        }
        .position({ x: 188, y: -18 })
        Stack({ alignContent: Alignment.Center }) {
          Circle().width(14).height(10).fill('#ECEFF1').opacity(0.35)
          Circle().width(10).height(8).fill('#F5F5F5').opacity(0.45).position({ x: 3, y: -2 })
        }
        .position({ x: 185, y: -30 })

        // 木屋主体（米白色哑光墙面）
        Stack({ alignContent: Alignment.Center }) {
          Column() {
            Row().width('100%').height('100%').backgroundColor('#FAF8F5')
          }
          .width(220)
          .height(260)
          .shadow({ radius: 25, color: '#00000018', offsetX: 8, offsetY: 12 })
        }
        .width(220)
        .height(260)
        .position({ x: 0, y: 80 })
        
        // 墙面哑光质感层（柔和柔光效果）
        Stack({ alignContent: Alignment.Center }) {
          Column() {
            Row().width('100%').height('100%').backgroundColor('#FDFCF9').opacity(0.4)
          }
          .width(220)
          .height(260)
        }
        .width(220)
        .height(260)
        .position({ x: 0, y: 80 })

        // 细木纹肌理（横向纹理，柔和不明显）
        ForEach([0, 1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11], (i: number) => {
          Stack({ alignContent: Alignment.Center }) {
            Row().width(215).height(1).backgroundColor('#E8E0D5').opacity(0.3)
          }
          .position({ x: 2, y: 95 + i * 22 })
        })
        
        // 细木纹肌理（纵向纹理）
        ForEach([0, 1, 2, 3, 4], (i: number) => {
          Stack({ alignContent: Alignment.Center }) {
            Column().width(1).height(250).backgroundColor('#E8E0D5').opacity(0.2)
          }
          .position({ x: 40 + i * 45, y: 85 })
        })

        // 左侧窗户 - 大窗户带窗框（柔和玻璃质感）
        Stack({ alignContent: Alignment.Center }) {
          // 窗户玻璃
          Column({ space: 3 }) {
            Row({ space: 3 }) {
              Stack({ alignContent: Alignment.Center }) {
                Row().width(24).height(26).backgroundColor('#B3E5FC')
                // 玻璃反光
                Row().width(8).height(8).backgroundColor('#FFFFFF').opacity(0.4).position({ x: 3, y: 3 })
              }
              Stack({ alignContent: Alignment.Center }) {
                Row().width(24).height(26).backgroundColor('#B3E5FC')
                Row().width(8).height(8).backgroundColor('#FFFFFF').opacity(0.4).position({ x: 3, y: 3 })
              }
            }
            Row({ space: 3 }) {
              Stack({ alignContent: Alignment.Center }) {
                Row().width(24).height(26).backgroundColor('#B3E5FC')
                Row().width(8).height(8).backgroundColor('#FFFFFF').opacity(0.4).position({ x: 3, y: 3 })
              }
              Stack({ alignContent: Alignment.Center }) {
                Row().width(24).height(26).backgroundColor('#B3E5FC')
                Row().width(8).height(8).backgroundColor('#FFFFFF').opacity(0.4).position({ x: 3, y: 3 })
              }
            }
          }
          .padding(5)
          // 窗框
          Row().width(66).height(68).backgroundColor('#6D4C41').borderRadius(4).position({ x: -5, y: -5 })
          // 十字窗框
          Row().width(4).height(58).backgroundColor('#5D4037').position({ x: 29, y: 5 })
          Column().width(56).height(4).backgroundColor('#5D4037').position({ x: 5, y: 29 })
        }
        .width(66)
        .height(68)
        .position({ x: 20, y: 105 })

        // 左侧窗户花箱（水彩质感）
        Stack({ alignContent: Alignment.Center }) {
          Row().width(72).height(14).backgroundColor('#B89575').borderRadius({ bottomLeft: 6, bottomRight: 6 })
          // 花箱木纹
          Row().width(68).height(1).backgroundColor('#A07858').opacity(0.5).position({ x: 2, y: 4 })
          Row().width(68).height(1).backgroundColor('#A07858').opacity(0.4).position({ x: 2, y: 8 })
        }
        .position({ x: 17, y: 170 })

        // 左侧窗户花箱里的花（水彩质感，多层层次，花瓣更丰富）
        // 第一层：叶子层
        Stack({ alignContent: Alignment.Center }) {
          Ellipse().width(14).height(10).fill('#66BB6A').opacity(0.6)
          Ellipse().width(10).height(8).fill('#81C784').opacity(0.5).position({ x: 4, y: 2 })
        }
        .position({ x: 20, y: 163 })
        Stack({ alignContent: Alignment.Center }) {
          Ellipse().width(12).height(9).fill('#66BB6A').opacity(0.55)
          Ellipse().width(8).height(7).fill('#81C784').opacity(0.5).position({ x: 3, y: 2 })
        }
        .position({ x: 56, y: 162 })
        
        // 第二层：花朵茎干
        Stack({ alignContent: Alignment.Center }) {
          Row().width(2).height(16).backgroundColor('#558B2F')
        }
        .position({ x: 28, y: 168 })
        Stack({ alignContent: Alignment.Center }) {
          Row().width(2).height(19).backgroundColor('#558B2F')
        }
        .position({ x: 46, y: 164 })
        Stack({ alignContent: Alignment.Center }) {
          Row().width(2).height(17).backgroundColor('#66BB6A')
        }
        .position({ x: 62, y: 166 })
        
        // 第三层：花朵（水彩渐变效果，花瓣层次）
        // 粉色花朵（多层花瓣）
        Stack({ alignContent: Alignment.Center }) {
          // 外层花瓣
          Ellipse().width(20).height(22).fill('#FCE4EC').opacity(0.75)
          Ellipse().width(16).height(18).fill('#F8BBD9').opacity(0.85).position({ x: 2, y: 2 })
          // 内层花瓣
          Ellipse().width(12).height(14).fill('#F48FB1').opacity(0.9).position({ x: 4, y: 4 })
          // 花心
          Circle().width(6).height(6).fill('#FDD835').opacity(0.85).position({ x: 7, y: 8 })
        }
        .position({ x: 18, y: 148 })
        
        // 红色花朵
        Stack({ alignContent: Alignment.Center }) {
          Ellipse().width(18).height(20).fill('#FFEBEE').opacity(0.8)
          Ellipse().width(14).height(16).fill('#FFCDD2').opacity(0.9).position({ x: 2, y: 2 })
          Ellipse().width(10).height(12).fill('#EF9A9A').opacity(0.95).position({ x: 4, y: 4 })
          Circle().width(5).height(5).fill('#FFD54F').opacity(0.85).position({ x: 6, y: 7 })
        }
        .position({ x: 40, y: 146 })
        
        // 黄色花朵
        Stack({ alignContent: Alignment.Center }) {
          Ellipse().width(16).height(18).fill('#FFF8E1').opacity(0.8)
          Ellipse().width(12).height(14).fill('#FFECB3').opacity(0.9).position({ x: 2, y: 2 })
          Ellipse().width(8).height(10).fill('#FFE082').opacity(0.95).position({ x: 4, y: 4 })
          Circle().width(5).height(5).fill('#FFD54F').opacity(0.85).position({ x: 5, y: 6 })
        }
        .position({ x: 56, y: 148 })

        // 右侧窗户 - 二楼小窗户（柔和玻璃质感）
        Stack({ alignContent: Alignment.Center }) {
          Column({ space: 2 }) {
            Row({ space: 2 }) {
              Stack({ alignContent: Alignment.Center }) {
                Row().width(18).height(20).backgroundColor('#B3E5FC')
                Row().width(6).height(6).backgroundColor('#FFFFFF').opacity(0.4).position({ x: 2, y: 2 })
              }
              Stack({ alignContent: Alignment.Center }) {
                Row().width(18).height(20).backgroundColor('#B3E5FC')
                Row().width(6).height(6).backgroundColor('#FFFFFF').opacity(0.4).position({ x: 2, y: 2 })
              }
            }
            Row({ space: 2 }) {
              Stack({ alignContent: Alignment.Center }) {
                Row().width(18).height(20).backgroundColor('#B3E5FC')
                Row().width(6).height(6).backgroundColor('#FFFFFF').opacity(0.4).position({ x: 2, y: 2 })
              }
              Stack({ alignContent: Alignment.Center }) {
                Row().width(18).height(20).backgroundColor('#B3E5FC')
                Row().width(6).height(6).backgroundColor('#FFFFFF').opacity(0.4).position({ x: 2, y: 2 })
              }
            }
          }
          .padding(4)
          Row().width(50).height(50).backgroundColor('#6D4C41').borderRadius(3).position({ x: -4, y: -4 })
          Row().width(3).height(42).backgroundColor('#5D4037').position({ x: 22, y: 4 })
          Column().width(42).height(3).backgroundColor('#5D4037').position({ x: 4, y: 22 })
        }
        .width(50)
        .height(50)
        .position({ x: 150, y: 110 })

        // 右侧窗户花箱（水彩质感）
        Stack({ alignContent: Alignment.Center }) {
          Row().width(54).height(12).backgroundColor('#B89575').borderRadius({ bottomLeft: 5, bottomRight: 5 })
          Row().width(50).height(1).backgroundColor('#A07858').opacity(0.5).position({ x: 2, y: 4 })
        }
        .position({ x: 148, y: 158 })

        // 右侧窗户花箱里的花（水彩质感，多层层次）
        // 第一层：叶子层
        Stack({ alignContent: Alignment.Center }) {
          Ellipse().width(11).height(7).fill('#66BB6A').opacity(0.55)
          Ellipse().width(8).height(5).fill('#81C784').opacity(0.5).position({ x: 2, y: 1 })
        }
        .position({ x: 152, y: 153 })
        Stack({ alignContent: Alignment.Center }) {
          Ellipse().width(9).height(6).fill('#66BB6A').opacity(0.5)
          Ellipse().width(7).height(5).fill('#81C784').opacity(0.45).position({ x: 2, y: 1 })
        }
        .position({ x: 174, y: 151 })
        
        // 第二层：花朵茎干
        Stack({ alignContent: Alignment.Center }) {
          Row().width(2).height(15).backgroundColor('#558B2F')
        }
        .position({ x: 158, y: 155 })
        Stack({ alignContent: Alignment.Center }) {
          Row().width(2).height(17).backgroundColor('#66BB6A')
        }
        .position({ x: 175, y: 153 })
        
        // 第三层：花朵（水彩渐变效果）
        // 紫色郁金香
        Stack({ alignContent: Alignment.Center }) {
          Ellipse().width(14).height(20).fill('#F3E5F5').opacity(0.8)
          Ellipse().width(10).height(16).fill('#E1BEE7').opacity(0.9).position({ x: 2, y: 2 })
          Ellipse().width(6).height(10).fill('#CE93D8').opacity(0.85).position({ x: 4, y: 5 })
        }
        .position({ x: 153, y: 140 })
        
        // 橙色花朵
        Stack({ alignContent: Alignment.Center }) {
          Ellipse().width(16).height(16).fill('#FFF8E1').opacity(0.85)
          Ellipse().width(11).height(11).fill('#FFECB3').opacity(0.9).position({ x: 2.5, y: 2.5 })
          Ellipse().width(6).height(6).fill('#FFCC80').opacity(0.95).position({ x: 5, y: 5 })
          Circle().width(4).height(4).fill('#FFD54F').opacity(0.85).position({ x: 6, y: 6 })
        }
        .position({ x: 168, y: 138 })

        // 门框（更大，木纹质感）
        Stack({ alignContent: Alignment.Center }) {
          Column() {
            Row().width('100%').height('100%').backgroundColor('#5D4037')
          }
          .width(80)
          .height(115)
          .borderRadius(6)
          // 门框木纹
          ForEach([0, 1, 2, 3, 4, 5, 6], (i: number) => {
            Row().width(76).height(1).backgroundColor('#4E342E').opacity(0.4).position({ x: 2, y: 10 + i * 16 })
          })
        }
        .position({ x: 70, y: 175 })
        
        // 门（更大更精美，木纹质感）
        Stack({ alignContent: Alignment.Center }) {
          Column() {
            Row().width('100%').height('100%').backgroundColor('#8B4513')
          }
          .width(70)
          .height(105)
          .borderRadius(5)
          .shadow({ radius: 8, color: '#00000025', offsetX: 4, offsetY: 4 })
          // 门木纹
          ForEach([0, 1, 2, 3, 4, 5, 6], (i: number) => {
            Row().width(66).height(1).backgroundColor('#6D4C41').opacity(0.35).position({ x: 2, y: 8 + i * 14 })
          })
        }
        .position({ x: 74, y: 179 })

        // 门把手（更大更闪亮，金属质感）
        Stack({ alignContent: Alignment.Center }) {
          Circle().width(12).height(12).fill('#FFD700')
          Circle().width(8).height(8).fill('#FFECB3').opacity(0.6).position({ x: 2, y: 2 })
        }
        .position({ x: 128, y: 218 })
        .shadow({ radius: 4, color: '#00000025', offsetX: 1, offsetY: 1 })
        
        // 门环装饰（金属质感）
        Stack({ alignContent: Alignment.Center }) {
          Circle().width(16).height(16).fill('#CD853F')
          Circle().width(10).height(10).fill('#DEB887').opacity(0.5).position({ x: 3, y: 3 })
        }
        .position({ x: 126, y: 205 })
        
        // 门上的装饰线
        Stack({ alignContent: Alignment.Center }) {
          Row().width(45).height(1).backgroundColor('#654321').opacity(0.5)
        }
        .position({ x: 92, y: 200 })
        Stack({ alignContent: Alignment.Center }) {
          Row().width(45).height(1).backgroundColor('#654321').opacity(0.5)
        }
        .position({ x: 92, y: 225 })

        // 门垫（更大，粗麻布质感）
        Stack({ alignContent: Alignment.Center }) {
          Row().width(45).height(12).backgroundColor('#A0522D').borderRadius(4)
          // 粗麻布纹理
          ForEach([0, 1, 2], (i: number) => {
            Row().width(41).height(1).backgroundColor('#8B4513').opacity(0.3).position({ x: 2, y: 3 + i * 3 })
          })
        }
        .position({ x: 90, y: 282 })

        // 门图标 - 可点击回家
        Stack({ alignContent: Alignment.Center }) {
          Row().width(70).height(105).backgroundColor('transparent').onClick(() => { this.goHome(); })
        }
        .position({ x: 74, y: 179 })
      }
      .position({ x: -30, y: 220 })

      // 房子周围的绿植和花朵（配合新房子位置）
      // 左侧花坛
      Stack() {
        Stack({ alignContent: Alignment.Center }) {
          Row().width(70).height(16).backgroundColor('#8B4513').borderRadius(5)
        }
        .position({ x: 0, y: 0 })
        Stack({ alignContent: Alignment.Center }) {
          Text('🌹').fontSize(18)
        }
        .position({ x: 12, y: -12 })
        Stack({ alignContent: Alignment.Center }) {
          Text('🌺').fontSize(18)
        }
        .position({ x: 32, y: -14 })
        Stack({ alignContent: Alignment.Center }) {
          Text('🌻').fontSize(18)
        }
        .position({ x: 52, y: -12 })
      }
      .position({ x: -20, y: 530 })

      // 右侧花坛
      Stack() {
        Stack({ alignContent: Alignment.Center }) {
          Row().width(70).height(16).backgroundColor('#8B4513').borderRadius(5)
        }
        .position({ x: 0, y: 0 })
        Stack({ alignContent: Alignment.Center }) {
          Text('🌷').fontSize(18)
        }
        .position({ x: 12, y: -12 })
        Stack({ alignContent: Alignment.Center }) {
          Text('🌸').fontSize(18)
        }
        .position({ x: 32, y: -14 })
        Stack({ alignContent: Alignment.Center }) {
          Text('🌼').fontSize(18)
        }
        .position({ x: 52, y: -12 })
      }
      .position({ x: 180, y: 530 })

      // 房子前的草丛（不遮挡门）
      ForEach(this.flowerArray, (i: number) => {
        Stack({ alignContent: Alignment.Center }) {
          Text('🌿').fontSize(20).opacity(0.7)
        }
        .position({ x: -10 + i * 60, y: 520 })
      })

      // 门口彩色石头小路（从门垫下方开始，弯弯扭扭）
      Stack() {
        // 第一块石头 - 红色（靠近门口，门垫下方）
        Stack({ alignContent: Alignment.Center }) {
          Ellipse().width(24).height(22).fill('#E53935').opacity(0.85)
          Row().width(18).height(1).backgroundColor('#C62828').opacity(0.6).position({ x: -9, y: -6 })
          Row().width(12).height(1).backgroundColor('#C62828').opacity(0.5).position({ x: -6, y: 2 })
        }
        .position({ x: 90, y: 0 })
        
        // 第二块石头 - 橙色（向左弯）
        Stack({ alignContent: Alignment.Center }) {
          Ellipse().width(26).height(24).fill('#FF9800').opacity(0.85)
          Row().width(20).height(1).backgroundColor('#E65100').opacity(0.6).position({ x: -10, y: -5 })
          Row().width(14).height(1).backgroundColor('#E65100').opacity(0.5).position({ x: -7, y: 3 })
        }
        .position({ x: 40, y: 28 })
        
        // 第三块石头 - 黄色（向右弯）
        Stack({ alignContent: Alignment.Center }) {
          Ellipse().width(22).height(20).fill('#FFEB3B').opacity(0.85)
          Row().width(16).height(1).backgroundColor('#F9A825').opacity(0.6).position({ x: -8, y: -5 })
          Row().width(10).height(1).backgroundColor('#F9A825').opacity(0.5).position({ x: -5, y: 2 })
        }
        .position({ x: 80, y: 52 })
        
        // 第四块石头 - 绿色（向左弯）
        Stack({ alignContent: Alignment.Center }) {
          Ellipse().width(25).height(23).fill('#4CAF50').opacity(0.85)
          Row().width(19).height(1).backgroundColor('#2E7D32').opacity(0.6).position({ x: -9, y: -6 })
          Row().width(13).height(1).backgroundColor('#2E7D32').opacity(0.5).position({ x: -6, y: 3 })
        }
        .position({ x: 30, y: 78 })
        
        // 第五块石头 - 蓝色（向右弯）
        Stack({ alignContent: Alignment.Center }) {
          Ellipse().width(23).height(21).fill('#2196F3').opacity(0.85)
          Row().width(17).height(1).backgroundColor('#1565C0').opacity(0.6).position({ x: -8, y: -5 })
          Row().width(11).height(1).backgroundColor('#1565C0').opacity(0.5).position({ x: -5, y: 2 })
        }
        .position({ x: 90, y: 105 })
        
        // 第六块石头 - 紫色（向左弯）
        Stack({ alignContent: Alignment.Center }) {
          Ellipse().width(24).height(22).fill('#9C27B0').opacity(0.85)
          Row().width(18).height(1).backgroundColor('#6A1B9A').opacity(0.6).position({ x: -9, y: -5 })
          Row().width(12).height(1).backgroundColor('#6A1B9A').opacity(0.5).position({ x: -6, y: 3 })
        }
        .position({ x: 30, y: 132 })
        
        // 第七块石头 - 粉色（向右弯）
        Stack({ alignContent: Alignment.Center }) {
          Ellipse().width(22).height(20).fill('#E91E63').opacity(0.85)
          Row().width(16).height(1).backgroundColor('#C2185B').opacity(0.6).position({ x: -8, y: -4 })
          Row().width(10).height(1).backgroundColor('#C2185B').opacity(0.5).position({ x: -5, y: 2 })
        }
        .position({ x: 105, y: 158 })
        
        // 第八块石头 - 青色（向左弯）
        Stack({ alignContent: Alignment.Center }) {
          Ellipse().width(23).height(21).fill('#00BCD4').opacity(0.85)
          Row().width(17).height(1).backgroundColor('#00838F').opacity(0.6).position({ x: -8, y: -5 })
          Row().width(11).height(1).backgroundColor('#00838F').opacity(0.5).position({ x: -5, y: 2 })
        }
        .position({ x: 25, y: 185 })
        
        // 第九块石头 - 深红色（向右弯）
        Stack({ alignContent: Alignment.Center }) {
          Ellipse().width(24).height(22).fill('#C62828').opacity(0.85)
          Row().width(18).height(1).backgroundColor('#8B0000').opacity(0.6).position({ x: -9, y: -5 })
          Row().width(12).height(1).backgroundColor('#8B0000').opacity(0.5).position({ x: -6, y: 3 })
        }
        .position({ x: 110, y: 210 })
        
        // 额外的装饰石头（更多）
        Stack({ alignContent: Alignment.Center }) {
          Ellipse().width(14).height(12).fill('#9E9E9E').opacity(0.7)
          Row().width(10).height(1).backgroundColor('#757575').opacity(0.5).position({ x: -5, y: -3 })
        }
        .position({ x: 20, y: 50 })
        Stack({ alignContent: Alignment.Center }) {
          Ellipse().width(16).height(14).fill('#BDBDBD').opacity(0.7)
          Row().width(12).height(1).backgroundColor('#9E9E9E').opacity(0.5).position({ x: -6, y: -3 })
        }
        .position({ x: 125, y: 70 })
        Stack({ alignContent: Alignment.Center }) {
          Ellipse().width(15).height(13).fill('#9E9E9E').opacity(0.7)
          Row().width(11).height(1).backgroundColor('#757575').opacity(0.5).position({ x: -5, y: -3 })
        }
        .position({ x: 15, y: 100 })
        Stack({ alignContent: Alignment.Center }) {
          Ellipse().width(13).height(11).fill('#BDBDBD').opacity(0.7)
          Row().width(9).height(1).backgroundColor('#9E9E9E').opacity(0.5).position({ x: -4, y: -2 })
        }
        .position({ x: 135, y: 130 })
        Stack({ alignContent: Alignment.Center }) {
          Ellipse().width(16).height(14).fill('#9E9E9E').opacity(0.65)
          Row().width(12).height(1).backgroundColor('#757575').opacity(0.5).position({ x: -6, y: -3 })
        }
        .position({ x: 15, y: 160 })
        Stack({ alignContent: Alignment.Center }) {
          Ellipse().width(14).height(12).fill('#BDBDBD').opacity(0.65)
          Row().width(10).height(1).backgroundColor('#9E9E9E').opacity(0.5).position({ x: -5, y: -3 })
        }
        .position({ x: 140, y: 175 })
        Stack({ alignContent: Alignment.Center }) {
          Ellipse().width(15).height(13).fill('#9E9E9E').opacity(0.65)
          Row().width(11).height(1).backgroundColor('#757575').opacity(0.5).position({ x: -5, y: -3 })
        }
        .position({ x: 10, y: 200 })
        
        // 底部大石头（终点）
        Stack({ alignContent: Alignment.Center }) {
          Ellipse().width(28).height(26).fill('#757575').opacity(0.75)
          Row().width(22).height(1).backgroundColor('#616161').opacity(0.6).position({ x: -11, y: -7 })
          Row().width(16).height(1).backgroundColor('#616161').opacity(0.5).position({ x: -8, y: 4 })
        }
        .position({ x: 90, y: 235 })
      }
      .position({ x: 0, y: 505 })

      // 户外桌椅
      Stack() {
        Stack({ alignContent: Alignment.Center }) {
          Row().width(100).height(12).backgroundColor('#DEB887')
        }
        .position({ x: 0, y: 0 })
        Stack({ alignContent: Alignment.Center }) {
          Row().width(80).height(8).backgroundColor('#DEB887')
        }
        .position({ x: 10, y: 20 })
        .rotate({ angle: 30 })
      }
      .position({ x: 10, y: 490 })

      // 桌上的花瓶
      Stack({ alignContent: Alignment.Center }) {
        Text('🏺').fontSize(16)
      }
      .position({ x: 50, y: 478 })

      // 两棵重叠的大树（分层深绿树叶 + 光泽水果 + 树屋）
      Stack() {
        // ===== 左边树的树干 =====
        Stack({ alignContent: Alignment.Center }) {
          Row().width(26).height(180).backgroundColor('#5D4037')
        }
        .width(26)
        .height(180)
        .position({ x: 57, y: 95 })
        // 树干木纹
        Stack({ alignContent: Alignment.Center }) {
          Row().width(2).height(180).backgroundColor('#4E342E')
        }
        .width(2)
        .height(180)
        .position({ x: 65, y: 95 })
        Stack({ alignContent: Alignment.Center }) {
          Row().width(2).height(180).backgroundColor('#6D4C41')
        }
        .width(2)
        .height(180)
        .position({ x: 72, y: 95 })
        
        // ===== 右边树的树干（更粗）=====
        Stack({ alignContent: Alignment.Center }) {
          Row().width(30).height(200).backgroundColor('#4E342E')
        }
        .width(30)
        .height(200)
        .position({ x: 115, y: 80 })
        // 树干木纹
        Stack({ alignContent: Alignment.Center }) {
          Row().width(2).height(200).backgroundColor('#3E2723')
        }
        .width(2)
        .height(200)
        .position({ x: 125, y: 80 })
        Stack({ alignContent: Alignment.Center }) {
          Row().width(2).height(200).backgroundColor('#5D4037')
        }
        .width(2)
        .height(200)
        .position({ x: 138, y: 80 })
        
        // ===== 树屋（建在两棵树之间）=====
        // 树屋平台（连接两棵树干）
        Stack({ alignContent: Alignment.Center }) {
          Row().width(100).height(12).backgroundColor('#8B4513').borderRadius(3)
        }
        .position({ x: 50, y: 75 })
        // 平台木板纹理
        ForEach([0, 1, 2, 3, 4], (i: number) => {
          Stack({ alignContent: Alignment.Center }) {
            Row().width(95).height(1).backgroundColor('#6D4C41').opacity(0.6)
          }
          .position({ x: 52, y: 78 + i * 2 })
        })
        
        // 树屋主体
        Stack({ alignContent: Alignment.Center }) {
          Row().width(75).height(60).backgroundColor('#D2691E')
        }
        .width(75)
        .height(60)
        .position({ x: 62, y: 20 })
        // 树屋墙壁木纹
        ForEach([0, 1, 2, 3, 4, 5], (i: number) => {
          Stack({ alignContent: Alignment.Center }) {
            Row().width(70).height(1).backgroundColor('#A0522D').opacity(0.5)
          }
          .position({ x: 64, y: 28 + i * 10 })
        })
        
        // 树屋顶（尖顶）
        Stack({ alignContent: Alignment.Center }) {
          Row().width(85).height(40).backgroundColor('#8B0000').borderRadius({ topLeft: 10, topRight: 10 })
        }
        .width(85)
        .height(40)
        .position({ x: 57, y: -15 })
        // 屋顶瓦片
        ForEach([0, 1, 2, 3, 4], (i: number) => {
          Stack({ alignContent: Alignment.Center }) {
            Row().width(16).height(6).backgroundColor('#A52A2A').borderRadius(2)
          }
          .position({ x: 60 + i * 17, y: 18 })
        })
        
        // 树屋窗户
        Stack({ alignContent: Alignment.Center }) {
          Column() {
            Row().width('100%').height('100%').backgroundColor('#87CEEB')
          }
          .width(22)
          .height(24)
          .borderRadius(12)
        }
        .position({ x: 88, y: 35 })
        Stack({ alignContent: Alignment.Center }) {
          Row().width(1).height(24).backgroundColor('#5D4037')
        }
        .position({ x: 99, y: 35 })
        Stack({ alignContent: Alignment.Center }) {
          Row().width(22).height(1).backgroundColor('#5D4037')
        }
        .position({ x: 88, y: 47 })
        
        // 树屋门
        Stack({ alignContent: Alignment.Center }) {
          Row().width(18).height(28).backgroundColor('#654321').borderRadius({ topLeft: 9, topRight: 9 })
        }
        .position({ x: 90, y: 52 })
        
        // ===== 木纹梯子（从地面通往树屋）=====
        // 梯子竖杆
        Stack({ alignContent: Alignment.Center }) {
          Row().width(6).height(130).backgroundColor('#8B4513').borderRadius(3)
        }
        .position({ x: 155, y: 140 })
        Stack({ alignContent: Alignment.Center }) {
          Row().width(6).height(130).backgroundColor('#8B4513').borderRadius(3)
        }
        .position({ x: 175, y: 140 })
        // 梯子横档（木纹）
        ForEach([0, 1, 2, 3, 4, 5], (i: number) => {
          Stack({ alignContent: Alignment.Center }) {
            Row().width(26).height(8).backgroundColor('#A0522D').borderRadius(3)
          }
          .position({ x: 152, y: 150 + i * 20 })
          // 横档木纹
          Stack({ alignContent: Alignment.Center }) {
            Row().width(22).height(2).backgroundColor('#8B4513').opacity(0.5)
          }
          .position({ x: 154, y: 154 + i * 20 })
        })
        
        // ===== 分层深绿树叶（多层叠加）=====
        // 第1层 - 最深绿色（底层）
        Stack({ alignContent: Alignment.Center }) {
          Ellipse().width(160).height(120).fill('#0D3B1C')
        }
        .width(160)
        .height(120)
        .position({ x: -10, y: -25 })
        
        // 第2层 - 深绿色
        Stack({ alignContent: Alignment.Center }) {
          Ellipse().width(150).height(110).fill('#156B30')
        }
        .width(150)
        .height(110)
        .position({ x: 5, y: -20 })
        
        // 第3层 - 中等绿色
        Stack({ alignContent: Alignment.Center }) {
          Ellipse().width(145).height(105).fill('#1B8B40')
        }
        .width(145)
        .height(105)
        .position({ x: 20, y: -15 })
        
        // 第4层 - 浅绿色（顶层）
        Stack({ alignContent: Alignment.Center }) {
          Ellipse().width(130).height(95).fill('#2E7D52')
        }
        .width(130)
        .height(95)
        .position({ x: 45, y: -10 })
        
        // 右边重叠的树冠（同样多层）
        Stack({ alignContent: Alignment.Center }) {
          Ellipse().width(150).height(115).fill('#0D4B2B')
        }
        .width(150)
        .height(115)
        .position({ x: 60, y: -20 })
        Stack({ alignContent: Alignment.Center }) {
          Ellipse().width(140).height(105).fill('#1A6B35')
        }
        .width(140)
        .height(105)
        .position({ x: 75, y: -15 })
        Stack({ alignContent: Alignment.Center }) {
          Ellipse().width(125).height(95).fill('#228B58')
        }
        .width(125)
        .height(95)
        .position({ x: 95, y: -10 })
        
        // 叶子高光点缀（模拟光泽）
        Stack({ alignContent: Alignment.Center }) {
          Ellipse().width(30).height(20).fill('#3CAF6A').opacity(0.4)
        }
        .position({ x: 30, y: -5 })
        Stack({ alignContent: Alignment.Center }) {
          Ellipse().width(25).height(18).fill('#4CAF50').opacity(0.3)
        }
        .position({ x: 80, y: 0 })
        Stack({ alignContent: Alignment.Center }) {
          Ellipse().width(28).height(18).fill('#3DAF6A').opacity(0.35)
        }
        .position({ x: 130, y: -3 })
        
        // ===== 光泽水果（用圆形+渐变+高光模拟）=====
        // 苹果（红色+光泽）
        Stack({ alignContent: Alignment.Center }) {
          Circle().width(22).height(22).fill('#C62828')
        }
        .position({ x: 35, y: 25 })
        Stack({ alignContent: Alignment.Center }) {
          Ellipse().width(8).height(6).fill('#EF5350').opacity(0.7)
        }
        .position({ x: 31, y: 21 })
        Stack({ alignContent: Alignment.Center }) {
          Row().width(3).height(5).backgroundColor('#8B0000').borderRadius(1)
        }
        .position({ x: 44, y: 19 })
        Stack({ alignContent: Alignment.Center }) {
          Ellipse().width(5).height(3).fill('#81C784').opacity(0.8)
        }
        .position({ x: 47, y: 17 })
        
        // 橙子（橙色+光泽）
        Stack({ alignContent: Alignment.Center }) {
          Circle().width(24).height(24).fill('#EF6C00')
        }
        .position({ x: 80, y: 15 })
        Stack({ alignContent: Alignment.Center }) {
          Ellipse().width(10).height(7).fill('#FFB74D').opacity(0.65)
        }
        .position({ x: 75, y: 11 })
        Stack({ alignContent: Alignment.Center }) {
          Row().width(3).height(4).backgroundColor('#E65100').borderRadius(1)
        }
        .position({ x: 90, y: 9 })
        
        // 柠檬（黄色+光泽）
        Stack({ alignContent: Alignment.Center }) {
          Ellipse().width(26).height(22).fill('#FDD835')
        }
        .position({ x: 130, y: 20 })
        Stack({ alignContent: Alignment.Center }) {
          Ellipse().width(10).height(7).fill('#FFF59D').opacity(0.7)
        }
        .position({ x: 125, y: 16 })
        Stack({ alignContent: Alignment.Center }) {
          Row().width(3).height(4).backgroundColor('#F9A825').borderRadius(1)
        }
        .position({ x: 142, y: 14 })
        
        // 桃子（粉色+光泽）
        Stack({ alignContent: Alignment.Center }) {
          Circle().width(22).height(22).fill('#EC407A')
        }
        .position({ x: 165, y: 35 })
        Stack({ alignContent: Alignment.Center }) {
          Ellipse().width(9).height(6).fill('#F48FB1').opacity(0.7)
        }
        .position({ x: 161, y: 31 })
        Stack({ alignContent: Alignment.Center }) {
          Row().width(3).height(4).backgroundColor('#C2185B').borderRadius(1)
        }
        .position({ x: 174, y: 29 })
        Stack({ alignContent: Alignment.Center }) {
          Ellipse().width(5).height(3).fill('#A5D6A7').opacity(0.8)
        }
        .position({ x: 177, y: 27 })
        
        // 更多水果（隐藏在树叶间）
        Stack({ alignContent: Alignment.Center }) {
          Circle().width(20).height(20).fill('#D32F2F')
        }
        .position({ x: 55, y: 45 })
        Stack({ alignContent: Alignment.Center }) {
          Ellipse().width(7).height(5).fill('#EF5350').opacity(0.65)
        }
        .position({ x: 52, y: 42 })
        
        Stack({ alignContent: Alignment.Center }) {
          Circle().width(22).height(22).fill('#F57C00')
        }
        .position({ x: 110, y: 40 })
        Stack({ alignContent: Alignment.Center }) {
          Ellipse().width(8).height(6).fill('#FFB74D').opacity(0.6)
        }
        .position({ x: 106, y: 37 })
        
        // 鸟窝（用圆形和棕色模拟）
        Stack({ alignContent: Alignment.Center }) {
          Ellipse().width(35).height(20).fill('#8B4513')
        }
        .position({ x: 50, y: 0 })
        Stack({ alignContent: Alignment.Center }) {
          Ellipse().width(28).height(15).fill('#A0522D')
        }
        .position({ x: 50, y: 2 })
        // 窝里的小鸟
        Stack({ alignContent: Alignment.Center }) {
          Circle().width(12).height(12).fill('#FFD54F')
        }
        .position({ x: 48, y: -2 })
        Stack({ alignContent: Alignment.Center }) {
          Circle().width(4).height(4).fill('#333333')
        }
        .position({ x: 50, y: -4 })
      }
      .position({ x: 280, y: 180 })

      // 池塘（移到最右下角，放大，细腻细节）
      Stack() {
        // 池塘边缘（泥土，带质感）
        Stack({ alignContent: Alignment.Center }) {
          Ellipse().width(160).height(110).fill('#8D6E63').opacity(0.9)
          // 泥土纹理
          ForEach([0, 1, 2, 3, 4], (i: number) => {
            Ellipse().width(150 - i * 5).height(100 - i * 3).fill('#795548').opacity(0.3).position({ x: 5 + i * 0.5, y: 5 + i * 0.5 })
          })
        }
        .width(160)
        .height(110)
        .position({ x: 0, y: 0 })
        
        // 池塘水面（浅蓝色通透湖水，多层渐变）
        Stack({ alignContent: Alignment.Center }) {
          Ellipse().width(145).height(95).fill('#0288D1').opacity(0.8)
          // 水面渐变层
          Ellipse().width(140).height(90).fill('#03A9F4').opacity(0.6).position({ x: 2.5, y: 2.5 })
          Ellipse().width(130).height(82).fill('#4FC3F7').opacity(0.4).position({ x: 7.5, y: 6.5 })
        }
        .width(145)
        .height(95)
        .position({ x: 7, y: 7 })
        
        // 水面波纹反光（多层同心圆波纹）
        Stack({ alignContent: Alignment.Center }) {
          Ellipse().width(100).height(65).fill('#81D4FA').opacity(0.3)
          Ellipse().width(85).height(55).fill('#B3E5FC').opacity(0.25).position({ x: 7.5, y: 5 })
          Ellipse().width(70).height(45).fill('#E1F5FE').opacity(0.2).position({ x: 15, y: 10 })
        }
        .width(100)
        .height(65)
        .position({ x: 22, y: 17 })
        
        // 水面高光（模拟阳光反射）
        Stack({ alignContent: Alignment.Center }) {
          Ellipse().width(30).height(15).fill('#FFFFFF').opacity(0.4)
        }
        .position({ x: 40, y: 25 })
        Stack({ alignContent: Alignment.Center }) {
          Ellipse().width(20).height(10).fill('#FFFFFF').opacity(0.3)
        }
        .position({ x: 85, y: 35 })
        
        // 荷叶（手绘风格，带叶脉）
        Stack({ alignContent: Alignment.Center }) {
          Ellipse().width(28).height(20).fill('#2E7D32').opacity(0.85)
          Ellipse().width(24).height(17).fill('#388E3C').opacity(0.7).position({ x: 2, y: 1.5 })
          // 叶脉
          Row().width(20).height(1).backgroundColor('#1B5E20').opacity(0.4).position({ x: -10, y: -0.5 })
          Ellipse().width(16).height(10).fill('#4CAF50').opacity(0.3).position({ x: -8, y: -3 })
        }
        .position({ x: 28, y: 26 })
        
        Stack({ alignContent: Alignment.Center }) {
          Ellipse().width(24).height(17).fill('#2E7D32').opacity(0.8)
          Ellipse().width(20).height(14).fill('#388E3C').opacity(0.65).position({ x: 2, y: 1.5 })
          Row().width(16).height(1).backgroundColor('#1B5E20').opacity(0.35).position({ x: -8, y: -0.5 })
        }
        .position({ x: 82, y: 38 })
        
        Stack({ alignContent: Alignment.Center }) {
          Ellipse().width(20).height(14).fill('#2E7D32').opacity(0.75)
          Ellipse().width(16).height(11).fill('#388E3C').opacity(0.6).position({ x: 2, y: 1.5 })
        }
        .position({ x: 52, y: 53 })
        
        Stack({ alignContent: Alignment.Center }) {
          Ellipse().width(18).height(13).fill('#2E7D32').opacity(0.7)
          Ellipse().width(14).height(10).fill('#388E3C').opacity(0.55).position({ x: 2, y: 1.5 })
        }
        .position({ x: 102, y: 33 })
        
        // 荷花（细腻手绘风格）
        // 粉色荷花
        Stack({ alignContent: Alignment.Center }) {
          // 茎
          Row().width(2).height(15).backgroundColor('#558B2F').position({ x: 0, y: 22 })
          // 花瓣
          Ellipse().width(16).height(20).fill('#FCE4EC').opacity(0.85)
          Ellipse().width(12).height(16).fill('#F8BBD9').opacity(0.9).position({ x: 2, y: 2 })
          Ellipse().width(8).height(12).fill('#F48FB1').opacity(0.85).position({ x: 4, y: 4 })
          // 花心
          Circle().width(6).height(6).fill('#FDD835').opacity(0.9).position({ x: 5, y: 7 })
        }
        .position({ x: 36, y: 18 })
        
        // 红色荷花
        Stack({ alignContent: Alignment.Center }) {
          Row().width(2).height(12).backgroundColor('#558B2F').position({ x: 0, y: 18 })
          Ellipse().width(14).height(18).fill('#FFEBEE').opacity(0.8)
          Ellipse().width(10).height(14).fill('#FFCDD2').opacity(0.85).position({ x: 2, y: 2 })
          Ellipse().width(6).height(10).fill('#EF9A9A').opacity(0.8).position({ x: 4, y: 4 })
          Circle().width(5).height(5).fill('#FFD54F').opacity(0.85).position({ x: 4.5, y: 6.5 })
        }
        .position({ x: 88, y: 30 })
        
        // 紫色荷花
        Stack({ alignContent: Alignment.Center }) {
          Row().width(2).height(10).backgroundColor('#558B2F').position({ x: 0, y: 14 })
          Ellipse().width(12).height(16).fill('#F3E5F5').opacity(0.8)
          Ellipse().width(8).height(12).fill('#E1BEE7').opacity(0.85).position({ x: 2, y: 2 })
          Ellipse().width(5).height(8).fill('#CE93D8').opacity(0.8).position({ x: 3.5, y: 4 })
          Circle().width(4).height(4).fill('#FDD835').opacity(0.8).position({ x: 4, y: 6 })
        }
        .position({ x: 56, y: 46 })
        
        // 彩色小鱼（细腻细节）
        // 橙色鱼
        Stack({ alignContent: Alignment.Center }) {
          Ellipse().width(20).height(12).fill('#FF9800').opacity(0.9)
          // 鱼尾
          Ellipse().width(8).height(8).fill('#FF5722').opacity(0.85).position({ x: -10, y: -2 })
          // 鱼眼睛
          Circle().width(4).height(4).fill('#FFFFFF').position({ x: 6, y: -2 })
          Circle().width(2).height(2).fill('#333333').position({ x: 7, y: -2 })
          // 鱼鳍
          Ellipse().width(6).height(8).fill('#FFAB91').opacity(0.7).position({ x: 0, y: -5 })
        }
        .position({ x: 48, y: 43 })



        // 黄色鱼
        Stack({ alignContent: Alignment.Center }) {
          Ellipse().width(18).height(11).fill('#FFD54F').opacity(0.9)
          Ellipse().width(7).height(7).fill('#FFC107').opacity(0.85).position({ x: -9, y: -2 })
          Circle().width(3).height(3).fill('#FFFFFF').position({ x: 5, y: -2 })
          Circle().width(2).height(2).fill('#333333').position({ x: 6, y: -2 })
        }
        .position({ x: 78, y: 33 })
        
        // 蓝色鱼


        Stack({ alignContent: Alignment.Center }) {
          Ellipse().width(19).height(11).fill('#2196F3').opacity(0.9)
          Ellipse().width(7).height(7).fill('#1976D2').opacity(0.85).position({ x: -9, y: -2 })
          Circle().width(3).height(3).fill('#FFFFFF').position({ x: 5, y: -2 })
          Circle().width(2).height(2).fill('#333333').position({ x: 6, y: -2 })
          Ellipse().width(5).height(7).fill('#64B5F6').opacity(0.7).position({ x: 0, y: -5 })
        }
        .position({ x: 108, y: 48 })
        
        // 粉色鱼
        Stack({ alignContent: Alignment.Center }) {
          Ellipse().width(17).height(10).fill('#F48FB1').opacity(0.9)
          Ellipse().width(6).height(6).fill('#E91E63').opacity(0.85).position({ x: -8, y: -2 })
          Circle().width(3).height(3).fill('#FFFFFF').position({ x: 5, y: -2 })
          Circle().width(2).height(2).fill('#333333').position({ x: 6, y: -2 })
          
        }
        .position({ x: 62, y: 56 })
        
        // 钓鱼竿
        if (this.isFishing) {
          Stack({ alignContent: Alignment.Center }) {
            Row().width(65).height(4).backgroundColor('#8D6E63')
            // 木纹
            Row().width(60).height(1).backgroundColor('#6D4C41').opacity(0.5).position({ x: 2.5, y: 1.5 })
          }
          .position({ x: -30, y: 30 })
          .rotate({ angle: -25 })
          
          // 鱼线
          Stack({ alignContent: Alignment.Center }) {
            Row().width(40).height(1).backgroundColor('#E0E0E0').opacity(0.5)
          }
          .position({ x: 35, y: 32 })
          .rotate({ angle: 25 })
        }
        
        // 小猫在池塘边钓鱼
        if (this.isFishing) {
          Stack({ alignContent: Alignment.Center }) {
            CatAnimation({ catState: $catState, aiActionText: this.catActionText }).width(60).height(50)
          }
          .position({ x: -35, y: 25 })
        }
        
        // 点击池塘钓鱼
        Stack({ alignContent: Alignment.Center }) {
          Row().width(160).height(110).backgroundColor('transparent')
        }
        .position({ x: 0, y: 0 })
        .onClick(() => { this.goFishing(); })
      }
      .position({ x: 290, y: 590 })

      // 秋千 - 挂在两棵树之间（更明显）
      Stack() {
        // 秋千顶部横梁（连接两棵树）
        Stack({ alignContent: Alignment.Center }) {
          Row().width(80).height(8).backgroundColor('#8B4513').borderRadius(4)
        }
        .position({ x: -10, y: -10 })
        
        // 秋千绳索（两根更粗的绳子，从横梁垂下）
        Stack({ alignContent: Alignment.Center }) {
          Column() {
            Row().width(5).height(85).backgroundColor('#654321').borderRadius(3)
          }
          .width(5)
          .height(85)
        }
        .position({ x: 5, y: 0 })
        Stack({ alignContent: Alignment.Center }) {
          Column() {
            Row().width(5).height(85).backgroundColor('#654321').borderRadius(3)
          }
          .width(5)
          .height(85)
        }
        .position({ x: 50, y: 0 })
        
        // 秋千座椅（更宽更厚）
        Stack({ alignContent: Alignment.Center }) {
          Row().width(65).height(14).backgroundColor('#FFD700').borderRadius(7)
        }
        .position({ x: 0, y: 80 })
        
        // 秋千底部横杆
        Stack({ alignContent: Alignment.Center }) {
          Row().width(65).height(6).backgroundColor('#8B4513').borderRadius(3)
        }
        .position({ x: 0, y: 90 })
        
        // 秋千装饰（彩色条纹）
        Stack({ alignContent: Alignment.Center }) {
          Row({ space: 3 }) {
            Row().width(8).height(3).backgroundColor('#FF6B6B').borderRadius(2)
            Row().width(8).height(3).backgroundColor('#4ECDC4').borderRadius(2)
            Row().width(8).height(3).backgroundColor('#FFE66D').borderRadius(2)
            Row().width(8).height(3).backgroundColor('#95E1D3').borderRadius(2)
            Row().width(8).height(3).backgroundColor('#FF6B6B').borderRadius(2)
          }
        }
        .position({ x: 5, y: 88 })
        
        // 坐在秋千上的小猫（更大）
        if (this.isOnSwing) {
          Stack({ alignContent: Alignment.Center }) {
            CatAnimation({ catState: $catState, aiActionText: this.catActionText }).width(70).height(58)
          }
          .position({ x: 8, y: 40 })
        }
        
        // 点击秋千区域
        Stack({ alignContent: Alignment.Center }) {
          Row().width(70).height(95).backgroundColor('transparent')
        }
        .position({ x: 0, y: 0 })
        .onClick(() => { this.playSwing(); })
      }
      .position({ x: 340, y: 280 })
      .rotate({ angle: this.swingAngle })

      // 装饰元素（蝴蝶带轻薄通透翅膀质感）
      // 蝴蝶1 - 蓝色系
      Stack({ alignContent: Alignment.Center }) {
        // 身体
        Row().width(3).height(12).backgroundColor('#424242').borderRadius(2).position({ x: 9, y: 5 })
        // 左翅膀（双层通透效果）
        Ellipse().width(18).height(14).fill('#64B5F6').opacity(0.5)
        Ellipse().width(14).height(10).fill('#90CAF9').opacity(0.6).position({ x: 2, y: 2 })
        Ellipse().width(8).height(6).fill('#BBDEFB').opacity(0.7).position({ x: 5, y: 4 })
        // 右翅膀（双层通透效果）
        Ellipse().width(18).height(14).fill('#64B5F6').opacity(0.5).position({ x: 10, y: 0 })
        Ellipse().width(14).height(10).fill('#90CAF9').opacity(0.6).position({ x: 12, y: 2 })
        Ellipse().width(8).height(6).fill('#BBDEFB').opacity(0.7).position({ x: 15, y: 4 })
        // 翅膀花纹
        Circle().width(4).height(4).fill('#1976D2').opacity(0.4).position({ x: 4, y: 4 })
        Circle().width(3).height(3).fill('#1976D2').opacity(0.3).position({ x: 17, y: 4 })
        // 触角
        Row().width(1).height(6).backgroundColor('#424242').position({ x: 8, y: 0 }).rotate({ angle: -20 })
        Row().width(1).height(6).backgroundColor('#424242').position({ x: 11, y: 0 }).rotate({ angle: 20 })
        Circle().width(2).height(2).fill('#424242').position({ x: 7, y: -2 })
        Circle().width(2).height(2).fill('#424242').position({ x: 12, y: -2 })
      }
      .width(30)
      .height(22)
      .position({ x: 48, y: 398 })
      .opacity(0.8)
      
      // 蜜蜂（带透明翅膀）
      Stack({ alignContent: Alignment.Center }) {
        // 身体条纹
        Ellipse().width(18).height(10).fill('#FFC107').opacity(0.9)
        Row().width(18).height(3).backgroundColor('#424242').position({ x: 0, y: 2 })
        Row().width(18).height(3).backgroundColor('#424242').position({ x: 0, y: 6 })
        // 头部
        Circle().width(8).height(8).fill('#424242').position({ x: 0, y: 1 })
        Circle().width(3).height(3).fill('#FFFFFF').opacity(0.8).position({ x: -1, y: 2 })
        Circle().width(1.5).height(1.5).fill('#000000').position({ x: -0.5, y: 2.5 })
        // 透明翅膀（轻薄通透）
        Ellipse().width(14).height(8).fill('#B3E5FC').opacity(0.4).position({ x: 8, y: -2 })
        Ellipse().width(12).height(7).fill('#E1F5FE').opacity(0.5).position({ x: 10, y: -1 })
        // 触角
        Row().width(1).height(4).backgroundColor('#424242').position({ x: -4, y: -1 }).rotate({ angle: -30 })
        Row().width(1).height(4).backgroundColor('#424242').position({ x: -1, y: -2 }).rotate({ angle: 10 })
      }
      .width(26)
      .height(18)
      .position({ x: 178, y: 348 })
      .opacity(0.75)
      
      // 蝴蝶2 - 粉色系
      Stack({ alignContent: Alignment.Center }) {
        Row().width(3).height(10).backgroundColor('#424242').borderRadius(2).position({ x: 8, y: 4 })
        Ellipse().width(15).height(12).fill('#F48FB1').opacity(0.5)
        Ellipse().width(12).height(9).fill('#F8BBD9').opacity(0.6).position({ x: 2, y: 2 })
        Ellipse().width(7).height(5).fill('#FCE4EC').opacity(0.7).position({ x: 4, y: 3 })
        Ellipse().width(15).height(12).fill('#F48FB1').opacity(0.5).position({ x: 8, y: 0 })
        Ellipse().width(12).height(9).fill('#F8BBD9').opacity(0.6).position({ x: 10, y: 2 })
        Ellipse().width(7).height(5).fill('#FCE4EC').opacity(0.7).position({ x: 13, y: 3 })
        Circle().width(3).height(3).fill('#C2185B').opacity(0.4).position({ x: 4, y: 3 })
        Circle().width(3).height(3).fill('#C2185B').opacity(0.4).position({ x: 15, y: 3 })
        Row().width(1).height(5).backgroundColor('#424242').position({ x: 7, y: 0 }).rotate({ angle: -25 })
        Row().width(1).height(5).backgroundColor('#424242').position({ x: 10, y: 0 }).rotate({ angle: 25 })
        Circle().width(2).height(2).fill('#424242').position({ x: 6, y: -1 })
        Circle().width(2).height(2).fill('#424242').position({ x: 11, y: -1 })
      }
      .width(26)
      .height(18)
      .position({ x: 228, y: 278 })
      .opacity(0.75)
      
      // 蘑菇（可爱卡通风格）
      Stack({ alignContent: Alignment.Center }) {
        // 蘑菇柄
        Column().width(10).height(16).backgroundColor('#F5F5F5').borderRadius({ bottomLeft: 5, bottomRight: 5 })
        // 蘑菇帽
        Ellipse().width(22).height(12).fill('#F44336').opacity(0.9)
        Ellipse().width(18).height(10).fill('#EF5350').opacity(0.8).position({ x: 2, y: 1 })
        // 蘑菇斑点
        Circle().width(4).height(4).fill('#FCE4EC').opacity(0.8).position({ x: 4, y: 0 })
        Circle().width(3).height(3).fill('#FCE4EC').opacity(0.7).position({ x: 12, y: 1 })
        Circle().width(3).height(3).fill('#FCE4EC').opacity(0.7).position({ x: 8, y: 4 })
      }
      .width(24)
      .height(28)
      .position({ x: 248, y: 668 })
      
      // 小树苗
      Stack({ alignContent: Alignment.Center }) {
        Column().width(4).height(18).backgroundColor('#5D4037')
        Ellipse().width(20).height(14).fill('#66BB6A').opacity(0.8).position({ x: -8, y: -12 })
        Ellipse().width(16).height(11).fill('#81C784').opacity(0.7).position({ x: -6, y: -10 })
      }
      .width(24)
      .height(32)
      .position({ x: 318, y: 548 })

      // 爱心脚印
      ForEach(this.footprints, (footprint: Footprint) => {
        Stack({ alignContent: Alignment.Center }) {
          Text('❤️').fontSize(16).opacity(footprint.opacity)
        }
        .position({ x: footprint.x, y: footprint.y })
      }, (f: Footprint) => f.id.toString())

      // 小猫 - 地面上的小狗（不在秋千和钓鱼时显示）
      if (!this.isOnSwing && !this.isFishing) {
        Stack({ alignContent: Alignment.Center }) {
          CatAnimation({ catState: $catState, aiActionText: this.catActionText, isCat: false }).width(80).height(70)
        }
        .position({ x: this.catX, y: this.catY })
        .scale({ x: this.isMoving ? 1.1 : 1, y: this.isMoving ? 1.1 : 1 })
        .onClick(() => {
          const now: number = Date.now();
          if (now - this.lastCatTap < 400) {
            // 双击 → 切换AI对话框
            if (this.showAIChat) {
              this.showAIChat = false;
            } else {
              this.showAIChat = true;
            }
            this.lastCatTap = 0;
          } else {
            // 对话框打开时不触发移动
            if (this.showAIChat) return;
            this.lastCatTap = now;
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

      // 交互消息
      if (this.interactionMessage.length > 0) {
        Stack({ alignContent: Alignment.Center }) {
          Text(this.interactionMessage)
            .fontSize(14)
            .fontColor('#388E3C')
            .fontWeight(FontWeight.Medium)
            .backgroundColor('#FFFFFF')
            .padding({ left: 12, right: 12, top: 6, bottom: 6 })
            .borderRadius(16)
            .shadow({ radius: 4, color: 'rgba(0,0,0,0.1)', offsetX: 0, offsetY: 2 })
        }
        .position({ x: this.catX - 20, y: this.catY - 45 })
      }

      // ===== 🐱 猫猫摄像头 =====
      if (this.showCamera) {
        CameraPreview({ showCamera: $showCamera, catMood: $catMood, onAiMsg: (msg: string) => { this.showCatMsg(msg); } })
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

      // ===== 星闪通信按钮 → 跳转串口终端页面（与 UartNapiDemo1 一样） =====
      Stack({ alignContent: Alignment.Center }) {
        Circle()
          .width(48)
          .height(48)
          .fill('rgba(0, 188, 212, 0.25)')
          .border({ width: 2, color: 'rgba(0, 188, 212, 0.6)' })
          .shadow({ radius: 8, color: '#00BCD430', offsetX: 0, offsetY: 2 })
        Text('✦')
          .fontSize(24)
          .fontColor('#00BCD4')
      }
      .position({ x: 'calc(100% - 55vp)', y: 170 })
      .onClick(() => {
        router.pushUrl({ url: 'pages/UartDemo' });
      })

      // ===== AI对话对话框 =====
      AIChatDialog({ showDialog: $showAIChat })

    }
    .width('100%')
    .height('100%')
    .onTouch((event) => {
      // AI对话框打开时不响应地面触摸
      if (this.showAIChat) return;
      if (event.type === TouchType.Down) {
        const touchX: number = event.touches[0].x;
        const touchY: number = event.touches[0].y;
        // 只在草地范围（底部40%），且排除右上角图标区域
        if (touchY > 400 && touchY < 700 && touchX < 350) {
          this.moveCat(touchX, touchY);
        }
      }
    })
  }
}