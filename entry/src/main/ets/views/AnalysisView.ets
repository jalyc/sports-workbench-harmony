/**
 * 运动分析页：按网页版 view-analysis 的 DOM 结构与数据口径 1:1 复刻。
 * 模块顺序：分析速览 → 个人最佳与累计(PB 6卡) → 热力日历/星期偏好 → 运动类型分布/指标分布
 *           → 近8周趋势/训练强度分布 → 全部活动明细(筛选+分页)。
 */
import { PaletteColors, SPORT_ICON } from '../common/Constants';
import { fmtNum, fmtDurHm } from '../common/Format';
import { JsonObj, getStr, getNum, getArr, getObj, asObj } from '../common/JsonUtil';
import { Activity, Dashboard } from '../data/Models';
import { DataRepository } from '../data/DataRepository';
import { StateBox } from '../components/CommonComponents';
import { WActRow, WBarItem, WBarRows, WDistItem, WDistRows, WMetricSwitch,
  WPanelHead, WSecTitle, WB, rangeColor } from '../components/WebStyle';
import { AiCard } from '../components/AiCard';

export interface InsightCell {
  value: string;
  label: string;
  sub: string;
  color: string;
}

export interface PbCell {
  value: string;
  label: string;
  date: string;
  spark: Array<number>;
}

export interface InsightCellViewParams {
  c: PaletteColors;
  cell: InsightCell;
}

export interface PbCellViewParams {
  c: PaletteColors;
  cell: PbCell;
}

@Builder
function InsightCellView(p: InsightCellViewParams) {
  Column({ space: 3 }) {
    Text(p.cell.value).fontSize(20).fontWeight(FontWeight.Bolder).fontColor(p.cell.color)
    Text(p.cell.label).fontSize(10).fontColor(WB.ink2).fontWeight(FontWeight.Medium)
    Text(p.cell.sub).fontSize(9).fontColor(WB.ink3).maxLines(1)
      .textOverflow({ overflow: TextOverflow.Ellipsis })
  }
  .layoutWeight(1)
  .padding({ left: 12, right: 12, top: 12, bottom: 12 })
  .backgroundColor(WB.card2)
  .borderRadius(10)
  .border({ width: 1, color: WB.line })
  .alignItems(HorizontalAlign.Start)
}

@Builder
function PbCellView(p: PbCellViewParams) {
  Column({ space: 3 }) {
    Text(p.cell.value).fontSize(21).fontWeight(FontWeight.Bolder).fontColor(p.c.primary)
      .maxLines(1).textOverflow({ overflow: TextOverflow.Ellipsis })
    Text(p.cell.label).fontSize(11).fontColor(WB.ink2).fontWeight(FontWeight.Medium)
    Text(p.cell.date).fontSize(9).fontColor(WB.ink3)
    Row({ space: 2 }) {
      ForEach(p.cell.spark, (v: number) => {
        Text('').width(6).height(Math.max(2, Math.min(20, v))).backgroundColor(WB.indigoLt)
          .borderRadius(2)
      }, (_v: number, idx: number) => String(idx))
    }.height(22).justifyContent(FlexAlign.Center)
  }
  .layoutWeight(1)
  .padding(12)
  .backgroundColor(WB.card2)
  .borderRadius(10)
  .border({ width: 1, color: WB.line })
  .alignItems(HorizontalAlign.Center)
}

@Component
export struct AnalysisView {
  @Prop c: PaletteColors;
  @Watch('onVersion')
  @Prop version: number = 0;
  onOpenActivity: (id: string) => void = () => {};

  @State dash: Dashboard | undefined = undefined;
  @State sportKey: string = 'ALL';
  @State heatMode: number = 0;
  @State heatYear: string = 'all';
  @State heatYearIdx: number = 0;
  @State metric: number = 0;
  @State actType: string = '全部';
  @State aiPeriod: string = 'week';
  @State actShown: number = 60;
  private actPageReady: boolean = false;

  private heatColors: Array<string> = ['#F8FAFC', '#BBF7D0', '#6EE7B7', '#34D399', '#059669'];
  private metricLabels: Array<string> = ['里程', '时长', '次数'];
  private heatLabels: Array<string> = ['天数', '距离', '负荷'];
  private mixColors: Array<string> = [WB.indigo, WB.cyan, WB.green, WB.violet, WB.orange, WB.pink];
  private distColors: Array<string> = [WB.ink3, WB.cyan, WB.green, WB.orange, WB.red, WB.pink];
  private intColors: Array<string> = [WB.ink3, WB.cyan, WB.green, WB.orange, WB.red];

  aboutToAppear(): void {
    this.onVersion();
  }

  private onVersion(): void {
    this.dash = DataRepository.getInstance().getDashboard();
    const cfg: JsonObj = DataRepository.getInstance().getUiConfig();
    const def: string = getStr(cfg, 'analysis_default_sport', 'ALL');
    if (def.length > 0 && this.sportKey === 'ALL') {
      this.sportKey = def;
    }
    if (!this.actPageReady) {
      this.actShown = this.pageSize();
      this.actPageReady = true;
    }
  }

  private pageSize(): number {
    const ps: number = Math.round(getNum(DataRepository.getInstance().getUiConfig(), 'activity_page_size', 60));
    return Math.max(1, Math.min(200, ps > 0 ? ps : 60));
  }

  private bucket(): JsonObj {
    const d: Dashboard | undefined = this.dash;
    if (d === undefined) {
      return {} as JsonObj;
    }
    const hit: Object | undefined = d.bySport[this.sportKey];
    if (hit !== undefined && hit !== null && typeof hit === 'object') {
      return asObj(hit);
    }
    return {} as JsonObj;
  }

  private analysis(): JsonObj {
    const b: JsonObj = this.bucket();
    const ba: JsonObj = getObj(b, 'analysis');
    const keys: Array<string> = Object.keys(ba);
    if (keys.length > 0) {
      return ba;
    }
    const d: Dashboard | undefined = this.dash;
    return d === undefined ? ({} as JsonObj) : d.analysis;
  }

  private sportLabel(key: string): string {
    if (key === 'ALL') {
      return (SPORT_ICON['ALL'] ?? '🏟️') + ' 全部运动';
    }
    const d: Dashboard | undefined = this.dash;
    if (d !== undefined) {
      for (let i = 0; i < d.sportList.length; i++) {
        if (d.sportList[i].key === key) {
          return (SPORT_ICON[key] ?? '🏅') + ' ' + d.sportList[i].label;
        }
      }
    }
    return key;
  }

  private sportOptions(): Array<SelectOption> {
    const out: Array<SelectOption> = [{ value: '🏟️ 全部运动' }];
    const d: Dashboard | undefined = this.dash;
    if (d !== undefined) {
      for (let i = 0; i < d.sportList.length; i++) {
        out.push({ value: (SPORT_ICON[d.sportList[i].key] ?? '🏅') + ' ' + d.sportList[i].label });
      }
    }
    return out;
  }

  private pbKind(): string {
    const d: Dashboard | undefined = this.dash;
    if (d === undefined) {
      return 'pace';
    }
    const m: Object | undefined = d.sportMetaEffective[this.sportKey];
    if (m !== undefined && typeof m === 'object') {
      return getStr(asObj(m), 'pb_kind', 'pace');
    }
    return 'pace';
  }

  private insightHeadline(): string {
    const an: JsonObj = this.analysis();
    const st: JsonObj = getObj(an, 'streak');
    const p: JsonObj = getObj(an, 'pb');
    const stats: JsonObj = getObj(this.bucket(), 'stats');
    const d: Dashboard | undefined = this.dash;
    const yKm: number = getNum(stats, 'dist', d === undefined ? 0 : getNum(d.stats, 'dist'));
    const yCnt: number = getNum(stats, 'count', d === undefined ? 0 : getNum(d.stats, 'count'));
    let s: string = '累计 ' + fmtNum(yKm, 0) + ' km / ' + fmtNum(yCnt) + ' 次训练';
    const maxStreak: number = getNum(st, 'max_streak');
    if (maxStreak > 0) {
      s = s + '　·　最长连续 ' + fmtNum(maxStreak) + ' 天';
    }
    const topWd: string = getStr(st, 'weekday_top');
    if (topWd.length > 0) {
      s = s + '　·　最常在 ' + topWd + ' 训练';
    }
    const fastest: string = getStr(p, 'fastest');
    if (fastest.length > 0 && fastest !== '--') {
      s = s + '　·　当前最佳 ' + fastest + ' ' + getStr(p, 'fastest_unit');
    }
    return s;
  }

  private insightCells(): Array<InsightCell> {
    const an: JsonObj = this.analysis();
    const st: JsonObj = getObj(an, 'streak');
    const stats: JsonObj = getObj(this.bucket(), 'stats');
    const d: Dashboard | undefined = this.dash;
    const km: number = getNum(stats, 'dist', d === undefined ? 0 : getNum(d.stats, 'dist'));
    const hours: number = getNum(stats, 'hours', d === undefined ? 0 : getNum(d.stats, 'hours'));
    const topWd: string = getStr(st, 'weekday_top');
    const out: Array<InsightCell> = [];
    out.push({ value: fmtNum(km, 0) + ' km', label: '累计里程', sub: fmtNum(hours, 1) + ' 小时', color: WB.indigo });
    out.push({ value: fmtNum(getNum(st, 'max_streak')) + ' 天', label: '最长连续',
      sub: '当前 ' + fmtNum(getNum(st, 'cur_streak')) + ' 天', color: WB.orange });
    out.push({ value: fmtNum(getNum(st, 'active_days')) + ' 天', label: '活跃训练日',
      sub: getStr(st, 'first_date', '—') + ' 起', color: WB.green });
    out.push({ value: topWd.length > 0 ? topWd : '—', label: '偏好训练日',
      sub: topWd.length > 0 ? fmtNum(getNum(st, 'weekday_top_count')) + ' 次' : '暂无数据', color: WB.violet });
    return out;
  }

  private pbCells(): Array<PbCell> {
    const an: JsonObj = this.analysis();
    const p: JsonObj = getObj(an, 'pb');
    const dates: JsonObj = getObj(p, 'dates');
    const hist: Array<JsonObj> = getArr(an, 'pb_history');
    const spark: Array<number> = [];
    for (let i = 0; i < hist.length && i < 12; i++) {
      spark.push(Math.max(2, Math.min(20, getNum(hist[i], 'raw') / 100)));
    }
    const kind: string = this.pbKind();
    const fastestLbl: string = kind === 'speed' ? '最快速度' : (kind === 'tss' ? '最长时长' : '最快配速');
    const fastest: string = getStr(p, 'fastest', '--') + ' ' + getStr(p, 'fastest_unit');
    const cells: Array<PbCell> = [];
    if (kind === 'tss') {
      cells.push({ value: fmtNum(getNum(p, 'count')) + ' 次', label: '运动次数', date: '', spark: [] });
      cells.push({ value: fastest, label: '最长时长', date: this.pbDate(dates, 'longest'), spark: spark });
    } else {
      cells.push({ value: fmtNum(getNum(p, 'longest'), 1) + ' ' + getStr(p, 'longest_unit', 'km'),
        label: '最长单次', date: this.pbDate(dates, 'longest'), spark: spark });
      cells.push({ value: fastest, label: fastestLbl, date: this.pbDate(dates, 'fastest'), spark: spark });
    }
    cells.push({ value: String(getNum(p, 'max_tss', 0)), label: '最高单次 TSS',
      date: this.pbDate(dates, 'max_tss'), spark: [] });
    cells.push({ value: String(getNum(p, 'max_hr', 0)), label: '最高心率',
      date: this.pbDate(dates, 'max_hr'), spark: [] });
    cells.push({ value: fmtNum(getNum(p, 'total_elev')) + ' m', label: '累计爬升', date: '累计', spark: [] });
    cells.push({ value: fmtNum(getNum(p, 'total_cal')), label: '累计消耗 kcal', date: '累计', spark: [] });
    return cells;
  }

  private pbDate(dates: JsonObj, key: string): string {
    const v: string = getStr(dates, key);
    if (v.length >= 10) {
      return '达于 ' + v.slice(5, 7) + '/' + v.slice(8, 10);
    }
    return '—';
  }

  private heatYears(): Array<SelectOption> {
    const an: JsonObj = this.analysis();
    const daily: Array<JsonObj> = getArr(an, 'daily');
    const ys: Array<string> = [];
    for (let i = 0; i < daily.length; i++) {
      const y: string = getStr(daily[i], 'date').slice(0, 4);
      if (y.length === 4 && ys.indexOf(y) < 0) {
        ys.push(y);
      }
    }
    ys.sort((a: string, b: string) => b.localeCompare(a));
    const out: Array<SelectOption> = [{ value: '全部' }];
    for (let i = 0; i < ys.length; i++) {
      out.push({ value: ys[i] });
    }
    return out;
  }

  private heatValue(d: JsonObj): number {
    if (this.heatMode === 1) {
      return getNum(d, 'dist');
    }
    if (this.heatMode === 2) {
      return getNum(d, 'tss');
    }
    return getNum(d, 'count');
  }

  private heatWeeks(): Array<Array<number>> {
    const an: JsonObj = this.analysis();
    const rows: Array<JsonObj> = getArr(an, 'daily');
    const byDate: Record<string, JsonObj> = {};
    const dates: Array<string> = [];
    let maxV: number = 0;
    for (let i = 0; i < rows.length; i++) {
      const dt: string = getStr(rows[i], 'date');
      if (this.heatYear !== 'all' && !dt.startsWith(this.heatYear)) {
        continue;
      }
      byDate[dt] = rows[i];
      dates.push(dt);
      const v: number = this.heatValue(rows[i]);
      if (v > maxV) {
        maxV = v;
      }
    }
    const out: Array<Array<number>> = [];
    if (dates.length === 0) {
      return out;
    }
    dates.sort();
    let cursor: Date = new Date(dates[0] + 'T00:00:00');
    const end: Date = new Date(dates[dates.length - 1] + 'T00:00:00');
    cursor.setDate(cursor.getDate() - ((cursor.getDay() + 6) % 7));
    end.setDate(end.getDate() + (7 - ((end.getDay() + 6) % 7)));
    let guard: number = 0;
    while (cursor.getTime() <= end.getTime() && guard < 120) {
      guard = guard + 1;
      const week: Array<number> = [];
      for (let dow = 0; dow < 7; dow++) {
        const y: number = cursor.getFullYear();
        const m: number = cursor.getMonth() + 1;
        const dd: number = cursor.getDate();
        const key: string = String(y) + '-' + (m < 10 ? '0' + String(m) : String(m)) +
          '-' + (dd < 10 ? '0' + String(dd) : String(dd));
        const d: JsonObj | undefined = byDate[key];
        const v: number = d === undefined ? 0 : this.heatValue(d);
        const lv: number = v <= 0 ? 0 : (v <= maxV * 0.25 ? 1 : (v <= maxV * 0.5 ? 2 : (v <= maxV * 0.75 ? 3 : 4)));
        week.push(lv);
        cursor.setDate(cursor.getDate() + 1);
      }
      out.push(week);
    }
    return out;
  }

  private heatSummary(): string {
    const an: JsonObj = this.analysis();
    const rows: Array<JsonObj> = getArr(an, 'daily');
    let total: number = 0;
    let days: number = 0;
    for (let i = 0; i < rows.length; i++) {
      if (this.heatYear !== 'all' && !getStr(rows[i], 'date').startsWith(this.heatYear)) {
        continue;
      }
      days = days + 1;
      total = total + this.heatValue(rows[i]);
    }
    const unit: string = this.heatMode === 1 ? 'km' : (this.heatMode === 2 ? ' TSS' : '次');
    return (this.heatYear === 'all' ? '全部' : this.heatYear) + ' · ' + fmtNum(days) +
      ' 个训练日 · 合计 ' + fmtNum(total) + ' ' + unit;
  }

  private weekdayBars(): Array<WBarItem> {
    const rows: Array<JsonObj> = getArr(this.analysis(), 'weekday_dist');
    let max: number = 0;
    for (let i = 0; i < rows.length; i++) {
      if (getNum(rows[i], 'count') > max) {
        max = getNum(rows[i], 'count');
      }
    }
    const out: Array<WBarItem> = [];
    for (let i = 0; i < rows.length; i++) {
      const v: number = getNum(rows[i], 'count');
      out.push({ label: getStr(rows[i], 'label'), value: v, color: WB.indigo,
        current: false, ratio: max > 0 ? v / max : 0 });
    }
    return out;
  }

  private weekdayNote(): string {
    const rows: Array<JsonObj> = getArr(this.analysis(), 'weekday_dist');
    let top: JsonObj = {} as JsonObj;
    for (let i = 0; i < rows.length; i++) {
      if (getNum(rows[i], 'count') > getNum(top, 'count')) {
        top = rows[i];
      }
    }
    const lb: string = getStr(top, 'label');
    return lb.length > 0 ? ('最活跃：' + lb + '（' + fmtNum(getNum(top, 'count')) + ' 次）') : '按星期几统计';
  }

  private sportMixRows(): Array<WDistItem> {
    const d: Dashboard | undefined = this.dash;
    const rows: Array<JsonObj> = d === undefined ? [] : getArr(d.analysis, 'sport_mix');
    let max: number = 0;
    for (let i = 0; i < rows.length; i++) {
      if (getNum(rows[i], 'count') > max) {
        max = getNum(rows[i], 'count');
      }
    }
    const out: Array<WDistItem> = [];
    for (let i = 0; i < rows.length; i++) {
      out.push({ label: getStr(rows[i], 'label'), count: getNum(rows[i], 'count'),
        color: this.mixColors[i % this.mixColors.length] });
    }
    return out;
  }

  private distRows(): Array<WDistItem> {
    const rows: Array<JsonObj> = getArr(this.analysis(), 'dist_bins');
    const out: Array<WDistItem> = [];
    for (let i = 0; i < rows.length; i++) {
      out.push({ label: getStr(rows[i], 'label'), count: getNum(rows[i], 'count'),
        color: this.distColors[i % this.distColors.length] });
    }
    return out;
  }

  private intensityRows(): Array<WDistItem> {
    const rows: Array<JsonObj> = getArr(this.analysis(), 'intensity_dist');
    const out: Array<WDistItem> = [];
    for (let i = 0; i < rows.length; i++) {
      out.push({ label: getStr(rows[i], 'label'), count: getNum(rows[i], 'count'),
        color: this.intColors[i % this.intColors.length] });
    }
    return out;
  }

  private maxOfRows(rows: Array<WDistItem>): number {
    let m: number = 0;
    for (let i = 0; i < rows.length; i++) {
      if (rows[i].count > m) {
        m = rows[i].count;
      }
    }
    return m;
  }

  private weeklyBars(): Array<WBarItem> {
    const rows: Array<JsonObj> = getArr(this.analysis(), 'weekly');
    const vals: Array<number> = [];
    const field: string = this.metric === 1 ? 'hours' : (this.metric === 2 ? 'count' : 'dist');
    for (let i = 0; i < rows.length; i++) {
      vals.push(getNum(rows[i], field));
    }
    let vmin: number = Number.MAX_VALUE;
    let vmax: number = 0;
    for (let i = 0; i < vals.length; i++) {
      if (vals[i] < vmin) { vmin = vals[i]; }
      if (vals[i] > vmax) { vmax = vals[i]; }
    }
    if (vmin === Number.MAX_VALUE) { vmin = 0; }
    const out: Array<WBarItem> = [];
    for (let i = 0; i < rows.length; i++) {
      const v: number = vals[i];
      out.push({ label: getStr(rows[i], 'label'), value: v,
        color: rangeColor(v, vmin, vmax), current: getStr(rows[i], 'current') === 'true',
        ratio: vmax > 0 ? v / vmax : 0 });
    }
    return out;
  }

  private distTitle(): string {
    const kind: string = this.pbKind();
    return kind === 'speed' ? '🚴 速度分布' : (kind === 'tss' ? '⏱️ 时长分布' : '👟 配速分布');
  }

  private distBadge(): string {
    const kind: string = this.pbKind();
    const u: string = kind === 'speed' ? 'km/h' : (kind === 'tss' ? '分钟' : '每公里');
    return this.sportLabel(this.sportKey) + ' · ' + u;
  }

  private actTabs(): Array<string> {
    const d: Dashboard | undefined = this.dash;
    const out: Array<string> = ['全部'];
    if (d === undefined) {
      return out;
    }
    for (let i = 0; i < d.activities.length; i++) {
      const t: string = d.activities[i].type;
      if (t.length > 0 && out.indexOf(t) < 0) {
        out.push(t);
      }
    }
    return out;
  }

  private actsOfType(): Array<Activity> {
    const d: Dashboard | undefined = this.dash;
    if (d === undefined) {
      return [];
    }
    if (this.actType === '全部') {
      return d.activities;
    }
    const out: Array<Activity> = [];
    for (let i = 0; i < d.activities.length; i++) {
      if (d.activities[i].type === this.actType) {
        out.push(d.activities[i]);
      }
    }
    return out;
  }

  private shownActs(): Array<Activity> {
    const all: Array<Activity> = this.actsOfType();
    const out: Array<Activity> = [];
    for (let i = 0; i < all.length && i < this.actShown; i++) {
      out.push(all[i]);
    }
    return out;
  }

  private actCountText(): string {
    return (this.actType === '全部' ? '全部运动' : this.actType) + ' · ' +
      String(this.actsOfType().length) + ' 条记录';
  }

  private actKind(t: string): string {
    const d: Dashboard | undefined = this.dash;
    if (d !== undefined) {
      const m: Object | undefined = d.sportMetaEffective[t];
      if (m !== undefined && typeof m === 'object') {
        const k: string = getStr(asObj(m), 'pb_kind');
        if (k.length > 0) {
          return k;
        }
      }
    }
    return 'pace';
  }

  private isDistType(t: string): boolean {
    const d: Dashboard | undefined = this.dash;
    if (d !== undefined) {
      const m: Object | undefined = d.sportMetaEffective[t];
      if (m !== undefined && typeof m === 'object') {
        return getStr(asObj(m), 'is_distance', 'true') !== 'false';
      }
    }
    return true;
  }

  build() {
    Column() {
      if (this.dash === undefined) {
        StateBox({ c: this.c, text: '正在加载分析数据…', loading: true })
      } else {
        Scroll() {
          Column({ space: 12 }) {
            // ① 分析速览
            Column({ space: 10 }) {
              WPanelHead({ c: this.c, title: '✨ 分析速览',
                badge: (this.sportKey === 'ALL' ? '全部运动' : this.sportLabel(this.sportKey)) + ' · ' + (this.dash as Dashboard).generated })
              Text(this.insightHeadline()).fontSize(12).fontColor(WB.ink2).lineHeight(20)
                .padding({ left: 12, right: 12, top: 9, bottom: 9 })
                .backgroundColor(WB.indigoSoft).borderRadius(10)
                .border({ width: 1, color: WB.line }).width('100%')
              Row({ space: 8 }) {
                ForEach(this.insightCells(), (cell: InsightCell) => {
                  InsightCellView({ c: this.c, cell: cell })
                }, (cell: InsightCell) => cell.label)
              }.width('100%')
              Row({ space: 6 }) {
                ForEach(['week', 'month', 'year'], (pd: string) => {
                  Text(pd === 'week' ? '本周' : (pd === 'month' ? '本月' : '本年')).fontSize(11)
                    .fontColor(this.aiPeriod === pd ? '#FFFFFF' : WB.ink2)
                    .backgroundColor(this.aiPeriod === pd ? this.c.primary : WB.card2)
                    .padding({ left: 10, right: 10, top: 4, bottom: 4 }).borderRadius(99)
                    .onClick(() => { this.aiPeriod = pd; })
                }, (pd: string) => pd)
              }.width('100%')
              AiCard({ c: this.c, title: '训练总结', endpoint: '/api/ai/summary?period=' + this.aiPeriod, autoLoad: true })
              AiCard({ c: this.c, title: '运动画像', endpoint: '/api/ai/profile', autoLoad: true })
            }
            .padding(16).backgroundColor(this.c.card).borderRadius(16)
            .border({ width: 1, color: WB.line })

            // ② 个人最佳与累计
            WSecTitle({ c: this.c, title: '个人最佳与累计' })
            Row() {
              Select(this.sportOptions()).selected(0).value(this.sportLabel(this.sportKey))
                .onSelect((idx: number, _v: string) => {
                  const d: Dashboard | undefined = this.dash;
                  if (d !== undefined && idx >= 0 && idx <= d.sportList.length) {
                    this.sportKey = idx === 0 ? 'ALL' : d.sportList[idx - 1].key;
                    this.actType = '全部';
                  }
                })
                .backgroundColor(WB.card2).fontColor(this.c.ink)
                .border({ width: 1, color: WB.line }).borderRadius(8)
            }.width('100%').justifyContent(FlexAlign.End)

            Grid() {
              ForEach(this.pbCells(), (cell: PbCell) => {
                GridItem() {
                  PbCellView({ c: this.c, cell: cell })
                }
              }, (cell: PbCell) => cell.label)
            }.columnsTemplate('1fr 1fr 1fr').rowsGap(10).columnsGap(10).width('100%')

            // ③ 热力日历 + 星期偏好
            Row({ space: 10 }) {
              Column({ space: 10 }) {
                WPanelHead({ c: this.c, title: '🔥 训练热力日历' })
                WMetricSwitch({ c: this.c, labels: this.heatLabels, active: this.heatMode,
                  onPick: (idx: number) => { this.heatMode = idx; } })
                Select(this.heatYears()).selected(this.heatYearIdx).value(this.heatYear)
                  .onSelect((idx: number, v: string) => { this.heatYearIdx = idx; this.heatYear = v; })
                  .backgroundColor(WB.card2).fontColor(this.c.ink).height(30)
                Scroll() {
                  Row({ space: 3 }) {
                    ForEach(this.heatWeeks(), (week: Array<number>) => {
                      Column({ space: 3 }) {
                        ForEach(week, (lv: number) => {
                          Text('').width(12).height(12).borderRadius(3)
                            .backgroundColor(this.heatColors[lv])
                            .border({ width: 1, color: WB.line })
                        }, (_lv: number, idx: number) => String(idx))
                      }
                    }, (_week: Array<number>, idx: number) => String(idx))
                  }
                }.scrollable(ScrollDirection.Horizontal).width('100%')
                Row({ space: 6 }) {
                  Text(this.heatSummary()).fontSize(9).fontColor(WB.ink3).layoutWeight(1)
                  ForEach(this.heatColors, (col: string) => {
                    Text('').width(10).height(10).borderRadius(2).backgroundColor(col)
                      .border({ width: 1, color: WB.line })
                  }, (col: string) => col)
                }.width('100%')
              }
              .layoutWeight(1).padding(14).backgroundColor(this.c.card).borderRadius(16)
              .border({ width: 1, color: WB.line })

              Column({ space: 10 }) {
                WPanelHead({ c: this.c, title: '📅 星期训练偏好', badge: '活动次数' })
                WBarRows({ c: this.c, items: this.weekdayBars(), height: 130 })
                Row({ space: 6 }) {
                  Rect().width(10).height(10).fill(WB.indigo).radius(3)
                  Text(this.weekdayNote()).fontSize(10).fontColor(WB.ink3)
                }
              }
              .layoutWeight(1).padding(14).backgroundColor(this.c.card).borderRadius(16)
              .border({ width: 1, color: WB.line })
            }.width('100%')

            // ④ 运动类型分布 + 指标分布
            Row({ space: 10 }) {
              Column({ space: 10 }) {
                WPanelHead({ c: this.c, title: '🏃 运动类型分布', badge: '全部活动' })
                WDistRows({ items: this.sportMixRows(), max: this.maxOfRows(this.sportMixRows()) })
              }.layoutWeight(1).padding(14).backgroundColor(this.c.card).borderRadius(16)
              .border({ width: 1, color: WB.line })
              Column({ space: 10 }) {
                WPanelHead({ c: this.c, title: this.distTitle(), badge: this.distBadge() })
                WDistRows({ items: this.distRows(), max: this.maxOfRows(this.distRows()) })
              }.layoutWeight(1).padding(14).backgroundColor(this.c.card).borderRadius(16)
              .border({ width: 1, color: WB.line })
            }.width('100%')

            // ⑤ 近 8 周趋势 + 训练强度分布
            Row({ space: 10 }) {
              Column({ space: 10 }) {
                WPanelHead({ c: this.c, title: '📈 近 8 周' + this.metricLabels[this.metric] + '趋势' })
                WMetricSwitch({ c: this.c, labels: this.metricLabels, active: this.metric,
                  onPick: (idx: number) => { this.metric = idx; } })
                WBarRows({ c: this.c, items: this.weeklyBars(), height: 170 })
                Row({ space: 6 }) {
                  Rect().width(10).height(10).fill(WB.green).radius(3)
                  Text('低 → 高（按当前区间动态着色）').fontSize(10).fontColor(WB.ink3)
                }
              }.layoutWeight(1).padding(14).backgroundColor(this.c.card).borderRadius(16)
              .border({ width: 1, color: WB.line })
              Column({ space: 10 }) {
                WPanelHead({ c: this.c, title: '🎯 训练强度分布', badge: '按 TSS 分档' })
                WDistRows({ items: this.intensityRows(), max: this.maxOfRows(this.intensityRows()) })
              }.layoutWeight(1).padding(14).backgroundColor(this.c.card).borderRadius(16)
              .border({ width: 1, color: WB.line })
            }.width('100%')

            // ⑥ 全部活动明细
            WSecTitle({ c: this.c, title: '全部活动明细', sub: this.actCountText() })
            Column({ space: 12 }) {
              Scroll() {
                Row({ space: 6 }) {
                  ForEach(this.actTabs(), (t: string) => {
                    Text(t === '全部' ? '全部运动' : t).fontSize(11)
                      .fontColor(this.actType === t ? '#FFFFFF' : WB.ink2)
                      .backgroundColor(this.actType === t ? this.c.primary : WB.card2)
                      .padding({ left: 10, right: 10, top: 5, bottom: 5 }).borderRadius(99)
                      .onClick(() => { this.actType = t; this.actShown = this.pageSize(); })
                  }, (t: string) => t)
                }
              }.scrollable(ScrollDirection.Horizontal).width('100%')

              Column({ space: 9 }) {
                ForEach(this.shownActs(), (a: Activity) => {
                  WActRow({ c: this.c, act: a, isDist: this.isDistType(a.type),
                    kind: this.actKind(a.type), speed: this.actKind(a.type) === 'speed',
                    pb: false, onOpen: this.onOpenActivity })
                }, (a: Activity) => a.id)
                if (this.actsOfType().length > this.actShown) {
                  Text('加载更多（还有 ' + String(this.actsOfType().length - this.actShown) + ' 条）')
                    .fontSize(12).fontColor(this.c.primary).width('100%').textAlign(TextAlign.Center)
                    .padding(10).backgroundColor(this.c.primarySoft).borderRadius(8)
                    .onClick(() => { this.actShown = this.actShown + this.pageSize(); })
                }
              }.width('100%')
            }
            .padding(14).backgroundColor(this.c.card).borderRadius(16)
            .border({ width: 1, color: WB.line })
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
}
