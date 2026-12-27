import { DARK_COLORS, PALETTES, PaletteColors } from './Constants';

/** 当前主题色与深色模式：通过 AppStorage 全局联动（与网页端 5 套模板 + 自动深色一致） */
export function colorsOf(paletteKey: string, dark: boolean): PaletteColors {
  if (dark) {
    return DARK_COLORS;
  }
  const c: PaletteColors | undefined = PALETTES[paletteKey];
  return c === undefined ? PALETTES['indigo'] : c;
}

/** 夜间时段判断：支持后台配置的 dark_start / dark_end（默认 22 / 6），支持跨零点 */
export function isAutoDarkNow(startHour: number = 22, endHour: number = 6): boolean {
  const h: number = new Date().getHours();
  if (startHour === endHour) {
    return false;
  }
  if (startHour > endHour) {
    return h >= startHour || h < endHour;
  }
  return h >= startHour && h < endHour;
}

/** 解析深色模式：dark / light / auto（按可配置夜间时段） */
export function resolveThemeMode(mode: string, startHour: number = 22, endHour: number = 6): boolean {
  if (mode === 'dark') {
    return true;
  }
  if (mode === 'light') {
    return false;
  }
  return isAutoDarkNow(startHour, endHour);
}
