import { uartService, UartState } from './UartService';

export enum NetworkMode {
  CLIENT = 'client',
  SERVER = 'server'
}

export enum NetworkState {
  IDLE = 'idle',
  LISTENING = 'listening',
  CONNECTING = 'connecting',
  CONNECTED = 'connected',
  DISCONNECTED = 'disconnected',
  ERROR = 'error'
}

export interface NetConfig {
  mode: NetworkMode;
  peerIp: string;
  peerPort: number;
  localPort: number;
}

/**
 * 板间文字消息服务（UART 版）
 *
 * 原实现基于 TCP Socket + UDP 自动发现；现改为通过 UartService 从串口收发。
 * 接收到的串口数据：
 *   - 能解析成含 temp/humi/light 的 JSON → 传感器数据，忽略（交给 MqttService）
 *   - 其他内容 → 作为文字消息分发给 onDataReceived 监听器
 *
 * 对外接口（NetworkState / networkService / onDataReceived / onStateChange / sendData）
 * 保持不变，页面无需改动。setPeerIp/setPort 等 setter 保留以兼容旧调用，但已不参与通信。
 */
export class NetworkService {
  private static instance: NetworkService;

  private state: NetworkState = NetworkState.IDLE;
  private config: NetConfig = {
    mode: NetworkMode.CLIENT,
    peerIp: '192.168.1.100',
    peerPort: 8888,
    localPort: 8888
  };

  private localIp: string = '';
  private dataCallbacks: Array<(data: string) => void> = [];
  private stateCallbacks: Array<(state: NetworkState, message: string) => void> = [];
  private dataHandler: (data: string) => void = (data: string) => this.onUartData(data);
  private stateHandler: (state: UartState, message: string) => void =
    (state: UartState) => this.onUartState(state);

  private constructor() {
    this.localIp = 'UART';
    uartService.onDataReceived(this.dataHandler);
    uartService.onStateChange(this.stateHandler);
  }

  public static getInstance(): NetworkService {
    if (!NetworkService.instance) {
      NetworkService.instance = new NetworkService();
    }
    return NetworkService.instance;
  }

  // ========== 配置（setter 保留以兼容，但串口通信不再使用 IP/端口） ==========

  public setMode(mode: NetworkMode): void { this.config.mode = mode; }
  public getMode(): NetworkMode { return this.config.mode; }
  public setPeerIp(ip: string): void { this.config.peerIp = ip; }
  public getPeerIp(): string { return this.config.peerIp; }
  public setPeerPort(port: number): void { this.config.peerPort = port; }
  public getPeerPort(): number { return this.config.peerPort; }
  public setLocalPort(port: number): void { this.config.localPort = port; }
  public getLocalPort(): number { return this.config.localPort; }
  public getState(): NetworkState { return this.state; }
  public getLocalIp(): string { return this.localIp; }
  public getConfig(): NetConfig { return this.config; }

  // ========== 观察者 ==========

  public onDataReceived(callback: (data: string) => void): void {
    if (this.dataCallbacks.indexOf(callback) === -1) {
      this.dataCallbacks.push(callback);
    }
  }

  public offDataReceived(callback: (data: string) => void): void {
    const idx = this.dataCallbacks.indexOf(callback);
    if (idx !== -1) {
      this.dataCallbacks.splice(idx, 1);
    }
  }

  public onStateChange(callback: (state: NetworkState, message: string) => void): void {
    if (this.stateCallbacks.indexOf(callback) === -1) {
      this.stateCallbacks.push(callback);
    }
  }

  public offStateChange(callback: (state: NetworkState, message: string) => void): void {
    const idx = this.stateCallbacks.indexOf(callback);
    if (idx !== -1) {
      this.stateCallbacks.splice(idx, 1);
    }
  }

  // ========== 收发（走 UART） ==========

  public sendData(data: string): boolean {
    try {
      if (!uartService.isOpened()) {
        this.notifyState(NetworkState.ERROR, '串口未打开，无法发送数据');
        return false;
      }
      return uartService.sendText(data);
    } catch (err) {
      const error = err as Error;
      this.notifyState(NetworkState.ERROR, `发送异常: ${error.message}`);
      return false;
    }
  }

  /** 打开串口（供外部显式建立连接时调用） */
  public startClientFixed(localPort: number = 8888): void {
    this.config.localPort = localPort;
    try {
      if (!uartService.isOpened()) {
        uartService.openUart('/dev/ttyS3', 115200);
      }
    } catch (err) {
      const error = err as Error;
      this.notifyState(NetworkState.ERROR, `打开串口异常: ${error.message}`);
    }
  }

  public disconnect(): void {
    try {
      uartService.closeUart();
    } catch (err) {
      const error = err as Error;
      console.error(`[NetworkService] 关闭串口异常: ${error.message}`);
    }
    this.state = NetworkState.IDLE;
    this.notifyState(NetworkState.IDLE, '已断开连接');
  }

  // ========== 内部：串口数据/状态 → 对外消息 ==========

  private onUartState(state: UartState): void {
    if (state === UartState.OPENED) {
      this.state = NetworkState.CONNECTED;
      this.notifyState(NetworkState.CONNECTED, '串口已连接');
    } else if (state === UartState.OPENING) {
      this.state = NetworkState.CONNECTING;
      this.notifyState(NetworkState.CONNECTING, '正在打开串口...');
    } else {
      this.state = NetworkState.IDLE;
      this.notifyState(NetworkState.IDLE, '串口已断开');
    }
  }

  private onUartData(data: string): void {
    // 传感器 JSON（含 temp/humi/light）交给 MqttService，不作为文字消息
    if (this.isSensorJson(data)) {
      return;
    }
    for (let cb of this.dataCallbacks) {
      cb(data);
    }
  }

  private isSensorJson(text: string): boolean {
    try {
      const obj = JSON.parse(text) as Record<string, number>;
      return obj && typeof obj.temp === 'number' && typeof obj.humi === 'number' &&
        typeof obj.light === 'number';
    } catch (_e) {
      return false;
    }
  }

  private notifyState(state: NetworkState, message: string): void {
    for (let cb of this.stateCallbacks) {
      cb(state, message);
    }
  }
}

export const networkService = NetworkService.getInstance();
