import { image } from '@kit.ImageKit';
import { PaletteColors } from '../common/Constants';
import { ImageService } from '../data/ImageService';

/** 全局 @Builder 仅支持单参数按引用传递，必须用显式接口承载对象字面量 */
export interface SectionTitleParams {
  c: PaletteColors;
  title: string;
  sub?: string;
}

export interface KpiCellParams {
  c: PaletteColors;
  label: string;
  value: string;
  unit?: string;
}

export interface TagChipParams {
  c: PaletteColors;
  text: string;
  active?: boolean;
}

export interface StateBoxParams {
  c: PaletteColors;
  text: string;
  loading?: boolean;
}

@Builder
export function SectionTitle(p: SectionTitleParams) {
  Row({ space: 8 }) {
    Circle().width(8).height(8).fill(p.c.primary)
    Text(p.title).fontSize(17).fontWeight(FontWeight.Bold).fontColor(p.c.ink)
    if ((p.sub ?? '').length > 0) {
      Text(p.sub ?? '').fontSize(12).fontColor(p.c.sub).layoutWeight(1).textAlign(TextAlign.End)
    } else {
      Blank()
    }
  }
  .width('100%')
  .margin({ bottom: 10 })
}

@Builder
export function KpiCell(p: KpiCellParams) {
  Column({ space: 4 }) {
    Text(p.label).fontSize(12).fontColor(p.c.sub).maxLines(1).textOverflow({ overflow: TextOverflow.Ellipsis })
    Row({ space: 2 }) {
      Text(p.value).fontSize(21).fontWeight(FontWeight.Bold).fontColor(p.c.ink).maxLines(1)
      if ((p.unit ?? '').length > 0) {
        Text(p.unit ?? '').fontSize(11).fontColor(p.c.sub)
      }
    }
  }
  .padding(12)
  .backgroundColor(p.c.primarySoft)
  .borderRadius(12)
  .layoutWeight(1)
}

@Builder
export function TagChip(p: TagChipParams) {
  Text(p.text)
    .fontSize(11)
    .fontColor(p.active === true ? p.c.card : p.c.primary)
    .backgroundColor(p.active === true ? p.c.primary : p.c.primarySoft)
    .padding({ left: 8, right: 8, top: 4, bottom: 4 })
    .borderRadius(99)
}

@Builder
export function StateBox(p: StateBoxParams) {
  Column({ space: 10 }) {
    if (p.loading === true) {
      LoadingProgress().width(30).height(30).color(p.c.primary)
    }
    Text(p.text).fontSize(13).fontColor(p.c.sub).textAlign(TextAlign.Center)
  }
  .width('100%')
  .padding(24)
  .justifyContent(FlexAlign.Center)
}

/** 需要 X-Admin-Token 鉴权的服务器图片组件 */
@Component
export struct AuthImage {
  @Watch('onPath')
  @Prop path: string = '';
  @Prop imgWidth: number = 48;
  @Prop imgHeight: number = 48;
  @Prop radius: number = 8;
  @Prop c: PaletteColors;
  @State pixel: image.PixelMap | undefined = undefined;

  aboutToAppear(): void {
    this.load();
  }

  onPath(): void {
    this.load();
  }

  aboutToReuse(params: Record<string, Object>): void {
    this.path = String(params['path'] ?? '');
    this.load();
  }

  private async load(): Promise<void> {
    if (this.path.length === 0) {
      this.pixel = undefined;
      return;
    }
    this.pixel = await ImageService.load(this.path);
  }

  build() {
    Stack() {
      if (this.pixel !== undefined) {
        Image(this.pixel)
          .width(this.imgWidth)
          .height(this.imgHeight)
          .objectFit(ImageFit.Cover)
          .borderRadius(this.radius)
      } else {
        Column() {
          Text('🖼').fontSize(20)
        }
        .width(this.imgWidth)
        .height(this.imgHeight)
        .backgroundColor(this.c?.primarySoft ?? '#EEF2FF')
        .borderRadius(this.radius)
        .justifyContent(FlexAlign.Center)
      }
    }
  }
}

/** 通用底部确认弹层 */
@Component
export struct ConfirmSheet {
  @Link visible: boolean;
  @Prop title: string = '确认操作';
  @Prop message: string = '';
  @Prop confirmText: string = '确定';
  @Prop danger: boolean = false;
  @Prop c: PaletteColors;
  onConfirm: () => void = () => {};

  build() {
    if (this.visible) {
      Column() {
        Column({ space: 12 }) {
          Text(this.title).fontSize(17).fontWeight(FontWeight.Bold).fontColor(this.c.ink)
          Text(this.message).fontSize(13).fontColor(this.c.sub).textAlign(TextAlign.Center)
          Row({ space: 12 }) {
            Button('取消').layoutWeight(1).fontColor(this.c.sub)
              .backgroundColor(this.c.primarySoft).onClick(() => { this.visible = false; })
            Button(this.confirmText).layoutWeight(1)
              .backgroundColor(this.danger ? '#E11D48' : this.c.primary)
              .fontColor('#FFFFFF')
              .onClick(() => {
                this.visible = false;
                this.onConfirm();
              })
          }.width('100%')
        }
        .padding(20)
        .backgroundColor(this.c.card)
        .borderRadius(20)
      }
      .width('100%')
      .height('100%')
      .backgroundColor('#99000000')
      .justifyContent(FlexAlign.End)
      .onClick(() => { this.visible = false; })
    }
  }
}
