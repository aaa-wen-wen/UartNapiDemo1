import { common } from '@kit.AbilityKit';

/**
 * AbilityContext 全局持有者
 *
 * 用于跨组件共享 UIAbilityContext，避免通过 @Prop 传递导致原生句柄丢失。
 * @Prop 会对对象进行拷贝/代理，破坏 UIAbilityContext 的原生类型，
 * 导致系统 API（如 camera.getCameraManager）报 "Parameter Error: The type of 'context'"。
 */
let _abilityContext: common.UIAbilityContext | null = null;

export function setGlobalAbilityContext(ctx: common.UIAbilityContext): void {
  _abilityContext = ctx;
}

export function getGlobalAbilityContext(): common.UIAbilityContext | null {
  return _abilityContext;
}
