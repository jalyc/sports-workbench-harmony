/**
 * 数据同步页：按网页版 view-sync 的 DOM 结构与交互 1:1 复刻。
 * 结构：标题 → 拉取数据面板(4 个 sync-btn + 结果行) → key 校验门 → 个人信息(只读折叠)
 *      → 运动参数设置(逐项写回) → 连接信息 + 同步说明。
 */
import { PaletteColors, SPORT_ICON } from '../common/Constants';
import { JsonObj, getStr, getNum, getBool, getObj, getArr, getStrArr } from '../common/JsonUtil';
import { Dashboard } from '../data/Models';
import { DataRepository } from '../data/DataRepository';
import { ApiClient } from '../data/ApiClient';

interface SyncBtnParams {
  c: PaletteColors;
  icon: string;
  title: string;
  desc: string;
  syncing: boolean;
  onTap: () => void;
}

@Builder
function SyncBtn(p: SyncBtnParams) {
  Row({ space: 8 }) {
    Text(p.syncing ? '⏳' : p.icon).fontSize(18)
    Column({ space: 2 }) {
      Text(p.title).fontSize(13).fontWeight(FontWeight.Bold).fontColor(p.c.ink)
      Text(p.desc).fontSize(10.5).fontColor(p.c.ink3)
    }
    .alignItems(HorizontalAlign.Start)
    .layoutWeight(1)
  }
  .width('100%')
  .padding({ left: 20, right: 20, top: 12, bottom: 12 })
  .backgroundColor(p.c.card2)
  .borderRadius(999)
  .border({ width: 1, color: p.c.line })
  .alignItems(VerticalAlign.Center)
  .opacity(p.syncing ? 0.6 : 1)
  .onClick(() => { if (!p.syncing) { p.onTap(); } })
}

interface SportFieldDef {
  key: string;
  label: string;
  kind: string;
  unit: string;
}

interface DetailHeadParams {
  c: PaletteColors;
  title: string;
  sub: string;
  open: boolean;
  onTap: () => void;
}

interface ConnRowParams {
  icon: string;
  label: string;
  value: string;
}

interface SportRowParams {
  c: PaletteColors;
  f: SportFieldDef;
  display: string;
  hasValue: boolean;
  onTap: () => void;
}

const SPORT_FIELD_DEFS: Array<SportFieldDef> = [
  { key: 'warmup_time', label: '热身时间', kind: 'converted', unit: '分钟' },
  { key: 'cooldown_time', label: '冷却时间', kind: 'converted', unit: '分钟' },
  { key: 'default_gear_id', label: '默认装备', kind: 'str', unit: '' },
  { key: 'ftp', label: 'FTP 功能阈值功率', kind: 'num', unit: 'w' },
  { key: 'lthr', label: '阈值心率 LTHR', kind: 'num', unit: 'bpm' },
  { key: 'max_hr', label: '最大心率', kind: 'num', unit: 'bpm' },
  { key: 'hrrc_min_percent', label: 'HRRc 最小 HR', kind: 'converted', unit: 'HR' },
  { key: 'threshold_pace', label: '阈值配速', kind: 'converted', unit: '' },
  { key: 'pace_units', label: '配速单位', kind: 'str', unit: '' },
  { key: 'show_pauses', label: '忽略短暂暂停', kind: 'num', unit: '秒' },
  { key: 'load_order', label: '训练负荷优先级', kind: 'str', unit: '' },
  { key: 'tiz_order', label: '区间内时间优先级', kind: 'str', unit: '' },
  { key: 'workout_order', label: '训练课程优先级', kind: 'str', unit: '' },
  { key: 'interval_display', label: '分段显示优先级', kind: 'str', unit: '' },
  { key: 'ignore_velocity', label: '忽略速度', kind: 'bool', unit: '' },
  { key: 'update_activity_name_from_workout', label: '活动名称', kind: 'bool', unit: '' },
  { key: 'cho_used_calc', label: '碳水消耗计算', kind: 'str', unit: '' },
  { key: 'gap_model', label: 'GAP 坡度配速模型', kind: 'str', unit: '' },
  { key: 'elevation_correction', label: '爬升修正', kind: 'str', unit: '' },
  { key: 'pace_load_type', label: '配速训练负荷', kind: 'str', unit: '' },
  { key: 'hr_load_type', label: '心率训练负荷', kind: 'str', unit: '' },
  { key: 'default_workout_time', label: '锻炼开始时间', kind: 'num', unit: '秒' },
  { key: 'indoor_ftp', label: '室内 FTP', kind: 'num', unit: 'w' },
  { key: 'w_prime', label: "W' 无氧功", kind: 'num', unit: 'J' },
  { key: 'p_max', label: 'Pmax 最大功率', kind: 'num', unit: 'w' },
  { key: 'sweet_spot_min', label: '甜区下限', kind: 'num', unit: '%' },
  { key: 'sweet_spot_max', label: '甜区上限', kind: 'num', unit: '%' },
  { key: 'power_spike_threshold', label: '功率尖峰阈值', kind: 'num', unit: '%' },
  { key: 'ftp_est_min_secs', label: 'eFTP 最小持续时间', kind: 'num', unit: '秒' },
  { key: 'p30s_exponent', label: '30s 功率指数', kind: 'num', unit: '' },
  { key: 'use_laps_for_power_intervals', label: '用计圈作分段', kind: 'bool', unit: '' },
  { key: 'keep_all_laps_for_power_intervals', label: '保留所有计圈', kind: 'bool', unit: '' },
  { key: 'power_intervals_start_locked', label: '锁定新活动的区间', kind: 'bool', unit: '' }
];

interface ProfileRow {
  label: string;
  value: string;
}

@Component
export struct SyncView {
  @Prop c: PaletteColors;
  @Watch('onVersion')
  @Prop version: number = 0;
  onReload: () => void = () => {};
  onLogout: () => void = () => {};

  @State dash: Dashboard | undefined = undefined;
  @State keyState: number = 0; // 0 未知 1 就绪 2 未配置
  @State profile: JsonObj = {} as JsonObj;
  @State sports: Array<JsonObj> = [];
  @State profileOpen: boolean = false;
  @State settingsOpen: boolean = false;
  @State sportIdx: number = 0;
  @State syncingKey: string = '';
  @State syncResult: string = '';
  @State toast: string = '';
  @State editShow: boolean = false;
  @State editSportId: string = '';
  @State editField: string = '';
  @State editLabel: string = '';
  @State editValue: string = '';
  @State editSaving: boolean = false;

  aboutToAppear(): void {
    this.onVersion();
    void this.initLoad();
  }

  private onVersion(): void {
    this.dash = DataRepository.getInstance().getDashboard();
  }

  private async initLoad(): Promise<void> {
    try {
      await this.loadSettings(false);
    } catch (e) {
      this.keyState = 2;
    }
  }

  /** 读取 /api/health 判定 key 是否有效，再拉 /api/settings */
  private async loadSettings(force: boolean): Promise<boolean> {
    const h: JsonObj = await ApiClient.getInstance().get('/api/health');
    const hasKey: boolean = getBool(h, 'has_key', false);
    const valid: boolean = getBool(h, 'key_valid', true);
    if (!hasKey || !valid) {
      this.keyState = 2;
      return false;
    }
    this.keyState = 1;
    const path: string = force ? ('/api/settings?t=' + String(Date.now())) : '/api/settings';
    const j: JsonObj = await ApiClient.getInstance().get(path);
    this.profile = getObj(j, 'profile');
    this.sports = getArr(j, 'sports');
    if (this.sportIdx >= this.sports.length) {
      this.sportIdx = 0;
    }
    return true;
  }

  private async refreshData(): Promise<string> {
    const repo: DataRepository = DataRepository.getInstance();
    await repo.refresh();
    this.dash = repo.getDashboard();
    const d: Dashboard | undefined = this.dash;
    if (d === undefined) {
      return '';
    }
    return '✓ 同步成功 · ' + d.generated + ' · 活动 ' + String(d.activities.length) +
      ' 条 · 日历 ' + String(d.events.length) + ' 条 · CTL ' + String(d.loadLatest.ctl) +
      ' / TSB ' + String(d.loadLatest.tsb);
  }

  private async syncAll(): Promise<void> {
    this.syncingKey = 'all';
    this.toast = '';
    let parts: Array<string> = [];
    try {
      const base: string = await this.refreshData();
      if (base.length > 0) {
        parts.push(base);
      }
      this.toast = '✅ 已从 intervals.icu 同步最新数据';
    } catch (e) {
      this.toast = '同步失败：' + (e instanceof Error ? e.message : '未知错误');
    }
    try {
      if (await this.loadSettings(true)) {
        parts.push('参数 ' + String(this.sports.length) + ' 组');
      }
    } catch (e) {
    }
    try {
      const gears: Array<JsonObj> = await DataRepository.getInstance().loadGears();
      parts.push('装备 ' + String(gears.length) + ' 件');
    } catch (e) {
    }
    this.syncResult = parts.join(' · ');
    this.syncingKey = '';
    this.onReload();
  }

  private async syncDataOnly(): Promise<void> {
    this.syncingKey = 'data';
    try {
      const base: string = await this.refreshData();
      this.syncResult = base;
      this.toast = '✅ 已从 intervals.icu 同步最新数据';
      this.onReload();
    } catch (e) {
      this.toast = '同步失败：' + (e instanceof Error ? e.message : '未知错误');
    } finally {
      this.syncingKey = '';
    }
  }

  private async syncSettings(): Promise<void> {
    this.syncingKey = 'settings';
    try {
      if (!(await this.loadSettings(true))) {
        throw new Error('请先配置有效的 intervals.icu API Key');
      }
      this.toast = '✅ 已从 intervals.icu 同步最新设置参数';
      this.syncResult = '✓ 参数同步成功 · 已刷新个人信息与 ' + String(this.sports.length) + ' 组运动参数';
    } catch (e) {
      this.toast = '参数同步失败：' + (e instanceof Error ? e.message : '未知错误');
    } finally {
      this.syncingKey = '';
    }
  }

  // ---------- 个人信息（只读） ----------
  private sexLabel(v: string): string {
    if (v === 'M') {
      return '男';
    }
    if (v === 'F') {
      return '女';
    }
    return '不公开';
  }

  private profileRows(): Array<ProfileRow> {
    const p: JsonObj = this.profile;
    const rows: Array<ProfileRow> = [];
    const push = (label: string, value: string): void => {
      rows.push({ label: label, value: value.length > 0 ? value : '--' });
    };
    push('姓名', getStr(p, 'name', ''));
    push('性别', this.sexLabel(getStr(p, 'sex', '')));
    push('生日', getStr(p, 'birthday', ''));
    push('城市', getStr(p, 'city', ''));
    push('州 / 省', getStr(p, 'state', ''));
    push('国家', getStr(p, 'country', ''));
    push('电子邮箱', getStr(p, 'email', ''));
    const wObj: Object | undefined = p['weight'];
    push('体重', (wObj === undefined || wObj === null) ? '' : (fmtWeight(getNum(p, 'weight')) + ' kg'));
    const hObj: Object | undefined = p['height'];
    const hv: number = getNum(p, 'height');
    push('身高', (hObj === undefined || hObj === null || hv <= 0) ? '' : (String(Math.round(hv * 100)) + ' cm'));
    const rh: Object | undefined = p['resting_hr'];
    push('静息心率', (rh === undefined || rh === null) ? '' : (fmtWeight(getNum(p, 'resting_hr')) + ' bpm'));
    push('时区', getStr(p, 'timezone', ''));
    push('语言', getStr(p, 'locale', ''));
    const mp: string = getStr(p, 'measurement_preference', '');
    push('距离单位', mp === 'meters' ? 'km 公里' : (mp === 'miles' ? 'mi 英里' : mp));
    const fh: Object | undefined = p['fahrenheit'];
    push('温度单位', fh === undefined || fh === null ? '' : (getBool(p, 'fahrenheit', false) ? '华氏度 ℉' : '摄氏度 ℃'));
    push('日期格式', getStr(p, 'date_format', ''));
    push('时间格式', getStr(p, 'time_format', ''));
    push('能见度', getStr(p, 'visibility', ''));
    return rows;
  }

  // ---------- 运动参数 ----------
  private sportName(sp: JsonObj): string {
    const types: Array<string> = getStrArr(sp, 'types');
    const t: string = types.length > 0 ? types[0] : 'Other';
    const map: Record<string, string> = {
      'Run': '跑步', 'Ride': '骑行', 'Swim': '游泳', 'Workout': '力量训练',
      'Walk': '步行', 'Hike': '徒步', 'Other': '其他'
    };
    const lb: string | undefined = map[t];
    return (SPORT_ICON[t] ?? '⚙️') + ' ' + (lb === undefined ? t : lb);
  }

  private curSport(): JsonObj {
    if (this.sports.length === 0) {
      return {} as JsonObj;
    }
    if (this.sportIdx < 0 || this.sportIdx >= this.sports.length) {
      return this.sports[0];
    }
    return this.sports[this.sportIdx];
  }

  private fieldValue(sp: JsonObj, f: SportFieldDef): string {
    if (f.kind === 'converted') {
      const vw: JsonObj = getObj(getObj(sp, '_views'), f.key);
      const v: string = getStr(vw, 'value', '');
      return v.length > 0 ? v : '--';
    }
    const raw: Object | undefined = sp[f.key];
    if (raw === undefined || raw === null) {
      return '--';
    }
    if (f.kind === 'bool') {
      return (raw === true || String(raw) === 'true') ? '是' : '否';
    }
    return String(raw);
  }

  private fieldUnit(sp: JsonObj, f: SportFieldDef): string {
    if (f.kind === 'converted') {
      const vw: JsonObj = getObj(getObj(sp, '_views'), f.key);
      return getStr(vw, 'unit', f.unit);
    }
    return f.unit;
  }

  private openEdit(sp: JsonObj, f: SportFieldDef): void {
    const rawVal: string = this.fieldValue(sp, f);
    this.editSportId = getStr(sp, 'id', '');
    this.editField = f.key;
    this.editLabel = f.label;
    if (f.kind === 'bool') {
      const cur: Object | undefined = sp[f.key];
      this.editValue = (cur === true || String(cur) === 'true') ? 'true' : 'false';
    } else {
      this.editValue = rawVal === '--' ? '' : rawVal;
    }
    this.editShow = true;
  }

  private closeEdit(): void {
    this.editShow = false;
  }

  private async saveEdit(): Promise<void> {
    if (this.editSaving) {
      return;
    }
    this.editSaving = true;
    try {
      const body: JsonObj = {
        'id': this.editSportId, 'field': this.editField, 'value': this.editValue.trim()
      };
      await ApiClient.getInstance().put('/api/settings/sport', body);
      this.toast = '✅ 已写回「' + this.editLabel + '」';
      this.editShow = false;
      await this.loadSettings(true);
    } catch (e) {
      this.toast = '写入失败：' + (e instanceof Error ? e.message : '未知错误');
    } finally {
      this.editSaving = false;
    }
  }

  // ---------- 构建 ----------
  @Builder
  DetailHead(p: DetailHeadParams) {
    Row({ space: 8 }) {
      Text(p.open ? '▾' : '▸').fontSize(14).fontColor(p.c.indigo)
      Text(p.title).fontSize(15).fontWeight(FontWeight.Bolder).fontColor(p.c.ink)
      Blank()
      Text(p.sub).fontSize(11).fontWeight(FontWeight.Bold).fontColor(p.c.ink2)
        .backgroundColor(p.c.card2).borderRadius(999)
        .border({ width: 1, color: p.c.line })
        .padding({ left: 11, right: 11, top: 4, bottom: 4 })
    }
    .width('100%')
    .padding({ left: 2, right: 2, top: 16, bottom: 16 })
    .alignItems(VerticalAlign.Center)
    .onClick(() => { p.onTap(); })
  }

  @Builder
  ConnRow(p: ConnRowParams) {
    Row({ space: 4 }) {
      Text(p.icon + ' ' + p.label + '：').fontSize(12.5).fontColor(this.c.ink2)
      Text(p.value).fontSize(12.5).fontWeight(FontWeight.Bold).fontColor(this.c.ink2)
        .layoutWeight(1)
    }
    .width('100%')
    .padding({ top: 6, bottom: 6 })
  }

  @Builder
  SportRow(p: SportRowParams) {
    Row({ space: 8 }) {
      Column({ space: 2 }) {
        Text(p.f.label).fontSize(12).fontWeight(FontWeight.Bold).fontColor(p.c.ink2)
      }
      .alignItems(HorizontalAlign.Start)
      .layoutWeight(1)
      Text(p.display)
        .fontSize(12.5).fontWeight(FontWeight.Bold)
        .fontColor(p.hasValue ? p.c.indigoDeep : p.c.ink3)
      Text('✎').fontSize(12).fontColor(p.c.indigo)
        .width(26).height(26).textAlign(TextAlign.Center)
        .backgroundColor(p.c.indigoSoft).borderRadius(8)
    }
    .width('100%')
    .padding({ left: 10, right: 10, top: 8, bottom: 8 })
    .backgroundColor(p.c.card2)
    .borderRadius(10)
    .onClick(() => { p.onTap(); })
  }

  private fieldDisplay(sp: JsonObj, f: SportFieldDef): string {
    const v: string = this.fieldValue(sp, f);
    if (v === '--') {
      return '--';
    }
    const u: string = this.fieldUnit(sp, f);
    return u.length > 0 ? (v + ' ' + u) : v;
  }

  build() {
    Stack() {
      Column() {
        Scroll() {
          Column() {
            // 标题区
            Row({ space: 8 }) {
              Circle().width(9).height(9).fill(this.c.indigo)
              Text('数据同步中心').fontSize(16).fontWeight(FontWeight.Bolder).fontColor(this.c.ink)
              Blank()
              Text('连接正常').fontSize(12).fontWeight(FontWeight.Medium).fontColor(this.c.ink3)
            }
            .width('100%')
            .margin({ top: 10, bottom: 13 })
            .alignItems(VerticalAlign.Center)

            // 拉取数据面板
            Column() {
              Row({ space: 8 }) {
                Text('🔄 从 intervals.icu 拉取数据')
                  .fontSize(15).fontWeight(FontWeight.Bolder).fontColor(this.c.ink)
                Blank()
                Text(this.dash !== undefined && this.dash.generated.length > 0 ? ('更新于 ' + this.dash.generated) : '缓存状态')
                  .fontSize(10.5).fontWeight(FontWeight.Bold).fontColor(this.c.ink2)
                  .backgroundColor(this.c.card2).borderRadius(999)
                  .border({ width: 1, color: this.c.line })
                  .padding({ left: 10, right: 10, top: 4, bottom: 4 })
              }
              .width('100%')
              .margin({ bottom: 16 })
              .alignItems(VerticalAlign.Center)

              Column({ space: 10 }) {
                SyncBtn({
                  c: this.c, icon: '⚡', title: '一键同步全部', desc: '活动+体能+日历+信息+装备',
                  syncing: this.syncingKey === 'all', onTap: () => { void this.syncAll(); }
                })
                SyncBtn({
                  c: this.c, icon: '🏃', title: '同步运动活动', desc: '距离/心率/TSS',
                  syncing: this.syncingKey === 'data', onTap: () => { void this.syncDataOnly(); }
                })
                SyncBtn({
                  c: this.c, icon: '💚', title: '同步体能数据', desc: 'RHR/HRV/睡眠',
                  syncing: this.syncingKey === 'data', onTap: () => { void this.syncDataOnly(); }
                })
                SyncBtn({
                  c: this.c, icon: '⚙️', title: '同步信息参数', desc: '个人信息+运动参数',
                  syncing: this.syncingKey === 'settings', onTap: () => { void this.syncSettings(); }
                })
              }
              .width('100%')

              if (this.syncResult.length > 0) {
                Text(this.syncResult).fontSize(12).fontColor(this.c.ink2).lineHeight(19)
                  .width('100%').margin({ top: 14 })
              }
            }
            .width('100%')
            .padding({ left: 20, right: 20, top: 20, bottom: 20 })
            .backgroundColor(this.c.card)
            .borderRadius(26)
            .border({ width: 1, color: this.c.line })
            .alignItems(HorizontalAlign.Start)

            // Key 未配置门
            if (this.keyState === 2) {
              Column({ space: 8 }) {
                Text('🔑 需先连接 intervals.icu')
                  .fontSize(15).fontWeight(FontWeight.Bolder).fontColor(this.c.ink)
                Text('个人信息与运动参数设置需要先正确填写并验证 intervals.icu API Key 后才能读取与写回。请在「后台设置 → intervals.icu 连接配置」中填写有效密钥。')
                  .fontSize(12.5).fontColor(this.c.ink2).lineHeight(23)
              }
              .width('100%')
              .padding({ left: 20, right: 20, top: 20, bottom: 20 })
              .backgroundColor(this.c.card)
              .borderRadius(26)
              .border({ width: 1, color: this.c.line })
              .margin({ top: 16 })
              .alignItems(HorizontalAlign.Start)
            }

            // 个人信息（只读折叠）
            if (this.keyState === 1) {
              Column() {
                this.DetailHead({
                  c: this.c, title: '👤 个人信息', sub: '只读展示', open: this.profileOpen,
                  onTap: () => { this.profileOpen = !this.profileOpen; }
                })
                if (this.profileOpen) {
                  Column({ space: 0 }) {
                    ForEach(this.profileRows(), (r: ProfileRow) => {
                      Row({ space: 8 }) {
                        Text(r.label).fontSize(12).fontColor(this.c.ink2).width(96)
                        Text(r.value).fontSize(12.5).fontWeight(FontWeight.Bold).fontColor(this.c.ink)
                          .layoutWeight(1).textAlign(TextAlign.End)
                      }
                      .width('100%')
                      .padding({ top: 7, bottom: 7 })
                      .border({ width: { bottom: 1 }, color: this.c.line })
                    }, (r: ProfileRow, idx: number) => r.label + String(idx))
                  }
                  .width('100%')
                  .padding({ bottom: 8 })
                }
              }
              .width('100%')
              .padding({ left: 20, right: 20, top: 0, bottom: 0 })
              .backgroundColor(this.c.card)
              .borderRadius(26)
              .border({ width: 1, color: this.c.line })
              .margin({ top: 16 })
            }

            // 运动参数设置
            if (this.keyState === 1) {
              Column() {
                this.DetailHead({
                  c: this.c, title: '⚙️ 运动参数设置', sub: '逐项写回', open: this.settingsOpen,
                  onTap: () => { this.settingsOpen = !this.settingsOpen; }
                })
                if (this.settingsOpen) {
                  if (this.sports.length > 1) {
                    Scroll() {
                      Row({ space: 6 }) {
                        ForEach(this.sports, (sp: JsonObj, idx: number) => {
                          Text(this.sportName(sp))
                            .fontSize(11.5).fontWeight(FontWeight.Bold)
                            .fontColor(this.sportIdx === idx ? '#FFFFFF' : this.c.ink2)
                            .backgroundColor(this.sportIdx === idx ? this.c.indigo : this.c.card2)
                            .border({ width: 1, color: this.sportIdx === idx ? this.c.indigo : this.c.line })
                            .padding({ left: 12, right: 12, top: 6, bottom: 6 })
                            .borderRadius(999)
                            .onClick(() => { this.sportIdx = idx; })
                        }, (sp: JsonObj, idx: number) => getStr(sp, 'id', String(idx)))
                      }
                    }
                    .scrollable(ScrollDirection.Horizontal)
                    .scrollBar(BarState.Off)
                    .width('100%')
                    .margin({ bottom: 10 })
                  }
                  Column({ space: 6 }) {
                    ForEach(SPORT_FIELD_DEFS, (f: SportFieldDef) => {
                      this.SportRow({
                        c: this.c, f: f, display: this.fieldDisplay(this.curSport(), f),
                        hasValue: this.fieldValue(this.curSport(), f) !== '--',
                        onTap: () => { this.openEdit(this.curSport(), f); }
                      })
                    }, (f: SportFieldDef) => f.key)
                  }
                  .width('100%')
                  .padding({ bottom: 12 })
                }
              }
              .width('100%')
              .padding({ left: 20, right: 20, top: 0, bottom: 0 })
              .backgroundColor(this.c.card)
              .borderRadius(26)
              .border({ width: 1, color: this.c.line })
              .margin({ top: 16 })
            }

            // 连接信息
            Column() {
              Row({ space: 8 }) {
                Text('📡 连接信息').fontSize(15).fontWeight(FontWeight.Bolder).fontColor(this.c.ink)
              }
              .width('100%').margin({ bottom: 12 })
              Column() {
                this.ConnRow({
                  icon: '🆔', label: '运动员', value: this.dash !== undefined
                    ? (this.dash.athlete.name + ' (' + this.dash.athlete.id + ')') : '--'
                })
                this.ConnRow({
                  icon: '⚖️', label: '体重', value: this.dash !== undefined && this.dash.athlete.weight > 0
                    ? (fmtWeight(this.dash.athlete.weight) + ' kg') : '--'
                })
                this.ConnRow({
                  icon: '🎯', label: '最大心率', value: this.dash !== undefined && this.dash.athlete.maxHr > 0
                    ? (String(this.dash.athlete.maxHr) + ' bpm') : '--'
                })
                this.ConnRow({
                  icon: '🌐', label: '时区', value: this.dash !== undefined && this.dash.athlete.timezone.length > 0
                    ? this.dash.athlete.timezone : '--'
                })
                this.ConnRow({ icon: '🔗', label: '数据源', value: 'intervals.icu API v1' })
                this.ConnRow({ icon: '🔐', label: '认证方式', value: 'Basic Auth（密钥仅存后端）' })
                this.ConnRow({
                  icon: '🕐', label: '最近更新', value: this.dash !== undefined ? this.dash.generated : '--'
                })
              }
              .width('100%')
            }
            .width('100%')
            .padding({ left: 20, right: 20, top: 20, bottom: 20 })
            .backgroundColor(this.c.card)
            .borderRadius(26)
            .border({ width: 1, color: this.c.line })
            .margin({ top: 16 })
            .alignItems(HorizontalAlign.Start)

            // 同步说明
            Column({ space: 6 }) {
              Row({ space: 8 }) {
                Text('ℹ️ 同步说明').fontSize(15).fontWeight(FontWeight.Bolder).fontColor(this.c.ink)
              }
              .width('100%').margin({ bottom: 8 })
              Text('• 本分析台与 intervals.icu 实时直连，打开即拉取最新数据。')
                .fontSize(12).fontColor(this.c.ink2).lineHeight(23).width('100%')
              Text('• 数据有 5 分钟缓存，点「一键同步全部」可强制刷新。')
                .fontSize(12).fontColor(this.c.ink2).lineHeight(23).width('100%')
              Text('• 装备的新增、双向同步请在「👟 运动装备」页操作；「一键同步全部」会强制重拉装备清单并预热装备页数据。')
                .fontSize(12).fontColor(this.c.ink2).lineHeight(23).width('100%')
              Text('• 训练计划的新增/编辑/删除会实时写回 intervals.icu 日历。')
                .fontSize(12).fontColor(this.c.ink2).lineHeight(23).width('100%')
              Text('• 手表训练完成后，先同步到华为运动健康 App，intervals.icu 会自动拉取，本页再同步即可看到。')
                .fontSize(12).fontColor(this.c.ink2).lineHeight(23).width('100%')
            }
            .width('100%')
            .padding({ left: 20, right: 20, top: 20, bottom: 20 })
            .backgroundColor(this.c.card)
            .borderRadius(26)
            .border({ width: 1, color: this.c.line })
            .margin({ top: 16, bottom: 36 })
            .alignItems(HorizontalAlign.Start)
          }
          .width('100%')
          .padding({ left: 14, right: 14, top: 0, bottom: 20 })
        }
        .scrollBar(BarState.Off)
        .width('100%')
        .layoutWeight(1)
      }
      .width('100%').height('100%')

      if (this.toast.length > 0) {
        Column() {
          Text(this.toast).fontSize(12).fontWeight(FontWeight.Bold).fontColor('#FFFFFF')
            .backgroundColor('rgba(15,23,42,0.86)')
            .padding({ left: 14, right: 14, top: 8, bottom: 8 }).borderRadius(999)
            .maxLines(2).textOverflow({ overflow: TextOverflow.Ellipsis })
        }
        .width('100%').padding({ left: 16, right: 16 })
        .alignItems(HorizontalAlign.Center)
        .position({ x: 0, y: '86%' })
        .onClick(() => { this.toast = ''; })
      }

      if (this.editShow) {
        Column() {
          Column({ space: 12 }) {
            Text('✎ 编辑 ' + this.editLabel).fontSize(16).fontWeight(FontWeight.Bolder).fontColor(this.c.ink)
              .width('100%')
            Text(this.editField === 'load_order' || this.editField === 'tiz_order' ||
              this.editField === 'workout_order' || this.editField === 'interval_display'
              ? '可选值：HR_PACE_POWER / HR_POWER_PACE / POWER_HR_PACE / POWER_PACE_HR / PACE_HR_POWER / PACE_POWER_HR'
              : (this.editField === 'ignore_velocity' || this.editField === 'update_activity_name_from_workout' ||
                this.editField === 'use_laps_for_power_intervals' || this.editField === 'keep_all_laps_for_power_intervals' ||
                this.editField === 'power_intervals_start_locked'
                ? '填 true 或 false'
                : '输入新的值，将实时写回 intervals.icu'))
              .fontSize(11).fontColor(this.c.ink3).lineHeight(17).width('100%')
            TextInput({ text: this.editValue, placeholder: '新值' })
              .height(44).fontSize(14).fontColor(this.c.ink).backgroundColor(this.c.card2)
              .border({ width: 1, color: this.c.line }).borderRadius(11)
              .onChange((v: string) => { this.editValue = v; })
            Row({ space: 10 }) {
              Text('取消').fontSize(13).fontWeight(FontWeight.Bold).fontColor(this.c.ink2)
                .textAlign(TextAlign.Center).height(40).layoutWeight(1)
                .backgroundColor(this.c.card2).borderRadius(11)
                .border({ width: 1, color: this.c.line })
                .onClick(() => { this.closeEdit(); })
              Text(this.editSaving ? '⏳ 写入中…' : '💾 写回')
                .fontSize(13).fontWeight(FontWeight.Bold).fontColor('#FFFFFF')
                .textAlign(TextAlign.Center).height(40).layoutWeight(1)
                .backgroundColor(this.c.indigo).borderRadius(11)
                .onClick(() => { if (!this.editSaving) { void this.saveEdit(); } })
            }.width('100%')
          }
          .padding(22)
          .backgroundColor(this.c.card)
          .borderRadius(24)
          .width('88%')
          .onClick(() => {})
        }
        .width('100%').height('100%')
        .backgroundColor('rgba(15,23,42,0.55)')
        .justifyContent(FlexAlign.Center)
        .onClick(() => { this.closeEdit(); })
      }
    }
    .width('100%').height('100%')
  }
}

function fmtWeight(v: number): string {
  return v.toFixed(2);
}
