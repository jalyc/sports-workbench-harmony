import { PaletteColors } from '../common/Constants';
import { JsonObj, getStr, getBool } from '../common/JsonUtil';
import { ApiClient } from '../data/ApiClient';

/** AI 解读卡：直接调用网页端同源 /api/ai/* 接口，与网页端共享缓存和 BYOK 配置 */
@Component
export struct AiCard {
  @Prop c: PaletteColors;
  @Prop title: string = 'AI 解读';
  @Prop endpoint: string = '';
  @Prop body: JsonObj = {} as JsonObj;
  @Prop autoLoad: boolean = false;
  @State text: string = '';
  @State status: string = '';
  @State loading: boolean = false;

  aboutToAppear(): void {
    if (this.autoLoad && this.endpoint.length > 0) {
      void this.load();
    }
  }

  async load(): Promise<void> {
    if (this.endpoint.length === 0 || this.loading) {
      return;
    }
    this.loading = true;
    this.status = '正在生成…';
    try {
      const r: JsonObj = Object.keys(this.body).length > 0
        ? await ApiClient.getInstance().post(this.endpoint, this.body)
        : await ApiClient.getInstance().get(this.endpoint);
      const enabled: boolean = getBool(r, 'enabled', true);
      if (!enabled) {
        this.status = getStr(r, 'reason', 'AI 功能未开启');
        this.text = '';
      } else {
        this.text = getStr(r, 'text', getStr(r, 'content', getStr(r, 'summary', '')));
        this.status = this.text.length > 0 ? '' : getStr(r, 'reason', '暂无内容');
      }
    } catch (e) {
      this.status = e instanceof Error ? e.message : '加载失败';
    } finally {
      this.loading = false;
    }
  }

  build() {
    Column({ space: 8 }) {
      Row() {
        Text('✦ ' + this.title).fontSize(14).fontWeight(FontWeight.Bold).fontColor(this.c.ink)
        Blank()
        Text(this.loading ? '生成中…' : '重新生成')
          .fontSize(12).fontColor(this.c.primary)
          .onClick(() => { void this.load(); })
      }.width('100%')
      if (this.text.length > 0) {
        Text(this.text).fontSize(13).fontColor(this.c.ink).lineHeight(20)
          .width('100%').textAlign(TextAlign.Start)
      } else if (this.status.length > 0) {
        Text(this.status).fontSize(12).fontColor(this.c.sub)
      } else {
        Text('点击「重新生成」获取 AI 解读').fontSize(12).fontColor(this.c.sub)
      }
    }
    .width('100%')
    .padding(14)
    .backgroundColor(this.c.accentSoft)
    .borderRadius(14)
    .alignItems(HorizontalAlign.Start)
  }
}
