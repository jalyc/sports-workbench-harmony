import { PaletteColors } from '../common/Constants';
import { JsonObj, getStr, getStrArr, getObj, getBool } from '../common/JsonUtil';
import { Activity, Dashboard, EventPlan } from '../data/Models';
import { DataRepository } from '../data/DataRepository';
import { AuthImage } from '../components/CommonComponents';

/** 网页版 header.hero 的 1:1 原生复刻：个人品牌 + 赛事倒计时 / 最近运动 + 今日训练 + 三胶囊 */
export interface HeroCard {
  kind: string;
  race?: EventPlan;
  act?: Activity;
}

export interface HeroTag {
  text: string;
}

@Component
export struct HeroView {
  @Prop c: PaletteColors;
  @Prop darkMode: boolean = false;
  @Prop uiConfig: JsonObj = {} as JsonObj;
  @Watch('onVersion')
  @Prop version: number = 0;
  @State heroIdx: number = 0;
  onOpenPlan: (plan: EventPlan) => void = () => {};
  onThemeToggle: () => void = () => {};
  onAuthToggle: () => void = () => {};

  aboutToAppear(): void {
    this.onVersion();
  }

  private onVersion(): void {
    this.heroIdx = 0;
  }

  private dashOrEmpty(): Dashboard | undefined {
    return DataRepository.getInstance().getDashboard();
  }

  private showCountdown(): boolean {
    const mods: Object | undefined = this.uiConfig['overview_modules'];
    if (mods === undefined || mods === null || typeof mods !== 'object') {
      return true;
    }
    return getBool(mods as JsonObj, 'countdown', true);
  }

  private brandTitle(): string {
    return getStr(this.uiConfig, 'brand_title', '我的运动台');
  }

  private quote(): string {
    const qs: Array<string> = getStrArr(this.uiConfig, 'quotes');
    const fallback: string = '跑起来，风自然会来。';
    if (qs.length === 0) {
      return fallback;
    }
    const seed: number = new Date().getDate() + this.brandTitle().length;
    return qs[seed % qs.length];
  }

  heroGradient(): Array<[ResourceColor, number]> {
    if (this.darkMode) {
      return [['#1E1B4B', 0], ['#312E81', 0.48], ['#4C1D95', 1]];
    }
    const key: string = getStr(this.uiConfig, 'color_preset', 'indigo');
    if (key === 'forest') {
      return [['#047857', 0], ['#0D9488', 0.48], ['#14B8A6', 1]];
    }
    if (key === 'sunset') {
      return [['#C2410C', 0], ['#EA580C', 0.48], ['#F59E0B', 1]];
    }
    if (key === 'ocean') {
      return [['#1D4ED8', 0], ['#2563EB', 0.48], ['#0891B2', 1]];
    }
    if (key === 'rose') {
      return [['#BE185D', 0], ['#C026D3', 0.48], ['#DB2777', 1]];
    }
    return [['#4F46E5', 0], ['#7C3AED', 0.45], ['#A855F7', 1]];
  }

  /** 与网页版 pickUpcomingRaces 一致：最早的比赛日，按 A>B>C 级别排序 */
  private upcomingRaces(): Array<EventPlan> {
    const d: Dashboard | undefined = this.dashOrEmpty();
    if (d === undefined) {
      return [];
    }
    const today: string = this.todayIso();
    let first: string = '';
    for (let i = 0; i < d.events.length; i++) {
      const e: EventPlan = d.events[i];
      if (e.category.indexOf('RACE') >= 0 && e.date >= today) {
        if (first.length === 0 || e.date < first) {
          first = e.date;
        }
      }
    }
    if (first.length === 0) {
      return [];
    }
    const out: Array<EventPlan> = [];
    for (let i = 0; i < d.events.length; i++) {
      const e: EventPlan = d.events[i];
      if (e.category.indexOf('RACE') >= 0 && e.date === first) {
        out.push(e);
      }
    }
    out.sort((a: EventPlan, b: EventPlan) => this.raceLevel(a) - this.raceLevel(b));
    return out;
  }

  private raceLevel(e: EventPlan): number {
    if (e.category.indexOf('RACE_A') >= 0) {
      return 0;
    }
    if (e.category.indexOf('RACE_B') >= 0) {
      return 1;
    }
    if (e.category.indexOf('RACE_C') >= 0) {
      return 2;
    }
    return 3;
  }

  private recentActivity(): Activity | undefined {
    const d: Dashboard | undefined = this.dashOrEmpty();
    if (d === undefined || d.activities.length === 0) {
      return undefined;
    }
    const mode: string = getStr(this.uiConfig, 'hero_recent_sport', 'ALL');
    const sorted: Array<Activity> = d.activities.slice().sort((a: Activity, b: Activity) => b.date.localeCompare(a.date));
    if (mode === 'ALL') {
      return sorted[0];
    }
    for (let i = 0; i < sorted.length; i++) {
      if (sorted[i].type === mode) {
        return sorted[i];
      }
    }
    return sorted[0];
  }

  private heroCards(): Array<HeroCard> {
    const mode: string = getStr(this.uiConfig, 'hero_show_mode', 'race');
    const races: Array<EventPlan> = this.upcomingRaces();
    const out: Array<HeroCard> = [];
    if (mode !== 'recent') {
      for (let i = 0; i < races.length; i++) {
        out.push({ kind: 'race', race: races[i] });
      }
    }
    if (mode === 'recent' || mode === 'mix') {
      const act: Activity | undefined = this.recentActivity();
      if (act !== undefined) {
        out.push({ kind: 'recent', act: act });
      }
    }
    return out;
  }

  private activeCard(): HeroCard | undefined {
    const cards: Array<HeroCard> = this.heroCards();
    if (cards.length === 0) {
      return undefined;
    }
    const idx: number = this.heroIdx % cards.length;
    return cards[idx];
  }

  private todayIso(): string {
    const d: Date = new Date();
    const y: number = d.getFullYear();
    const m: number = d.getMonth() + 1;
    const day: number = d.getDate();
    return String(y) + '-' + (m < 10 ? '0' + String(m) : String(m)) + '-' + (day < 10 ? '0' + String(day) : String(day));
  }

  private naturalDays(dateStr: string): number {
    if (dateStr.length < 10) {
      return 0;
    }
    const a: number = Date.parse(dateStr.slice(0, 10) + 'T00:00:00Z');
    const b: number = Date.parse(this.todayIso() + 'T00:00:00Z');
    return Math.round((a - b) / 86400000);
  }

  private weekdayCn(dateStr: string): string {
    const names: Array<string> = ['日', '一', '二', '三', '四', '五', '六'];
    if (dateStr.length < 10) {
      return '';
    }
    const wd: number = new Date(dateStr.slice(0, 10) + 'T00:00:00').getDay();
    return wd >= 0 && wd < names.length ? names[wd] : '';
  }

  /** 与网页版 parseGoalMetric 一致：距离 → 用时 → 配速 → 占位 */
  private goalMetric(e: EventPlan): string {
    const name: string = e.name;
    const desc: string = e.description.split('\n')[0];
    const both: string = name + ' ' + desc;
    if (name.indexOf('半程') >= 0 || name.indexOf('半马') >= 0 || name.indexOf('half') >= 0) {
      return '📍 21.1 km';
    }
    if (name.indexOf('马拉松') >= 0 || name.indexOf('全程') >= 0 || name.indexOf('全马') >= 0 || name.indexOf('marathon') >= 0) {
      return '📍 42.2 km';
    }
    const kmRe: RegExp = new RegExp('([0-9]+(?:\\.[0-9]+)?)\\s*(?:km|公里)');
    const m: RegExpExecArray | null = kmRe.exec(both);
    if (m !== null) {
      const v: number = Number(m[1]);
      return '📍 ' + (Number.isInteger(v) ? String(v) : v.toFixed(1)) + ' km';
    }
    const hrRe: RegExp = new RegExp('([0-9]+(?:\\.[0-9]+)?)\\s*(?:小时|h)');
    const h: RegExpExecArray | null = hrRe.exec(both);
    if (h !== null) {
      return '⏱ ' + h[1] + '小时完赛';
    }
    return '📍 里程待补充';
  }

  private raceLevelTag(e: EventPlan): string {
    if (e.category.indexOf('RACE_A') >= 0) {
      return '🎯 A 级赛事';
    }
    if (e.category.indexOf('RACE_B') >= 0) {
      return '🎯 B 级赛事';
    }
    if (e.category.indexOf('RACE_C') >= 0) {
      return '🎯 C 级赛事';
    }
    return '🎯 目标赛事';
  }

  private formTag(): string {
    const d: Dashboard | undefined = this.dashOrEmpty();
    const tsb: number = d === undefined ? 0 : d.loadLatest.tsb;
    if (tsb > 10) {
      return '😴 状态充沛';
    }
    if (tsb > -10) {
      return '✅ 状态良好';
    }
    if (tsb > -30) {
      return '⚠️ 疲劳积累';
    }
    return '🔴 注意恢复';
  }

  private todayEvent(): EventPlan | undefined {
    const d: Dashboard | undefined = this.dashOrEmpty();
    if (d === undefined) {
      return undefined;
    }
    const today: string = this.todayIso();
    for (let i = 0; i < d.events.length; i++) {
      const e: EventPlan = d.events[i];
      if (e.date === today && e.category.indexOf('NOTE') < 0) {
        return e;
      }
    }
    return undefined;
  }

  private todayHintIcon(): string {
    const e: EventPlan | undefined = this.todayEvent();
    if (e === undefined) {
      return '🛌';
    }
    if (e.category.indexOf('RACE') >= 0) {
      return '🏁';
    }
    const d: Dashboard | undefined = this.dashOrEmpty();
    if (d !== undefined) {
      const rules: JsonObj = getObj(d.systemRules, 'sport_rules');
      const s: JsonObj = getObj(rules, e.type);
      const ic: string = getStr(s, 'icon');
      if (ic.length > 0) {
        return ic;
      }
    }
    return '🏃';
  }

  private todayHintTag(): string {
    const wd: string = this.weekdayCn(this.todayIso());
    const e: EventPlan | undefined = this.todayEvent();
    if (e === undefined) {
      return '休息日 · 周' + wd;
    }
    return (e.category.indexOf('RACE') >= 0 ? '比赛日 · 周' : '训练日 · 周') + wd;
  }

  private todayHintTitle(): string {
    const e: EventPlan | undefined = this.todayEvent();
    if (e === undefined) {
      return '今天主动恢复';
    }
    return e.name.length > 0 ? e.name : (e.category.indexOf('RACE') >= 0 ? '比赛' : '训练');
  }

  private todayHintDesc(): string {
    const e: EventPlan | undefined = this.todayEvent();
    if (e === undefined) {
      const races: Array<EventPlan> = this.upcomingRaces();
      if (races.length > 0) {
        return '无训练安排 · 好好休息，距比赛还有 ' + String(this.naturalDays(races[0].date)) + ' 天';
      }
      return '无训练安排 · 好好休息，保持状态。';
    }
    const raw: string = e.description.length > 0
      ? e.description
      : (e.time.length > 0 ? e.time + ' 开始' : '按计划执行');
    const clean: string = raw.split('\n').join(' · ');
    return clean.length > 160 ? clean.slice(0, 160) : clean;
  }

  private cardTitle(c: HeroCard | undefined): string {
    if (c === undefined) {
      return '🏁 暂无目标赛事';
    }
    if (c.kind === 'race' && c.race !== undefined) {
      return '🏁 ' + (c.race.name.length > 0 ? c.race.name : '目标赛事');
    }
    if (c.kind === 'recent') {
      return '🏃 暂无运动记录';
    }
    return '🏁 目标赛事';
  }

  private leftBig(c: HeroCard | undefined): string {
    if (c === undefined || c.kind !== 'race' || c.race === undefined) {
      return '--';
    }
    return String(this.naturalDays(c.race.date));
  }

  private leftUnit(c: HeroCard | undefined): string {
    if (c === undefined || c.kind !== 'race' || c.race === undefined) {
      return '后开赛';
    }
    return '天';
  }

  private leftLabel(c: HeroCard | undefined): string {
    return c === undefined || c.kind !== 'race' ? '后开赛' : '后开赛';
  }

  private rightBig(c: HeroCard | undefined): string {
    if (c === undefined || c.kind !== 'race' || c.race === undefined) {
      return '--';
    }
    const dt: string = c.race.date;
    return dt.length >= 10 ? dt.slice(5, 7) + '·' + dt.slice(8, 10) : '--';
  }

  private rightLabel(): string {
    return '比赛日';
  }

  private tags(): Array<HeroTag> {
    const out: Array<HeroTag> = [];
    const c: HeroCard | undefined = this.activeCard();
    if (c !== undefined && c.kind === 'race' && c.race !== undefined) {
      out.push({ text: this.goalMetric(c.race) });
      out.push({ text: this.raceLevelTag(c.race) });
    } else if (c !== undefined && c.kind === 'recent' && c.act !== undefined) {
      out.push({ text: '📏 ' + (Number.isInteger(c.act.km) ? String(c.act.km) : c.act.km.toFixed(1)) + ' km' });
      out.push({ text: '⚡ ' + (c.act.tss > 0 ? String(Math.round(c.act.tss)) + ' TSS' : '最近运动') });
    } else {
      out.push({ text: '📍 里程待补充' });
      out.push({ text: '🎯 目标赛事' });
    }
    out.push({ text: this.formTag() });
    return out;
  }

  private onTodayHintClick(): void {
    const e: EventPlan | undefined = this.todayEvent();
    if (e !== undefined) {
      this.onOpenPlan(e);
    }
  }

  private onCardClick(): void {
    const c: HeroCard | undefined = this.activeCard();
    if (c !== undefined && c.kind === 'race' && c.race !== undefined) {
      this.onOpenPlan(c.race);
    }
  }

  build() {
    Column({ space: 18 }) {
      // .hero-top：头像 + 昵称 + 签名 + 工具按钮
      Row({ space: 12 }) {
        AuthImage({ c: this.c, path: '/api/avatar?t=' + String(this.version), imgWidth: 48, imgHeight: 48, radius: 19 })
        Column({ space: 4 }) {
          Text(this.brandTitle()).fontSize(21).fontWeight(FontWeight.Bolder).fontColor('#FFFFFF')
            .maxLines(1).textOverflow({ overflow: TextOverflow.Ellipsis })
          Text(this.quote()).fontSize(12).fontColor('#FFFFFF').opacity(0.82)
            .maxLines(1).textOverflow({ overflow: TextOverflow.Ellipsis })
        }.layoutWeight(1).alignItems(HorizontalAlign.Start)
        Row({ space: 6 }) {
          Text('🔑').fontSize(12).width(28).height(28).textAlign(TextAlign.Center)
            .borderRadius(99).backgroundColor('rgba(255,255,255,0.16)')
            .border({ width: 1, color: 'rgba(255,255,255,0.35)' })
            .onClick(() => { this.onAuthToggle(); })
          Text('🌙').fontSize(12).width(28).height(28).textAlign(TextAlign.Center)
            .borderRadius(99).backgroundColor('rgba(255,255,255,0.16)')
            .border({ width: 1, color: 'rgba(255,255,255,0.35)' })
            .onClick(() => { this.onThemeToggle(); })
          Text('📌').fontSize(12).width(28).height(28).textAlign(TextAlign.Center)
            .borderRadius(99).backgroundColor('rgba(255,255,255,0.16)')
            .border({ width: 1, color: 'rgba(255,255,255,0.35)' })
        }
      }.width('100%')

      if (this.showCountdown()) {
        // .countdown：赛事名 + 倒计时 / 今日训练 + 三胶囊
        Column({ space: 12 }) {
          Row({ space: 8 }) {
            Text(this.cardTitle(this.activeCard())).fontSize(17).fontWeight(FontWeight.Bolder)
              .fontColor('#FFFFFF').layoutWeight(1).maxLines(1)
              .textOverflow({ overflow: TextOverflow.Ellipsis })
            ForEach(this.upcomingRaces(), (_r: EventPlan, idx: number) => {
              Circle().width(8).height(8)
                .fill(this.heroIdx % Math.max(1, this.upcomingRaces().length) === idx ? '#FFFFFF' : 'rgba(255,255,255,0.45)')
                .onClick(() => { this.heroIdx = idx; })
            }, (_r: EventPlan, idx: number) => String(idx))
          }.width('100%')

          // 手机端 .countdown 单列：上方倒计时主数字行，下方水平分隔线 + 今日训练提示
          Row({ space: 0 }) {
            Column({ space: 4 }) {
              Row({ space: 2 }) {
                Text(this.leftBig(this.activeCard())).fontSize(36).fontWeight(FontWeight.Bolder)
                  .fontColor('#FFFFFF')
                Text(this.leftUnit(this.activeCard())).fontSize(20).fontWeight(FontWeight.Bold)
                  .fontColor('#FFFFFF').opacity(0.9)
              }
              Text(this.leftLabel(this.activeCard())).fontSize(11.5).fontColor('#FFFFFF').opacity(0.85)
            }.layoutWeight(1).alignItems(HorizontalAlign.Center)

            Column().width(1).height(40).backgroundColor('#FFFFFF4D')

            Column({ space: 4 }) {
              Text(this.rightBig(this.activeCard())).fontSize(36).fontWeight(FontWeight.Bolder)
                .fontColor('#FFFFFF')
              Text(this.rightLabel()).fontSize(11.5).fontColor('#FFFFFF').opacity(0.85)
            }.layoutWeight(1).alignItems(HorizontalAlign.Center)
          }.width('100%')

          Column().width('100%').height(1).backgroundColor('#FFFFFF4D')

          Row({ space: 11 }) {
            Text(this.todayHintIcon()).fontSize(20).width(40).height(40)
              .textAlign(TextAlign.Center).borderRadius(13)
              .backgroundColor('#FFFFFF33')
              .border({ width: 1, color: '#FFFFFF52' })
            Column({ space: 2 }) {
              Text(this.todayHintTag()).fontSize(10).fontWeight(FontWeight.Bold)
                .fontColor('#FFFFFF').opacity(0.85)
              Text(this.todayHintTitle()).fontSize(15.5).fontWeight(FontWeight.Bolder)
                .fontColor('#FFFFFF').maxLines(1)
                .textOverflow({ overflow: TextOverflow.Ellipsis })
              Text(this.todayHintDesc()).fontSize(11).fontColor('#FFFFFF').opacity(0.85)
                .lineHeight(16).maxLines(4).textOverflow({ overflow: TextOverflow.Ellipsis })
            }.layoutWeight(1).alignItems(HorizontalAlign.Start)
          }.width('100%').onClick(() => { this.onTodayHintClick(); })
        }
        .width('100%').padding({ left: 18, right: 18, top: 16, bottom: 16 })
        .backgroundColor('rgba(255,255,255,0.13)')
        .border({ width: 1, color: 'rgba(255,255,255,0.28)' })
        .borderRadius(14)
        .onClick(() => { this.onCardClick(); })

        Row({ space: 8 }) {
          ForEach(this.tags(), (t: HeroTag) => {
            Text(t.text).fontSize(11.5).fontWeight(FontWeight.Bold).fontColor('#FFFFFF')
              .layoutWeight(1).textAlign(TextAlign.Center).maxLines(1)
              .padding({ left: 6, right: 6, top: 8, bottom: 8 })
              .backgroundColor('rgba(255,255,255,0.2)')
              .border({ width: 1, color: 'rgba(255,255,255,0.3)' })
              .borderRadius(99)
          }, (t: HeroTag) => t.text)
        }.width('100%')
      }
    }
    .width('100%')
    .padding({ left: 18, right: 18, top: 22, bottom: 22 })
    .linearGradient({ angle: 120, colors: this.heroGradient() })
    .borderRadius(20)
    .alignItems(HorizontalAlign.Start)
  }
}
