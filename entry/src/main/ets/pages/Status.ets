import router from '@ohos.router';
import { CatAnimation, CatState } from '../components/CatAnimation';
import { MqttService, SensorData, DataListener, ConnState } from '../services/MqttService';

class MqttStatusListener implements DataListener {
  private owner: Status;
  constructor(owner: Status) { this.owner = owner; }
  onSensorData(data: SensorData): void {
    this.owner.handleSensorData(data);
  }
  onConnectionStateChange(state: ConnState, message: string): void {
    this.owner.handleConnectionChange(state, message);
  }
}

@Entry
@Component
struct Status {
  @State temperature: number = 25;
  @State humidity: number = 50;
  @State lightIntensity: number = 0;  // 光照(Lux)
  @State catState: string = 'normal';
  @State sensorStatus: string = '连接中...';
  @State lastUpdate: string = '--:--:--';
  @State internalCatState: CatState = CatState.NORMAL;
  
  private mqttService: MqttService = MqttService.getInstance();
  private mqttListener: MqttStatusListener | null = null;

  aboutToAppear(): void {
    this.initializeMqtt();
  }

  aboutToDisappear(): void {
    if (this.mqttListener) {
      this.mqttService.removeListener(this.mqttListener);
    }
  }

  private initializeMqtt(): void {
    this.mqttListener = new MqttStatusListener(this);
    this.mqttService.addListener(this.mqttListener);

    // 发起 MQTT 连接（订阅 gateway/sensor）
    this.mqttService.connect();
    this.sensorStatus = '连接中...';
  }

  handleSensorData(data: SensorData): void {
    this.temperature = data.temp;          // ← 真实的温度
    this.humidity = data.humi;            // ← 真实的湿度
    this.lightIntensity = data.light;     // ← 真实的光照(Lux)
    this.sensorStatus = '已连接 (MQTT)';

    // 根据真实温湿度判断猫猫状态
    if (data.temp < 15) {
      this.internalCatState = CatState.COLD;
      this.catState = 'cold';
    } else if (data.temp > 35) {
      this.internalCatState = CatState.HOT;
      this.catState = 'hot';
    } else if (data.humi > 80) {
      this.internalCatState = CatState.HUMID;
      this.catState = 'humid';
    } else if (data.humi < 30) {
      this.catState = 'dry';
      this.internalCatState = CatState.NORMAL;
    } else {
      this.internalCatState = CatState.NORMAL;
      this.catState = 'normal';
    }

    const date = new Date(data.timestamp);
    this.lastUpdate = `${date.getHours().toString().padStart(2, '0')}:${date.getMinutes().toString().padStart(2, '0')}:${date.getSeconds().toString().padStart(2, '0')}`;
  }

  handleConnectionChange(state: ConnState, message: string): void {
    if (state === ConnState.CONNECTED) {
      this.sensorStatus = '已连接 (MQTT)';
    } else if (state === ConnState.ERROR) {
      this.sensorStatus = '连接失败';
    } else {
      this.sensorStatus = message;
    }
  }

  handleSensorError(error: string): void {
    console.error('MQTT错误:', error);
    this.sensorStatus = '读取异常';
  }

  private getTemperatureColor(): ResourceColor {
    if (this.temperature < 15) return '#3498DB';
    if (this.temperature > 30) return '#E74C3C';
    return '#4CAF50';
  }

  private getHumidityColor(): ResourceColor {
    if (this.humidity < 30) return '#E74C3C';
    if (this.humidity > 80) return '#3498DB';
    return '#4CAF50';
  }

  private getStateIcon(): string {
    switch (this.catState) {
      case 'cold': return '🥶';
      case 'hot': return '😰';
      case 'humid': return '💦';
      case 'dry': return '🌵';
      default: return '😊';
    }
  }

  private getStateText(): string {
    switch (this.catState) {
      case 'cold': return '寒冷';
      case 'hot': return '炎热';
      case 'humid': return '潮湿';
      case 'dry': return '干燥';
      default: return '舒适';
    }
  }

  private getSuggestion(): string {
    switch (this.catState) {
      case 'cold': return '建议开启暖气或穿上保暖衣物';
      case 'hot': return '建议开启空调或风扇降温';
      case 'humid': return '建议开启除湿机';
      case 'dry': return '建议使用加湿器';
      default: return '环境舒适，保持现状';
    }
  }

  private getTemperatureLevel(): number {
    return Math.min(100, Math.max(0, ((this.temperature + 10) / 55) * 100));
  }

  private getHumidityLevel(): number {
    return this.humidity;
  }

  build() {
    Column({ space: 0 }) {
      Row({ space: 0 }) {
        Text('📊 状态监控')
          .fontSize(24)
          .fontWeight(FontWeight.Bold)
          .fontColor('#333333')
      }
      .width('100%')
      .padding(20)
      .backgroundColor('#FAFAFA')
      
      Stack({ alignContent: Alignment.Center }) {
        Column({ space: 0 }) {
          CatAnimation({ catState: $internalCatState })
            .width(200)
            .height(150)
        }
      }
      .backgroundColor('#E3F2FD')
      .borderRadius(20)
      .padding(20)
      .margin({ top: 16, left: 16, right: 16 })

      Column({ space: 0 }) {
        Text('传感器状态')
          .fontSize(16)
          .fontWeight(FontWeight.Bold)
          .fontColor('#333333')
          .width('100%')
          .padding({ left: 20, top: 15 })
        
        Row({ space: 10 }) {
          Circle()
            .width(12)
            .height(12)
            .fill(this.sensorStatus.includes('已连接') ? '#4CAF50' : '#E74C3C')
          
          Text(this.sensorStatus)
            .fontSize(14)
            .fontColor('#666666')
        }
        .padding(15)
        
        Row({ space: 10 }) {
          Text('最后更新')
            .fontSize(14)
            .fontColor('#666666')
            .width(60)
          
          Text(this.lastUpdate)
            .fontSize(14)
            .fontColor('#333333')
        }
        .padding({ left: 15, right: 15, bottom: 15 })
      }
      .backgroundColor(Color.White)
      .borderRadius(16)
      .margin({ top: 16, left: 16, right: 16 })
      
      Column({ space: 0 }) {
        Text('🌡️ 温度')
          .fontSize(16)
          .fontWeight(FontWeight.Bold)
          .fontColor('#333333')
          .width('100%')
          .padding({ left: 20, top: 15 })
        
        Row({ space: 10 }) {
          Text(`${this.temperature.toFixed(1)}°C`)
            .fontSize(32)
            .fontWeight(FontWeight.Bold)
            .fontColor(this.getTemperatureColor())
        }
        .padding(15)
        
        Stack({ alignContent: Alignment.Center }) {
          Row({ space: 2 }) {
            ForEach([0, 1, 2, 3, 4, 5, 6, 7, 8, 9], (index: number) => {
              Column({ space: 0 }) {
                Circle()
                  .width(10)
                  .height(10)
                  .fill(index < Math.floor(this.getTemperatureLevel() / 10) ? this.getTemperatureColor() : '#E0E0E0')
              }
            })
          }
        }
        .width('100%')
        .padding({ left: 15, right: 15, bottom: 15 })
      }
      .backgroundColor(Color.White)
      .borderRadius(16)
      .margin(16)
      
      Column({ space: 0 }) {
        Text('💧 湿度')
          .fontSize(16)
          .fontWeight(FontWeight.Bold)
          .fontColor('#333333')
          .width('100%')
          .padding({ left: 20, top: 15 })
        
        Row({ space: 10 }) {
          Text(`${this.humidity}%`)
            .fontSize(32)
            .fontWeight(FontWeight.Bold)
            .fontColor(this.getHumidityColor())
        }
        .padding(15)
        
        Stack({ alignContent: Alignment.Center }) {
          Row({ space: 2 }) {
            ForEach([0, 1, 2, 3, 4, 5, 6, 7, 8, 9], (index: number) => {
              Column({ space: 0 }) {
                Circle()
                  .width(10)
                  .height(10)
                  .fill(index < Math.floor(this.getHumidityLevel() / 10) ? this.getHumidityColor() : '#E0E0E0')
              }
            })
          }
        }
        .width('100%')
        .padding({ left: 15, right: 15, bottom: 15 })
      }
      .backgroundColor(Color.White)
      .borderRadius(16)
      .margin(16)
      
      // ===== 光照强度（MQTT 实时数据）=====
      Column({ space: 0 }) {
        Text('☀️ 光照强度')
          .fontSize(16)
          .fontWeight(FontWeight.Bold)
          .fontColor('#333333')
          .width('100%')
          .padding({ left: 20, top: 15 })

        Row({ space: 10 }) {
          Text(`${this.lightIntensity} Lux`)
            .fontSize(32)
            .fontWeight(FontWeight.Bold)
            .fontColor(this.lightIntensity < 500 ? '#FF9800' :
              this.lightIntensity > 2000 ? '#FF5722' : '#4CAF50')
        }
        .padding(15)

        Stack({ alignContent: Alignment.Center }) {
          Row({ space: 2 }) {
            ForEach([0, 1, 2, 3, 4, 5, 6, 7, 8, 9], (index: number) => {
              Column({ space: 0 }) {
                Circle()
                  .width(10)
                  .height(10)
                  .fill(index < Math.floor(Math.min(100, this.lightIntensity / 30)) ?
                    '#FF9800' : '#E0E0E0')
              }
            })
          }
        }
        .width('100%')
        .padding({ left: 15, right: 15, bottom: 15 })
      }
      .backgroundColor(Color.White)
      .borderRadius(16)
      .margin(16)

      Column({ space: 0 }) {
        Text('🐱 小猫状态')
          .fontSize(16)
          .fontWeight(FontWeight.Bold)
          .fontColor('#333333')
          .width('100%')
          .padding({ left: 20, top: 15 })
        
        Row({ space: 10 }) {
          Text(this.getStateIcon())
            .fontSize(40)
          
          Column({ space: 5 }) {
            Text(this.getStateText())
              .fontSize(18)
              .fontWeight(FontWeight.Bold)
              .fontColor('#333333')
            
            Text(this.getSuggestion())
              .fontSize(13)
              .fontColor('#666666')
              .width(200)
          }
        }
        .padding({ left: 15, right: 15, bottom: 15 })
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