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

export type PaletteKey = 'indigo' | 'violet' | 'cyan' | 'emerald' | 'rose';

export interface PaletteColors {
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
}

export const PALETTES: Record<string, PaletteColors> = {
  'indigo': {
    primary: '#4F46E5', primarySoft: '#EEF2FF', primaryDeep: '#312E81',
    accent: '#06B6D4', accentSoft: '#ECFEFF', bg: '#F6F7FB', card: '#FFFFFF',
    ink: '#1E1B4B', sub: '#64748B', line: '#E5E7EB'
  },
  'violet': {
    primary: '#7C3AED', primarySoft: '#F5F3FF', primaryDeep: '#4C1D95',
    accent: '#EC4899', accentSoft: '#FDF2F8', bg: '#F8F6FC', card: '#FFFFFF',
    ink: '#2E1065', sub: '#64748B', line: '#E9E4F5'
  },
  'cyan': {
    primary: '#0891B2', primarySoft: '#ECFEFF', primaryDeep: '#164E63',
    accent: '#6366F1', accentSoft: '#EEF2FF', bg: '#F4FAFC', card: '#FFFFFF',
    ink: '#083344', sub: '#64748B', line: '#DCEEF3'
  },
  'emerald': {
    primary: '#059669', primarySoft: '#ECFDF5', primaryDeep: '#064E3B',
    accent: '#0EA5E9', accentSoft: '#F0F9FF', bg: '#F4FBF7', card: '#FFFFFF',
    ink: '#064E3B', sub: '#64748B', line: '#DCEFE6'
  },
  'rose': {
    primary: '#E11D48', primarySoft: '#FFF1F2', primaryDeep: '#881337',
    accent: '#F59E0B', accentSoft: '#FFFBEB', bg: '#FDF6F7', card: '#FFFFFF',
    ink: '#4C0519', sub: '#64748B', line: '#F3E2E6'
  }
};

export const DARK_COLORS: PaletteColors = {
  primary: '#818CF8', primarySoft: '#1E1B4B', primaryDeep: '#C7D2FE',
  accent: '#22D3EE', accentSoft: '#164E63', bg: '#0F172A', card: '#1E293B',
  ink: '#F1F5F9', sub: '#94A3B8', line: '#334155'
};
