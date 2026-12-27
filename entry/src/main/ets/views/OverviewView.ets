import { PaletteColors, SPORT_ICON } from '../common/Constants';
import { fmtKm, fmtNum, fmtDurClock, fmtPace, fmtDateShort } from '../common/Format';
import { JsonObj, getStr, getNum, getArr, getObj, getBool } from '../common/JsonUtil';
import { Dashboard, Activity, EventPlan, SportMeta, WellnessPoint, eventFromJson, wellnessFromJson } from '../data/Models';
import { DataRepository } from '../data/DataRepository';
import { SectionTitle, KpiCell, StateBox, TagChip } from '../components/CommonComponents';
import { BarChartCanvas, ChartPoint, LineChartCanvas } from '../components/charts/Charts';

/** 运动总览：hero + 模块开关/排序 + KPI + 最佳 + 装备 + 月柱状 + 月报/年报 + 负荷 + 最近活动 + 今日计划 + 健康 */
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
  @State showMore: boolean = false;
  @State dash: Dashboard | undefined = undefined;

  aboutToAppear(): void {
    this.onVersion();
  }

  private onVersion(): void {
    this.dash = DataRepository.getInstance().getDashboard();
  }

  private moduleOrder(): Array<string> {
    const v: Object | undefined = this.uiConfig['ov_modules'];
    const out: Array<string> = [];
    if (v !== undefined && Array.isArray(v)) {
      for (let i = 0; i < v.length; i++) {
        if (typeof v[i] === 'string') {
          out.push(v[i] as string);
        }
      }
    }
    if (out.length === 0) {
      return ['kpi', 'best', 'gear', 'bars', 'month', 'load', 'recent', 'plan', 'health'];
    }
    return out;
  }

  private visible(key: string): boolean {
    const v: Object | undefined = this.uiConfig['ov_' + key + '_on'];
    if (v === undefined) {
      return true;
    }
    return getBool(this.uiConfig, 'ov_' + key + '_on', true);
  }

  private sportLabel(key: string): string {
    if (key === 'ALL') {
      return '全部运动';
    }
    const d: Dashboard | undefined = this.dash;
    if (d === undefined) {
      return key;
    }
    const meta: JsonObj = getObj(d.sportMetaEffective, key);
    const label: string = getStr(meta, 'label', key);
    return (SPORT_ICON[key] ?? '🏅') + ' ' + label;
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

  private bucket(): JsonObj {
    const d: Dashboard | undefined = this.dash;
    if (d === undefined) {
      return {} as JsonObj;
    }
    return getObj(d.bySport, this.sportKey);
  }

  private yearOptions(): Array<string> {
    const d: Dashboard | undefined = this.dash;
    if (d === undefined) {
      return ['全部'];
    }
    const out: Array<string> = ['全部'];
    for (let i = 0; i < d.years.length; i++) {
      out.push(getStr(d.years[i], 'label'));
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
    const today: string = new Date().toISOString().slice(0, 10);
    for (let i = 0; i < d.events.length; i++) {
      if (d.events[i].date >= today && d.events[i].category !== 'race') {
        return d.events[i];
      }
    }
    return undefined;
  }

  private monthBars(): Array<ChartPoint> {
    const d: Dashboard | undefined = this.dash;
    if (d === undefined) {
      return [];
    }
    const bucket: JsonObj = this.bucket();
    const months: Array<JsonObj> = getArr(bucket, 'months');
    const src: Array<JsonObj> = months.length > 0 ? months : getArr(bucket, 'monthly');
    const out: Array<ChartPoint> = [];
    for (let i = 0; i < src.length; i++) {
      out.push({
        label: getStr(src[i], 'label', String(i + 1)),
        value: getNum(src[i], 'km', getNum(src[i], 'dist', 0))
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

  private heroPlanSafe(): EventPlan {
    const p: EventPlan | undefined = this.heroPlan();
    return p === undefined ? eventFromJson({} as JsonObj) : p;
  }

  private wellnessSafe(): WellnessPoint {
    const w: WellnessPoint | undefined = this.lastWellness();
    return w === undefined ? wellnessFromJson({} as JsonObj) : w;
  }

  @Builder
  HeroCard() {
    Column({ space: 8 }) {
      Row() {
        Text('今日训练').fontSize(12).fontColor(this.c.card)
          .backgroundColor(this.c.primary).padding({ left: 8, right: 8, top: 3, bottom: 3 }).borderRadius(99)
        Blank()
        Text(getStr(this.uiConfig, 'site_name', '运动工作台')).fontSize(12).fontColor(this.c.card)
      }.width('100%')
      if (this.heroPlan() !== undefined) {
        Text(this.heroPlanSafe().name).fontSize(19).fontWeight(FontWeight.Bold).fontColor('#FFFFFF').maxLines(2)
        Text(this.heroPlanSafe().date + (this.heroPlanSafe().time.length > 0 ? ' ' + this.heroPlanSafe().time : ''))
          .fontSize(12).fontColor('#E0E7FF')
        if (this.heroPlanSafe().description.length > 0) {
          Text(this.heroPlanSafe().description.split('\n')[0]).fontSize(12).fontColor('#E0E7FF').maxLines(2)
            .textOverflow({ overflow: TextOverflow.Ellipsis })
        }
        Text('查看详情 ›').fontSize(12).fontColor('#FFFFFF')
      } else {
        Text('今天没有安排训练课').fontSize(17).fontWeight(FontWeight.Bold).fontColor('#FFFFFF')
        Text('保持节奏，安心恢复').fontSize(12).fontColor('#E0E7FF')
      }
    }
    .width('100%')
    .padding(18)
    .backgroundColor(this.c.primary)
    .borderRadius(18)
    .alignItems(HorizontalAlign.Start)
    .onClick(() => {
      const p: EventPlan | undefined = this.heroPlan();
      if (p !== undefined) {
        this.onOpenPlan(p);
      }
    })
  }

  @Builder
  SportYearBar() {
    Row({ space: 8 }) {
      Select(this.sportSelectOptions())
        .selected(0)
        .value(this.sportLabel(this.sportKey))
        .onSelect((idx: number, _v: string) => {
          if (idx >= 0 && idx < (this.dash as Dashboard).sportList.length + 1) {
            this.sportKey = idx === 0 ? 'ALL' : (this.dash as Dashboard).sportList[idx - 1].key;
          }
        })
        .backgroundColor(this.c.card)
        .fontColor(this.c.ink)
        .layoutWeight(1)
        .height(36)
      Select(this.yearSelectOptions())
        .selected(this.yearIdx)
        .value(this.yearOptions()[this.yearIdx] ?? '全部')
        .onSelect((idx: number, _v: string) => { this.yearIdx = idx; })
        .backgroundColor(this.c.card)
        .fontColor(this.c.ink)
        .width(96)
        .height(36)
    }.width('100%')
  }

  private sportSelectOptions(): Array<SelectOption> {
    const out: Array<SelectOption> = [];
    const first: SelectOption = { value: '全部运动' };
    out.push(first);
    const d: Dashboard | undefined = this.dash;
    if (d !== undefined) {
      for (let i = 0; i < d.sportList.length; i++) {
        const s: SportMeta = d.sportList[i];
        const opt: SelectOption = { value: (SPORT_ICON[s.key] ?? '🏅') + ' ' + s.label };
        out.push(opt);
      }
    }
    return out;
  }

  build() {
    Column() {
      if (this.dash === undefined) {
        StateBox({ c: this.c, text: '正在加载工作台数据…', loading: true })
      } else {
        Scroll() {
          Column({ space: 14 }) {
            this.HeroCard()
            this.SportYearBar()

            ForEach(this.moduleOrder(), (key: string) => {
              if (this.visible(key)) {
                Column({ space: 10 }) {
                  if (key === 'kpi') {
                    SectionTitle({ c: this.c, title: '数据总览', sub: this.sportLabel(this.sportKey) })
                    Grid() {
                      ForEach(this.kpiItems(), (item: Array<string>) => {
                        GridItem() {
                          KpiCell({ c: this.c, label: item[0], value: item[1], unit: item[2] })
                        }
                      }, (item: Array<string>) => item[0])
                    }
                    .columnsTemplate('1fr 1fr')
                    .rowsGap(8).columnsGap(8).width('100%')
                  } else if (key === 'best') {
                    SectionTitle({ c: this.c, title: '年度最好成绩' })
                    Column({ space: 8 }) {
                      ForEach(this.bestItems(), (kv: Array<string>) => {
                        Row() {
                          Text(kv[0]).fontSize(13).fontColor(this.c.sub).layoutWeight(1)
                          Text(kv[1]).fontSize(16).fontWeight(FontWeight.Bold).fontColor(this.c.ink)
                        }.width('100%')
                      }, (kv: Array<string>) => kv[0])
                    }.padding(14).backgroundColor(this.c.card).borderRadius(14)
                  } else if (key === 'gear') {
                    SectionTitle({ c: this.c, title: '我的装备' })
                    Row() {
                      ForEach((this.dash as Dashboard).activities.slice(0, 30).filter((a: Activity) => a.gearName.length > 0)
                        .slice(0, 3), (a: Activity) => {
                        Column({ space: 4 }) {
                          Text('👟').fontSize(22)
                          Text(a.gearShort.length > 0 ? a.gearShort : a.gearName).fontSize(12)
                            .fontColor(this.c.ink).maxLines(1)
                        }.layoutWeight(1)
                        .padding(10).backgroundColor(this.c.primarySoft).borderRadius(12)
                      }, (a: Activity) => a.gearId + a.id)
                    }.width('100%')
                  } else if (key === 'bars') {
                    SectionTitle({ c: this.c, title: '每月运动量', sub: '公里' })
                    Column() {
                      BarChartCanvas({ c: this.c, points: this.monthBars(), chartHeight: 170 })
                    }.padding(12).backgroundColor(this.c.card).borderRadius(14)
                  } else if (key === 'month' || key === 'load') {
                    SectionTitle({ c: this.c, title: key === 'month' ? '月度运动报告' : '训练负荷趋势' })
                    Column({ space: 8 }) {
                      if (key === 'month') {
                        ForEach((this.dash as Dashboard).monthsReport.slice(-3).reverse(), (m: JsonObj) => {
                          Row({ space: 8 }) {
                            Text(getStr(m, 'label')).fontSize(13).fontColor(this.c.ink).layoutWeight(1)
                            Text(fmtKm(getNum(m, 'dist')) + ' km').fontSize(14).fontWeight(FontWeight.Bold)
                              .fontColor(this.c.primary)
                            Text('›').fontSize(16).fontColor(this.c.sub)
                          }
                          .width('100%').padding(10).backgroundColor(this.c.primarySoft).borderRadius(10)
                          .onClick(() => { this.onOpenReport('month', getStr(m, 'label')); })
                        }, (m: JsonObj) => getStr(m, 'label'))
                      } else {
                        LineChartCanvas({ c: this.c, points: this.trendPoints(), chartHeight: 150, showSecond: true })
                      }
                    }.padding(12).backgroundColor(this.c.card).borderRadius(14)
                  } else if (key === 'recent') {
                    SectionTitle({ c: this.c, title: '最近运动', sub: this.showMore ? '点击收起' : '更多' })
                    Column({ space: 8 }) {
                      ForEach(this.filteredActs().slice(0, this.showMore ? 40 : 8), (a: Activity) => {
                        Row({ space: 10 }) {
                          Text(SPORT_ICON[a.type] ?? '🏅').fontSize(20)
                          Column({ space: 2 }) {
                            Text(a.name.length > 0 ? a.name : a.date).fontSize(13).fontColor(this.c.ink).maxLines(1)
                            Text(a.date + ' · ' + fmtDurClock(a.durS)).fontSize(11).fontColor(this.c.sub)
                          }.layoutWeight(1).alignItems(HorizontalAlign.Start)
                          Column({ space: 2 }) {
                            Text(fmtKm(a.km) + ' km').fontSize(14).fontWeight(FontWeight.Bold).fontColor(this.c.ink)
                            if (a.paceS > 0) {
                              Text(fmtPace(a.paceS) + '/km').fontSize(11).fontColor(this.c.sub)
                            }
                          }.alignItems(HorizontalAlign.End)
                        }
                        .width('100%').padding(10).backgroundColor(this.c.card).borderRadius(12)
                        .onClick(() => { this.onOpenActivity(a.id); })
                      }, (a: Activity) => a.id)
                      Button(this.showMore ? '收起' : '加载更多')
                        .width('100%').height(36).fontSize(13)
                        .backgroundColor(this.c.primarySoft).fontColor(this.c.primary)
                        .onClick(() => { this.showMore = !this.showMore; })
                    }
                  } else if (key === 'plan') {
                    SectionTitle({ c: this.c, title: '近期训练计划' })
                    Column({ space: 8 }) {
                      ForEach(this.upcomingPlans(), (p: EventPlan) => {
                        Row({ space: 8 }) {
                          Text(p.date.slice(5)).fontSize(12).fontColor(this.c.primary).width(48)
                          Text(p.name).fontSize(13).fontColor(this.c.ink).layoutWeight(1).maxLines(1)
                        }.padding(10).backgroundColor(this.c.primarySoft).borderRadius(10)
                        .onClick(() => { this.onOpenPlan(p); })
                      }, (p: EventPlan) => p.id)
                    }
                  } else if (key === 'health') {
                    SectionTitle({ c: this.c, title: '健康快照' })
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

  private kpiItems(): Array<Array<string>> {
    const b: JsonObj = this.bucket();
    const d: Dashboard | undefined = this.dash;
    return [
      ['总距离', fmtKm(getNum(b, 'dist', getNum(d === undefined ? {} as JsonObj : d.stats, 'total_km'))), 'km'],
      ['活动次数', fmtNum(getNum(b, 'count')), '次'],
      ['总时长', fmtDurClock(getNum(b, 'mins') * 60), ''],
      ['训练负荷', fmtNum(getNum(b, 'tss')), 'TSS']
    ];
  }

  private bestItems(): Array<Array<string>> {
    const b: JsonObj = this.bucket();
    const pb: JsonObj = getObj(b, 'pb');
    const out: Array<Array<string>> = [];
    const ks: Array<string> = Object.keys(pb);
    for (let i = 0; i < ks.length && i < 6; i++) {
      const v: Object = pb[ks[i]];
      out.push([ks[i], typeof v === 'string' ? (v as string) : JSON.stringify(v)]);
    }
    if (out.length === 0) {
      out.push(['暂无 PB 数据', '--']);
    }
    return out;
  }

  private upcomingPlans(): Array<EventPlan> {
    const d: Dashboard | undefined = this.dash;
    if (d === undefined) {
      return [];
    }
    const today: string = new Date().toISOString().slice(0, 10);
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
