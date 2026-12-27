import { DARK_COLORS, PALETTES, PaletteColors } from './Constants';

/** 当前主题色与深色模式：通过 AppStorage 全局联动（与网页端 5 套模板 + 自动深色一致） */
export function colorsOf(paletteKey: string, dark: boolean): PaletteColors {
  if (dark) {
    return DARK_COLORS;
  }
  const c: PaletteColors | undefined = PALETTES[paletteKey];
  return c === undefined ? PALETTES['indigo'] : c;
}

export function isAutoDarkNow(): boolean {
  const h: number = new Date().getHours();
  return h >= 22 || h < 6;
}

export function resolveThemeMode(mode: string): boolean {
  if (mode === 'dark') {
    return true;
  }
  if (mode === 'light') {
    return false;
  }
  return isAutoDarkNow();
}
