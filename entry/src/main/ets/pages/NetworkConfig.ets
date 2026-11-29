import router from '@ohos.router';
import promptAction from '@ohos.promptAction';
import * as uart from 'libentry.so';

@Entry
@Component
struct NetworkConfig {
  @State devicePath: string = '/dev/ttyS3';
  @State baudRate: number = 115200;
  @State sendData: string = 'Hello UART';
  @State receivedData: string = '';
  @State isUartOpened: boolean = false;
  @State timeoutMs: number = 1000;
  @State logMessages: string[] = [];

  aboutToAppear(): void {
    if (uart !== undefined && uart !== null) {
      const keys: string[] = Object.keys(uart);
      this.addLog(`libentry.so 已加载, 方法: ${keys.join(', ')}`);
    } else {
      this.addLog('警告: libentry.so 未加载，uart 为 undefined');
    }
  }

  // ========== 工具方法（与 UartNapiDemo1 完全一致） ==========

  stringToUint8Array(str: string): Uint8Array {
    const arr = new Uint8Array(str.length);
    for (let i = 0; i < str.length; i++) {
      arr[i] = str.charCodeAt(i);
    }
    return arr;
  }

  uint8ArrayToString(array: Uint8Array): string {
    let result = '';
    for (let i = 0; i < array.length; i++) {
      result += String.fromCharCode(array[i]);
    }
    return result;
  }

  addLog(message: string): void {
    const timestamp = new Date().toLocaleTimeString();
    this.logMessages.push(`[${timestamp}] ${message}`);
    if (this.logMessages.length > 50) {
      this.logMessages = this.logMessages.slice(-50);
    }
  }

  // ========== 串口操作（与 UartNapiDemo1 完全一致） ==========

  // 检查 libentry.so 是否加载
  private checkUart(): boolean {
    if (!uart || typeof uart.openUart !== 'function') {
      this.addLog('错误: libentry.so 未加载');
      promptAction.showToast({ message: '串口模块未加载', duration: 2000 });
      return false;
    }
    return true;
  }

  openUart(): void {
    if (!uart || typeof uart.openUart !== 'function') {
      this.addLog('错误: libentry.so 未加载，无法打开串口');
      promptAction.showToast({ message: '串口模块未加载', duration: 2000 });
      return;
    }
    try {
      const success = uart.openUart(this.devicePath, this.baudRate);
      this.isUartOpened = success;
      if (success) {
        this.addLog(`串口打开成功: ${this.devicePath}, 波特率: ${this.baudRate}`);
        promptAction.showToast({ message: '串口打开成功', duration: 2000 });
      } else {
        this.addLog('串口打开失败');
        promptAction.showToast({ message: '串口打开失败', duration: 2000 });
      }
    } catch (error) {
      this.addLog(`打开串口异常: ${error}`);
      promptAction.showToast({ message: '打开串口异常', duration: 2000 });
    }
  }

  closeUart(): void {
    if (!uart || typeof uart.closeUart !== 'function') return;
    try {
      uart.closeUart();
      this.isUartOpened = false;
      this.addLog('串口已关闭');
      promptAction.showToast({ message: '串口已关闭', duration: 2000 });
    } catch (error) {
      this.addLog(`关闭串口异常: ${error}`);
      promptAction.showToast({ message: '关闭串口异常', duration: 2000 });
    }
  }

  sendUartData(): void {
    if (!this.checkUart()) return;
    if (!this.isUartOpened) {
      promptAction.showToast({ message: '请先打开串口', duration: 2000 });
      return;
    }
    if (!this.sendData) {
      promptAction.showToast({ message: '请输入要发送的数据', duration: 2000 });
      return;
    }
    try {
      const dataArray = this.stringToUint8Array(this.sendData);
      const success = uart.writeData(dataArray);
      if (success) {
        this.addLog(`发送数据: ${this.sendData}`);
        promptAction.showToast({ message: '数据发送成功', duration: 2000 });
      } else {
        this.addLog('数据发送失败');
        promptAction.showToast({ message: '数据发送失败', duration: 2000 });
      }
    } catch (error) {
      this.addLog(`发送数据异常: ${error}`);
      promptAction.showToast({ message: '发送数据异常', duration: 2000 });
    }
  }

  sendHexData(): void {
    if (!this.checkUart()) return;
    if (!this.isUartOpened) {
      promptAction.showToast({ message: '请先打开串口', duration: 2000 });
      return;
    }
    const hexString = this.sendData.replace(/\s/g, '');
    if (!hexString) {
      promptAction.showToast({ message: '请输入16进制数据', duration: 2000 });
      return;
    }
    if (!/^[0-9A-Fa-f]+$/.test(hexString) || hexString.length % 2 !== 0) {
      promptAction.showToast({ message: '16进制数据格式错误', duration: 2000 });
      return;
    }
    try {
      const dataArray = new Uint8Array(hexString.length / 2);
      for (let i = 0; i < hexString.length; i += 2) {
        dataArray[i / 2] = parseInt(hexString.substr(i, 2), 16);
      }
      const success = uart.writeData(dataArray);
      if (success) {
        this.addLog(`发送16进制数据: ${hexString}`);
        promptAction.showToast({ message: '16进制数据发送成功', duration: 2000 });
      } else {
        this.addLog('16进制数据发送失败');
        promptAction.showToast({ message: '16进制数据发送失败', duration: 2000 });
      }
    } catch (error) {
      this.addLog(`发送16进制数据异常: ${error}`);
      promptAction.showToast({ message: '发送16进制数据异常', duration: 2000 });
    }
  }

  sendDataWithCRLF(): void {
    if (!this.checkUart()) return;
    if (!this.isUartOpened) {
      promptAction.showToast({ message: '请先打开串口', duration: 2000 });
      return;
    }
    if (!this.sendData) {
      promptAction.showToast({ message: '请输入要发送的数据', duration: 2000 });
      return;
    }
    try {
      const dataWithCRLF = this.sendData + '\r\n';
      const dataArray = this.stringToUint8Array(dataWithCRLF);
      const success = uart.writeData(dataArray);
      if (success) {
        this.addLog(`发送数据(带回车换行): ${this.sendData}`);
        promptAction.showToast({ message: '数据发送成功', duration: 2000 });
      } else {
        this.addLog('数据发送失败');
        promptAction.showToast({ message: '数据发送失败', duration: 2000 });
      }
    } catch (error) {
      this.addLog(`发送数据异常: ${error}`);
      promptAction.showToast({ message: '发送数据异常', duration: 2000 });
    }
  }

  readUartData(): void {
    if (!this.checkUart()) return;
    if (!this.isUartOpened) {
      promptAction.showToast({ message: '请先打开串口', duration: 2000 });
      return;
    }
    try {
      const dataArray = uart.readData(this.timeoutMs);
      if (dataArray.length > 0) {
        const textData = this.uint8ArrayToString(dataArray);
        const hexData = Array.from(dataArray)
          .map(byte => byte.toString(16).padStart(2, '0').toUpperCase())
          .join(' ');
        this.receivedData = `文本格式:\n${textData}\n\n16进制格式:\n${hexData}\n\n数据长度: ${dataArray.length}字节`;
        this.addLog(`接收到数据: ${dataArray.length}字节`);
      } else {
        this.receivedData = '未接收到数据（读取超时）';
        this.addLog('读取数据超时，未接收到数据');
      }
    } catch (error) {
      this.addLog(`读取数据异常: ${error}`);
      promptAction.showToast({ message: '读取数据异常', duration: 2000 });
    }
  }

  startAutoRead(): void {
    if (!this.isUartOpened) {
      promptAction.showToast({ message: '请先打开串口', duration: 2000 });
      return;
    }
    this.addLog('开始自动读取数据...');
    setInterval(() => {
      this.readUartData();
    }, this.timeoutMs);
  }

  clearReceivedData(): void {
    this.receivedData = '';
    this.addLog('清空接收数据');
  }

  clearLog(): void {
    this.logMessages = [];
    this.addLog('清空日志');
  }

  sendTestCommand(command: string): void {
    this.sendData = command;
    this.sendDataWithCRLF();
  }

  build() {
    Column({ space: 12 }) {
      // 标题
      Row({ space: 8 }) {
        Button('← 返回')
          .fontSize(14)
          .backgroundColor('#607D8B')
          .fontColor(Color.White)
          .borderRadius(8)
          .onClick(() => router.back())
        Blank()
        Text('✦ 星闪通信 (UART)')
          .fontSize(20)
          .fontWeight(FontWeight.Bold)
          .fontColor('#37474F')
      }
      .width('90%')
      .margin({ top: 15 })

      // 串口配置区域
      Text('串口配置').fontSize(18).fontWeight(FontWeight.Medium).width('90%')
        .textAlign(TextAlign.Start)
        .fontColor('#546E7A')

      Row({ space: 10 }) {
        Text('设备路径:').fontSize(16).width('30%').fontColor('#607D8B')
        TextInput({ placeholder: '如: /dev/ttyS3', text: this.devicePath })
          .layoutWeight(1)
          .fontSize(14)
          .onChange((value: string) => {
            this.devicePath = value;
          })
      }.width('90%')

      Row({ space: 10 }) {
        Text('波特率:').fontSize(16).width('30%').fontColor('#607D8B')
        TextInput({ placeholder: '如: 115200', text: this.baudRate.toString() })
          .layoutWeight(1)
          .fontSize(14)
          .onChange((value: string) => {
            const rate = parseInt(value);
            if (!isNaN(rate)) {
              this.baudRate = rate;
            }
          })
      }.width('90%')

      Row({ space: 10 }) {
        Button(this.isUartOpened ? '关闭串口' : '打开串口')
          .onClick(() => {
            if (this.isUartOpened) {
              this.closeUart();
            } else {
              this.openUart();
            }
          })
          .backgroundColor(this.isUartOpened ? '#EF5350' : '#4CAF50')
          .fontColor(Color.White)
          .fontSize(16)
          .layoutWeight(1)
          .borderRadius(8)

        Text(`状态: ${this.isUartOpened ? '● 已打开' : '○ 未打开'}`)
          .fontSize(14)
          .fontColor(this.isUartOpened ? '#4CAF50' : '#EF5350')
          .layoutWeight(1)
          .textAlign(TextAlign.Center)
      }.width('90%')

      Divider().width('90%').height(1).color('#E0E0E0')

      // 发送数据区域
      Text('发送数据').fontSize(18).fontWeight(FontWeight.Medium).width('90%')
        .textAlign(TextAlign.Start)
        .fontColor('#546E7A')

      TextInput({ placeholder: '输入要发送的文本或16进制数据', text: this.sendData })
        .width('90%')
        .height(60)
        .fontSize(14)
        .onChange((value: string) => {
          this.sendData = value;
        })

      Row({ space: 10 }) {
        Button('发送文本')
          .onClick(() => this.sendUartData())
          .layoutWeight(1)
          .backgroundColor('#42A5F5')
          .fontColor(Color.White)
          .fontSize(13)
          .borderRadius(8)

        Button('16进制')
          .onClick(() => this.sendHexData())
          .layoutWeight(1)
          .backgroundColor('#FFA726')
          .fontColor(Color.White)
          .fontSize(13)
          .borderRadius(8)

        Button('发送(回车)')
          .onClick(() => this.sendDataWithCRLF())
          .layoutWeight(1)
          .backgroundColor('#66BB6A')
          .fontColor(Color.White)
          .fontSize(13)
          .borderRadius(8)
      }.width('90%')

      // 快速测试按钮
      Text('快速测试').fontSize(16).fontWeight(FontWeight.Medium).width('90%')
        .textAlign(TextAlign.Start)
        .fontColor('#546E7A')

      Row({ space: 10 }) {
        Button('AT')
          .onClick(() => this.sendTestCommand('AT'))
          .layoutWeight(1)
          .backgroundColor('#EF9A9A')
          .fontColor(Color.White)
          .fontSize(12)
          .borderRadius(6)
          .height(30)

        Button('HELLO')
          .onClick(() => this.sendTestCommand('HELLO'))
          .layoutWeight(1)
          .backgroundColor('#EF9A9A')
          .fontColor(Color.White)
          .fontSize(12)
          .borderRadius(6)
          .height(30)

        Button('TEST')
          .onClick(() => this.sendTestCommand('TEST'))
          .layoutWeight(1)
          .backgroundColor('#EF9A9A')
          .fontColor(Color.White)
          .fontSize(12)
          .borderRadius(6)
          .height(30)
      }.width('90%')

      Divider().width('90%').height(1).color('#E0E0E0')

      // 接收数据区域
      Text('接收数据').fontSize(18).fontWeight(FontWeight.Medium).width('90%')
        .textAlign(TextAlign.Start)
        .fontColor('#546E7A')

      Row({ space: 10 }) {
        Text('超时(ms):').fontSize(14).fontColor('#90A4AE')
        TextInput({ text: this.timeoutMs.toString() })
          .width(60)
          .fontSize(12)
          .onChange((value: string) => {
            const timeout = parseInt(value);
            if (!isNaN(timeout)) {
              this.timeoutMs = timeout;
            }
          })

        Button('读取数据')
          .onClick(() => this.readUartData())
          .layoutWeight(1)
          .backgroundColor('#7E57C2')
          .fontColor(Color.White)
          .fontSize(12)
          .borderRadius(8)

        Button('自动读取')
          .onClick(() => this.startAutoRead())
          .layoutWeight(1)
          .backgroundColor('#EC407A')
          .fontColor(Color.White)
          .fontSize(12)
          .borderRadius(8)
      }.width('90%')

      Scroll() {
        Text(this.receivedData || '暂无接收数据\n接收的数据将显示在这里')
          .fontSize(13)
          .textAlign(TextAlign.Start)
          .padding(10)
          .backgroundColor(Color.White)
          .border({ width: 1, color: '#E0E0E0' })
          .borderRadius(6)
          .width('90%')
      }
      .width('100%')
      .height(120)

      Row({ space: 10 }) {
        Button('清空接收区')
          .onClick(() => this.clearReceivedData())
          .layoutWeight(1)
          .backgroundColor('#90A4AE')
          .fontColor(Color.White)
          .fontSize(12)
          .borderRadius(8)

        Button('发送 01 02 03')
          .onClick(() => {
            this.sendData = '010203';
            this.sendHexData();
          })
          .layoutWeight(1)
          .backgroundColor('#8D6E63')
          .fontColor(Color.White)
          .fontSize(12)
          .borderRadius(8)
      }.width('90%')

      Divider().width('90%').height(1).color('#E0E0E0')

      // 日志区域
      Row({ space: 8 }) {
        Text('操作日志').fontSize(16).fontWeight(FontWeight.Medium).fontColor('#546E7A')
        Text(`(${this.logMessages.length})`).fontSize(11).fontColor('#B0BEC5')
        Blank()
        Button('清空日志')
          .onClick(() => this.clearLog())
          .fontSize(11)
          .backgroundColor('#B0BEC5')
          .fontColor(Color.White)
          .borderRadius(6)
          .height(28)
      }.width('90%')

      Scroll() {
        Column({ space: 2 }) {
          ForEach(this.logMessages, (log: string, index: number) => {
            Text(log)
              .fontSize(11)
              .textAlign(TextAlign.Start)
              .width('100%')
              .padding(5)
              .backgroundColor(index % 2 === 0 ? Color.White : '#F5F5F5')
              .fontColor('#455A64')
          }, (log: string) => log)
        }
        .width('100%')
      }
      .width('90%')
      .height(180)
      .border({ width: 1, color: '#E0E0E0' })
      .borderRadius(6)
      .margin({ bottom: 20 })

      // 跳转底层调试页面
      Button('🔧 UART底层调试 →')
        .width('90%')
        .height(42)
        .fontSize(14)
        .backgroundColor('#78909C')
        .fontColor(Color.White)
        .borderRadius(10)
        .margin({ bottom: 15 })
        .onClick(() => {
          router.pushUrl({ url: 'pages/UartDemo' });
        })
    }
    .width('100%')
    .height('100%')
    .backgroundColor('#F5F7FA')
    .alignItems(HorizontalAlign.Center)
  }
}
