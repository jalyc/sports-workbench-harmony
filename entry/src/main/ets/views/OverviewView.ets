import { PaletteColors, SPORT_ICON } from '../common/Constants';
import { fmtKm, fmtNum, fmtDurClock, fmtPace, fmtDateShort, todayIso } from '../common/Format';
import { JsonObj, getStr, getStrArr, getNum, getArr, getObj, getBool } from '../common/JsonUtil';
import { Dashboard, Activity, EventPlan, SportMeta, WellnessPoint, eventFromJson, wellnessFromJson } from '../data/Models';
import { DataRepository } from '../data/DataRepository';
import { SectionTitle, KpiCell, StateBox, AuthImage } from '../components/CommonComponents';
import { BarChartCanvas, ChartPoint, LineChartCanvas } from '../components/charts/Charts';

/** 首页 KPI 卡（与网页版 renderKPI 四张卡结构一致） */
export interface KpiCardItem {
  icon: string;
  iconBg: string;
  trend: string;
  trendBg: string;
  trendInk: string;
  val: string;
  unit: string;
  label: string;
  sub: string;
}

/** 最佳成绩卡数据格（7 个指标 + 使用装备 = 8 格） */
export interface BestCell {
  label: string;
  value: string;
}

/** 首页装备缩略卡 */
export interface GearThumb {
  id: string;
  name: string;
  km: string;
  imagePath: string;
}

/** 运动总览：与网页版 view-overview 逐模块对齐（hero + 类型/年份切换 + KPI + 最佳成绩 + 装备 + 月柱状 + 月报 + 负荷 + 最近活动 + 计划 + 健康） */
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
  @State yearReady: boolean = false;
  @State showMore: boolean = false;
  @State dash: Dashboard | undefined = undefined;
  private heroGradient: Array<[ResourceColor, number]> = [
    ['#4F46E5', 0], ['#7C3AED', 0.45], ['#A855F7', 1]
  ];

  aboutToAppear(): void {
    this.onVersion();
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
    return getBool(mods as JsonObj, key, true);
  }

  private sportMeta(): JsonObj {
    const d: Dashboard | undefined = this.dash;
    if (d === undefined) {
      return {} as JsonObj;
    }
    for (let i = 0; i < d.sportList.length; i++) {
      if (d.sportList[i].key === this.sportKey) {
        return getObj(d.sportMetaEffective, this.sportKey);
      }
    }
    return getObj(d.sportMetaEffective, this.sportKey);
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

  private filteredActs(): Array<Activity> {
    const d: Dashboard | undefined = this.dash;
    if (d === undefined) {
      return [];
    }
    if (this.sportKey === 'ALL') {
      return d.activities;
    }
    const out: Array<Activity> = [];
    for (let i = 0; i < d.activities.length; i++) {
      if (d.activities[i].type === this.sportKey || d.activities[i].type.toLowerCase() === this.sportKey.toLowerCase()) {
        out.push(d.activities[i]);
      }
    }
    return out;
  }

  /** 与网页版 curBucket 一致：当前类型桶，缺省回退 ALL */
  private bucket(): JsonObj {
    const d: Dashboard | undefined = this.dash;
    if (d === undefined) {
      return {} as JsonObj;
    }
    const key: string = this.sportKey;
    const hit: Object | undefined = d.bySport[key];
    if (hit !== undefined && hit !== null && typeof hit === 'object') {
      return this.asJsonObj(hit);
    }
    const allHit: Object | undefined = d.bySport['ALL'];
    return allHit === undefined ? ({} as JsonObj) : this.asJsonObj(allHit);
  }

  /** 与网页版 activeYears 一致：桶级 years，空则顶层 years */
  private activeYears(): Array<JsonObj> {
    const b: JsonObj = this.bucket();
    const ys: Array<JsonObj> = getArr(b, 'years');
    if (ys.length > 0) {
      return ys;
    }
    const d: Dashboard | undefined = this.dash;
    return d === undefined ? [] : d.years;
  }

  private isAllYears(): boolean {
    return this.yearIdx === 0;
  }

  /** 与网页版 allYearsObj 一致：所有年度求和、极值取最大、月份按月份号跨年合并 */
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
        const k: string = String(getNum(m, 'month'));
        if (k === '0') {
          continue;
        }
        let t: JsonObj | undefined = monthMap[k];
        if (t === undefined) {
          t = {
            'month': getNum(m, 'month'),
            'label': getStr(m, 'label'),
            'count': 0, 'dist': 0, 'tss': 0, 'hours': 0
          } as JsonObj;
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
      t['tss'] = Math.round(getNum(t, 'tss'));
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
      'pb': pb === undefined ? {} as JsonObj : pb
    } as JsonObj;
  }

  /** 与网页版 curYearObj 一致 */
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

  private heroPlan(): EventPlan | undefined {
    const d: Dashboard | undefined = this.dash;
    if (d === undefined) {
      return undefined;
    }
    const today: string = todayIso();
    for (let i = 0; i < d.events.length; i++) {
      if (d.events[i].date >= today && d.events[i].category !== 'race') {
        return d.events[i];
      }
    }
    return undefined;
  }

  private heroPlanSafe(): EventPlan {
    const p: EventPlan | undefined = this.heroPlan();
    return p === undefined ? eventFromJson({} as JsonObj) : p;
  }

  private monthBars(): Array<ChartPoint> {
    const y: JsonObj = this.curYearObj();
    const src: Array<JsonObj> = getArr(y, 'months');
    const out: Array<ChartPoint> = [];
    for (let i = 0; i < src.length; i++) {
      out.push({
        label: getStr(src[i], 'label', String(i + 1)),
        value: getNum(src[i], 'dist', getNum(src[i], 'km', 0))
      });
    }
    return out;
  }

  private trendPoints(): Array<ChartPoint> {
    const d: Dashboard | undefined = this.dash;
    if (d === undefined) {
      return [];
    }
    const out: Array<ChartPoint> = [];
    const n: number = Math.min(30, d.load.length);
    for (let i = d.load.length - n; i < d.load.length; i++) {
      out.push({ label: d.load[i].date, value: d.load[i].ctl, extra: d.load[i].atl });
    }
    return out;
  }

  /** 与网页版 renderKPI 完全对齐：4 张卡 + 图标/角标/副指标胶囊 */
  private kpiItems(): Array<KpiCardItem> {
    const y: JsonObj = this.curYearObj();
    const meta: JsonObj = this.sportMeta();
    const isDist: boolean = getBool(meta, 'is_distance', false);
    const sportName: string = getStr(meta, 'label', '运动');
    const lead: string = this.isAllYears() ? '' : (getStr(y, 'label') + ' ');
    const subj: string = sportName.indexOf('全部') >= 0 ? sportName : (lead + sportName);
    const loadLabel: string = lead + '训练负荷 TSS';
    const trendWord: string = this.isAllYears() ? '全部' : '年度';
    const topMonth: JsonObj = getObj(y, 'top_month');
    const topSub: string = getStr(topMonth, 'label').length > 0
      ? (getStr(topMonth, 'label') + ' ' + fmtNum(getNum(topMonth, 'count')) + ' 次最多') : '';
    const sub1: string = isDist
      ? (getNum(y, 'longest_km') > 0 ? ('单次最长 ' + fmtNum(getNum(y, 'longest_km'), 1) + ' 公里') : '')
      : (getNum(y, 'max_tss') > 0 ? ('单次最大负荷 ' + fmtNum(getNum(y, 'max_tss'))) : '');
    const cards: Array<KpiCardItem> = [];
    if (isDist) {
      cards.push({
        icon: '📏', iconBg: '#EEF2FF', trend: trendWord, trendBg: '#E0E7FF', trendInk: '#4338CA',
        val: fmtNum(getNum(y, 'dist'), 1), unit: 'km', label: subj + '总里程', sub: sub1
      });
    } else {
      cards.push({
        icon: '⏱️', iconBg: '#EEF2FF', trend: trendWord, trendBg: '#E0E7FF', trendInk: '#4338CA',
        val: fmtNum(getNum(y, 'hours'), 1), unit: 'h', label: subj + '总时长', sub: sub1
      });
    }
    cards.push({
      icon: '🏃', iconBg: '#FDF2F8', trend: '活跃', trendBg: '#FCE7F3', trendInk: '#BE185D',
      val: fmtNum(getNum(y, 'count')), unit: '次', label: subj + '次数', sub: topSub
    });
    cards.push({
      icon: '⏱️', iconBg: '#ECFEFF', trend: '累计', trendBg: '#CFFAFE', trendInk: '#0E7490',
      val: fmtNum(getNum(y, 'hours'), 1), unit: '小时', label: '累计运动时长',
      sub: getNum(y, 'longest_dur_s') > 0 ? ('单次最长 ' + fmtDurClock(getNum(y, 'longest_dur_s'))) : ''
    });
    cards.push({
      icon: '⚡', iconBg: '#FFF7ED', trend: '负荷', trendBg: '#FFEDD5', trendInk: '#C2410C',
      val: fmtNum(getNum(y, 'tss')), unit: '', label: loadLabel,
      sub: getNum(y, 'max_tss') > 0 ? ('单次最大负荷 ' + fmtNum(getNum(y, 'max_tss'))) : ''
    });
    const kc: Object | undefined = this.uiConfig['kpi_cards'];
    if (kc === undefined || kc === null || typeof kc !== 'object' || Array.isArray(kc)) {
      return cards;
    }
    const cfg: JsonObj = kc as JsonObj;
    const keys: Array<string> = ['primary', 'count', 'hours', 'tss'];
    const out: Array<KpiCardItem> = [];
    for (let i = 0; i < cards.length; i++) {
      const flag: Object | undefined = cfg[keys[i]];
      if (flag !== false && flag !== 'false') {
        out.push(cards[i]);
      }
    }
    return out.length > 0 ? out : cards;
  }

  /** 与网页版 renderBestCard 一致：桶级 pb.best 而非遍历规则对象 */
  private pbObj(): JsonObj {
    const b: JsonObj = this.bucket();
    const y: JsonObj = this.curYearObj();
    const yPb: Object | undefined = y['pb'];
    const bPb: Object | undefined = b['pb'];
    let pick: Object | undefined = this.isAllYears() ? bPb : (yPb !== undefined && yPb !== null ? yPb : bPb);
    if (pick === undefined || pick === null || typeof pick !== 'object') {
      pick = bPb;
    }
    return pick === undefined || pick === null ? ({} as JsonObj) : this.asJsonObj(pick);
  }

  private bestObj(): JsonObj {
    return getObj(this.pbObj(), 'best');
  }

  private bestTitle(): string {
    return this.isAllYears() ? '历史最好成绩' : '年度最好成绩';
  }

  private bestSub(): string {
    const meta: JsonObj = this.sportMeta();
    const pbObj: JsonObj = this.pbObj();
    let primary: string = getStr(pbObj, 'primary');
    if (primary.length === 0) {
      const kind: string = getStr(meta, 'pb_kind', 'pace');
      primary = kind === 'tss' ? '最大负荷' : (kind === 'speed' ? '最快速度' : (kind === 'km' ? '最长距离' : '最快配速'));
    }
    const label: string = primary === '最大负荷' ? '最大负荷'
      : (primary === '最快速度' ? '最快速度'
        : (primary === '最长距离' ? '最长距离'
          : (primary === '最长时长' ? '最长时长'
            : (primary === '最多爬升' ? '最多爬升' : '最快配速'))));
    return this.isAllYears() ? ('全部历史 · ' + label) : (getStr(this.curYearObj(), 'label') + ' 赛季 · ' + label);
  }

  private dashOrEmpty(): string {
    return '--';
  }

  private bestCells(): Array<BestCell> {
    const best: JsonObj = this.bestObj();
    const meta: JsonObj = this.sportMeta();
    const pbKind: string = getStr(meta, 'pb_kind', 'pace');
    const isDist: boolean = getBool(meta, 'is_distance', false);
    const sn: string = getStr(meta, 'label', '运动');
    const out: Array<BestCell> = [];
    if (getStr(best, 'id').length > 0) {
      const dur: string = getNum(best, 'dur_s') > 0
        ? fmtDurClock(getNum(best, 'dur_s'))
        : (getNum(best, 'min') > 0
          ? (String(Math.floor(getNum(best, 'min') / 60)) + 'h' + String(Math.floor(getNum(best, 'min')) % 60) + 'm')
          : this.dashOrEmpty());
      const speed: string = (getNum(best, 'km') > 0 && getNum(best, 'min') > 0)
        ? fmtNum(getNum(best, 'km') * 60 / getNum(best, 'min'), 1) : this.dashOrEmpty();
      if (pbKind === 'tss' && !isDist) {
        out.push({ label: '📅 运动时间', value: fmtDateShort(getStr(best, 'date')) });
        out.push({ label: '⏱️ 运动时长', value: dur });
        out.push({ label: '⚡ 训练负荷', value: this.valOrDefault(getNum(best, 'tss'), ' TSS') });
        out.push({ label: '❤️ 平均心率', value: this.valOrDefault(getNum(best, 'hr'), ' bpm') });
        out.push({ label: '🔥 消耗', value: this.valOrDefault(getNum(best, 'cal'), ' kcal') });
        out.push({ label: '💓 最大心率', value: this.valOrDefault(getNum(best, 'max_hr'), ' bpm') });
      } else {
        if (this.sportKey === 'ALL' && getStr(best, 'type').length > 0) {
          out.push({ label: '🏅 运动类型', value: getStr(best, 'type') });
        }
        out.push({ label: '📅 运动时间', value: fmtDateShort(getStr(best, 'date')) });
        out.push({ label: '📏 ' + sn + '距离', value: this.valOrDefault(getNum(best, 'km'), ' km') });
        if (pbKind === 'speed') {
          out.push({ label: '🚴 平均速度', value: speed + ' km/h' });
        } else {
          out.push({ label: '⌚ 平均配速', value: this.paceText(getNum(best, 'pace')) + ' /km' });
        }
        out.push({ label: '❤️ 平均心率', value: this.valOrDefault(getNum(best, 'hr'), ' bpm') });
        if (pbKind !== 'speed') {
          out.push({ label: '👣 平均步频', value: this.valOrDefault(getNum(best, 'cadence'), ' spm') });
          out.push({ label: '📐 平均步幅', value: this.valOrDefault(getNum(best, 'stride'), ' m') });
        }
        out.push({ label: '⏱️ 运动时长', value: dur });
      }
      const target: number = getNum(this.uiConfig, 'pb_cell_count', 8);
      const maxData: number = target > 2 ? target - 1 : 7;
      const extras: Array<BestCell> = pbKind === 'speed'
        ? [
          { label: '⚡ 训练负荷', value: this.valOrDefault(getNum(best, 'tss'), ' TSS') },
          { label: '🔥 消耗', value: this.valOrDefault(getNum(best, 'cal'), ' kcal') },
          { label: '📊 强度系数', value: this.valOrDefault(getNum(best, 'intensity'), '') },
          { label: '💓 最大心率', value: this.valOrDefault(getNum(best, 'max_hr'), ' bpm') }
        ]
        : [
          { label: '📊 强度系数', value: this.valOrDefault(getNum(best, 'intensity'), '') },
          { label: '⚡ 训练负荷', value: this.valOrDefault(getNum(best, 'tss'), ' TSS') },
          { label: '🔥 消耗', value: this.valOrDefault(getNum(best, 'cal'), ' kcal') },
          { label: '💓 最大心率', value: this.valOrDefault(getNum(best, 'max_hr'), ' bpm') }
        ];
      for (let i = 0; i < extras.length && out.length < maxData; i++) {
        let dup: boolean = false;
        for (let j = 0; j < out.length; j++) {
          if (out[j].label.indexOf(extras[i].label.slice(2)) >= 0) {
            dup = true;
          }
        }
        if (!dup) {
          out.push(extras[i]);
        }
      }
      const gearName: string = getStr(best, 'gear_name');
      out.push({ label: '👟 使用装备', value: gearName.length > 0
        ? (getStr(best, 'gear_short').length > 0 ? getStr(best, 'gear_short') : gearName) : '未指定' });
    } else {
      out.push({ label: '暂无 PB 数据', value: '--' });
    }
    return out;
  }

  private valOrDefault(v: number, unit: string): string {
    if (!Number.isFinite(v) || v <= 0) {
      return this.dashOrEmpty();
    }
    return fmtNum(v, unit === ' m' ? 1 : 0) + unit;
  }

  private paceText(v: number): string {
    if (!Number.isFinite(v) || v <= 0) {
      return this.dashOrEmpty();
    }
    return fmtPace(v);
  }

  private gearThumbs(): Array<GearThumb> {
    const gears: Array<JsonObj> = DataRepository.getInstance().getGears();
    const out: Array<GearThumb> = [];
    for (let i = 0; i < gears.length && out.length < 6; i++) {
      const g: JsonObj = gears[i];
      if (getBool(g, 'retired')) {
        continue;
      }
      const id: string = getStr(g, 'id');
      out.push({
        id: id,
        name: getStr(g, 'alias').length > 0 ? getStr(g, 'alias') : getStr(g, 'name'),
        km: fmtKm(getNum(g, 'km'), 0) + ' km',
        imagePath: getBool(g, 'has_image') ? ('/api/gear/image/' + encodeURIComponent(id)) : ''
      });
    }
    return out;
  }

  private monthReports(): Array<JsonObj> {
    const b: JsonObj = this.bucket();
    const ms: Array<JsonObj> = getArr(b, 'months_report');
    const d: Dashboard | undefined = this.dash;
    const src: Array<JsonObj> = ms.length > 0 ? ms : (d === undefined ? [] : d.monthsReport);
    if (src.length <= 3) {
      return src;
    }
    const out: Array<JsonObj> = [];
    for (let i = src.length - 3; i < src.length; i++) {
      out.push(src[i]);
    }
    return out;
  }

  private wellnessSafe(): WellnessPoint {
    const w: WellnessPoint | undefined = this.lastWellness();
    return w === undefined ? wellnessFromJson({} as JsonObj) : w;
  }

  /** 网页版 .sport-switch + .year-switch：内嵌在「数据总览」标题行右侧 */
  @Builder
  SportYearControls() {
    Row({ space: 6 }) {
      Select(this.sportSelectOptions())
        .selected(this.sportSelectIdx())
        .value(this.sportLabel(this.sportKey))
        .onSelect((idx: number, _v: string) => {
          const d: Dashboard | undefined = this.dash;
          if (d !== undefined && idx >= 0 && idx < d.sportList.length) {
            this.sportKey = d.sportList[idx].key;
            this.yearIdx = getStr(this.uiConfig, 'default_year_mode', 'latest') === 'all' ? 0 : 1;
          }
        })
        .backgroundColor(this.c.indigoSoft)
        .fontColor(this.c.indigo)
        .height(30)
        .width(112)
      Row({ space: 2 }) {
        Text('‹').fontSize(14).fontColor(this.c.indigo).width(20).height(28).textAlign(TextAlign.Center)
          .onClick(() => { if (this.yearIdx > 0) { this.yearIdx--; } })
        Text(this.yearOptions()[this.yearIdx] ?? '全部').fontSize(12).fontWeight(FontWeight.Bold)
          .fontColor(this.c.indigo).padding({ left: 4, right: 4 })
        Text('›').fontSize(14).fontColor(this.c.indigo).width(20).height(28).textAlign(TextAlign.Center)
          .onClick(() => { if (this.yearIdx < this.yearOptions().length - 1) { this.yearIdx++; } })
      }.backgroundColor(this.c.indigoSoft).borderRadius(99).height(30)
    }
  }

  private sportSelectOptions(): Array<SelectOption> {
    const out: Array<SelectOption> = [];
    const d: Dashboard | undefined = this.dash;
    if (d !== undefined && d.sportList.length > 0) {
      for (let i = 0; i < d.sportList.length; i++) {
        const s: SportMeta = d.sportList[i];
        const opt: SelectOption = { value: s.icon + ' ' + s.label };
        out.push(opt);
      }
    } else {
      const first: SelectOption = { value: '🏟️ 全部运动' };
      out.push(first);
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

  @Builder
  CardKpi(p: KpiCardItem) {
    Column({ space: 6 }) {
      Row() {
        Text(p.icon).fontSize(19).width(36).height(36).textAlign(TextAlign.Center)
          .backgroundColor(p.iconBg).borderRadius(11)
        Blank()
        Text(p.trend).fontSize(10).fontWeight(FontWeight.Bold).fontColor(p.trendInk)
          .backgroundColor(p.trendBg).padding({ left: 8, right: 8, top: 3, bottom: 3 }).borderRadius(99)
      }.width('100%')
      Row({ space: 3 }) {
        Text(p.val).fontSize(25).fontWeight(FontWeight.Bold).fontColor(this.c.ink).maxLines(1)
        if (p.unit.length > 0) {
          Text(p.unit).fontSize(12).fontColor(this.c.sub)
        }
      }.width('100%')
      Text(p.label).fontSize(11).fontColor(this.c.sub).maxLines(1).textOverflow({ overflow: TextOverflow.Ellipsis })
      if (p.sub.length > 0) {
        Text(p.sub).fontSize(10).fontColor(this.c.sub).maxLines(1)
          .textOverflow({ overflow: TextOverflow.Ellipsis })
          .backgroundColor(this.c.primarySoft).padding({ left: 8, right: 8, top: 3, bottom: 3 }).borderRadius(99)
      }
    }
    .width('100%').padding(13)
    .backgroundColor(this.c.card).borderRadius(16)
    .border({ width: 1, color: this.c.line })
  }

  @Builder
  KpiSectionHead() {
    Row({ space: 9 }) {
      Circle().width(9).height(9).fill(this.c.primary)
      Text('数据总览').fontSize(16).fontWeight(FontWeight.Bolder).fontColor(this.c.ink)
      Blank()
      this.SportYearControls()
    }.width('100%').margin({ top: 12, bottom: 10 })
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
                if (key === 'kpi') {
                  Column({ space: 10 }) {
                    this.KpiSectionHead()
                    Grid() {
                      ForEach(this.kpiItems(), (item: KpiCardItem) => {
                        GridItem() {
                          this.CardKpi(item)
                        }
                      }, (item: KpiCardItem) => item.label)
                    }.columnsTemplate('1fr 1fr').rowsGap(10).columnsGap(10).width('100%')
                  }
                } else if (key === 'best') {
                  Column({ space: 10 }) {
                    Row() {
                      Text('🏆 ' + this.bestTitle()).fontSize(13).fontWeight(FontWeight.Bold)
                        .fontColor('#B45309').backgroundColor('#FDE68A')
                        .padding({ left: 10, right: 10, top: 5, bottom: 5 }).borderRadius(99)
                      Blank()
                      Text(this.bestSub()).fontSize(11).fontColor(this.c.ink3)
                    }.width('100%')
                    Grid() {
                      ForEach(this.bestCells(), (cell: BestCell) => {
                        GridItem() {
                          Column({ space: 3 }) {
                            Text(cell.label).fontSize(10).fontColor(this.c.ink3).maxLines(1)
                              .textOverflow({ overflow: TextOverflow.Ellipsis })
                            Text(cell.value).fontSize(12.5).fontWeight(FontWeight.Bold)
                              .fontColor(this.c.primary).maxLines(1)
                              .textOverflow({ overflow: TextOverflow.Ellipsis })
                          }
                          .width('100%').padding({ left: 6, right: 6, top: 8, bottom: 8 })
                          .backgroundColor(this.c.card2).borderRadius(10)
                          .border({ width: 1, color: this.c.line })
                        }
                      }, (cell: BestCell) => cell.label)
                    }.columnsTemplate('1fr 1fr').rowsGap(8).columnsGap(8).width('100%')
                  }
                  .padding(14).backgroundColor(this.c.card).borderRadius(16)
                  .border({ width: 1, color: '#FCD34D' })
                  .onClick(() => {
                    const id: string = getStr(this.bestObj(), 'id');
                    if (id.length > 0) {
                      this.onOpenActivity(id);
                    }
                  })
                } else if (key === 'gear') {
                  Column({ space: 10 }) {
                    SectionTitle({ c: this.c, title: '我的装备', sub: this.gearThumbs().length + ' 件' })
                    Grid() {
                      ForEach(this.gearThumbs(), (g: GearThumb) => {
                        GridItem() {
                          Column({ space: 6 }) {
                            AuthImage({ c: this.c, path: g.imagePath, imgWidth: 46, imgHeight: 46, radius: 12 })
                            Text(g.name).fontSize(11).fontColor(this.c.ink).maxLines(1)
                              .textOverflow({ overflow: TextOverflow.Ellipsis })
                            Text(g.km).fontSize(10).fontColor(this.c.ink3)
                          }
                          .width('100%').padding(10)
                          .backgroundColor(this.c.card2).borderRadius(12)
                          .onClick(() => { this.onOpenGear(g.id); })
                        }
                      }, (g: GearThumb) => g.id)
                    }.columnsTemplate('1fr 1fr').rowsGap(8).columnsGap(8).width('100%')
                  }
                  .padding(14).backgroundColor(this.c.card).borderRadius(16)
                  .border({ width: 1, color: this.c.line })
                } else {
                  Column({ space: 10 }) {
                    if (key === 'bars') {
                      Row({ space: 8 }) {
                        Text('📊 每月运动量').fontSize(14).fontWeight(FontWeight.Bolder).fontColor(this.c.ink)
                        Blank()
                      }.width('100%')
                      BarChartCanvas({ c: this.c, points: this.monthBars(), chartHeight: 170 })
                      Row({ space: 14 }) {
                        Row({ space: 5 }) {
                          Row().width(10).height(10).backgroundColor(this.c.primary).borderRadius(3)
                          Text('月度运动量').fontSize(10).fontColor(this.c.ink3)
                        }
                        Row({ space: 5 }) {
                          Row().width(10).height(10).backgroundColor('#EC4899').borderRadius(3)
                          Text('当前月').fontSize(10).fontColor(this.c.ink3)
                        }
                      }
                    } else if (key === 'month') {
                      Row({ space: 8 }) {
                        Text('🗓️ 月度运动报告').fontSize(14).fontWeight(FontWeight.Bolder).fontColor(this.c.ink)
                        Blank()
                      }.width('100%')
                      ForEach(this.monthReports(), (m: JsonObj) => {
                        Row({ space: 8 }) {
                          Text(getStr(m, 'label')).fontSize(13).fontColor(this.c.ink).layoutWeight(1)
                          Text(fmtKm(getNum(m, 'dist')) + ' km').fontSize(14).fontWeight(FontWeight.Bold)
                            .fontColor(this.c.primary)
                          Text('›').fontSize(16).fontColor(this.c.ink3)
                        }
                        .width('100%').padding(10).backgroundColor(this.c.card2).borderRadius(10)
                        .onClick(() => { this.onOpenReport('month', getStr(m, 'label')); })
                      }, (m: JsonObj) => getStr(m, 'label'))
                    } else if (key === 'load') {
                      Row({ space: 8 }) {
                        Text('⚡ 训练状态').fontSize(14).fontWeight(FontWeight.Bolder).fontColor(this.c.ink)
                        Blank()
                        Text('CTL / ATL / TSB').fontSize(11).fontColor(this.c.ink2)
                          .backgroundColor(this.c.card2).borderRadius(99)
                          .padding({ left: 8, right: 8, top: 3, bottom: 3 })
                      }.width('100%')
                      LineChartCanvas({ c: this.c, points: this.trendPoints(), chartHeight: 150, showSecond: true })
                    } else if (key === 'recent') {
                      Row({ space: 8 }) {
                        Text('📝 近期活动').fontSize(14).fontWeight(FontWeight.Bolder).fontColor(this.c.ink)
                        Blank()
                        Text(this.showMore ? '点击收起' : '最近 ' + String(getNum(this.uiConfig, 'recent_count', 7)) + ' 次')
                          .fontSize(11).fontColor(this.c.ink3)
                      }.width('100%')
                      ForEach(this.filteredActs().slice(0, this.showMore ? 40 : Math.max(1, getNum(this.uiConfig, 'recent_count', 7))), (a: Activity) => {
                        Row({ space: 10 }) {
                          Text(SPORT_ICON[a.type] ?? '🏅').fontSize(20)
                          Column({ space: 2 }) {
                            Text(a.name.length > 0 ? a.name : a.date).fontSize(13).fontColor(this.c.ink).maxLines(1)
                            Text(a.date + ' · ' + fmtDurClock(a.durS)).fontSize(11).fontColor(this.c.ink3)
                          }.layoutWeight(1).alignItems(HorizontalAlign.Start)
                          Column({ space: 2 }) {
                            Text(fmtKm(a.km) + ' km').fontSize(14).fontWeight(FontWeight.Bold).fontColor(this.c.ink)
                            if (a.paceS > 0) {
                              Text(fmtPace(a.paceS) + '/km').fontSize(11).fontColor(this.c.ink3)
                            }
                          }.alignItems(HorizontalAlign.End)
                        }
                        .width('100%').padding(10).backgroundColor(this.c.card2).borderRadius(12)
                        .onClick(() => { this.onOpenActivity(a.id); })
                      }, (a: Activity) => a.id)
                      Button(this.showMore ? '收起' : '加载更多')
                        .width('100%').height(36).fontSize(13)
                        .backgroundColor(this.c.primarySoft).fontColor(this.c.primary)
                        .onClick(() => { this.showMore = !this.showMore; })
                    } else if (key === 'plan') {
                      Row({ space: 8 }) {
                        Text('📅 赛前训练计划').fontSize(14).fontWeight(FontWeight.Bolder).fontColor(this.c.ink)
                        Blank()
                      }.width('100%')
                      ForEach(this.upcomingPlans(), (p: EventPlan) => {
                        Row({ space: 8 }) {
                          Text(p.date.slice(5)).fontSize(12).fontColor(this.c.primary).width(48)
                          Text(p.name).fontSize(13).fontColor(this.c.ink).layoutWeight(1).maxLines(1)
                        }.padding(10).backgroundColor(this.c.card2).borderRadius(10)
                        .onClick(() => { this.onOpenPlan(p); })
                      }, (p: EventPlan) => p.id)
                    } else if (key === 'health') {
                      Row({ space: 8 }) {
                        Text('💚 身体状态').fontSize(14).fontWeight(FontWeight.Bolder).fontColor(this.c.ink)
                        Blank()
                        Text('近 30 天').fontSize(11).fontColor(this.c.ink2)
                          .backgroundColor(this.c.card2).borderRadius(99)
                          .padding({ left: 8, right: 8, top: 3, bottom: 3 })
                      }.width('100%')
                      Row({ space: 10 }) {
                        if (this.wellnessSafe().weight !== undefined) {
                          KpiCell({ c: this.c, label: '体重', value: fmtNum(this.wellnessSafe().weight ?? 0, 2), unit: 'kg' })
                        }
                        if (this.wellnessSafe().rhr !== undefined) {
                          KpiCell({ c: this.c, label: '静息心率', value: fmtNum(this.wellnessSafe().rhr ?? 0), unit: 'bpm' })
                        }
                        if (this.wellnessSafe().steps !== undefined) {
                          KpiCell({ c: this.c, label: '步数', value: fmtNum(this.wellnessSafe().steps ?? 0) })
                        }
                      }.width('100%')
                    }
                  }
                  .padding(14).backgroundColor(this.c.card).borderRadius(16)
                  .border({ width: 1, color: this.c.line })
                }
              }
            }, (key: string) => key)
          }
          .padding({ left: 12, right: 12, top: 12, bottom: 28 })
        }
        .width('100%')
        .layoutWeight(1)
      }
    }
    .width('100%')
    .height('100%')
    .backgroundColor(this.c.bg)
  }

  private asJsonObj(v: Object): JsonObj {
    if (typeof v === 'object' && !Array.isArray(v)) {
      return v as JsonObj;
    }
    return {} as JsonObj;
  }

  private upcomingPlans(): Array<EventPlan> {
    const d: Dashboard | undefined = this.dash;
    if (d === undefined) {
      return [];
    }
    const today: string = todayIso();
    const out: Array<EventPlan> = [];
    for (let i = 0; i < d.events.length; i++) {
      if (d.events[i].date >= today && out.length < 5) {
        out.push(d.events[i]);
      }
    }
    return out;
  }

  private lastWellness(): WellnessPoint | undefined {
    const d: Dashboard | undefined = this.dash;
    if (d === undefined || d.wellness.length === 0) {
      return undefined;
    }
    for (let i = d.wellness.length - 1; i >= 0; i--) {
      if (d.wellness[i].weight !== undefined || d.wellness[i].rhr !== undefined) {
        return d.wellness[i];
      }
    }
    return undefined;
  }
}
