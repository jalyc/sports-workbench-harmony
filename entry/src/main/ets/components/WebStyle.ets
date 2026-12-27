/**
 * 网页版同源 ArkUI 样式组件库：按 static/index.html 的 CSS 变量与类名 1:1 复刻。
 * 全局 @Builder 遵循单参数显式接口约束（ArkTS 严格模式）。
 */
import { PaletteColors } from '../common/Constants';
import { fmtNum, fmtDurHm } from '../common/Format';
import { Activity } from '../data/Models';

/** 网页版色板（对应 CSS 变量） */
export interface WebColors {
  indigo: string;
  indigoLt: string;
  indigoSoft: string;
  indigoDeep: string;
  violet: string;
  cyan: string;
  cyanLt: string;
  green: string;
  orange: string;
  red: string;
  pink: string;
  ink2: string;
  ink3: string;
  line: string;
  card2: string;
}

export const WB: WebColors = {
  indigo: '#6366F1', indigoLt: '#818CF8', indigoSoft: '#EEF2FF', indigoDeep: '#312E81',
  violet: '#8B5CF6', cyan: '#06B6D4', cyanLt: '#22D3EE', green: '#10B981',
  orange: '#F97316', red: '#EF4444', pink: '#EC4899',
  ink2: '#475569', ink3: '#94A3B8', line: '#E2E8F0', card2: '#F8FAFC'
};

/** intervals.icu 风格 8 档色阶（与网页端 SCALE_STOPS 一致） */
export const SCALE_STOPS: string[] = [
  '#0D9488', '#22C55E', '#A3E635', '#FACC15', '#F97316', '#EF4444', '#DB2777', '#5B21B6'
];

/** 网页版 metricColor(metric,val) */
export function metricColor(metric: string, val: number): string {
  const lo: number = metric === 'intensity' ? 50 : 25;
  const hi: number = metric === 'intensity' ? 90 : 250;
  const t: number = Math.max(0, Math.min(1, (val - lo) / (hi - lo)));
  return SCALE_STOPS[Math.min(SCALE_STOPS.length - 1, Math.floor(t * SCALE_STOPS.length))];
}

/** 网页版 rangeColor(val,min,max) */
export function rangeColor(val: number, min: number, max: number): string {
  if (max <= min) {
    return SCALE_STOPS[3];
  }
  const t: number = Math.max(0, Math.min(1, (val - min) / (max - min)));
  return SCALE_STOPS[Math.min(SCALE_STOPS.length - 1, Math.floor(t * SCALE_STOPS.length))];
}

export interface WSecTitleParams {
  c: PaletteColors;
  title: string;
  sub?: string;
}

@Builder
export function WSecTitle(p: WSecTitleParams) {
  Row({ space: 9 }) {
    Circle().width(9).height(9).fill(p.c.primary)
    Text(p.title).fontSize(16).fontWeight(FontWeight.Bolder).fontColor(p.c.ink)
    if ((p.sub ?? '').length > 0) {
      Text(p.sub ?? '').fontSize(12).fontColor(WB.ink3).layoutWeight(1).textAlign(TextAlign.End)
    } else {
      Blank()
    }
  }
  .width('100%')
  .margin({ top: 14, bottom: 10 })
}

export interface WPanelHeadParams {
  c: PaletteColors;
  title: string;
  badge?: string;
}

@Builder
export function WPanelHead(p: WPanelHeadParams) {
  Row({ space: 8 }) {
    Text(p.title).fontSize(15).fontWeight(FontWeight.Bolder).fontColor(p.c.ink)
    Blank()
    if ((p.badge ?? '').length > 0) {
      Text(p.badge ?? '').fontSize(11).fontColor(WB.ink2).fontWeight(FontWeight.Medium)
        .backgroundColor(WB.card2).borderRadius(99)
        .border({ width: 1, color: WB.line })
        .padding({ left: 11, right: 11, top: 4, bottom: 4 })
    }
  }
  .width('100%')
  .margin({ bottom: 14 })
}

export interface WMetricSwitchParams {
  c: PaletteColors;
  labels: Array<string>;
  active: number;
  onPick: (idx: number) => void;
}

@Builder
export function WMetricSwitch(p: WMetricSwitchParams) {
  Row({ space: 2 }) {
    ForEach(p.labels, (lb: string, idx: number) => {
      Text(lb).fontSize(11).fontWeight(FontWeight.Medium)
        .fontColor(p.active === idx ? p.c.primary : WB.ink3)
        .backgroundColor(p.active === idx ? p.c.card : p.c.primarySoft)
        .padding({ left: 10, right: 10, top: 5, bottom: 5 })
        .borderRadius(6)
        .onClick(() => { p.onPick(idx); })
    }, (lb: string) => lb)
  }
  .backgroundColor(p.c.primarySoft)
  .borderRadius(8)
  .padding(2)
}

export interface WBarItem {
  label: string;
  value: number;
  color: string;
  current: boolean;
  ratio: number;
}

export interface WBarRowsParams {
  c: PaletteColors;
  items: Array<WBarItem>;
  height?: number;
}

@Builder
export function WBarRows(p: WBarRowsParams) {
  Column() {
    Row({ space: 7 }) {
      ForEach(p.items, (it: WBarItem) => {
        Column({ space: 4 }) {
          Text(String(it.value)).fontSize(10).fontWeight(FontWeight.Bolder)
            .fontColor(it.current ? p.c.primary : WB.ink2)
            .opacity(it.current ? 1 : 0.82)
          Stack() {
            Column() {
              Text('').width('100%').height('100%')
            }
            .width('100%')
            .height(it.ratio * 100 + '%')
            .borderRadius({ topLeft: 6, topRight: 6 })
            .backgroundColor(it.color)
          }
          .width('100%')
          .layoutWeight(1)
          .alignContent(Alignment.Bottom)
          Text(it.label).fontSize(10).fontColor(WB.ink3).fontWeight(FontWeight.Medium)
            .maxLines(1).textOverflow({ overflow: TextOverflow.Ellipsis })
        }
        .layoutWeight(1)
        .justifyContent(FlexAlign.End)
        .height(p.height ?? 150)
      }, (it: WBarItem) => it.label)
    }
    .width('100%')
    .alignItems(VerticalAlign.Bottom)
    .border({ width: { bottom: 2 }, color: WB.line })
  }
  .width('100%')
  .padding({ top: 12 })
}

export interface WDistItem {
  label: string;
  count: number;
  color: string;
}

export interface WDistRowsParams {
  items: Array<WDistItem>;
  max: number;
}

@Builder
export function WDistRows(p: WDistRowsParams) {
  Column({ space: 8 }) {
    ForEach(p.items, (it: WDistItem) => {
      Row({ space: 10 }) {
        Text(it.label).width(84).fontSize(11).fontWeight(FontWeight.Medium).fontColor(WB.ink2)
          .maxLines(1).textOverflow({ overflow: TextOverflow.Ellipsis })
        Stack() {
          Row() {
            Text('').height(18).borderRadius(99).backgroundColor(it.color)
              .width(p.max > 0 ? (it.count / p.max * 100) + '%' : '0%')
          }
        }
        .layoutWeight(1)
        .height(18)
        .backgroundColor(WB.card2)
        .borderRadius(99)
        Text(String(it.count)).width(34).textAlign(TextAlign.End).fontSize(12)
          .fontWeight(FontWeight.Bolder).fontColor(WB.ink2)
      }.width('100%')
    }, (it: WDistItem) => it.label)
  }
  .width('100%')
}

export interface WActRowParams {
  c: PaletteColors;
  act: Activity;
  isDist: boolean;
  kind: string;
  speed: boolean;
  pb: boolean;
  onOpen: (id: string) => void;
}

@Builder
export function WActRow(p: WActRowParams) {
  Row({ space: 10 }) {
    // 左徽章：按 TSS 渐变（>100 紫粉、>60 靛蓝、其余青）
    Column({ space: 0 }) {
      Text(fmtNum(p.act.km, 2)).fontSize(17).fontWeight(FontWeight.Bolder).fontColor('#FFFFFF')
      Text(p.isDist ? 'km' : 'TSS').fontSize(10).fontColor('#E0E7FF')
    }
    .width(60).height(60).borderRadius(12).justifyContent(FlexAlign.Center)
    .backgroundColor(p.act.tss > 100 ? WB.violet : (p.act.tss > 60 ? WB.indigo : WB.cyan))

    Column({ space: 4 }) {
      Row({ space: 5 }) {
        Text(p.act.name.length > 0 ? p.act.name : p.act.type).fontSize(13)
          .fontWeight(FontWeight.Bolder).fontColor(p.c.ink).maxLines(1)
          .textOverflow({ overflow: TextOverflow.Ellipsis })
        Text(p.act.type).fontSize(10).fontColor(WB.indigo).backgroundColor(WB.indigoSoft)
          .padding({ left: 6, right: 6, top: 2, bottom: 2 }).borderRadius(99)
        if (p.pb) {
          Text('🏆 PB').fontSize(10).fontColor('#B45309').backgroundColor('#FEF3C7')
            .padding({ left: 5, right: 5, top: 2, bottom: 2 }).borderRadius(99)
        }
      }
      Text(p.act.date + ' · ' + fmtDurHm(p.act.durS) + ' · 均心率 ' +
        (p.act.hr > 0 ? String(p.act.hr) : '--') + ' bpm')
        .fontSize(10).fontColor(WB.ink3).maxLines(1)
        .textOverflow({ overflow: TextOverflow.Ellipsis })
    }
    .layoutWeight(1)
    .alignItems(HorizontalAlign.Start)

    Column({ space: 4 }) {
      Text(p.isDist ? (p.speed ? (p.act.km > 0 && p.act.durS > 0
        ? (p.act.km * 3600 / p.act.durS).toFixed(1) : '--') : (p.act.pace.length > 0 ? p.act.pace : '--'))
        : fmtDurHm(p.act.durS))
        .fontSize(13).fontWeight(FontWeight.Bolder).fontColor(p.c.ink)
      Text(p.isDist ? (p.speed ? '速度 km/h' : '配速 /km') : '时长')
        .fontSize(9).fontColor(WB.ink3)
    }
    Column({ space: 4 }) {
      Text(p.isDist ? String(p.act.tss) : String(p.act.cal))
        .fontSize(13).fontWeight(FontWeight.Bolder).fontColor(p.c.ink)
      Text(p.isDist ? 'TSS' : 'kcal').fontSize(9).fontColor(WB.ink3)
    }
  }
  .width('100%')
  .padding(11)
  .backgroundColor(WB.card2)
  .borderRadius(12)
  .border({ width: 1, color: WB.line })
  .onClick(() => { p.onOpen(p.act.id); })
}

export interface WScaleLegendParams {
  c: PaletteColors;
  title: string;
  sub: string;
  ticks: Array<string>;
}

@Builder
export function WScaleLegend(p: WScaleLegendParams) {
  Column({ space: 6 }) {
    Row() {
      Text(p.title).fontSize(12).fontWeight(FontWeight.Bolder).fontColor(p.c.ink)
    }
    Text(p.sub).fontSize(10).fontColor(WB.ink3).lineHeight(15)
    Stack() {
      Row() {
        ForEach(SCALE_STOPS, (col: string) => {
          Text('').layoutWeight(1).height(10).backgroundColor(col)
        }, (col: string) => col)
      }.width('100%').height(10).borderRadius(99)
    }.width('100%').height(10)
    Row() {
      ForEach(p.ticks, (tk: string) => {
        Text(tk).layoutWeight(1).fontSize(9).fontColor(WB.ink3).textAlign(TextAlign.Center)
      }, (tk: string) => tk)
    }.width('100%')
  }
  .width('100%')
  .padding(12)
  .backgroundColor(WB.card2)
  .borderRadius(10)
}
