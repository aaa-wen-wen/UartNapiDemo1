import router from '@ohos.router';
import { CatAnimation, CatState } from '../components/CatAnimation';
import { TemperatureHumidityService, SensorData, SensorDataListener } from '../services/TemperatureHumidityService';
import { networkService, NetworkState } from '../services/NetworkService';

class InteractionSensorHandler implements SensorDataListener {
  private owner: Interaction;
  
  constructor(owner: Interaction) {
    this.owner = owner;
  }
  
  onDataReceived(data: SensorData): void {
    this.owner.handleSensorData(data);
  }
  
  onError(error: string): void {
    this.owner.handleSensorError(error);
  }
}

@Entry
@Component
struct Interaction {
  @State catState: CatState = CatState.NORMAL;
  @State hungerLevel: number = 70;
  @State energyLevel: number = 80;
  @State catMood: string = 'happy';
  @State interactionMessage: string = '';
  @State temperature: number = 25;
  @State humidity: number = 50;
  // TCP消息气泡
  @State tcpMessageText: string = '';
  private tcpBubbleTimer: number = -1;
  private tcpDataHandler: (data: string) => void = (data: string) => {
    this.showTcpBubble(data);
  };

  private sensorService: TemperatureHumidityService | null = null;

  aboutToAppear(): void {
    this.initializeSensorService();
    this.startStateDecay();
    // 注册TCP数据接收
    networkService.onDataReceived(this.tcpDataHandler);
  }

  aboutToDisappear(): void {
    if (this.sensorService) {
      this.sensorService.stopReading();
    }
    networkService.offDataReceived(this.tcpDataHandler);
    if (this.tcpBubbleTimer !== -1) {
      clearTimeout(this.tcpBubbleTimer);
      this.tcpBubbleTimer = -1;
    }
  }

  /**
   * 显示TCP收到的消息气泡
   */
  showTcpBubble(data: string): void {
    if (this.tcpBubbleTimer !== -1) {
      clearTimeout(this.tcpBubbleTimer);
    }
    const cleaned = data.replace(/[\r\n]+/g, ' ').trim();
    const displayText = cleaned.length > 60 ? cleaned.substring(0, 60) + '...' : cleaned;
    this.tcpMessageText = displayText;
    const duration = Math.max(3000, Math.min(10000, displayText.length * 80));
    this.tcpBubbleTimer = setTimeout(() => {
      this.tcpMessageText = '';
      this.tcpBubbleTimer = -1;
    }, duration);
  }

  private async initializeSensorService(): Promise<void> {
    try {
      this.sensorService = TemperatureHumidityService.getInstance();
      const initialized = await this.sensorService.initialize();
      if (initialized) {
        const listener: SensorDataListener = new InteractionSensorHandler(this);
        this.sensorService.addListener(listener);
        this.sensorService.startReading();
      }
    } catch (error) {
      console.error('传感器初始化失败:', error);
    }
  }

  handleSensorData(data: SensorData): void {
    this.temperature = data.temperature;
    this.humidity = data.humidity;
    this.updateCatState();
  }

  handleSensorError(error: string): void {
    console.error('传感器错误:', error);
  }

  private updateCatState(): void {
    if (this.temperature < 15) {
      this.catState = CatState.COLD;
    } else if (this.temperature > 35) {
      this.catState = CatState.HOT;
    } else if (this.humidity > 80) {
      this.catState = CatState.HUMID;
    } else if (this.humidity < 20) {
      this.catState = CatState.DRY;
    } else {
      this.catState = CatState.NORMAL;
    }
  }

  private startStateDecay(): void {
    setInterval(() => {
      if (this.hungerLevel > 0) {
        this.hungerLevel = Math.max(0, this.hungerLevel - 1);
      }
      if (this.energyLevel > 0) {
        this.energyLevel = Math.max(0, this.energyLevel - 0.5);
      }
      this.updateMood();
    }, 5000);
  }

  private updateMood(): void {
    if (this.hungerLevel < 20) {
      this.catMood = 'hungry';
    } else if (this.energyLevel < 20) {
      this.catMood = 'tired';
    } else {
      this.catMood = 'happy';
    }
  }

  private feedCat(): void {
    if (this.hungerLevel < 100) {
      this.hungerLevel = Math.min(100, this.hungerLevel + 30);
      this.interactionMessage = '喵~ 谢谢你的小鱼干！';
      this.catMood = 'happy';
      setTimeout(() => {
        this.interactionMessage = '';
      }, 3000);
    } else {
      this.interactionMessage = '喵~ 我已经吃饱啦！';
      setTimeout(() => {
        this.interactionMessage = '';
      }, 3000);
    }
  }

  private playWithCat(): void {
    if (this.energyLevel > 20) {
      this.energyLevel = Math.max(0, this.energyLevel - 20);
      this.interactionMessage = '喵~ 好好玩呀！';
      this.catMood = 'playing';
      setTimeout(() => {
        this.interactionMessage = '';
        this.updateMood();
      }, 3000);
    } else {
      this.interactionMessage = '喵~ 我好累，想睡觉...';
      setTimeout(() => {
        this.interactionMessage = '';
      }, 3000);
    }
  }

  private petCat(): void {
    this.interactionMessage = '喵~ 好舒服呀！';
    this.catMood = 'happy';
    setTimeout(() => {
      this.interactionMessage = '';
    }, 3000);
  }

  private giveWater(): void {
    this.interactionMessage = '咕噜咕噜~ 谢谢水喝！';
    setTimeout(() => {
      this.interactionMessage = '';
    }, 3000);
  }

  private getMoodText(): string {
    switch (this.catMood) {
      case 'happy': return '😊 开心';
      case 'hungry': return '😋 饿了';
      case 'tired': return '😴 困了';
      case 'playing': return '🎮 玩耍中';
      default: return '😊 开心';
    }
  }

  private getMoodColor(): ResourceColor {
    switch (this.catMood) {
      case 'happy': return '#4CAF50';
      case 'hungry': return '#FF9800';
      case 'tired': return '#9E9E9E';
      case 'playing': return '#E91E63';
      default: return '#4CAF50';
    }
  }

  build() {
    Column({ space: 0 }) {
      Row({ space: 0 }) {
        Text('🐱 互动中心')
          .fontSize(24)
          .fontWeight(FontWeight.Bold)
          .fontColor('#333333')
      }
      .width('100%')
      .padding(20)
      .backgroundColor('#FAFAFA')
      
      if (this.interactionMessage !== '') {
        Text(this.interactionMessage)
          .fontSize(16)
          .fontColor('#333333')
          .padding(15)
          .backgroundColor('#E3F2FD')
          .borderRadius(12)
          .width('80%')
          .textAlign(TextAlign.Center)
          .margin({ top: 15 })
      }

      // TCP消息气泡
      if (this.tcpMessageText.length > 0) {
        Row({ space: 4 }) {
          Text('📡')
            .fontSize(12)
          Text(this.tcpMessageText)
            .fontSize(12)
            .fontColor('#FFFFFF')
            .maxLines(2)
            .textOverflow({ overflow: TextOverflow.Ellipsis })
        }
        .width(220)
        .padding({ left: 10, right: 10, top: 6, bottom: 6 })
        .backgroundColor('#42A5F5')
        .borderRadius(10)
        .shadow({ radius: 4, color: '#42A5F540', offsetX: 0, offsetY: 2 })
        .margin({ bottom: 8 })
      }

      Stack({ alignContent: Alignment.Center }) {
        Column({ space: 0 }) {
          CatAnimation({ catState: $catState })
            .width(200)
            .height(150)
        }
      }
      .backgroundColor('#FFF3E0')
      .borderRadius(20)
      .padding(20)
      .margin({ top: 15 })
      
      Column({ space: 0 }) {
        Row({ space: 0 }) {
          Text('饱食度')
            .fontSize(14)
            .fontColor('#666666')
            .width(60)
        
          Stack({ alignContent: Alignment.Center }) {
            Row({ space: 2 }) {
              ForEach([0, 1, 2, 3, 4, 5, 6, 7, 8, 9], (index: number) => {
                Column({ space: 0 }) {
                  Circle()
                    .width(8)
                    .height(8)
                    .fill(index < Math.floor(this.hungerLevel / 10) ? '#FF9800' : '#E0E0E0')
                }
              })
            }
          }
          .width('70%')
        }
        .width('100%')
        .padding(10)
        
        Row({ space: 0 }) {
          Text('精力值')
            .fontSize(14)
            .fontColor('#666666')
            .width(60)
        
          Stack({ alignContent: Alignment.Center }) {
            Row({ space: 2 }) {
              ForEach([0, 1, 2, 3, 4, 5, 6, 7, 8, 9], (index: number) => {
                Column({ space: 0 }) {
                  Circle()
                    .width(8)
                    .height(8)
                    .fill(index < Math.floor(this.energyLevel / 10) ? '#4CAF50' : '#E0E0E0')
                }
              })
            }
          }
          .width('70%')
        }
        .width('100%')
        .padding(10)
        
        Row({ space: 0 }) {
          Text('心情')
            .fontSize(14)
            .fontColor('#666666')
            .width(60)
        
          Text(this.getMoodText())
            .fontSize(16)
            .fontWeight(FontWeight.Medium)
            .fontColor(this.getMoodColor())
        }
        .width('100%')
        .padding(10)
      }
      .backgroundColor(Color.White)
      .borderRadius(16)
      .margin(16)
      
      Column({ space: 0 }) {
        Text('🎯 选择互动')
          .fontSize(18)
          .fontWeight(FontWeight.Bold)
          .fontColor('#333333')
          .width('100%')
          .padding({ left: 20, top: 15 })
        
        Row({ space: 10 }) {
          Column({ space: 5 }) {
            Circle()
              .width(70)
              .height(70)
              .fill('#FF9800')
              .onClick(() => {
                this.feedCat();
              })
            
            Text('喂食')
              .fontSize(14)
              .fontColor('#666666')
          }
          
          Column({ space: 5 }) {
            Circle()
              .width(70)
              .height(70)
              .fill('#4CAF50')
              .onClick(() => {
                this.playWithCat();
              })
            
            Text('玩耍')
              .fontSize(14)
              .fontColor('#666666')
          }
          
          Column({ space: 5 }) {
            Circle()
              .width(70)
              .height(70)
              .fill('#9C27B0')
              .onClick(() => {
                this.petCat();
              })
            
            Text('抚摸')
              .fontSize(14)
              .fontColor('#666666')
          }
          
          Column({ space: 5 }) {
            Circle()
              .width(70)
              .height(70)
              .fill('#2196F3')
              .onClick(() => {
                this.giveWater();
              })
            
            Text('喝水')
              .fontSize(14)
              .fontColor('#666666')
          }
        }
        .width('100%')
        .padding(20)
        .justifyContent(FlexAlign.Center)
      }
      .backgroundColor(Color.White)
      .borderRadius(16)
      .margin(16)
      
      Button('🏠 返回主页')
        .width('80%')
        .height(45)
        .backgroundColor('#3498DB')
        .fontColor(Color.White)
        .borderRadius(22)
        .onClick(() => {
          router.back();
        })
        .margin({ top: 20 })
    }
    .width('100%')
    .height('100%')
    .backgroundColor('#F5F5F5')
  }
}