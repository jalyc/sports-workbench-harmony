import { PaletteColors } from '../common/Constants';
import { AuthImage } from '../components/CommonComponents';

/** 首页 KPI 卡：左图标块 + 右上趋势胶囊 + 居中大数字 + 说明 + 副指标胶囊 */
export interface OvKpiParams {
  c: PaletteColors;
  icon: string;
  iconBg: string;
  iconInk: string;
  trend: string;
  trendBg: string;
  trendInk: string;
  value: string;
  unit: string;
  label: string;
  sub: string;
  onClick: () => void;
}

@Component
export struct OvKpiCard {
  @Prop p: OvKpiParams;

  build() {
    Stack({ alignContent: Alignment.TopStart }) {
      Column({ space: 0 }) {
        Row() {
          Text(this.p.icon).fontSize(20).fontColor(this.p.iconInk)
        }
        .width(42).height(42).borderRadius(13)
        .backgroundColor(this.p.iconBg)
        .alignItems(VerticalAlign.Center).justifyContent(FlexAlign.Center)

        Text(this.p.value + this.p.unit).fontSize(28).fontWeight(FontWeight.Bolder)
          .fontColor(this.p.c.ink).maxLines(1).textOverflow({ overflow: TextOverflow.Ellipsis })
          .margin({ top: 0 })
        Text(this.p.label).fontSize(12).fontWeight(FontWeight.Medium)
          .fontColor(this.p.c.ink2).maxLines(1).margin({ top: 6 })
        if (this.p.sub.length > 0) {
          Text(this.p.sub).fontSize(10.5).fontWeight(FontWeight.Bold)
            .fontColor(this.p.c.ink2).backgroundColor(this.p.c.card2)
            .border({ width: 1, color: this.p.c.line })
            .padding({ left: 11, right: 11, top: 4, bottom: 4 }).borderRadius(99)
            .maxLines(1).textOverflow({ overflow: TextOverflow.Ellipsis })
            .margin({ top: 10 })
        }
      }.width('100%').alignItems(HorizontalAlign.Center)

      Text(this.p.trend).fontSize(10.5).fontWeight(FontWeight.Bold)
        .fontColor(this.p.trendInk).backgroundColor(this.p.trendBg)
        .padding({ left: 10, right: 10, top: 4, bottom: 4 }).borderRadius(99)
        .align(Alignment.TopEnd).margin({ top: 16, right: 16 })
    }
    .width('100%').padding(16)
    .backgroundColor(this.p.c.card).borderRadius(16)
    .border({ width: 1, color: this.p.c.line })
    .onClick(() => { this.p.onClick(); })
  }
}

/** 最佳成绩卡数据格 */
export interface OvBestCell {
  label: string;
  value: string;
}

/** 最佳成绩卡：橙黄胶囊 + 副标题 + 4 列 × 2 行 8 格 */
export interface OvBestParams {
  c: PaletteColors;
  title: string;
  sub: string;
  cells: Array<OvBestCell>;
  onClick: () => void;
}

@Component
export struct OvBestCard {
  @Prop p: OvBestParams;

  build() {
    Column({ space: 10 }) {
      Row({ space: 10 }) {
        Row() {
          Text('🏆 ' + this.p.title).fontSize(14).fontWeight(FontWeight.Bolder)
            .fontColor('#B45309')
        }
        .linearGradient({ angle: 135, colors: [['#FDE68A', 0], ['#FCD34D', 1]] })
        .padding({ left: 12, right: 12, top: 5, bottom: 5 }).borderRadius(99)
        Blank()
        Text(this.p.sub).fontSize(11).fontWeight(FontWeight.Bold).fontColor(this.p.c.ink3)
      }.width('100%')

      Grid() {
        ForEach(this.p.cells, (cell: OvBestCell) => {
          GridItem() {
            Column({ space: 4 }) {
              Text(cell.label).fontSize(10).fontWeight(FontWeight.Medium)
                .fontColor(this.p.c.ink3).maxLines(1)
                .textOverflow({ overflow: TextOverflow.Ellipsis })
              Text(cell.value).fontSize(12.5).fontWeight(FontWeight.Bolder)
                .fontColor(this.p.c.indigo).maxLines(1)
                .textOverflow({ overflow: TextOverflow.Ellipsis })
            }
            .width('100%').padding({ left: 6, right: 6, top: 10, bottom: 10 })
            .backgroundColor(this.p.c.card2).borderRadius(10)
            .border({ width: 1, color: this.p.c.line })
            .alignItems(HorizontalAlign.Center)
          }
        }, (cell: OvBestCell) => cell.label)
      }
      .columnsTemplate('1fr 1fr 1fr 1fr').rowsGap(8).columnsGap(8).width('100%')
    }
    .width('100%').padding({ left: 14, right: 14, top: 14, bottom: 14 })
    .backgroundColor(this.p.c.card).borderRadius(16)
    .border({ width: 1, color: '#F59E0B59' })
    .alignItems(HorizontalAlign.Start)
    .onClick(() => { this.p.onClick(); })
  }
}

/** 装备迷你卡指标 */
export interface OvGearMetric {
  value: string;
  label: string;
}

/** 装备迷你卡（首页「我的装备」，第 1 名宽卡跨两列，其余两列小卡） */
export interface OvGearCardParams {
  c: PaletteColors;
  name: string;
  alias: string;
  dateText: string;
  rankText: string;
  rankBg: string;
  rankInk: string;
  champion: boolean;
  wide: boolean;
  imagePath: string;
  metrics: Array<OvGearMetric>;
  fastDist: string;
  fastTime: string;
  onClick: () => void;
}

@Component
export struct OvGearCard {
  @Prop p: OvGearCardParams;

  @Builder
  MetricCell(m: OvGearMetric) {
    Column({ space: 2 }) {
      Text(m.value).fontSize(14).fontWeight(FontWeight.Bolder)
        .fontColor(this.p.c.indigo).maxLines(1)
      Text(m.label).fontSize(9).fontWeight(FontWeight.Medium)
        .fontColor(this.p.c.ink3).maxLines(1)
    }
    .layoutWeight(1).padding({ top: 6, bottom: 6, left: 2, right: 2 })
    .backgroundColor(this.p.c.card).borderRadius(8)
    .alignItems(HorizontalAlign.Center)
  }

  build() {
    Column({ space: 8 }) {
      Row({ space: 8 }) {
        Stack({ alignContent: Alignment.TopStart }) {
          AuthImage({ c: this.p.c, path: this.p.imagePath, imgWidth: 38, imgHeight: 38, radius: 10 })
          Text(this.p.rankText).fontSize(this.p.champion ? 12 : 10.5)
            .fontWeight(FontWeight.Bolder).fontColor(this.p.rankInk)
            .width(this.p.champion ? 21 : 20).height(21).borderRadius(11)
            .backgroundColor(this.p.rankBg).textAlign(TextAlign.Center)
            .border({ width: 1, color: this.p.c.line })
            .offset({ x: -5, y: -4 })
        }.width(38).height(38)

        Column({ space: 2 }) {
          Row({ space: 5 }) {
            Text(this.p.name).fontSize(12).fontWeight(FontWeight.Bolder)
              .fontColor(this.p.c.ink).maxLines(1)
              .textOverflow({ overflow: TextOverflow.Ellipsis }).layoutWeight(1)
            if (this.p.alias.length > 0) {
              Text(this.p.alias).fontSize(9.5).fontWeight(FontWeight.Bold)
                .fontColor('#B45309').backgroundColor('#F59E0B22')
                .border({ width: 1, color: '#F59E0B4D' })
                .padding({ left: 6, right: 6, top: 2, bottom: 2 }).borderRadius(6)
            }
          }.width('100%')
          Text(this.p.dateText).fontSize(9.5).fontWeight(FontWeight.Medium)
            .fontColor(this.p.c.ink3).maxLines(1)
        }.layoutWeight(1).alignItems(HorizontalAlign.Start)
      }.width('100%')

      if (this.p.wide) {
        Row({ space: 6 }) {
          ForEach(this.p.metrics, (m: OvGearMetric) => {
            this.MetricCell(m)
          }, (m: OvGearMetric) => m.label)
          Stack({ alignContent: Alignment.TopEnd }) {
            Row({ space: 3 }) {
              Text(this.p.fastDist).fontSize(12).fontWeight(FontWeight.Bolder).fontColor(this.p.c.cyan)
              Text('→').fontSize(12).fontWeight(FontWeight.Bold).fontColor(this.p.c.orange)
              Text(this.p.fastTime).fontSize(13).fontWeight(FontWeight.Bolder).fontColor(this.p.c.red)
            }
            .width('100%').padding({ left: 3, right: 3, top: 6, bottom: 6 })
            .backgroundColor(this.p.c.indigoSoft).borderRadius(8)
            .justifyContent(FlexAlign.Center)
            Row() {
              Text('PB').fontSize(8).fontWeight(FontWeight.Bolder).fontColor('#FFFFFF')
            }
            .padding({ left: 4, right: 4, top: 1, bottom: 1 })
            .linearGradient({ angle: 135, colors: [['#FBBF24', 0], ['#F59E0B', 1]] })
            .borderRadius({ topLeft: 0, topRight: 8, bottomLeft: 5, bottomRight: 0 })
          }.layoutWeight(1)
        }.width('100%')
      } else {
        Column({ space: 6 }) {
          Grid() {
            ForEach(this.p.metrics, (m: OvGearMetric) => {
              GridItem() {
                this.MetricCell(m)
              }
            }, (m: OvGearMetric) => m.label)
          }.columnsTemplate('1fr 1fr').rowsGap(6).columnsGap(6).width('100%')

          Stack({ alignContent: Alignment.TopEnd }) {
            Row({ space: 3 }) {
              Text(this.p.fastDist).fontSize(12).fontWeight(FontWeight.Bolder).fontColor(this.p.c.cyan)
              Text('→').fontSize(12).fontWeight(FontWeight.Bold).fontColor(this.p.c.orange)
              Text(this.p.fastTime).fontSize(13).fontWeight(FontWeight.Bolder).fontColor(this.p.c.red)
            }
            .width('100%').padding({ left: 3, right: 3, top: 6, bottom: 6 })
            .backgroundColor(this.p.c.indigoSoft).borderRadius(8)
            .justifyContent(FlexAlign.Center)
            Row() {
              Text('PB').fontSize(8).fontWeight(FontWeight.Bolder).fontColor('#FFFFFF')
            }
            .padding({ left: 4, right: 4, top: 1, bottom: 1 })
            .linearGradient({ angle: 135, colors: [['#FBBF24', 0], ['#F59E0B', 1]] })
            .borderRadius({ topLeft: 0, topRight: 8, bottomLeft: 5, bottomRight: 0 })
          }.width('100%')
        }
      }
    }
    .width('100%').padding(10).borderRadius(13)
    .backgroundColor(this.p.champion ? this.p.c.card2 : this.p.c.card2)
    .border({ width: 1, color: this.p.champion ? this.p.c.indigo + '61' : this.p.c.line })
    .alignItems(HorizontalAlign.Start)
    .onClick(() => { this.p.onClick(); })
  }
}

/** 月度运动报告指标卡 */
export interface OvMonthMetricParams {
  c: PaletteColors;
  icon: string;
  iconBg: string;
  title: string;
  value: string;
  gearName: string;
  gearInk: string;
  onClick: () => void;
}

@Component
export struct OvMonthMetricCard {
  @Prop p: OvMonthMetricParams;

  build() {
    Row({ space: 10 }) {
      Row() {
        Text(this.p.icon).fontSize(17)
      }.width(36).height(36).borderRadius(11).backgroundColor(this.p.iconBg)
        .alignItems(VerticalAlign.Center).justifyContent(FlexAlign.Center)
      Column({ space: 2 }) {
        Text(this.p.title).fontSize(10.5).fontWeight(FontWeight.Medium)
          .fontColor(this.p.c.ink2).maxLines(1)
          .textOverflow({ overflow: TextOverflow.Ellipsis })
        Text(this.p.value).fontSize(15).fontWeight(FontWeight.Bolder)
          .fontColor(this.p.c.ink).maxLines(1)
          .textOverflow({ overflow: TextOverflow.Ellipsis })
        if (this.p.gearName.length > 0) {
          Text(this.p.gearName).fontSize(10).fontWeight(FontWeight.Bold)
            .fontColor(this.p.gearInk).backgroundColor('#F59E0B22')
            .border({ width: 1, color: '#F59E0B4D' })
            .padding({ left: 6, right: 6, top: 1, bottom: 1 }).borderRadius(6)
            .maxLines(1).textOverflow({ overflow: TextOverflow.Ellipsis })
        }
      }.layoutWeight(1).alignItems(HorizontalAlign.Start)
    }
    .width('100%').padding({ left: 12, right: 12, top: 12, bottom: 12 })
    .backgroundColor(this.p.c.card2).borderRadius(14)
    .border({ width: 1, color: this.p.c.line })
    .alignItems(VerticalAlign.Center)
    .onClick(() => { this.p.onClick(); })
  }
}

/** 训练状态 CTL/ATL/TSB 小卡 */
export interface OvLoadChipParams {
  c: PaletteColors;
  dot: string;
  label: string;
  value: string;
}

@Component
export struct OvLoadChip {
  @Prop p: OvLoadChipParams;

  build() {
    Column({ space: 5 }) {
      Row({ space: 4 }) {
        Circle().width(8).height(8).fill(this.p.dot)
        Text(this.p.label).fontSize(10).fontWeight(FontWeight.Bold)
          .fontColor(this.p.c.ink2).maxLines(1)
      }.width('100%').justifyContent(FlexAlign.Center)
      Text(this.p.value).fontSize(18).fontWeight(FontWeight.Bolder)
        .fontColor(this.p.c.ink)
    }.layoutWeight(1).padding({ left: 8, right: 8, top: 11, bottom: 11 })
      .backgroundColor(this.p.c.card2).borderRadius(14)
      .border({ width: 1, color: this.p.c.line })
      .alignItems(HorizontalAlign.Center)
  }
}

/** 身体状态内嵌卡（静息心率/今日步数/当前体重） */
export interface OvWellSparkParams {
  c: PaletteColors;
  icon: string;
  label: string;
  value: string;
  bars: Array<number>;
  note: string;
  barColor: string;
}

@Component
export struct OvWellCard {
  @Prop p: OvWellSparkParams;

  build() {
    Column({ space: 0 }) {
      Text(this.p.icon + ' ' + this.p.label).fontSize(10.5).fontWeight(FontWeight.Bold)
        .fontColor(this.p.c.ink2)
      Text(this.p.value).fontSize(19).fontWeight(FontWeight.Bolder)
        .fontColor(this.p.c.ink).margin({ top: 5 })
      if (this.p.bars.length > 0) {
        Row({ space: 3 }) {
          ForEach(this.p.bars, (v: number, idx: number) => {
            Row()
              .width('100%')
              .height(Math.max(2, v) + 'px')
              .backgroundColor(this.p.barColor)
              .borderRadius({ topLeft: 3, topRight: 3, bottomLeft: 0, bottomRight: 0 })
              .layoutWeight(1)
          }, (v: number, idx: number) => String(idx))
        }.width('100%').height(32).alignItems(VerticalAlign.Bottom).margin({ top: 8 })
      } else if (this.p.note.length > 0) {
        Text(this.p.note).fontSize(10.5).fontColor(this.p.c.ink3).margin({ top: 6 })
      }
    }
    .width('100%').padding({ left: 14, right: 14, top: 14, bottom: 14 })
    .backgroundColor(this.p.c.card2).borderRadius(14)
    .border({ width: 1, color: this.p.c.line })
    .alignItems(HorizontalAlign.Start)
  }
}

/** 绿点区块标题 + 右侧副标题 */
export interface OvSectionParams {
  c: PaletteColors;
  title: string;
  sub: string;
}

@Component
export struct OvSectionTitle {
  @Prop p: OvSectionParams;

  build() {
    Row({ space: 9 }) {
      Circle().width(9).height(9).fill(this.p.c.indigo)
      Text(this.p.title).fontSize(16).fontWeight(FontWeight.Bolder).fontColor(this.p.c.ink)
      Blank()
      Text(this.p.sub).fontSize(12).fontWeight(FontWeight.Medium)
        .fontColor(this.p.c.ink3).maxLines(1)
        .textOverflow({ overflow: TextOverflow.Ellipsis })
    }.width('100%').margin({ top: 12, bottom: 10 })
  }
}
