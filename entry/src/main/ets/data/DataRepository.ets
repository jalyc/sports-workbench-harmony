import { ApiClient } from './ApiClient';
import { SessionStore } from './SessionStore';
import { AUTH_WEIGHT_START, AUTH_WEIGHT_END, AUTH_WEIGHT_HIDE, AUTH_WEIGHT_MAP } from '../common/Constants';
import { JsonObj, getObj, getArr, getStr, getNum, asObj, hasKey } from '../common/JsonUtil';
import {
  AuthStatus, Dashboard, UserInfo, Athlete, Activity, EventPlan,
  LoadPoint, WellnessPoint, SportMeta,
  activityFromJson, eventFromJson, userFromJson
} from './Models';

/**
 * 统一数据仓：读取服务器数据并映射到强类型模型。
 * 前端权威体重过滤与网页端 §261 / §262 / §263 完全对称，作为双保险。
 */
export class DataRepository {
  private static instance: DataRepository = new DataRepository();
  private rawDashboard: JsonObj = {} as JsonObj;
  private cached: Dashboard | undefined = undefined;
  private uiConfig: JsonObj = {} as JsonObj;
  private systemRules: JsonObj = {} as JsonObj;
  private settings: JsonObj = {} as JsonObj;
  private plans: Array<EventPlan> = [];
  private gears: Array<JsonObj> = [];
  private races: Array<JsonObj> = [];
  private navItems: Array<JsonObj> = [];
  private aiOnFlag: boolean = false;

  static getInstance(): DataRepository {
    return DataRepository.instance;
  }

  getRaw(): JsonObj {
    return this.rawDashboard;
  }

  getDashboard(): Dashboard | undefined {
    return this.cached;
  }

  getUiConfig(): JsonObj {
    return this.uiConfig;
  }

  getSystemRules(): JsonObj {
    return this.systemRules;
  }

  getSettings(): JsonObj {
    return this.settings;
  }

  getPlans(): Array<EventPlan> {
    return this.plans;
  }

  getGears(): Array<JsonObj> {
    return this.gears;
  }

  getRaces(): Array<JsonObj> {
    return this.races;
  }

  getNavItems(): Array<JsonObj> {
    return this.navItems;
  }

  setAiEnabled(v: boolean): void {
    this.aiOnFlag = v;
  }

  isAiEnabled(): boolean {
    return this.aiOnFlag;
  }

  /** 与网页端 applyAuthoritativeWeightFE 对称 */
  static applyAuthoritativeWeight(data: JsonObj): void {
    const fix = (list: Object | undefined, dateKey: string): void => {
      if (list === undefined || !Array.isArray(list)) {
        return;
      }
      for (let i = 0; i < list.length; i++) {
        const item: Object = list[i];
        if (item === undefined || item === null || typeof item !== 'object' || Array.isArray(item)) {
          continue;
        }
        const row: JsonObj = asObj(item);
        const id: string = getStr(row, dateKey);
        if (id.length < 10) {
          continue;
        }
        if (AUTH_WEIGHT_HIDE.indexOf(id) >= 0) {
          continue;
        }
        if (id < AUTH_WEIGHT_START || id > AUTH_WEIGHT_END) {
          continue;
        }
        if (hasKey(AUTH_WEIGHT_MAP, id)) {
          row['weight'] = AUTH_WEIGHT_MAP[id];
        }
      }
    };
    fix(data['wellness_all'], 'id');
    fix(data['wellness'], 'date');
    // athlete.weight 由后端已有回退逻辑给出，若命中 hide 则不强行覆盖
  }

  async authStatus(): Promise<AuthStatus> {
    const r: JsonObj = await ApiClient.getInstance().get('/api/auth/status');
    const site: JsonObj = getObj(r, 'site');
    return {
      authenticated: getStr(r, 'authenticated') === 'true',
      needSetup: getStr(r, 'need_setup') === 'true',
      hasKey: getStr(r, 'has_key') === 'true',
      user: userFromJson(getObj(r, 'user')),
      siteName: getStr(site, 'name', '运动工作台'),
      siteTagline: getStr(site, 'tagline'),
      loginPalette: getStr(site, 'palette', 'indigo')
    };
  }

  async login(username: string, password: string): Promise<UserInfo> {
    const r: JsonObj = await ApiClient.getInstance().post('/api/auth/login', {
      'username': username, 'password': password
    });
    const token: string = getStr(r, 'token');
    const u: UserInfo = userFromJson(getObj(r, 'user'));
    SessionStore.setToken(token);
    SessionStore.setUser(u);
    return u;
  }

  async setup(username: string, password: string): Promise<UserInfo> {
    const r: JsonObj = await ApiClient.getInstance().post('/api/auth/setup', {
      'username': username, 'password': password
    });
    const token: string = getStr(r, 'token');
    const u: UserInfo = userFromJson(getObj(r, 'user'));
    SessionStore.setToken(token);
    SessionStore.setUser(u);
    return u;
  }

  async logout(): Promise<void> {
    try {
      await ApiClient.getInstance().post('/api/auth/logout');
    } catch (e) {
    }
    SessionStore.clear();
    this.cached = undefined;
  }

  /**
   * 用户级运动类型白名单（与网页端 enabledSportList 对称）：
   * auto_sports 缺省/true=自动模式显示全部（忽略白名单）；仅显式 false 时按 enabled_sports 过滤（ALL 始终保留）。
   */
  private applyUserSportFilter(): void {
    const d: Dashboard | undefined = this.cached;
    if (d === undefined) {
      return;
    }
    if (this.uiConfig['auto_sports'] !== false) {
      return;
    }
    const es: Object | undefined = this.uiConfig['enabled_sports'];
    if (es === undefined || es === null || !Array.isArray(es)) {
      return;
    }
    const allow: Array<string> = [];
    for (let i = 0; i < es.length; i++) {
      const v: Object = es[i];
      if (typeof v === 'string') {
        allow.push(v as string);
      }
    }
    d.sportList = d.sportList.filter((s: SportMeta) => s.key === 'ALL' || allow.indexOf(s.key) >= 0);
  }

  async loadAll(): Promise<Dashboard> {
    const r: JsonObj = await ApiClient.getInstance().get('/api/dashboard');
    const d: JsonObj = getObj(r, 'data');
    DataRepository.applyAuthoritativeWeight(d);
    this.rawDashboard = d;
    this.cached = DataRepository.toDashboard(d);
    this.races = getArr(getObj(d, 'races'), 'list');
    this.applyUserSportFilter();
    return this.cached;
  }

  async refresh(): Promise<Dashboard> {
    await ApiClient.getInstance().get('/api/refresh');
    return this.loadAll();
  }

  async loadUiConfig(): Promise<JsonObj> {
    const r: JsonObj = await ApiClient.getInstance().get('/api/ui-config');
    const ui: JsonObj = getObj(r, 'ui');
    this.uiConfig = Object.keys(ui).length > 0 ? ui : getObj(r, 'data');
    const navs: Array<JsonObj> = getArr(r, 'nav_items');
    if (navs.length > 0) {
      this.navItems = navs;
    }
    this.applyUserSportFilter();
    return this.uiConfig;
  }

  async loadSystemRules(): Promise<JsonObj> {
    const r: JsonObj = await ApiClient.getInstance().get('/api/system/rules');
    const rules: JsonObj = getObj(r, 'rules');
    this.systemRules = Object.keys(rules).length > 0 ? rules : getObj(r, 'data');
    return this.systemRules;
  }

  async loadSettings(): Promise<JsonObj> {
    const r: JsonObj = await ApiClient.getInstance().get('/api/settings');
    const s: JsonObj = getObj(r, 'settings');
    this.settings = Object.keys(s).length > 0 ? s : getObj(r, 'data');
    return this.settings;
  }

  async loadPlans(): Promise<Array<EventPlan>> {
    const r: JsonObj = await ApiClient.getInstance().get('/api/plans');
    const arr: Array<JsonObj> = getArr(r, 'plans');
    const evs: Array<JsonObj> = getArr(r, 'events');
    const out: Array<JsonObj> = arr.length > 0 ? arr : (evs.length > 0 ? evs : getArr(getObj(r, 'data'), 'events'));
    const plans: Array<EventPlan> = [];
    for (let i = 0; i < out.length; i++) {
      plans.push(eventFromJson(out[i]));
    }
    this.plans = plans;
    return this.plans;
  }

  async loadGears(): Promise<Array<JsonObj>> {
    const r: JsonObj = await ApiClient.getInstance().get('/api/gear');
    const arr: Array<JsonObj> = getArr(r, 'gear');
    this.gears = arr.length > 0 ? arr : getArr(getObj(r, 'data'), 'gear');
    return this.gears;
  }

  static toDashboard(d: JsonObj): Dashboard {
    const athRaw: JsonObj = getObj(d, 'athlete');
    const athlete: Athlete = {
      id: getStr(athRaw, 'id'), name: getStr(athRaw, 'name'),
      weight: getNum(athRaw, 'weight'), maxHr: getNum(athRaw, 'max_hr'),
      ftp: getNum(athRaw, 'ftp'), timezone: getStr(athRaw, 'timezone')
    };
    const rawActs: Array<JsonObj> = getArr(d, 'activities');
    const acts: Array<Activity> = [];
    for (let i = 0; i < rawActs.length; i++) {
      acts.push(activityFromJson(rawActs[i]));
    }
    const rawEvents: Array<JsonObj> = getArr(d, 'events');
    const events: Array<EventPlan> = [];
    for (let i = 0; i < rawEvents.length; i++) {
      events.push(eventFromJson(rawEvents[i]));
    }
    const rawLoad: Array<JsonObj> = getArr(d, 'load');
    const load: Array<LoadPoint> = [];
    for (let i = 0; i < rawLoad.length; i++) {
      const lp: LoadPoint = {
        date: getStr(rawLoad[i], 'date'), ctl: getNum(rawLoad[i], 'ctl'),
        atl: getNum(rawLoad[i], 'atl'), tsb: getNum(rawLoad[i], 'tsb')
      };
      load.push(lp);
    }
    const ll: JsonObj = getObj(d, 'load_latest');
    const loadLatest: LoadPoint = {
      date: getStr(ll, 'date'), ctl: getNum(ll, 'ctl'), atl: getNum(ll, 'atl'), tsb: getNum(ll, 'tsb')
    };
    const toWell = (o: JsonObj, key: string): WellnessPoint => {
      const id: string = getStr(o, key);
      const w: WellnessPoint = { date: id, raw: o };
      if (AUTH_WEIGHT_HIDE.indexOf(id) < 0) {
        if (id >= AUTH_WEIGHT_START && id <= AUTH_WEIGHT_END) {
          if (hasKey(AUTH_WEIGHT_MAP, id)) {
            w.weight = AUTH_WEIGHT_MAP[id];
          }
        } else if (hasKey(o, 'weight') && o['weight'] !== null) {
          w.weight = getNum(o, 'weight');
        }
      }
      if (hasKey(o, 'rhr') && o['rhr'] !== null) {
        w.rhr = getNum(o, 'rhr');
      }
      if (hasKey(o, 'restingHR') && o['restingHR'] !== null) {
        w.rhr = getNum(o, 'restingHR');
      }
      if (hasKey(o, 'hrv') && o['hrv'] !== null) {
        w.hrv = getNum(o, 'hrv');
      }
      if (hasKey(o, 'sleep') && o['sleep'] !== null) {
        w.sleep = getNum(o, 'sleep');
      }
      if (hasKey(o, 'sleepScore') && o['sleepScore'] !== null) {
        w.sleepScore = getNum(o, 'sleepScore');
      }
      if (hasKey(o, 'sleepSecs') && o['sleepSecs'] !== null) {
        w.sleepSecs = getNum(o, 'sleepSecs');
      }
      if (hasKey(o, 'steps') && o['steps'] !== null) {
        w.steps = getNum(o, 'steps');
      }
      if (hasKey(o, 'vo2max') && o['vo2max'] !== null) {
        w.vo2max = getNum(o, 'vo2max');
      }
      return w;
    };
    const rawWellness: Array<JsonObj> = getArr(d, 'wellness');
    const wellness: Array<WellnessPoint> = [];
    for (let i = 0; i < rawWellness.length; i++) {
      wellness.push(toWell(rawWellness[i], 'date'));
    }
    const rawWellnessAll: Array<JsonObj> = getArr(d, 'wellness_all');
    const wellnessAll: Array<WellnessPoint> = [];
    for (let i = 0; i < rawWellnessAll.length; i++) {
      wellnessAll.push(toWell(rawWellnessAll[i], 'id'));
    }
    const rawSports: Array<JsonObj> = getArr(d, 'sport_list');
    const sportList: Array<SportMeta> = [];
    for (let i = 0; i < rawSports.length; i++) {
      const o: JsonObj = rawSports[i];
      const sm: SportMeta = {
        key: getStr(o, 'key'), label: getStr(o, 'label'), icon: getStr(o, 'icon'),
        category: getStr(o, 'category'), isDistance: getStr(o, 'is_distance') === 'true',
        paceUnit: getStr(o, 'pace_unit'), pbKind: getStr(o, 'pb_kind'), count: getNum(o, 'count')
      };
      sportList.push(sm);
    }
    return {
      athlete: athlete, activities: acts, events: events, load: load, loadLatest: loadLatest,
      wellness: wellness, wellnessAll: wellnessAll,
      years: getArr(d, 'years'), monthsReport: getArr(d, 'months_report'),
      stats: getObj(d, 'stats'), analysis: getObj(d, 'analysis'),
      bySport: getObj(d, 'by_sport'), sportList: sportList,
      sportMetaEffective: getObj(d, 'sport_meta_effective'),
      categoryMetaEffective: getObj(d, 'category_meta_effective'),
      races: getObj(d, 'races'), gearAlias: getObj(d, 'gear_alias'),
      systemRules: getObj(d, 'system_rules'), generated: getStr(d, 'generated')
    };
  }
}
