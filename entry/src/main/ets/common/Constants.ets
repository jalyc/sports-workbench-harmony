/**
 * 全局常量：与网页端共用同一套后端 API 与数据库（https://sp.lyc.fan）。
 * 本工程为 100% 原生 ArkTS / ArkUI，不含 WebView。
 */
export const API_BASE_URL: string = 'https://sp.lyc.fan';

export const TOKEN_KEY: string = 'wa_auth_token';
export const USER_KEY: string = 'wa_user_json';
export const CONFIG_KEY: string = 'wa_app_config';

/** 与网页端 §261 / §262 / §263 对称的权威体重区间与隐藏名单 */
export const AUTH_WEIGHT_START: string = '2026-09-17';
export const AUTH_WEIGHT_END: string = '2026-12-18';
export const AUTH_WEIGHT_HIDE: string[] = ['2026-12-22', '2026-12-21'];

export const AUTH_WEIGHT_MAP: Record<string, number> = {
  '2026-09-17': 78.4, '2026-09-18': 77, '2026-09-21': 78.55, '2026-09-22': 76.65,
  '2026-09-23': 77.5, '2026-09-28': 80.85, '2026-09-29': 77.65, '2026-09-30': 76.95,
  '2026-10-01': 78.05, '2026-10-03': 79.05, '2026-10-04': 79.15, '2026-10-06': 78.9,
  '2026-10-07': 76.5, '2026-10-08': 76.2, '2026-10-09': 77.2, '2026-10-10': 77.15,
  '2026-10-11': 76.4, '2026-10-13': 76.85, '2026-10-14': 78.35, '2026-10-15': 76.6,
  '2026-10-17': 76.3, '2026-10-22': 76.3, '2026-10-23': 76.25, '2026-10-24': 74.75,
  '2026-10-25': 74.25, '2026-10-26': 73.85, '2026-10-27': 73.7, '2026-10-28': 74.95,
  '2026-10-29': 74.5, '2026-10-30': 74.5, '2026-10-31': 74.25, '2026-11-01': 73.65,
  '2026-11-02': 73.5, '2026-11-03': 74.05, '2026-11-04': 74.5, '2026-11-05': 74.5,
  '2026-11-06': 75, '2026-11-08': 74.55, '2026-11-09': 73.8, '2026-11-10': 75.65,
  '2026-11-11': 74.1, '2026-11-16': 74.3, '2026-11-18': 73.1, '2026-11-19': 72,
  '2026-11-21': 72.1, '2026-11-27': 73.25, '2026-11-28': 72.8, '2026-11-29': 72.7,
  '2026-12-01': 73.9, '2026-12-02': 72.65, '2026-12-05': 72.95, '2026-12-08': 74,
  '2026-12-10': 73.7, '2026-12-18': 72.8
};

export interface NavItem {
  key: string;
  label: string;
  icon: string;
}

export const DEFAULT_NAV: NavItem[] = [
  { key: 'overview', label: '运动总览', icon: '📊' },
  { key: 'analysis', label: '运动分析', icon: '📈' },
  { key: 'load', label: '负荷分析', icon: '⚡' },
  { key: 'plans', label: '训练计划', icon: '📅' },
  { key: 'sync', label: '数据同步', icon: '🔄' },
  { key: 'health', label: '健康数据', icon: '❤️' },
  { key: 'gear', label: '我的装备', icon: '👟' },
  { key: 'races', label: '我的赛事', icon: '🏅' },
  { key: 'admin', label: '后台设置', icon: '⚙️' }
];

export const NAV_ICON: Record<string, string> = {
  'overview': '📊', 'analysis': '📈', 'load': '⚡', 'plans': '📅', 'sync': '🔄',
  'health': '❤️', 'gear': '👟', 'races': '🏅', 'admin': '⚙️'
};

export const SPORT_ICON: Record<string, string> = {
  'ALL': '🏟️', 'Run': '🏃', 'Ride': '🚴', 'Swim': '🏊', 'Walk': '🚶',
  'Hike': '🥾', 'Workout': '💪', 'Tennis': '🎾', 'Badminton': '🏸',
  'Basketball': '🏀', 'Football': '⚽', 'Yoga': '🧘', 'Crossfit': '🔥'
};

export type PaletteKey = 'indigo' | 'forest' | 'sunset' | 'ocean' | 'rose';

/**
 * 与网页版 static/index.html `:root` CSS 变量一一对应（1:1 复刻色彩体系）。
 * primary=--indigo、accent=--violet、bg2=--bg2、sub=--ink2 等为旧字段的映射别名。
 */
export interface PaletteColors {
  // 旧字段（兼容既有视图）
  primary: string;
  primarySoft: string;
  primaryDeep: string;
  accent: string;
  accentSoft: string;
  bg: string;
  card: string;
  ink: string;
  sub: string;
  line: string;
  // 网页版 CSS 变量全套
  bg2: string;
  card2: string;
  ink2: string;
  ink3: string;
  indigo: string;
  indigoLt: string;
  indigoDeep: string;
  indigoSoft: string;
  indigoBg: string;
  violet: string;
  violetLt: string;
  violetDeep: string;
  violetSoft: string;
  violetBg: string;
  cyan: string;
  cyanLt: string;
  cyanDeep: string;
  cyanSoft: string;
  cyanBg: string;
  green: string;
  greenSoft: string;
  orange: string;
  orangeDeep: string;
  orangeSoft: string;
  orangeBg: string;
  red: string;
  redSoft: string;
  pink: string;
  pinkSoft: string;
  pinkDeep: string;
  pinkBg: string;
}

/** 与网页版 5 套浅色配色模板（data-palette）完全一致的取值 */
export const PALETTES: Record<string, PaletteColors> = {
  'indigo': {
    bg: '#eef2f9', bg2: '#e6ecf7', card: '#ffffff', card2: '#f8fafc',
    ink: '#0f172a', ink2: '#475569', ink3: '#94a3b8', line: '#e8edf5',
    primary: '#6366f1', primarySoft: '#eef2ff', primaryDeep: '#4338ca',
    accent: '#8b5cf6', accentSoft: '#f5f3ff',
    indigo: '#6366f1', indigoLt: '#818cf8', indigoDeep: '#4338ca', indigoSoft: '#eef2ff', indigoBg: '#c7d2fe',
    violet: '#8b5cf6', violetLt: '#a78bfa', violetDeep: '#6d28d9', violetSoft: '#f5f3ff', violetBg: '#ddd6fe',
    cyan: '#06b6d4', cyanLt: '#22d3ee', cyanDeep: '#0e7490', cyanSoft: '#ecfeff', cyanBg: '#a5f3fc',
    green: '#10b981', greenSoft: '#ecfdf5', orange: '#f59e0b', orangeDeep: '#c2620a',
    orangeSoft: '#fffbeb', orangeBg: '#fed7aa', red: '#ef4444', redSoft: '#fef2f2',
    pink: '#ec4899', pinkSoft: '#fdf2f8', pinkDeep: '#be185d', pinkBg: '#fbcfe8', sub: '#475569'
  },
  'forest': {
    bg: '#eef7f2', bg2: '#dff0e6', card: '#ffffff', card2: '#f8fafc',
    ink: '#0f172a', ink2: '#475569', ink3: '#94a3b8', line: '#e8edf5',
    primary: '#059669', primarySoft: '#ecfdf5', primaryDeep: '#047857',
    accent: '#0d9488', accentSoft: '#f0fdfa',
    indigo: '#059669', indigoLt: '#34d399', indigoDeep: '#047857', indigoSoft: '#ecfdf5', indigoBg: '#a7f3d0',
    violet: '#0d9488', violetLt: '#2dd4bf', violetDeep: '#0f766e', violetSoft: '#f0fdfa', violetBg: '#99f6e4',
    cyan: '#14b8a6', cyanLt: '#22d3ee', cyanDeep: '#0f766e', cyanSoft: '#ecfeff', cyanBg: '#a5f3fc',
    green: '#10b981', greenSoft: '#ecfdf5', orange: '#f59e0b', orangeDeep: '#c2620a',
    orangeSoft: '#fffbeb', orangeBg: '#fed7aa', red: '#ef4444', redSoft: '#fef2f2',
    pink: '#ec4899', pinkSoft: '#fdf2f8', pinkDeep: '#be185d', pinkBg: '#fbcfe8', sub: '#475569'
  },
  'sunset': {
    bg: '#fdf6ee', bg2: '#fbead9', card: '#ffffff', card2: '#f8fafc',
    ink: '#0f172a', ink2: '#475569', ink3: '#94a3b8', line: '#e8edf5',
    primary: '#ea580c', primarySoft: '#fff7ed', primaryDeep: '#c2410c',
    accent: '#f97316', accentSoft: '#fff7ed',
    indigo: '#ea580c', indigoLt: '#fb923c', indigoDeep: '#c2410c', indigoSoft: '#fff7ed', indigoBg: '#fed7aa',
    violet: '#f97316', violetLt: '#fdba74', violetDeep: '#ea580c', violetSoft: '#fff7ed', violetBg: '#ffedd5',
    cyan: '#f59e0b', cyanLt: '#fbbf24', cyanDeep: '#b45309', cyanSoft: '#fffbeb', cyanBg: '#fde68a',
    green: '#10b981', greenSoft: '#ecfdf5', orange: '#f59e0b', orangeDeep: '#c2620a',
    orangeSoft: '#fffbeb', orangeBg: '#fed7aa', red: '#ef4444', redSoft: '#fef2f2',
    pink: '#ec4899', pinkSoft: '#fdf2f8', pinkDeep: '#be185d', pinkBg: '#fbcfe8', sub: '#475569'
  },
  'ocean': {
    bg: '#eef5fd', bg2: '#dceafb', card: '#ffffff', card2: '#f8fafc',
    ink: '#0f172a', ink2: '#475569', ink3: '#94a3b8', line: '#e8edf5',
    primary: '#2563eb', primarySoft: '#eff6ff', primaryDeep: '#1d4ed8',
    accent: '#4f46e5', accentSoft: '#eef2ff',
    indigo: '#2563eb', indigoLt: '#60a5fa', indigoDeep: '#1d4ed8', indigoSoft: '#eff6ff', indigoBg: '#bfdbfe',
    violet: '#4f46e5', violetLt: '#818cf8', violetDeep: '#4338ca', violetSoft: '#eef2ff', violetBg: '#c7d2fe',
    cyan: '#0891b2', cyanLt: '#22d3ee', cyanDeep: '#0e7490', cyanSoft: '#ecfeff', cyanBg: '#a5f3fc',
    green: '#10b981', greenSoft: '#ecfdf5', orange: '#f59e0b', orangeDeep: '#c2620a',
    orangeSoft: '#fffbeb', orangeBg: '#fed7aa', red: '#ef4444', redSoft: '#fef2f2',
    pink: '#ec4899', pinkSoft: '#fdf2f8', pinkDeep: '#be185d', pinkBg: '#fbcfe8', sub: '#475569'
  },
  'rose': {
    bg: '#fdf0f5', bg2: '#fae4ee', card: '#ffffff', card2: '#f8fafc',
    ink: '#0f172a', ink2: '#475569', ink3: '#94a3b8', line: '#e8edf5',
    primary: '#db2777', primarySoft: '#fdf2f8', primaryDeep: '#be185d',
    accent: '#c026d3', accentSoft: '#fdf4ff',
    indigo: '#db2777', indigoLt: '#f472b6', indigoDeep: '#be185d', indigoSoft: '#fdf2f8', indigoBg: '#fbcfe8',
    violet: '#c026d3', violetLt: '#e879f9', violetDeep: '#a21caf', violetSoft: '#fdf4ff', violetBg: '#f5d0fe',
    cyan: '#ec4899', cyanLt: '#f472b6', cyanDeep: '#be185d', cyanSoft: '#fdf2f8', cyanBg: '#fbcfe8',
    green: '#10b981', greenSoft: '#ecfdf5', orange: '#f59e0b', orangeDeep: '#c2620a',
    orangeSoft: '#fffbeb', orangeBg: '#fed7aa', red: '#ef4444', redSoft: '#fef2f2',
    pink: '#ec4899', pinkSoft: '#fdf2f8', pinkDeep: '#be185d', pinkBg: '#fbcfe8', sub: '#475569'
  }
};

/** 与网页版 html[data-theme="dark"] 完全一致的深色配色 */
export const DARK_COLORS: PaletteColors = {
  bg: '#0b1020', bg2: '#11182c', card: '#151d33', card2: '#1b2540',
  ink: '#e8eefc', ink2: '#a9b6d4', ink3: '#647292', line: '#243150',
  primary: '#6366f1', primarySoft: '#1e2550', primaryDeep: '#a5b4fc',
  accent: '#8b5cf6', accentSoft: '#2a2150',
  indigo: '#6366f1', indigoLt: '#a5b4fc', indigoDeep: '#a5b4fc', indigoSoft: '#1e2550', indigoBg: '#2a3070',
  violet: '#8b5cf6', violetLt: '#c4b5fd', violetDeep: '#c4b5fd', violetSoft: '#2a2150', violetBg: '#382a6b',
  cyan: '#06b6d4', cyanLt: '#67e8f9', cyanDeep: '#67e8f9', cyanSoft: '#12303a', cyanBg: '#10414f',
  green: '#10b981', greenSoft: '#12362c', orange: '#f59e0b', orangeDeep: '#fcd34d',
  orangeSoft: '#3a2e12', orangeBg: '#54390f', red: '#ef4444', redSoft: '#3a1c22',
  pink: '#ec4899', pinkSoft: '#3d152b', pinkDeep: '#f9a8d4', pinkBg: '#701c4e', sub: '#a9b6d4'
};
