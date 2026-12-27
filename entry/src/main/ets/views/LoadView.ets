/**
 * 负荷分析页：按网页版 view-load 的 DOM 结构与数据口径 1:1 复刻。
 * 模块：当前训练负荷 → 💡训练建议 → 6张KPI → CTL/ATL/TSB曲线 → 🧭状态仪表盘
 *       → 近8周走势(色阶+等级对照) → 🥧负荷构成 + 📊负荷×静息心率。
 */
import { PaletteColors, SPORT_ICON } from '../common/Constants';
import { fmtNum, filterRecentDays } from '../common/Format';
import { JsonObj, getStr, getNum, getArr, getObj, asObj } from '../common/JsonUtil';
import { Dashboard, LoadPoint } from '../data/Models';
import { DataRepository } from '../data/DataRepository';
import { StateBox } from '../components/CommonComponents';
import { WBarItem, WBarRows, WMetricSwitch, WPanelHead, WScaleLegend,
  WSecTitle, WB, metricColor } from '../components/WebStyle';
import { LdCurvesCanvas, LdDualCanvas, LdPieCanvas, PieSlice } from '../components/charts/LoadCharts';
import { AiCard } from '../components/AiCard';

export interface LdKpi {
  name: string;
  value: string;
  sub: string;
  color: string;
  delta: string;
  spark: Array<number>;
}

export interface LdZone {
  left: number;
  width: number;
  color: string;
}

export interface LdGauge {
  name: string;
  hint: string;
  display: string;
  color: string;
  pos: number;
  optLeft: number;
  optWidth: number;
  minLabel: string;
  maxLabel: string;
  note: string;
  zones: Array<LdZone>;
}

export interface LdKpiViewParams {
  c: PaletteColors;
  k: LdKpi;
}

export interface LdGaugeViewParams {
  c: PaletteColors;
  g: LdGauge;
}

@Builder
function LdKpiView(p: LdKpiViewParams) {
  Column({ space: 4 }) {
    Row({ space: 4 }) {
      Rect().width(6).height(6).fill(p.k.color).radius(3)
      Text(p.k.name).fontSize(10).fontColor(WB.ink2).fontWeight(FontWeight.Medium).maxLines(1)
        .textOverflow({ overflow: TextOverflow.Ellipsis })
    }.width('100%')
    Text(p.k.value).fontSize(20).fontWeight(FontWeight.Bolder).fontColor(p.k.color)
    Row({ space: 2 }) {
      ForEach(p.k.spark, (v: number) => {
        Text('').width(4).height(Math.max(2, Math.min(22, v))).backgroundColor(p.k.color)
          .borderRadius(2).opacity(0.65)
      }, (_v: number, idx: number) => String(idx))
    }.height(24).alignItems(VerticalAlign.Bottom)
    Text(p.k.sub).fontSize(9).fontColor(WB.ink3).maxLines(1)
      .textOverflow({ overflow: TextOverflow.Ellipsis })
    Text(p.k.delta).fontSize(9).fontColor(p.k.delta.indexOf('▲') >= 0 ? WB.red : WB.green)
  }
  .layoutWeight(1)
  .padding(10)
  .backgroundColor(WB.card2)
  .borderRadius(12)
  .border({ width: 1, color: WB.line })
  .alignItems(HorizontalAlign.Start)
}

@Builder
function LdGaugeView(p: LdGaugeViewParams) {
  Column({ space: 5 }) {
    Row() {
      Text(p.g.name).fontSize(12).fontWeight(FontWeight.Bolder).fontColor(p.c.ink)
      Text(' ' + p.g.hint).fontSize(9).fontColor(WB.ink3)
      Blank()
      Text(p.g.display).fontSize(16).fontWeight(FontWeight.Bolder).fontColor(p.g.color)
    }.width('100%')
    Stack() {
      Row() {
        ForEach(p.g.zones, (z: LdZone) => {
          Text('').width(z.width * 100 + '%').height(12).backgroundColor(z.color)
        }, (_z: LdZone, idx: number) => String(idx))
      }.width('100%').height(12).borderRadius(99)
      Text('').width(p.g.optWidth * 100 + '%').height(12)
        .border({ width: { top: 2, bottom: 2 }, color: WB.green })
        .position({ x: p.g.optLeft * 100 + '%', y: 0 })
      Text('').width(3).height(18).backgroundColor(p.c.ink).borderRadius(2)
        .position({ x: p.g.pos * 100 + '%', y: -3 })
    }.width('100%').height(18)
    Row() {
      Text(p.g.minLabel).fontSize(9).fontColor(WB.ink3)
      Blank()
      Text(p.g.maxLabel).fontSize(9).fontColor(WB.ink3)
    }.width('100%')
    Text(p.g.note).fontSize(10).fontColor(WB.ink2).lineHeight(15).width('100%')
  }
  .width('100%')
  .padding(12)
  .backgroundColor(WB.card2)
  .borderRadius(10)
  .border({ width: 1, color: WB.line })
}

@Component
export struct LoadView {
  @Prop c: PaletteColors;
  @Watch('onVersion')
  @Prop version: number = 0;
  onOpenActivity: (id: string) => void = () => {};

  @State dash: Dashboard | undefined = undefined;
  @State days: number = 30;
  @State sportKey: string = 'ALL';
  @State metric: number = 0;
  private dayOpts: Array<number> = [14, 30, 60, 0];
  private dayLabels: Array<string> = ['14 天', '30 天', '60 天', '全部'];
  private metricLabels: Array<string> = ['负荷', '强度'];
  private pieColors: Array<string> = ['#6366F1', '#F59E0B', '#10B981', '#EC4899', '#06B6D4', '#8B5CF6', '#EF4444', '#84CC16'];

  aboutToAppear(): void {
    this.onVersion();
  }

  private onVersion(): void {
    this.dash = DataRepository.getInstance().getDashboard();
    const cfg: JsonObj = DataRepository.getInstance().getUiConfig();
    const def: string = getStr(cfg, 'load_default_sport', 'ALL');
    if (def.length > 0 && this.sportKey === 'ALL') {
      this.sportKey = def;
    }
  }

  private metrics(): JsonObj {
    const d: Dashboard | undefined = this.dash;
    return d === undefined ? ({} as JsonObj) : getObj(d.analysis, 'load_metrics');
  }

  private loadSeries(): Array<LoadPoint> {
    const d: Dashboard | undefined = this.dash;
    return d === undefined ? [] : d.load;
  }

  private recentPoints(days: number): Array<LoadPoint> {
    const d: Dashboard | undefined = this.dash;
    if (d === undefined) {
      return [];
    }
    return filterRecentDays<LoadPoint>(d.load, days, (p: LoadPoint) => p.date);
  }

  private kpiCells(): Array<LdKpi> {
    const m: JsonObj = this.metrics();
    const full: Array<LoadPoint> = this.loadSeries();
    const out: Array<LdKpi> = [];
    const defs: Array<string> = ['ctl', 'atl', 'tsb', 'acwr', 'ramp', 'monotony'];
    const names: Array<string> = ['CTL 体能', 'ATL 疲劳', 'TSB 状态', 'ACWR 急慢性比', 'Ramp 爬升率', '单调性'];
    const subs: Array<string> = ['慢性负荷 · 42 天均值', '急性负荷 · 7 天均值', '正=新鲜 / 负=疲劳',
      getStr(m, 'acwr_state', '0.8~1.3 最佳'), 'CTL 近 7 天变化', '应变 Strain ' + getStr(m, 'strain', '--')];
    const cols: Array<string> = [WB.indigo, WB.orange, WB.green, WB.violet, WB.pink, WB.cyan];
    const decs: Array<number> = [1, 1, 1, 2, 1, 2];
    for (let i = 0; i < defs.length; i++) {
      const v: number = Number(getStr(m, defs[i], ''));
      const spark: Array<number> = [];
      const st: number = Math.max(0, full.length - 30);
      for (let j = st; j < full.length; j++) {
        if (defs[i] === 'acwr') {
          spark.push(Math.max(2, Math.min(22, (full[j].ctl > 0 ? full[j].atl / full[j].ctl : 0) * 10)));
        } else if (defs[i] === 'ramp') {
          spark.push(Math.max(2, Math.min(22, Math.abs(full[j].tsb) / 2)));
        } else if (defs[i] === 'monotony') {
          spark.push(Math.max(2, Math.min(22, full[j].atl / 4)));
        } else {
          const pv: number = defs[i] === 'ctl' ? full[j].ctl : (defs[i] === 'atl' ? full[j].atl : full[j].tsb);
          spark.push(Math.max(2, Math.min(22, (pv + 40) / 5)));
        }
      }
      let delta: string = '';
      if (full.length > 1 && !isNaN(v)) {
        const prev: number = defs[i] === 'acwr'
          ? (full[full.length - 2].ctl > 0 ? full[full.length - 2].atl / full[full.length - 2].ctl : 0)
          : full[full.length - 2].ctl;
        const diff: number = v - prev;
        if (Math.abs(diff) < 0.0001) {
          delta = '— 持平';
        } else {
          delta = (diff > 0 ? '▲ ' : '▼ ') + Math.abs(diff).toFixed(decs[i]);
        }
      }
      const txt: string = isNaN(v) ? '--' : v.toFixed(decs[i]);
      out.push({ name: names[i], value: txt, sub: subs[i], color: cols[i], delta: delta, spark: spark });
    }
    return out;
  }

  private adviceTitle(): string {
    const m: JsonObj = this.metrics();
    const tsb: number = getNum(m, 'tsb');
    const acwr: number = getNum(m, 'acwr');
    const risk: string = (acwr > 1.5 || tsb < -25) ? 'high' : (acwr < 0.8 || tsb > 15) ? 'low' : 'ok';
    if (risk === 'high') { return '⚠️ 建议降量恢复'; }
    if (risk === 'low') { return '💤 刺激偏少 / 状态充沛'; }
    return '✅ 状态良好，维持节奏';
  }

  private adviceTone(): string {
    const t: string = this.adviceTitle();
    if (t.indexOf('降量') >= 0) { return WB.red; }
    if (t.indexOf('刺激偏少') >= 0) { return WB.indigo; }
    return WB.green;
  }

  private adviceLines(): Array<string> {
    const m: JsonObj = this.metrics();
    const tsb: number = getNum(m, 'tsb');
    const acwr: number = getNum(m, 'acwr');
    const ramp: number = getNum(m, 'ramp');
    const risk: string = (acwr > 1.5 || tsb < -25) ? 'high' : (acwr < 0.8 || tsb > 15) ? 'low' : 'ok';
    const status: string = tsb > 10 ? '新鲜' : (tsb > -10 ? '疲劳可控' : (tsb > -30 ? '疲劳积累' : '过度疲劳'));
    const loadTxt: string = ramp > 7
      ? '爬升率 ' + fmtNum(ramp, 1) + ' 偏快，近 7 天 CTL 增长过猛，建议本周减量 20~30%。'
      : (ramp > 0 ? '爬升率 ' + fmtNum(ramp, 1) + '，增长节奏合理。' : '负荷正在回落，注意别完全停练。');
    const rec: string = risk === 'high'
      ? '未来 1~2 天安排轻松跑/休息，让 TSB 回到 -10 以内再上强度；睡眠与静息心率优先。'
      : (risk === 'low'
        ? '可安排一次质量课（节奏跑/间歇）提升刺激，但避免一次性把 ACWR 拉过 1.3。'
        : '按当前节奏继续，保持每周 +5 以内的稳健爬升，观察静息心率变化。');
    const out: Array<string> = [];
    out.push('📌 状态：TSB ' + fmtNum(tsb, 1) + '（' + status + '），ACWR ' + fmtNum(acwr, 2) +
      '（' + getStr(m, 'acwr_state', '—') + '）。');
    out.push('📌 负荷：' + loadTxt);
    out.push('📌 建议：' + rec);
    return out;
  }

  private crossText(): string {
    const pts: Array<LoadPoint> = this.recentPoints(this.days);
    let cnt: number = 0;
    for (let i = 1; i < pts.length; i++) {
      if (pts[i].atl > pts[i].ctl && pts[i - 1].atl <= pts[i - 1].ctl) {
        cnt = cnt + 1;
      }
    }
    return cnt > 0 ? ('⚠ 区间内 ' + String(cnt) + ' 次 ATL 上穿 CTL') : '';
  }

  private trendStats(): Array<Array<string>> {
    const pts: Array<LoadPoint> = this.recentPoints(this.days);
    if (pts.length === 0) {
      return [];
    }
    let sumC: number = 0;
    let maxA: number = 0;
    for (let i = 0; i < pts.length; i++) {
      sumC = sumC + pts[i].ctl;
      if (pts[i].atl > maxA) { maxA = pts[i].atl; }
    }
    const last: LoadPoint = pts[pts.length - 1];
    const out: Array<Array<string>> = [];
    out.push(['最新 CTL', fmtNum(last.ctl, 1)]);
    out.push(['最新 ATL', fmtNum(last.atl, 1)]);
    out.push(['最新 TSB', fmtNum(last.tsb, 1)]);
    out.push(['CTL 均值', fmtNum(sumC / pts.length, 1)]);
    out.push(['ATL 峰值', fmtNum(maxA, 1)]);
    out.push(['记录', String(pts.length) + ' 天']);
    return out;
  }

  private gauges(): Array<LdGauge> {
    const m: JsonObj = this.metrics();
    const acwr: number = getNum(m, 'acwr');
    const tsb: number = getNum(m, 'tsb');
    const ramp: number = getNum(m, 'ramp');
    const out: Array<LdGauge> = [];
    const acwrColor: string = acwr > 1.5 ? WB.red : (acwr >= 0.8 && acwr <= 1.3 ? WB.green : WB.orange);
    const acwrZones: Array<LdZone> = [];
    acwrZones.push({ left: 0, width: 0.32, color: 'rgba(99,102,241,0.18)' });
    acwrZones.push({ left: 0.32, width: 0.20, color: 'rgba(16,185,129,0.30)' });
    acwrZones.push({ left: 0.52, width: 0.08, color: 'rgba(245,158,11,0.30)' });
    acwrZones.push({ left: 0.60, width: 0.40, color: 'rgba(239,68,68,0.30)' });
    out.push({ name: 'ACWR 急慢性负荷比', hint: '急性/慢性', display: acwr.toFixed(2), color: acwrColor,
      pos: Math.max(0, Math.min(1, acwr / 2.5)), optLeft: 0.32, optWidth: 0.20,
      minLabel: '0', maxLabel: '2.5+',
      note: getStr(m, 'acwr_state', '') + ' · 0.8~1.3 为最佳训练区间，过高受伤风险上升', zones: acwrZones });

    const tsbColor: string = tsb < -25 ? WB.red : (tsb > 10 ? WB.indigo : WB.green);
    const tsbNote: string = tsb > 10 ? '状态新鲜，适合质量课'
      : (tsb > -10 ? '疲劳可控，维持节奏' : (tsb > -30 ? '疲劳积累，建议降量' : '过度疲劳风险，务必恢复'));
    const tsbZones: Array<LdZone> = [];
    tsbZones.push({ left: 0, width: 0.167, color: 'rgba(239,68,68,0.35)' });
    tsbZones.push({ left: 0.167, width: 0.333, color: 'rgba(245,158,11,0.28)' });
    tsbZones.push({ left: 0.50, width: 0.333, color: 'rgba(16,185,129,0.30)' });
    tsbZones.push({ left: 0.833, width: 0.167, color: 'rgba(99,102,241,0.25)' });
    out.push({ name: 'TSB 状态', hint: '体能−疲劳', display: tsb.toFixed(1), color: tsbColor,
      pos: Math.max(0, Math.min(1, (tsb + 40) / 60)), optLeft: 0.50, optWidth: 0.333,
      minLabel: '-40', maxLabel: '+20', note: tsbNote, zones: tsbZones });

    const rampColor: string = ramp > 7 ? WB.red : (ramp > 0 ? WB.orange : WB.indigo);
    const rampNote: string = ramp > 7 ? '增长过快，建议控制在每周 5 以内'
      : (ramp > 0 ? '稳步增长，节奏合理' : '负荷在回落，注意保持');
    const rampZones: Array<LdZone> = [];
    rampZones.push({ left: 0, width: 0.40, color: 'rgba(99,102,241,0.18)' });
    rampZones.push({ left: 0.40, width: 0.20, color: 'rgba(16,185,129,0.30)' });
    rampZones.push({ left: 0.60, width: 0.20, color: 'rgba(245,158,11,0.28)' });
    rampZones.push({ left: 0.80, width: 0.20, color: 'rgba(239,68,68,0.30)' });
    out.push({ name: 'Ramp 爬升率', hint: 'CTL 7 天变化', display: ramp.toFixed(1), color: rampColor,
      pos: Math.max(0, Math.min(1, (ramp + 10) / 25)), optLeft: 0.40, optWidth: 0.20,
      minLabel: '-10', maxLabel: '+15', note: rampNote, zones: rampZones });
    return out;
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

  private weeklyBars(): Array<WBarItem> {
    const d: Dashboard | undefined = this.dash;
    if (d === undefined) {
      return [];
    }
    const b: Object | undefined = d.bySport[this.sportKey];
    const an: JsonObj = b === undefined || typeof b !== 'object' ? d.analysis : getObj(asObj(b), 'analysis');
    const rows: Array<JsonObj> = getArr(an, 'weekly');
    const fld: string = this.metric === 1 ? 'intensity' : 'tss';
    const out: Array<WBarItem> = [];
    for (let i = 0; i < rows.length; i++) {
      const v: number = getNum(rows[i], fld);
      out.push({ label: getStr(rows[i], 'label'), value: v,
        color: metricColor(this.metric === 1 ? 'intensity' : 'tss', v),
        current: getStr(rows[i], 'current') === 'true', ratio: Math.min(1, v / 250) });
    }
    return out;
  }

  private pieSlices(): Array<PieSlice> {
    const d: Dashboard | undefined = this.dash;
    const out: Array<PieSlice> = [];
    if (d === undefined) {
      return out;
    }
    const ks: Array<string> = Object.keys(d.bySport);
    let total: number = 0;
    for (let i = 0; i < ks.length; i++) {
      if (ks[i] === 'ALL') { continue; }
      const b: Object | undefined = d.bySport[ks[i]];
      if (b !== undefined && typeof b === 'object') {
        const v: number = getNum(getObj(asObj(b), 'stats'), 'tss');
        if (v > 0) {
          out.push({ label: ks[i], value: v, color: this.pieColors[out.length % this.pieColors.length], pct: 0 });
          total = total + v;
        }
      }
    }
    for (let i = 0; i < out.length; i++) {
      out[i].pct = total > 0 ? out[i].value / total * 100 : 0;
    }
    return out;
  }

  private dualPoints(): Array<LoadPoint> {
    return this.recentPoints(90);
  }

  private dualRhr(): Array<number> {
    const d: Dashboard | undefined = this.dash;
    const pts: Array<LoadPoint> = this.dualPoints();
    const map: Record<string, number> = {};
    if (d !== undefined) {
      for (let i = 0; i < d.wellness.length; i++) {
        const w = d.wellness[i];
        if (w.rhr !== undefined) {
          map[w.date] = w.rhr;
        }
      }
    }
    const out: Array<number> = [];
    for (let i = 0; i < pts.length; i++) {
      out.push(map[pts[i].date] ?? 0);
    }
    return out;
  }

  private dualNote(): string {
    const pts: Array<LoadPoint> = this.dualPoints();
    const rhr: Array<number> = this.dualRhr();
    let n: number = 0;
    let sumC: number = 0;
    let sumR: number = 0;
    for (let i = 0; i < pts.length && i < rhr.length; i++) {
      if (rhr[i] > 0) { n = n + 1; sumC = sumC + pts[i].ctl; sumR = sumR + rhr[i]; }
    }
    if (n === 0) {
      return '暂无静息心率数据，无法计算 CTL 与 RHR 相关性。';
    }
    const mc: number = sumC / n;
    const mr: number = sumR / n;
    let cov: number = 0;
    let vc: number = 0;
    let vr: number = 0;
    for (let i = 0; i < pts.length && i < rhr.length; i++) {
      if (rhr[i] > 0) {
        const dc: number = pts[i].ctl - mc;
        const dr: number = rhr[i] - mr;
        cov = cov + dc * dr;
        vc = vc + dc * dc;
        vr = vr + dr * dr;
      }
    }
    const r: number = (vc > 0 && vr > 0) ? cov / Math.sqrt(vc * vr) : 0;
    return '近 90 天共 ' + String(n) + ' 天对照，CTL 与静息心率相关系数 r = ' + r.toFixed(2) +
      (r < -0.2 ? '（体能提升时静息心率下降，恢复向好）' : '（可结合 TSB 观察疲劳与恢复）');
  }

  private loadAsOf(): string {
    const pts: Array<LoadPoint> = this.recentPoints(0);
    return pts.length > 0 ? ('截至 ' + pts[pts.length - 1].date) : '';
  }

  private scaleTicks(): Array<string> {
    return this.metric === 1 ? ['50', '60', '70', '80', '85', '90'] : ['25', '50', '100', '150', '200', '250'];
  }

  build() {
    Column() {
      if (this.dash === undefined) {
        StateBox({ c: this.c, text: '正在加载负荷数据…', loading: true })
      } else {
        Scroll() {
          Column({ space: 12 }) {
            WSecTitle({ c: this.c, title: '当前训练负荷', sub: this.loadAsOf() })

            // ① 训练建议
            Column({ space: 8 }) {
              WPanelHead({ c: this.c, title: '💡 训练建议', badge: '根据当前状态动态生成' })
              Text(this.adviceTitle()).fontSize(14).fontWeight(FontWeight.Bolder).fontColor(this.adviceTone())
              ForEach(this.adviceLines(), (line: string) => {
                Text(line).fontSize(12).fontColor(WB.ink2).lineHeight(20).width('100%')
              }, (line: string) => line)
              AiCard({ c: this.c, title: 'AI 负荷解读', endpoint: '/api/ai/load', autoLoad: true })
            }
            .padding(16).backgroundColor(this.c.card).borderRadius(16)
            .border({ width: 1, color: WB.line })

            // ② 6 张 KPI 速览
            Grid() {
              ForEach(this.kpiCells(), (k: LdKpi) => {
                GridItem() { LdKpiView({ c: this.c, k: k }) }
              }, (k: LdKpi) => k.name)
            }.columnsTemplate('1fr 1fr 1fr').rowsGap(10).columnsGap(10).width('100%')

            // ③ CTL/ATL/TSB 曲线
            Column({ space: 10 }) {
              WPanelHead({ c: this.c, title: '📉 CTL / ATL / TSB 曲线' })
              WMetricSwitch({ c: this.c, labels: this.dayLabels, active: this.dayOpts.indexOf(this.days),
                onPick: (idx: number) => { this.days = this.dayOpts[idx]; } })
              Row({ space: 10 }) {
                Row({ space: 4 }) { Rect().width(9).height(9).fill(WB.indigo).radius(2); Text('CTL 体能').fontSize(10).fontColor(WB.ink2) }
                Row({ space: 4 }) { Rect().width(9).height(9).fill(WB.orange).radius(2); Text('ATL 疲劳').fontSize(10).fontColor(WB.ink2) }
                Row({ space: 4 }) { Rect().width(9).height(9).fill(WB.green).radius(2); Text('TSB 状态').fontSize(10).fontColor(WB.ink2) }
                Text(this.crossText()).fontSize(10).fontColor(WB.pink).layoutWeight(1).textAlign(TextAlign.End)
              }.width('100%')
              LdCurvesCanvas({ c: this.c, points: this.recentPoints(this.days), chartHeight: 220 })
              Grid() {
                ForEach(this.trendStats(), (it: Array<string>) => {
                  GridItem() {
                    Column({ space: 3 }) {
                      Text(it[0]).fontSize(10).fontColor(WB.ink3)
                      Text(it[1]).fontSize(16).fontWeight(FontWeight.Bolder).fontColor(this.c.ink)
                    }.padding(8).backgroundColor(WB.card2).borderRadius(8)
                    .border({ width: 1, color: WB.line }).alignItems(HorizontalAlign.Start)
                  }
                }, (it: Array<string>) => it[0])
              }.columnsTemplate('1fr 1fr 1fr').rowsGap(8).columnsGap(8).width('100%')
            }
            .padding(16).backgroundColor(this.c.card).borderRadius(16)
            .border({ width: 1, color: WB.line })

            // ④ 状态仪表盘
            Column({ space: 10 }) {
              WPanelHead({ c: this.c, title: '🧭 状态仪表盘', badge: '基于最新负荷指标' })
              ForEach(this.gauges(), (g: LdGauge) => {
                LdGaugeView({ c: this.c, g: g })
              }, (g: LdGauge) => g.name)
            }
            .padding(16).backgroundColor(this.c.card).borderRadius(16)
            .border({ width: 1, color: WB.line })

            // ⑤ 近 8 周走势
            WSecTitle({ c: this.c, title: '近 8 周走势' })
            Row() {
              Select(this.sportOptions()).selected(0).value('🏟️ 全部运动')
                .onSelect((idx: number, _v: string) => {
                  const d: Dashboard | undefined = this.dash;
                  if (d !== undefined && idx >= 0 && idx <= d.sportList.length) {
                    this.sportKey = idx === 0 ? 'ALL' : d.sportList[idx - 1].key;
                  }
                })
                .backgroundColor(WB.card2).fontColor(this.c.ink)
                .border({ width: 1, color: WB.line }).borderRadius(8)
            }.width('100%').justifyContent(FlexAlign.End)

            Column({ space: 10 }) {
              WPanelHead({ c: this.c, title: '📊 周走势明细' })
              WMetricSwitch({ c: this.c, labels: this.metricLabels, active: this.metric,
                onPick: (idx: number) => { this.metric = idx; } })
              WBarRows({ c: this.c, items: this.weeklyBars(), height: 170 })
              WScaleLegend({ c: this.c,
                title: '🎨 颜色等级对照',
                sub: '当前显示' + (this.metric === 1 ? '周平均强度%' : '周 TSS') + '：柱子按数值落入区间着色，由低到高绿 → 黄 → 橙 → 红 → 紫',
                ticks: this.scaleTicks() })
            }
            .padding(16).backgroundColor(this.c.card).borderRadius(16)
            .border({ width: 1, color: WB.line })

            // ⑥ 负荷构成 + CTL × RHR
            Column({ space: 10 }) {
              WPanelHead({ c: this.c, title: '🥧 各运动负荷构成', badge: '按 TSS 占比' })
              LdPieCanvas({ slices: this.pieSlices(), chartHeight: 180 })
            }.padding(16).backgroundColor(this.c.card).borderRadius(16)
            .border({ width: 1, color: WB.line })

            Column({ space: 10 }) {
              WPanelHead({ c: this.c, title: '📊 负荷 × 静息心率', badge: 'CTL 与 RHR 双轴对照 · 近 90 天' })
              LdDualCanvas({ c: this.c, points: this.dualPoints(), rhr: this.dualRhr(), chartHeight: 190 })
              Text(this.dualNote()).fontSize(11).fontColor(WB.ink2).lineHeight(17).width('100%')
            }
            .padding(16).backgroundColor(this.c.card).borderRadius(16)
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
