import { PaletteColors } from '../common/Constants';
import { fmtDateCn } from '../common/Format';
import { parsePlanDesc, PlanSection } from '../common/PlanParser';
import { EventPlan } from '../data/Models';

/** 训练计划详情弹窗：仿华为 AI 图卡片，三段式结构 + 配色配套 + 移动端完整滚动 */
@Component
export struct PlanDetailView {
  @Prop c: PaletteColors;
  @Prop plan: EventPlan;
  onClose: () => void = () => {};
  onEdit: () => void = () => {};

  build() {
    Column() {
      // 固定头部
      Column({ space: 6 }) {
        Row() {
          Text('📅 ' + fmtDateCn(this.plan.date) + (this.plan.time.length > 0 ? ' ' + this.plan.time : ''))
            .fontSize(12).fontColor('#E0E7FF')
          Blank()
          Text('✕').fontSize(20).fontColor('#FFFFFF').onClick(() => { this.onClose(); })
        }.width('100%')
        Text(this.plan.name).fontSize(20).fontWeight(FontWeight.Bold).fontColor('#FFFFFF').maxLines(2)
      }
      .padding({ left: 18, right: 18, top: 16, bottom: 14 })
      .backgroundColor(this.c.primary)
      .borderRadius({ topLeft: 18, topRight: 18 })

      // 独立可滚动内容区（移动端不裁切）
      Scroll() {
        Column({ space: 12 }) {
          ForEach(parsePlanDesc(this.plan.description), (sec: PlanSection, i: number) => {
            Column({ space: 6 }) {
              Row({ space: 8 }) {
                Circle().width(7).height(7)
                  .fill(sec.title.indexOf('Sig') >= 0 ? this.c.accent : this.c.primary)
                Text(sec.title).fontSize(14).fontWeight(FontWeight.Bold).fontColor(this.c.ink)
              }
              Text(sec.body).fontSize(13).fontColor(this.c.ink).lineHeight(21)
                .width('100%').textAlign(TextAlign.Start)
            }
            .width('100%')
            .padding(12)
            .backgroundColor(sec.title.indexOf('Sig') >= 0 ? this.c.accentSoft : this.c.primarySoft)
            .borderRadius(12)
            .alignItems(HorizontalAlign.Start)
          }, (sec: PlanSection, i: number) => sec.title + String(i))

          Row({ space: 10 }) {
            Button('编辑计划').layoutWeight(1).height(40)
              .backgroundColor(this.c.primarySoft).fontColor(this.c.primary)
              .onClick(() => { this.onEdit(); })
            Button('关闭').layoutWeight(1).height(40)
              .backgroundColor(this.c.primary).fontColor('#FFFFFF')
              .onClick(() => { this.onClose(); })
          }.width('100%')
        }
        .padding({ left: 14, right: 14, top: 14, bottom: 24 })
      }
      .width('100%')
      .layoutWeight(1)
      .scrollBar(BarState.Auto)
      .backgroundColor(this.c.card)
    }
    .width('92%')
    .height('82%')
    .borderRadius(18)
    .backgroundColor(this.c.card)
    .shadow({ radius: 20, color: '#33000000', offsetY: 8 })
  }
}
