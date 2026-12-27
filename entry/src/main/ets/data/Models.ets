import { JsonObj, getStr, getNum, getBool, getObj, getArr } from '../common/JsonUtil';

/** 与后端 /api/dashboard 等接口对应的强类型数据模型 */
export interface UserInfo {
  uid: string;
  username: string;
  isAdmin: boolean;
}

export function userFromJson(o: JsonObj): UserInfo {
  return {
    uid: getStr(o, 'uid'),
    username: getStr(o, 'username'),
    isAdmin: getBool(o, 'is_admin')
  };
}

export interface AuthStatus {
  authenticated: boolean;
  needSetup: boolean;
  hasKey: boolean;
  user: UserInfo;
  siteName: string;
  siteTagline: string;
  loginPalette: string;
}

export interface Athlete {
  id: string;
  name: string;
  weight: number;
  maxHr: number;
  ftp: number;
  timezone: string;
}

export interface Activity {
  id: string;
  date: string;
  name: string;
  type: string;
  km: number;
  durS: number;
  hr: number;
  maxHr: number;
  cal: number;
  elev: number;
  cadence: number;
  stride: number;
  tss: number;
  intensity: number;
  rpe: number;
  pace: string;
  paceS: number;
  gearId: string;
  gearName: string;
  gearShort: string;
  device: string;
  race: boolean;
  photos: number;
  raw: JsonObj;
}

export function activityFromJson(o: JsonObj): Activity {
  return {
    id: getStr(o, 'id'), date: getStr(o, 'date'), name: getStr(o, 'name'),
    type: getStr(o, 'type'), km: getNum(o, 'km'), durS: getNum(o, 'dur_s'),
    hr: getNum(o, 'hr'), maxHr: getNum(o, 'max_hr'), cal: getNum(o, 'cal'),
    elev: getNum(o, 'elev'), cadence: getNum(o, 'cadence'), stride: getNum(o, 'stride'),
    tss: getNum(o, 'tss'), intensity: getNum(o, 'intensity'), rpe: getNum(o, 'rpe'),
    pace: getStr(o, 'pace'), paceS: getNum(o, 'pace_s'),
    gearId: getStr(o, 'gear_id'), gearName: getStr(o, 'gear_name'),
    gearShort: getStr(o, 'gear_short'), device: getStr(o, 'device'),
    race: getBool(o, 'race'), photos: getArr(o, 'photos').length, raw: o
  };
}

export interface EventPlan {
  id: string;
  date: string;
  time: string;
  name: string;
  description: string;
  category: string;
  type: string;
  externalId: string;
  raw: JsonObj;
}

export function eventFromJson(o: JsonObj): EventPlan {
  return {
    id: getStr(o, 'id'), date: getStr(o, 'date'), time: getStr(o, 'time'),
    name: getStr(o, 'name'), description: getStr(o, 'description'),
    category: getStr(o, 'category'), type: getStr(o, 'type'),
    externalId: getStr(o, 'external_id'), raw: o
  };
}

export interface LoadPoint {
  date: string;
  ctl: number;
  atl: number;
  tsb: number;
}

export interface WellnessPoint {
  date: string;
  weight?: number;
  rhr?: number;
  hrv?: number;
  sleep?: number;
  sleepScore?: number;
  sleepSecs?: number;
  steps?: number;
  vo2max?: number;
  raw: JsonObj;
}

export function wellnessFromJson(o: JsonObj): WellnessPoint {
  return {
    date: getStr(o, 'date'),
    raw: o
  };
}

export interface SportMeta {
  key: string;
  label: string;
  icon: string;
  category: string;
  isDistance: boolean;
  paceUnit: string;
  pbKind: string;
  count: number;
}

export interface Dashboard {
  athlete: Athlete;
  activities: Array<Activity>;
  events: Array<EventPlan>;
  load: Array<LoadPoint>;
  loadLatest: LoadPoint;
  wellness: Array<WellnessPoint>;
  wellnessAll: Array<WellnessPoint>;
  years: Array<JsonObj>;
  monthsReport: Array<JsonObj>;
  stats: JsonObj;
  analysis: JsonObj;
  bySport: JsonObj;
  sportList: Array<SportMeta>;
  sportMetaEffective: JsonObj;
  categoryMetaEffective: JsonObj;
  races: JsonObj;
  gearAlias: JsonObj;
  systemRules: JsonObj;
  generated: string;
}

export function eventDate(e: EventPlan): string {
  return e.date;
}

export function loadDate(l: LoadPoint): string {
  return l.date;
}

export function wellnessDate(w: WellnessPoint): string {
  return w.date;
}
