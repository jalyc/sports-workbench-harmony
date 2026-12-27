import { PaletteColors, SPORT_ICON } from '../common/Constants';
import { fmtKm, fmtNum, fmtPace, fmtDurClock } from '../common/Format';
import { JsonObj, getStr, getNum, getArr, getObj } from '../common/JsonUtil';
import { Dashboard } from '../data/Models';
import { DataRepository } from '../data/DataRepository';
import { SectionTitle, StateBox } from '../components/CommonComponents';
import { BarChartCanvas, ChartPoint, HeatCalendarCanvas, LineChartCanvas } from '../components/charts/Charts';
import { AiCard } from '../components/AiCard';

/** 运动分析：分析速览 + PB 卡 + 近8周趋势 + 热力日历 + 星期分布 + 配速/强度分布 + AI 解读 */
@Component
export struct AnalysisView {
  @Prop c: PaletteColors;
  @Watch('onVersion')
  @Prop version: number = 0;
  onOpenActivity: (id: string) => void = () => {};

  @State dash: Dashboard | undefined = undefined;
  @State metric: number = 0;
  @State heatDays: Record<string, number> = {};

  private metrics: Array<string> = ['距离 km', '时长 min', '负荷 TSS'];

  aboutToAppear(): void {
    this.onVersion();
  }

  private onVersion(): void {
    this.dash = DataRepository.getInstance().getDashboard();
    this.buildHeat();
  }

  private analysis(): JsonObj {
    const d: Dashboard | undefined = this.dash;
    return d === undefined ? ({} as JsonObj) : d.analysis;
  }

  private buildHeat(): void {
    const d: Dashboard | undefined = this.dash;
    const out: Record<string, number> = {};
    if (d !== undefined) {
      for (let i = 0; i < d.activities.length; i++) {
        const a = d.activities[i];
        const key: string = a.date.slice(0, 10);
        if (key.length === 10) {
          out[key] = (out[key] ?? 0) + a.km;
        }
      }
    }
    this.heatDays = out;
  }

  private weeklyPoints(): Array<ChartPoint> {
    const weeks: Array<JsonObj> = getArr(this.analysis(), 'weekly');
    const out: Array<ChartPoint> = [];
    for (let i = 0; i < weeks.length; i++) {
      const w: JsonObj = weeks[i];
      let v: number = getNum(w, 'km');
      if (this.metric === 1) {
        v = getNum(w, 'mins');
      } else if (this.metric === 2) {
        v = getNum(w, 'tss');
      }
      out.push({ label: getStr(w, 'label', String(i + 1)), value: v });
    }
    return out;
  }

  private distPoints(): Array<ChartPoint> {
    const arr: Array<JsonObj> = getArr(this.analysis(), 'dist_bins');
    const out: Array<ChartPoint> = [];
    for (let i = 0; i < arr.length; i++) {
      out.push({ label: getStr(arr[i], 'label'), value: getNum(arr[i], 'count') });
    }
    return out;
  }

  private weekdayPoints(): Array<ChartPoint> {
    const arr: Array<JsonObj> = getArr(this.analysis(), 'weekday_dist');
    const out: Array<ChartPoint> = [];
    for (let i = 0; i < arr.length; i++) {
      out.push({ label: getStr(arr[i], 'label'), value: getNum(arr[i], 'km', getNum(arr[i], 'count')) });
    }
    return out;
  }

  private pbRows(): Array<Array<string>> {
    const pb: JsonObj = getObj(this.analysis(), 'pb');
    const out: Array<Array<string>> = [];
    const ks: Array<string> = Object.keys(pb);
    for (let i = 0; i < ks.length; i++) {
      const item: JsonObj = getObj(pb, ks[i]);
      const val: string = getStr(item, 'value', getStr(item, 'pace', ''));
      if (val.length > 0) {
        out.push([ks[i], val, getStr(item, 'date', '')]);
      }
    }
    return out;
  }

  build() {
    Column() {
      if (this.dash === undefined) {
        StateBox({ c: this.c, text: '正在加载分析数据…', loading: true })
      } else {
        Scroll() {
          Column({ space: 14 }) {
            // 分析速览
            Column({ space: 8 }) {
              SectionTitle({ c: this.c, title: '分析速览' })
              Row({ space: 8 }) {
                Column({ space: 2 }) {
                  Text('连续训练').fontSize(11).fontColor(this.c.sub)
                  Text(fmtNum(getNum(this.analysis(), 'streak')) + ' 天').fontSize(18)
                    .fontWeight(FontWeight.Bold).fontColor(this.c.primary)
                }.layoutWeight(1)
                Column({ space: 2 }) {
                  Text('总活动').fontSize(11).fontColor(this.c.sub)
                  Text(fmtNum(getNum(this.analysis(), 'total_activities', (this.dash as Dashboard).activities.length)) + ' 次')
                    .fontSize(18).fontWeight(FontWeight.Bold).fontColor(this.c.primary)
                }.layoutWeight(1)
                Column({ space: 2 }) {
                  Text('总距离').fontSize(11).fontColor(this.c.sub)
                  Text(fmtKm(getNum(getObj((this.dash as Dashboard).stats, 'all_sports'), 'dist', getNum((this.dash as Dashboard).stats, 'total_km'))))
                    .fontSize(18).fontWeight(FontWeight.Bold).fontColor(this.c.primary)
                }.layoutWeight(1)
              }
            }.padding(14).backgroundColor(this.c.card).borderRadius(16)

            // PB 卡
            Column({ space: 8 }) {
              SectionTitle({ c: this.c, title: '最好成绩（PB）' })
              ForEach(this.pbRows(), (row: Array<string>) => {
                Row({ space: 8 }) {
                  Text(row[0]).fontSize(13).fontColor(this.c.sub).layoutWeight(1)
                  Text(row[1]).fontSize(15).fontWeight(FontWeight.Bold).fontColor(this.c.ink)
                  Text(row[2]).fontSize(11).fontColor(this.c.sub).width(68).textAlign(TextAlign.End)
                }.padding({ top: 6, bottom: 6 })
              }, (row: Array<string>) => row[0])
            }.padding(14).backgroundColor(this.c.card).borderRadius(16)

            // 近8周趋势
            Column({ space: 8 }) {
              SectionTitle({ c: this.c, title: '近 8 周趋势' })
              Row({ space: 6 }) {
                ForEach(this.metrics, (m: string, idx: number) => {
                  Text(m).fontSize(12)
                    .fontColor(this.metric === idx ? this.c.card : this.c.primary)
                    .backgroundColor(this.metric === idx ? this.c.primary : this.c.primarySoft)
                    .padding({ left: 10, right: 10, top: 5, bottom: 5 }).borderRadius(99)
                    .onClick(() => { this.metric = idx; })
                }, (m: string) => m)
              }
              BarChartCanvas({ c: this.c, points: this.weeklyPoints(), chartHeight: 170 })
            }.padding(14).backgroundColor(this.c.card).borderRadius(16)

            // 训练热力日历
            Column({ space: 8 }) {
              SectionTitle({ c: this.c, title: '训练热力日历', sub: '按日距离' })
              HeatCalendarCanvas({ c: this.c, dayValues: this.heatDays })
            }.padding(14).backgroundColor(this.c.card).borderRadius(16)

            // 星期偏好 + 距离分布
            Column({ space: 8 }) {
              SectionTitle({ c: this.c, title: '星期几训练偏好' })
              BarChartCanvas({ c: this.c, points: this.weekdayPoints(), chartHeight: 140, highlightLast: false })
            }.padding(14).backgroundColor(this.c.card).borderRadius(16)

            Column({ space: 8 }) {
              SectionTitle({ c: this.c, title: '距离区间分布' })
              BarChartCanvas({ c: this.c, points: this.distPoints(), chartHeight: 140, highlightLast: false })
            }.padding(14).backgroundColor(this.c.card).borderRadius(16)

            // AI 能力
            AiCard({ c: this.c, title: '训练总结', endpoint: '/api/ai/summary', autoLoad: false })
            AiCard({ c: this.c, title: '训练建议', endpoint: '/api/ai/advice', autoLoad: false })
            AiCard({ c: this.c, title: '运动画像', endpoint: '/api/ai/profile', autoLoad: false })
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
