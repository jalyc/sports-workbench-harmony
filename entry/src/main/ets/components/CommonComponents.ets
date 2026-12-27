import { image } from '@kit.ImageKit';
import { PaletteColors } from '../common/Constants';
import { ImageService } from '../data/ImageService';

@Builder
export function SectionTitle(c: PaletteColors, title: string, sub: string = '') {
  Row({ space: 8 }) {
    Circle().width(8).height(8).fill(c.primary)
    Text(title).fontSize(17).fontWeight(FontWeight.Bold).fontColor(c.ink)
    if (sub.length > 0) {
      Text(sub).fontSize(12).fontColor(c.sub).layoutWeight(1).textAlign(TextAlign.End)
    } else {
      Blank()
    }
  }
  .width('100%')
  .margin({ bottom: 10 })
}

@Builder
export function KpiCell(c: PaletteColors, label: string, value: string, unit: string = '') {
  Column({ space: 4 }) {
    Text(label).fontSize(12).fontColor(c.sub).maxLines(1).textOverflow({ overflow: TextOverflow.Ellipsis })
    Row({ space: 2 }) {
      Text(value).fontSize(21).fontWeight(FontWeight.Bold).fontColor(c.ink).maxLines(1)
      if (unit.length > 0) {
        Text(unit).fontSize(11).fontColor(c.sub)
      }
    }
  }
  .padding(12)
  .backgroundColor(c.primarySoft)
  .borderRadius(12)
  .layoutWeight(1)
}

@Builder
export function TagChip(c: PaletteColors, text: string, active: boolean = false) {
  Text(text)
    .fontSize(11)
    .fontColor(active ? c.card : c.primary)
    .backgroundColor(active ? c.primary : c.primarySoft)
    .padding({ left: 8, right: 8, top: 4, bottom: 4 })
    .borderRadius(99)
}

@Builder
export function StateBox(c: PaletteColors, text: string, loading: boolean = false) {
  Column({ space: 10 }) {
    if (loading) {
      LoadingProgress().width(30).height(30).color(c.primary)
    }
    Text(text).fontSize(13).fontColor(c.sub).textAlign(TextAlign.Center)
  }
  .width('100%')
  .padding(24)
  .justifyContent(FlexAlign.Center)
}

/** 需要 X-Admin-Token 鉴权的服务器图片组件 */
@Component
export struct AuthImage {
  @Prop path: string = '';
  @Prop imgWidth: number = 48;
  @Prop imgHeight: number = 48;
  @Prop radius: number = 8;
  @Prop c: PaletteColors;
  @State pixel: image.PixelMap | undefined = undefined;

  aboutToAppear(): void {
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
