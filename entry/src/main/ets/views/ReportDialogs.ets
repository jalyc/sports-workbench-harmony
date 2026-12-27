import { PaletteColors } from '../common/Constants';
import { fmtKm, fmtNum, fmtDurClock, fmtPace } from '../common/Format';
import { JsonObj, getStr, getNum, getArr, getObj } from '../common/JsonUtil';
import { DataRepository } from '../data/DataRepository';
import { SectionTitle, KpiCell } from '../components/CommonComponents';
import { BarChartCanvas, ChartPoint } from '../components/charts/Charts';

/** 月度 / 年度运动报告弹窗（与网页端月报、年报卡片点击一致） */
@Component
export struct ReportDialog {
  @Prop c: PaletteColors;
  @Prop kind: string = 'month';
  @Prop label: string = '';
  onClose: () => void = () => {};

  private report(): JsonObj {
    const d = DataRepository.getInstance().getDashboard();
    if (d === undefined) {
      return {} as JsonObj;
    }
    const list: Array<JsonObj> = this.kind === 'month' ? d.monthsReport : d.years;
    for (let i = 0; i < list.length; i++) {
      if (getStr(list[i], 'label') === this.label) {
        return list[i];
      }
    }
    return list.length > 0 ? list[list.length - 1] : ({} as JsonObj);
  }

  private weeks(): Array<ChartPoint> {
    const out: Array<ChartPoint> = [];
    const ws: Array<JsonObj> = getArr(this.report(), 'weeks');
    for (let i = 0; i < ws.length; i++) {
      out.push({ label: getStr(ws[i], 'label', 'W' + String(i + 1)), value: getNum(ws[i], 'km', getNum(ws[i], 'dist')) });
    }
    return out;
  }

  build() {
    Column() {
      Column({ space: 12 }) {
        Row() {
          Text((this.kind === 'month' ? '🗓️ 月度运动报告 · ' : '📊 年度运动报告 · ') + this.label)
            .fontSize(17).fontWeight(FontWeight.Bold).fontColor(this.c.ink).layoutWeight(1)
          Text('✕').fontSize(20).fontColor(this.c.sub).onClick(() => { this.onClose(); })
        }.width('100%')

        Row({ space: 8 }) {
          KpiCell({ c: this.c, label: '总距离', value: fmtKm(getNum(this.report(), 'dist')), unit: 'km' })
          KpiCell({ c: this.c, label: '活动', value: fmtNum(getNum(this.report(), 'count')), unit: '次' })
          KpiCell({ c: this.c, label: '总时长', value: fmtDurClock(getNum(this.report(), 'mins') * 60) })
        }.width('100%')

        Row({ space: 8 }) {
          KpiCell({ c: this.c, label: '平均心率', value: fmtNum(getNum(this.report(), 'avg_hr')), unit: 'bpm' })
          KpiCell({ c: this.c, label: '平均配速', value: fmtPace(getNum(this.report(), 'avg_pace')) })
          KpiCell({ c: this.c, label: '负荷', value: fmtNum(getNum(this.report(), 'tss')), unit: 'TSS' })
        }.width('100%')

        if (this.weeks().length > 0) {
          Column({ space: 6 }) {
            SectionTitle({ c: this.c, title: '周分布' })
            BarChartCanvas({ c: this.c, points: this.weeks(), chartHeight: 150 })
          }
        }

        if (getStr(this.report(), 'top_km_gear').length > 0) {
          Text('跑量最多装备：' + getStr(this.report(), 'top_km_gear')).fontSize(12).fontColor(this.c.sub)
        }
        if (getStr(this.report(), 'top_pace_gear').length > 0) {
          Text('配速最快装备：' + getStr(this.report(), 'top_pace_gear')).fontSize(12).fontColor(this.c.sub)
        }
        Button('关闭').width('100%').height(40).backgroundColor(this.c.primary).fontColor('#FFFFFF')
          .onClick(() => { this.onClose(); })
      }
      .padding(18)
    }
    .width('100%').height('100%').backgroundColor('#CC000000')
    .justifyContent(FlexAlign.Center).padding(18)
  }
}
