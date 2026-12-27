import { PaletteColors } from '../common/Constants';
import { fmtNum, todayIso } from '../common/Format';
import { JsonObj, getStr, getNum, getBool, getArr, getObj, hasKey } from '../common/JsonUtil';
import { Dashboard, WellnessPoint } from '../data/Models';
import { DataRepository } from '../data/DataRepository';
import { ApiClient } from '../data/ApiClient';
import { SectionTitle, StateBox } from '../components/CommonComponents';
import { ChartPoint } from '../components/charts/Charts';
import { SparklineCanvas, WellAreaCanvas } from '../components/charts/HealthCharts';
import { AiCard } from '../components/AiCard';

interface WellMetricDef {
  key: string;
  label: string;
  unit: string;
  color: string;
  dec: number;
}

interface WellFieldDef {
  key: string;
  label: string;
  group: string;
  unit: string;
  kind: string;
}

interface ChipItem {
  key: string;
  label: string;
  value: string;
  has: boolean;
}

interface FormFieldParams {
  label: string;
  placeholder: string;
  value: string;
  onInput: (v: string) => void;
}

interface KpiItem {
  key: string;
  label: string;
  unit: string;
  color: string;
  dec: number;
  value: string;
  delta: string;
  deltaColor: string;
  spark: Array<number>;
}

/** intervals.icu /wellness 全字段元数据（与网页端 WELL_ALL_FIELDS 1:1 对齐） */
const WELL_ALL_FIELDS: Array<WellFieldDef> = [
  { key: 'ctl', label: '体能 CTL', group: '体能与负荷', unit: '', kind: 'n1' },
  { key: 'atl', label: '疲劳 ATL', group: '体能与负荷', unit: '', kind: 'n1' },
  { key: 'rampRate', label: '负荷斜率', group: '体能与负荷', unit: '', kind: 'n2' },
  { key: 'ctlLoad', label: '体能负荷', group: '体能与负荷', unit: '', kind: 'n0' },
  { key: 'atlLoad', label: '疲劳负荷', group: '体能与负荷', unit: '', kind: 'n0' },
  { key: 'sportInfo', label: '各运动 eFTP', group: '体能与负荷', unit: '', kind: 'sport' },
  { key: 'weight', label: '体重', group: '身体指标', unit: 'kg', kind: 'n2' },
  { key: 'bodyFat', label: '体脂率', group: '身体指标', unit: '%', kind: 'n1' },
  { key: 'abdomen', label: '腰围', group: '身体指标', unit: 'cm', kind: 'n1' },
  { key: 'baevskySI', label: 'Baevsky 指数', group: '身体指标', unit: '', kind: 'n1' },
  { key: 'restingHR', label: '静息心率', group: '心率', unit: 'bpm', kind: 'n0' },
  { key: 'hrv', label: 'HRV (rMSSD)', group: '心率', unit: 'ms', kind: 'n1' },
  { key: 'hrvSDNN', label: 'HRV (SDNN)', group: '心率', unit: 'ms', kind: 'n1' },
  { key: 'avgSleepingHR', label: '平均睡眠心率', group: '心率', unit: 'bpm', kind: 'n1' },
  { key: 'sleepSecs', label: '睡眠时长', group: '睡眠', unit: '', kind: 'sec' },
  { key: 'sleepScore', label: '睡眠评分', group: '睡眠', unit: '', kind: 'n0' },
  { key: 'sleepQuality', label: '睡眠质量', group: '睡眠', unit: '', kind: 'n0' },
  { key: 'feel', label: '感觉', group: '主观感受', unit: '', kind: 'n0' },
  { key: 'soreness', label: '酸痛', group: '主观感受', unit: '', kind: 'n0' },
  { key: 'fatigue', label: '疲劳', group: '主观感受', unit: '', kind: 'n0' },
  { key: 'stress', label: '压力', group: '主观感受', unit: '', kind: 'n0' },
  { key: 'mood', label: '情绪', group: '主观感受', unit: '', kind: 'n0' },
  { key: 'motivation', label: '动力', group: '主观感受', unit: '', kind: 'n0' },
  { key: 'readiness', label: '状态', group: '主观感受', unit: '', kind: 'n1' },
  { key: 'injury', label: '伤病', group: '主观感受', unit: '', kind: 'n0' },
  { key: 'spO2', label: '血氧', group: '生理指标', unit: '%', kind: 'n1' },
  { key: 'systolic', label: '收缩压', group: '生理指标', unit: 'mmHg', kind: 'n0' },
  { key: 'diastolic', label: '舒张压', group: '生理指标', unit: 'mmHg', kind: 'n0' },
  { key: 'bloodGlucose', label: '血糖', group: '生理指标', unit: '', kind: 'n2' },
  { key: 'lactate', label: '乳酸', group: '生理指标', unit: '', kind: 'n2' },
  { key: 'respiration', label: '呼吸率', group: '生理指标', unit: '', kind: 'n1' },
  { key: 'vo2max', label: '最大摄氧量', group: '生理指标', unit: '', kind: 'n1' },
  { key: 'kcalConsumed', label: '摄入热量', group: '营养水分', unit: 'kcal', kind: 'n0' },
  { key: 'hydration', label: '补水评分', group: '营养水分', unit: '', kind: 'n0' },
  { key: 'hydrationVolume', label: '补水量', group: '营养水分', unit: '', kind: 'n1' },
  { key: 'carbohydrates', label: '碳水', group: '营养水分', unit: 'g', kind: 'n1' },
  { key: 'protein', label: '蛋白质', group: '营养水分', unit: 'g', kind: 'n1' },
  { key: 'fatTotal', label: '脂肪', group: '营养水分', unit: 'g', kind: 'n1' },
  { key: 'steps', label: '步数', group: '活动与其它', unit: '步', kind: 'n0' },
  { key: 'menstrualPhase', label: '月经周期', group: '活动与其它', unit: '', kind: 'raw' },
  { key: 'menstrualPhasePredicted', label: '预测周期', group: '活动与其它', unit: '', kind: 'raw' },
  { key: 'comments', label: '备注', group: '活动与其它', unit: '', kind: 'raw' },
  { key: 'updated', label: '更新时间', group: '活动与其它', unit: '', kind: 'raw' },
  { key: 'tempWeight', label: '临时体重', group: '活动与其它', unit: '', kind: 'bool' },
  { key: 'tempRestingHR', label: '临时静息心率', group: '活动与其它', unit: '', kind: 'bool' },
  { key: 'locked', label: '锁定', group: '活动与其它', unit: '', kind: 'bool' }
];

function waHas(v: Object | undefined): boolean {
  return v !== undefined && v !== null && v !== '';
}

function waFmt(v: Object | undefined, kind: string, unit: string): string {
  if (!waHas(v)) {
    return '暂无数据';
  }
  if (kind === 'bool') {
    return getBool({ 'v': v as Object }, 'v') ? '是' : '否';
  }
  if (kind === 'sec') {
    const s: number = Math.round(getNum({ 'v': v as Object }, 'v'));
    const h: number = Math.floor(s / 3600);
    const m: number = Math.round((s % 3600) / 60);
    const out: string = (h > 0 ? String(h) + 'h' : '') + (m > 0 ? String(m) + 'm' : '');
    return out.length > 0 ? out : '0m';
  }
  if (kind === 'sport') {
    if (!Array.isArray(v)) {
      return '—';
    }
    const arr: Array<JsonObj> = getArr({ 'v': v as Object }, 'v');
    if (arr.length === 0) {
      return '—';
    }
    const parts: Array<string> = [];
    for (let i = 0; i < arr.length; i++) {
      const e: string = hasKey(arr[i], 'eftp') && arr[i]['eftp'] !== null
        ? String(Math.round(getNum(arr[i], 'eftp'))) + 'w' : '—';
      parts.push(getStr(arr[i], 'type', '?') + ' ' + e);
    }
    return parts.join(' · ');
  }
  if (kind === 'raw') {
    return String(v);
  }
  let n: number = NaN;
  if (typeof v === 'number') {
    n = v as number;
  } else if (typeof v === 'string') {
    n = Number(v as string);
  }
  if (!Number.isFinite(n)) {
    return String(v);
  }
  const d: number = kind === 'n2' ? 2 : (kind === 'n1' ? 1 : 0);
  return n.toLocaleString('zh-CN', { minimumFractionDigits: d, maximumFractionDigits: d }) + (unit.length > 0 ? unit : '');
}

function wellRawNum(w: WellnessPoint, key: string): number | undefined {
  const raw: JsonObj = w.raw;
  if (!hasKey(raw, key) || raw[key] === null || raw[key] === undefined) {
    return undefined;
  }
  const rv: Object = raw[key];
  if (typeof rv === 'number') {
    const n: number = rv as number;
    return Number.isFinite(n) ? n : undefined;
  }
  if (typeof rv === 'string') {
    const n: number = Number(rv as string);
    return Number.isFinite(n) ? n : undefined;
  }
  return undefined;
}

/** 健康数据页：6 KPI sparkline、12 指标趋势、范围切换、5 统计卡、写入表单、近 10 天表、全部字段明细 */
@Component
export struct HealthView {
  @Prop c: PaletteColors;
  @Watch('onVersion')
  @Prop version: number = 0;
  onReload: () => void = () => {};

  @State dash: Dashboard | undefined = undefined;
  @State metric: string = 'restingHR';
  @State days: number = 30;
  @State toast: string = '';
  @State showForm: boolean = false;
  @State expanded: boolean = false;
  @State saving: boolean = false;
  @State fDate: string = '';
  @State fWeight: string = '';
  @State fRhr: string = '';
  @State fSleepH: string = '';
  @State fHrv: string = '';
  @State fSleepScore: string = '';
  @State fSteps: string = '';
  @State fVo2: string = '';

  aboutToAppear(): void {
    this.fDate = todayIso();
    this.onVersion();
  }

  private onVersion(): void {
    this.dash = DataRepository.getInstance().getDashboard();
  }

  private metrics(): Array<WellMetricDef> {
    return [
      { key: 'restingHR', label: '静息心率', unit: 'bpm', color: this.c.red, dec: 0 },
      { key: 'weight', label: '体重', unit: 'kg', color: this.c.green, dec: 2 },
      { key: 'sleepSecs', label: '睡眠时长', unit: '小时', color: this.c.indigo, dec: 1 },
      { key: 'steps', label: '步数', unit: '步', color: this.c.cyan, dec: 0 },
      { key: 'sleepScore', label: '睡眠评分', unit: '分', color: this.c.violet, dec: 0 },
      { key: 'sleepQuality', label: '睡眠质量', unit: '级', color: this.c.pink, dec: 0 },
      { key: 'vo2max', label: '最大摄氧量', unit: '', color: this.c.orange, dec: 1 },
      { key: 'ctl', label: '体能 CTL', unit: '', color: this.c.indigo, dec: 1 },
      { key: 'atl', label: '疲劳 ATL', unit: '', color: this.c.orange, dec: 1 },
      { key: 'rampRate', label: '负荷斜率', unit: '', color: this.c.pink, dec: 2 },
      { key: 'ctlLoad', label: 'CTL 负荷', unit: '', color: this.c.cyan, dec: 0 },
      { key: 'atlLoad', label: 'ATL 负荷', unit: '', color: this.c.red, dec: 0 }
    ];
  }

  private metricDef(key: string): WellMetricDef {
    const list: Array<WellMetricDef> = this.metrics();
    for (let i = 0; i < list.length; i++) {
      if (list[i].key === key) {
        return list[i];
      }
    }
    return list[0];
  }

  private rows(): Array<WellnessPoint> {
    const d: Dashboard | undefined = this.dash;
    return d === undefined ? [] : d.wellnessAll;
  }

  /** 升序的健康行（与网页端 wellSeries 相同口径） */
  private sortedRows(): Array<WellnessPoint> {
    const out: Array<WellnessPoint> = this.rows().slice();
    out.sort((a: WellnessPoint, b: WellnessPoint) => a.date.localeCompare(b.date));
    return out;
  }

  private metricValue(w: WellnessPoint, key: string): number | undefined {
    if (key === 'sleepSecs') {
      const s: number | undefined = wellRawNum(w, 'sleepSecs');
      return s === undefined ? undefined : s / 3600;
    }
    return wellRawNum(w, key);
  }

  private fullSeries(key: string): Array<ChartPoint> {
    const rows: Array<WellnessPoint> = this.sortedRows();
    const out: Array<ChartPoint> = [];
    for (let i = 0; i < rows.length; i++) {
      const v: number | undefined = this.metricValue(rows[i], key);
      if (v !== undefined) {
        out.push({ label: rows[i].date, value: v });
      }
    }
    return out;
  }

  /** 按最近 N 天过滤（days=0 全部） */
  private rangeSeries(key: string, days: number): Array<ChartPoint> {
    const full: Array<ChartPoint> = this.fullSeries(key);
    if (days <= 0 || full.length === 0) {
      return full;
    }
    const last: string = full[full.length - 1].label;
    const startMs: number = Date.parse(last + 'T00:00:00Z') - (days - 1) * 86400000;
    const out: Array<ChartPoint> = [];
    for (let i = 0; i < full.length; i++) {
      const ms: number = Date.parse(full[i].label + 'T00:00:00Z');
      if (Number.isFinite(ms) && ms >= startMs) {
        out.push(full[i]);
      }
    }
    return out;
  }

  private kpis(): Array<KpiItem> {
    const keys: Array<string> = ['restingHR', 'weight', 'sleepSecs', 'steps', 'vo2max', 'ctl'];
    const out: Array<KpiItem> = [];
    for (let i = 0; i < keys.length; i++) {
      const full: Array<ChartPoint> = this.fullSeries(keys[i]);
      if (full.length === 0) {
        continue;
      }
      const def: WellMetricDef = this.metricDef(keys[i]);
      const cur: ChartPoint = full[full.length - 1];
      let delta: string = '';
      let deltaColor: string = this.c.ink3;
      if (full.length > 1) {
        const prev: ChartPoint = full[full.length - 2];
        const d: number = cur.value - prev.value;
        if (Math.abs(d) < 0.0001) {
          delta = '— 持平';
        } else {
          const pct: number = prev.value !== 0 ? Math.abs(d / prev.value * 100) : 0;
          const up: boolean = d > 0;
          delta = (up ? '▲ ' : '▼ ') + pct.toFixed(1) + '%';
          deltaColor = up ? this.c.red : this.c.green;
        }
      }
      const spark: Array<number> = [];
      const src: Array<ChartPoint> = full.slice(-30);
      for (let j = 0; j < src.length; j++) {
        spark.push(src[j].value);
      }
      out.push({
        key: keys[i], label: def.label, unit: def.unit, color: def.color, dec: def.dec,
        value: cur.value.toLocaleString('zh-CN', { minimumFractionDigits: def.dec, maximumFractionDigits: def.dec }),
        delta: delta, deltaColor: deltaColor, spark: spark
      });
    }
    return out;
  }

  private tabs(): Array<WellMetricDef> {
    const out: Array<WellMetricDef> = [];
    const defs: Array<WellMetricDef> = this.metrics();
    for (let i = 0; i < defs.length; i++) {
      if (this.fullSeries(defs[i].key).length > 0) {
        out.push(defs[i]);
      }
    }
    return out;
  }

  private ensureMetric(): void {
    if (this.fullSeries(this.metric).length === 0) {
      const t: Array<WellMetricDef> = this.tabs();
      if (t.length > 0) {
        this.metric = t[0].key;
      }
    }
  }

  private stats(): Array<Array<string>> {
    const s: Array<ChartPoint> = this.rangeSeries(this.metric, this.days);
    if (s.length === 0) {
      return [];
    }
    const def: WellMetricDef = this.metricDef(this.metric);
    let sum: number = 0;
    let mn: number = s[0].value;
    let mx: number = s[0].value;
    for (let i = 0; i < s.length; i++) {
      sum += s[i].value;
      if (s[i].value < mn) {
        mn = s[i].value;
      }
      if (s[i].value > mx) {
        mx = s[i].value;
      }
    }
    const f = (v: number): string => v.toLocaleString('zh-CN', { minimumFractionDigits: def.dec, maximumFractionDigits: def.dec });
    return [
      ['最新', f(s[s.length - 1].value)],
      ['平均', f(sum / s.length)],
      ['最低', f(mn)],
      ['最高', f(mx)],
      ['记录', String(s.length) + ' 天']
    ];
  }

  private recentRows(): Array<WellnessPoint> {
    return this.rows().slice(0, 10);
  }

  private colValue(w: WellnessPoint, key: string): string {
    const raw: JsonObj = w.raw;
    if (!hasKey(raw, key) || raw[key] === null || raw[key] === undefined || raw[key] === '') {
      return '';
    }
    const rv: Object = raw[key];
    if (typeof rv !== 'number' && typeof rv !== 'string') {
      return '';
    }
    const n: number = typeof rv === 'number' ? (rv as number) : Number(rv as string);
    if (!Number.isFinite(n)) {
      return '';
    }
    if (key === 'weight') {
      return n.toFixed(2) + ' kg';
    }
    if (key === 'restingHR') {
      return String(Math.round(n));
    }
    if (key === 'sleepSecs') {
      return (n / 3600).toFixed(1) + 'h';
    }
    if (key === 'steps') {
      return Math.round(n).toLocaleString('zh-CN');
    }
    if (key === 'vo2max') {
      return n.toFixed(1);
    }
    return String(Math.round(n));
  }

  private presentKeys(): Array<string> {
    const rows: Array<WellnessPoint> = this.rows();
    const seen: JsonObj = {} as JsonObj;
    for (let i = 0; i < rows.length; i++) {
      const raw: JsonObj = rows[i].raw;
      const ks: Array<string> = Object.keys(raw);
      for (let j = 0; j < ks.length; j++) {
        const k: string = ks[j];
        if (k !== 'id' && waHas(raw[k])) {
          seen[k] = true;
        }
      }
    }
    return Object.keys(seen);
  }

  private presentCount(): number {
    return this.presentKeys().length;
  }

  private latestValue(key: string): Object | undefined {
    const rows: Array<WellnessPoint> = this.rows();
    for (let i = 0; i < rows.length; i++) {
      const raw: JsonObj = rows[i].raw;
      if (hasKey(raw, key) && waHas(raw[key])) {
        return raw[key];
      }
    }
    return undefined;
  }

  private readyFields(): Array<WellFieldDef> {
    const pres: Array<string> = this.presentKeys();
    const out: Array<WellFieldDef> = [];
    for (let i = 0; i < WELL_ALL_FIELDS.length; i++) {
      if (pres.indexOf(WELL_ALL_FIELDS[i].key) >= 0) {
        out.push(WELL_ALL_FIELDS[i]);
      }
    }
    return out;
  }

  private groups(): Array<string> {
    const out: Array<string> = [];
    for (let i = 0; i < WELL_ALL_FIELDS.length; i++) {
      const g: string = WELL_ALL_FIELDS[i].group;
      if (out.indexOf(g) < 0) {
        out.push(g);
      }
    }
    return out;
  }

  private chipsOf(g: string): Array<ChipItem> {
    const out: Array<ChipItem> = [];
    for (let i = 0; i < WELL_ALL_FIELDS.length; i++) {
      const f: WellFieldDef = WELL_ALL_FIELDS[i];
      if (f.group !== g) {
        continue;
      }
      const v: Object | undefined = this.latestValue(f.key);
      out.push({
        key: f.key, label: f.label,
        value: waHas(v) ? waFmt(v, f.kind, f.unit) : '暂无数据',
        has: waHas(v)
      });
    }
    return out;
  }

  private clearForm(): void {
    this.fWeight = '';
    this.fRhr = '';
    this.fSleepH = '';
    this.fHrv = '';
    this.fSleepScore = '';
    this.fSteps = '';
    this.fVo2 = '';
  }

  private async saveWellness(): Promise<void> {
    if (this.fDate.trim().length < 10) {
      this.toast = '请填写日期 YYYY-MM-DD';
      return;
    }
    const body: JsonObj = {} as JsonObj;
    const w: number = Number(this.fWeight);
    if (this.fWeight.trim().length > 0 && Number.isFinite(w)) {
      body['weight'] = w;
    }
    const r: number = Number(this.fRhr);
    if (this.fRhr.trim().length > 0 && Number.isFinite(r)) {
      body['restingHR'] = r;
    }
    const sl: number = Number(this.fSleepH);
    if (this.fSleepH.trim().length > 0 && Number.isFinite(sl)) {
      body['sleepSecs'] = Math.round(sl * 3600);
    }
    const h: number = Number(this.fHrv);
    if (this.fHrv.trim().length > 0 && Number.isFinite(h)) {
      body['hrv'] = h;
    }
    const sc: number = Number(this.fSleepScore);
    if (this.fSleepScore.trim().length > 0 && Number.isFinite(sc)) {
      body['sleepScore'] = sc;
    }
    const st: number = Number(this.fSteps);
    if (this.fSteps.trim().length > 0 && Number.isFinite(st)) {
      body['steps'] = st;
    }
    const vo: number = Number(this.fVo2);
    if (this.fVo2.trim().length > 0 && Number.isFinite(vo)) {
      body['vo2max'] = vo;
    }
    if (Object.keys(body).length === 0) {
      this.toast = '请至少填写一个字段';
      return;
    }
    this.saving = true;
    try {
      await ApiClient.getInstance().put('/api/wellness/' + this.fDate.trim(), body);
      this.toast = '✅ 健康数据已写入 intervals.icu';
      this.onReload();
    } catch (e) {
      this.toast = '写入失败：' + (e instanceof Error ? e.message : String(e));
    }
    this.saving = false;
  }

  @Builder
  KpiCard(it: KpiItem) {
    Column({ space: 4 }) {
      Row({ space: 5 }) {
        Circle().width(7).height(7).fill(it.color)
        Text(it.label).fontSize(11).fontWeight(FontWeight.Medium).fontColor(this.c.ink2).maxLines(1)
      }
      Row({ space: 3 }) {
        Text(it.value).fontSize(20).fontWeight(FontWeight.Bold).fontColor(this.c.ink).maxLines(1)
        if (it.unit.length > 0) {
          Text(it.unit).fontSize(10).fontColor(this.c.ink3)
        }
      }.alignItems(VerticalAlign.Bottom)
      SparklineCanvas({ points: it.spark, color: it.color, chartWidth: 128, chartHeight: 26 })
      if (it.delta.length > 0) {
        Text(it.delta).fontSize(10).fontWeight(FontWeight.Medium).fontColor(it.deltaColor)
      }
    }
    .width('48.5%')
    .padding(11)
    .backgroundColor(this.c.card)
    .borderRadius(14)
    .border({ width: 1, color: this.c.line })
    .alignItems(HorizontalAlign.Start)
    .onClick(() => { this.metric = it.key; })
  }

  @Builder
  FormField(p: FormFieldParams) {
    Row({ space: 8 }) {
      Text(p.label).fontSize(12).fontColor(this.c.ink2).width(84)
      TextInput({ placeholder: p.placeholder, text: p.value }).layoutWeight(1).height(40).fontSize(13)
        .backgroundColor(this.c.bg).borderRadius(9)
        .onChange((v: string) => { p.onInput(v); })
    }.width('100%')
  }

  @Builder
  Chip(item: ChipItem) {
    Column({ space: 3 }) {
      Text(item.label).fontSize(11).fontColor(this.c.ink2).fontWeight(FontWeight.Medium).maxLines(1)
      Text(item.value).fontSize(12).fontWeight(FontWeight.Bold)
        .fontColor(item.has ? this.c.green : this.c.ink3).maxLines(2)
    }
    .width('48.5%')
    .padding(9)
    .backgroundColor(item.has ? this.c.greenSoft : this.c.card2)
    .borderRadius(9)
    .border({ width: 1, color: item.has ? this.c.green : this.c.line })
    .alignItems(HorizontalAlign.Start)
  }

  build() {
    Column() {
      Row({ space: 8 }) {
        Circle().width(8).height(8).fill(this.c.primary)
        Text('健康数据').fontSize(17).fontWeight(FontWeight.Bold).fontColor(this.c.ink)
        Blank()
        Text('来自 intervals.icu · 近 ' + String(this.rows().length) + ' 天每日记录')
          .fontSize(10).fontColor(this.c.ink3)
      }.width('100%').padding({ left: 14, right: 14, top: 8, bottom: 6 })

      if (this.dash === undefined) {
        StateBox({ c: this.c, text: '正在加载健康数据…', loading: true })
      } else {
        Scroll() {
          Column({ space: 12 }) {
            if (this.toast.length > 0) {
              Text(this.toast).fontSize(12).fontColor('#FFFFFF').backgroundColor(this.c.primary)
                .padding({ left: 10, right: 10, top: 6, bottom: 6 }).borderRadius(8).width('100%')
                .onClick(() => { this.toast = ''; })
            }

            // 写入健康数据
            Row({ space: 8 }) {
              Text('＋ 写入健康数据').fontSize(12).fontWeight(FontWeight.Medium).fontColor(this.c.primary)
                .padding({ left: 11, right: 11, top: 6, bottom: 6 })
                .backgroundColor(this.c.primarySoft).borderRadius(99)
                .onClick(() => { this.showForm = !this.showForm; })
              Text('PUT /api/wellness/{date} 同步回 intervals.icu').fontSize(10).fontColor(this.c.ink3).layoutWeight(1)
            }.width('100%')

            if (this.showForm) {
              Column({ space: 8 }) {
                Text('写入某日健康数据').fontSize(14).fontWeight(FontWeight.Bold).fontColor(this.c.ink)
                this.FormField({ label: '日期', placeholder: 'YYYY-MM-DD', value: this.fDate, onInput: (v: string) => { this.fDate = v; } })
                this.FormField({ label: '体重 kg', placeholder: '如 72.5', value: this.fWeight, onInput: (v: string) => { this.fWeight = v; } })
                this.FormField({ label: '静息心率', placeholder: 'bpm', value: this.fRhr, onInput: (v: string) => { this.fRhr = v; } })
                this.FormField({ label: '睡眠时长 h', placeholder: '小时，如 7.5', value: this.fSleepH, onInput: (v: string) => { this.fSleepH = v; } })
                this.FormField({ label: 'HRV', placeholder: 'rMSSD ms', value: this.fHrv, onInput: (v: string) => { this.fHrv = v; } })
                this.FormField({ label: '睡眠评分', placeholder: '分', value: this.fSleepScore, onInput: (v: string) => { this.fSleepScore = v; } })
                this.FormField({ label: '步数', placeholder: '步', value: this.fSteps, onInput: (v: string) => { this.fSteps = v; } })
                this.FormField({ label: '最大摄氧量', placeholder: 'VO2max', value: this.fVo2, onInput: (v: string) => { this.fVo2 = v; } })
                Row({ space: 10 }) {
                  Button('清空').layoutWeight(1).height(38).backgroundColor(this.c.card2).fontColor(this.c.ink2)
                    .onClick(() => { this.clearForm(); })
                  Button(this.saving ? '写入中…' : '保存并写入').layoutWeight(2).height(38)
                    .backgroundColor(this.c.primary).fontColor('#FFFFFF')
                    .onClick(() => { void this.saveWellness(); })
                }.width('100%')
              }
              .padding(14).backgroundColor(this.c.card).borderRadius(14).width('100%')
              .alignItems(HorizontalAlign.Start)
            }

            // 6 KPI sparkline
            if (this.kpis().length > 0) {
              Flex({ wrap: FlexWrap.Wrap, justifyContent: FlexAlign.SpaceBetween }) {
                ForEach(this.kpis(), (it: KpiItem) => {
                  this.KpiCard(it)
                }, (it: KpiItem) => it.key)
              }.width('100%')
            }

            // 指标 tabs
            Column({ space: 10 }) {
              Flex({ wrap: FlexWrap.Wrap }) {
                ForEach(this.tabs(), (m: WellMetricDef) => {
                  Row({ space: 5 }) {
                    Circle().width(6).height(6).fill(m.color)
                    Text(m.label).fontSize(12).fontWeight(FontWeight.Medium)
                      .fontColor(this.metric === m.key ? '#FFFFFF' : this.c.ink2)
                  }
                  .padding({ left: 10, right: 10, top: 6, bottom: 6 })
                  .backgroundColor(this.metric === m.key ? m.color : this.c.primarySoft)
                  .borderRadius(99).margin({ right: 6, bottom: 6 })
                  .onClick(() => { this.metric = m.key; })
                }, (m: WellMetricDef) => m.key)
              }.width('100%')

              Row() {
                Row({ space: 6 }) {
                  Circle().width(8).height(8).fill(this.metricDef(this.metric).color)
                  Text(this.metricDef(this.metric).label).fontSize(14).fontWeight(FontWeight.Bold).fontColor(this.c.ink)
                  Text(this.metricDef(this.metric).unit).fontSize(11).fontColor(this.c.ink3)
                }
                Blank()
                Text(this.metricDef(this.metric).label + ' · ' +
                  (this.days > 0 ? ('近 ' + String(this.days) + ' 天') : '全部') + ' · ' +
                  String(this.rangeSeries(this.metric, this.days).length) + ' 条记录')
                  .fontSize(10).fontColor(this.c.ink3)
              }.width('100%')

              Row({ space: 6 }) {
                ForEach([14, 30, 90, 0], (d: number) => {
                  Text(d > 0 ? ('近 ' + String(d) + ' 天') : '全部').fontSize(11)
                    .fontColor(this.days === d ? '#FFFFFF' : this.c.ink2)
                    .backgroundColor(this.days === d ? this.c.primary : this.c.card2)
                    .padding({ left: 9, right: 9, top: 5, bottom: 5 }).borderRadius(8)
                    .onClick(() => { this.days = d; })
                }, (d: number) => String(d))
              }.width('100%')

              if (this.rangeSeries(this.metric, this.days).length > 0) {
                WellAreaCanvas({
                  points: this.rangeSeries(this.metric, this.days),
                  color: this.metricDef(this.metric).color,
                  dec: this.metricDef(this.metric).dec,
                  chartHeight: 210,
                  gridColor: this.c.line, axisColor: this.c.ink3
                })
                Row({ space: 6 }) {
                  ForEach(this.stats(), (st: Array<string>) => {
                    Column({ space: 2 }) {
                      Text(st[0]).fontSize(10).fontColor(this.c.ink3)
                      Text(st[1]).fontSize(12).fontWeight(FontWeight.Bold).fontColor(this.c.ink).maxLines(1)
                    }.layoutWeight(1).padding({ top: 8, bottom: 8 })
                    .backgroundColor(this.c.card2).borderRadius(8)
                  }, (st: Array<string>) => st[0])
                }.width('100%')
              } else {
                Text('该指标暂无数据').fontSize(12).fontColor(this.c.ink3).padding(14)
              }
            }
            .padding(12).backgroundColor(this.c.card).borderRadius(16).width('100%')
            .alignItems(HorizontalAlign.Start)

            // 最近 10 天记录表
            Column({ space: 6 }) {
              Text('最近 10 天记录').fontSize(14).fontWeight(FontWeight.Bold).fontColor(this.c.ink)
              Row() {
                Text('日期').fontSize(10).fontColor(this.c.ink3).width(84)
                Text('体重').fontSize(10).fontColor(this.c.ink3).layoutWeight(1).textAlign(TextAlign.End)
                Text('RHR').fontSize(10).fontColor(this.c.ink3).layoutWeight(1).textAlign(TextAlign.End)
                Text('睡眠').fontSize(10).fontColor(this.c.ink3).layoutWeight(1).textAlign(TextAlign.End)
                Text('步数').fontSize(10).fontColor(this.c.ink3).layoutWeight(1).textAlign(TextAlign.End)
                Text('VO₂max').fontSize(10).fontColor(this.c.ink3).layoutWeight(1).textAlign(TextAlign.End)
              }.width('100%').padding({ bottom: 5 }).border({ width: { bottom: 1 }, color: this.c.line })
              ForEach(this.recentRows(), (w: WellnessPoint) => {
                Row() {
                  Text(w.date).fontSize(10).fontColor(this.c.ink2).width(84)
                  Text(this.colValue(w, 'weight') || '--').fontSize(10).fontColor(this.c.ink).layoutWeight(1).textAlign(TextAlign.End)
                  Text(this.colValue(w, 'restingHR') || '--').fontSize(10).fontColor(this.c.ink).layoutWeight(1).textAlign(TextAlign.End)
                  Text(this.colValue(w, 'sleepSecs') || '--').fontSize(10).fontColor(this.c.ink).layoutWeight(1).textAlign(TextAlign.End)
                  Text(this.colValue(w, 'steps') || '--').fontSize(10).fontColor(this.c.ink).layoutWeight(1).textAlign(TextAlign.End)
                  Text(this.colValue(w, 'vo2max') || '--').fontSize(10).fontColor(this.c.ink).layoutWeight(1).textAlign(TextAlign.End)
                }.width('100%').padding({ top: 5, bottom: 5 }).border({ width: { bottom: 1 }, color: this.c.line })
              }, (w: WellnessPoint) => w.date)
            }
            .padding(12).backgroundColor(this.c.card).borderRadius(16).width('100%')
            .alignItems(HorizontalAlign.Start)

            // 全部健康指标明细
            Column({ space: 8 }) {
              Row() {
                Text('全部健康指标明细').fontSize(14).fontWeight(FontWeight.Bold).fontColor(this.c.ink)
                Blank()
                Text('共 ' + String(WELL_ALL_FIELDS.length) + ' 项 · 有值 ' + String(this.presentCount()) + ' 项')
                  .fontSize(10).fontColor(this.c.ink2).backgroundColor(this.c.card2)
                  .padding({ left: 8, right: 8, top: 3, bottom: 3 }).borderRadius(99)
              }.width('100%')
              if (this.rows().length === 0) {
                Text('暂无健康数据，先在「数据同步」拉取 intervals.icu 数据。').fontSize(12).fontColor(this.c.ink3)
              } else {
                Text('intervals.icu 每日健康接口共返回 ' + String(WELL_ALL_FIELDS.length) +
                  ' 项字段，当前有 ' + String(this.presentCount()) + ' 项存在数据（绿色高亮）。无值字段保留占位以便对照。')
                  .fontSize(11).fontColor(this.c.ink3).lineHeight(17)
                ForEach(this.groups(), (g: string) => {
                  Column({ space: 6 }) {
                    Text(g).fontSize(12).fontWeight(FontWeight.Bold).fontColor(this.c.ink).margin({ top: 4 })
                    Flex({ wrap: FlexWrap.Wrap, justifyContent: FlexAlign.SpaceBetween }) {
                      ForEach(this.chipsOf(g), (ch: ChipItem) => {
                        this.Chip(ch)
                      }, (ch: ChipItem) => ch.key)
                    }.width('100%')
                  }.width('100%').alignItems(HorizontalAlign.Start)
                }, (g: string) => g)

                Text('每日明细（有值字段 · 共 ' + String(this.rows().length) + ' 天）')
                  .fontSize(12).fontWeight(FontWeight.Bold).fontColor(this.c.ink).margin({ top: 6 })
                Scroll() {
                  Column() {
                    Row() {
                      Text('日期').fontSize(10).fontColor(this.c.ink3).width(84)
                      ForEach(this.readyFields(), (f: WellFieldDef) => {
                        Text(f.label).fontSize(10).fontColor(this.c.ink3).width(76).maxLines(1)
                      }, (f: WellFieldDef) => f.key)
                    }.width('100%').padding({ top: 5, bottom: 5 }).border({ width: { bottom: 1 }, color: this.c.line })
                    ForEach(this.expanded ? this.rows() : this.rows().slice(0, 30), (w: WellnessPoint) => {
                      Row() {
                        Text(w.date).fontSize(10).fontColor(this.c.ink2).width(84)
                        ForEach(this.readyFields(), (f: WellFieldDef) => {
                          Text(waHas(w.raw[f.key]) ? waFmt(w.raw[f.key], f.kind, f.unit) : '–')
                            .fontSize(10).fontColor(waHas(w.raw[f.key]) ? this.c.ink : this.c.ink3)
                            .width(76).maxLines(1)
                        }, (f: WellFieldDef) => f.key)
                      }.width('100%').padding({ top: 5, bottom: 5 }).border({ width: { bottom: 1 }, color: this.c.line })
                    }, (w: WellnessPoint) => w.date)
                  }
                }.scrollable(ScrollDirection.Horizontal).width('100%')
                if (this.rows().length > 30) {
                  Text(this.expanded ? '收起（仅看近 30 天）' : '显示全部 ' + String(this.rows().length) + ' 天')
                    .fontSize(12).fontColor(this.c.primary).padding({ top: 6, bottom: 4 })
                    .onClick(() => { this.expanded = !this.expanded; })
                }
              }
            }
            .padding(12).backgroundColor(this.c.card).borderRadius(16).width('100%')
            .alignItems(HorizontalAlign.Start)

            AiCard({ c: this.c, title: '健康 AI 解读', endpoint: '/api/ai/health', autoLoad: true })
          }.padding({ left: 12, right: 12, bottom: 28 })
        }.layoutWeight(1)
      }
    }
    .width('100%').height('100%').backgroundColor(this.c.bg)
  }
}
