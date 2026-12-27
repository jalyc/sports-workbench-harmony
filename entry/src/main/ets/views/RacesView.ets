import { PaletteColors } from '../common/Constants';
import { fmtKm, fmtNum, fmtDurClock, fmtPace, fmtDateCn } from '../common/Format';
import { JsonObj, getStr, getNum, getBool, getArr, hasKey } from '../common/JsonUtil';
import { Dashboard, Activity } from '../data/Models';
import { DataRepository } from '../data/DataRepository';
import { ApiClient } from '../data/ApiClient';
import { ImageService } from '../data/ImageService';
import { SectionTitle, KpiCell, StateBox, AuthImage, TagChip } from '../components/CommonComponents';
import { AiCard } from '../components/AiCard';

/** 我的赛事：赛事 KPI、筛选、赛事列表、纪念墙、证书奖牌上传、成绩识别、AI 复盘 */
@Component
export struct RacesView {
  @Prop c: PaletteColors;
  @Watch('onVersion')
  @Prop version: number = 0;
  onOpenActivity: (id: string) => void = () => {};
  onReload: () => void = () => {};

  @State dash: Dashboard | undefined = undefined;
  @State filterYear: string = '全部';
  @State tabIdx: number = 0;
  @State toast: string = '';
  @State selected: Activity | undefined = undefined;

  aboutToAppear(): void {
    this.onVersion();
  }

  private onVersion(): void {
    this.dash = DataRepository.getInstance().getDashboard();
  }

  private raceActs(): Array<Activity> {
    const d: Dashboard | undefined = this.dash;
    if (d === undefined) {
      return [];
    }
    const out: Array<Activity> = [];
    for (let i = 0; i < d.activities.length; i++) {
      const a: Activity = d.activities[i];
      const marked: boolean = a.race || hasKey(d.races, a.id);
      if (!marked) {
        continue;
      }
      if (this.filterYear !== '全部' && a.date.slice(0, 4) !== this.filterYear) {
        continue;
      }
      out.push(a);
    }
    return out.sort((x: Activity, y: Activity) => y.date.localeCompare(x.date));
  }

  private years(): Array<string> {
    const d: Dashboard | undefined = this.dash;
    const set: Set<string> = new Set<string>();
    set.add('全部');
    if (d !== undefined) {
      for (let i = 0; i < d.activities.length; i++) {
        if (d.activities[i].race) {
          set.add(d.activities[i].date.slice(0, 4));
        }
      }
      for (const k of Object.keys(d.races)) {
        const a: Activity | undefined = d.activities.find((x: Activity) => x.id === k);
        if (a !== undefined) {
          set.add(a.date.slice(0, 4));
        }
      }
    }
    return Array.from(set).sort().reverse();
  }

  private yearSelectOptions(): Array<SelectOption> {
    const out: Array<SelectOption> = [];
    const labels: Array<string> = this.years();
    for (let i = 0; i < labels.length; i++) {
      const opt: SelectOption = { value: labels[i] };
      out.push(opt);
    }
    return out;
  }

  private raceName(a: Activity): string {
    const d: Dashboard | undefined = this.dash;
    if (d !== undefined && hasKey(d.races, a.id)) {
      return String(d.races[a.id]);
    }
    return a.name.length > 0 ? a.name : (fmtDateCn(a.date) + ' 赛事');
  }

  private async uploadCert(a: Activity, kind: string): Promise<void> {
    try {
      const ok: boolean = await ImageService.uploadRaceImage(a.id, kind);
      this.toast = ok ? '证书/奖牌已上传' : '已取消';
      if (ok) {
        this.onReload();
      }
    } catch (e) {
      this.toast = e instanceof Error ? e.message : '上传失败';
    }
  }

  private async recognize(a: Activity): Promise<void> {
    try {
      const r: JsonObj = await ApiClient.getInstance().post('/api/activity/race-result/recognize', { 'id': a.id });
      this.toast = getStr(r, 'message', '识别完成');
      this.onReload();
    } catch (e) {
      this.toast = e instanceof Error ? e.message : '识别失败';
    }
  }

  @Builder
  RaceCard(a: Activity) {
    Column({ space: 8 }) {
      Row({ space: 10 }) {
        if (getArr(a.raw, 'race_images').length > 0) {
          AuthImage({
            c: this.c,
            path: '/api/activity/race-image/' + encodeURIComponent(a.id) + '/certificate/thumb',
            imgWidth: 56, imgHeight: 56, radius: 10
          })
        } else {
          Text('🏅').fontSize(28)
        }
        Column({ space: 4 }) {
          Text(this.raceName(a)).fontSize(15).fontWeight(FontWeight.Bold).fontColor(this.c.ink).maxLines(1)
          Text(fmtDateCn(a.date)).fontSize(11).fontColor(this.c.sub)
        }.layoutWeight(1).alignItems(HorizontalAlign.Start)
        TagChip({ c: this.c, text: '赛事' })
      }.width('100%')
      Row({ space: 14 }) {
        Text(fmtKm(a.km) + ' km').fontSize(13).fontColor(this.c.primary)
        Text(fmtDurClock(a.durS)).fontSize(13).fontColor(this.c.ink)
        if (a.paceS > 0) {
          Text(fmtPace(a.paceS) + '/km').fontSize(12).fontColor(this.c.sub)
        }
      }
      Row({ space: 12 }) {
        Text('📷 证书').fontSize(12).fontColor(this.c.primary).onClick(() => { void this.uploadCert(a, 'certificate'); })
        Text('🏅 奖牌').fontSize(12).fontColor(this.c.primary).onClick(() => { void this.uploadCert(a, 'medal'); })
        Text('🤖 识别成绩').fontSize(12).fontColor(this.c.primary).onClick(() => { void this.recognize(a); })
        Blank()
        Text('详情 ›').fontSize(12).fontColor(this.c.primary)
          .onClick(() => { this.onOpenActivity(a.id); })
      }.width('100%')
    }
    .padding(12).backgroundColor(this.c.card).borderRadius(16)
    .alignItems(HorizontalAlign.Start)
  }

  build() {
    Column() {
      Row({ space: 8 }) {
        SectionTitle({ c: this.c, title: '我的赛事' })
        Blank()
        Select(this.yearSelectOptions())
          .value(this.filterYear).height(34).fontColor(this.c.ink).backgroundColor(this.c.card)
          .onSelect((idx: number, val: string) => { this.filterYear = val; })
      }.width('100%').padding({ left: 14, right: 14, top: 10 })

      if (this.toast.length > 0) {
        Text(this.toast).fontSize(12).fontColor(this.c.card).backgroundColor(this.c.primary)
          .padding({ left: 10, right: 10, top: 5, bottom: 5 }).borderRadius(8)
          .margin({ left: 14, right: 14, bottom: 8 }).onClick(() => { this.toast = ''; })
      }

      if (this.dash === undefined) {
        StateBox({ c: this.c, text: '正在加载赛事…', loading: true })
      } else {
        Scroll() {
          Column({ space: 14 }) {
            Row({ space: 8 }) {
              KpiCell({ c: this.c, label: '赛事场次', value: fmtNum(this.raceActs().length), unit: '场' })
              KpiCell({ c: this.c, label: '赛事总距离', value: fmtKm(this.raceActs().reduce((s: number, a: Activity) => s + a.km, 0)), unit: 'km' })
              KpiCell({ c: this.c, label: '最长赛事', value: fmtKm(this.raceActs().reduce((m: number, a: Activity) => Math.max(m, a.km), 0)), unit: 'km' })
            }.width('100%')

            Row({ space: 8 }) {
              ForEach(['赛事列表', '纪念墙'], (t: string, i: number) => {
                Text(t).fontSize(13)
                  .fontColor(this.tabIdx === i ? this.c.card : this.c.primary)
                  .backgroundColor(this.tabIdx === i ? this.c.primary : this.c.primarySoft)
                  .padding({ left: 12, right: 12, top: 5, bottom: 5 }).borderRadius(99)
                  .onClick(() => { this.tabIdx = i; })
              }, (t: string) => t)
            }

            if (this.tabIdx === 0) {
              ForEach(this.raceActs(), (a: Activity) => { this.RaceCard(a); }, (a: Activity) => a.id)
            } else {
              Flex({ wrap: FlexWrap.Wrap, justifyContent: FlexAlign.SpaceBetween }) {
                ForEach(this.raceActs().filter((a: Activity) => getArr(a.raw, 'race_images').length > 0), (a: Activity) => {
                  Column({ space: 4 }) {
                    AuthImage({
                      c: this.c,
                      path: '/api/activity/race-image/' + encodeURIComponent(a.id) + '/certificate/thumb',
                      imgWidth: 104, imgHeight: 104, radius: 12
                    })
                    Text(this.raceName(a)).fontSize(11).fontColor(this.c.sub).maxLines(1).width(104)
                  }
                }, (a: Activity) => a.id)
              }.width('100%')
            }

            if (this.raceActs().length > 0) {
              AiCard({
                c: this.c, title: '赛事复盘 AI',
                endpoint: '/api/ai/race/' + encodeURIComponent(this.raceActs()[0].id)
              })
            }
          }.padding({ left: 12, right: 12, bottom: 28 })
        }.layoutWeight(1)
      }
    }
    .width('100%').height('100%').backgroundColor(this.c.bg)
  }
}
