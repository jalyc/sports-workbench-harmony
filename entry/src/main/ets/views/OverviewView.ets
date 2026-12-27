import { PaletteColors, SPORT_ICON } from '../common/Constants';
import { fmtNum, fmtDurClock } from '../common/Format';
import { JsonObj, getStr, getStrArr, getNum, getArr, getObj, getBool } from '../common/JsonUtil';
import { Dashboard, Activity, EventPlan, WellnessPoint } from '../data/Models';
import { GearViewResult, allViewGear, sportViewGear, gearActiveRuleLabel } from '../common/GearRules';
import { DataRepository } from '../data/DataRepository';
import { StateBox } from '../components/CommonComponents';
import {
  OvKpiCard, OvKpiParams, OvBestCard, OvBestParams, OvBestCell,
  OvGearCard, OvGearCardParams, OvGearMetric,
  OvMonthMetricCard, OvMonthMetricParams, OvLoadChip, OvLoadChipParams,
  OvWellCard, OvWellSparkParams, OvSectionTitle, OvSectionParams
} from './OverviewWidgets';
import {
  OvYearBarsCanvas, OvBarItem, OvWeekBarsCanvas, OvWeekBarItem,
  OvLoadChartCanvas, OvLoadPt
} from './OverviewCharts';

/** 与网页版 view-overview 1:1 对齐：模块顺序与显隐由 overview_order/overview_modules 控制 */
@Component
export struct OverviewView {
  @Prop c: PaletteColors;
  @Watch('onVersion')
  @Prop version: number = 0;
  @Prop uiConfig: JsonObj = {} as JsonObj;
  onOpenActivity: (id: string) => void = () => {};
  onOpenPlan: (plan: EventPlan) => void = () => {};
  onOpenReport: (kind: string, label: string) => void = () => {};
  onOpenGear: (gid: string) => void = () => {};

  @State sportKey: string = 'ALL';
  @State yearIdx: number = 0;
  @State monthIdx: number = 0;
  @State yearReady: boolean = false;
  @State gearVersion: number = 0;
  @State dash: Dashboard | undefined = undefined;

  aboutToAppear(): void {
    this.onVersion();
    if (DataRepository.getInstance().getGears().length === 0) {
      void this.reloadGears();
    }
  }

  private async reloadGears(): Promise<void> {
    try {
      await DataRepository.getInstance().loadGears();
      this.gearVersion += 1;
    } catch (_e) {
      // 装备接口失败时仅隐藏装备模块
    }
  }

  private onVersion(): void {
    this.dash = DataRepository.getInstance().getDashboard();
    if (!this.yearReady) {
      const mode: string = getStr(this.uiConfig, 'default_year_mode', 'latest');
      this.yearIdx = mode === 'all' ? 0 : 1;
      const defSport: string = getStr(this.uiConfig, 'default_sport', 'ALL');
      const d: Dashboard | undefined = this.dash;
      if (defSport.length > 0 && defSport !== 'ALL' && d !== undefined) {
        for (let i = 0; i < d.sportList.length; i++) {
          if (d.sportList[i].key === defSport) {
            this.sportKey = defSport;
            break;
          }
        }
      }
      this.yearReady = true;
    }
  }

  private asJsonObj(v: Object): JsonObj {
    if (typeof v === 'object' && !Array.isArray(v)) {
      return v as JsonObj;
    }
    return {} as JsonObj;
  }

  private moduleOrder(): Array<string> {
    const out: Array<string> = getStrArr(this.uiConfig, 'overview_order');
    if (out.length > 0) {
      return out;
    }
    return ['kpi', 'best', 'gear', 'bars', 'month', 'load', 'recent', 'plan', 'health'];
  }

  private visible(key: string): boolean {
    const mods: Object | undefined = this.uiConfig['overview_modules'];
    if (mods === undefined || mods === null || typeof mods !== 'object') {
      return true;
    }
    return getBool(this.asJsonObj(mods), key, true);
  }

  private fmt1(n: number): string {
    const v: number = Number.isFinite(n) ? Math.round(n * 10) / 10 : 0;
    return String(v);
  }

  private sportMeta(): JsonObj {
    const d: Dashboard | undefined = this.dash;
    if (d === undefined) {
      return {} as JsonObj;
    }
    return getObj(d.sportMetaEffective, this.sportKey);
  }

  private curSportLabel(): string {
    return getStr(this.sportMeta(), 'label', '运动');
  }

  private isDist(): boolean {
    return getBool(this.sportMeta(), 'is_distance', true);
  }

  private pbKind(): string {
    return getStr(this.sportMeta(), 'pb_kind', 'pace');
  }

  private sportLabel(key: string): string {
    const d: Dashboard | undefined = this.dash;
    if (d !== undefined) {
      for (let i = 0; i < d.sportList.length; i++) {
        if (d.sportList[i].key === key) {
          return d.sportList[i].icon + ' ' + d.sportList[i].label;
        }
      }
    }
    if (key === 'ALL') {
      return '🏟️ 全部运动';
    }
    const meta: JsonObj = d === undefined ? ({} as JsonObj) : getObj(d.sportMetaEffective, key);
    return (SPORT_ICON[key] ?? '🏅') + ' ' + getStr(meta, 'label', key);
  }

  private sportSelectOptions(): Array<SelectOption> {
    const out: Array<SelectOption> = [];
    const d: Dashboard | undefined = this.dash;
    if (d !== undefined) {
      for (let i = 0; i < d.sportList.length; i++) {
        const s = d.sportList[i];
        const o: SelectOption = { value: s.icon + ' ' + s.label };
        out.push(o);
      }
    }
    if (out.length === 0) {
      const f: SelectOption = { value: '🏟️ 全部运动' };
      out.push(f);
    }
    return out;
  }

  private sportSelectIdx(): number {
    const d: Dashboard | undefined = this.dash;
    if (d !== undefined) {
      for (let i = 0; i < d.sportList.length; i++) {
        if (d.sportList[i].key === this.sportKey) {
          return i;
        }
      }
    }
    return 0;
  }

  private bucket(): JsonObj {
    const d: Dashboard | undefined = this.dash;
    if (d === undefined) {
      return {} as JsonObj;
    }
    const hit: Object | undefined = d.bySport[this.sportKey];
    if (hit !== undefined && hit !== null && typeof hit === 'object') {
      return this.asJsonObj(hit);
    }
    const allHit: Object | undefined = d.bySport['ALL'];
    return allHit === undefined ? ({} as JsonObj) : this.asJsonObj(allHit);
  }

  private activeYears(): Array<JsonObj> {
    const ys: Array<JsonObj> = getArr(this.bucket(), 'years');
    if (ys.length > 0) {
      return ys;
    }
    const d: Dashboard | undefined = this.dash;
    return d === undefined ? [] : d.years;
  }

  private isAllYears(): boolean {
    return this.yearIdx <= 0;
  }

  private allYearsObj(): JsonObj {
    const ys: Array<JsonObj> = this.activeYears();
    let count: number = 0;
    let dist: number = 0;
    let hours: number = 0;
    let tss: number = 0;
    let longestKm: number = 0;
    let longestDurS: number = 0;
    let maxTss: number = 0;
    const monthMap: Record<string, JsonObj> = {};
    for (let i = 0; i < ys.length; i++) {
      const y: JsonObj = ys[i];
      count += getNum(y, 'count');
      dist += getNum(y, 'dist');
      hours += getNum(y, 'hours');
      tss += getNum(y, 'tss');
      longestKm = Math.max(longestKm, getNum(y, 'longest_km'));
      longestDurS = Math.max(longestDurS, getNum(y, 'longest_dur_s'));
      maxTss = Math.max(maxTss, getNum(y, 'max_tss'));
      const ms: Array<JsonObj> = getArr(y, 'months');
      for (let j = 0; j < ms.length; j++) {
        const m: JsonObj = ms[j];
        const k: string = String(Math.round(getNum(m, 'month')));
        if (k === '0') {
          continue;
        }
        let t: JsonObj | undefined = monthMap[k];
        if (t === undefined) {
          t = { 'month': getNum(m, 'month'), 'label': getStr(m, 'label'),
            'count': 0, 'dist': 0, 'tss': 0, 'hours': 0 } as JsonObj;
          monthMap[k] = t;
        }
        t['count'] = getNum(t, 'count') + getNum(m, 'count');
        t['dist'] = getNum(t, 'dist') + getNum(m, 'dist');
        t['tss'] = getNum(t, 'tss') + getNum(m, 'tss');
        t['hours'] = getNum(t, 'hours') + getNum(m, 'hours');
      }
    }
    const keys: Array<string> = Object.keys(monthMap).sort((a: string, b: string) => Number(a) - Number(b));
    const months: Array<JsonObj> = [];
    let topMonth: JsonObj = {} as JsonObj;
    for (let i = 0; i < keys.length; i++) {
      const t: JsonObj = monthMap[keys[i]];
      t['dist'] = Math.round(getNum(t, 'dist') * 10) / 10;
      t['hours'] = Math.round(getNum(t, 'hours') * 10) / 10;
      months.push(t);
      if (getNum(t, 'count') > getNum(topMonth, 'count')) {
        topMonth = t;
      }
    }
    const b: JsonObj = this.bucket();
    const pb: Object | undefined = b['pb'];
    return {
      'label': '全部', 'all': true,
      'count': count, 'dist': Math.round(dist * 10) / 10,
      'hours': Math.round(hours * 10) / 10, 'tss': Math.round(tss),
      'longest_km': longestKm, 'longest_dur_s': longestDurS, 'max_tss': maxTss,
      'months': months, 'top_month': topMonth,
      'pb': pb === undefined ? ({} as JsonObj) : pb
    } as JsonObj;
  }

  private curYearObj(): JsonObj {
    if (this.isAllYears()) {
      return this.allYearsObj();
    }
    const ys: Array<JsonObj> = this.activeYears();
    if (ys.length === 0) {
      return {} as JsonObj;
    }
    const idx: number = this.yearIdx - 1;
    return idx >= 0 && idx < ys.length ? ys[idx] : ys[0];
  }

  private yearOptions(): Array<string> {
    const out: Array<string> = ['全部'];
    const ys: Array<JsonObj> = this.activeYears();
    for (let i = 0; i < ys.length; i++) {
      out.push(getStr(ys[i], 'label'));
    }
    return out;
  }

  private yearSelectOptions(): Array<SelectOption> {
    const out: Array<SelectOption> = [];
    const labels: Array<string> = this.yearOptions();
    for (let i = 0; i < labels.length; i++) {
      const opt: SelectOption = { value: labels[i] };
      out.push(opt);
    }
    return out;
  }

  private setYear(idx: number): void {
    this.yearIdx = idx;
    this.monthIdx = 0;
  }

  private yearPrevEnabled(): boolean {
    return this.yearIdx < this.yearOptions().length - 1;
  }

  private yearNextEnabled(): boolean {
    return this.yearIdx > 0;
  }

  /** 柱状图有效年度（网页 allowAll=false：顶部为全部时回退最新年度） */
  private barYearObj(): JsonObj {
    const ys: Array<JsonObj> = this.activeYears();
    if (this.isAllYears()) {
      return ys.length > 0 ? ys[0] : this.allYearsObj();
    }
    return this.curYearObj();
  }

  private barYearLabel(): string {
    return getStr(this.barYearObj(), 'label', '--');
  }

  private barYearIdx(): number {
    const ys: Array<JsonObj> = this.activeYears();
    return this.isAllYears() ? 0 : Math.max(0, this.yearIdx - 1);
  }

  private shiftBarYear(delta: number): void {
    const ys: Array<JsonObj> = this.activeYears();
    const next: number = this.barYearIdx() + delta;
    if (next >= 0 && next < ys.length) {
      this.setYear(next + 1);
    }
  }

  private barYearPrevEnabled(): boolean {
    return this.barYearIdx() < this.activeYears().length - 1;
  }

  private barYearNextEnabled(): boolean {
    return this.barYearIdx() > 0;
  }

  /** 月度报告月份列表（按当前年度过滤桶级 months_report） */
  private monthsOfYear(): Array<JsonObj> {
    const ms: Array<JsonObj> = getArr(this.bucket(), 'months_report');
    const d: Dashboard | undefined = this.dash;
    const src: Array<JsonObj> = ms.length > 0 ? ms : (d === undefined ? [] : d.monthsReport);
    const label: string = getStr(this.curYearObj(), 'label');
    if (this.isAllYears() || label.length === 0) {
      return src;
    }
    const out: Array<JsonObj> = [];
    for (let i = 0; i < src.length; i++) {
      if (getStr(src[i], 'label').startsWith(label)) {
        out.push(src[i]);
      }
    }
    return out;
  }

  private curMonthObj(): JsonObj {
    const ms: Array<JsonObj> = this.monthsOfYear();
    if (this.monthIdx >= ms.length) {
      this.monthIdx = 0;
    }
    return ms.length > 0 ? ms[this.monthIdx] : ({} as JsonObj);
  }

  private monthLabel(): string {
    const lab: string = getStr(this.curMonthObj(), 'label');
    return lab.length >= 7 ? lab.slice(5, 7) + '月' : '--';
  }

  private shiftMonth(delta: number): void {
    const ms: Array<JsonObj> = this.monthsOfYear();
    const next: number = this.monthIdx + delta;
    if (next >= 0 && next < ms.length) {
      this.monthIdx = next;
    }
  }

  private monthPrevEnabled(): boolean {
    return this.monthIdx < this.monthsOfYear().length - 1;
  }

  private monthNextEnabled(): boolean {
    return this.monthIdx > 0;
  }

  /** 近期活动（过滤距离型 0km 幽灵记录 + 按运动类型筛选） */
  private filteredActs(): Array<Activity> {
    const d: Dashboard | undefined = this.dash;
    if (d === undefined) {
      return [];
    }
    const isDistance: boolean = getBool(this.sportMeta(), 'is_distance', true);
    const out: Array<Activity> = [];
    for (let i = 0; i < d.activities.length; i++) {
      const a: Activity = d.activities[i];
      if (isDistance && !(a.km > 0)) {
        continue;
      }
      if (this.sportKey === 'ALL' || a.type === this.sportKey
        || a.type.toLowerCase() === this.sportKey.toLowerCase()) {
        out.push(a);
      }
    }
    return out;
  }

  /** KPI 四卡（与网页 renderKPI 一致） */
  private kpiItems(): Array<OvKpiParams> {
    const y: JsonObj = this.curYearObj();
    const lead: string = this.isAllYears() ? '' : (getStr(y, 'label') + ' ');
    const sportName: string = this.curSportLabel();
    const subj: string = sportName.indexOf('全部') >= 0 ? sportName : (lead + sportName);
    const trendWord: string = this.isAllYears() ? '全部' : '年度';
    const topM: JsonObj = getObj(y, 'top_month');
    const topLabel: string = getStr(topM, 'label');
    const topSub: string = topLabel.length >= 7
      ? (topLabel.slice(5, 7) + '月 ' + String(Math.round(getNum(topM, 'count'))) + ' 次最多') : '';
    const longestKm: number = getNum(y, 'longest_km');
    const longestDurS: number = getNum(y, 'longest_dur_s');
    const maxTss: number = getNum(y, 'max_tss');
    const c: PaletteColors = this.c;
    const out: Array<OvKpiParams> = [];
    if (this.isDist()) {
      out.push({
        c: c, icon: '📍', iconBg: c.indigoBg, iconInk: c.indigoDeep,
        trend: trendWord, trendBg: c.indigoSoft, trendInk: c.indigoDeep,
        value: this.fmt1(getNum(y, 'dist')), unit: 'km', label: subj + '总里程',
        sub: longestKm > 0 ? ('单次最长 ' + this.fmt1(longestKm) + ' 公里') : '',
        onClick: () => { this.onOpenReport('year', getStr(y, 'label')); }
      });
    } else {
      out.push({
        c: c, icon: '⏱️', iconBg: c.indigoBg, iconInk: c.indigoDeep,
        trend: trendWord, trendBg: c.indigoSoft, trendInk: c.indigoDeep,
        value: this.fmt1(getNum(y, 'hours')), unit: 'h', label: subj + '总时长',
        sub: maxTss > 0 ? ('单次最大负荷 ' + String(Math.round(maxTss))) : '',
        onClick: () => { this.onOpenReport('year', getStr(y, 'label')); }
      });
    }
    out.push({
      c: c, icon: '🏃', iconBg: c.pinkBg, iconInk: c.pinkDeep,
      trend: '活跃', trendBg: c.pinkSoft, trendInk: c.pinkDeep,
      value: String(Math.round(getNum(y, 'count'))), unit: '次', label: subj + '次数',
      sub: topSub, onClick: () => { this.onOpenReport('year', getStr(y, 'label')); }
    });
    out.push({
      c: c, icon: '⏱️', iconBg: c.cyanBg, iconInk: c.cyanDeep,
      trend: '累计', trendBg: c.cyanSoft, trendInk: c.cyanDeep,
      value: String(Math.round(getNum(y, 'hours'))), unit: '小时', label: '累计运动时长',
      sub: longestDurS > 0 ? ('单次最长 ' + fmtDurClock(longestDurS)) : '',
      onClick: () => { this.onOpenReport('year', getStr(y, 'label')); }
    });
    out.push({
      c: c, icon: '⚡', iconBg: c.orangeBg, iconInk: c.orangeDeep,
      trend: '负荷', trendBg: c.orangeSoft, trendInk: c.orangeDeep,
      value: String(Math.round(getNum(y, 'tss'))), unit: '', label: lead + '训练负荷 TSS',
      sub: maxTss > 0 ? ('单次最大负荷 ' + String(Math.round(maxTss))) : '',
      onClick: () => { this.onOpenReport('load', getStr(y, 'label')); }
    });
    const kc: JsonObj = getObj(this.uiConfig, 'kpi_cards');
    if (Object.keys(kc).length > 0) {
      const flags: Array<boolean> = [getBool(kc, 'primary', true), getBool(kc, 'count', true),
        getBool(kc, 'hours', true), getBool(kc, 'tss', true)];
      const filtered: Array<OvKpiParams> = [];
      for (let i = 0; i < out.length; i++) {
        if (flags[i]) {
          filtered.push(out[i]);
        }
      }
      return filtered.length > 0 ? filtered : out;
    }
    return out;
  }

  /** 与网页 renderBestCard 一致：桶级 / 年度级 pb.best */
  private bestPbObj(): JsonObj {
    const b: JsonObj = this.bucket();
    const y: JsonObj = this.curYearObj();
    if (!this.isAllYears()) {
      const yp: JsonObj = getObj(y, 'pb');
      if (Object.keys(yp).length > 0) {
        return yp;
      }
      const ys: Array<JsonObj> = getArr(b, 'years');
      for (let i = 0; i < ys.length; i++) {
        if (getStr(ys[i], 'label') === getStr(y, 'label')) {
          const hit: JsonObj = getObj(ys[i], 'pb');
          if (Object.keys(hit).length > 0) {
            return hit;
          }
        }
      }
    }
    return getObj(b, 'pb');
  }

  private bestObj(): JsonObj {
    return getObj(this.bestPbObj(), 'best');
  }

  private bestTitle(): string {
    return this.isAllYears() ? '历史最好成绩' : '年度最好成绩';
  }

  private bestSub(): string {
    const primary: string = getStr(this.bestPbObj(), 'primary');
    const labels: Record<string, string> = {
      'pace': '最快配速', 'speed': '最快速度', 'km': '最长距离',
      'min': '最长时长', 'tss': '最大负荷', 'elev': '最多爬升',
      '最快配速': '最快配速', '最快速度': '最快速度', '最长距离': '最长距离',
      '最长时长': '最长时长', '最大负荷': '最大负荷', '最多爬升': '最多爬升'
    };
    const metric: string = labels[primary] ?? '最好成绩';
    return this.isAllYears() ? ('全部历史 · ' + metric) : (getStr(this.curYearObj(), 'label') + ' 赛季 · ' + metric);
  }

  private bestCells(): Array<OvBestCell> {
    const best: JsonObj = this.bestObj();
    const out: Array<OvBestCell> = [];
    if (getStr(best, 'id').length === 0) {
      return out;
    }
    const date: string = getStr(best, 'date', '--');
    const durS: number = getNum(best, 'dur_s');
    const min: number = getNum(best, 'min');
    const dur: string = durS > 0
      ? fmtDurClock(durS)
      : (min > 0
        ? (String(Math.floor(min / 60)) + 'h' + String(Math.floor(min) % 60).padStart(2, '0') + 'm')
        : '--');
    const km: number = getNum(best, 'km');
    const speed: string = (km > 0 && min > 0) ? fmtNum(km * 60 / min, 1) : '--';
    const kind: string = this.pbKind();
    const sn: string = this.curSportLabel();
    const cells: Array<OvBestCell> = [];
    cells.push({ label: '📅 运动时间', value: date.length >= 10 ? date.slice(5) : date });
    if (this.sportKey === 'ALL' && getStr(best, 'type').length > 0) {
      cells.push({ label: '🏅 运动类型', value: getStr(best, 'type') });
    }
    if (kind === 'tss' && !this.isDist()) {
      cells.push({ label: '⏱️ 运动时长', value: dur });
      cells.push({ label: '⚡ 训练负荷', value: getStr(best, 'tss', '--') + ' TSS' });
      cells.push({ label: '❤️ 平均心率', value: getStr(best, 'hr', '--') + ' bpm' });
      cells.push({ label: '🔥 消耗', value: getStr(best, 'cal', '--') + ' kcal' });
      cells.push({ label: '💓 最大心率', value: getStr(best, 'max_hr', '--') + ' bpm' });
    } else {
      cells.push({ label: '📏 ' + sn + '距离', value: this.fmt1(km) + ' km' });
      if (kind === 'speed') {
        cells.push({ label: '🚴 平均速度', value: speed + ' km/h' });
      } else {
        cells.push({ label: '⏱ 平均配速', value: getStr(best, 'pace', '--') + ' /km' });
      }
      cells.push({ label: '❤️ 平均心率', value: getStr(best, 'hr', '--') + ' bpm' });
      if (kind !== 'speed') {
        cells.push({ label: '👣 平均步频', value: getStr(best, 'cadence', '--') + ' spm' });
        cells.push({ label: '📐 平均步幅', value: fmtNum(getNum(best, 'stride'), 1) + ' m' });
      }
      cells.push({ label: '⏱️ 运动时长', value: dur });
    }
    const extraPool: Array<Array<string>> = [
      ['📊 强度系数', getStr(best, 'intensity', '--'), '强度系数'],
      ['⚡ 训练负荷', getStr(best, 'tss', '--') + ' TSS', '训练负荷'],
      ['🔥 消耗', getStr(best, 'cal', '--') + ' kcal', '消耗'],
      ['💓 最大心率', getStr(best, 'max_hr', '--') + ' bpm', '最大心率']
    ];
    const target: number = Math.max(2, Math.min(8, Math.round(getNum(this.uiConfig, 'pb_cell_count', 8))));
    for (let i = 0; i < extraPool.length; i++) {
      if (cells.length >= target - 1) {
        break;
      }
      let exists: boolean = false;
      for (let j = 0; j < cells.length; j++) {
        if (cells[j].label.indexOf(extraPool[i][2]) >= 0) {
          exists = true;
          break;
        }
      }
      if (!exists) {
        cells.push({ label: extraPool[i][0], value: extraPool[i][1] });
      }
    }
    const gname: string = getStr(best, 'gear_name');
    const gshort: string = getStr(best, 'gear_short');
    out.push({
      label: '👟 使用装备',
      value: gshort.length > 0 ? gshort : (gname.length > 0 ? gname : '未指定')
    });
    return out;
  }

  /** 装备迷你卡（对应网页 loadOverviewGear：全部视图走 allViewGear 范围+排序规则，奇数时第 1 张宽卡，冠军标👑） */
  private gearCards(): Array<OvGearCardParams> {
    const raw: Array<JsonObj> = DataRepository.getInstance().getGears();
    const out: Array<OvGearCardParams> = [];
    if (raw.length === 0) {
      return out;
    }
    const vr: GearViewResult = this.sportKey === 'ALL'
      ? allViewGear(raw, this.uiConfig)
      : sportViewGear(raw, this.sportKey);
    const list: Array<JsonObj> = vr.items;
    if (list.length === 0) {
      return out;
    }
    const cnt: number = Math.max(1, Math.min(6, Math.round(getNum(this.uiConfig, 'overview_gear_count', 3))));
    const shown: Array<JsonObj> = list.slice(0, cnt);
    const wideFirst: boolean = shown.length % 2 === 1;
    const c: PaletteColors = this.c;
    for (let i = 0; i < shown.length; i++) {
      const g: JsonObj = shown[i];
      const gid: string = getStr(g, 'id');
      const champion: boolean = !vr.plainRank && i === 0 && getStr(g, 'fastest_pace', '--') !== '--';
      let rankText: string = String(i + 1);
      let rankBg: string = c.card;
      let rankInk: string = c.ink2;
      if (!vr.plainRank) {
        if (champion) {
          rankText = '👑';
          rankBg = '#FCD34D';
          rankInk = '#7C4A03';
        } else if (i === 1) {
          rankBg = '#E2E8F0';
          rankInk = '#475569';
        } else if (i === 2) {
          rankBg = '#FED7AA';
          rankInk = '#7C2D12';
        }
      }
      const metrics: Array<OvGearMetric> = [
        { value: String(Math.round(getNum(g, 'session_count'))), label: '场次' },
        { value: String(Math.round(getNum(g, 'race_count'))), label: '赛事' },
        { value: this.fmt1(getNum(g, 'km')), label: '里程 km' },
        { value: this.fmt1(getNum(g, 'hours')), label: '时长 h' }
      ];
      const fkm: string = getStr(g, 'fastest_km');
      const fp: string = getStr(g, 'fastest_pace');
      const p: OvGearCardParams = {
        c: c, name: getStr(g, 'name', '未指定装备'), alias: getStr(g, 'alias'),
        dateText: getBool(g, 'retired')
          ? ('退役 ' + getStr(g, 'retired_date'))
          : ('始于 ' + getStr(g, 'purchased', '--')),
        rankText: rankText, rankBg: rankBg, rankInk: rankInk,
        champion: champion, wide: wideFirst && i === 0,
        imagePath: getBool(g, 'has_image') ? ('/api/gear/image/' + gid) : '',
        metrics: metrics, fastDist: fkm.length > 0 ? (fkm + 'km') : '',
        fastTime: fp,
        onClick: () => { this.onOpenGear(gid); }
      };
      out.push(p);
    }
    return out;
  }

  /** 每月里程柱图（对应网页 renderYear） */
  private yearBars(): Array<OvBarItem> {
    const y: JsonObj = this.barYearObj();
    const ms: Array<JsonObj> = getArr(y, 'months');
    const distMode: boolean = this.isDist();
    const out: Array<OvBarItem> = [];
    let topV: number = -1;
    const vals: Array<number> = [];
    for (let i = 0; i < ms.length; i++) {
      const v: number = distMode ? getNum(ms[i], 'dist') : getNum(ms[i], 'count');
      vals.push(v);
      if (v > topV) {
        topV = v;
      }
    }
    const now: Date = new Date();
    const curYearStr: string = String(now.getFullYear());
    const curMon: number = now.getMonth() + 1;
    for (let i = 0; i < ms.length; i++) {
      const m: JsonObj = ms[i];
      const mon: number = Math.round(getNum(m, 'month'));
      const item: OvBarItem = {
        label: String(mon) + '月', value: Math.round(vals[i] * 10) / 10,
        current: getStr(y, 'label') === curYearStr && mon === curMon,
        top: vals[i] > 0 && vals[i] === topV
      };
      out.push(item);
    }
    return out;
  }

  private barsTitle(): string {
    return this.isDist() ? '📊 每月里程' : '📊 每月运动次数';
  }

  private barsSub(): string {
    return this.isDist() ? '月度里程分布' : '月度运动次数分布';
  }

  private barsLegend(): string {
    return this.isDist() ? '月度里程 (km)' : '月度运动次数 (次)';
  }

  /** 月度 8 卡（对应网页 renderMonth） */
  private monthMetrics(): Array<OvMonthMetricParams> {
    const m: JsonObj = this.curMonthObj();
    const c: PaletteColors = this.c;
    const out: Array<OvMonthMetricParams> = [];
    if (Object.keys(m).length === 0) {
      return out;
    }
    const sn: string = this.curSportLabel();
    const kmGear: JsonObj = getObj(m, 'top_km_gear');
    const paceGear: JsonObj = getObj(m, 'top_pace_gear');
    const gearName = (g: JsonObj): string => {
      const s: string = getStr(g, 'alias');
      return s.length > 0 ? s : getStr(g, 'name');
    };
    const items: Array<OvMonthMetricParams> = [];
    if (this.isDist()) {
      items.push({
        c: c, icon: '🏃', iconBg: c.indigoBg, title: sn + '次数',
        value: String(Math.round(getNum(m, 'count'))) + ' 次', gearName: '', gearInk: c.orange,
        onClick: () => { this.onOpenReport('month', getStr(m, 'label')); }
      });
      items.push({
        c: c, icon: '📏', iconBg: c.violetBg, title: '月度' + sn + '里程',
        value: this.fmt1(getNum(m, 'dist')) + ' km', gearName: '', gearInk: c.orange,
        onClick: () => { this.onOpenReport('month', getStr(m, 'label')); }
      });
      items.push({
        c: c, icon: '🥾', iconBg: c.greenSoft, title: '最长单次',
        value: this.fmt1(getNum(m, 'longest')) + ' km', gearName: '', gearInk: c.orange,
        onClick: () => { this.onOpenReport('month', getStr(m, 'label')); }
      });
      items.push({
        c: c, icon: '⏱️', iconBg: c.cyanBg,
        title: this.pbKind() === 'speed' ? '平均速度' : '平均配速',
        value: this.pbKind() === 'speed'
          ? (getStr(m, 'avg_speed', '--') + ' km/h')
          : (getStr(m, 'avg_pace', '--') + ' /km'),
        gearName: '', gearInk: c.orange, onClick: () => {}
      });
      items.push({
        c: c, icon: '❤️', iconBg: c.redSoft, title: '平均心率',
        value: getStr(m, 'avg_hr', '--') + ' bpm', gearName: '', gearInk: c.orange,
        onClick: () => {}
      });
      items.push({
        c: c, icon: '⚡', iconBg: c.orangeBg, title: '训练负荷',
        value: String(Math.round(getNum(m, 'tss'))) + ' TSS', gearName: '', gearInk: c.orange,
        onClick: () => { this.onOpenReport('load', getStr(m, 'label')); }
      });
      items.push({
        c: c, icon: '🥇', iconBg: c.orangeBg, title: '本月里程最多',
        value: this.fmt1(getNum(kmGear, 'km')) + ' km', gearName: gearName(kmGear), gearInk: c.orange,
        onClick: () => { this.onOpenGear(getStr(kmGear, 'id')); }
      });
      items.push({
        c: c, icon: '🚀', iconBg: c.redSoft,
        title: this.pbKind() === 'speed' ? '本月速度最快' : '本月配速最快',
        value: this.pbKind() === 'speed'
          ? (getStr(paceGear, 'speed', '--') + ' km/h')
          : (getStr(paceGear, 'pace', '--') + ' /km'),
        gearName: gearName(paceGear), gearInk: c.orange,
        onClick: () => { this.onOpenGear(getStr(paceGear, 'id')); }
      });
    } else {
      items.push({
        c: c, icon: '🏃', iconBg: c.indigoBg, title: sn + '次数',
        value: String(Math.round(getNum(m, 'count'))) + ' 次', gearName: '', gearInk: c.orange,
        onClick: () => { this.onOpenReport('month', getStr(m, 'label')); }
      });
      items.push({
        c: c, icon: '⏱️', iconBg: c.violetBg, title: '累计时长',
        value: this.fmt1(getNum(m, 'hours')) + ' h', gearName: '', gearInk: c.orange,
        onClick: () => { this.onOpenReport('month', getStr(m, 'label')); }
      });
      items.push({
        c: c, icon: '⚡', iconBg: c.greenSoft, title: '训练负荷',
        value: String(Math.round(getNum(m, 'tss'))) + ' TSS', gearName: '', gearInk: c.orange,
        onClick: () => { this.onOpenReport('load', getStr(m, 'label')); }
      });
      items.push({
        c: c, icon: '❤️', iconBg: c.redSoft, title: '平均心率',
        value: getStr(m, 'avg_hr', '--') + ' bpm', gearName: '', gearInk: c.orange,
        onClick: () => {}
      });
    }
    for (let i = 0; i < items.length; i++) {
      out.push(items[i]);
    }
    return out;
  }

  private weekBars(): Array<OvWeekBarItem> {
    const m: JsonObj = this.curMonthObj();
    const ws: Array<JsonObj> = getArr(m, 'weeks');
    const out: Array<OvWeekBarItem> = [];
    let topV: number = -1;
    const vals: Array<number> = [];
    for (let i = 0; i < ws.length; i++) {
      const v: number = this.isDist() ? getNum(ws[i], 'dist') : getNum(ws[i], 'count');
      vals.push(v);
      if (v > topV) {
        topV = v;
      }
    }
    for (let i = 0; i < ws.length; i++) {
      out.push({
        label: getStr(ws[i], 'label', '第' + String(i + 1) + '周'),
        value: Math.round(vals[i] * 10) / 10,
        top: vals[i] > 0 && vals[i] === topV
      });
    }
    return out;
  }

  private weekTitle(): string {
    return this.isDist() ? '每周里程' : '每周运动次数';
  }

  /** 训练状态曲线 + 三卡 + 状态条 */
  private loadPoints(): Array<OvLoadPt> {
    const d: Dashboard | undefined = this.dash;
    if (d === undefined || d.load.length === 0) {
      return [];
    }
    const all: Array<OvLoadPt> = [];
    for (let i = 0; i < d.load.length; i++) {
      const p = d.load[i];
      all.push({ date: p.date, ctl: p.ctl, atl: p.atl, tsb: p.tsb });
    }
    const lastDate: string = all[all.length - 1].date;
    const startMs: number = Date.parse(lastDate + 'T00:00:00Z') - 29 * 86400000;
    const out: Array<OvLoadPt> = [];
    for (let i = 0; i < all.length; i++) {
      const ms: number = Date.parse(all[i].date + 'T00:00:00Z');
      if (!Number.isNaN(ms) && ms >= startMs) {
        out.push(all[i]);
      }
    }
    return out.length >= 2 ? out : all.slice(-30);
  }

  private loadDateText(): string {
    const pts: Array<OvLoadPt> = this.loadPoints();
    return pts.length > 0 ? ('截至 ' + pts[pts.length - 1].date) : 'CTL / ATL / TSB';
  }

  private loadChips(): Array<OvLoadChipParams> {
    const pts: Array<OvLoadPt> = this.loadPoints();
    const last: OvLoadPt = pts.length > 0 ? pts[pts.length - 1]
      : { date: '', ctl: 0, atl: 0, tsb: 0 };
    return [
      { c: this.c, dot: '#6366F1', label: 'CTL 体能', value: this.fmt1(last.ctl) },
      { c: this.c, dot: '#F59E0B', label: 'ATL 疲劳', value: this.fmt1(last.atl) },
      { c: this.c, dot: '#10B981', label: 'TSB 状态', value: this.fmt1(last.tsb) }
    ];
  }

  private statusText(): string {
    const pts: Array<OvLoadPt> = this.loadPoints();
    if (pts.length === 0) {
      return '暂无训练状态数据';
    }
    const tsb: number = pts[pts.length - 1].tsb;
    if (tsb > 15) {
      return '😴 身体已充分恢复，适合安排质量课或比赛。';
    }
    if (tsb > -10) {
      return '✅ 状态良好，疲劳可控，可维持当前节奏。';
    }
    if (tsb > -30) {
      return '⚠️ 疲劳积累中（TSB ' + this.fmt1(tsb) + '），建议降强度、多恢复。';
    }
    return '🔴 过度疲劳风险（TSB ' + this.fmt1(tsb) + '），务必休息恢复。';
  }

  private statusBg(): string {
    const pts: Array<OvLoadPt> = this.loadPoints();
    return pts.length > 0 && pts[pts.length - 1].tsb > -10 ? '#ECFDF5' : '#FEF2F2';
  }

  private statusInk(): string {
    const pts: Array<OvLoadPt> = this.loadPoints();
    return pts.length > 0 && pts[pts.length - 1].tsb > -10 ? '#059669' : '#DC2626';
  }

  private actBadgeColors(a: Activity): Array<[ResourceColor, number]> {
    if (a.tss > 100) {
      return [[this.c.violet, 0], [this.c.pink, 1]];
    }
    if (a.tss > 60) {
      return [[this.c.indigo, 0], [this.c.indigoLt, 1]];
    }
    return [[this.c.cyan, 0], [this.c.cyanLt, 1]];
  }

  private typeTagBg(tss: number): string {
    return tss > 100 ? this.c.redSoft : (tss > 60 ? this.c.violetSoft : this.c.cyanSoft);
  }

  private typeTagInk(tss: number): string {
    return tss > 100 ? this.c.red : (tss > 60 ? this.c.violet : this.c.cyan);
  }

  private recentActs(): Array<Activity> {
    const rc: number = Math.max(1, Math.round(getNum(this.uiConfig, 'recent_count', 7)));
    return this.filteredActs().slice(0, rc);
  }

  private recentHint(): string {
    return '最近 ' + this.recentActs().length + ' 次'
      + (this.sportKey === 'ALL' ? '' : this.curSportLabel()) + ' · 点击看分段/心率区间';
  }

  /** 赛前训练计划时间线（对应网页 renderPlan，固定窗口 11/23–12/06） */
  private planEvents(): Array<EventPlan> {
    const d: Dashboard | undefined = this.dash;
    if (d === undefined) {
      return [];
    }
    const out: Array<EventPlan> = [];
    for (let i = 0; i < d.events.length; i++) {
      const e: EventPlan = d.events[i];
      if (e.date >= '2026-11-23' && e.date <= '2026-12-06') {
        out.push(e);
      }
    }
    return out;
  }

  private planIcon(e: EventPlan): string {
    if (e.category.indexOf('RACE') >= 0) {
      return '🏁';
    }
    if (e.category === 'NOTE') {
      return '🛌';
    }
    if (e.name.indexOf('长距离') >= 0) {
      return '🛤️';
    }
    return '🏃';
  }

  private planWeekday(date: string): string {
    const names: Array<string> = ['日', '一', '二', '三', '四', '五', '六'];
    const ms: number = Date.parse(date + 'T00:00:00');
    if (Number.isNaN(ms)) {
      return '';
    }
    return names[new Date(ms).getDay()];
  }

  /** 身体状态（对应网页 renderWellness） */
  private wellItems(): Array<OvWellSparkParams> {
    const d: Dashboard | undefined = this.dash;
    const out: Array<OvWellSparkParams> = [];
    if (d === undefined) {
      return out;
    }
    const w: Array<WellnessPoint> = [];
    for (let i = 0; i < d.wellness.length; i++) {
      const p: WellnessPoint = d.wellness[i];
      if ((p.rhr !== undefined && p.rhr > 0) || (p.steps !== undefined && p.steps > 0)) {
        w.push(p);
      }
    }
    if (w.length === 0) {
      return out;
    }
    const last: WellnessPoint = w[w.length - 1];
    let lastWt: WellnessPoint | undefined = undefined;
    for (let i = w.length - 1; i >= 0; i--) {
      if (w[i].weight !== undefined && w[i].weight !== null) {
        lastWt = w[i];
        break;
      }
    }
    const vr: Array<number> = [];
    const vs: Array<number> = [];
    for (let i = 0; i < w.length; i++) {
      if (w[i].rhr !== undefined && w[i].rhr !== null) {
        vr.push(w[i].rhr ?? 0);
      }
      vs.push(w[i].steps ?? 0);
    }
    const avgRhr: number = vr.length > 0
      ? Math.round(vr.reduce((a: number, b: number) => a + b, 0) / vr.length) : 0;
    out.push({
      c: this.c, icon: '❤️', label: '静息心率', value: String(avgRhr) + ' bpm',
      bars: this.sparkBars(vr.slice(-10)), note: '', barColor: '#0596698C'
    });
    out.push({
      c: this.c, icon: '👣', label: last.date === todayStr() ? '今日步数' : ('步数 · ' + last.date.slice(5)),
      value: (last.steps ?? 0).toLocaleString() + ' 步',
      bars: this.sparkBars(vs.slice(-10)), note: '', barColor: '#0596698C'
    });
    out.push({
      c: this.c, icon: '⚖️', label: '当前体重',
      value: lastWt !== undefined ? fmtNum(lastWt.weight ?? 0, 2) + ' kg' : '-- kg',
      bars: [], note: '最近记录 ' + (lastWt !== undefined ? lastWt.date : (last.date || '--')),
      barColor: '#0596698C'
    });
    return out;
  }

  private sparkBars(vals: Array<number>): Array<number> {
    const out: Array<number> = [];
    let mx: number = 1;
    for (let i = 0; i < vals.length; i++) {
      if (vals[i] > mx) {
        mx = vals[i];
      }
    }
    for (let i = 0; i < vals.length; i++) {
      out.push(Math.max(2, Math.round(vals[i] / mx * 30)));
    }
    return out;
  }

  private wellNote(): string {
    const pts: Array<OvLoadPt> = this.loadPoints();
    const tsb: string = pts.length > 0 ? this.fmt1(pts[pts.length - 1].tsb) : '--';
    return 'ℹ️ 静息心率在大强度训练次日明显升高，休息日回落至基线。当前 '
      + tsb + ' 的 TSB，注意恢复。可在「健康数据」页写回体重/睡眠等。';
  }

  private footerText(): string {
    const d: Dashboard | undefined = this.dash;
    return '数据更新于 ' + (d === undefined || d.generated.length === 0 ? '--' : d.generated) + ' · 双向同步 intervals.icu';
  }

  @Builder
  KpiBlock() {
    Column({ space: 0 }) {
      Row({ space: 9 }) {
        Circle().width(9).height(9).fill(this.c.indigo)
        Text('数据总览').fontSize(16).fontWeight(FontWeight.Bolder).fontColor(this.c.ink)
        Blank()
        Select(this.sportSelectOptions())
          .selected(this.sportSelectIdx())
          .value(this.sportLabel(this.sportKey))
          .onSelect((idx: number, _v: string) => {
            if (this.dash !== undefined && idx >= 0 && idx < this.dash.sportList.length) {
              this.sportKey = this.dash.sportList[idx].key;
              this.yearIdx = 1;
              this.monthIdx = 0;
            }
          })
          .backgroundColor(this.c.indigoSoft).fontColor(this.c.indigoDeep)
          .font({ size: 12.5, weight: FontWeight.Bold })
          .height(30).borderRadius(99)
        Row({ space: 2 }) {
          Text('‹').fontSize(13).fontWeight(FontWeight.Bold).fontColor(this.c.indigoDeep)
            .width(24).height(30).textAlign(TextAlign.Center)
            .opacity(this.yearPrevEnabled() ? 1 : 0.3)
            .onClick(() => { if (this.yearPrevEnabled()) { this.setYear(this.yearIdx + 1); } })
          Select(this.yearSelectOptions())
            .selected(this.yearIdx)
            .value(this.yearOptions()[this.yearIdx] ?? '全部')
            .onSelect((idx: number, _v: string) => { this.setYear(idx); })
            .backgroundColor(this.c.indigoSoft).fontColor(this.c.indigoDeep)
            .font({ size: 12.5, weight: FontWeight.Bold })
            .height(30).borderRadius(99).width(76)
          Text('›').fontSize(13).fontWeight(FontWeight.Bold).fontColor(this.c.indigoDeep)
            .width(24).height(30).textAlign(TextAlign.Center)
            .opacity(this.yearNextEnabled() ? 1 : 0.3)
            .onClick(() => { if (this.yearNextEnabled()) { this.setYear(this.yearIdx - 1); } })
        }.backgroundColor(this.c.indigoSoft).borderRadius(99).height(30)
      }.width('100%').margin({ top: 12, bottom: 10 })

      Grid() {
        ForEach(this.kpiItems(), (item: OvKpiParams) => {
          GridItem() {
            OvKpiCard({ p: item })
          }
        }, (item: OvKpiParams) => item.label)
      }.columnsTemplate('1fr 1fr').rowsGap(14).columnsGap(14).width('100%')
    }
  }

  @Builder
  BestBlock() {
    OvBestCard({
      p: {
        c: this.c, title: this.bestTitle(), sub: this.bestSub(),
        cells: this.bestCells(),
        onClick: () => {
          if (getStr(this.bestObj(), 'id').length > 0) {
            this.onOpenActivity(getStr(this.bestObj(), 'id'));
          }
        }
      } as OvBestParams
    })
  }

  @Builder
  GearBlock() {
    Column({ space: 0 }) {
      OvSectionTitle({ p: { c: this.c, title: '我的装备', sub: gearActiveRuleLabel(this.uiConfig, this.sportKey) } as OvSectionParams })
      Grid() {
        ForEach(this.gearCards(), (g: OvGearCardParams) => {
          GridItem() {
            OvGearCard({ p: g })
          }
        }, (g: OvGearCardParams) => g.name + g.rankText + String(this.gearVersion))
      }.columnsTemplate('1fr 1fr').rowsGap(8).columnsGap(8).width('100%')
    }
    .width('100%').padding(11)
    .backgroundColor(this.c.card).borderRadius(16)
    .border({ width: 1, color: this.c.line })
  }

  @Builder
  BarsBlock() {
    Column({ space: 10 }) {
      OvSectionTitle({ p: { c: this.c, title: '运动报告', sub: this.barsSub() } as OvSectionParams })
      Column({ space: 10 }) {
        Row() {
          Text(this.barsTitle()).fontSize(14).fontWeight(FontWeight.Bolder).fontColor(this.c.ink)
          Blank()
          Row({ space: 2 }) {
            Text('‹').fontSize(13).fontWeight(FontWeight.Bold).fontColor(this.c.indigoDeep)
              .width(24).height(30).textAlign(TextAlign.Center)
              .opacity(this.barYearPrevEnabled() ? 1 : 0.3)
              .onClick(() => { this.shiftBarYear(1); })
            Text(this.barYearLabel() + ' ▾').fontSize(12.5).fontWeight(FontWeight.Bold)
              .fontColor(this.c.indigoDeep).height(30).padding({ left: 8, right: 8 })
            Text('›').fontSize(13).fontWeight(FontWeight.Bold).fontColor(this.c.indigoDeep)
              .width(24).height(30).textAlign(TextAlign.Center)
              .opacity(this.barYearNextEnabled() ? 1 : 0.3)
              .onClick(() => { this.shiftBarYear(-1); })
          }.backgroundColor(this.c.indigoSoft).borderRadius(99).height(30)
        }.width('100%')

        OvYearBarsCanvas({ c: this.c, bars: this.yearBars(), chartHeight: 200 })

        Row({ space: 16 }) {
          Row({ space: 6 }) {
            Row().width(11).height(11).borderRadius(4)
              .linearGradient({ angle: 180, colors: [[this.c.indigo, 0], ['#818CF8', 1]] })
            Text(this.barsLegend()).fontSize(11).fontColor(this.c.ink2)
          }
          Row({ space: 6 }) {
            Row().width(11).height(11).borderRadius(4)
              .linearGradient({ angle: 180, colors: [[this.c.violet, 0], [this.c.pink, 1]] })
            Text('当前月').fontSize(11).fontColor(this.c.ink2)
          }
        }.width('100%').justifyContent(FlexAlign.Center)
      }
      .width('100%').padding(14)
      .backgroundColor(this.c.card).borderRadius(16)
      .border({ width: 1, color: this.c.line })
    }
  }

  @Builder
  MonthBlock() {
    Column({ space: 10 }) {
      Row() {
        Text('🗓️ 月度运动报告').fontSize(14).fontWeight(FontWeight.Bolder).fontColor(this.c.ink)
        Blank()
        Row({ space: 2 }) {
          Text('‹').fontSize(13).fontWeight(FontWeight.Bold).fontColor(this.c.indigoDeep)
            .width(24).height(30).textAlign(TextAlign.Center)
            .opacity(this.monthPrevEnabled() ? 1 : 0.3)
            .onClick(() => { this.shiftMonth(1); })
          Text(this.monthLabel() + ' ▾').fontSize(12.5).fontWeight(FontWeight.Bold)
            .fontColor(this.c.indigoDeep).height(30).padding({ left: 8, right: 8 })
          Text('›').fontSize(13).fontWeight(FontWeight.Bold).fontColor(this.c.indigoDeep)
            .width(24).height(30).textAlign(TextAlign.Center)
            .opacity(this.monthNextEnabled() ? 1 : 0.3)
            .onClick(() => { this.shiftMonth(-1); })
        }.backgroundColor(this.c.indigoSoft).borderRadius(99).height(30)
      }.width('100%')

      Grid() {
        ForEach(this.monthMetrics(), (m: OvMonthMetricParams) => {
          GridItem() {
            OvMonthMetricCard({ p: m })
          }
        }, (m: OvMonthMetricParams) => m.title)
      }.columnsTemplate('1fr 1fr').rowsGap(10).columnsGap(10).width('100%')

      Column().width('100%').height(1).backgroundColor(this.c.line).margin({ top: 6 })
      Text(this.weekTitle()).fontSize(11.5).fontWeight(FontWeight.Bold)
        .fontColor(this.c.ink2).width('100%')
      OvWeekBarsCanvas({ c: this.c, bars: this.weekBars(), chartHeight: 138 })
    }
    .width('100%').padding(14)
    .backgroundColor(this.c.card).borderRadius(16)
    .border({ width: 1, color: this.c.line })
  }

  @Builder
  LoadBlock() {
    Column({ space: 10 }) {
      Row() {
        Text('⚡ 训练状态').fontSize(14).fontWeight(FontWeight.Bolder).fontColor(this.c.ink)
        Blank()
        Text(this.loadDateText()).fontSize(10.5).fontWeight(FontWeight.Bold)
          .fontColor(this.c.ink2).backgroundColor(this.c.card2)
          .border({ width: 1, color: this.c.line })
          .padding({ left: 10, right: 10, top: 4, bottom: 4 }).borderRadius(99)
      }.width('100%')

      OvLoadChartCanvas({ c: this.c, points: this.loadPoints(), chartHeight: 210 })

      Row({ space: 8 }) {
        ForEach(this.loadChips(), (chip: OvLoadChipParams) => {
          OvLoadChip({ p: chip })
        }, (chip: OvLoadChipParams) => chip.label)
      }.width('100%')

      Text(this.statusText()).fontSize(12).fontWeight(FontWeight.Bold)
        .fontColor(this.statusInk()).backgroundColor(this.statusBg())
        .padding({ left: 12, right: 12, top: 11, bottom: 11 })
        .borderRadius(12).width('100%').lineHeight(18)
    }
    .width('100%').padding(14)
    .backgroundColor(this.c.card).borderRadius(16)
    .border({ width: 1, color: this.c.line })
  }

  @Builder
  RecentBlock() {
    Column({ space: 0 }) {
      OvSectionTitle({
        p: { c: this.c, title: '近期活动', sub: this.recentHint() } as OvSectionParams
      })
      Column({ space: 9 }) {
        ForEach(this.recentActs(), (a: Activity) => {
          Row({ space: 12 }) {
            Column({ space: 0 }) {
              Text(this.fmt1(a.km)).fontSize(15).fontWeight(FontWeight.Bolder).fontColor('#FFFFFF')
              Text('km').fontSize(9).fontWeight(FontWeight.Bold).fontColor('#FFFFFF').opacity(0.9)
            }
            .width(46).height(46).borderRadius(14)
            .alignItems(HorizontalAlign.Center).justifyContent(FlexAlign.Center)
            .linearGradient({ angle: 145, colors: this.actBadgeColors(a) })

            Column({ space: 4 }) {
              Row({ space: 6 }) {
                Text(a.name.length > 0 ? a.name : a.date).fontSize(13).fontWeight(FontWeight.Bolder)
                  .fontColor(this.c.ink).maxLines(1)
                  .textOverflow({ overflow: TextOverflow.Ellipsis })
                Text(this.curSportLabel()).fontSize(9.5).fontWeight(FontWeight.Bold)
                  .fontColor(this.typeTagInk(a.tss)).backgroundColor(this.typeTagBg(a.tss))
                  .padding({ left: 7, right: 7, top: 2, bottom: 2 }).borderRadius(99)
              }.width('100%')
              Text(a.date + ' · ' + fmtDurClock(a.durS) + ' · 均心率 '
                + (a.hr > 0 ? String(Math.round(a.hr)) : '--') + ' bpm')
                .fontSize(11).fontWeight(FontWeight.Medium).fontColor(this.c.ink3).maxLines(1)
                .textOverflow({ overflow: TextOverflow.Ellipsis })
            }.layoutWeight(1).alignItems(HorizontalAlign.Start)
          }
          .width('100%').padding({ left: 14, right: 14, top: 11, bottom: 11 })
          .backgroundColor(this.c.card2).borderRadius(14)
          .border({ width: 1, color: this.c.line })
          .onClick(() => { this.onOpenActivity(a.id); })
        }, (a: Activity) => a.id)
      }
      .width('100%').padding(14)
      .backgroundColor(this.c.card).borderRadius(16)
      .border({ width: 1, color: this.c.line })
    }
  }

  @Builder
  PlanBlock() {
    Column({ space: 10 }) {
      Row() {
        Text('📅 赛前训练计划').fontSize(14).fontWeight(FontWeight.Bolder).fontColor(this.c.ink)
        Blank()
      }.width('100%')
      Column({ space: 10 }) {
        ForEach(this.planEvents(), (e: EventPlan) => {
          Row({ space: 10 }) {
            Text(this.planIcon(e)).fontSize(15).width(32).height(32).borderRadius(16)
              .backgroundColor(this.c.indigoSoft).textAlign(TextAlign.Center)
            Column({ space: 3 }) {
              Row({ space: 8 }) {
                Text(e.name).fontSize(12.5).fontWeight(FontWeight.Bolder)
                  .fontColor(this.c.ink).layoutWeight(1).maxLines(1)
                  .textOverflow({ overflow: TextOverflow.Ellipsis })
                Text(e.date.slice(5).replace('-', '/') + ' 周' + this.planWeekday(e.date))
                  .fontSize(10.5).fontColor(this.c.ink3)
              }.width('100%')
              if (e.description.length > 0) {
                Text(e.description.split('\n').join(' · ').slice(0, 110))
                  .fontSize(11).fontColor(this.c.ink2).lineHeight(16).maxLines(3)
              }
            }.layoutWeight(1).alignItems(HorizontalAlign.Start)
          }.width('100%').padding({ left: 12, right: 12, top: 10, bottom: 10 })
            .backgroundColor(this.c.card2).borderRadius(14)
            .border({ width: 1, color: this.c.line })
            .onClick(() => { this.onOpenPlan(e); })
        }, (e: EventPlan) => e.id)
      }.width('100%')
    }
    .width('100%').padding(14)
    .backgroundColor(this.c.card).borderRadius(16)
    .border({ width: 1, color: this.c.line })
  }

  @Builder
  HealthBlock() {
    Column({ space: 10 }) {
      Row() {
        Text('💚 身体状态').fontSize(14).fontWeight(FontWeight.Bolder).fontColor(this.c.ink)
        Blank()
        Text('近 30 天').fontSize(10.5).fontWeight(FontWeight.Bold)
          .fontColor(this.c.ink2).backgroundColor(this.c.card2)
          .border({ width: 1, color: this.c.line })
          .padding({ left: 10, right: 10, top: 4, bottom: 4 }).borderRadius(99)
      }.width('100%')

      Column({ space: 11 }) {
        ForEach(this.wellItems(), (it: OvWellSparkParams) => {
          OvWellCard({ p: it })
        }, (it: OvWellSparkParams) => it.label)
      }.width('100%')

      Text(this.wellNote()).fontSize(11).fontWeight(FontWeight.Medium)
        .fontColor(this.c.ink2).lineHeight(18).width('100%')
    }
    .width('100%').padding(14)
    .backgroundColor(this.c.card).borderRadius(16)
    .border({ width: 1, color: this.c.line })
  }

  @Builder
  ModuleFor(key: string) {
    if (key === 'kpi') {
      this.KpiBlock()
    } else if (key === 'best') {
      this.BestBlock()
    } else if (key === 'gear') {
      this.GearBlock()
    } else if (key === 'bars') {
      this.BarsBlock()
    } else if (key === 'month') {
      this.MonthBlock()
    } else if (key === 'load') {
      this.LoadBlock()
    } else if (key === 'recent') {
      this.RecentBlock()
    } else if (key === 'plan') {
      this.PlanBlock()
    } else if (key === 'health') {
      this.HealthBlock()
    }
  }

  build() {
    Column() {
      if (this.dash === undefined) {
        StateBox({ c: this.c, text: '正在加载工作台数据…', loading: true })
      } else {
        Scroll() {
          Column({ space: 14 }) {
            ForEach(this.moduleOrder(), (key: string) => {
              if (this.visible(key)) {
                if (key === 'gear') {
                  if (this.gearCards().length > 0) {
                    this.ModuleFor(key)
                  }
                } else {
                  this.ModuleFor(key)
                }
              }
            }, (key: string) => key)
            Text(this.footerText()).fontSize(10.5).fontWeight(FontWeight.Medium)
              .fontColor(this.c.ink3).textAlign(TextAlign.Center)
              .width('100%').margin({ top: 12, bottom: 8 })
          }
          .padding({ left: 12, right: 12, top: 12, bottom: 24 })
        }
        .width('100%').layoutWeight(1)
      }
    }
    .width('100%').height('100%')
    .backgroundColor(this.c.bg)
  }
}

function todayStr(): string {
  const d: Date = new Date();
  return String(d.getFullYear()) + '-' + String(d.getMonth() + 1).padStart(2, '0')
    + '-' + String(d.getDate()).padStart(2, '0');
}
