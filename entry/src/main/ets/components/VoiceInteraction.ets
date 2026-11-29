/**
 * 语音麦克风按钮
 * 灰色→点击→变紫开始录音→紫色脉冲（识别中）→气泡回答或错误提示
 */
import { speechService, SpeechResultListener, parseAIResponse, ParsedAIResponse } from '../services/SpeechService';
import { deepSeekService } from '../services/DeepSeekService';

class VoiceInteractionListener implements SpeechResultListener {
  private owner: VoiceInteraction;

  constructor(owner: VoiceInteraction) {
    this.owner = owner;
  }

  onStart(): void {
    this.owner.onListenStart();
  }

  onResult(text: string): void {
    if (text.trim().length > 0) {
      this.owner.onListenResult(text);
    }
  }

  onError(error: string): void {
    this.owner.onListenError(error);
  }

  onStop(): void {
    this.owner.onListenStop();
  }
}

@Component
export struct VoiceInteraction {
  @Link voiceBubbleText: string;
  @Link catActionText: string;
  @State isRecording: boolean = false;
  @State isProcessing: boolean = false;
  private listener: VoiceInteractionListener = new VoiceInteractionListener(this);

  onListenStart(): void {
    this.isRecording = true;
    this.isProcessing = false;
  }

  onListenResult(text: string): void {
    this.isProcessing = true;
    deepSeekService.sendMessage(text).then(async (response: string) => {
      // 解析AI回复，分离说话和动作
      const parsed: ParsedAIResponse = parseAIResponse(response);
      this.voiceBubbleText = parsed.speak || response;
      if (parsed.action.length > 0) {
        this.catActionText = parsed.action;
        // 动作文字3秒后自动消失
        setTimeout(() => {
          this.catActionText = '';
        }, 3000);
      }
      this.isRecording = false;
      try {
        // TTS只读说话部分，不读动作
        await speechService.speak(parsed.speak || response);
      } catch (e) {
        console.error('TTS播放失败');
      }
      this.isProcessing = false;
      // 气泡按字数自动消失：每字100ms，最少3秒，最多15秒
      const speakLen: number = (parsed.speak || response).length;
      const bubbleDuration: number = Math.max(3000, Math.min(15000, speakLen * 100));
      setTimeout(() => {
        this.voiceBubbleText = '';
      }, bubbleDuration);
    }).catch(() => {
      this.voiceBubbleText = '喵~ 脑子卡住了，再试一次~';
      this.isRecording = false;
      this.isProcessing = false;
      setTimeout(() => {
        this.voiceBubbleText = '';
      }, 3000);
    });
  }

  onListenError(error: string): void {
    this.voiceBubbleText = error;
    this.isRecording = false;
    this.isProcessing = false;
    setTimeout(() => {
      this.voiceBubbleText = '';
    }, 3000);
  }

  onListenStop(): void {
    this.isRecording = false;
    this.isProcessing = false;
  }

  build() {
    Column({ space: 4 }) {
      Stack({ alignContent: Alignment.Center }) {
        if (this.isRecording) {
          // 录音中 - 紫色玻璃质感
          Circle()
            .width(50).height(50)
            .fill('rgba(156, 39, 176, 0.4)')
            .border({ width: 2, color: 'rgba(156, 39, 176, 0.6)' })
            .shadow({ radius: 6, color: 'rgba(156, 39, 176, 0.2)', offsetX: 0, offsetY: 2 })
          // 高光层
          Circle().width(46).height(46).fill('rgba(255, 255, 255, 0.2)')
          // 脉冲效果
          Circle()
            .width(56).height(56)
            .fill('transparent')
            .border({ width: 2, color: 'rgba(156, 39, 176, 0.4)' })
            .opacity(0.5)
          Text('🎤').fontSize(22).fontColor('#9C27B0')
        } else if (this.isProcessing) {
          // 处理中 - 橙色玻璃质感
          Circle()
            .width(50).height(50)
            .fill('rgba(255, 152, 0, 0.4)')
            .border({ width: 2, color: 'rgba(255, 152, 0, 0.6)' })
            .shadow({ radius: 6, color: 'rgba(255, 152, 0, 0.2)', offsetX: 0, offsetY: 2 })
          Circle().width(46).height(46).fill('rgba(255, 255, 255, 0.2)')
          LoadingProgress().width(20).height(20).color('#FF9800')
        } else {
          // 空闲状态 - 灰色玻璃质感
          Circle()
            .width(50).height(50)
            .fill('rgba(189, 189, 189, 0.4)')
            .border({ width: 2, color: 'rgba(189, 189, 189, 0.5)' })
            .shadow({ radius: 6, color: 'rgba(0, 0, 0, 0.1)', offsetX: 0, offsetY: 2 })
          Circle().width(46).height(46).fill('rgba(255, 255, 255, 0.2)')
          Text('🎤').fontSize(22).fontColor('#BDBDBD').opacity(0.7)
        }
      }
      .onClick(() => {
        if (this.isRecording) {
          speechService.stopListening();
        } else if (!this.isProcessing) {
          speechService.startListening(this.listener);
        }
      })

      if (this.isRecording) {
        Text('录音中...').fontSize(9).fontColor('#9C27B0').fontWeight(FontWeight.Medium)
      } else if (this.isProcessing) {
        Text('猫猫说话中...').fontSize(9).fontColor('#FF9800').fontWeight(FontWeight.Medium)
      }
    }
  }
}
