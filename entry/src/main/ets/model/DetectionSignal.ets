/**
 * 猫咪心情枚举
 * 摄像头画面分析 → 映射为猫猫的心情
 * 这个项目是赛博宠物办，不是学习检测！
 */
export enum PetMood {
  /** 画面有主人 → 😊 开心 */
  HAPPY = 'happy',
  /** 画面有剧烈运动 → 🥳 兴奋 */
  EXCITED = 'excited',
  /** 画面没人/画面全暗 → 🥺 孤单 */
  LONELY = 'lonely',
  /** 不确定状态 → 🤔 好奇 */
  CURIOUS = 'curious',
  /** 🚨 检测到主人在挥手！ */
  WAVE = 'wave'
}
