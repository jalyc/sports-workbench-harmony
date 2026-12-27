import { PaletteColors } from '../common/Constants';
import { JsonObj, getStr, getBool, getObj, getStrArr, hasKey, keysOf } from '../common/JsonUtil';
import { DataRepository } from '../data/DataRepository';
import { ApiClient } from '../data/ApiClient';

interface AiLine {
  text: string;
  kind: string;
}

const AI_FIELD_LABELS: Record<string, string> = {
  'overview': '概览', 'volume_comment': '训练量', 'intensity_comment': '强度', 'load_comment': '负荷',
  'state': '状态', 'state_label': '状态', 'plain_explain': '通俗解释', 'deep_dive': '深入分析',
  'suggestion': '建议', 'caution': '注意', 'summary': '摘要', 'focus': '训练重点',
  'intensity_note': '强度提示', 'recovery_note': '恢复提示', 'disclaimer': '免责声明',
  'role': '定位', 'wear': '磨损', 'performance': '表现', 'tactics': '战术',
  'summary_text': '摘要', 'archetype': '运动类型', 'compare': '对比', 'gap': '差距',
  'trend': '趋势', 'reason': '说明', 'highlight': '亮点'
};

const AI_LIST_LABELS: Record<string, string> = {
  'highlights': '亮点', 'concerns': '关注', 'suggestions': '建议', 'watch': '需留意',
  'week_plan': '周计划', 'evidence': '依据', 'strengths': '优势', 'next_time': '下次建议',
  'keywords': '关键词', 'growth': '提升方向', 'why': '原因', 'repeat': '复刻要点',
  'suggest': '建议', 'plan': '计划', 'key_points': '要点'
};

const AI_ORDER: Array<string> = [
  'headline', 'state_label', 'archetype', 'one_liner',
  'summary', 'overview', 'plain_explain', 'performance', 'role', 'focus',
  'volume_comment', 'intensity_comment', 'load_comment', 'compare', 'gap', 'trend',
  'wear', 'tactics', 'intensity_note', 'recovery_note',
  'highlights', 'strengths', 'keywords', 'why', 'concerns', 'watch', 'evidence',
  'week_plan', 'suggestions', 'repeat', 'next_time', 'growth', 'suggest',
  'deep_dive', 'suggestion', 'caution', 'disclaimer'
];

/** AI 解读卡：支持活动/周月总结/负荷/建议/健康/装备/赛事/PB/追赶/画像全部响应结构 + 三种卡片样式 */
@Component
export struct AiCard {
  @Prop c: PaletteColors;
  @Prop title: string = 'AI 解读';
  @Watch('onEndpoint')
  @Prop endpoint: string = '';
  @Prop body: JsonObj = {} as JsonObj;
  @Prop autoLoad: boolean = false;
  @Prop hideIfEmpty: boolean = false;
  @StorageLink('aiEnabled') aiOnGlobal: boolean = false;
  @State hidden: boolean = false;
  @State lines: Array<AiLine> = [];
  @State status: string = '';
  @State loading: boolean = false;
  @State ok: boolean = false;

  aboutToAppear(): void {
    if (this.autoLoad && this.endpoint.length > 0 && this.aiOn()) {
      void this.load(false);
    }
  }

  onEndpoint(): void {
    if (this.autoLoad && this.endpoint.length > 0 && this.aiOn()) {
      this.hidden = false;
      void this.load(false);
    }
  }

  private aiOn(): boolean {
    return this.aiOnGlobal;
  }

  private styleName(): string {
    return getStr(DataRepository.getInstance().getUiConfig(), 'ai_card_style', 'classic');
  }

  private pushLine(out: Array<AiLine>, text: string, kind: string): void {
    const t: string = text.trim();
    if (t.length > 0) {
      out.push({ text: t, kind: kind });
    }
  }

  private parseInsight(ins: JsonObj): Array<AiLine> {
    const lines: Array<AiLine> = [];
    if (Object.keys(ins).length === 0) {
      return lines;
    }
    for (let i = 0; i < AI_ORDER.length; i++) {
      const key: string = AI_ORDER[i];
      if (!hasKey(ins, key)) {
        continue;
      }
      const v: Object | undefined = ins[key];
      if (key === 'headline') {
        const h: string = getStr(ins, key);
        if (h.length > 0) {
          lines.push({ text: '✦ ' + h, kind: 'headline' });
        }
        continue;
      }
      if (key === 'one_liner') {
        const o: string = getStr(ins, key);
        if (o.length > 0 && o !== getStr(ins, 'headline')) {
          lines.push({ text: '“' + o + '”', kind: 'quote' });
        }
        continue;
      }
      if (key === 'state' && hasKey(ins, 'state_label') && getStr(ins, 'state_label').length > 0) {
        continue;
      }
      const label: string = AI_FIELD_LABELS[key] ?? key;
      if (Array.isArray(v)) {
        const arr: Array<string> = getStrArr(ins, key);
        if (arr.length === 0) {
          continue;
        }
        const lstLabel: string = AI_LIST_LABELS[key] ?? label;
        lines.push({ text: '【' + lstLabel + '】', kind: 'label' });
        for (let j = 0; j < arr.length; j++) {
          this.pushLine(lines, '· ' + arr[j], 'item');
        }
      } else if (typeof v === 'string' || typeof v === 'number' || typeof v === 'boolean') {
        const sv: string = getStr(ins, key);
        if (sv.length === 0) {
          continue;
        }
        const bodyText: string = (key === 'disclaimer' || key === 'plain_explain' || key === 'deep_dive' ||
          key === 'suggestion' || key === 'caution' || key === 'wear')
          ? sv : ('【' + label + '】' + sv);
        this.pushLine(lines, bodyText, 'text');
      }
    }
    return lines;
  }

  async load(force: boolean): Promise<void> {
    if (this.endpoint.length === 0 || this.loading) {
      return;
    }
    this.loading = true;
    this.status = '正在生成…';
    try {
      let url: string = this.endpoint;
      if (force && !this.endpoint.startsWith('/api/ai/chat')) {
        url += (url.indexOf('?') >= 0 ? '&' : '?') + 'force=1';
      }
      let r: JsonObj = {} as JsonObj;
      if (Object.keys(this.body).length > 0) {
        const b: JsonObj = {} as JsonObj;
        const ks: Array<string> = keysOf(this.body);
        for (let i = 0; i < ks.length; i++) {
          b[ks[i]] = this.body[ks[i]];
        }
        if (force) {
          b['force'] = true;
        }
        r = await ApiClient.getInstance().post(url, b);
      } else {
        r = await ApiClient.getInstance().get(url);
      }
      if (!getBool(r, 'ok', true)) {
        this.ok = false;
        this.lines = [];
        this.status = getStr(r, 'error', 'AI 暂不可用');
      } else {
        const ins: JsonObj = getObj(r, 'insight');
        this.lines = this.parseInsight(ins);
        this.ok = true;
        if (!getBool(r, 'ok', true)) {
          this.status = getStr(r, 'error', '');
        } else if (this.lines.length === 0) {
          const txt: string = getStr(r, 'text', getStr(r, 'content', getStr(r, 'summary', '')));
          if (txt.length > 0) {
            this.lines = [{ text: txt, kind: 'text' }];
            this.status = '';
          } else {
            this.status = '暂无内容，点击「重新生成」';
          }
        } else {
          this.status = getBool(r, 'cached') ? '已读取缓存' : '';
        }
      }
    } catch (e) {
      this.status = e instanceof Error ? e.message : '加载失败';
      this.lines = [];
      this.ok = false;
    } finally {
      this.loading = false;
    }
    if (this.hideIfEmpty && this.lines.length === 0) {
      this.hidden = true;
    } else {
      this.hidden = false;
    }
  }

  @Builder
  ClassicBody() {
    Column({ space: 5 }) {
      ForEach(this.lines, (ln: AiLine, idx: number) => {
        if (ln.kind === 'headline') {
          Text(ln.text).fontSize(14).fontWeight(FontWeight.Bold).fontColor(this.c.primary)
        } else if (ln.kind === 'label') {
          Text(ln.text).fontSize(11).fontWeight(FontWeight.Bold).fontColor(this.c.ink2).margin({ top: 2 })
        } else if (ln.kind === 'quote') {
          Text(ln.text).fontSize(12).fontColor(this.c.ink3).fontStyle(FontStyle.Italic)
        } else {
          Text(ln.text).fontSize(12.5).fontColor(this.c.ink).lineHeight(19).width('100%')
        }
      }, (ln: AiLine) => String(ln.kind) + String(ln.text.length) + ln.text.slice(0, 8))
    }.width('100%').alignItems(HorizontalAlign.Start)
  }

  build() {
    Column({ space: 8 }) {
      if (this.styleName() === 'magazine') {
        Row({ space: 6 }) {
          Text('✦ ' + this.title).fontSize(13).fontWeight(FontWeight.Bold).fontColor('#FFFFFF')
          Blank()
          Text(this.loading ? '生成中…' : '↻ 重新生成').fontSize(11).fontColor('#FFFFFF')
            .onClick(() => { void this.load(true); })
        }.width('100%').padding({ left: 12, right: 12, top: 9, bottom: 9 })
        .backgroundColor(this.c.primary).borderRadius({ topLeft: 14, topRight: 14 })
        Column({ space: 5 }) {
          if (this.lines.length > 0) {
            this.ClassicBody()
          } else {
            Text(this.status.length > 0 ? this.status : '点击「重新生成」获取 AI 解读').fontSize(12).fontColor(this.c.ink3)
          }
        }.width('100%').padding({ left: 12, right: 12, top: 10, bottom: 12 }).alignItems(HorizontalAlign.Start)
      } else if (this.styleName() === 'clean') {
        Row({ space: 8 }) {
          Text('').width(3).height(14).backgroundColor(this.c.primary).borderRadius(2)
          Text(this.title).fontSize(13).fontWeight(FontWeight.Bold).fontColor(this.c.ink)
          Blank()
          Text(this.loading ? '生成中…' : '重新生成').fontSize(11).fontColor(this.c.primary)
            .onClick(() => { void this.load(true); })
        }.width('100%')
        Row() {
          Text('').width(2).backgroundColor(this.c.line).height('100%')
          Column() {
            if (this.lines.length > 0) {
              this.ClassicBody()
            } else {
              Text(this.status.length > 0 ? this.status : '点击「重新生成」获取 AI 解读').fontSize(12).fontColor(this.c.ink3)
            }
          }.layoutWeight(1).padding({ left: 10 }).alignItems(HorizontalAlign.Start)
        }.width('100%').alignItems(VerticalAlign.Top)
      } else {
        Row() {
          Text('✦ ' + this.title).fontSize(14).fontWeight(FontWeight.Bold).fontColor(this.c.ink)
          Blank()
          Text(this.loading ? '生成中…' : '重新生成').fontSize(12).fontColor(this.c.primary)
            .onClick(() => { void this.load(true); })
        }.width('100%')
        if (this.lines.length > 0) {
          this.ClassicBody()
        } else if (this.status.length > 0) {
          Text(this.status).fontSize(12).fontColor(this.c.ink2)
        } else {
          Text('点击「重新生成」获取 AI 解读').fontSize(12).fontColor(this.c.ink3)
        }
      }
    }
    .width('100%')
    .padding(this.styleName() === 'magazine' ? 0 : 14)
    .backgroundColor(this.styleName() === 'clean' ? this.c.card : (this.styleName() === 'magazine' ? this.c.card : this.c.accentSoft))
    .borderRadius(14)
    .border(this.styleName() === 'classic' ? { width: 1, color: this.c.violetSoft } : { width: 1, color: this.c.line })
    .clip(true)
    .alignItems(HorizontalAlign.Start)
    .visibility((this.hidden || !this.aiOn()) ? Visibility.None : Visibility.Visible)
  }
}
