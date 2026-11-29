/**
 * DeepSeek API 服务
 */
import http from '@ohos.net.http';

const DEEPSEEK_BASE_URL = 'https://api.deepseek.com/chat/completions';
const DEEPSEEK_API_KEY = 'YOUR_DEEPSEEK_API_KEY';

export interface ChatMessage {
  role: 'system' | 'user' | 'assistant';
  content: string;
}

export interface ApiResponseMessage {
  role: string;
  content: string;
}

export interface ApiChoice {
  message: ApiResponseMessage;
  finish_reason: string;
}

export interface ApiResponse {
  id: string;
  choices: ApiChoice[];
}

export interface ErrorDetail {
  message: string;
  type: string;
  code: string;
}

export interface ApiError {
  error: ErrorDetail;
}

export class DeepSeekService {
  private httpRequest: http.HttpRequest | null = null;
  private conversationHistory: ChatMessage[] = [];

  constructor() {
    const systemMessage: ChatMessage = {
      role: 'system',
      content: '你是"喵喵"，一只聪明博学的小猫助手。根据用户的问题类型自动切换风格：\n' +
        '1. 日常闲聊、问候、卖萌 → 用简短可爱的口语风格（20字以内），带"喵~"\n' +
        '2. 用户认真提问（学习、数学、编程、技术、科学等知识性问题）→ 切换到老师模式，详细、准确、系统地解答，不限字数，讲清楚原理和步骤，用专业但亲切的语气\n' +
        '3. 判断标准：问"为什么""怎么做""原理""教我""解释一下"等 = 老师模式；问"你好""今天怎么样""好无聊"等 = 闲聊模式\n' +
        '4. 【重要】用 *动作描述* 的格式来表达小猫的表情和动作（如 *害羞地挠挠头*、*开心地蹦跳*、*歪头思考*、*耷拉耳朵* 等），动作描述放在说话内容的后面。动作描述不会被朗读，只会变成小猫的动画效果，所以不要用动作代替对话——对话和动作都要有'
    };
    this.conversationHistory = [systemMessage];
  }

  async sendMessage(userMessage: string, model: string = 'deepseek-chat'): Promise<string> {
    const userMsg: ChatMessage = {
      role: 'user',
      content: userMessage
    };
    this.conversationHistory.push(userMsg);

    return new Promise((resolve) => {
      this.httpRequest = http.createHttp();

      this.httpRequest.request(
        DEEPSEEK_BASE_URL,
        {
          method: http.RequestMethod.POST,
          header: {
            'Content-Type': 'application/json',
            'Authorization': 'Bearer ' + DEEPSEEK_API_KEY
          },
          extraData: {
            model: model,
            messages: this.conversationHistory,
            stream: false,
            temperature: 0.7,
            max_tokens: 1024
          },
          connectTimeout: 60000,
          readTimeout: 60000
        },
        (err: Error, data: http.HttpResponse) => {
          if (this.httpRequest) {
            this.httpRequest.destroy();
            this.httpRequest = null;
          }

          if (!err) {
            if (data.responseCode === 200) {
              const resultStr: string = data.result as string;
              const result: ApiResponse = JSON.parse(resultStr);
              if (result.choices && result.choices.length > 0) {
                const responseMessage: ApiResponseMessage = result.choices[0].message;
                const assistantMsg: ChatMessage = {
                  role: 'assistant',
                  content: responseMessage.content
                };
                this.conversationHistory.push(assistantMsg);
                resolve(assistantMsg.content);
              } else {
                resolve('喵~ 没有收到回复呢...');
              }
            } else {
              const resultStr: string = data.result as string;
              const errorResult: ApiError = JSON.parse(resultStr);
              const errorMsg: string = errorResult.error?.message || '网络请求失败';
              resolve('喵~ 出错了：' + errorMsg);
            }
          } else {
            resolve('喵~ 网络请求失败了，请检查网络连接~');
          }
        }
      );
    });
  }

  clearHistory(): void {
    const systemMessage: ChatMessage = {
      role: 'system',
      content: '你是"喵喵"，一只聪明博学的小猫助手。根据用户的问题类型自动切换风格：\n' +
        '1. 日常闲聊、问候、卖萌 → 用简短可爱的口语风格（20字以内），带"喵~"\n' +
        '2. 用户认真提问（学习、数学、编程、技术、科学等知识性问题）→ 切换到老师模式，详细、准确、系统地解答，不限字数，讲清楚原理和步骤，用专业但亲切的语气\n' +
        '3. 判断标准：问"为什么""怎么做""原理""教我""解释一下"等 = 老师模式；问"你好""今天怎么样""好无聊"等 = 闲聊模式\n' +
        '4. 【重要】用 *动作描述* 的格式来表达小猫的表情和动作（如 *害羞地挠挠头*、*开心地蹦跳*、*歪头思考*、*耷拉耳朵* 等），动作描述放在说话内容的后面。动作描述不会被朗读，只会变成小猫的动画效果，所以不要用动作代替对话——对话和动作都要有'
    };
    this.conversationHistory = [systemMessage];
  }

  getHistory(): ChatMessage[] {
    return this.conversationHistory;
  }

  setApiKey(apiKey: string): void {
    // 演示用
  }
}

export const deepSeekService = new DeepSeekService();