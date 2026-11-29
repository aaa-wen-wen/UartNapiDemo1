import router from '@ohos.router';
import { MqttService, SensorData, DataListener, ConnState } from '../services/MqttService';
import { deepSeekService } from '../services/DeepSeekService';

class SensorListener implements DataListener {
  private owner: SensorDataPage;
  constructor(o: SensorDataPage) { this.owner = o; }
  onSensorData(d: SensorData): void {
    // 数据归零时跳过，保持上次显示的值
    if (d.temp !== 0 || d.humi !== 0 || d.light !== 0) {
      this.owner.temp = d.temp;
      this.owner.humi = d.humi;
      this.owner.light = d.light;
    }
    this.owner.connected = true;
    this.owner.count++;
    const now = new Date(d.timestamp);
    this.owner.time = now.getHours().toString().padStart(2,'0') + ':' +
      now.getMinutes().toString().padStart(2,'0') + ':' +
      now.getSeconds().toString().padStart(2,'0');
  }
  onConnectionStateChange(s: ConnState): void {
    this.owner.connected = (s === ConnState.CONNECTED);
  }
}

@Entry
@Component
struct SensorDataPage {
  @State temp: number = 0;
  @State humi: number = 0;
  @State light: number = 0;
  @State connected: boolean = false;
  @State time: string = '--:--:--';
  @State count: number = 0;
  @State aiText: string = '';
  @State aiLoading: boolean = false;
  private mqtt: MqttService = MqttService.getInstance();
  private listener: SensorListener = new SensorListener(this);

  aboutToAppear(): void {
    this.mqtt.addListener(this.listener);
    if (this.mqtt.state !== ConnState.CONNECTED) {
      this.mqtt.connect();
    }
  }

  aboutToDisappear(): void {
    this.mqtt.removeListener(this.listener);
  }

  async doAiAnalysis(): Promise<void> {
    this.aiLoading = true;
    this.aiText = '';
    try {
      const prompt = '当前环境数据：温度' + this.temp.toFixed(1) + '°C，湿度' +
        this.humi + '%，光照' + this.light + 'Lux。请用猫咪的口吻（带喵~）简要分析当前环境是否舒适，' +
        '给出1-2条建议，总共不超过80字。';
      const result = await deepSeekService.sendMessage(prompt);
      this.aiText = result;
      deepSeekService.clearHistory(); // 不保留分析历史
    } catch (_e) {
      this.aiText = '喵~ 分析失败，请稍后再试~';
    }
    this.aiLoading = false;
  }

  tempColor(): string {
    if (this.temp < 15) return '#2196F3';
    if (this.temp > 30) return '#F44336';
    return '#4CAF50';
  }

  humiColor(): string {
    if (this.humi < 30) return '#FF9800';
    if (this.humi > 80) return '#2196F3';
    return '#4CAF50';
  }

  lightColor(): string {
    if (this.light < 500) return '#FF9800';
    if (this.light > 2000) return '#F44336';
    return '#4CAF50';
  }

  build() {
    Column() {
      // 顶栏
      Row() {
        Text('← 返回').fontSize(16).fontColor('#4CAF50')
          .onClick(() => router.back())
        Blank()
        Row({ space: 6 }) {
          Circle().width(8).height(8).fill(this.connected ? '#4CAF50' : '#F44336')
          Text(this.connected ? '已连接' : '未连接')
            .fontSize(13).fontColor(this.connected ? '#4CAF50' : '#F44336')
        }
      }.width('100%').padding(16)

      Text(this.time + '  收到 ' + this.count + ' 条')
        .fontSize(11).fontColor('#AAA').width('100%').padding({ left: 16 })

      // 温度
      Column() {
        Text('温度').fontSize(14).fontColor('#888')
        Text(this.temp.toFixed(1) + ' °C')
          .fontSize(56).fontWeight(FontWeight.Bold).fontColor(this.tempColor())
      }.width('90%').padding(24).backgroundColor('#FFFFFF').borderRadius(16).margin({ top: 12 })

      // 湿度
      Column() {
        Text('湿度').fontSize(14).fontColor('#888')
        Text(this.humi + ' %')
          .fontSize(56).fontWeight(FontWeight.Bold).fontColor(this.humiColor())
      }.width('90%').padding(24).backgroundColor('#FFFFFF').borderRadius(16).margin({ top: 12 })

      // 光照
      Column() {
        Text('光照').fontSize(14).fontColor('#888')
        Text(this.light + ' Lux')
          .fontSize(56).fontWeight(FontWeight.Bold).fontColor(this.lightColor())
      }.width('90%').padding(24).backgroundColor('#FFFFFF').borderRadius(16).margin({ top: 12 })

      // AI 智能分析
      Column() {
        Row() {
          Text('🤖 AI 环境分析').fontSize(15).fontWeight(FontWeight.Bold).fontColor('#333')
          Blank()
          Text('分析').fontSize(13).fontColor('#FFFFFF')
            .padding({ left: 16, right: 16, top: 6, bottom: 6 })
            .backgroundColor(this.aiLoading ? '#CCC' : '#9C27B0')
            .borderRadius(14)
            .onClick(() => { if (!this.aiLoading) this.doAiAnalysis(); })
        }.width('100%')

        if (this.aiLoading) {
          Row({ space: 6 }) {
            LoadingProgress().width(16).height(16).color('#9C27B0')
            Text('喵~ 分析中...').fontSize(13).fontColor('#9C27B0')
          }.margin({ top: 10 })
        }

        if (this.aiText.length > 0) {
          Row() {
            Text('🐱').fontSize(18)
            Text(this.aiText)
              .fontSize(13).fontColor('#555')
              .layoutWeight(1).margin({ left: 6 })
          }
          .margin({ top: 10 }).padding(10)
          .backgroundColor('#F5F0FF').borderRadius(10)
          .width('100%')
        }
      }
      .width('90%').padding(16).backgroundColor('#FFFFFF').borderRadius(16).margin({ top: 12 })

      Blank()

      Text('数据来源: MQTT 124.222.110.29 → gateway/sensor')
        .fontSize(10).fontColor('#CCC').padding(12)
    }
    .width('100%').height('100%').backgroundColor('#F5F6F8')
  }
}
