import { PaletteColors } from '../common/Constants';
import { fmtNum, filterRecentDays } from '../common/Format';
import { JsonObj, getStr, getNum, getArr } from '../common/JsonUtil';
import { Dashboard, LoadPoint } from '../data/Models';
import { DataRepository } from '../data/DataRepository';
import { SectionTitle, KpiCell, StateBox } from '../components/CommonComponents';
import { BarChartCanvas, ChartPoint, LineChartCanvas } from '../components/charts/Charts';
import { AiCard } from '../components/AiCard';

/** 负荷分析：CTL/ATL/TSB 曲线 + 负荷/强度/RPE 分段切换 + 时间档 + AI 负荷解读 */
@Component
export struct LoadView {
  @Prop c: PaletteColors;
  @Watch('onVersion')
  @Prop version: number = 0;
  onOpenActivity: (id: string) => void = () => {};

  @State dash: Dashboard | undefined = undefined;
  @State days: number = 90;
  @State seg: number = 0;
  private dayOpts: Array<number> = [30, 90, 180];
  private segOpts: Array<string> = ['负荷', '强度', 'RPE'];

  aboutToAppear(): void {
    this.onVersion();
  }

  private onVersion(): void {
    this.dash = DataRepository.getInstance().getDashboard();
  }

  private recentLoad(): Array<LoadPoint> {
    const d: Dashboard | undefined = this.dash;
    if (d === undefined) {
      return [];
    }
    return filterRecentDays<LoadPoint>(d.load, this.days, (l: LoadPoint) => l.date);
  }

  private linePoints(): Array<ChartPoint> {
    const rows: Array<LoadPoint> = this.recentLoad();
    const out: Array<ChartPoint> = [];
    for (let i = 0; i < rows.length; i++) {
      out.push({ label: rows[i].date, value: rows[i].ctl, extra: rows[i].atl });
    }
    return out;
  }

  private weeklyBars(): Array<ChartPoint> {
    const d: Dashboard | undefined = this.dash;
    if (d === undefined) {
      return [];
    }
    const weeks: Array<JsonObj> = getArr(d.analysis, 'weekly');
    const out: Array<ChartPoint> = [];
    for (let i = 0; i < weeks.length; i++) {
      const w: JsonObj = weeks[i];
      let v: number = getNum(w, 'tss');
      if (this.seg === 1) {
        v = getNum(w, 'intensity', getNum(w, 'avg_intensity'));
      } else if (this.seg === 2) {
        v = getNum(w, 'rpe', getNum(w, 'avg_rpe'));
      }
      out.push({ label: getStr(w, 'label'), value: v });
    }
    return out;
  }

  build() {
    Column() {
      if (this.dash === undefined) {
        StateBox({ c: this.c, text: '正在加载负荷数据…', loading: true })
      } else {
        Scroll() {
          Column({ space: 14 }) {
            Column({ space: 10 }) {
              SectionTitle({ c: this.c, title: '当前负荷状态' })
              Row({ space: 8 }) {
                KpiCell({ c: this.c, label: 'CTL  fitness', value: fmtNum((this.dash as Dashboard).loadLatest.ctl, 1) })
                KpiCell({ c: this.c, label: 'ATL  fatigue', value: fmtNum((this.dash as Dashboard).loadLatest.atl, 1) })
                KpiCell({ c: this.c, label: 'TSB  form', value: fmtNum((this.dash as Dashboard).loadLatest.tsb, 1) })
              }.width('100%')
            }.padding(14).backgroundColor(this.c.card).borderRadius(16)

            Column({ space: 8 }) {
              Row() {
                SectionTitle({ c: this.c, title: '负荷趋势（CTL / ATL）' })
                Blank()
                ForEach(this.dayOpts, (d: number) => {
                  Text(String(d) + '天').fontSize(12)
                    .fontColor(this.days === d ? this.c.card : this.c.primary)
                    .backgroundColor(this.days === d ? this.c.primary : this.c.primarySoft)
                    .padding({ left: 8, right: 8, top: 4, bottom: 4 }).borderRadius(99)
                    .onClick(() => { this.days = d; })
                }, (d: number) => String(d))
              }
              LineChartCanvas({
                c: this.c,
                points: this.linePoints(),
                chartHeight: 200,
                crossYear: true,
                showSecond: true,
                secondColor: '#EC4899'
              })
            }.padding(14).backgroundColor(this.c.card).borderRadius(16)

            Column({ space: 8 }) {
              SectionTitle({ c: this.c, title: '周度分布' })
              Row({ space: 6 }) {
                ForEach(this.segOpts, (s: string, idx: number) => {
                  Text(s).fontSize(12)
                    .fontColor(this.seg === idx ? this.c.card : this.c.primary)
                    .backgroundColor(this.seg === idx ? this.c.primary : this.c.primarySoft)
                    .padding({ left: 10, right: 10, top: 5, bottom: 5 }).borderRadius(99)
                    .onClick(() => { this.seg = idx; })
                }, (s: string) => s)
              }
              BarChartCanvas({ c: this.c, points: this.weeklyBars(), chartHeight: 170 })
            }.padding(14).backgroundColor(this.c.card).borderRadius(16)

            AiCard({ c: this.c, title: '负荷 AI 解读', endpoint: '/api/ai/load', autoLoad: false })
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
