import { PaletteColors } from '../common/Constants';
import { JsonObj, getStr, getNum, getBool } from '../common/JsonUtil';
import { ApiClient } from '../data/ApiClient';

interface ChatMsg {
  role: string;
  content: string;
  isError?: boolean;
}

const QUICK_QUESTIONS: Array<string> = [
  '本周训练总结',
  '我现在的疲劳状态如何？',
  '下一次比赛怎么备赛？',
  '如何提升配速？'
];

/** AI 教练悬浮问答：多轮对话、快捷问题、清空、今日用量（POST /api/ai/chat） */
@Component
export struct CoachPanel {
  @Prop c: PaletteColors;
  @Watch('onVisible')
  @Prop visible: boolean = false;
  onClose: () => void = () => {};

  @State messages: Array<ChatMsg> = [];
  @State input: string = '';
  @State sending: boolean = false;
  @State used: number = 0;
  @State limit: number = 100;
  @State status: string = '';
  @State scroll: Scroller = new Scroller();

  aboutToAppear(): void {
    void this.refreshUsage();
  }

  onVisible(): void {
    if (this.visible) {
      void this.refreshUsage();
    }
  }

  private async refreshUsage(): Promise<void> {
    try {
      const r: JsonObj = await ApiClient.getInstance().get('/api/ai/chat/usage');
      if (getBool(r, 'ok')) {
        this.used = getNum(r, 'used');
        this.limit = getNum(r, 'limit', 100);
      }
    } catch (e) {
    }
  }

  private async send(text: string): Promise<void> {
    const content: string = text.trim();
    if (content.length === 0 || this.sending) {
      return;
    }
    this.messages = this.messages.concat([{ role: 'user', content: content }]);
    this.input = '';
    this.sending = true;
    this.status = '';
    const arr: Array<JsonObj> = [];
    const start: number = Math.max(0, this.messages.length - 20);
    for (let i = start; i < this.messages.length; i++) {
      if (this.messages[i].isError === true) {
        continue;
      }
      arr.push({ 'role': this.messages[i].role, 'content': this.messages[i].content });
    }
    try {
      const r: JsonObj = await ApiClient.getInstance().post('/api/ai/chat', { 'messages': arr });
      if (getBool(r, 'ok')) {
        const reply: string = getStr(r, 'reply', '（无回复内容）');
        this.messages = this.messages.concat([{ role: 'assistant', content: reply }]);
        this.used = getNum(r, 'used', this.used);
        this.limit = getNum(r, 'limit', this.limit);
      } else {
        const err: string = getStr(r, 'error', 'AI 暂不可用');
        this.status = err;
        this.messages = this.messages.concat([{ role: 'assistant', content: '⚠️ ' + err, isError: true }]);
      }
    } catch (e) {
      const msg: string = e instanceof Error ? e.message : '请求失败';
      this.status = msg;
      this.messages = this.messages.concat([{ role: 'assistant', content: '⚠️ ' + msg, isError: true }]);
    }
    this.sending = false;
    this.scroll.scrollEdge(Edge.Bottom);
  }

  build() {
    Column() {
      Row({ space: 8 }) {
        Text('🤖 AI 教练').fontSize(16).fontWeight(FontWeight.Bold).fontColor(this.c.ink)
        Blank()
        Text('今日 ' + String(this.used) + '/' + String(this.limit)).fontSize(10).fontColor(this.c.ink3)
        Text('清空').fontSize(12).fontColor(this.c.primary)
          .onClick(() => {
            this.messages = [];
            this.status = '';
          })
        Text('✕').fontSize(16).fontColor(this.c.ink3).padding({ left: 6 })
          .onClick(() => { this.onClose(); })
      }.width('100%').padding({ left: 14, right: 14, top: 12, bottom: 8 })

      if (this.messages.length === 0) {
        Column({ space: 8 }) {
          Text('👋 我是你的 AI 教练，可以问训练、恢复、比赛备赛等问题。').fontSize(12).fontColor(this.c.ink2)
            .lineHeight(19).width('100%')
          Text('快捷问题').fontSize(11).fontColor(this.c.ink3).width('100%')
          Flex({ wrap: FlexWrap.Wrap }) {
            ForEach(QUICK_QUESTIONS, (q: string) => {
              Text(q).fontSize(11).fontColor(this.c.primary).backgroundColor(this.c.primarySoft)
                .padding({ left: 10, right: 10, top: 6, bottom: 6 }).borderRadius(99)
                .margin({ right: 6, bottom: 6 })
                .onClick(() => { void this.send(q); })
            }, (q: string) => q)
          }.width('100%')
        }.width('100%').padding({ left: 14, right: 14, top: 8, bottom: 8 }).alignItems(HorizontalAlign.Start)
      } else {
        Scroll(this.scroll) {
          Column({ space: 8 }) {
            ForEach(this.messages, (m: ChatMsg, idx: number) => {
              Row() {
                if (m.role === 'user') {
                  Blank()
                }
                Text(m.content).fontSize(12.5).lineHeight(19)
                  .fontColor(m.role === 'user' ? '#FFFFFF' : (m.isError === true ? this.c.red : this.c.ink))
                  .backgroundColor(m.role === 'user' ? this.c.primary : (m.isError === true ? this.c.redSoft : this.c.card2))
                  .padding(10).borderRadius(12)
                  .constraintSize({ maxWidth: '84%' })
              }.width('100%')
            }, (m: ChatMsg, idx: number) => String(idx))
            if (this.sending) {
              Text('思考中…').fontSize(11).fontColor(this.c.ink3).width('100%')
            }
          }.width('100%').padding({ left: 14, right: 14, top: 4, bottom: 8 })
        }.layoutWeight(1).width('100%').align(Alignment.Top)
      }

      if (this.status.length > 0 && this.messages.length === 0) {
        Text(this.status).fontSize(11).fontColor(this.c.red).padding({ left: 14, right: 14, bottom: 4 }).width('100%')
      }

      // 快捷问题条（有对话时也保留）
      if (this.messages.length > 0) {
        Scroll() {
          Row({ space: 6 }) {
            ForEach(QUICK_QUESTIONS, (q: string) => {
              Text(q).fontSize(10).fontColor(this.c.primary).backgroundColor(this.c.primarySoft)
                .padding({ left: 9, right: 9, top: 5, bottom: 5 }).borderRadius(99)
                .onClick(() => { void this.send(q); })
            }, (q: string) => q)
          }.padding({ left: 12, right: 12 })
        }.scrollable(ScrollDirection.Horizontal).width('100%').height(34)
      }

      Row({ space: 8 }) {
        TextInput({ placeholder: '输入你的问题…', text: this.input }).layoutWeight(1).height(40).fontSize(12.5)
          .backgroundColor(this.c.card2).borderRadius(10)
          .onChange((v: string) => { this.input = v; })
          .onSubmit(() => { void this.send(this.input); })
        Text(this.sending ? '…' : '发送').fontSize(12).fontColor('#FFFFFF').backgroundColor(this.c.primary)
          .padding({ left: 14, right: 14, top: 10, bottom: 10 }).borderRadius(10)
          .onClick(() => { void this.send(this.input); })
      }.width('100%').padding({ left: 12, right: 12, top: 8, bottom: 14 })
    }
    .width('100%')
    .height('78%')
    .backgroundColor(this.c.card)
    .borderRadius({ topLeft: 20, topRight: 20 })
    .shadow({ radius: 24, color: '#33000000', offsetY: -4 })
  }
}
