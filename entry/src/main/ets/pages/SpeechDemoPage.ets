/**
 * 语音服务调用示例页面 - SC3568HA方案A
 *
 * 展示:
 *   1. 点击"🎤开始录音" → VisualVoiceRecognizer采集 → 云端ASR → 显示文字
 *   2. 点击"🔊播放语音" → 云端TTS合成 → AudioRenderer播放
 *
 * 使用说明:
 *   1. 替换SpeechService.ets中的BAIDU_APP_ID/BAIDU_API_KEY/BAIDU_SECRET_KEY
 *      百度语音控制台: https://console.bce.baidu.com/ai/#/ai/speech/overview
 *      → 创建应用 → 勾选"短语音识别标准版"和"语音合成" → 获取AppID/API Key/Secret Key
 *   2. 确保module.json5已添加:
 *      - ohos.permission.MICROPHONE (已存在)
 *      - ohos.permission.INTERNET  (已存在)
 */
import { speechService, SpeechResultListener } from '../services/SpeechService';
import { promptAction } from '@kit.ArkUI';

@Component
export struct SpeechDemoPage {
  @State recognizedText: string = '';
  @State isRecording: boolean = false;
  @State isPlaying: boolean = false;
  @State ttsText: string = '你好，我是你的小猫咪助手！';

  private listener: SpeechResultListener = {
    onStart: (): void => {
      this.isRecording = true;
    },
    onResult: (text: string): void => {
      this.recognizedText = text;
      this.isRecording = false;
      promptAction.showToast({ message: '识别结果: ' + text, duration: 3000 });
    },
    onError: (error: string): void => {
      this.isRecording = false;
      promptAction.showToast({ message: '语音识别失败: ' + error, duration: 3000 });
    },
    onStop: (): void => {
      this.isRecording = false;
    }
  };

  build() {
    Column({ space: 20 }) {
      // 标题
      Text('语音功能测试')
        .fontSize(24)
        .fontWeight(FontWeight.Bold)
        .fontColor('#9C27B0')
        .margin({ top: 30 })

      // 录音区域
      Column({ space: 10 }) {
        Text('语音识别 (ASR)')
          .fontSize(16)
          .fontWeight(FontWeight.Medium)

        Button(this.isRecording ? '⏹ 录音中...点击停止' : '🎤 开始录音')
          .width(200)
          .height(50)
          .backgroundColor(this.isRecording ? '#DC2626' : '#9C27B0')
          .fontSize(16)
          .borderRadius(25)
          .onClick(() => {
            if (this.isRecording) {
              speechService.stopListening();
            } else {
              speechService.startListening(this.listener);
            }
          })

        // 识别结果
        if (this.recognizedText.length > 0) {
          Column() {
            Text('识别结果:')
              .fontSize(12)
              .fontColor('#888888')
            Text(this.recognizedText)
              .fontSize(16)
              .fontColor('#333333')
              .padding(10)
              .backgroundColor('#F5F5F5')
              .borderRadius(8)
              .width('100%')
          }
          .width('100%')
          .padding(10)
        }
      }
      .width('100%')
      .padding(20)
      .backgroundColor('#F3E5F5')
      .borderRadius(16)

      // TTS区域
      Column({ space: 10 }) {
        Text('语音合成 (TTS)')
          .fontSize(16)
          .fontWeight(FontWeight.Medium)

        TextInput({ placeholder: '输入要播放的文字', text: this.ttsText })
          .width('100%')
          .height(45)
          .backgroundColor('#FFFFFF')
          .borderRadius(8)
          .onChange((value: string) => {
            this.ttsText = value;
          })

        Button(this.isPlaying ? '🔊 播放中...' : '🔊 播放语音')
          .width(200)
          .height(50)
          .backgroundColor(this.isPlaying ? '#FF9800' : '#4CAF50')
          .fontSize(16)
          .borderRadius(25)
          .enabled(!this.isPlaying)
          .onClick(() => {
            if (this.ttsText.trim().length > 0) {
              this.isPlaying = true;
              speechService.speak(this.ttsText).then(() => {
                this.isPlaying = false;
              }).catch(() => {
                this.isPlaying = false;
              });
            }
          })
      }
      .width('100%')
      .padding(20)
      .backgroundColor('#E8F5E9')
      .borderRadius(16)

      // 状态提示
      Text('当前服务状态: ' + (speechService.isAvailable ? '✅ 可用' : '❌ 不可用'))
        .fontSize(12)
        .fontColor('#888888')

      Text('注意: 需要配置百度API密钥才能使用')
        .fontSize(11)
        .fontColor('#FF5722')
    }
    .width('100%')
    .height('100%')
    .padding(16)
    .backgroundColor('#FFFFFF')
  }
}
