/**
 * AI对话对话框组件（支持语音输入）
 */
import { deepSeekService, ChatMessage } from '../services/DeepSeekService';
import { speechService, SpeechResultListener, parseAIResponse, ParsedAIResponse } from '../services/SpeechService';

class AIChatSpeechListener implements SpeechResultListener {
  private owner: AIChatDialog;

  constructor(owner: AIChatDialog) {
    this.owner = owner;
  }

  onStart(): void {
    this.owner.recordingTip = '聆听中...';
  }

  onResult(text: string): void {
    if (text.trim().length > 0) {
      this.owner.inputText = text;
      this.owner.isRecording = false;
      this.owner.recordingTip = '';
      this.owner.sendMessage();
    }
  }

  onError(error: string): void {
    this.owner.recordingTip = '';
    this.owner.isRecording = false;
  }

  onStop(): void {
    this.owner.isRecording = false;
    this.owner.recordingTip = '';
  }
}

@Component
export struct AIChatDialog {
  @Link showDialog: boolean;
  @State inputText: string = '';
  @State responseText: string = '';
  @State isLoading: boolean = false;
  @State messages: ChatMessage[] = [];
  @State isRecording: boolean = false;
  @State autoPlayVoice: boolean = true;
  @State recordingTip: string = '';

  build() {
    if (this.showDialog) {
      Stack({ alignContent: Alignment.TopStart }) {
        // 背景遮罩
        Row()
          .width('100%')
          .height('100%')
          .backgroundColor('#00000050')
          .onClick(() => {
            this.closeDialog();
          })

        // 对话框
        Column() {
          // 标题栏
          Row() {
            Text('🐱 喵喵AI助手')
              .fontSize(18)
              .fontColor('#9C27B0')
              .fontWeight(FontWeight.Bold)
            Blank()
            // 语音朗读开关
            Text(this.autoPlayVoice ? '🔊' : '🔇')
              .fontSize(16)
              .fontColor(this.autoPlayVoice ? '#9C27B0' : '#999999')
              .onClick(() => {
                this.autoPlayVoice = !this.autoPlayVoice;
                if (!this.autoPlayVoice) {
                  speechService.stopSpeaking();
                }
              })
              .margin({ right: 10 })
            Text('✕')
              .fontSize(20)
              .fontColor('#666666')
              .onClick(() => {
                this.closeDialog();
              })
          }
          .width('100%')
          .height(40)
          .padding({ left: 15, right: 15 })
          .backgroundColor('#FFFFFF')

          // 消息列表
          Scroll() {
            Column({ space: 10 }) {
              ForEach(this.messages, (msg: ChatMessage) => {
                if (msg.role === 'assistant') {
                  Stack({ alignContent: Alignment.TopStart }) {
                    Text(msg.content)
                      .fontSize(14)
                      .fontColor('#333333')
                      .width(260)
                      .padding(12)
                      .backgroundColor('#F5F5F5')
                      .borderRadius(12)
                      .copyOption(CopyOptions.InApp)
                    Text('🐱')
                      .fontSize(20)
                      .position({ x: -25, y: 0 })
                  }
                } else if (msg.role === 'user') {
                  Stack({ alignContent: Alignment.TopEnd }) {
                    Text(msg.content)
                      .fontSize(14)
                      .fontColor('#FFFFFF')
                      .width(260)
                      .padding(12)
                      .backgroundColor('#9C27B0')
                      .borderRadius(12)
                  }
                }
              })

              // 录音状态提示
              if (this.isRecording) {
                Row({ space: 8 }) {
                  Text('🔴')
                    .fontSize(14)
                  Text(this.recordingTip || '聆听中...')
                    .fontSize(13)
                    .fontColor('#DC2626')
                }
                .padding({ top: 8, bottom: 8, left: 15, right: 15 })
                .width('100%')
                .justifyContent(FlexAlign.Center)
              }

              // 加载提示
              if (this.isLoading) {
                Row() {
                  LoadingProgress().width(20).height(20).color('#9C27B0')
                  Text(' 喵~ 思考中...').fontSize(12).fontColor('#9C27B0')
                }
              }
            }
            .width('100%')
            .padding(15)
          }
          .width('100%')
          .height(300)

          // 输入区域
          Row() {
            TextInput({ placeholder: '输入或语音说话...', text: this.inputText })
              .width(180)
              .height(40)
              .backgroundColor('#F0F0F0')
              .borderRadius(8)
              .type(InputType.Normal)
              .enterKeyType(EnterKeyType.Send)
              .enabled(!this.isRecording)
              .onChange((value: string) => {
                this.inputText = value;
              })
              .onSubmit(() => {
                if (!this.isRecording && this.inputText.trim().length > 0) {
                  this.sendMessage();
                }
              })

            // 语音输入按钮
            Button() {
              Text(this.isRecording ? '⏹' : '🎤')
                .fontSize(18)
            }
            .width(40)
            .height(40)
            .backgroundColor(this.isRecording ? '#DC2626' : '#9C27B0')
            .borderRadius(20)
            .onClick(() => {
              if (this.isRecording) {
                this.stopRecording();
              } else {
                this.startRecording();
              }
            })

            Button('发送')
              .width(60)
              .height(40)
              .backgroundColor('#9C27B0')
              .fontColor('#FFFFFF')
              .borderRadius(8)
              .enabled(!this.isLoading && !this.isRecording && this.inputText.trim().length > 0)
              .onClick(() => {
                this.sendMessage();
              })
          }
          .width('100%')
          .height(60)
          .padding({ left: 15, right: 15 })
          .backgroundColor('#FFFFFF')
          .borderRadius({ bottomLeft: 15, bottomRight: 15 })
        }
        .width(340)
        .height(430)
        .backgroundColor('#FFFFFF')
        .borderRadius(15)
        .shadow({ radius: 10, color: '#00000040', offsetX: 0, offsetY: 5 })
        .position({ x: 20, y: 110 })
      }
    }
  }

  startRecording(): void {
    this.isRecording = true;
    this.recordingTip = '准备中...';

    speechService.startListening(new AIChatSpeechListener(this));
  }

  stopRecording(): void {
    speechService.stopListening();
    this.isRecording = false;
    this.recordingTip = '';
  }

  async sendMessage() {
    if (!this.inputText.trim() || this.isLoading) return;

    const userMsg: ChatMessage = {
      role: 'user',
      content: this.inputText
    };
    this.messages.push(userMsg);
    this.isLoading = true;
    this.inputText = '';

    try {
      const response = await deepSeekService.sendMessage(userMsg.content);
      // 解析AI回复，分离说话和动作
      const parsed: ParsedAIResponse = parseAIResponse(response);
      const displayText: string = parsed.speak || response;
      const assistantMsg: ChatMessage = {
        role: 'assistant',
        content: displayText
      };
      this.messages.push(assistantMsg);

      // 如果有动作描述，追加一条特殊消息
      if (parsed.action.length > 0) {
        const actionMsg: ChatMessage = {
          role: 'assistant',
          content: '🐱 ' + parsed.action
        };
        this.messages.push(actionMsg);
      }

      // 自动语音朗读回复（只读对话部分，不读动作）
      if (this.autoPlayVoice && displayText.length > 0) {
        speechService.speak(displayText);
      }
    } catch (error) {
      const errorMsg: ChatMessage = {
        role: 'assistant',
        content: '喵~ 出错了，请稍后再试~'
      };
      this.messages.push(errorMsg);
    }

    this.isLoading = false;
  }

  closeDialog() {
    speechService.stopSpeaking();
    if (this.isRecording) {
      speechService.stopListening();
    }
    this.isRecording = false;
    this.showDialog = false;
    this.inputText = '';
    this.responseText = '';
    this.messages = [];
    deepSeekService.clearHistory();
  }
}

/**
 * AI聊天按钮组件
 */
@Component
export struct AIChatButton {
  @Link showDialog: boolean;
  @Prop catX: number = -1;
  @Prop catY: number = -1;

  build() {
    Stack({ alignContent: Alignment.Center }) {
      Row().width(50).height(50).backgroundColor('#9C27B0').borderRadius(25)
        .shadow({ radius: 6, color: '#00000030', offsetX: 0, offsetY: 3 })
      Text('🤖').fontSize(24)
    }
    .position({
      x: (this.catX >= 0 && this.catY >= 0) ? this.catX + 25 : 330,
      y: (this.catX >= 0 && this.catY >= 0) ? this.catY - 35 : 10
    })
    .onClick(() => {
      this.showDialog = true;
    })
  }
}
