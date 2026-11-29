import * as uart from 'libentry.so';

/**
 * UART连接状态
 */
export enum UartState {
  CLOSED = 'closed',
  OPENING = 'opening',
  OPENED = 'opened',
  ERROR = 'error'
}

/**
 * UART串口通信服务
 *
 * 直接封装 libentry.so（与 UartNapiDemo1 的调用方式一致），
 * 内部处理 Uint8Array ↔ string 转换，对外只暴露 string。
 */
export class UartService {
  private static instance: UartService;

  private state: UartState = UartState.CLOSED;
  private devicePath: string = '/dev/ttyS3';
  private baudRate: number = 115200;
  private readTimer: number = -1;
  private readIntervalMs: number = 200;

  private dataCallbacks: Array<(data: string) => void> = [];
  private stateCallbacks: Array<(state: UartState, message: string) => void> = [];

  private constructor() {}

  public static getInstance(): UartService {
    if (!UartService.instance) {
      UartService.instance = new UartService();
    }
    return UartService.instance;
  }

  // ========== 配置 ==========

  public setDevicePath(path: string): void { this.devicePath = path; }
  public getDevicePath(): string { return this.devicePath; }
  public setBaudRate(rate: number): void { this.baudRate = rate; }
  public getBaudRate(): number { return this.baudRate; }
  public getState(): UartState { return this.state; }
  public isOpened(): boolean { return this.state === UartState.OPENED; }

  // ========== 观察者（对外只传 string） ==========

  public onDataReceived(callback: (data: string) => void): void {
    if (this.dataCallbacks.indexOf(callback) === -1) {
      this.dataCallbacks.push(callback);
    }
  }
  public offDataReceived(callback: (data: string) => void): void {
    const idx = this.dataCallbacks.indexOf(callback);
    if (idx !== -1) this.dataCallbacks.splice(idx, 1);
  }

  public onStateChange(callback: (state: UartState, message: string) => void): void {
    if (this.stateCallbacks.indexOf(callback) === -1) {
      this.stateCallbacks.push(callback);
    }
  }
  public offStateChange(callback: (state: UartState, message: string) => void): void {
    const idx = this.stateCallbacks.indexOf(callback);
    if (idx !== -1) this.stateCallbacks.splice(idx, 1);
  }

  // ========== 串口操作（与 UartNapiDemo1 一致） ==========

  /**
   * 打开串口 — 对应 UartNapiDemo1 的 uart.openUart(device, baudRate)
   */
  public openUart(devicePath?: string, baudRate?: number): boolean {
    if (this.state === UartState.OPENED) {
      this.closeUart();
    }

    if (devicePath) this.devicePath = devicePath;
    if (baudRate) this.baudRate = baudRate;

    this.state = UartState.OPENING;
    this.notifyState(UartState.OPENING, `正在打开 ${this.devicePath} @ ${this.baudRate}`);

    try {
      if (typeof uart.openUart !== 'function') {
        const keys = JSON.stringify(Object.keys(uart));
        const msg = `libentry.so 方法缺失: ${keys}`;
        console.error(`[UartService] ${msg}`);
        this.state = UartState.ERROR;
        this.notifyState(UartState.ERROR, msg);
        return false;
      }

      const success: boolean = uart.openUart(this.devicePath, this.baudRate);
      if (success) {
        this.state = UartState.OPENED;
        this.startReadLoop();
        this.notifyState(UartState.OPENED, `串口已打开: ${this.devicePath} @ ${this.baudRate}`);
        return true;
      } else {
        this.state = UartState.ERROR;
        this.notifyState(UartState.ERROR, `打开失败: ${this.devicePath}`);
        return false;
      }
    } catch (error) {
      const msg = `打开异常: ${error instanceof Error ? error.message : JSON.stringify(error)}`;
      console.error(`[UartService] ${msg}`);
      this.state = UartState.ERROR;
      this.notifyState(UartState.ERROR, msg);
      return false;
    }
  }

  /**
   * 关闭串口 — 对应 UartNapiDemo1 的 uart.closeUart()
   */
  public closeUart(): void {
    this.stopReadLoop();
    if (this.state === UartState.OPENED) {
      try { uart.closeUart(); } catch (error) {
        console.error(`[UartService] 关闭异常: ${error}`);
      }
    }
    this.state = UartState.CLOSED;
    this.notifyState(UartState.CLOSED, '串口已关闭');
  }

  /**
   * 发送文本（不添加换行）— 对应 UartNapiDemo1 的"发送文本"按钮
   */
  public sendText(text: string): boolean {
    if (this.state !== UartState.OPENED) {
      console.error('[UartService] 串口未打开');
      return false;
    }
    try {
      return uart.writeData(this.stringToUint8Array(text));
    } catch (error) {
      console.error(`[UartService] 发送异常: ${error}`);
      return false;
    }
  }

  /**
   * 发送文本 + 回车换行 — 对应 UartNapiDemo1 的"发送(回车)"按钮
   */
  public sendTextWithCRLF(text: string): boolean {
    return this.sendText(text + '\r\n');
  }

  /**
   * 同步读取（返回字符串）— 对应 UartNapiDemo1 的 uart.readData()
   */
  public readData(timeoutMs: number = 100): string {
    if (this.state !== UartState.OPENED) return '';
    try {
      const dataArray: Uint8Array = uart.readData(timeoutMs);
      return this.uint8ArrayToString(dataArray);
    } catch (error) {
      console.error(`[UartService] 读取异常: ${error}`);
      return '';
    }
  }

  // ========== 后台读取循环 ==========

  private startReadLoop(): void {
    if (this.readTimer !== -1) return;

    this.readTimer = setInterval(() => {
      if (this.state !== UartState.OPENED) {
        this.stopReadLoop();
        return;
      }
      try {
        const dataArray: Uint8Array = uart.readData(10);
        if (dataArray.length > 0) {
          const text = this.uint8ArrayToString(dataArray);
          for (let cb of this.dataCallbacks) {
            cb(text);
          }
        }
      } catch (error) {
        console.error(`[UartService] 后台读取异常: ${error}`);
      }
    }, this.readIntervalMs);
  }

  private stopReadLoop(): void {
    if (this.readTimer !== -1) {
      clearInterval(this.readTimer);
      this.readTimer = -1;
    }
  }

  // ========== 内部类型转换（与 UartNapiDemo1 的 Index.ets 完全一致） ==========

  private stringToUint8Array(str: string): Uint8Array {
    const arr = new Uint8Array(str.length);
    for (let i = 0; i < str.length; i++) {
      arr[i] = str.charCodeAt(i);
    }
    return arr;
  }

  private uint8ArrayToString(array: Uint8Array): string {
    let result = '';
    for (let i = 0; i < array.length; i++) {
      result += String.fromCharCode(array[i]);
    }
    return result;
  }

  private notifyState(state: UartState, message: string): void {
    for (let cb of this.stateCallbacks) {
      cb(state, message);
    }
  }
}

export const uartService = UartService.getInstance();
