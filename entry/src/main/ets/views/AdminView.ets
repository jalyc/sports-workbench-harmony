import { pasteboard } from '@kit.BasicServicesKit';
import { PaletteColors, PALETTES, DEFAULT_NAV, NAV_ICON, NavItem } from '../common/Constants';
import { JsonObj, getStr, getNum, getBool, getArr, getObj, getStrArr, hasKey } from '../common/JsonUtil';
import { DataRepository } from '../data/DataRepository';
import { ApiClient } from '../data/ApiClient';
import { SessionStore } from '../data/SessionStore';
import { ImageService } from '../data/ImageService';
import { FileService } from '../data/FileService';
import { AuthImage, StateBox } from '../components/CommonComponents';

interface PBRule {
  primary: string;
  secondary: string;
}

interface PbKindDef {
  k: string;
  label: string;
}

interface OvModuleDef {
  key: string;
  label: string;
}

interface KpiDef {
  key: string;
  label: string;
}

interface NtEvItem {
  code: string;
  label: string;
}

interface NtEvGroup {
  g: string;
  items: Array<NtEvItem>;
}

interface FieldP {
  label: string;
  value: string;
  hint: string;
  placeholder: string;
  numeric: boolean;
  password: boolean;
  onChange: (v: string) => void;
}

interface ToggleP {
  label: string;
  desc: string;
  on: boolean;
  onChange: (v: boolean) => void;
}

interface ChipP {
  text: string;
  on: boolean;
  onTap: () => void;
}

interface BtnP {
  text: string;
  primary: boolean;
  danger: boolean;
  onTap: () => void;
}

interface ProviderRow {
  id: number;
  name: string;
  model: string;
  base: string;
  isDefault: boolean;
  enabled: boolean;
  verified: boolean;
  verifyError: string;
  keySet: boolean;
  note: string;
  supportsJson: boolean;
}

interface OverrideRow {
  type: string;
  name: string;
  primary: string;
  secondary: string;
}

interface CatRow {
  key: string;
  name: string;
  bits: string;
}

const PB_METRIC_KEYS: Record<string, Array<string>> = {
  'pace': ['pace', 'km', 'min', 'elev'],
  'speed': ['speed', 'km', 'min'],
  'tss': ['tss', 'min', 'km']
};

const PB_DEFAULT: Record<string, PBRule> = {
  'pace': { primary: 'pace', secondary: 'km' },
  'speed': { primary: 'speed', secondary: 'km' },
  'tss': { primary: 'tss', secondary: 'min' }
};

const PB_KINDS: Array<PbKindDef> = [
  { k: 'pace', label: '配速型（跑步/步行/游泳）' },
  { k: 'speed', label: '速度型（骑行/滑雪/划船）' },
  { k: 'tss', label: '时长型（力量/球类/训练）' }
];

const PB_METRIC_NAME: Record<string, string> = {
  'pace': '配速（越快越好）', 'speed': '速度（越快越好）', 'km': '距离（越远越好）',
  'min': '时长（越久越好）', 'tss': '负荷 TSS（越高越好）', 'elev': '累计爬升（越高越好）'
};

const OV_MODULES: Array<OvModuleDef> = [
  { key: 'countdown', label: '🏁 赛事信息' }, { key: 'kpi', label: '📊 总览数据' },
  { key: 'best', label: '🏆 最佳成绩' }, { key: 'gear', label: '👟 运动装备' },
  { key: 'bars', label: '📊 月运动量' }, { key: 'month', label: '🗓️ 月度报告' },
  { key: 'load', label: '⚡ 训练状态' }, { key: 'recent', label: '📝 近期活动' },
  { key: 'plan', label: '📅 训练计划' }, { key: 'health', label: '💚 身体状态' }
];

const OV_SORTABLE_KEYS: Array<string> = ['kpi', 'best', 'gear', 'bars', 'month', 'load', 'recent', 'plan', 'health'];

const KPI_DEFS: Array<KpiDef> = [
  { key: 'primary', label: '📏 里程/时长' }, { key: 'count', label: '🏃 运动次数' },
  { key: 'hours', label: '⏱️ 累计时长' }, { key: 'tss', label: '⚡ 训练负荷' }
];

const NT_EVENTS: Array<NtEvGroup> = [
  {
    g: '运动', items: [
      { code: 'activity_new', label: '新运动记录' }, { code: 'race_mark', label: '赛事标记' },
      { code: 'gear_mark', label: '装备标记' }
    ]
  },
  {
    g: '装备', items: [
      { code: 'gear_add', label: '新增装备' }, { code: 'gear_update', label: '修改装备' },
      { code: 'gear_delete', label: '删除装备' }, { code: 'gear_retire', label: '装备退役' }
    ]
  },
  {
    g: '赛事训练', items: [
      { code: 'plan_add', label: '计划添加' }, { code: 'plan_update', label: '计划修改' },
      { code: 'plan_delete', label: '计划删除' }, { code: 'race_remind', label: '赛前提醒' },
      { code: 'workout_remind', label: '训练提醒' }
    ]
  },
  {
    g: '健康', items: [
      { code: 'wellness_update', label: '健康数据更新' }, { code: 'health_periodic', label: '健康定期报告' },
      { code: 'load_periodic', label: '身体负荷报告' }, { code: 'advice_periodic', label: '训练建议报告' }
    ]
  },
  {
    g: '周期分析', items: [
      { code: 'activity_weekly', label: '每周运动分析' }, { code: 'activity_monthly', label: '每月运动分析' },
      { code: 'pb_training_review', label: 'PB 训练复盘' }
    ]
  },
  {
    g: '系统状态', items: [
      { code: 'conn_error', label: '连接异常' }, { code: 'conn_recover', label: '连接恢复' },
      { code: 'ai_error', label: 'AI 故障' }, { code: 'ai_quota', label: 'AI 用量提醒' }
    ]
  }
];

const NT_PERIODIC: Array<string> = [
  'wellness_update', 'health_periodic', 'load_periodic', 'advice_periodic',
  'activity_weekly', 'activity_monthly', 'pb_training_review'
];

const NT_REMIND: Array<string> = ['race_remind', 'workout_remind'];
const NT_FIXED_FREQ: Record<string, string> = {
  'activity_weekly': 'weekly', 'activity_monthly': 'monthly', 'wellness_update': 'daily'
};
const NT_WEEK_CN: Array<string> = ['一', '二', '三', '四', '五', '六', '日'];
const NT_PARAM_HINT: Record<string, Array<string>> = {
  'activity_new': ['activity_name', 'activity_type', 'distance_km', 'pace', 'tss', 'ctl', 'atl', 'tsb', 'is_pb', 'pb_metric', 'pb_value', 'pb_gap_text', 'ai_headline', 'ai_highlights', 'ai_suggestions', 'ai_on'],
  'race_mark': ['race_name', 'activity_name', 'activity_date', 'distance_km', 'duration_min', 'pace', 'tss', 'elevation', 'avg_hr', 'is_pb', 'pb_metric', 'pb_value', 'ai_headline', 'ai_on'],
  'gear_mark': ['gear_name', 'gear_type_cn', 'activity_name', 'activity_date', 'distance_km', 'pace', 'purchased', 'sports_cn', 'notes', 'serve_days', 'total_sessions', 'total_km', 'total_hours', 'total_races', 'sport_list', 'best_pace', 'pb_list', 'race_list', 'ai_portrait', 'ai_gear_role', 'ai_on'],
  'gear_add': ['gear_name', 'gear_type', 'gear_type_cn', 'purchased', 'sports_cn', 'notes', 'session_count', 'total_km', 'race_count', 'ai_portrait', 'ai_gear_role', 'ai_on'],
  'gear_update': ['gear_name', 'gear_type', 'gear_type_cn', 'change_detail', 'purchased', 'sports_cn', 'notes', 'ai_portrait'],
  'gear_delete': ['gear_name', 'gear_type'],
  'gear_retire': ['gear_name', 'gear_type', 'gear_type_cn', 'retire_date', 'serve_start', 'serve_end', 'serve_days', 'total_sessions', 'total_km', 'total_hours', 'total_races', 'sport_list', 'best_pace', 'pb_list', 'race_list', 'ai_portrait', 'ai_on'],
  'plan_add': ['plan_kind', 'plan_name', 'plan_date', 'plan_time', 'plan_type', 'days_left', 'plan_desc', 'has_linked_race', 'linked_race_name', 'linked_race_days'],
  'plan_update': ['plan_kind', 'plan_name', 'plan_date', 'plan_time', 'plan_type', 'days_left', 'change_detail', 'plan_desc', 'has_linked_race', 'linked_race_name'],
  'plan_delete': ['plan_kind', 'plan_name', 'plan_date'],
  'race_remind': ['race_name', 'race_date', 'race_time', 'days_left', 'race_goal', 'has_plan', 'plan_count', 'plan_list'],
  'workout_remind': ['remind_round', 'plan_name', 'plan_date', 'plan_time', 'plan_type', 'days_left', 'plan_desc', 'has_linked_race', 'linked_race_name', 'linked_race_days'],
  'wellness_update': ['date', 'weight', 'rhr', 'hrv', 'sleep', 'sleep_score', 'weight_delta', 'rhr_delta', 'hrv_delta', 'ai_health_text', 'ai_on'],
  'health_periodic': ['period_label', 'period_start', 'period_end', 'health_days', 'weight', 'weight_delta', 'rhr', 'rhr_delta', 'hrv', 'hrv_delta', 'sleep', 'sleep_score', 'ai_health_headline', 'ai_health_summary', 'ai_health_suggestion', 'ai_on'],
  'load_periodic': ['period_label', 'ctl', 'atl', 'tsb', 'tss_total', 'monotony', 'strain', 'ai_load_state', 'ai_load_explain', 'ai_load_suggestion', 'ai_load_caution', 'ai_on'],
  'advice_periodic': ['period_label', 'ai_focus', 'ai_week_plan', 'ai_intensity_note', 'ai_recovery_note', 'ai_caution', 'ai_on'],
  'activity_weekly': ['period_label', 'period_start', 'period_end', 'activity_count', 'total_km', 'total_hours', 'tss_total', 'elev_gain', 'pb_count', 'ai_headline', 'ai_overview', 'ai_volume_comment', 'ai_intensity_comment', 'ai_load_comment', 'ai_highlights', 'ai_suggestions', 'ai_on'],
  'activity_monthly': ['period_label', 'period_start', 'period_end', 'activity_count', 'total_km', 'total_hours', 'tss_total', 'elev_gain', 'pb_count', 'ai_headline', 'ai_overview', 'ai_volume_comment', 'ai_intensity_comment', 'ai_load_comment', 'ai_highlights', 'ai_suggestions', 'ai_on'],
  'pb_training_review': ['pb_metric', 'pb_activity_name', 'pb_date', 'pb_value', 'weekly_km', 'weekly_tss', 'period_label', 'activity_count', 'total_km', 'tss_total', 'ai_headline', 'ai_overview', 'ai_volume_comment', 'ai_intensity_comment', 'ai_load_comment', 'ai_highlights', 'ai_suggestions', 'ai_pb_text', 'ai_on'],
  'conn_error': ['conn_status', 'error_kind', 'error_msg', 'last_success_time', 'error_kind_auth'],
  'conn_recover': ['now'],
  'ai_error': ['error_msg', 'now'],
  'ai_quota': ['used', 'limit', 'ratio', 'threshold', 'quota_exhausted']
};

const ICON_CHOICES: Array<string> = ['🏃', '🚴', '🏊', '🚶', '🥾', '💪', '🎾', '🏸', '🏀', '⚽', '🧘', '🔥',
  '🏅', '🏆', '🏁', '⚡', '❤️', '📅', '📊', '📈', '👟', '🌐', '⛷️', '🚣', '🤸', '🏋️', '🧗', '🛹', '⛰️', '🌊'];

function cloneObj(o: JsonObj): JsonObj {
  const out: JsonObj = {} as JsonObj;
  const keys: Array<string> = Object.keys(o);
  for (let i = 0; i < keys.length; i++) {
    out[keys[i]] = o[keys[i]];
  }
  return out;
}

function withoutKey(o: JsonObj, key: string): JsonObj {
  const out: JsonObj = {} as JsonObj;
  const keys: Array<string> = Object.keys(o);
  for (let i = 0; i < keys.length; i++) {
    if (keys[i] !== key) {
      out[keys[i]] = o[keys[i]];
    }
  }
  return out;
}

function toObjArr(arr: Array<string>): Array<Object> {
  const out: Array<Object> = [];
  for (let i = 0; i < arr.length; i++) {
    out.push(arr[i]);
  }
  return out;
}

function numArr(arr: Array<number>): Array<Object> {
  const out: Array<Object> = [];
  for (let i = 0; i < arr.length; i++) {
    out.push(arr[i]);
  }
  return out;
}

function hasStr(arr: Array<string>, s: string): boolean {
  for (let i = 0; i < arr.length; i++) {
    if (arr[i] === s) {
      return true;
    }
  }
  return false;
}

/**
 * 后台设置：7 大分区与网页端 1:1 对齐
 * 账号与安全 / 外观与导航 / 默认与统计口径(PB规则编辑+导出) / AI 智能分析(模型+图片识别) /
 * 通知推送(渠道+订阅+周期+提醒+模板+历史) / 全局规则(主管理员) / 用户管理(主管理员)
 */
@Component
export struct AdminView {
  @Prop c: PaletteColors;
  onThemeChanged: () => void = () => {};
  onReload: () => void = () => {};

  @State groupIdx: number = 0;
  @State loaded: boolean = false;
  @State isAdmin: boolean = false;
  @State toast: string = '';

  // 账号
  @State hasKey: boolean = false;
  @State keyMasked: string = '';
  @State keyValid: boolean = false;
  @State athleteId: string = '';
  @State apiKeyInput: string = '';
  @State aidInput: string = '';
  @State hasAvatar: boolean = false;
  @State avatarTick: number = 0;
  @State oldPw: string = '';
  @State newPw: string = '';
  @State newPw2: string = '';

  // 外观
  @State ui: JsonObj = {} as JsonObj;
  @State heroShowMode: string = 'race';
  @State heroRecentSport: string = 'ALL';
  @State colorPreset: string = 'indigo';
  @State aiCardStyle: string = 'classic';
  @State themeMode: string = 'auto';
  @State darkStart: string = '19';
  @State darkEnd: string = '6';
  @State brandTitle: string = '我的运动台';
  @State quotesText: string = '';
  @State recentCount: string = '7';
  @State gearCount: string = '3';
  @State kpiCards: JsonObj = {} as JsonObj;
  @State navOrder: Array<string> = [];
  @State navLabels: JsonObj = {} as JsonObj;
  @State baseLabels: JsonObj = {} as JsonObj;
  @State ovModules: JsonObj = {} as JsonObj;
  @State ovOrder: Array<string> = [];

  // 统计口径
  @State autoSports: boolean = true;
  @State enabledSports: JsonObj = {} as JsonObj;
  @State defaultSport: string = 'ALL';
  @State analysisDefaultSport: string = 'ALL';
  @State loadDefaultSport: string = 'ALL';
  @State defaultYearMode: string = 'latest';
  @State gearRank: string = 'pb';
  @State gearAllScope: string = 'all';
  @State gearAllOrder: string = 'purchased_desc';
  @State activityPageSize: string = '60';
  @State pbCellCount: string = '8';
  @State syncDays: string = '0';
  @State gearAlertKm: string = '0';
  @State pbMinKm: string = '3';
  @State pbRules: JsonObj = {} as JsonObj;
  @State pbOverrides: JsonObj = {} as JsonObj;
  @State pbOvType: string = 'Run';
  @State pbOvPrimary: string = 'pace';
  @State pbOvSecondary: string = 'km';

  // AI
  @State aiUserOn: boolean = false;
  @State aiCoachOn: boolean = false;
  @State aiPrivacy: string = 'strict';
  @State aiDailyLimit: string = '100';
  @State aiHint: string = '';
  @State providers: Array<ProviderRow> = [];
  @State editProvId: number = 0;
  @State pName: string = '';
  @State pModel: string = '';
  @State pBase: string = '';
  @State pKey: string = '';
  @State pNote: string = '';
  @State pJson: boolean = false;
  @State pEnabled: boolean = true;
  @State vExists: boolean = false;
  @State vVerified: boolean = false;
  @State vVerifiedAt: string = '';
  @State vVerifyError: string = '';
  @State vName: string = '';
  @State vModel: string = '';
  @State vBase: string = '';
  @State vKey: string = '';
  @State vEnabled: boolean = true;
  @State vLimit: string = '100';
  @State vUsage: string = '';
  @State vHint: string = '';
  @State visionGlobalOn: boolean = false;

  // 通知
  @State ntStatusText: string = '';
  @State ntGlobalOn: boolean = false;
  @State ntEnabled: boolean = false;
  @State ntSubscribe: JsonObj = {} as JsonObj;
  @State ntPeriod: JsonObj = {} as JsonObj;
  @State ntRemind7: boolean = true;
  @State ntRemind3: boolean = true;
  @State ntRemind1: boolean = true;
  @State ntRemindTime: string = '08:00';
  @State ntWorkoutFirstDay: string = '0';
  @State ntWorkoutMorning: string = '07:00';
  @State ntWorkoutBefore: string = '2';
  @State ntAiAuto: boolean = true;
  @State ntAiThreshold: string = '80';
  @State ntAllowTpl: boolean = true;
  @State channels: Array<JsonObj> = [];
  @State chTypes: JsonObj = {} as JsonObj;
  @State showChForm: boolean = false;
  @State chEditId: string = '';
  @State chType: string = 'dingtalk';
  @State chName: string = '';
  @State chUrl: string = '';
  @State chSecret: string = '';
  @State chEnabled: boolean = true;
  @State tplOpen: boolean = false;
  @State tplEvent: string = 'activity_new';
  @State tplText: string = '';
  @State tplBaseline: string = '';
  @State tplPreview: string = '';
  @State tplPreviewSource: string = '';
  @State tplPreviewShown: boolean = false;
  @State tplSendResult: string = '';
  @State logs: Array<JsonObj> = [];
  @State logTotal: number = 0;
  @State logFilter: string = 'all';

  // 全局规则
  @State rules: JsonObj = {} as JsonObj;
  @State srSiteName: string = '';
  @State srSiteTagline: string = '';
  @State srLoginPalette: string = 'indigo';
  @State srAdoptMode: string = 'auto';
  @State srUnknownCat: string = '';
  @State srUnknownIcon: string = '';
  @State srUnknownLabel: string = '';
  @State srUnknownPb: string = '';
  @State srPending: Array<string> = [];
  @State srPendMap: JsonObj = {} as JsonObj;
  @State srLabelOv: JsonObj = {} as JsonObj;
  @State srIconOv: JsonObj = {} as JsonObj;
  @State srRuleOv: JsonObj = {} as JsonObj;
  @State srCatOv: JsonObj = {} as JsonObj;
  @State srOvType: string = 'Run';
  @State srOvLabel: string = '';
  @State srOvIcon: string = '';
  @State srOvCat: string = '';
  @State srOvPb: string = '';
  @State srCatSel: string = '';
  @State srCatLabel: string = '';
  @State srCatIcon: string = '';
  @State srCatPhrase: string = '';
  @State srGlobalSports: JsonObj = {} as JsonObj;
  @State srLockUser: boolean = false;
  @State lockPersonal: boolean = false;
  @State lockGearRank: boolean = false;
  @State lockGearScope: boolean = false;
  @State lockGearOrder: boolean = false;
  @State lockPb: boolean = false;
  @State srGearRank: string = '';
  @State srGearScope: string = '';
  @State srGearOrder: string = '';
  @State srPbMap: JsonObj = {} as JsonObj;
  @State srAiOn: boolean = false;
  @State srVisionOn: boolean = false;
  @State srNotifyOn: boolean = false;
  @State srNotifyAllowTpl: boolean = true;
  @State srNotifyCap: string = '30';
  @State srNotifyQuiet: boolean = false;
  @State srNotifyQuietFrom: string = '22:00';
  @State srNotifyQuietTo: string = '08:00';
  @State handoffText: string = '';

  // 用户管理
  @State users: Array<JsonObj> = [];
  @State newUsername: string = '';
  @State newPassword: string = '';

  // 弹层
  @State modalKind: string = '';
  @State modalTitle: string = '';
  @State modalMsg: string = '';
  @State modalInput: string = '';
  @State modalInput2: string = '';
  @State modalTarget: string = '';
  @State modalCode: string = '';
  @State iconTarget: string = '';

  aboutToAppear(): void {
    void this.loadAll();
  }

  private tip(msg: string): void {
    this.toast = msg;
  }

  private errText(e: Object): string {
    if (e instanceof Error) {
      return e.message;
    }
    return String(e);
  }

  private groupNames(): Array<string> {
    const out: Array<string> = ['账号与安全', '外观与导航', '默认与统计', 'AI 智能分析', '通知推送'];
    if (this.isAdmin) {
      out.push('全局规则');
      out.push('用户管理');
    }
    return out;
  }

  private sports(): Array<JsonObj> {
    const raw: JsonObj = DataRepository.getInstance().getRaw();
    const arr: Array<JsonObj> = getArr(raw, 'sport_list');
    const out: Array<JsonObj> = [];
    for (let i = 0; i < arr.length; i++) {
      if (getStr(arr[i], 'key') !== 'ALL') {
        out.push(arr[i]);
      }
    }
    return out;
  }

  private sportKeys(): Array<string> {
    const s: Array<JsonObj> = this.sports();
    const out: Array<string> = [];
    for (let i = 0; i < s.length; i++) {
      out.push(getStr(s[i], 'key'));
    }
    if (out.length === 0) {
      out.push('Run', 'Ride', 'Swim', 'Walk');
    }
    return out;
  }

  private sportName(k: string): string {
    const s: Array<JsonObj> = this.sports();
    for (let i = 0; i < s.length; i++) {
      if (getStr(s[i], 'key') === k) {
        return getStr(s[i], 'label', k);
      }
    }
    return k;
  }

  private sportKindOf(k: string): string {
    const s: Array<JsonObj> = this.sports();
    for (let i = 0; i < s.length; i++) {
      if (getStr(s[i], 'key') === k) {
        const pk: string = getStr(s[i], 'pb_kind');
        if (pk.length > 0) {
          return pk;
        }
      }
    }
    return 'pace';
  }

  private categoryKeys(): Array<string> {
    const raw: JsonObj = DataRepository.getInstance().getRaw();
    const cm: JsonObj = getObj(raw, 'category_meta');
    const keys: Array<string> = Object.keys(cm);
    if (keys.length > 0) {
      return keys;
    }
    return ['run', 'ride', 'swim', 'strength'];
  }

  private categoryName(cat: string): string {
    const raw: JsonObj = DataRepository.getInstance().getRaw();
    const cm: JsonObj = getObj(raw, 'category_meta');
    const m: JsonObj = getObj(cm, cat);
    const l: string = getStr(m, 'label');
    return l.length > 0 ? l : cat;
  }

  private async loadAll(): Promise<void> {
    this.loaded = false;
    await this.loadAdminConfig();
    await this.loadAvatar();
    await this.loadAiAdmin();
    await this.loadNotifyAll();
    await this.loadSysRules();
    if (this.isAdmin) {
      await this.loadUsers();
    }
    this.loaded = true;
  }

  private async loadAdminConfig(): Promise<void> {
    try {
      const r: JsonObj = await ApiClient.getInstance().get('/api/admin/config');
      this.hasKey = getBool(r, 'has_key');
      this.keyMasked = getStr(r, 'api_key_masked');
      const kv: Object | undefined = r['key_valid'];
      this.keyValid = kv === true || kv === 'true' || kv === 1;
      this.athleteId = getStr(r, 'athlete_id');
      this.aidInput = this.athleteId;
      const ui: JsonObj = getObj(r, 'ui_config');
      this.ui = ui;
      this.fillAppearance(ui, getArr(r, 'nav_items'));
      this.fillStats(ui);
    } catch (e) {
      this.tip('后台配置加载失败：' + this.errText(e));
    }
  }

  private async loadAvatar(): Promise<void> {
    try {
      const r: JsonObj = await ApiClient.getInstance().get('/api/avatar/status');
      this.hasAvatar = getBool(r, 'has_image');
      this.avatarTick++;
    } catch (e) {
    }
  }

  private fillAppearance(ui: JsonObj, navItems: Array<JsonObj>): void {
    const hm: string = getStr(ui, 'hero_show_mode', 'race');
    this.heroShowMode = (hm === 'race' || hm === 'recent' || hm === 'mix') ? hm : 'race';
    this.heroRecentSport = getStr(ui, 'hero_recent_sport', 'ALL');
    const cp: string = getStr(ui, 'color_preset', 'indigo');
    this.colorPreset = PALETTES[cp] !== undefined ? cp : 'indigo';
    const ac: string = getStr(ui, 'ai_card_style', 'classic');
    this.aiCardStyle = (ac === 'classic' || ac === 'clean' || ac === 'magazine') ? ac : 'classic';
    const tm: string = getStr(ui, 'theme_mode', 'auto');
    this.themeMode = (tm === 'auto' || tm === 'light' || tm === 'dark') ? tm : 'auto';
    this.darkStart = String(getNum(ui, 'dark_start', 19));
    this.darkEnd = String(getNum(ui, 'dark_end', 6));
    this.brandTitle = getStr(ui, 'brand_title', '我的运动台');
    const quotes: Array<string> = getStrArr(ui, 'quotes');
    let qtext: string = '';
    for (let i = 0; i < quotes.length; i++) {
      qtext += (i > 0 ? '\n' : '') + quotes[i];
    }
    this.quotesText = qtext;
    this.recentCount = String(getNum(ui, 'recent_count', 7));
    this.gearCount = String(getNum(ui, 'overview_gear_count', 3));
    const kc: JsonObj = getObj(ui, 'kpi_cards');
    const kNext: JsonObj = {} as JsonObj;
    for (let i = 0; i < KPI_DEFS.length; i++) {
      kNext[KPI_DEFS[i].key] = kc[KPI_DEFS[i].key] !== false;
    }
    this.kpiCards = kNext;
    const base: JsonObj = {} as JsonObj;
    const keys: Array<string> = [];
    for (let i = 0; i < navItems.length; i++) {
      const k: string = getStr(navItems[i], 'key');
      if (k.length > 0) {
        base[k] = getStr(navItems[i], 'label', k);
        keys.push(k);
      }
    }
    if (keys.length === 0) {
      for (let i = 0; i < DEFAULT_NAV.length; i++) {
        base[DEFAULT_NAV[i].key] = NAV_ICON[DEFAULT_NAV[i].key] + ' ' + DEFAULT_NAV[i].label;
        keys.push(DEFAULT_NAV[i].key);
      }
    }
    this.baseLabels = base;
    const labels: JsonObj = cloneObj(getObj(ui, 'nav_labels'));
    this.navLabels = labels;
    const savedOrder: Array<string> = getStrArr(ui, 'nav_order');
    const ord: Array<string> = [];
    for (let i = 0; i < savedOrder.length; i++) {
      if (hasKey(base, savedOrder[i]) && !hasStr(ord, savedOrder[i])) {
        ord.push(savedOrder[i]);
      }
    }
    for (let i = 0; i < keys.length; i++) {
      if (!hasStr(ord, keys[i])) {
        ord.push(keys[i]);
      }
    }
    this.navOrder = ord;
    const mods: JsonObj = getObj(ui, 'overview_modules');
    const mNext: JsonObj = {} as JsonObj;
    for (let i = 0; i < OV_MODULES.length; i++) {
      mNext[OV_MODULES[i].key] = mods[OV_MODULES[i].key] !== false;
    }
    this.ovModules = mNext;
    const ovSaved: Array<string> = getStrArr(ui, 'overview_order');
    const ovOrd: Array<string> = [];
    for (let i = 0; i < ovSaved.length; i++) {
      if (hasStr(OV_SORTABLE_KEYS, ovSaved[i]) && !hasStr(ovOrd, ovSaved[i])) {
        ovOrd.push(ovSaved[i]);
      }
    }
    for (let i = 0; i < OV_SORTABLE_KEYS.length; i++) {
      if (!hasStr(ovOrd, OV_SORTABLE_KEYS[i])) {
        ovOrd.push(OV_SORTABLE_KEYS[i]);
      }
    }
    this.ovOrder = ovOrd;
  }

  private fillStats(ui: JsonObj): void {
    this.autoSports = ui['auto_sports'] !== false;
    const es: Object | undefined = ui['enabled_sports'];
    const eNext: JsonObj = {} as JsonObj;
    const keys: Array<string> = this.sportKeys();
    if (es !== undefined && es !== null && Array.isArray(es)) {
      const arr: Array<Object> = es as Array<Object>;
      for (let i = 0; i < keys.length; i++) {
        eNext[keys[i]] = arr.indexOf(keys[i]) >= 0;
      }
    } else {
      for (let i = 0; i < keys.length; i++) {
        eNext[keys[i]] = true;
      }
    }
    this.enabledSports = eNext;
    this.defaultSport = getStr(ui, 'default_sport', 'ALL');
    this.analysisDefaultSport = getStr(ui, 'analysis_default_sport', 'ALL');
    this.loadDefaultSport = getStr(ui, 'load_default_sport', 'ALL');
    this.defaultYearMode = getStr(ui, 'default_year_mode', 'latest') === 'all' ? 'all' : 'latest';
    this.gearRank = getStr(ui, 'gear_rank', 'pb');
    this.gearAllScope = getStr(ui, 'gear_all_scope', 'all');
    this.gearAllOrder = getStr(ui, 'gear_all_order', 'purchased_desc');
    this.activityPageSize = String(getNum(ui, 'activity_page_size', 60));
    this.pbCellCount = String(getNum(ui, 'pb_cell_count', 8));
    this.syncDays = String(getNum(ui, 'sync_days', 0));
    this.gearAlertKm = String(getNum(ui, 'gear_alert_km', 0));
    this.pbMinKm = String(getNum(ui, 'pb_min_km', 3));
    const rules: JsonObj = getObj(ui, 'pb_rules');
    const nextRules: JsonObj = {} as JsonObj;
    for (let i = 0; i < PB_KINDS.length; i++) {
      const k: string = PB_KINDS[i].k;
      const src: JsonObj = getObj(rules, k);
      const def: PBRule = PB_DEFAULT[k];
      const p: string = getStr(src, 'primary', def.primary);
      const s: string = getStr(src, 'secondary', def.secondary);
      const cell: JsonObj = {} as JsonObj;
      cell['primary'] = p;
      cell['secondary'] = s === p ? def.secondary : s;
      nextRules[k] = cell;
    }
    this.pbRules = nextRules;
    this.pbOverrides = cloneObj(getObj(rules, 'overrides'));
    if (!hasStr(this.sportKeys(), this.pbOvType)) {
      this.pbOvType = this.sportKeys()[0];
    }
  }

  // ================= 账号与安全 =================
  private async saveConn(): Promise<void> {
    const key: string = this.apiKeyInput.trim();
    const aid: string = this.aidInput.trim();
    if (key.length === 0 && aid.length === 0) {
      this.tip('请填写 API Key 或运动员 ID');
      return;
    }
    try {
      this.tip('正在验证密钥…');
      const body: JsonObj = {} as JsonObj;
      if (key.length > 0) {
        body['api_key'] = key;
      }
      if (aid.length > 0) {
        body['athlete_id'] = aid;
      }
      const r: JsonObj = await ApiClient.getInstance().post('/api/admin/config', body);
      this.apiKeyInput = '';
      this.hasKey = getBool(r, 'has_key', this.hasKey);
      this.tip('连接成功，配置已保存并生效');
      this.onReload();
      await this.loadAdminConfig();
    } catch (e) {
      this.tip('保存失败：' + this.errText(e));
    }
  }

  private async uploadAvatar(): Promise<void> {
    try {
      const ok: boolean = await ImageService.uploadAvatar();
      if (ok) {
        this.tip('头像已更新');
        await this.loadAvatar();
      }
    } catch (e) {
      this.tip('头像上传失败：' + this.errText(e));
    }
  }

  private async removeAvatar(): Promise<void> {
    try {
      await ApiClient.getInstance().del('/api/avatar');
      this.tip('已恢复默认头像');
      await this.loadAvatar();
    } catch (e) {
      this.tip('删除失败：' + this.errText(e));
    }
  }

  private async changePassword(): Promise<void> {
    if (this.oldPw.length === 0) {
      this.tip('请输入原密码');
      return;
    }
    if (this.newPw.length < 4) {
      this.tip('新密码至少 4 位');
      return;
    }
    if (this.newPw !== this.newPw2) {
      this.tip('两次密码不一致');
      return;
    }
    try {
      const r: JsonObj = await ApiClient.getInstance().post('/api/admin/password', {
        'old_password': this.oldPw, 'password': this.newPw
      });
      const token: string = getStr(r, 'token');
      if (token.length > 0) {
        SessionStore.setToken(token);
      }
      this.oldPw = '';
      this.newPw = '';
      this.newPw2 = '';
      this.tip(getStr(r, 'msg', '密码已更新'));
    } catch (e) {
      this.tip('更新失败：' + this.errText(e));
    }
  }

  // ================= 外观与导航 =================
  private navLabelOf(k: string): string {
    const v: string = getStr(this.navLabels, k);
    return v.length > 0 ? v : getStr(this.baseLabels, k, k);
  }

  private navTextOf(label: string): string {
    const idx: number = label.indexOf(' ');
    return idx >= 0 ? label.slice(idx + 1) : label;
  }

  private defaultNavText(k: string): string {
    for (let i = 0; i < DEFAULT_NAV.length; i++) {
      if (DEFAULT_NAV[i].key === k) {
        return DEFAULT_NAV[i].label;
      }
    }
    return this.navTextOf(getStr(this.baseLabels, k, k));
  }

  private moveInArr(arr: Array<string>, i: number, j: number): Array<string> {
    const out: Array<string> = [];
    for (let n = 0; n < arr.length; n++) {
      out.push(arr[n]);
    }
    if (i < 0 || j < 0 || i >= out.length || j >= out.length) {
      return out;
    }
    const t: string = out[i];
    out[i] = out[j];
    out[j] = t;
    return out;
  }

  private openNavRename(k: string): void {
    this.modalKind = 'navRename';
    this.modalTitle = '修改导航名称';
    this.modalMsg = '图标固定不可改，只需填写文字；留空即恢复默认「' + this.defaultNavText(k) + '」';
    this.modalTarget = k;
    this.modalInput = this.navTextOf(this.navLabelOf(k));
  }

  private applyNavRename(): void {
    const k: string = this.modalTarget;
    const text: string = this.modalInput.trim();
    let next: JsonObj = cloneObj(this.navLabels);
    if (text.length === 0 || text === this.defaultNavText(k)) {
      next = withoutKey(next, k);
    } else {
      const icon: string = NAV_ICON[k] !== undefined ? NAV_ICON[k] : '';
      next[k] = icon.length > 0 ? (icon + ' ' + text) : text;
    }
    this.navLabels = next;
    this.modalKind = '';
    this.tip('已修改导航名称，保存外观设置后生效');
  }

  private async saveAppearance(): Promise<void> {
    const title: string = this.brandTitle.trim();
    if (title.length === 0) {
      this.tip('品牌标题不能为空');
      return;
    }
    const qLines: Array<string> = this.quotesText.split('\n');
    const quotes: Array<string> = [];
    for (let i = 0; i < qLines.length; i++) {
      const q: string = qLines[i].trim();
      if (q.length > 0) {
        quotes.push(q);
      }
    }
    if (quotes.length === 0) {
      this.tip('请至少填写一句励志语');
      return;
    }
    const merged: JsonObj = cloneObj(this.ui);
    merged['color_preset'] = this.colorPreset;
    merged['ai_card_style'] = this.aiCardStyle;
    merged['hero_show_mode'] = this.heroShowMode;
    merged['hero_recent_sport'] = this.heroRecentSport;
    merged['theme_mode'] = this.themeMode;
    merged['dark_start'] = parseInt(this.darkStart, 10) || 0;
    merged['dark_end'] = parseInt(this.darkEnd, 10) || 0;
    merged['brand_title'] = title;
    merged['quotes'] = toObjArr(quotes);
    merged['nav_order'] = toObjArr(this.navOrder);
    merged['nav_labels'] = this.navLabels;
    merged['recent_count'] = parseInt(this.recentCount, 10) || 7;
    merged['overview_gear_count'] = parseInt(this.gearCount, 10) || 3;
    merged['kpi_cards'] = this.kpiCards;
    merged['overview_modules'] = this.ovModules;
    merged['overview_order'] = toObjArr(this.ovOrder);
    await this.postUiConfig(merged, '外观设置');
  }

  private async postUiConfig(merged: JsonObj, label: string): Promise<void> {
    try {
      const r: JsonObj = await ApiClient.getInstance().post('/api/admin/config', { 'ui_config': merged });
      const saved: JsonObj = getObj(r, 'ui_config');
      this.ui = Object.keys(saved).length > 0 ? saved : merged;
      this.tip(label + '已保存并立即生效');
      this.onThemeChanged();
      this.onReload();
    } catch (e) {
      this.tip('保存失败：' + this.errText(e));
    }
  }

  private async saveStats(): Promise<void> {
    const merged: JsonObj = cloneObj(this.ui);
    merged['auto_sports'] = this.autoSports;
    const esArr: Array<string> = [];
    const keys: Array<string> = this.sportKeys();
    for (let i = 0; i < keys.length; i++) {
      if (this.enabledSports[keys[i]] !== false) {
        esArr.push(keys[i]);
      }
    }
    merged['enabled_sports'] = toObjArr(esArr);
    merged['default_sport'] = this.defaultSport;
    merged['analysis_default_sport'] = this.analysisDefaultSport;
    merged['load_default_sport'] = this.loadDefaultSport;
    merged['default_year_mode'] = this.defaultYearMode;
    merged['gear_rank'] = this.gearRank;
    merged['gear_all_scope'] = this.gearAllScope;
    merged['gear_all_order'] = this.gearAllOrder;
    merged['activity_page_size'] = Math.max(1, Math.min(200, parseInt(this.activityPageSize, 10) || 60));
    merged['pb_cell_count'] = Math.max(6, Math.min(12, parseInt(this.pbCellCount, 10) || 8));
    merged['sync_days'] = Math.max(0, Math.min(3650, parseInt(this.syncDays, 10) || 0));
    merged['gear_alert_km'] = Math.max(0, Math.min(100000, parseInt(this.gearAlertKm, 10) || 0));
    const minKmRaw: number = parseFloat(this.pbMinKm);
    merged['pb_min_km'] = Number.isFinite(minKmRaw) ? Math.max(0, Math.min(100, minKmRaw)) : 3;
    const rulesObj: JsonObj = {} as JsonObj;
    for (let i = 0; i < PB_KINDS.length; i++) {
      const k: string = PB_KINDS[i].k;
      const r: JsonObj = getObj(this.pbRules, k);
      let p: string = getStr(r, 'primary', PB_DEFAULT[k].primary);
      let s: string = getStr(r, 'secondary', PB_DEFAULT[k].secondary);
      if (s === p) {
        s = PB_DEFAULT[k].secondary;
      }
      const cell: JsonObj = {} as JsonObj;
      cell['primary'] = p;
      cell['secondary'] = s;
      rulesObj[k] = cell;
    }
    rulesObj['overrides'] = this.pbOverrides;
    merged['pb_rules'] = rulesObj;
    await this.postUiConfig(merged, '统计设置');
  }

  private addPbOverride(): void {
    if (this.lockPb) {
      this.tip('PB 规则已由主管理员全局锁定');
      return;
    }
    if (this.pbOvPrimary === this.pbOvSecondary) {
      this.tip('主指标与次指标不能相同');
      return;
    }
    const next: JsonObj = cloneObj(this.pbOverrides);
    const cell: JsonObj = {} as JsonObj;
    cell['primary'] = this.pbOvPrimary;
    cell['secondary'] = this.pbOvSecondary;
    next[this.pbOvType] = cell;
    this.pbOverrides = next;
    this.tip('已添加覆盖，点「保存统计设置」生效');
  }

  private removePbOverride(t: string): void {
    if (this.lockPb) {
      this.tip('PB 规则已由主管理员全局锁定');
      return;
    }
    this.pbOverrides = withoutKey(this.pbOverrides, t);
  }

  private pbOverrideRows(): Array<OverrideRow> {
    const out: Array<OverrideRow> = [];
    const keys: Array<string> = Object.keys(this.pbOverrides);
    for (let i = 0; i < keys.length; i++) {
      const t: string = keys[i];
      const r: JsonObj = getObj(this.pbOverrides, t);
      out.push({
        type: t, name: this.sportName(t),
        primary: getStr(r, 'primary'), secondary: getStr(r, 'secondary')
      });
    }
    return out;
  }

  private async resetUiDefaults(): Promise<void> {
    try {
      const r: JsonObj = await ApiClient.getInstance().get('/api/ui-config?defaults=1');
      const ui: JsonObj = getObj(r, 'ui');
      if (Object.keys(ui).length > 0) {
        this.ui = ui;
        this.fillAppearance(ui, getArr(r, 'nav_items'));
        this.fillStats(ui);
        this.tip('已填入默认值，点各处「保存」后生效');
      }
    } catch (e) {
      this.tip('获取默认值失败：' + this.errText(e));
    }
  }

  private async exportData(fmt: string): Promise<void> {
    const name: string = fmt === 'csv' ? 'sports-export.csv' : (fmt === 'zip' ? 'sports-backup.zip' : 'sports-export.json');
    const res: string = await FileService.downloadGet('/api/admin/export?fmt=' + fmt, name);
    this.tip(res.length > 0 ? ('导出成功：' + res) : '导出已取消或失败');
  }

  // ================= AI =================
  private async loadAiAdmin(): Promise<void> {
    try {
      const r: JsonObj = await ApiClient.getInstance().get('/api/ai/config');
      const cfg: JsonObj = getObj(r, 'config');
      this.aiUserOn = getBool(cfg, 'enabled');
      this.aiCoachOn = getBool(cfg, 'coach_enabled');
      this.aiPrivacy = getStr(cfg, 'privacy_level', 'strict');
      this.aiDailyLimit = String(getNum(cfg, 'daily_limit', 100));
      const vlim: number = Math.round(getNum(cfg, 'vision_daily_limit', 100));
      if (vlim > 0) {
        this.vLimit = String(vlim);
      }
      const list: Array<JsonObj> = getArr(r, 'providers');
      const rows: Array<ProviderRow> = [];
      for (let i = 0; i < list.length; i++) {
        const p: JsonObj = list[i];
        rows.push({
          id: getNum(p, 'id'), name: getStr(p, 'name'), model: getStr(p, 'model'),
          base: getStr(p, 'base_url'),
          isDefault: getBool(p, 'is_default'), enabled: p['enabled'] !== false && p['enabled'] !== 0 && p['enabled'] !== 'false',
          verified: getBool(p, 'verified'), verifyError: getStr(p, 'verify_error'),
          keySet: getBool(p, 'api_key_set'), note: getStr(p, 'note'),
          supportsJson: getBool(p, 'supports_json_mode')
        });
      }
      this.providers = rows;
    } catch (e) {
    }
    await this.loadAiStatus();
    await this.loadAiVision();
  }

  private async loadAiStatus(): Promise<void> {
    try {
      const s: JsonObj = await ApiClient.getInstance().get('/api/ai/status');
      const globalOn: boolean = getBool(s, 'global_enabled');
      const configured: boolean = getBool(s, 'configured');
      const userOn: boolean = getBool(s, 'user_enabled');
      this.visionGlobalOn = getBool(s, 'vision_global_enabled');
      if (!globalOn) {
        this.aiHint = '⛔ 全站 AI 尚未开启：需管理员在「全局规则 → AI 功能」开启后，你填的 Key 才会生效。';
      } else if (!configured) {
        this.aiHint = '⚠️ 全站已允许 AI，但你还没填自己的 Key，请在下方运动分析模型点「编辑」粘贴你的 API Key。';
      } else if (!userOn) {
        this.aiHint = '🔕 你已关闭自己的 AI 开关，开启后即可使用。';
      } else {
        this.aiHint = '✅ 已就绪：全站已开启、你已配置 Key，打开任意运动详情即可看到「AI 教练解读」。';
      }
      const used: number = getNum(s, 'vision_used_today', 0);
      const lim: number = getNum(s, 'vision_daily_limit', 100);
      this.vUsage = '📊 今日图片识别：' + String(used) + ' / ' + String(lim) + ' 次' +
        (used >= lim ? '（已用完）' : '（剩余 ' + String(Math.max(0, lim - used)) + ' 次；测试不占次数）');
    } catch (e) {
    }
  }

  private async loadAiVision(): Promise<void> {
    try {
      const j: JsonObj = await ApiClient.getInstance().get('/api/ai/vision');
      const vRaw: Object | undefined = j['vision'];
      const v: JsonObj = (vRaw !== undefined && vRaw !== null) ? getObj(j, 'vision') : ({} as JsonObj);
      if (vRaw === undefined || vRaw === null) {
        this.vExists = false;
        this.vVerified = false;
        this.vVerifiedAt = '';
        this.vVerifyError = '';
        this.vName = '';
        this.vModel = '';
        this.vBase = '';
        this.vKey = '';
        this.vEnabled = true;
        this.vHint = '尚未配置。证书识别当前不会调用任何模型。';
        return;
      }
      this.vExists = true;
      this.vName = getStr(v, 'name');
      this.vModel = getStr(v, 'model');
      this.vBase = getStr(v, 'base_url');
      this.vKey = '';
      const en: Object | undefined = v['enabled'];
      this.vEnabled = !(en === false || en === 0 || en === '0' || en === 'false');
      this.vVerified = getBool(v, 'verified');
      this.vVerifiedAt = getStr(v, 'verified_at');
      this.vVerifyError = getStr(v, 'verify_error');
      if (getBool(j, 'ok')) {
        const lim: number = getNum(j, 'vision_daily_limit', 0);
        if (lim > 0) {
          this.vLimit = String(lim);
        }
      }
      if (this.vVerified) {
        this.vHint = '✅ 已通过图片识别测试（' + this.vVerifiedAt + '），证书识别可用。';
      } else if (this.vVerifyError.length > 0) {
        this.vHint = '⚠️ 上次测试失败：' + this.vVerifyError;
      } else {
        this.vHint = '已保存，但还没测试。点「测试图片识别」确认模型能看图后即可使用。';
      }
    } catch (e) {
    }
  }

  private resetProviderForm(): void {
    this.editProvId = 0;
    this.pName = '';
    this.pModel = '';
    this.pBase = '';
    this.pKey = '';
    this.pNote = '';
    this.pJson = false;
    this.pEnabled = true;
  }

  private editProvider(p: ProviderRow): void {
    this.editProvId = p.id;
    this.pName = p.name;
    this.pModel = p.model;
    this.pBase = p.base;
    this.pKey = '';
    this.pNote = p.note;
    this.pJson = p.supportsJson;
    this.pEnabled = p.enabled;
    this.tip('已载入「' + p.name + '」，API Key 留空表示不改');
  }

  private async saveProvider(): Promise<void> {
    if (this.pName.trim().length === 0 || this.pModel.trim().length === 0 || this.pBase.trim().length === 0) {
      this.tip('请填名称、模型 ID 和接口地址');
      return;
    }
    try {
      const body: JsonObj = {} as JsonObj;
      if (this.editProvId > 0) {
        body['id'] = this.editProvId;
      }
      body['name'] = this.pName.trim();
      body['model'] = this.pModel.trim();
      body['base_url'] = this.pBase.trim();
      body['api_key'] = this.pKey.trim();
      body['note'] = this.pNote.trim();
      body['supports_json_mode'] = this.pJson ? 1 : 0;
      body['enabled'] = this.pEnabled ? 1 : 0;
      await ApiClient.getInstance().post('/api/ai/providers', body);
      this.tip('模型已保存');
      this.resetProviderForm();
      await this.loadAiAdmin();
    } catch (e) {
      this.tip('保存失败：' + this.errText(e));
    }
  }

  private async saveAiConfig(): Promise<void> {
    try {
      const cfg: JsonObj = {} as JsonObj;
      cfg['enabled'] = this.aiUserOn ? 1 : 0;
      cfg['coach_enabled'] = this.aiCoachOn ? 1 : 0;
      cfg['privacy_level'] = this.aiPrivacy;
      cfg['daily_limit'] = Math.max(1, parseInt(this.aiDailyLimit, 10) || 100);
      await ApiClient.getInstance().post('/api/ai/config', { 'config': cfg });
      this.tip('AI 设置已保存');
      await this.loadAiStatus();
    } catch (e) {
      this.tip('保存失败：' + this.errText(e));
    }
  }

  private async providerAction(path: string, body: JsonObj, okMsg: string, reload: boolean): Promise<void> {
    try {
      await ApiClient.getInstance().post(path, body);
      this.tip(okMsg);
      if (reload) {
        await this.loadAiAdmin();
      }
    } catch (e) {
      this.tip('操作失败：' + this.errText(e));
    }
  }

  private async testProvider(id: number): Promise<void> {
    try {
      this.tip('正在测试连接…');
      const body: JsonObj = {} as JsonObj;
      if (id > 0) {
        body['id'] = id;
      }
      if (id <= 0) {
        body['base_url'] = this.pBase.trim();
        body['api_key'] = this.pKey.trim();
        body['model'] = this.pModel.trim();
        body['supports_json_mode'] = this.pJson ? 1 : 0;
      }
      const j: JsonObj = await ApiClient.getInstance().post('/api/ai/providers/test', body);
      this.tip('连接成功：' + getStr(j, 'preview').slice(0, 30));
      if (id > 0) {
        await this.loadAiAdmin();
      }
    } catch (e) {
      this.tip('测试失败：' + this.errText(e));
      if (id > 0) {
        await this.loadAiAdmin();
      }
    }
  }

  private async moveProvider(idx: number, dir: number): Promise<void> {
    const j: number = idx + dir;
    if (j < 0 || j >= this.providers.length) {
      return;
    }
    const ids: Array<Object> = [];
    for (let i = 0; i < this.providers.length; i++) {
      ids.push(this.providers[i].id);
    }
    const tmp: Object = ids[idx];
    ids[idx] = ids[j];
    ids[j] = tmp;
    await this.providerAction('/api/ai/providers/reorder', { 'ids': ids } as JsonObj, '已调整顺序', true);
  }

  private async saveVision(): Promise<void> {
    try {
      const body: JsonObj = {} as JsonObj;
      body['name'] = this.vName.trim();
      body['model'] = this.vModel.trim();
      body['base_url'] = this.vBase.trim();
      body['api_key'] = this.vKey.trim();
      body['enabled'] = this.vEnabled ? 1 : 0;
      const lim: number = parseInt(this.vLimit, 10);
      if (Number.isFinite(lim) && lim > 0) {
        body['vision_daily_limit'] = lim;
      }
      await ApiClient.getInstance().post('/api/ai/vision', body);
      this.tip('图片识别模型已保存，请点「测试图片识别」验证');
      await this.loadAiVision();
      await this.loadAiStatus();
    } catch (e) {
      this.tip('保存失败：' + this.errText(e));
    }
  }

  private async testVision(): Promise<void> {
    try {
      this.tip('正在用样图测试图片识别…');
      const key: string = this.vKey.trim();
      const body: JsonObj = {} as JsonObj;
      if (key.length > 0) {
        body['api_key'] = key;
      }
      await ApiClient.getInstance().post('/api/ai/vision/test', body);
      this.tip('图片识别模型可用');
    } catch (e) {
      this.tip('测试失败：' + this.errText(e));
    }
    await this.loadAiVision();
    await this.loadAiStatus();
  }

  private async deleteVision(): Promise<void> {
    try {
      await ApiClient.getInstance().post('/api/ai/vision/delete', {} as JsonObj);
      this.tip('图片识别模型已清除');
      await this.loadAiVision();
      await this.loadAiStatus();
    } catch (e) {
      this.tip('清除失败：' + this.errText(e));
    }
  }

  // ================= 通知推送 =================
  private async loadNotifyAll(): Promise<void> {
    await this.loadNotifyConfig();
    await this.loadNotifyChannels();
    await this.loadNotifyLog();
  }

  private async loadNotifyConfig(): Promise<void> {
    try {
      const st: JsonObj = await ApiClient.getInstance().get('/api/notify/status');
      this.ntGlobalOn = getBool(st, 'global_enabled');
      const state: string = getStr(st, 'state');
      this.ntStatusText = '当前状态：' + state + ' · 渠道 ' + String(getNum(st, 'verified_count')) + '/' +
        String(getNum(st, 'channel_count')) + ' 已测试 · 已订阅 ' + String(getNum(st, 'subscribed')) + ' 项' +
        (this.ntGlobalOn ? '' : '（全站总闸未开启）');
    } catch (e) {
    }
    try {
      const cj: JsonObj = await ApiClient.getInstance().get('/api/notify/config');
      this.ntAllowTpl = cj['allow_custom_template'] !== false;
      const cfg: JsonObj = getObj(cj, 'config');
      this.ntEnabled = getBool(cfg, 'notify_enabled');
      const subRaw: JsonObj = getObj(cfg, 'notify_subscribe');
      const sub: JsonObj = {} as JsonObj;
      for (let i = 0; i < NT_EVENTS.length; i++) {
        for (let j = 0; j < NT_EVENTS[i].items.length; j++) {
          const code: string = NT_EVENTS[i].items[j].code;
          sub[code] = subRaw[code] === true;
        }
      }
      this.ntSubscribe = sub;
      const perRaw: JsonObj = getObj(cfg, 'notify_period');
      const per: JsonObj = {} as JsonObj;
      const active: Array<string> = this.activePeriodicCodes();
      for (let i = 0; i < active.length; i++) {
        const code: string = active[i];
        const src: JsonObj = getObj(perRaw, code);
        const cell: JsonObj = {} as JsonObj;
        cell['freq'] = getStr(src, 'freq', 'weekly');
        cell['weekday'] = getNum(src, 'weekday', 1);
        cell['day'] = getNum(src, 'day', 1);
        cell['time'] = getStr(src, 'time', '09:00');
        per[code] = cell;
      }
      this.ntPeriod = per;
      const days: Array<Object> = [];
      const rdRaw: Object | undefined = cfg['notify_remind_days'];
      if (rdRaw !== undefined && rdRaw !== null && Array.isArray(rdRaw)) {
        const arr: Array<Object> = rdRaw as Array<Object>;
        for (let i = 0; i < arr.length; i++) {
          days.push(arr[i]);
        }
      }
      if (rdRaw === undefined || rdRaw === null) {
        days.push(7);
        days.push(3);
        days.push(1);
      }
      this.ntRemind7 = days.indexOf(7) >= 0 || days.indexOf('7') >= 0;
      this.ntRemind3 = days.indexOf(3) >= 0 || days.indexOf('3') >= 0;
      this.ntRemind1 = days.indexOf(1) >= 0 || days.indexOf('1') >= 0;
      this.ntRemindTime = getStr(cfg, 'notify_remind_time', '08:00');
      this.ntWorkoutFirstDay = String(getNum(cfg, 'notify_workout_first_day', 0));
      this.ntWorkoutMorning = getStr(cfg, 'notify_workout_morning', '07:00');
      this.ntWorkoutBefore = String(getNum(cfg, 'notify_workout_before_h', 2));
      this.ntAiAuto = cfg['notify_ai_auto_generate'] !== false;
      this.ntAiThreshold = String(getNum(cfg, 'notify_ai_threshold', 80));
    } catch (e) {
    }
  }

  private activePeriodicCodes(): Array<string> {
    const out: Array<string> = [];
    for (let i = 0; i < NT_PERIODIC.length; i++) {
      if (this.ntSubscribe[NT_PERIODIC[i]] === true) {
        out.push(NT_PERIODIC[i]);
      }
    }
    return out;
  }

  private hasRemindEvent(): boolean {
    for (let i = 0; i < NT_REMIND.length; i++) {
      if (this.ntSubscribe[NT_REMIND[i]] === true) {
        return true;
      }
    }
    return false;
  }

  private subscribedCount(): number {
    let n: number = 0;
    const keys: Array<string> = Object.keys(this.ntSubscribe);
    for (let i = 0; i < keys.length; i++) {
      if (this.ntSubscribe[keys[i]] === true) {
        n++;
      }
    }
    return n;
  }

  private toggleSubscribe(code: string): void {
    const next: JsonObj = cloneObj(this.ntSubscribe);
    next[code] = next[code] !== true;
    this.ntSubscribe = next;
    const per: JsonObj = cloneObj(this.ntPeriod);
    const active: Array<string> = this.activePeriodicCodes();
    for (let i = 0; i < active.length; i++) {
      if (!hasKey(per, active[i])) {
        const cell: JsonObj = {} as JsonObj;
        cell['freq'] = 'weekly';
        cell['weekday'] = 1;
        cell['day'] = 1;
        cell['time'] = '09:00';
        per[active[i]] = cell;
      }
    }
    this.ntPeriod = per;
  }

  private periodGet(code: string, field: string): string {
    const cell: JsonObj = getObj(this.ntPeriod, code);
    if (field === 'weekday') {
      return String(getNum(cell, 'weekday', 1));
    }
    if (field === 'day') {
      return String(getNum(cell, 'day', 1));
    }
    return getStr(cell, field, field === 'time' ? '09:00' : 'weekly');
  }

  private periodSet(code: string, field: string, v: string): void {
    const per: JsonObj = cloneObj(this.ntPeriod);
    const cell: JsonObj = cloneObj(getObj(per, code));
    if (field === 'weekday' || field === 'day') {
      cell[field] = parseInt(v, 10) || 1;
    } else {
      cell[field] = v;
    }
    per[code] = cell;
    this.ntPeriod = per;
  }

  private async saveNotifyCfg(): Promise<void> {
    const sub: JsonObj = {} as JsonObj;
    for (let i = 0; i < NT_EVENTS.length; i++) {
      for (let j = 0; j < NT_EVENTS[i].items.length; j++) {
        const code: string = NT_EVENTS[i].items[j].code;
        sub[code] = this.ntSubscribe[code] === true;
      }
    }
    const per: JsonObj = {} as JsonObj;
    const active: Array<string> = this.activePeriodicCodes();
    for (let i = 0; i < active.length; i++) {
      const code: string = active[i];
      const cell: JsonObj = cloneObj(getObj(this.ntPeriod, code));
      const fixed: string = NT_FIXED_FREQ[code] !== undefined ? NT_FIXED_FREQ[code] : '';
      if (fixed.length > 0) {
        cell['freq'] = fixed;
      }
      cell['weekday'] = getNum(cell, 'weekday', 1);
      cell['day'] = getNum(cell, 'day', 1);
      cell['time'] = getStr(cell, 'time', '09:00');
      per[code] = cell;
    }
    const days: Array<number> = [];
    if (this.ntRemind7) {
      days.push(7);
    }
    if (this.ntRemind3) {
      days.push(3);
    }
    if (this.ntRemind1) {
      days.push(1);
    }
    const body: JsonObj = {} as JsonObj;
    body['notify_enabled'] = this.ntEnabled;
    body['notify_subscribe'] = sub;
    body['notify_period'] = per;
    body['notify_remind_days'] = numArr(days);
    body['notify_remind_time'] = this.ntRemindTime;
    body['notify_workout_first_day'] = parseInt(this.ntWorkoutFirstDay, 10) || 0;
    body['notify_workout_morning'] = this.ntWorkoutMorning;
    body['notify_workout_before_h'] = parseInt(this.ntWorkoutBefore, 10) || 0;
    body['notify_ai_auto_generate'] = this.ntAiAuto;
    body['notify_ai_threshold'] = Math.max(1, Math.min(100, parseInt(this.ntAiThreshold, 10) || 80));
    try {
      await ApiClient.getInstance().post('/api/notify/config', body);
      this.tip('通知设置已保存');
      await this.loadNotifyConfig();
    } catch (e) {
      this.tip('保存失败：' + this.errText(e));
    }
  }

  private async notifySelfTest(): Promise<void> {
    try {
      const j: JsonObj = await ApiClient.getInstance().post('/api/notify/selftest', {} as JsonObj);
      const results: Array<JsonObj> = getArr(j, 'results');
      let okN: number = 0;
      for (let i = 0; i < results.length; i++) {
        if (getBool(results[i], 'ok')) {
          okN++;
        }
      }
      this.tip(okN > 0 ? ('测试消息已发送到 ' + String(okN) + ' 个渠道') : '测试失败：请先添加并测试渠道');
    } catch (e) {
      this.tip('测试失败：' + this.errText(e));
    }
  }

  private async loadNotifyChannels(): Promise<void> {
    try {
      const j: JsonObj = await ApiClient.getInstance().get('/api/notify/channels');
      this.channels = getArr(j, 'channels');
      this.chTypes = getObj(j, 'types');
    } catch (e) {
    }
  }

  private channelTypeLabel(t: string): string {
    const l: string = getStr(this.chTypes, t);
    return l.length > 0 ? l : t;
  }

  private resetChannelForm(): void {
    this.chEditId = '';
    this.chType = 'dingtalk';
    this.chName = '';
    this.chUrl = '';
    this.chSecret = '';
    this.chEnabled = true;
  }

  private editChannel(ch: JsonObj): void {
    this.chEditId = getStr(ch, 'id');
    this.chType = getStr(ch, 'type', 'dingtalk');
    this.chName = getStr(ch, 'name');
    this.chUrl = getBool(ch, 'secret_set') ? getStr(ch, 'webhook_masked') : getStr(ch, 'webhook_url');
    this.chSecret = '';
    this.chEnabled = ch['enabled'] !== false;
    this.showChForm = true;
  }

  private async saveNotifyChannel(): Promise<void> {
    const url: string = this.chUrl.trim();
    if (url.length === 0) {
      this.tip('请填写 Webhook 地址/令牌');
      return;
    }
    try {
      const body: JsonObj = {} as JsonObj;
      body['type'] = this.chType;
      body['name'] = this.chName.trim();
      body['webhook_url'] = url;
      body['secret'] = this.chSecret.trim();
      body['enabled'] = this.chEnabled;
      const path: string = this.chEditId.length > 0 ? ('/api/notify/channels/' + this.chEditId + '/update') : '/api/notify/channels';
      await ApiClient.getInstance().post(path, body);
      this.tip('渠道已保存，请点「测试」验证');
      this.showChForm = false;
      this.resetChannelForm();
      await this.loadNotifyChannels();
    } catch (e) {
      this.tip('保存失败：' + this.errText(e));
    }
  }

  private async channelAction(id: string, action: string): Promise<void> {
    try {
      const j: JsonObj = await ApiClient.getInstance().post('/api/notify/channels/' + id + '/' + action, {} as JsonObj);
      if (action === 'test') {
        this.tip(getBool(j, 'ok', true) ? '测试消息已发送，请到对应渠道查看' : '发送失败');
      } else {
        this.tip(action === 'delete' ? '渠道已删除' : '操作完成');
      }
      await this.loadNotifyChannels();
    } catch (e) {
      this.tip('操作失败：' + this.errText(e));
    }
  }

  private async loadTemplate(): Promise<void> {
    try {
      const j: JsonObj = await ApiClient.getInstance().get('/api/notify/templates/' + this.tplEvent);
      this.tplText = getStr(j, 'effective');
      this.tplBaseline = this.tplText;
      await this.previewTemplate();
    } catch (e) {
    }
  }

  private async previewTemplate(): Promise<void> {
    try {
      const j: JsonObj = await ApiClient.getInstance().post('/api/notify/preview/' + this.tplEvent,
        { 'template_text': this.tplText });
      this.tplPreview = getStr(j, 'markdown');
      this.tplPreviewSource = getStr(j, 'source', 'demo');
      this.tplPreviewShown = true;
      this.tplSendResult = '';
    } catch (e) {
      this.tip('预览失败：' + this.errText(e));
    }
  }

  private async saveTemplate(): Promise<void> {
    try {
      await ApiClient.getInstance().post('/api/notify/templates/' + this.tplEvent,
        { 'template_text': this.tplText });
      this.tplBaseline = this.tplText;
      this.tip('模板已保存');
    } catch (e) {
      this.tip('保存失败：' + this.errText(e));
    }
  }

  private async resetTemplate(): Promise<void> {
    try {
      await ApiClient.getInstance().post('/api/notify/templates/' + this.tplEvent,
        { 'reset': true });
      await this.loadTemplate();
      this.tip('已恢复默认模板');
    } catch (e) {
      this.tip('复原因失败：' + this.errText(e));
    }
  }

  private async sendTemplateTest(): Promise<void> {
    try {
      const j: JsonObj = await ApiClient.getInstance().post('/api/notify/template-test/' + this.tplEvent,
        { 'template_text': this.tplText });
      const results: Array<JsonObj> = getArr(j, 'results');
      let okN: number = 0;
      let failed: string = '';
      for (let i = 0; i < results.length; i++) {
        if (getBool(results[i], 'ok')) {
          okN++;
        } else {
          failed += getStr(results[i], 'channel', '渠道') + ':' + getStr(results[i], 'error', '失败') + ' ';
        }
      }
      this.tplSendResult = '发送成功 ' + String(okN) + ' 个渠道' + (failed.length > 0 ? ('；失败 ' + failed) : '');
      this.tip('测试发送完成');
      await this.loadNotifyLog();
    } catch (e) {
      this.tplSendResult = '发送失败：' + this.errText(e);
    }
  }

  private tplParams(): Array<string> {
    const arr: Array<string> = NT_PARAM_HINT[this.tplEvent];
    return arr !== undefined ? arr : ['activity_name', 'date'];
  }

  private async loadNotifyLog(): Promise<void> {
    try {
      const j: JsonObj = await ApiClient.getInstance().get('/api/notify/log?limit=80');
      this.logs = getArr(j, 'logs');
      this.logTotal = getNum(j, 'total', this.logs.length);
    } catch (e) {
    }
  }

  private logEventName(code: string): string {
    if (code === '__tpltest__') {
      return '模板测试';
    }
    if (code === '__test__') {
      return '开通测试';
    }
    for (let i = 0; i < NT_EVENTS.length; i++) {
      for (let j = 0; j < NT_EVENTS[i].items.length; j++) {
        if (NT_EVENTS[i].items[j].code === code) {
          return NT_EVENTS[i].items[j].label;
        }
      }
    }
    return code;
  }

  private logFiltered(): Array<JsonObj> {
    if (this.logFilter === 'all') {
      return this.logs;
    }
    const out: Array<JsonObj> = [];
    for (let i = 0; i < this.logs.length; i++) {
      const code: string = getStr(this.logs[i], 'event_code');
      const isTest: boolean = code.indexOf('__') === 0;
      if ((this.logFilter === 'test') === isTest) {
        out.push(this.logs[i]);
      }
    }
    return out;
  }

  private async clearNotifyLog(): Promise<void> {
    try {
      await ApiClient.getInstance().del('/api/notify/log');
      this.logs = [];
      this.logTotal = 0;
      this.tip('推送历史已清空');
    } catch (e) {
      this.tip('清空失败：' + this.errText(e));
    }
  }

  // ================= 全局规则 =================
  private async loadSysRules(): Promise<void> {
    try {
      const j: JsonObj = await ApiClient.getInstance().get('/api/system/rules');
      this.isAdmin = getBool(j, 'is_admin');
      const r: JsonObj = getObj(j, 'rules');
      this.rules = r;
      this.fillRules(r);
    } catch (e) {
    }
  }

  private fillRules(r: JsonObj): void {
    this.srSiteName = getStr(r, 'site_name', '');
    this.srSiteTagline = getStr(r, 'site_tagline', '');
    const lp: string = getStr(r, 'login_palette', 'indigo');
    this.srLoginPalette = PALETTES[lp] !== undefined ? lp : 'indigo';
    const am: string = getStr(r, 'adopt_mode', 'auto');
    this.srAdoptMode = (am === 'auto' || am === 'pending' || am === 'off') ? am : 'auto';
    const un: JsonObj = getObj(r, 'unknown');
    this.srUnknownCat = getStr(un, 'category');
    this.srUnknownIcon = getStr(un, 'icon');
    this.srUnknownLabel = getStr(un, 'label');
    this.srUnknownPb = getStr(un, 'pb');
    this.srPending = getStrArr(r, 'pending_types');
    const pm: JsonObj = {} as JsonObj;
    for (let i = 0; i < this.srPending.length; i++) {
      const cell: JsonObj = {} as JsonObj;
      cell['label'] = '';
      cell['category'] = '';
      cell['pb'] = '';
      pm[this.srPending[i]] = cell;
    }
    this.srPendMap = pm;
    this.srLabelOv = cloneObj(getObj(r, 'label_overrides'));
    this.srIconOv = cloneObj(getObj(r, 'icon_overrides'));
    this.srRuleOv = cloneObj(getObj(r, 'rule_overrides'));
    this.srCatOv = cloneObj(getObj(r, 'category_overrides'));
    const cats: Array<string> = this.categoryKeys();
    this.srCatSel = cats.length > 0 ? cats[0] : '';
    this.fillCatFields();
    const keys: Array<string> = this.sportKeys();
    if (!hasStr(keys, this.srOvType)) {
      this.srOvType = keys[0];
    }
    const ge: Object | undefined = r['global_enabled'];
    const geNext: JsonObj = {} as JsonObj;
    if (ge !== undefined && ge !== null && Array.isArray(ge)) {
      const arr: Array<Object> = ge as Array<Object>;
      for (let i = 0; i < keys.length; i++) {
        geNext[keys[i]] = arr.indexOf(keys[i]) >= 0;
      }
    } else {
      for (let i = 0; i < keys.length; i++) {
        geNext[keys[i]] = true;
      }
    }
    this.srGlobalSports = geNext;
    const sd: JsonObj = getObj(r, 'stats_defaults');
    this.srLockUser = getBool(sd, 'lock_user');
    this.srGearRank = getStr(sd, 'gear_rank');
    this.srGearScope = getStr(sd, 'gear_all_scope');
    this.srGearOrder = getStr(sd, 'gear_all_order');
    const pb: JsonObj = getObj(sd, 'pb_rules');
    this.lockPersonal = this.srLockUser;
    this.lockGearRank = this.srLockUser && hasKey(sd, 'gear_rank') && sd['gear_rank'] !== null;
    this.lockGearScope = this.srLockUser && hasKey(sd, 'gear_all_scope') && sd['gear_all_scope'] !== null;
    this.lockGearOrder = this.srLockUser && hasKey(sd, 'gear_all_order') && sd['gear_all_order'] !== null;
    this.lockPb = this.srLockUser && Object.keys(pb).length > 0;
    const pbMap: JsonObj = {} as JsonObj;
    for (let i = 0; i < PB_KINDS.length; i++) {
      const k: string = PB_KINDS[i].k;
      const cur: JsonObj = getObj(pb, k);
      const cell: JsonObj = {} as JsonObj;
      const hasCur: boolean = Object.keys(cur).length > 0 && getStr(cur, 'primary').length > 0;
      cell['on'] = hasCur;
      cell['primary'] = hasCur ? getStr(cur, 'primary') : PB_DEFAULT[k].primary;
      cell['secondary'] = hasCur ? getStr(cur, 'secondary') : PB_DEFAULT[k].secondary;
      pbMap[k] = cell;
    }
    this.srPbMap = pbMap;
    this.srAiOn = getBool(r, 'ai_enabled');
    this.srVisionOn = getBool(r, 'vision_enabled');
    this.srNotifyOn = getBool(r, 'notify_enabled');
    this.srNotifyAllowTpl = r['notify_allow_custom_template'] !== false;
    this.srNotifyCap = String(getNum(r, 'notify_rate_cap', 30));
    this.srNotifyQuiet = getBool(r, 'notify_quiet_enabled');
    this.srNotifyQuietFrom = getStr(r, 'notify_quiet_from', '22:00');
    this.srNotifyQuietTo = getStr(r, 'notify_quiet_to', '08:00');
  }

  private fillCatFields(): void {
    const ov: JsonObj = getObj(this.srCatOv, this.srCatSel);
    this.srCatLabel = getStr(ov, 'label');
    this.srCatIcon = getStr(ov, 'icon');
    this.srCatPhrase = getStr(ov, 'phrase');
  }

  private selectCat(cat: string): void {
    this.srCatSel = cat;
    this.fillCatFields();
  }

  private fillCatFieldsFrom(cat: string): void {
    const ov: JsonObj = getObj(this.srCatOv, cat);
    this.srCatLabel = getStr(ov, 'label');
    this.srCatIcon = getStr(ov, 'icon');
    this.srCatPhrase = getStr(ov, 'phrase');
  }

  private pendVal(t: string, field: string): string {
    const cell: JsonObj = getObj(this.srPendMap, t);
    return getStr(cell, field);
  }

  private setPendVal(t: string, field: string, v: string): void {
    const map: JsonObj = cloneObj(this.srPendMap);
    const cell: JsonObj = cloneObj(getObj(map, t));
    cell[field] = v;
    map[t] = cell;
    this.srPendMap = map;
  }

  private async confirmPending(t: string): Promise<void> {
    try {
      const body: JsonObj = {} as JsonObj;
      body['type'] = t;
      body['label'] = this.pendVal(t, 'label');
      body['category'] = this.pendVal(t, 'category');
      body['pb'] = this.pendVal(t, 'pb');
      const j: JsonObj = await ApiClient.getInstance().post('/api/system/rules/confirm', body);
      const r: JsonObj = getObj(j, 'rules');
      if (Object.keys(r).length > 0) {
        this.rules = r;
        this.fillRules(r);
      }
      this.tip('已确认纳入：' + t);
      this.onReload();
    } catch (e) {
      this.tip('确认失败：' + this.errText(e));
    }
  }

  private async dismissPending(t: string): Promise<void> {
    try {
      const j: JsonObj = await ApiClient.getInstance().post('/api/system/rules/dismiss', { 'type': t } as JsonObj);
      const r: JsonObj = getObj(j, 'rules');
      if (Object.keys(r).length > 0) {
        this.rules = r;
        this.fillRules(r);
      }
      this.tip('已忽略：' + t);
    } catch (e) {
      this.tip('操作失败：' + this.errText(e));
    }
  }

  private overrideRows(): Array<OverrideRow> {
    const out: Array<OverrideRow> = [];
    const keys: Array<string> = this.sportKeys();
    const extra: Array<string> = [];
    const addKey = (k: string): void => {
      if (!hasStr(keys, k) && !hasStr(extra, k)) {
        extra.push(k);
      }
    };
    const lk: Array<string> = Object.keys(this.srLabelOv);
    for (let i = 0; i < lk.length; i++) {
      addKey(lk[i]);
    }
    const ik: Array<string> = Object.keys(this.srIconOv);
    for (let i = 0; i < ik.length; i++) {
      addKey(ik[i]);
    }
    const rk: Array<string> = Object.keys(this.srRuleOv);
    for (let i = 0; i < rk.length; i++) {
      addKey(rk[i]);
    }
    const allKeys: Array<string> = keys.concat(extra);
    for (let i = 0; i < allKeys.length; i++) {
      const t: string = allKeys[i];
      const lab: string = getStr(this.srLabelOv, t);
      const ico: string = getStr(this.srIconOv, t);
      const ro: JsonObj = getObj(this.srRuleOv, t);
      const bits: Array<string> = [];
      if (lab.length > 0) {
        bits.push('名：' + lab);
      }
      if (ico.length > 0) {
        bits.push('图：' + ico);
      }
      if (getStr(ro, 'category').length > 0) {
        bits.push('归：' + this.categoryName(getStr(ro, 'category')));
      }
      if (getStr(ro, 'pb').length > 0) {
        bits.push('PB：' + getStr(ro, 'pb'));
      }
      if (bits.length > 0) {
        let joined: string = '';
        for (let j = 0; j < bits.length; j++) {
          joined += (j > 0 ? ' · ' : '') + bits[j];
        }
        out.push({ type: t, name: this.sportName(t), primary: joined, secondary: '' });
      }
    }
    return out;
  }

  private catOverrideRows(): Array<CatRow> {
    const out: Array<CatRow> = [];
    const keys: Array<string> = Object.keys(this.srCatOv);
    for (let i = 0; i < keys.length; i++) {
      const c: string = keys[i];
      const v: JsonObj = getObj(this.srCatOv, c);
      const bits: Array<string> = [];
      if (getStr(v, 'label').length > 0) {
        bits.push('名：' + getStr(v, 'label'));
      }
      if (getStr(v, 'icon').length > 0) {
        bits.push('图：' + getStr(v, 'icon'));
      }
      if (getStr(v, 'phrase').length > 0) {
        bits.push('文案：' + getStr(v, 'phrase'));
      }
      if (getStr(v, 'pb').length > 0) {
        bits.push('PB：' + getStr(v, 'pb'));
      }
      let joined: string = '';
      for (let j = 0; j < bits.length; j++) {
        joined += (j > 0 ? ' · ' : '') + bits[j];
      }
      out.push({ key: c, name: this.categoryName(c), bits: joined });
    }
    return out;
  }

  private async addOverride(): Promise<void> {
    let lab: JsonObj = cloneObj(this.srLabelOv);
    let ico: JsonObj = cloneObj(this.srIconOv);
    let ro: JsonObj = cloneObj(this.srRuleOv);
    if (this.srOvLabel.trim().length > 0) {
      lab[this.srOvType] = this.srOvLabel.trim();
    } else {
      lab = withoutKey(lab, this.srOvType);
    }
    if (this.srOvIcon.trim().length > 0) {
      ico[this.srOvType] = this.srOvIcon.trim();
    } else {
      ico = withoutKey(ico, this.srOvType);
    }
    const oldRo: JsonObj = getObj(ro, this.srOvType);
    let newRo: JsonObj = cloneObj(oldRo);
    if (this.srOvCat.length > 0) {
      newRo['category'] = this.srOvCat;
    } else {
      newRo = withoutKey(newRo, 'category');
    }
    if (this.srOvPb.length > 0) {
      newRo['pb'] = this.srOvPb;
    } else {
      newRo = withoutKey(newRo, 'pb');
    }
    if (Object.keys(newRo).length > 0) {
      ro[this.srOvType] = newRo;
    } else {
      ro = withoutKey(ro, this.srOvType);
    }
    this.srLabelOv = lab;
    this.srIconOv = ico;
    this.srRuleOv = ro;
    await this.saveSysRules(true);
  }

  private async removeOverride(t: string): Promise<void> {
    this.srLabelOv = withoutKey(this.srLabelOv, t);
    this.srIconOv = withoutKey(this.srIconOv, t);
    this.srRuleOv = withoutKey(this.srRuleOv, t);
    await this.saveSysRules(true);
  }

  private async saveCatOverride(): Promise<void> {
    let oldOv: JsonObj = cloneObj(getObj(this.srCatOv, this.srCatSel));
    if (this.srCatLabel.trim().length > 0) {
      oldOv['label'] = this.srCatLabel.trim();
    } else {
      oldOv = withoutKey(oldOv, 'label');
    }
    if (this.srCatIcon.trim().length > 0) {
      oldOv['icon'] = this.srCatIcon.trim();
    } else {
      oldOv = withoutKey(oldOv, 'icon');
    }
    if (this.srCatPhrase.trim().length > 0) {
      oldOv['phrase'] = this.srCatPhrase.trim();
    } else {
      oldOv = withoutKey(oldOv, 'phrase');
    }
    let next: JsonObj = cloneObj(this.srCatOv);
    if (Object.keys(oldOv).length > 0) {
      next[this.srCatSel] = oldOv;
    } else {
      next = withoutKey(next, this.srCatSel);
    }
    this.srCatOv = next;
    await this.saveSysRules(true);
  }

  private async removeCatOverride(c: string): Promise<void> {
    this.srCatOv = withoutKey(this.srCatOv, c);
    await this.saveSysRules(true);
  }

  private toggleGlobalSport(k: string): void {
    const next: JsonObj = cloneObj(this.srGlobalSports);
    next[k] = next[k] !== true;
    this.srGlobalSports = next;
  }

  private pbCell(k: string, field: string): string {
    const cell: JsonObj = getObj(this.srPbMap, k);
    return getStr(cell, field);
  }

  private pbOn(k: string): boolean {
    const cell: JsonObj = getObj(this.srPbMap, k);
    return cell['on'] === true;
  }

  private togglePbOn(k: string): void {
    const next: JsonObj = cloneObj(this.srPbMap);
    const cell: JsonObj = cloneObj(getObj(next, k));
    cell['on'] = cell['on'] !== true;
    next[k] = cell;
    this.srPbMap = next;
  }

  private setPbField(k: string, field: string, v: string): void {
    const next: JsonObj = cloneObj(this.srPbMap);
    const cell: JsonObj = cloneObj(getObj(next, k));
    const other: string = field === 'primary' ? 'secondary' : 'primary';
    cell[field] = v;
    if (cell[other] === v) {
      const keys: Array<string> = PB_METRIC_KEYS[k];
      for (let i = 0; i < keys.length; i++) {
        if (keys[i] !== v) {
          cell[other] = keys[i];
          break;
        }
      }
    }
    next[k] = cell;
    this.srPbMap = next;
  }

  private async saveSysRules(silent: boolean): Promise<void> {
    const r: JsonObj = cloneObj(this.rules);
    r['site_name'] = this.srSiteName.trim();
    r['site_tagline'] = this.srSiteTagline.trim();
    r['login_palette'] = this.srLoginPalette;
    r['adopt_mode'] = this.srAdoptMode;
    const oldUn: JsonObj = cloneObj(getObj(r, 'unknown'));
    oldUn['category'] = this.srUnknownCat;
    oldUn['icon'] = this.srUnknownIcon.trim();
    oldUn['label'] = this.srUnknownLabel.trim();
    oldUn['pb'] = this.srUnknownPb;
    if (!hasKey(oldUn, 'distance')) {
      oldUn['distance'] = '';
    }
    if (!hasKey(oldUn, 'pace_unit')) {
      oldUn['pace_unit'] = '';
    }
    r['unknown'] = oldUn;
    r['label_overrides'] = this.srLabelOv;
    r['icon_overrides'] = this.srIconOv;
    r['rule_overrides'] = this.srRuleOv;
    r['category_overrides'] = this.srCatOv;
    const keys: Array<string> = this.sportKeys();
    const checked: Array<string> = [];
    for (let i = 0; i < keys.length; i++) {
      if (this.srGlobalSports[keys[i]] === true) {
        checked.push(keys[i]);
      }
    }
    if (checked.length === keys.length && keys.length > 0) {
      r['global_enabled'] = '';
      // null 语义：全选=不限制；后端清洗空值→null
    } else {
      r['global_enabled'] = toObjArr(checked);
    }
    const sd: JsonObj = cloneObj(getObj(r, 'stats_defaults'));
    sd['lock_user'] = this.srLockUser;
    sd['gear_rank'] = this.srGearRank.length > 0 ? this.srGearRank : '';
    sd['gear_all_scope'] = this.srGearScope.length > 0 ? this.srGearScope : '';
    sd['gear_all_order'] = this.srGearOrder.length > 0 ? this.srGearOrder : '';
    const pb: JsonObj = {} as JsonObj;
    for (let i = 0; i < PB_KINDS.length; i++) {
      const k: string = PB_KINDS[i].k;
      if (this.pbOn(k)) {
        let p: string = this.pbCell(k, 'primary');
        let s: string = this.pbCell(k, 'secondary');
        if (s === p) {
          s = PB_DEFAULT[k].secondary;
        }
        const cell: JsonObj = {} as JsonObj;
        cell['primary'] = p;
        cell['secondary'] = s;
        pb[k] = cell;
      }
    }
    sd['pb_rules'] = pb;
    r['stats_defaults'] = sd;
    r['ai_enabled'] = this.srAiOn;
    r['vision_enabled'] = this.srVisionOn;
    r['notify_enabled'] = this.srNotifyOn;
    r['notify_allow_custom_template'] = this.srNotifyAllowTpl;
    r['notify_rate_cap'] = Math.max(1, Math.min(500, parseInt(this.srNotifyCap, 10) || 30));
    r['notify_quiet_enabled'] = this.srNotifyQuiet;
    r['notify_quiet_from'] = this.srNotifyQuietFrom;
    r['notify_quiet_to'] = this.srNotifyQuietTo;
    try {
      const j: JsonObj = await ApiClient.getInstance().post('/api/system/rules', { 'rules': r });
      const saved: JsonObj = getObj(j, 'rules');
      if (Object.keys(saved).length > 0) {
        this.rules = saved;
        this.fillRules(saved);
      }
      if (!silent) {
        this.tip('全局规则已保存，全站即时生效');
        this.onReload();
      } else {
        this.tip('已自动保存');
      }
    } catch (e) {
      this.tip('保存失败：' + this.errText(e));
    }
  }

  private async resetSysRules(): Promise<void> {
    try {
      const j: JsonObj = await ApiClient.getInstance().get('/api/system/rules?defaults=1');
      const r: JsonObj = getObj(j, 'rules');
      if (Object.keys(r).length > 0) {
        this.fillRules(r);
        this.tip('已填入默认值，点「保存全局规则」生效');
      }
    } catch (e) {
      this.tip('获取默认规则失败：' + this.errText(e));
    }
  }

  private async openHandoff(): Promise<void> {
    try {
      const j: JsonObj = await ApiClient.getInstance().get('/api/system/rules-doc');
      this.handoffText = getStr(j, 'text');
      this.modalKind = 'handoff';
      this.modalTitle = '会话续接提示词';
      this.modalMsg = '粘贴到新会话第一条发送即可';
    } catch (e) {
      this.tip('加载提示词失败：' + this.errText(e));
    }
  }

  private async copyHandoff(): Promise<void> {
    try {
      const data: pasteboard.PasteData = pasteboard.createData(pasteboard.MIMETYPE_TEXT_PLAIN, this.handoffText);
      await pasteboard.getSystemPasteboard().setData(data);
      this.tip('已复制到剪贴板');
    } catch (e) {
      this.tip('复制失败，请长按文本手动复制');
    }
  }

  // ================= 用户管理 =================
  private async loadUsers(): Promise<void> {
    try {
      const j: JsonObj = await ApiClient.getInstance().get('/api/admin/users');
      this.users = getArr(j, 'users');
    } catch (e) {
    }
  }

  private async createUser(): Promise<void> {
    if (this.newUsername.trim().length < 2) {
      this.tip('用户名至少 2 字符');
      return;
    }
    if (this.newPassword.length < 4) {
      this.tip('初始密码至少 4 位');
      return;
    }
    try {
      await ApiClient.getInstance().post('/api/admin/users', {
        'username': this.newUsername.trim(), 'password': this.newPassword
      });
      this.tip('用户已创建');
      this.newUsername = '';
      this.newPassword = '';
      await this.loadUsers();
    } catch (e) {
      this.tip('创建失败：' + this.errText(e));
    }
  }

  private openResetPw(u: JsonObj): void {
    this.modalKind = 'userPw';
    this.modalTitle = '重置密码';
    this.modalTarget = getStr(u, 'uid');
    this.modalMsg = '为「' + getStr(u, 'username') + '」设置新密码（至少 4 位），重置后需重新登录';
    this.modalInput = '';
  }

  private async applyResetPw(): Promise<void> {
    if (this.modalInput.length < 4) {
      this.tip('密码至少 4 位');
      return;
    }
    try {
      await ApiClient.getInstance().post('/api/admin/users/' + encodeURIComponent(this.modalTarget) + '/password',
        { 'password': this.modalInput });
      this.tip('密码已重置');
      this.modalKind = '';
    } catch (e) {
      this.tip('重置失败：' + this.errText(e));
    }
  }

  private async deleteUser(uid: string): Promise<void> {
    try {
      await ApiClient.getInstance().del('/api/admin/users/' + encodeURIComponent(uid));
      this.tip('用户已删除');
      this.modalKind = '';
      await this.loadUsers();
    } catch (e) {
      this.tip('删除失败：' + this.errText(e));
    }
  }

  private confirmDeleteUser(uid: string, name: string): void {
    this.modalKind = 'confirm';
    this.modalCode = 'delUser';
    this.modalTarget = uid;
    this.modalTitle = '删除用户';
    this.modalMsg = '确定删除「' + name + '」吗？该账号全部数据将被永久删除且无法恢复。';
  }

  private confirmDeleteProvider(id: number, name: string): void {
    this.modalKind = 'confirm';
    this.modalCode = 'delProvider';
    this.modalTarget = String(id);
    this.modalTitle = '删除模型';
    this.modalMsg = '确定删除 AI 模型「' + name + '」吗？';
  }

  private confirmDeleteVision(): void {
    this.modalKind = 'confirm';
    this.modalCode = 'delVision';
    this.modalTitle = '清除图片模型';
    this.modalMsg = '确定清除图片识别模型配置吗？清除后证书识别将不再调用。';
  }

  private confirmDeleteChannel(id: string): void {
    this.modalKind = 'confirm';
    this.modalCode = 'delChannel';
    this.modalTarget = id;
    this.modalTitle = '删除渠道';
    this.modalMsg = '确定删除这个推送渠道？';
  }

  private confirmClearLog(): void {
    this.modalKind = 'confirm';
    this.modalCode = 'clearLog';
    this.modalTitle = '清空推送历史';
    this.modalMsg = '确定清空当前账号的全部推送记录吗？此操作不可恢复。';
  }

  private openIconPicker(target: string): void {
    this.modalKind = 'icon';
    this.iconTarget = target;
    this.modalTitle = '选择图标';
  }

  private pickIcon(ico: string): void {
    if (this.iconTarget === 'unknown') {
      this.srUnknownIcon = ico;
    } else if (this.iconTarget === 'ov') {
      this.srOvIcon = ico;
    } else if (this.iconTarget === 'cat') {
      this.srCatIcon = ico;
    }
    this.modalKind = '';
  }

  private async runConfirm(): Promise<void> {
    const code: string = this.modalCode;
    if (code === 'delUser') {
      await this.deleteUser(this.modalTarget);
    } else if (code === 'delProvider') {
      this.modalKind = '';
      await this.providerAction('/api/ai/providers/delete', { 'id': parseInt(this.modalTarget, 10) } as JsonObj, '模型已删除', true);
    } else if (code === 'delVision') {
      this.modalKind = '';
      await this.deleteVision();
    } else if (code === 'delChannel') {
      this.modalKind = '';
      await this.channelAction(this.modalTarget, 'delete');
    } else if (code === 'clearLog') {
      this.modalKind = '';
      await this.clearNotifyLog();
    }
  }

  // ================= 渲染用计算 =================
  private navRows(): Array<NavItem> {
    const out: Array<NavItem> = [];
    for (let i = 0; i < this.navOrder.length; i++) {
      const k: string = this.navOrder[i];
      out.push({ key: k, label: this.navLabelOf(k), icon: NAV_ICON[k] !== undefined ? NAV_ICON[k] : '' });
    }
    return out;
  }

  private ovRows(): Array<OvModuleDef> {
    const out: Array<OvModuleDef> = [];
    for (let i = 0; i < this.ovOrder.length; i++) {
      const k: string = this.ovOrder[i];
      let label: string = k;
      for (let j = 0; j < OV_MODULES.length; j++) {
        if (OV_MODULES[j].key === k) {
          label = OV_MODULES[j].label;
        }
      }
      out.push({ key: k, label: label });
    }
    return out;
  }

  private defaultSportOptions(): Array<string> {
    const out: Array<string> = ['ALL'];
    const keys: Array<string> = this.sportKeys();
    for (let i = 0; i < keys.length; i++) {
      if (this.enabledSports[keys[i]] !== false) {
        out.push(keys[i]);
      }
    }
    return out;
  }

  private enabledSportKeys(): Array<string> {
    const out: Array<string> = [];
    const keys: Array<string> = this.sportKeys();
    for (let i = 0; i < keys.length; i++) {
      if (this.enabledSports[keys[i]] !== false) {
        out.push(keys[i]);
      }
    }
    return out;
  }

  private channelLabel(ch: JsonObj): string {
    const t: string = getStr(ch, 'type');
    return this.channelTypeLabel(t) + (getStr(ch, 'name').length > 0 ? (' · ' + getStr(ch, 'name')) : '');
  }

  private wdLabel(v: number): string {
    const i: number = Math.max(0, Math.min(6, v - 1));
    return '周' + NT_WEEK_CN[i];
  }

  // ================= 通用 Builder =================
  @Builder
  FormField(p: FieldP) {
    Column({ space: 3 }) {
      if (p.label.length > 0) {
        Text(p.label).fontSize(11).fontColor(this.c.ink2).fontWeight(FontWeight.Medium)
      }
      TextInput({ text: p.value, placeholder: p.placeholder })
        .height(38)
        .fontSize(13)
        .backgroundColor(this.c.bg)
        .borderRadius(9)
        .type(p.password ? InputType.Password : (p.numeric ? InputType.Number : InputType.Normal))
        .onChange((v: string) => { p.onChange(v); })
      if (p.hint.length > 0) {
        Text(p.hint).fontSize(10).fontColor(this.c.ink3).lineHeight(15)
      }
    }
    .width('100%')
    .alignItems(HorizontalAlign.Start)
    .margin({ bottom: 8 })
  }

  @Builder
  ToggleRow(p: ToggleP) {
    Row({ space: 9 }) {
      Text(p.on ? '✓' : '').fontSize(12).fontColor('#FFFFFF')
        .textAlign(TextAlign.Center)
        .width(18).height(18).borderRadius(5)
        .backgroundColor(p.on ? this.c.indigo : this.c.bg)
        .border({ width: 1, color: p.on ? this.c.indigo : this.c.line })
      Column({ space: 2 }) {
        Text(p.label).fontSize(13).fontWeight(FontWeight.Bold).fontColor(this.c.ink)
        if (p.desc.length > 0) {
          Text(p.desc).fontSize(10).fontColor(this.c.ink3).lineHeight(15)
        }
      }
      .layoutWeight(1)
      .alignItems(HorizontalAlign.Start)
    }
    .width('100%')
    .padding(10)
    .backgroundColor(this.c.card2)
    .borderRadius(10)
    .margin({ bottom: 7 })
    .onClick(() => { p.onChange(!p.on); })
  }

  @Builder
  Chip(p: ChipP) {
    Text(p.text)
      .fontSize(11)
      .fontWeight(p.on ? FontWeight.Bold : FontWeight.Normal)
      .fontColor(p.on ? this.c.indigo : this.c.ink2)
      .padding({ left: 10, right: 10, top: 6, bottom: 6 })
      .backgroundColor(p.on ? this.c.indigoSoft : this.c.card2)
      .borderRadius(99)
      .border({ width: 1, color: p.on ? this.c.indigo : this.c.line })
      .margin({ right: 6, bottom: 6 })
      .onClick(() => { p.onTap(); })
  }

  @Builder
  Btn(p: BtnP) {
    Button(p.text)
      .height(38)
      .fontSize(12.5)
      .fontWeight(FontWeight.Medium)
      .backgroundColor(p.danger ? this.c.red : (p.primary ? this.c.indigo : this.c.card2))
      .fontColor(p.danger || p.primary ? '#FFFFFF' : this.c.ink)
      .borderRadius(10)
      .onClick(() => { p.onTap(); })
  }

  @Builder
  CardTitle(t: string) {
    Row({ space: 7 }) {
      Row().width(4).height(16).borderRadius(2).backgroundColor(this.c.indigo)
      Text(t).fontSize(14).fontWeight(FontWeight.Bold).fontColor(this.c.ink)
    }
    .width('100%')
    .margin({ top: 10, bottom: 8 })
  }

  @Builder
  Hint(t: string) {
    Text(t).fontSize(10.5).fontColor(this.c.ink3).lineHeight(16).width('100%').margin({ bottom: 6 })
  }

  // ================= 各分区 Builder =================
  @Builder
  AccountTab() {
    Column() {
      this.CardTitle('👤 个人头像')
      Row({ space: 12 }) {
        if (this.hasAvatar) {
          AuthImage({
            c: this.c,
            path: '/api/avatar?t=' + String(this.avatarTick),
            imgWidth: 64, imgHeight: 64, radius: 14
          })
        } else {
          Column() {
            Text('🖼️').fontSize(26)
          }
          .width(64).height(64).borderRadius(14).backgroundColor(this.c.card2)
          .justifyContent(FlexAlign.Center)
        }
        Column({ space: 6 }) {
          Text('点击下方按钮上传头像，替换首页默认图标 · JPG/PNG/WebP · ≤8MB')
            .fontSize(10.5).fontColor(this.c.ink3).lineHeight(16)
          Row({ space: 8 }) {
            Button('📷 上传头像').height(34).fontSize(12)
              .backgroundColor(this.c.indigo).fontColor('#FFFFFF')
              .onClick(() => { void this.uploadAvatar(); })
            if (this.hasAvatar) {
              Button('🗑️ 移除头像').height(34).fontSize(12)
                .backgroundColor(this.c.card2).fontColor(this.c.red)
                .onClick(() => { void this.removeAvatar(); })
            }
          }
        }
        .layoutWeight(1).alignItems(HorizontalAlign.Start)
      }
      .width('100%').padding(10).backgroundColor(this.c.card2).borderRadius(12)

      this.CardTitle('🔗 intervals.icu 连接')
      if (this.hasKey) {
        Text('当前 Key：' + this.keyMasked + (this.keyValid ? ' · 有效' : ' · 待验证') +
          (this.athleteId.length > 0 ? (' · 运动员 ' + this.athleteId) : ''))
          .fontSize(11).fontColor(this.keyValid ? this.c.green : this.c.orange).width('100%').margin({ bottom: 8 })
      }
      this.FormField({
        label: 'API Key', value: this.apiKeyInput, hint: '粘贴新的 API Key（留空不改）', placeholder: '新的 API Key',
        numeric: false, password: true, onChange: (v: string) => { this.apiKeyInput = v; }
      })
      this.FormField({
        label: '运动员 ID', value: this.aidInput, hint: '如 i806867', placeholder: '如 i806867',
        numeric: false, password: false, onChange: (v: string) => { this.aidInput = v; }
      })
      Button('💾 验证并保存连接').height(40).width('100%').fontSize(13)
        .backgroundColor(this.c.indigo).fontColor('#FFFFFF')
        .onClick(() => { void this.saveConn(); })

      this.CardTitle('🛡️ 修改登录密码')
      this.FormField({
        label: '原密码', value: this.oldPw, hint: '', placeholder: '当前密码',
        numeric: false, password: true, onChange: (v: string) => { this.oldPw = v; }
      })
      this.FormField({
        label: '新密码（≥4 位）', value: this.newPw, hint: '', placeholder: '新密码',
        numeric: false, password: true, onChange: (v: string) => { this.newPw = v; }
      })
      this.FormField({
        label: '确认新密码', value: this.newPw2, hint: '修改后其它设备登录态失效，本设备保持登录', placeholder: '再次输入',
        numeric: false, password: true, onChange: (v: string) => { this.newPw2 = v; }
      })
      Button('🔐 更新密码').height(40).width('100%').fontSize(13)
        .backgroundColor(this.c.card2).fontColor(this.c.ink)
        .onClick(() => { void this.changePassword(); })
    }
    .width('100%')
  }

  @Builder
  AppearanceTab() {
    Column() {
      this.CardTitle('🏠 顶部卡片显示内容')
      Row() {
        ForEach(['race', 'recent', 'mix'], (m: string) => {
          this.Chip({
            text: m === 'race' ? '🏁 赛事' : (m === 'recent' ? '🏃 运动' : '🔀 混合'),
            on: this.heroShowMode === m,
            onTap: () => { this.heroShowMode = m; }
          })
        }, (m: string) => m)
      }
      .width('100%')
      this.Hint('选择顶部大卡轮动展示赛事倒计时、最近一次运动，或两者交替。')

      this.CardTitle('最近运动类型')
      Flex({ wrap: FlexWrap.Wrap }) {
        this.Chip({
          text: '全部运动', on: this.heroRecentSport === 'ALL',
          onTap: () => { this.heroRecentSport = 'ALL'; }
        })
        ForEach(this.sportKeys(), (k: string) => {
          this.Chip({
            text: this.sportName(k), on: this.heroRecentSport === k,
            onTap: () => { this.heroRecentSport = k; }
          })
        }, (k: string) => k)
      }
      .width('100%')

      this.CardTitle('🎨 浅色配色模板')
      Flex({ wrap: FlexWrap.Wrap }) {
        ForEach(Object.keys(PALETTES), (k: string) => {
          this.Chip({
            text: k + (this.colorPreset === k ? ' ✓' : ''), on: this.colorPreset === k,
            onTap: () => { this.colorPreset = k; }
          })
        }, (k: string) => k)
      }
      .width('100%')

      this.CardTitle('✦ AI 卡片样式')
      Row() {
        this.Chip({ text: '💠 经典卡片', on: this.aiCardStyle === 'classic', onTap: () => { this.aiCardStyle = 'classic'; } })
        this.Chip({ text: '📄 简洁文稿', on: this.aiCardStyle === 'clean', onTap: () => { this.aiCardStyle = 'clean'; } })
        this.Chip({ text: '📰 杂志聚焦', on: this.aiCardStyle === 'magazine', onTap: () => { this.aiCardStyle = 'magazine'; } })
      }
      .width('100%')

      this.CardTitle('🌗 深色切换方式')
      Row() {
        this.Chip({ text: '自动', on: this.themeMode === 'auto', onTap: () => { this.themeMode = 'auto'; } })
        this.Chip({ text: '始终浅色', on: this.themeMode === 'light', onTap: () => { this.themeMode = 'light'; } })
        this.Chip({ text: '始终深色', on: this.themeMode === 'dark', onTap: () => { this.themeMode = 'dark'; } })
      }
      .width('100%')
      Row({ space: 8 }) {
        this.FormField({
          label: '夜间深色开始（时）', value: this.darkStart, hint: '', placeholder: '19',
          numeric: true, password: false, onChange: (v: string) => { this.darkStart = v; }
        })
        this.FormField({
          label: '结束（时，跨午夜）', value: this.darkEnd, hint: '', placeholder: '6',
          numeric: true, password: false, onChange: (v: string) => { this.darkEnd = v; }
        })
      }
      .width('100%')

      this.CardTitle('🏷️ 品牌与文案')
      this.FormField({
        label: '品牌标题', value: this.brandTitle, hint: '首页大标题 + 浏览器标签名', placeholder: '如：小张的运动台',
        numeric: false, password: false, onChange: (v: string) => { this.brandTitle = v; }
      })
      this.FormField({
        label: '随机励志语句（每行一句）', value: this.quotesText, hint: '每行一句，打开页面随机显示一条', placeholder: '每行一句',
        numeric: false, password: false, onChange: (v: string) => { this.quotesText = v; }
      })
      Row({ space: 8 }) {
        this.FormField({
          label: '近期活动条数（1~50）', value: this.recentCount, hint: '', placeholder: '7',
          numeric: true, password: false, onChange: (v: string) => { this.recentCount = v; }
        })
        this.FormField({
          label: '总览装备件数（1~20）', value: this.gearCount, hint: '', placeholder: '3',
          numeric: true, password: false, onChange: (v: string) => { this.gearCount = v; }
        })
      }
      .width('100%')

      this.CardTitle('首页 KPI 卡片显示')
      Flex({ wrap: FlexWrap.Wrap }) {
        ForEach(KPI_DEFS, (k: KpiDef) => {
          this.Chip({
            text: k.label, on: this.kpiCards[k.key] !== false,
            onTap: () => {
              const next: JsonObj = cloneObj(this.kpiCards);
              next[k.key] = next[k.key] === false;
              this.kpiCards = next;
            }
          })
        }, (k: KpiDef) => k.key)
      }
      .width('100%')

      this.CardTitle('🧭 导航条排序与改名')
      ForEach(this.navRows(), (n: NavItem, idx: number) => {
        Row({ space: 6 }) {
          Text(String(idx + 1)).fontSize(10).fontColor(this.c.ink3).width(18)
          Text(n.label).fontSize(12.5).fontWeight(FontWeight.Bold).fontColor(this.c.ink).layoutWeight(1)
            .maxLines(1).textOverflow({ overflow: TextOverflow.Ellipsis })
          Text('✎').fontSize(13).fontColor(this.c.indigo).padding(5)
            .onClick(() => { this.openNavRename(n.key); })
          Text('↑').fontSize(13).fontColor(this.c.ink2).padding(5)
            .onClick(() => { this.navOrder = this.moveInArr(this.navOrder, idx, idx - 1); })
          Text('↓').fontSize(13).fontColor(this.c.ink2).padding(5)
            .onClick(() => { this.navOrder = this.moveInArr(this.navOrder, idx, idx + 1); })
        }
        .width('100%').padding({ left: 10, right: 6, top: 6, bottom: 6 })
        .backgroundColor(this.c.card2).borderRadius(9).margin({ bottom: 5 })
      }, (n: NavItem) => n.key + '|' + n.label)

      this.CardTitle('📦 总览模块显示')
      Flex({ wrap: FlexWrap.Wrap }) {
        ForEach(OV_MODULES, (m: OvModuleDef) => {
          this.Chip({
            text: m.label, on: this.ovModules[m.key] !== false,
            onTap: () => {
              const next: JsonObj = cloneObj(this.ovModules);
              next[m.key] = next[m.key] === false;
              this.ovModules = next;
            }
          })
        }, (m: OvModuleDef) => m.key)
      }
      .width('100%')

      this.CardTitle('↕️ 总览模块排序（倒计时卡固定顶部）')
      ForEach(this.ovRows(), (m: OvModuleDef, idx: number) => {
        Row({ space: 6 }) {
          Text(String(idx + 1)).fontSize(10).fontColor(this.c.ink3).width(18)
          Text(m.label).fontSize(12.5).fontWeight(FontWeight.Bold).fontColor(this.c.ink).layoutWeight(1)
          Text('↑').fontSize(13).fontColor(this.c.ink2).padding(5)
            .onClick(() => { this.ovOrder = this.moveInArr(this.ovOrder, idx, idx - 1); })
          Text('↓').fontSize(13).fontColor(this.c.ink2).padding(5)
            .onClick(() => { this.ovOrder = this.moveInArr(this.ovOrder, idx, idx + 1); })
        }
        .width('100%').padding({ left: 10, right: 6, top: 6, bottom: 6 })
        .backgroundColor(this.c.card2).borderRadius(9).margin({ bottom: 5 })
      }, (m: OvModuleDef) => m.key)

      Button('💾 保存外观设置').height(42).width('100%').fontSize(14)
        .backgroundColor(this.c.indigo).fontColor('#FFFFFF').margin({ top: 12 })
        .onClick(() => { void this.saveAppearance(); })
    }
    .width('100%')
  }

  @Builder
  StatsTab() {
    Column() {
      if (this.lockPersonal) {
        Text('🔒 主管理员已锁定个人统计口径，相关规则以全站设置为准（下方对应选项已禁用）。')
          .fontSize(11).fontColor(this.c.ink2).width('100%')
          .padding(9).backgroundColor(this.c.card2).borderRadius(9).margin({ bottom: 8 })
      }
      this.CardTitle('🧩 运动类型开关')
      this.ToggleRow({
        label: '自动纳入新运动类型', desc: '新类型自动全站显示并参与统计；关闭后按下方白名单控制',
        on: this.autoSports, onChange: (v: boolean) => { this.autoSports = v; }
      })
      this.Hint('显示的运动类型（关闭自动纳入时生效）')
      Flex({ wrap: FlexWrap.Wrap }) {
        ForEach(this.sportKeys(), (k: string) => {
          this.Chip({
            text: this.sportName(k), on: this.enabledSports[k] !== false,
            onTap: () => {
              const next: JsonObj = cloneObj(this.enabledSports);
              next[k] = next[k] === false;
              this.enabledSports = next;
              const opts: Array<string> = this.defaultSportOptions();
              if (!hasStr(opts, this.defaultSport)) {
                this.defaultSport = 'ALL';
              }
              if (!hasStr(opts, this.analysisDefaultSport)) {
                this.analysisDefaultSport = 'ALL';
              }
              if (!hasStr(opts, this.loadDefaultSport)) {
                this.loadDefaultSport = 'ALL';
              }
            }
          })
        }, (k: string) => k)
      }
      .width('100%')
      Row({ space: 8 }) {
        Button('✅ 全选').height(32).fontSize(11).backgroundColor(this.c.card2).fontColor(this.c.ink)
          .onClick(() => {
            const next: JsonObj = {} as JsonObj;
            const keys: Array<string> = this.sportKeys();
            for (let i = 0; i < keys.length; i++) {
              next[keys[i]] = true;
            }
            this.enabledSports = next;
          })
        Button('🗑️ 清空').height(32).fontSize(11).backgroundColor(this.c.card2).fontColor(this.c.ink)
          .onClick(() => {
            const next: JsonObj = {} as JsonObj;
            const keys: Array<string> = this.sportKeys();
            for (let i = 0; i < keys.length; i++) {
              next[keys[i]] = false;
            }
            this.enabledSports = next;
            this.defaultSport = 'ALL';
            this.analysisDefaultSport = 'ALL';
            this.loadDefaultSport = 'ALL';
          })
      }
      .width('100%').margin({ top: 4 })

      this.CardTitle('默认运动类型')
      this.Hint('首页默认运动类型')
      Flex({ wrap: FlexWrap.Wrap }) {
        ForEach(this.defaultSportOptions(), (k: string) => {
          this.Chip({
            text: k === 'ALL' ? '全部' : this.sportName(k), on: this.defaultSport === k,
            onTap: () => { this.defaultSport = k; }
          })
        }, (k: string) => 'd' + k)
      }
      .width('100%')
      this.Hint('运动分析页默认类型')
      Flex({ wrap: FlexWrap.Wrap }) {
        ForEach(this.defaultSportOptions(), (k: string) => {
          this.Chip({
            text: k === 'ALL' ? '全部' : this.sportName(k), on: this.analysisDefaultSport === k,
            onTap: () => { this.analysisDefaultSport = k; }
          })
        }, (k: string) => 'a' + k)
      }
      .width('100%')
      this.Hint('负荷分析页默认类型')
      Flex({ wrap: FlexWrap.Wrap }) {
        ForEach(this.defaultSportOptions(), (k: string) => {
          this.Chip({
            text: k === 'ALL' ? '全部' : this.sportName(k), on: this.loadDefaultSport === k,
            onTap: () => { this.loadDefaultSport = k; }
          })
        }, (k: string) => 'l' + k)
      }
      .width('100%')

      this.CardTitle('📆 默认年度视图')
      Row() {
        this.Chip({ text: '🗓️ 最新年度', on: this.defaultYearMode === 'latest', onTap: () => { this.defaultYearMode = 'latest'; } })
        this.Chip({ text: '♾️ 全部年度', on: this.defaultYearMode === 'all', onTap: () => { this.defaultYearMode = 'all'; } })
      }
      .width('100%')

      this.CardTitle('🥇 装备排名与全部视图')
      this.Hint('装备排名规则')
      Flex({ wrap: FlexWrap.Wrap }) {
        ForEach(['pb', 'speed', 'km', 'sessions', 'races', 'latest'], (g: string) => {
          this.Chip({
            text: this.gearRankName(g), on: this.gearRank === g,
            onTap: () => { if (!this.lockGearRank) { this.gearRank = g; } }
          })
        }, (g: string) => g)
      }
      .width('100%')
      this.Hint('全部视图装备范围')
      Flex({ wrap: FlexWrap.Wrap }) {
        this.Chip({ text: '全部装备', on: this.gearAllScope === 'all', onTap: () => { if (!this.lockGearScope) { this.gearAllScope = 'all'; } } })
        ForEach(this.sportKeys(), (k: string) => {
          this.Chip({
            text: this.sportName(k), on: this.gearAllScope === k,
            onTap: () => { if (!this.lockGearScope) { this.gearAllScope = k; } }
          })
        }, (k: string) => 'scope' + k)
      }
      .width('100%')
      this.Hint('全部装备排序')
      Row() {
        this.Chip({ text: '最新购买', on: this.gearAllOrder === 'purchased_desc', onTap: () => { if (!this.lockGearOrder) { this.gearAllOrder = 'purchased_desc'; } } })
        this.Chip({ text: '最早购买', on: this.gearAllOrder === 'purchased_asc', onTap: () => { if (!this.lockGearOrder) { this.gearAllOrder = 'purchased_asc'; } } })
        this.Chip({ text: '最近使用', on: this.gearAllOrder === 'last_used_desc', onTap: () => { if (!this.lockGearOrder) { this.gearAllOrder = 'last_used_desc'; } } })
      }
      .width('100%')

      Row({ space: 8 }) {
        this.FormField({
          label: '活动页每页条数(1~200)', value: this.activityPageSize, hint: '', placeholder: '60',
          numeric: true, password: false, onChange: (v: string) => { this.activityPageSize = v; }
        })
        this.FormField({
          label: 'PB 卡格数(6~12)', value: this.pbCellCount, hint: '', placeholder: '8',
          numeric: true, password: false, onChange: (v: string) => { this.pbCellCount = v; }
        })
      }
      .width('100%')
      Row({ space: 8 }) {
        this.FormField({
          label: '同步范围（近 N 天）', value: this.syncDays, hint: '0=全部历史', placeholder: '0',
          numeric: true, password: false, onChange: (v: string) => { this.syncDays = v; }
        })
        this.FormField({
          label: '装备里程提醒（km）', value: this.gearAlertKm, hint: '0=不提醒', placeholder: '0',
          numeric: true, password: false, onChange: (v: string) => { this.gearAlertKm = v; }
        })
      }
      .width('100%')

      this.CardTitle('🎯 PB 计算规则')
      this.Hint('按主指标选最佳场次，同值时用次指标决胜')
      this.FormField({
        label: 'PB 最小距离（km）', value: this.pbMinKm, hint: '配速/速度型 PB 只统计≥此距离的场次；0=不限制',
        placeholder: '3', numeric: false, password: false, onChange: (v: string) => { this.pbMinKm = v; }
      })
      ForEach(PB_KINDS, (kd: PbKindDef) => {
        Column({ space: 5 }) {
          Text(kd.label).fontSize(12.5).fontWeight(FontWeight.Bold).fontColor(this.c.ink).width('100%')
          Text('主指标（优先比较）').fontSize(10).fontColor(this.c.ink3).width('100%')
          Flex({ wrap: FlexWrap.Wrap }) {
            ForEach(PB_METRIC_KEYS[kd.k], (m: string) => {
              this.Chip({
                text: PB_METRIC_NAME[m], on: getStr(getObj(this.pbRules, kd.k), 'primary', PB_DEFAULT[kd.k].primary) === m,
                onTap: () => { this.setPbRule(kd.k, 'primary', m); }
              })
            }, (m: string) => kd.k + 'p' + m)
          }
          .width('100%')
          Text('次指标（同值时决胜）').fontSize(10).fontColor(this.c.ink3).width('100%')
          Flex({ wrap: FlexWrap.Wrap }) {
            ForEach(PB_METRIC_KEYS[kd.k], (m: string) => {
              this.Chip({
                text: PB_METRIC_NAME[m], on: getStr(getObj(this.pbRules, kd.k), 'secondary', PB_DEFAULT[kd.k].secondary) === m,
                onTap: () => { this.setPbRule(kd.k, 'secondary', m); }
              })
            }, (m: string) => kd.k + 's' + m)
          }
          .width('100%')
        }
        .width('100%').padding(10).backgroundColor(this.c.card2).borderRadius(10).margin({ bottom: 8 })
      }, (kd: PbKindDef) => kd.k)

      this.CardTitle('按运动类型单独设置（可选）')
      this.Hint('运动类型')
      Flex({ wrap: FlexWrap.Wrap }) {
        ForEach(this.sportKeys(), (k: string) => {
          this.Chip({
            text: this.sportName(k), on: this.pbOvType === k,
            onTap: () => { this.pbOvType = k; this.pickPbOvKind(k); }
          })
        }, (k: string) => 'ovt' + k)
      }
      .width('100%')
      this.Hint('主指标')
      Flex({ wrap: FlexWrap.Wrap }) {
        ForEach(PB_METRIC_KEYS[this.sportKindOf(this.pbOvType)], (m: string) => {
          this.Chip({
            text: PB_METRIC_NAME[m], on: this.pbOvPrimary === m,
            onTap: () => {
              this.pbOvPrimary = m;
              if (this.pbOvSecondary === m) {
                this.pickPbSecondaryOther();
              }
            }
          })
        }, (m: string) => 'ovp' + m)
      }
      .width('100%')
      this.Hint('次指标')
      Flex({ wrap: FlexWrap.Wrap }) {
        ForEach(PB_METRIC_KEYS[this.sportKindOf(this.pbOvType)], (m: string) => {
          this.Chip({
            text: PB_METRIC_NAME[m], on: this.pbOvSecondary === m,
            onTap: () => { this.pbOvSecondary = m; }
          })
        }, (m: string) => 'ovs' + m)
      }
      .width('100%')
      Button('＋ 添加覆盖').height(36).width('100%').fontSize(12)
        .backgroundColor(this.c.card2).fontColor(this.c.ink).margin({ bottom: 8 })
        .onClick(() => { this.addPbOverride(); })
      ForEach(this.pbOverrideRows(), (r: OverrideRow) => {
        Row({ space: 8 }) {
          Text(r.name).fontSize(12).fontWeight(FontWeight.Bold).fontColor(this.c.ink)
          Text('主：' + (PB_METRIC_NAME[r.primary] !== undefined ? PB_METRIC_NAME[r.primary] : r.primary) +
            ' 次：' + (PB_METRIC_NAME[r.secondary] !== undefined ? PB_METRIC_NAME[r.secondary] : r.secondary))
            .fontSize(10.5).fontColor(this.c.ink3).layoutWeight(1)
          Text('✕').fontSize(13).fontColor(this.c.red).padding(5)
            .onClick(() => { this.removePbOverride(r.type); })
        }
        .width('100%').padding(9).backgroundColor(this.c.card2).borderRadius(9).margin({ bottom: 5 })
      }, (r: OverrideRow) => r.type)

      this.CardTitle('💾 数据导出')
      this.Hint('导出你自己的数据，不影响 intervals.icu；备份含全部图片，不含密钥')
      Row({ space: 6 }) {
        Button('📦 JSON').height(36).layoutWeight(1).fontSize(11)
          .backgroundColor(this.c.card2).fontColor(this.c.ink)
          .onClick(() => { void this.exportData('json'); })
        Button('📄 CSV').height(36).layoutWeight(1).fontSize(11)
          .backgroundColor(this.c.card2).fontColor(this.c.ink)
          .onClick(() => { void this.exportData('csv'); })
        Button('🗄️ ZIP').height(36).layoutWeight(1).fontSize(11)
          .backgroundColor(this.c.card2).fontColor(this.c.ink)
          .onClick(() => { void this.exportData('zip'); })
      }
      .width('100%').margin({ bottom: 10 })

      Row({ space: 8 }) {
        Button('💾 保存统计设置').height(42).layoutWeight(1.5).fontSize(13)
          .backgroundColor(this.c.indigo).fontColor('#FFFFFF')
          .onClick(() => { void this.saveStats(); })
        Button('↩️ 恢复默认').height(42).layoutWeight(1).fontSize(13)
          .backgroundColor(this.c.card2).fontColor(this.c.ink)
          .onClick(() => { void this.resetUiDefaults(); })
      }
      .width('100%')
    }
    .width('100%')
  }

  @Builder
  AiTab() {
    Column() {
      this.CardTitle('✨ AI 智能分析（自带 Key，仅当前账号）')
      if (this.aiHint.length > 0) {
        Text(this.aiHint).fontSize(11).fontColor(this.c.ink2).width('100%')
          .padding(9).backgroundColor(this.c.indigoSoft).borderRadius(9).margin({ bottom: 8 })
      }
      this.Hint('填写你自己的 API Key 解锁运动数据 AI 解读（单场点评 · 周月总结 · 负荷解读 · 训练建议）。模型兼容 OpenAI 格式。')
      this.ToggleRow({
        label: '启用 AI 分析功能', desc: '关闭后所有 AI 卡片隐藏，不产生任何接口调用',
        on: this.aiUserOn, onChange: (v: boolean) => { this.aiUserOn = v; }
      })
      this.ToggleRow({
        label: '💬 显示 AI 教练悬浮入口', desc: '开启后页面右下角显示 AI 教练对话按钮',
        on: this.aiCoachOn, onChange: (v: boolean) => { this.aiCoachOn = v; }
      })
      this.Hint('隐私级别')
      Row() {
        this.Chip({ text: '严格（推荐）', on: this.aiPrivacy === 'strict', onTap: () => { this.aiPrivacy = 'strict'; } })
        this.Chip({ text: '标准', on: this.aiPrivacy === 'normal', onTap: () => { this.aiPrivacy = 'normal'; } })
        this.Chip({ text: '拓展', on: this.aiPrivacy === 'extended', onTap: () => { this.aiPrivacy = 'extended'; } })
      }
      .width('100%')
      this.FormField({
        label: '每日分析次数上限', value: this.aiDailyLimit, hint: '', placeholder: '100',
        numeric: true, password: false, onChange: (v: string) => { this.aiDailyLimit = v; }
      })
      Button('💾 保存 AI 设置').height(40).width('100%').fontSize(13)
        .backgroundColor(this.c.indigo).fontColor('#FFFFFF')
        .onClick(() => { void this.saveAiConfig(); })

      this.CardTitle('🖼️ 图片识别模型（证书 OCR 专用）')
      if (!this.visionGlobalOn) {
        Text('⛔ 全站图片识别尚未开启：需管理员先在「全局规则 → AI 功能」开启「允许全站使用图片识别」。')
          .fontSize(11).fontColor(this.c.orange).width('100%').padding(9)
          .backgroundColor(this.c.orangeSoft).borderRadius(9).margin({ bottom: 8 })
      }
      if (this.vHint.length > 0) {
        this.Hint(this.vHint)
      }
      if (this.vUsage.length > 0) {
        Text(this.vUsage).fontSize(10.5).fontColor(this.c.ink2).width('100%').margin({ bottom: 6 })
      }
      this.FormField({
        label: '模型名称（自己起名）', value: this.vName, hint: '', placeholder: '如：智谱 GLM-4V-Flash（视觉）',
        numeric: false, password: false, onChange: (v: string) => { this.vName = v; }
      })
      this.FormField({
        label: '模型 ID', value: this.vModel, hint: '', placeholder: '如：glm-4v-flash / qwen-vl-max',
        numeric: false, password: false, onChange: (v: string) => { this.vModel = v; }
      })
      this.FormField({
        label: '接口地址 Base URL（OpenAI 兼容）', value: this.vBase, hint: '', placeholder: 'https://open.bigmodel.cn/api/paas/v4',
        numeric: false, password: false, onChange: (v: string) => { this.vBase = v; }
      })
      this.FormField({
        label: 'API Key', value: this.vKey, hint: this.vExists ? '已配置，留空表示保持原 Key' : '',
        placeholder: this.vExists ? '已配置，留空表示保持原 Key' : '粘贴密钥',
        numeric: false, password: true, onChange: (v: string) => { this.vKey = v; }
      })
      this.ToggleRow({
        label: '启用图片识别', desc: '', on: this.vEnabled, onChange: (v: boolean) => { this.vEnabled = v; }
      })
      this.FormField({
        label: '每日调用次数上限', value: this.vLimit, hint: '仅限「从证书识别」的真实调用；测试不占次数',
        placeholder: '100', numeric: true, password: false, onChange: (v: string) => { this.vLimit = v; }
      })
      Row({ space: 6 }) {
        Button('💾 保存图片模型').height(36).layoutWeight(1.4).fontSize(11.5)
          .backgroundColor(this.c.indigo).fontColor('#FFFFFF')
          .onClick(() => { void this.saveVision(); })
        Button('🔌 测试').height(36).layoutWeight(1).fontSize(11.5)
          .backgroundColor(this.c.card2).fontColor(this.c.ink)
          .onClick(() => { void this.testVision(); })
        Button('🗑️ 清除').height(36).layoutWeight(1).fontSize(11.5)
          .backgroundColor(this.c.card2).fontColor(this.c.red)
          .onClick(() => { this.confirmDeleteVision(); })
      }
      .width('100%')

      this.CardTitle('🤖 运动分析模型（' + String(this.providers.length) + ' 个）')
      if (this.providers.length === 0) {
        this.Hint('还没有模型，请在下方添加一个。')
      }
      ForEach(this.providers, (p: ProviderRow, idx: number) => {
        Column({ space: 5 }) {
          Row({ space: 5 }) {
            Text(p.name).fontSize(13).fontWeight(FontWeight.Bold).fontColor(this.c.ink).layoutWeight(1)
            if (p.isDefault) {
              Text('默认').fontSize(9).fontColor('#FFFFFF').backgroundColor(this.c.indigo)
                .padding({ left: 5, right: 5, top: 2, bottom: 2 }).borderRadius(6)
            }
            if (!p.enabled) {
              Text('已停用').fontSize(9).fontColor(this.c.ink3).backgroundColor(this.c.bg)
                .padding({ left: 5, right: 5, top: 2, bottom: 2 }).borderRadius(6)
            }
            Text(!p.keySet ? '未填 Key' : (p.verified ? '✓ 已验证' : (p.verifyError.length > 0 ? '✗ 测试失败' : '未验证')))
              .fontSize(9).fontColor(p.verified ? this.c.green : (p.verifyError.length > 0 ? this.c.red : this.c.ink3))
              .backgroundColor(this.c.bg).padding({ left: 5, right: 5, top: 2, bottom: 2 }).borderRadius(6)
          }
          .width('100%')
          Text(p.model + ' · ' + p.base).fontSize(10).fontColor(this.c.ink3).width('100%')
            .maxLines(1).textOverflow({ overflow: TextOverflow.Ellipsis })
          Row({ space: 6 }) {
            Text('▲').fontSize(12).fontColor(idx === 0 ? this.c.line : this.c.ink2).padding(5)
              .onClick(() => { void this.moveProvider(idx, -1); })
            Text('▼').fontSize(12).fontColor(idx === this.providers.length - 1 ? this.c.line : this.c.ink2).padding(5)
              .onClick(() => { void this.moveProvider(idx, 1); })
            Blank()
            Text('✎ 编辑').fontSize(11).fontColor(this.c.indigo).padding(4)
              .onClick(() => { this.editProvider(p); })
            if (!p.isDefault) {
              Text('⭐ 默认').fontSize(11).fontColor(this.c.indigo).padding(4)
                .onClick(() => { void this.providerAction('/api/ai/providers/default', { 'id': p.id } as JsonObj, '已设为默认', true); })
            }
            Text('🔌 测试').fontSize(11).fontColor(this.c.ink2).padding(4)
              .onClick(() => { void this.testProvider(p.id); })
            Text('🗑️').fontSize(11).fontColor(this.c.red).padding(4)
              .onClick(() => { this.confirmDeleteProvider(p.id, p.name); })
          }
          .width('100%')
        }
        .width('100%').padding(10).backgroundColor(this.c.card2).borderRadius(10).margin({ bottom: 7 })
      }, (p: ProviderRow) => String(p.id))

      this.CardTitle(this.editProvId > 0 ? ('✎ 编辑模型 #' + String(this.editProvId)) : '➕ 添加模型')
      this.FormField({
        label: '模型名称（自己起名）', value: this.pName, hint: '', placeholder: '如：智谱 GLM-4-Flash（免费）',
        numeric: false, password: false, onChange: (v: string) => { this.pName = v; }
      })
      this.FormField({
        label: '模型 ID', value: this.pModel, hint: '', placeholder: '如：glm-4-flash / deepseek-chat',
        numeric: false, password: false, onChange: (v: string) => { this.pModel = v; }
      })
      this.FormField({
        label: '接口地址 Base URL（OpenAI 兼容）', value: this.pBase, hint: '', placeholder: 'https://open.bigmodel.cn/api/paas/v4',
        numeric: false, password: false, onChange: (v: string) => { this.pBase = v; }
      })
      this.FormField({
        label: 'API Key', value: this.pKey, hint: '编辑时留空表示不改', placeholder: '粘贴密钥',
        numeric: false, password: true, onChange: (v: string) => { this.pKey = v; }
      })
      this.ToggleRow({
        label: '支持 JSON 输出模式', desc: 'DeepSeek 等支持；不确定可不勾，程序会自动从回复中提取 JSON',
        on: this.pJson, onChange: (v: boolean) => { this.pJson = v; }
      })
      this.ToggleRow({
        label: '启用此模型', desc: '', on: this.pEnabled, onChange: (v: boolean) => { this.pEnabled = v; }
      })
      this.FormField({
        label: '备注（可选）', value: this.pNote, hint: '', placeholder: '如：免费，需在 open.bigmodel.cn 申请',
        numeric: false, password: false, onChange: (v: string) => { this.pNote = v; }
      })
      Row({ space: 6 }) {
        Button('➕ 添加 / 保存模型').height(38).layoutWeight(1.4).fontSize(12)
          .backgroundColor(this.c.indigo).fontColor('#FFFFFF')
          .onClick(() => { void this.saveProvider(); })
        Button('🔌 测试当前填写').height(38).layoutWeight(1.2).fontSize(12)
          .backgroundColor(this.c.card2).fontColor(this.c.ink)
          .onClick(() => { void this.testProvider(0); })
        if (this.editProvId > 0) {
          Button('取消编辑').height(38).layoutWeight(0.8).fontSize(12)
            .backgroundColor(this.c.card2).fontColor(this.c.ink2)
            .onClick(() => { this.resetProviderForm(); })
        }
      }
      .width('100%')
    }
    .width('100%')
  }

  @Builder
  NotifyTab() {
    Column() {
      this.CardTitle('🔔 通知推送（仅当前账号 · 默认关闭）')
      if (this.ntStatusText.length > 0) {
        Text(this.ntStatusText).fontSize(11).fontColor(this.c.ink2).width('100%')
          .padding(9).backgroundColor(this.c.indigoSoft).borderRadius(9).margin({ bottom: 8 })
      }
      if (!this.ntGlobalOn) {
        Text('⛔ 全站通知推送总闸未开启：需管理员先在「全局规则 → 通知推送总闸」开启。')
          .fontSize(11).fontColor(this.c.orange).width('100%').padding(9)
          .backgroundColor(this.c.orangeSoft).borderRadius(9).margin({ bottom: 8 })
      }
      this.ToggleRow({
        label: '启用通知推送', desc: '开启后按下方订阅把事件推送到你已测试的渠道',
        on: this.ntEnabled, onChange: (v: boolean) => { this.ntEnabled = v; }
      })

      this.CardTitle('📡 推送渠道')
      Row({ space: 6 }) {
        Blank()
        Button(this.showChForm ? '收起表单' : '➕ 添加渠道').height(32).fontSize(11)
          .backgroundColor(this.c.card2).fontColor(this.c.ink)
          .onClick(() => {
            if (this.showChForm) {
              this.showChForm = false;
            } else {
              this.resetChannelForm();
              this.showChForm = true;
            }
          })
      }
      .width('100%')
      if (this.showChForm) {
        Column() {
          this.Hint('渠道类型')
          Flex({ wrap: FlexWrap.Wrap }) {
            ForEach(['dingtalk', 'wecom', 'feishu', 'iyuu'], (t: string) => {
              this.Chip({
                text: this.channelTypeLabel(t), on: this.chType === t,
                onTap: () => { this.chType = t; }
              })
            }, (t: string) => t)
          }
          .width('100%')
          this.FormField({
            label: '名称（备注）', value: this.chName, hint: '', placeholder: '如：我的跑步群',
            numeric: false, password: false, onChange: (v: string) => { this.chName = v; }
          })
          this.FormField({
            label: this.chType === 'iyuu' ? 'IYUU 令牌' : 'Webhook 地址', value: this.chUrl, hint: '',
            placeholder: this.chType === 'iyuu' ? 'https://iyuu.cn/[令牌].send' : 'https://...webhook...',
            numeric: false, password: false, onChange: (v: string) => { this.chUrl = v; }
          })
          this.FormField({
            label: '加签密钥（可选）', value: this.chSecret, hint: '钉钉/飞书开启加签时填写；企业微信、爱语飞飞留空',
            placeholder: '加签密钥', numeric: false, password: false,
            onChange: (v: string) => { this.chSecret = v; }
          })
          this.ToggleRow({
            label: '启用此渠道', desc: '', on: this.chEnabled, onChange: (v: boolean) => { this.chEnabled = v; }
          })
          Row({ space: 8 }) {
            Button('💾 保存渠道').height(36).layoutWeight(1).fontSize(12)
              .backgroundColor(this.c.indigo).fontColor('#FFFFFF')
              .onClick(() => { void this.saveNotifyChannel(); })
            Button('取消').height(36).layoutWeight(1).fontSize(12)
              .backgroundColor(this.c.card2).fontColor(this.c.ink)
              .onClick(() => { this.showChForm = false; })
          }
          .width('100%')
        }
        .width('100%').padding(10).backgroundColor(this.c.card2).borderRadius(10).margin({ bottom: 8 })
      }
      if (this.channels.length === 0) {
        this.Hint('尚未配置渠道。点「添加渠道」开始。')
      }
      ForEach(this.channels, (ch: JsonObj) => {
        Column({ space: 5 }) {
          Row({ space: 5 }) {
            Text(getBool(ch, 'verified') ? '✓ 已测试' : '未测试').fontSize(9)
              .fontColor(getBool(ch, 'verified') ? this.c.green : this.c.ink3)
              .backgroundColor(this.c.bg).padding({ left: 5, right: 5, top: 2, bottom: 2 }).borderRadius(6)
            Text(ch['enabled'] !== false ? '已启用' : '已停用').fontSize(9)
              .fontColor(ch['enabled'] !== false ? this.c.indigo : this.c.ink3)
              .backgroundColor(this.c.bg).padding({ left: 5, right: 5, top: 2, bottom: 2 }).borderRadius(6)
            Text(this.channelLabel(ch)).fontSize(12.5).fontWeight(FontWeight.Bold).fontColor(this.c.ink).layoutWeight(1)
              .maxLines(1).textOverflow({ overflow: TextOverflow.Ellipsis })
          }
          .width('100%')
          if (getStr(ch, 'webhook_masked').length > 0) {
            Text(getStr(ch, 'webhook_masked')).fontSize(10).fontColor(this.c.ink3).width('100%')
              .maxLines(1).textOverflow({ overflow: TextOverflow.Ellipsis })
          }
          Row({ space: 6 }) {
            Text('🔌 测试').fontSize(11).fontColor(this.c.indigo).padding(4)
              .onClick(() => { void this.channelAction(getStr(ch, 'id'), 'test'); })
            Text('✏️ 编辑').fontSize(11).fontColor(this.c.ink2).padding(4)
              .onClick(() => { this.editChannel(ch); })
            Blank()
            Text('🗑️ 删除').fontSize(11).fontColor(this.c.red).padding(4)
              .onClick(() => { this.confirmDeleteChannel(getStr(ch, 'id')); })
          }
          .width('100%')
        }
        .width('100%').padding(10).backgroundColor(this.c.card2).borderRadius(10).margin({ bottom: 7 })
      }, (ch: JsonObj) => getStr(ch, 'id') + getStr(ch, 'name') + String(ch['verified']))

      this.CardTitle('📋 订阅事件（已选 ' + String(this.subscribedCount()) + ' 项）')
      this.Hint('全部默认关闭，勾选你想接收的事件。勾选周期报告类后会出现时间设置。')
      ForEach(NT_EVENTS, (grp: NtEvGroup) => {
        Column({ space: 4 }) {
          Text(grp.g).fontSize(11).fontWeight(FontWeight.Bold).fontColor(this.c.ink2).width('100%')
          Flex({ wrap: FlexWrap.Wrap }) {
            ForEach(grp.items, (it: NtEvItem) => {
              this.Chip({
                text: (this.ntSubscribe[it.code] === true ? '✓ ' : '') + it.label,
                on: this.ntSubscribe[it.code] === true,
                onTap: () => { this.toggleSubscribe(it.code); }
              })
            }, (it: NtEvItem) => it.code)
          }
          .width('100%')
        }
        .width('100%').margin({ bottom: 6 })
      }, (grp: NtEvGroup) => grp.g)

      if (this.activePeriodicCodes().length > 0) {
        this.CardTitle('⏰ 周期报告时间')
        this.Hint('每周/每月可选星期或日期并设置时间。')
        ForEach(this.activePeriodicCodes(), (code: string) => {
          Column({ space: 5 }) {
            Text(this.logEventName(code)).fontSize(12).fontWeight(FontWeight.Bold).fontColor(this.c.ink).width('100%')
            if (NT_FIXED_FREQ[code] !== undefined) {
              Text(NT_FIXED_FREQ[code] === 'daily' ? '⏰ 每天' : (NT_FIXED_FREQ[code] === 'weekly' ? '📅 每周' : '🗓️ 每月'))
                .fontSize(11).fontColor(this.c.ink2).width('100%')
            } else {
              Row() {
                this.Chip({
                  text: '每周', on: this.periodGet(code, 'freq') === 'weekly',
                  onTap: () => { this.periodSet(code, 'freq', 'weekly'); }
                })
                this.Chip({
                  text: '每月', on: this.periodGet(code, 'freq') === 'monthly',
                  onTap: () => { this.periodSet(code, 'freq', 'monthly'); }
                })
              }
              .width('100%')
            }
            if (this.periodGet(code, 'freq') === 'weekly') {
              Flex({ wrap: FlexWrap.Wrap }) {
                ForEach([1, 2, 3, 4, 5, 6, 7], (d: number) => {
                  this.Chip({
                    text: this.wdLabel(d), on: this.periodGet(code, 'weekday') === String(d),
                    onTap: () => { this.periodSet(code, 'weekday', String(d)); }
                  })
                }, (d: number) => code + 'w' + String(d))
              }
              .width('100%')
            }
            if (this.periodGet(code, 'freq') === 'monthly') {
              Flex({ wrap: FlexWrap.Wrap }) {
                ForEach([1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11, 12, 13, 14, 15, 16, 17, 18, 19, 20, 21, 22, 23, 24, 25, 26, 27, 28, 29, 30, 31], (d: number) => {
                  this.Chip({
                    text: String(d) + '号', on: this.periodGet(code, 'day') === String(d),
                    onTap: () => { this.periodSet(code, 'day', String(d)); }
                  })
                }, (d: number) => code + 'd' + String(d))
              }
              .width('100%')
            }
            Row({ space: 8 }) {
              Text('发送时间').fontSize(11).fontColor(this.c.ink2)
              TextInput({ text: this.periodGet(code, 'time'), placeholder: '09:00' })
                .height(34).width(100).fontSize(12).backgroundColor(this.c.bg).borderRadius(8)
                .onChange((v: string) => { this.periodSet(code, 'time', v); })
            }
            .width('100%')
          }
          .width('100%').padding(10).backgroundColor(this.c.card2).borderRadius(10).margin({ bottom: 7 })
        }, (code: string) => code)
      }

      if (this.hasRemindEvent()) {
        this.CardTitle('🔔 提醒设置')
        this.Hint('赛前提醒（勾选天数）')
        Row() {
          this.Chip({ text: '7 天', on: this.ntRemind7, onTap: () => { this.ntRemind7 = !this.ntRemind7; } })
          this.Chip({ text: '3 天', on: this.ntRemind3, onTap: () => { this.ntRemind3 = !this.ntRemind3; } })
          this.Chip({ text: '1 天', on: this.ntRemind1, onTap: () => { this.ntRemind1 = !this.ntRemind1; } })
        }
        .width('100%')
        Row({ space: 8 }) {
          Text('发送时刻').fontSize(11).fontColor(this.c.ink2)
          TextInput({ text: this.ntRemindTime, placeholder: '08:00' })
            .height(34).width(100).fontSize(12).backgroundColor(this.c.bg).borderRadius(8)
            .onChange((v: string) => { this.ntRemindTime = v; })
        }
        .width('100%').margin({ bottom: 8 })
        this.Hint('第一次训练提醒')
        Row() {
          this.Chip({ text: '训练当天', on: this.ntWorkoutFirstDay === '0', onTap: () => { this.ntWorkoutFirstDay = '0'; } })
          this.Chip({ text: '训练前一天', on: this.ntWorkoutFirstDay === '1', onTap: () => { this.ntWorkoutFirstDay = '1'; } })
        }
        .width('100%')
        Row({ space: 8 }) {
          Text('提醒时刻').fontSize(11).fontColor(this.c.ink2)
          TextInput({ text: this.ntWorkoutMorning, placeholder: '07:00' })
            .height(34).width(100).fontSize(12).backgroundColor(this.c.bg).borderRadius(8)
            .onChange((v: string) => { this.ntWorkoutMorning = v; })
        }
        .width('100%').margin({ bottom: 8 })
        this.FormField({
          label: '最后一次训练提醒 · 开始前(小时)', value: this.ntWorkoutBefore, hint: '0 = 不单独提醒',
          placeholder: '2', numeric: true, password: false, onChange: (v: string) => { this.ntWorkoutBefore = v; }
        })
      }

      this.CardTitle('🤖 AI 增强与额度')
      this.ToggleRow({
        label: '无缓存时自动生成 AI 分析', desc: '开启后推送携带 AI 点评；受每日额度保护（预留 20% 给你手动分析）',
        on: this.ntAiAuto, onChange: (v: boolean) => { this.ntAiAuto = v; }
      })
      this.FormField({
        label: 'AI 用量提醒阈值(%)', value: this.ntAiThreshold, hint: '', placeholder: '80',
        numeric: true, password: false, onChange: (v: string) => { this.ntAiThreshold = v; }
      })
      Row({ space: 8 }) {
        Button('保存').height(38).layoutWeight(1.3).fontSize(13)
          .backgroundColor(this.c.indigo).fontColor('#FFFFFF')
          .onClick(() => { void this.saveNotifyCfg(); })
        Button('测试').height(38).layoutWeight(1).fontSize(13)
          .backgroundColor(this.c.card2).fontColor(this.c.ink)
          .onClick(() => { void this.notifySelfTest(); })
        Button(this.tplOpen ? '收起模板' : '模板').height(38).layoutWeight(1).fontSize(13)
          .backgroundColor(this.c.card2).fontColor(this.c.ink)
          .onClick(() => {
            this.tplOpen = !this.tplOpen;
            if (this.tplOpen) {
              void this.loadTemplate();
              void this.loadNotifyLog();
            }
          })
      }
      .width('100%')

      if (this.tplOpen) {
        this.CardTitle('✏️ 消息模板与推送历史')
        this.Hint('① 选择要编辑的事件')
        Flex({ wrap: FlexWrap.Wrap }) {
          ForEach(NT_EVENTS, (grp: NtEvGroup) => {
            ForEach(grp.items, (it: NtEvItem) => {
              this.Chip({
                text: it.label, on: this.tplEvent === it.code,
                onTap: () => { this.tplEvent = it.code; void this.loadTemplate(); }
              })
            }, (it: NtEvItem) => 'tpl' + it.code)
          }, (grp: NtEvGroup) => 'tg' + grp.g)
        }
        .width('100%')
        Text('② 编辑模板内容（' + String(this.tplText.length) + ' 字）').fontSize(11).fontWeight(FontWeight.Bold)
          .fontColor(this.c.ink2).width('100%').margin({ bottom: 4 })
        this.Hint('第一行是通知标题；用 {{变量名}} 插入数据，{{#if 变量}}…{{/if}} 按条件显示。点下方参数即可插入。')
        TextArea({ text: this.tplText, placeholder: '模板内容' })
          .height(150).fontSize(11.5).backgroundColor(this.c.bg).borderRadius(9).width('100%')
          .onChange((v: string) => { this.tplText = v; })
        Text('③ 可插入参数（点击追加到模板末尾）').fontSize(11).fontWeight(FontWeight.Bold)
          .fontColor(this.c.ink2).width('100%').margin({ top: 8, bottom: 4 })
        Flex({ wrap: FlexWrap.Wrap }) {
          ForEach(this.tplParams(), (p: string) => {
            Text('{{' + p + '}}').fontSize(10).fontColor(this.c.indigo).backgroundColor(this.c.indigoSoft)
              .padding({ left: 6, right: 6, top: 4, bottom: 4 }).borderRadius(6).margin({ right: 5, bottom: 5 })
              .onClick(() => { this.tplText = this.tplText + '{{' + p + '}}'; })
          }, (p: string) => p)
        }
        .width('100%')
        Row({ space: 6 }) {
          Button('💾 保存').height(36).layoutWeight(1).fontSize(12)
            .backgroundColor(this.c.indigo).fontColor('#FFFFFF')
            .onClick(() => { void this.saveTemplate(); })
          Button('预览').height(36).layoutWeight(1).fontSize(12)
            .backgroundColor(this.c.card2).fontColor(this.c.ink)
            .onClick(() => { void this.previewTemplate(); })
          Button('复原').height(36).layoutWeight(1).fontSize(12)
            .backgroundColor(this.c.card2).fontColor(this.c.ink)
            .onClick(() => { void this.resetTemplate(); })
        }
        .width('100%').margin({ top: 6 })

        if (this.tplPreviewShown) {
          Column({ space: 4 }) {
            Text('预览效果 · ' + (this.tplPreviewSource === 'real' ? '真实数据' : '示例数据'))
              .fontSize(10).fontColor(this.c.ink3).width('100%')
            Text(this.tplPreview.length > 0 ? this.tplPreview : '（空模板）')
              .fontSize(11.5).fontColor(this.c.ink).lineHeight(18).width('100%')
            Button('📤 发送真实测试').height(34).width('100%').fontSize(12).margin({ top: 4 })
              .backgroundColor(this.c.indigo).fontColor('#FFFFFF')
              .onClick(() => { void this.sendTemplateTest(); })
            if (this.tplSendResult.length > 0) {
              Text(this.tplSendResult).fontSize(10.5).fontColor(this.c.ink2).width('100%')
            }
          }
          .width('100%').padding(10).backgroundColor(this.c.card2).borderRadius(10).margin({ top: 7 })
        }

        this.CardTitle('📜 推送历史（共 ' + String(this.logTotal) + ' 条）')
        Row({ space: 6 }) {
          this.Chip({ text: '全部', on: this.logFilter === 'all', onTap: () => { this.logFilter = 'all'; } })
          this.Chip({ text: '正式推送', on: this.logFilter === 'normal', onTap: () => { this.logFilter = 'normal'; } })
          this.Chip({ text: '测试推送', on: this.logFilter === 'test', onTap: () => { this.logFilter = 'test'; } })
          Blank()
          Text('清空').fontSize(11).fontColor(this.c.red).padding(6)
            .onClick(() => { this.confirmClearLog(); })
        }
        .width('100%')
        if (this.logFiltered().length === 0) {
          this.Hint('暂无推送记录')
        }
        ForEach(this.logFiltered(), (l: JsonObj) => {
          Column({ space: 2 }) {
            Row({ space: 5 }) {
              Text(this.logEventName(getStr(l, 'event_code'))).fontSize(11.5).fontWeight(FontWeight.Bold).fontColor(this.c.ink)
              if (getStr(l, 'event_code').indexOf('__') === 0) {
                Text('测试').fontSize(9).fontColor(this.c.orange).backgroundColor(this.c.orangeSoft)
                  .padding({ left: 4, right: 4, top: 1, bottom: 1 }).borderRadius(5)
              }
              Blank()
              Text(getStr(l, 'status') === 'ok' ? '成功' : '失败').fontSize(10)
                .fontColor(getStr(l, 'status') === 'ok' ? this.c.green : this.c.red)
              Text(getStr(l, 'created_at')).fontSize(9).fontColor(this.c.ink3)
                .maxLines(1).textOverflow({ overflow: TextOverflow.Ellipsis }).width(70).textAlign(TextAlign.End)
            }
            .width('100%')
            Text(getStr(l, 'title')).fontSize(11).fontColor(this.c.ink2).width('100%').maxLines(2)
              .textOverflow({ overflow: TextOverflow.Ellipsis })
            if (getStr(l, 'error').length > 0) {
              Text(getStr(l, 'error')).fontSize(10).fontColor(this.c.red).width('100%').maxLines(2)
                .textOverflow({ overflow: TextOverflow.Ellipsis })
            }
          }
          .width('100%').padding(8).backgroundColor(this.c.card2).borderRadius(9).margin({ bottom: 5 })
        }, (l: JsonObj, idx: number) => String(idx) + getStr(l, 'created_at'))
      }
    }
    .width('100%')
  }

  @Builder
  RulesTab() {
    Column() {
      this.CardTitle('🌐 全站规则（仅主管理员 · 全站共享）')
      this.Hint('全站所有账号共享，优先级高于个人设置；保存后即时生效。')

      this.CardTitle('🏷️ 站点品牌')
      this.FormField({
        label: '站点名称', value: this.srSiteName, hint: '', placeholder: '运动分析台',
        numeric: false, password: false, onChange: (v: string) => { this.srSiteName = v; }
      })
      this.FormField({
        label: '站点标语', value: this.srSiteTagline, hint: '留空即恢复系统默认', placeholder: '每一步，都算数。',
        numeric: false, password: false, onChange: (v: string) => { this.srSiteTagline = v; }
      })
      this.Hint('登录页主题色（全站统一，未登录时所有人看到）')
      Flex({ wrap: FlexWrap.Wrap }) {
        ForEach(Object.keys(PALETTES), (k: string) => {
          this.Chip({
            text: k, on: this.srLoginPalette === k,
            onTap: () => { this.srLoginPalette = k; }
          })
        }, (k: string) => 'lp' + k)
      }
      .width('100%')

      this.CardTitle('1️⃣ 新运动类型纳入策略')
      Row() {
        this.Chip({ text: '自动纳入', on: this.srAdoptMode === 'auto', onTap: () => { this.srAdoptMode = 'auto'; } })
        this.Chip({ text: '先确认再纳入', on: this.srAdoptMode === 'pending', onTap: () => { this.srAdoptMode = 'pending'; } })
        this.Chip({ text: '不纳入新类型', on: this.srAdoptMode === 'off', onTap: () => { this.srAdoptMode = 'off'; } })
      }
      .width('100%')
      this.Hint('⏳ 待确认的新类型（' + String(this.srPending.length) + ' 个）')
      if (this.srPending.length === 0) {
        this.Hint('暂无待确认的新类型。')
      }
      ForEach(this.srPending, (t: string) => {
        Column({ space: 5 }) {
          Text(t + ' · 新类型 · 待确认').fontSize(12).fontWeight(FontWeight.Bold).fontColor(this.c.ink).width('100%')
          TextInput({ text: this.pendVal(t, 'label'), placeholder: '中文名（可留空）' })
            .height(34).fontSize(12).backgroundColor(this.c.bg).borderRadius(8)
            .onChange((v: string) => { this.setPendVal(t, 'label', v); })
          Text('归类').fontSize(10).fontColor(this.c.ink3).width('100%')
          Flex({ wrap: FlexWrap.Wrap }) {
            this.Chip({ text: '自动', on: this.pendVal(t, 'category') === '', onTap: () => { this.setPendVal(t, 'category', ''); } })
            ForEach(this.categoryKeys(), (c: string) => {
              this.Chip({
                text: this.categoryName(c), on: this.pendVal(t, 'category') === c,
                onTap: () => { this.setPendVal(t, 'category', c); }
              })
            }, (c: string) => 'pc' + c)
          }
          .width('100%')
          Text('PB 口径').fontSize(10).fontColor(this.c.ink3).width('100%')
          Flex({ wrap: FlexWrap.Wrap }) {
            this.Chip({ text: '随归类', on: this.pendVal(t, 'pb') === '', onTap: () => { this.setPendVal(t, 'pb', ''); } })
            this.Chip({ text: '配速型', on: this.pendVal(t, 'pb') === 'pace', onTap: () => { this.setPendVal(t, 'pb', 'pace'); } })
            this.Chip({ text: '速度型', on: this.pendVal(t, 'pb') === 'speed', onTap: () => { this.setPendVal(t, 'pb', 'speed'); } })
            this.Chip({ text: '时长型', on: this.pendVal(t, 'pb') === 'tss', onTap: () => { this.setPendVal(t, 'pb', 'tss'); } })
          }
          .width('100%')
          Row({ space: 8 }) {
            Button('✅ 确认纳入').height(34).fontSize(11.5).backgroundColor(this.c.indigo).fontColor('#FFFFFF')
              .onClick(() => { void this.confirmPending(t); })
            Button('忽略').height(34).fontSize(11.5).backgroundColor(this.c.card).fontColor(this.c.ink2)
              .onClick(() => { void this.dismissPending(t); })
          }
        }
        .width('100%').padding(10).backgroundColor(this.c.card2).borderRadius(10).margin({ bottom: 7 })
      }, (t: string) => t)

      this.CardTitle('2️⃣ 未知类型兜底规则')
      this.Hint('规则表外且未单独覆盖的类型使用这里的默认值；归类留空即自动推断。')
      this.Hint('默认归类')
      Flex({ wrap: FlexWrap.Wrap }) {
        this.Chip({ text: '自动推断', on: this.srUnknownCat === '', onTap: () => { this.srUnknownCat = ''; } })
        ForEach(this.categoryKeys(), (c: string) => {
          this.Chip({
            text: this.categoryName(c), on: this.srUnknownCat === c,
            onTap: () => { this.srUnknownCat = c; }
          })
        }, (c: string) => 'uc' + c)
      }
      .width('100%')
      Row({ space: 8 }) {
        this.FormField({
          label: '默认图标（emoji）', value: this.srUnknownIcon, hint: '', placeholder: '留空取归类图标',
          numeric: false, password: false, onChange: (v: string) => { this.srUnknownIcon = v; }
        })
        Text('选图标').fontSize(11).fontColor(this.c.indigo).padding(6)
          .onClick(() => { this.openIconPicker('unknown'); })
      }
      .width('100%')
      this.FormField({
        label: '默认中文名', value: this.srUnknownLabel, hint: '留空显示原始编码', placeholder: '留空显示原始编码',
        numeric: false, password: false, onChange: (v: string) => { this.srUnknownLabel = v; }
      })
      this.Hint('默认 PB 口径')
      Flex({ wrap: FlexWrap.Wrap }) {
        this.Chip({ text: '随归类', on: this.srUnknownPb === '', onTap: () => { this.srUnknownPb = ''; } })
        this.Chip({ text: '配速型', on: this.srUnknownPb === 'pace', onTap: () => { this.srUnknownPb = 'pace'; } })
        this.Chip({ text: '速度型', on: this.srUnknownPb === 'speed', onTap: () => { this.srUnknownPb = 'speed'; } })
        this.Chip({ text: '时长型', on: this.srUnknownPb === 'tss', onTap: () => { this.srUnknownPb = 'tss'; } })
      }
      .width('100%')

      this.CardTitle('3️⃣ 类型显示名 / 图标 / 口径覆盖')
      this.Hint('选择运动类型并填写后点「保存覆盖」；留空项不修改。')
      Flex({ wrap: FlexWrap.Wrap }) {
        ForEach(this.sportKeys(), (k: string) => {
          this.Chip({
            text: this.sportName(k), on: this.srOvType === k,
            onTap: () => { this.srOvType = k; }
          })
        }, (k: string) => 'sov' + k)
      }
      .width('100%')
      Row({ space: 8 }) {
        this.FormField({
          label: '中文名', value: this.srOvLabel, hint: '', placeholder: '留空不改',
          numeric: false, password: false, onChange: (v: string) => { this.srOvLabel = v; }
        })
        Text('图标 ' + this.srOvIcon).fontSize(11).fontColor(this.c.indigo).padding(6)
          .onClick(() => { this.openIconPicker('ov'); })
      }
      .width('100%')
      this.Hint('归类（留空不改）')
      Flex({ wrap: FlexWrap.Wrap }) {
        this.Chip({ text: '不改', on: this.srOvCat === '', onTap: () => { this.srOvCat = ''; } })
        ForEach(this.categoryKeys(), (c: string) => {
          this.Chip({
            text: this.categoryName(c), on: this.srOvCat === c,
            onTap: () => { this.srOvCat = c; }
          })
        }, (c: string) => 'oc' + c)
      }
      .width('100%')
      this.Hint('PB 口径（留空不改）')
      Flex({ wrap: FlexWrap.Wrap }) {
        this.Chip({ text: '不改', on: this.srOvPb === '', onTap: () => { this.srOvPb = ''; } })
        this.Chip({ text: '配速型', on: this.srOvPb === 'pace', onTap: () => { this.srOvPb = 'pace'; } })
        this.Chip({ text: '速度型', on: this.srOvPb === 'speed', onTap: () => { this.srOvPb = 'speed'; } })
        this.Chip({ text: '时长型', on: this.srOvPb === 'tss', onTap: () => { this.srOvPb = 'tss'; } })
      }
      .width('100%')
      Button('＋ 保存覆盖').height(36).width('100%').fontSize(12)
        .backgroundColor(this.c.card2).fontColor(this.c.ink).margin({ bottom: 8 })
        .onClick(() => { void this.addOverride(); })
      if (this.overrideRows().length === 0) {
        this.Hint('未设置类型覆盖。')
      }
      ForEach(this.overrideRows(), (r: OverrideRow) => {
        Row({ space: 8 }) {
          Text(r.name).fontSize(12).fontWeight(FontWeight.Bold).fontColor(this.c.ink).width(80)
          Text(r.primary).fontSize(10.5).fontColor(this.c.ink3).layoutWeight(1)
          Text('✕').fontSize(13).fontColor(this.c.red).padding(5)
            .onClick(() => { void this.removeOverride(r.type); })
        }
        .width('100%').padding(9).backgroundColor(this.c.card2).borderRadius(9).margin({ bottom: 5 })
      }, (r: OverrideRow) => r.type)

      this.CardTitle('4️⃣ 归类元信息')
      this.Hint('归类')
      Flex({ wrap: FlexWrap.Wrap }) {
        ForEach(this.categoryKeys(), (c: string) => {
          this.Chip({
            text: this.categoryName(c), on: this.srCatSel === c,
            onTap: () => { this.selectCat(c); }
          })
        }, (c: string) => 'sc' + c)
      }
      .width('100%')
      Row({ space: 8 }) {
        this.FormField({
          label: '显示名', value: this.srCatLabel, hint: '', placeholder: '如：跑步',
          numeric: false, password: false, onChange: (v: string) => { this.srCatLabel = v; }
        })
        Text('图标 ' + this.srCatIcon).fontSize(11).fontColor(this.c.indigo).padding(6)
          .onClick(() => { this.openIconPicker('cat'); })
      }
      .width('100%')
      this.FormField({
        label: '场次文案', value: this.srCatPhrase, hint: '', placeholder: '如：跑过的场次',
        numeric: false, password: false, onChange: (v: string) => { this.srCatPhrase = v; }
      })
      Button('＋ 保存归类覆盖').height(36).width('100%').fontSize(12)
        .backgroundColor(this.c.card2).fontColor(this.c.ink).margin({ bottom: 8 })
        .onClick(() => { void this.saveCatOverride(); })
      ForEach(this.catOverrideRows(), (r: CatRow) => {
        Row({ space: 8 }) {
          Text(r.name).fontSize(12).fontWeight(FontWeight.Bold).fontColor(this.c.ink).width(70)
          Text(r.bits).fontSize(10.5).fontColor(this.c.ink3).layoutWeight(1)
          Text('✕').fontSize(13).fontColor(this.c.red).padding(5)
            .onClick(() => { void this.removeCatOverride(r.key); })
        }
        .width('100%').padding(9).backgroundColor(this.c.card2).borderRadius(9).margin({ bottom: 5 })
      }, (r: CatRow) => r.key)

      this.CardTitle('5️⃣ 全站可见运动类型')
      this.Hint('全选＝不限制；与个人设置取交集。')
      Flex({ wrap: FlexWrap.Wrap }) {
        ForEach(this.sportKeys(), (k: string) => {
          this.Chip({
            text: this.sportName(k), on: this.srGlobalSports[k] === true,
            onTap: () => { this.toggleGlobalSport(k); }
          })
        }, (k: string) => 'gs' + k)
      }
      .width('100%')

      this.CardTitle('6️⃣ 统计口径全局默认')
      this.Hint('留空＝沿用个人设置；开启锁定后个人无法修改已接管的项。')
      this.ToggleRow({
        label: '锁定个人口径设置', desc: '开启后用户在个人设置里无法修改已接管的口径项',
        on: this.srLockUser, onChange: (v: boolean) => { this.srLockUser = v; }
      })
      this.Hint('装备排名规则')
      Flex({ wrap: FlexWrap.Wrap }) {
        this.Chip({ text: '不接管', on: this.srGearRank === '', onTap: () => { this.srGearRank = ''; } })
        ForEach(['pb', 'speed', 'km', 'sessions', 'races', 'latest'], (g: string) => {
          this.Chip({
            text: this.gearRankName(g), on: this.srGearRank === g,
            onTap: () => { this.srGearRank = g; }
          })
        }, (g: string) => 'gr' + g)
      }
      .width('100%')
      this.Hint('全部视图装备范围')
      Flex({ wrap: FlexWrap.Wrap }) {
        this.Chip({ text: '不接管', on: this.srGearScope === '', onTap: () => { this.srGearScope = ''; } })
        this.Chip({ text: '全部装备', on: this.srGearScope === 'all', onTap: () => { this.srGearScope = 'all'; } })
        ForEach(this.categoryKeys(), (c: string) => {
          this.Chip({
            text: this.categoryName(c), on: this.srGearScope === c,
            onTap: () => { this.srGearScope = c; }
          })
        }, (c: string) => 'gsco' + c)
      }
      .width('100%')
      this.Hint('全部视图装备排序')
      Flex({ wrap: FlexWrap.Wrap }) {
        this.Chip({ text: '不接管', on: this.srGearOrder === '', onTap: () => { this.srGearOrder = ''; } })
        this.Chip({ text: '最新购买', on: this.srGearOrder === 'purchased_desc', onTap: () => { this.srGearOrder = 'purchased_desc'; } })
        this.Chip({ text: '最早购买', on: this.srGearOrder === 'purchased_asc', onTap: () => { this.srGearOrder = 'purchased_asc'; } })
        this.Chip({ text: '最近使用', on: this.srGearOrder === 'last_used_desc', onTap: () => { this.srGearOrder = 'last_used_desc'; } })
      }
      .width('100%')
      this.Hint('PB 计算规则（勾选即接管该口径）')
      ForEach(PB_KINDS, (kd: PbKindDef) => {
        Column({ space: 4 }) {
          Row({ space: 6 }) {
            Text((this.pbOn(kd.k) ? '✓ ' : '') + kd.label).fontSize(12).fontWeight(FontWeight.Bold)
              .fontColor(this.pbOn(kd.k) ? this.c.indigo : this.c.ink)
            Text('不勾选＝不接管').fontSize(10).fontColor(this.c.ink3)
          }
          .width('100%').onClick(() => { this.togglePbOn(kd.k); })
          Text('主指标').fontSize(10).fontColor(this.c.ink3).width('100%')
          Flex({ wrap: FlexWrap.Wrap }) {
            ForEach(PB_METRIC_KEYS[kd.k], (m: string) => {
              this.Chip({
                text: PB_METRIC_NAME[m], on: this.pbCell(kd.k, 'primary') === m,
                onTap: () => { this.setPbField(kd.k, 'primary', m); }
              })
            }, (m: string) => 'srp' + kd.k + m)
          }
          .width('100%')
          Text('次指标').fontSize(10).fontColor(this.c.ink3).width('100%')
          Flex({ wrap: FlexWrap.Wrap }) {
            ForEach(PB_METRIC_KEYS[kd.k], (m: string) => {
              this.Chip({
                text: PB_METRIC_NAME[m], on: this.pbCell(kd.k, 'secondary') === m,
                onTap: () => { this.setPbField(kd.k, 'secondary', m); }
              })
            }, (m: string) => 'srs' + kd.k + m)
          }
          .width('100%')
        }
        .width('100%').padding(9).backgroundColor(this.c.card2).borderRadius(10).margin({ bottom: 7 })
      }, (kd: PbKindDef) => kd.k)

      this.CardTitle('7️⃣ AI 功能总开关')
      this.ToggleRow({
        label: '允许全站使用 AI 分析功能', desc: '开启后已自行配置 API Key 的账号即可使用 AI 解读（默认关闭）',
        on: this.srAiOn, onChange: (v: boolean) => { this.srAiOn = v; }
      })
      this.ToggleRow({
        label: '允许全站使用图片识别（证书 OCR）', desc: '与 AI 分析完全独立；开启后用户端才显示图片识别配置',
        on: this.srVisionOn, onChange: (v: boolean) => { this.srVisionOn = v; }
      })

      this.CardTitle('8️⃣ 通知推送总闸')
      this.ToggleRow({
        label: '允许全站使用通知推送', desc: '默认关闭；开启后用户才能自行启用推送',
        on: this.srNotifyOn, onChange: (v: boolean) => { this.srNotifyOn = v; }
      })
      this.ToggleRow({
        label: '允许用户自定义推送模板', desc: '关闭后用户只能使用内置默认模板',
        on: this.srNotifyAllowTpl, onChange: (v: boolean) => { this.srNotifyAllowTpl = v; }
      })
      this.FormField({
        label: '每用户每小时推送条数上限', value: this.srNotifyCap, hint: '', placeholder: '30',
        numeric: true, password: false, onChange: (v: string) => { this.srNotifyCap = v; }
      })
      this.ToggleRow({
        label: '启用免打扰（紧急告警除外）', desc: '',
        on: this.srNotifyQuiet, onChange: (v: boolean) => { this.srNotifyQuiet = v; }
      })
      Row({ space: 8 }) {
        this.FormField({
          label: '免打扰开始（时:分）', value: this.srNotifyQuietFrom, hint: '', placeholder: '22:00',
          numeric: false, password: false, onChange: (v: string) => { this.srNotifyQuietFrom = v; }
        })
        this.FormField({
          label: '免打扰结束（时:分）', value: this.srNotifyQuietTo, hint: '', placeholder: '08:00',
          numeric: false, password: false, onChange: (v: string) => { this.srNotifyQuietTo = v; }
        })
      }
      .width('100%')

      this.CardTitle('9️⃣ 会话续接提示词')
      this.Hint('新会话没有历史上下文时，查看并复制一段续接提示词，粘贴到新会话第一条发送即可。')
      Button('📋 查看并复制续接提示词').height(38).width('100%').fontSize(12)
        .backgroundColor(this.c.card2).fontColor(this.c.ink)
        .onClick(() => { void this.openHandoff(); })

      Row({ space: 8 }) {
        Button('💾 保存全局规则').height(42).layoutWeight(1.4).fontSize(13)
          .backgroundColor(this.c.indigo).fontColor('#FFFFFF')
          .onClick(() => { void this.saveSysRules(false); })
        Button('↩️ 恢复默认').height(42).layoutWeight(1).fontSize(13)
          .backgroundColor(this.c.card2).fontColor(this.c.ink)
          .onClick(() => { void this.resetSysRules(); })
      }
      .width('100%').margin({ top: 12 })
    }
    .width('100%')
  }

  @Builder
  UsersTab() {
    Column() {
      this.CardTitle('👥 用户管理（仅主管理员）')
      this.Hint('每个账号数据完全隔离，互不可见。')
      this.FormField({
        label: '新用户名（2~32 字符）', value: this.newUsername, hint: '', placeholder: '2~32 字符',
        numeric: false, password: false, onChange: (v: string) => { this.newUsername = v; }
      })
      this.FormField({
        label: '初始密码（至少 4 位）', value: this.newPassword, hint: '', placeholder: '至少 4 位',
        numeric: false, password: true, onChange: (v: string) => { this.newPassword = v; }
      })
      Button('➕ 创建用户').height(40).width('100%').fontSize(13)
        .backgroundColor(this.c.indigo).fontColor('#FFFFFF')
        .onClick(() => { void this.createUser(); })

      this.CardTitle('📋 已有账号（' + String(this.users.length) + ' 个）')
      ForEach(this.users, (u: JsonObj) => {
        Row({ space: 6 }) {
          Text(getStr(u, 'username') + (getStr(u, 'uid') === SessionStore.getUser().uid ? '（你）' : ''))
            .fontSize(12.5).fontWeight(FontWeight.Bold).fontColor(this.c.ink).layoutWeight(1)
            .maxLines(1).textOverflow({ overflow: TextOverflow.Ellipsis })
          Text(getBool(u, 'is_admin') ? '主管理员' : '普通用户').fontSize(9.5)
            .fontColor(getBool(u, 'is_admin') ? this.c.indigo : this.c.ink3)
            .backgroundColor(this.c.bg).padding({ left: 5, right: 5, top: 2, bottom: 2 }).borderRadius(6)
          Text('重置密码').fontSize(10.5).fontColor(this.c.indigo).padding(4)
            .onClick(() => { this.openResetPw(u); })
          if (!getBool(u, 'is_admin')) {
            Text('删除').fontSize(10.5).fontColor(this.c.red).padding(4)
              .onClick(() => { this.confirmDeleteUser(getStr(u, 'uid'), getStr(u, 'username')); })
          }
        }
        .width('100%').padding(9).backgroundColor(this.c.card2).borderRadius(9).margin({ bottom: 5 })
      }, (u: JsonObj) => getStr(u, 'uid'))
    }
    .width('100%')
  }

  @Builder
  ModalBox() {
    Column() {
      Column({ space: 8 }) {
        Row() {
          Text(this.modalTitle).fontSize(15).fontWeight(FontWeight.Bold).fontColor(this.c.ink)
          Blank()
          Text('✕').fontSize(15).fontColor(this.c.ink3).padding(4)
            .onClick(() => { this.modalKind = ''; })
        }
        .width('100%')
        if (this.modalMsg.length > 0) {
          Text(this.modalMsg).fontSize(11.5).fontColor(this.c.ink2).lineHeight(18).width('100%')
        }
        if (this.modalKind === 'icon') {
          Flex({ wrap: FlexWrap.Wrap }) {
            ForEach(ICON_CHOICES, (ico: string) => {
              Text(ico).fontSize(22).padding(7).backgroundColor(this.c.card2).borderRadius(9).margin({ right: 5, bottom: 5 })
                .onClick(() => { this.pickIcon(ico); })
            }, (ico: string) => ico)
          }
          .width('100%')
        } else if (this.modalKind === 'handoff') {
          Scroll() {
            Text(this.handoffText).fontSize(11).fontColor(this.c.ink).lineHeight(17).copyOption(CopyOptions.LocalDevice)
              .width('100%')
          }
          .height(240).width('100%').padding(8).backgroundColor(this.c.card2).borderRadius(9)
          Button('📋 复制提示词').height(38).width('100%').fontSize(13)
            .backgroundColor(this.c.indigo).fontColor('#FFFFFF')
            .onClick(() => { void this.copyHandoff(); })
        } else if (this.modalKind === 'confirm') {
          Row({ space: 8 }) {
            Button('取消').height(38).layoutWeight(1).fontSize(13)
              .backgroundColor(this.c.card2).fontColor(this.c.ink)
              .onClick(() => { this.modalKind = ''; })
            Button('确定').height(38).layoutWeight(1).fontSize(13)
              .backgroundColor(this.c.red).fontColor('#FFFFFF')
              .onClick(() => { void this.runConfirm(); })
          }
          .width('100%')
        } else {
          TextInput({ text: this.modalInput, placeholder: '请输入' })
            .height(40).fontSize(13).backgroundColor(this.c.bg).borderRadius(9).width('100%')
            .type(this.modalKind === 'userPw' ? InputType.Password : InputType.Normal)
            .onChange((v: string) => { this.modalInput = v; })
          Row({ space: 8 }) {
            Button('取消').height(38).layoutWeight(1).fontSize(13)
              .backgroundColor(this.c.card2).fontColor(this.c.ink)
              .onClick(() => { this.modalKind = ''; })
            Button('确定').height(38).layoutWeight(1).fontSize(13)
              .backgroundColor(this.c.indigo).fontColor('#FFFFFF')
              .onClick(() => {
                if (this.modalKind === 'navRename') {
                  this.applyNavRename();
                } else if (this.modalKind === 'userPw') {
                  void this.applyResetPw();
                }
              })
          }
          .width('100%')
        }
      }
      .width('88%')
      .padding(16)
      .backgroundColor(this.c.card)
      .borderRadius(16)
    }
    .width('100%').height('100%').backgroundColor('#99000000')
    .justifyContent(FlexAlign.Center)
    .alignItems(HorizontalAlign.Center)
  }

  private gearRankName(g: string): string {
    if (g === 'pb') {
      return '综合成绩最优';
    }
    if (g === 'speed') {
      return '平均速度最快';
    }
    if (g === 'km') {
      return '累计里程最长';
    }
    if (g === 'sessions') {
      return '使用次数最多';
    }
    if (g === 'races') {
      return '赛事次数最多';
    }
    return '最新购买';
  }

  private setPbRule(kind: string, slot: string, m: string): void {
    if (this.lockPb) {
      this.tip('PB 规则已由主管理员全局锁定');
      return;
    }
    const next: JsonObj = cloneObj(this.pbRules);
    const cell: JsonObj = cloneObj(getObj(next, kind));
    const other: string = slot === 'primary' ? 'secondary' : 'primary';
    let otherVal: string = getStr(cell, other, PB_DEFAULT[kind].secondary);
    if (slot === 'primary') {
      cell['primary'] = m;
      if (otherVal === m) {
        const opts: Array<string> = PB_METRIC_KEYS[kind];
        for (let i = 0; i < opts.length; i++) {
          if (opts[i] !== m) {
            otherVal = opts[i];
            break;
          }
        }
      }
      cell['secondary'] = otherVal;
    } else {
      if (m === getStr(cell, 'primary', PB_DEFAULT[kind].primary)) {
        return;
      }
      cell['secondary'] = m;
    }
    next[kind] = cell;
    this.pbRules = next;
  }

  private pickPbOvKind(k: string): void {
    const kind: string = this.sportKindOf(k);
    this.pbOvPrimary = PB_DEFAULT[kind].primary;
    this.pbOvSecondary = PB_DEFAULT[kind].secondary;
  }

  private pickPbSecondaryOther(): void {
    const opts: Array<string> = PB_METRIC_KEYS[this.sportKindOf(this.pbOvType)];
    for (let i = 0; i < opts.length; i++) {
      if (opts[i] !== this.pbOvPrimary) {
        this.pbOvSecondary = opts[i];
        return;
      }
    }
  }

  build() {
    Stack() {
      Column() {
        Row({ space: 8 }) {
          Text('⚙️ 后台设置').fontSize(16).fontWeight(FontWeight.Bold).fontColor(this.c.ink)
          Blank()
          Text(SessionStore.getUser().username + (this.isAdmin ? ' · 主管理员' : '')).fontSize(11).fontColor(this.c.ink2)
        }
        .width('100%').padding({ left: 14, right: 14, top: 10, bottom: 6 })

        Scroll() {
          Row({ space: 6 }) {
            ForEach(this.groupNames(), (g: string, i: number) => {
              Text(g).fontSize(11.5)
                .fontColor(this.groupIdx === i ? '#FFFFFF' : this.c.indigo)
                .backgroundColor(this.groupIdx === i ? this.c.indigo : this.c.indigoSoft)
                .padding({ left: 11, right: 11, top: 7, bottom: 7 }).borderRadius(99)
                .onClick(() => { this.groupIdx = i; })
            }, (g: string) => g)
          }
          .padding({ left: 12, right: 12, top: 2, bottom: 6 })
        }
        .scrollable(ScrollDirection.Horizontal)
        .scrollBar(BarState.Off)
        .width('100%')

        if (this.toast.length > 0) {
          Text(this.toast).fontSize(11.5).fontColor('#FFFFFF').backgroundColor('#CC1E1B4B')
            .padding({ left: 12, right: 12, top: 7, bottom: 7 }).borderRadius(9)
            .width('92%').margin({ bottom: 5 }).maxLines(2)
            .onClick(() => { this.toast = ''; })
        }

        Scroll() {
          Column() {
            if (!this.loaded) {
              StateBox({ c: this.c, text: '正在加载配置…', loading: true })
            } else {
              if (this.groupIdx === 0) {
                this.AccountTab()
              } else if (this.groupIdx === 1) {
                this.AppearanceTab()
              } else if (this.groupIdx === 2) {
                this.StatsTab()
              } else if (this.groupIdx === 3) {
                this.AiTab()
              } else if (this.groupIdx === 4) {
                this.NotifyTab()
              } else if (this.isAdmin && this.groupIdx === 5) {
                this.RulesTab()
              } else if (this.isAdmin && this.groupIdx === 6) {
                this.UsersTab()
              }
            }
          }
          .width('100%')
          .padding({ left: 12, right: 12, top: 10, bottom: 30 })
          .backgroundColor(this.c.card)
          .borderRadius(16)
          .margin({ left: 10, right: 10 })
        }
        .width('100%')
        .layoutWeight(1)
      }
      .width('100%').height('100%').backgroundColor(this.c.bg)

      if (this.modalKind.length > 0) {
        this.ModalBox()
      }
    }
    .width('100%').height('100%')
  }
}
