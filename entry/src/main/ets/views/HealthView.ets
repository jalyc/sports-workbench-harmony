import { PaletteColors } from '../common/Constants';
import { fmtNum, fmtDateCn } from '../common/Format';
import { JsonObj, getStr, getNum, hasKey, keysOf } from '../common/JsonUtil';
import { Dashboard, WellnessPoint } from '../data/Models';
import { DataRepository } from '../data/DataRepository';
import { ApiClient } from '../data/ApiClient';
import { SectionTitle, KpiCell, StateBox } from '../components/CommonComponents';
import { LineChartCanvas, ChartPoint } from '../components/charts/Charts';
import { AiCard } from '../components/AiCard';

/** 健康数据：体重趋势、静息心率/HRV/睡眠/步数等有值字段图表、明细折叠、体重编辑 */
@Component
export struct HealthView {
  @Prop c: PaletteColors;
  @Prop version: number = 0;
  @Watch('onVersion')
  onReload: () => void = () => {};

  @State dash: Dashboard | undefined = undefined;
  @State metric: string = 'weight';
  @State showTable: boolean = false;
  @State toast: string = '';
  @State editDate: string = '';
  @State editWeight: string = '';
  @State showEdit: boolean = false;

  private metricDefs: Array<Array<string>> = [
    ['weight', '体重', 'kg'], ['rhr', '静息心率', 'bpm'], ['hrv', 'HRV', 'ms'],
    ['sleepScore', '睡眠评分', ''], ['sleepSecs', '睡眠时长', 'h'], ['steps', '步数', ''],
    ['vo2max', 'VO2max', '']
  ];

  aboutToAppear(): void {
    this.onVersion();
  }

  private onVersion(): void {
    this.dash = DataRepository.getInstance().getDashboard();
  }

  private rows(): Array<WellnessPoint> {
    const d: Dashboard | undefined = this.dash;
    return d === undefined ? [] : d.wellnessAll;
  }

  private metricPoints(key: string): Array<ChartPoint> {
    const rows: Array<WellnessPoint> = this.rows();
    const out: Array<ChartPoint> = [];
    for (let i = 0; i < rows.length; i++) {
      const w: WellnessPoint = rows[i];
      let v: number | undefined = undefined;
      if (key === 'weight') {
        v = w.weight;
      } else if (key === 'rhr') {
        v = w.rhr;
      } else if (key === 'hrv') {
        v = w.hrv;
      } else if (key === 'sleepScore') {
        v = w.sleepScore;
      } else if (key === 'sleepSecs') {
        v = w.sleepSecs === undefined ? undefined : w.sleepSecs / 3600;
      } else if (key === 'steps') {
        v = w.steps;
      } else if (key === 'vo2max') {
        v = w.vo2max;
      }
      if (v !== undefined) {
        out.push({ label: w.date, value: v });
      }
    }
    return out.slice(-90);
  }

  private availableMetrics(): Array<Array<string>> {
    const out: Array<Array<string>> = [];
    for (let i = 0; i < this.metricDefs.length; i++) {
      if (this.metricPoints(this.metricDefs[i][0]).length > 0) {
        out.push(this.metricDefs[i]);
      }
    }
    return out;
  }

  private metricUnit(key: string): string {
    for (let i = 0; i < this.metricDefs.length; i++) {
      if (this.metricDefs[i][0] === key) {
        return this.metricDefs[i][2];
      }
    }
    return '';
  }

  private async saveWeight(): Promise<void> {
    const v: number = Number(this.editWeight);
    if (!Number.isFinite(v) || v <= 20 || v >= 300) {
      this.toast = '请输入有效体重（20~300 kg）';
      return;
    }
    try {
      await ApiClient.getInstance().put('/api/wellness/' + this.editDate, { 'weight': v });
      this.showEdit = false;
      this.toast = '体重已保存（服务器同步）';
      this.onReload();
    } catch (e) {
      this.toast = e instanceof Error ? e.message : '保存失败';
    }
  }

  build() {
    Column() {
      if (this.dash === undefined) {
        StateBox({ c: this.c, text: '正在加载健康数据…', loading: true })
      } else {
        Scroll() {
          Column({ space: 14 }) {
            SectionTitle({ c: this.c, title: '健康数据' })

            if (this.toast.length > 0) {
              Text(this.toast).fontSize(12).fontColor(this.c.card)
                .backgroundColor(this.c.primary).padding({ left: 10, right: 10, top: 5, bottom: 5 })
                .borderRadius(8).width('100%').onClick(() => { this.toast = ''; })
            }

            // 指标切换
            Row({ space: 6 }) {
              ForEach(this.availableMetrics(), (m: Array<string>) => {
                Text(m[1]).fontSize(12)
                  .fontColor(this.metric === m[0] ? this.c.card : this.c.primary)
                  .backgroundColor(this.metric === m[0] ? this.c.primary : this.c.primarySoft)
                  .padding({ left: 10, right: 10, top: 5, bottom: 5 }).borderRadius(99)
                  .onClick(() => { this.metric = m[0]; })
              }, (m: Array<string>) => m[0])
            }.width('100%')

            // 趋势图
            Column({ space: 8 }) {
              const pts: Array<ChartPoint> = this.metricPoints(this.metric);
              Text(this.metricUnit(this.metric).length > 0
                ? ('近 90 天 · ' + this.metricUnit(this.metric)) : '近 90 天')
                .fontSize(12).fontColor(this.c.sub)
              if (pts.length >= 2) {
                LineChartCanvas({ c: this.c, points: pts, height: 200, crossYear: true })
              } else {
                Text('暂无足够数据绘制趋势').fontSize(12).fontColor(this.c.sub)
              }
            }.padding(14).backgroundColor(this.c.card).borderRadius(16).width('100%')

            // 明细折叠
            Column({ space: 8 }) {
              Row() {
                Text('全部健康指标明细').fontSize(15).fontWeight(FontWeight.Bold).fontColor(this.c.ink)
                Blank()
                Text(this.showTable ? '收起' : '展开').fontSize(12).fontColor(this.c.primary)
                  .onClick(() => { this.showTable = !this.showTable; })
              }.width('100%')
              if (this.showTable) {
                ForEach(this.rows().slice(-60).reverse(), (w: WellnessPoint) => {
                  Column({ space: 4 }) {
                    Row() {
                      Text(fmtDateCn(w.date)).fontSize(12).fontColor(this.c.primary)
                      Blank()
                      if (w.weight !== undefined) {
                        Text(fmtNum(w.weight, 2) + ' kg').fontSize(13).fontWeight(FontWeight.Bold).fontColor(this.c.ink)
                      }
                      if (this.metric === 'weight') {
                        Text('编辑').fontSize(11).fontColor(this.c.primary).margin({ left: 8 })
                          .onClick(() => {
                            this.editDate = w.date;
                            this.editWeight = w.weight === undefined ? '' : String(w.weight);
                            this.showEdit = true;
                          })
                      }
                    }.width('100%')
                    Row({ space: 10 }) {
                      if (w.rhr !== undefined) { Text('RHR ' + fmtNum(w.rhr)).fontSize(11).fontColor(this.c.sub) }
                      if (w.hrv !== undefined) { Text('HRV ' + fmtNum(w.hrv)).fontSize(11).fontColor(this.c.sub) }
                      if (w.steps !== undefined) { Text('步数 ' + fmtNum(w.steps)).fontSize(11).fontColor(this.c.sub) }
                    }
                  }.width('100%').padding(8).backgroundColor(this.c.primarySoft).borderRadius(8)
                }, (w: WellnessPoint) => w.date)
              }
            }.padding(14).backgroundColor(this.c.card).borderRadius(16)

            AiCard({ c: this.c, title: '健康 AI 解读', endpoint: '/api/ai/health', autoLoad: false })
          }.padding({ left: 12, right: 12, top: 12, bottom: 28 })
        }.layoutWeight(1)
      }

      if (this.showEdit) {
        Column({ space: 12 }) {
          Text('编辑 ' + this.editDate + ' 体重').fontSize(16).fontWeight(FontWeight.Bold).fontColor(this.c.ink)
          TextInput({ placeholder: '体重 kg', text: this.editWeight }).height(44)
            .backgroundColor(this.c.bg).borderRadius(10)
            .onChange((v: string) => { this.editWeight = v; })
          Row({ space: 10 }) {
            Button('取消').layoutWeight(1).backgroundColor(this.c.primarySoft).fontColor(this.c.primary)
              .onClick(() => { this.showEdit = false; })
            Button('保存').layoutWeight(1).backgroundColor(this.c.primary).fontColor('#FFFFFF')
              .onClick(() => { void this.saveWeight(); })
          }.width('100%')
        }.padding(20).backgroundColor(this.c.card).borderRadius(18).width('86%')
      }
    }
    .width('100%')
    .height('100%')
    .backgroundColor(this.c.bg)
  }
}
