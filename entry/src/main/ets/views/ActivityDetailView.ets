import { PaletteColors, SPORT_ICON } from '../common/Constants';
import { fmtKm, fmtNum, fmtDurClock, fmtPace, fmtDateCn } from '../common/Format';
import { JsonObj, getStr, getNum, getBool, getArr, getObj } from '../common/JsonUtil';
import { Activity } from '../data/Models';
import { ApiClient } from '../data/ApiClient';
import { ImageService } from '../data/ImageService';
import { SectionTitle, KpiCell, AuthImage, StateBox } from '../components/CommonComponents';
import { AiCard } from '../components/AiCard';

/** 活动详情（原生页）：全类型指标、分段配速、照片、赛事标记、装备关联、AI 解读 */
@Component
export struct ActivityDetailView {
  @Prop c: PaletteColors;
  @Prop activity: Activity;
  @Prop gears: Array<JsonObj> = [];
  onClose: () => void = () => {};
  onReload: () => void = () => {};

  @State detail: JsonObj = {} as JsonObj;
  @State loaded: boolean = false;
  @State toast: string = '';
  @State raceName: string = '';
  @State showRaceEdit: boolean = false;
  @State showGearPick: boolean = false;
  @State photoIdx: number = 0;

  aboutToAppear(): void {
    void this.load();
  }

  private async load(): Promise<void> {
    try {
      this.detail = await ApiClient.getInstance().get('/api/activity/' + encodeURIComponent(this.activity.id));
      const d: JsonObj = getObj(this.detail, 'activity');
      this.raceName = getStr(d, 'race_name', getStr(this.activity.raw, 'race_name', ''));
    } catch (e) {
      this.toast = e instanceof Error ? e.message : '加载失败';
    }
    this.loaded = true;
  }

  private async uploadPhoto(): Promise<void> {
    try {
      const idx: number = getArr(this.activity.raw, 'photos').length;
      const ok: boolean = await ImageService.uploadActivityPhoto(this.activity.id, idx);
      this.toast = ok ? '照片已上传' : '已取消';
      if (ok) {
        await this.load();
        this.onReload();
      }
    } catch (e) {
      this.toast = e instanceof Error ? e.message : '上传失败';
    }
  }

  private async saveRace(): Promise<void> {
    try {
      await ApiClient.getInstance().post('/api/race', {
        'action': this.raceName.length > 0 ? 'mark' : 'unmark',
        'id': this.activity.id, 'name': this.raceName
      });
      this.showRaceEdit = false;
      this.toast = '赛事标记已更新';
      this.onReload();
    } catch (e) {
      this.toast = e instanceof Error ? e.message : '保存失败';
    }
  }

  private async assignGear(gid: string): Promise<void> {
    try {
      await ApiClient.getInstance().post('/api/gear/assign', { 'id': this.activity.id, 'gear_id': gid });
      this.showGearPick = false;
      this.toast = '装备已关联';
      this.onReload();
    } catch (e) {
      this.toast = e instanceof Error ? e.message : '关联失败';
    }
  }

  private splits(): Array<JsonObj> {
    const d: JsonObj = Object.keys(getObj(this.detail, 'activity')).length > 0
      ? getObj(this.detail, 'activity') : this.activity.raw;
    const arr: Array<JsonObj> = getArr(d, 'splits');
    return arr.length > 0 ? arr : getArr(this.detail, 'splits');
  }

  build() {
    Column() {
      Row({ space: 8 }) {
        Text('‹').fontSize(26).fontColor(this.c.primary).onClick(() => { this.onClose(); })
        Text((SPORT_ICON[this.activity.type] ?? '🏅') + ' 活动详情')
          .fontSize(17).fontWeight(FontWeight.Bold).fontColor(this.c.ink).layoutWeight(1)
        Text(this.activity.race ? '🏅 赛事' : '').fontSize(12).fontColor(this.c.primary)
      }.width('100%').padding({ left: 12, right: 12, top: 10, bottom: 8 })

      Scroll() {
        Column({ space: 12 }) {
          if (this.toast.length > 0) {
            Text(this.toast).fontSize(12).fontColor(this.c.card).backgroundColor(this.c.primary)
              .padding({ left: 10, right: 10, top: 5, bottom: 5 }).borderRadius(8).width('100%')
              .onClick(() => { this.toast = ''; })
          }

          Column({ space: 6 }) {
            Text(this.activity.name.length > 0 ? this.activity.name : fmtDateCn(this.activity.date))
              .fontSize(19).fontWeight(FontWeight.Bold).fontColor(this.c.ink)
            Text(fmtDateCn(this.activity.date) + ' · ' + this.activity.type + ' · ' + this.activity.device)
              .fontSize(12).fontColor(this.c.sub)
          }.width('100%').padding(14).backgroundColor(this.c.card).borderRadius(16)
            .alignItems(HorizontalAlign.Start)

          Column({ space: 8 }) {
            SectionTitle({ c: this.c, title: '核心指标' })
            Grid() {
              ForEach(this.metricCells(), (kv: Array<string>) => {
                GridItem() { KpiCell({ c: this.c, label: kv[0], value: kv[1], unit: kv[2] }) }
              }, (kv: Array<string>) => kv[0])
            }.columnsTemplate('1fr 1fr 1fr').rowsGap(8).columnsGap(8).width('100%')
          }.padding(14).backgroundColor(this.c.card).borderRadius(16)

          Row({ space: 10 }) {
            Button(this.activity.race ? '✏️ 编辑赛事标记' : '🏅 标记为赛事')
              .layoutWeight(1).height(38).backgroundColor(this.c.primarySoft).fontColor(this.c.primary)
              .onClick(() => { this.showRaceEdit = true; })
            Button('👟 关联装备（' + (this.activity.gearShort || this.activity.gearName || '未关联') + '）')
              .layoutWeight(1).height(38).backgroundColor(this.c.primarySoft).fontColor(this.c.primary)
              .onClick(() => { this.showGearPick = true; })
          }.width('100%')

          Column({ space: 8 }) {
            SectionTitle({ c: this.c, title: '运动照片', sub: '📷 上传' })
            Row({ space: 8 }) {
              ForEach(getArr(this.activity.raw, 'photos'), (p: JsonObj, idx: number) => {
                AuthImage({
                  c: this.c,
                  path: '/api/activity/photo/' + encodeURIComponent(this.activity.id) + '/' + String(idx),
                  imgWidth: 84, imgHeight: 84, radius: 10
                })
              }, (_p: JsonObj, idx: number) => String(idx))
              Button('＋').width(84).height(84).backgroundColor(this.c.primarySoft)
                .fontColor(this.c.primary).fontSize(24).onClick(() => { void this.uploadPhoto(); })
            }
          }.padding(14).backgroundColor(this.c.card).borderRadius(16).width('100%')

          if (this.splits().length > 0) {
            Column({ space: 6 }) {
              SectionTitle({ c: this.c, title: '分段配速' })
              ForEach(this.splits(), (s: JsonObj) => {
                Row() {
                  Text(getStr(s, 'km', getStr(s, 'label')) + ' km').fontSize(12).fontColor(this.c.sub).width(60)
                  Text(fmtPace(getNum(s, 'pace_s', getNum(s, 'pace')))).fontSize(13).fontColor(this.c.ink)
                  Blank()
                  Text(getNum(s, 'hr') > 0 ? ('♥ ' + fmtNum(getNum(s, 'hr'))) : '').fontSize(11).fontColor(this.c.sub)
                }.padding({ top: 4, bottom: 4 })
              }, (_s: JsonObj, i: number) => String(i))
            }.padding(14).backgroundColor(this.c.card).borderRadius(16)
          }

          AiCard({ c: this.c, title: '活动 AI 解读', endpoint: '/api/ai/activity/' + encodeURIComponent(this.activity.id) })
          AiCard({ c: this.c, title: 'PB 点评', endpoint: '/api/ai/pb/' + encodeURIComponent(this.activity.id) })
          AiCard({ c: this.c, title: '追赶分析', endpoint: '/api/ai/chase/' + encodeURIComponent(this.activity.id) })
        }.padding({ left: 12, right: 12, bottom: 28 })
      }.layoutWeight(1)

      if (this.showRaceEdit) {
        Column({ space: 12 }) {
          Text('赛事标记').fontSize(16).fontWeight(FontWeight.Bold).fontColor(this.c.ink)
          TextInput({ placeholder: '赛事名称（留空取消标记）', text: this.raceName })
            .height(44).backgroundColor(this.c.bg).borderRadius(10)
            .onChange((v: string) => { this.raceName = v; })
          Row({ space: 10 }) {
            Button('取消').layoutWeight(1).backgroundColor(this.c.primarySoft).fontColor(this.c.primary)
              .onClick(() => { this.showRaceEdit = false; })
            Button('保存').layoutWeight(1).backgroundColor(this.c.primary).fontColor('#FFFFFF')
              .onClick(() => { void this.saveRace(); })
          }.width('100%')
        }.padding(20).backgroundColor(this.c.card).borderRadius(18).width('86%')
      }

      if (this.showGearPick) {
        Column({ space: 10 }) {
          Text('选择装备').fontSize(16).fontWeight(FontWeight.Bold).fontColor(this.c.ink)
          ForEach(this.gears, (g: JsonObj) => {
            Row() {
              Text(getStr(g, 'alias') || getStr(g, 'name')).fontSize(13).fontColor(this.c.ink).layoutWeight(1)
              Text('选择').fontSize(12).fontColor(this.c.primary)
            }.padding(10).backgroundColor(this.c.primarySoft).borderRadius(8).width('100%')
            .onClick(() => { void this.assignGear(getStr(g, 'id')); })
          }, (g: JsonObj) => getStr(g, 'id'))
          Button('关闭').width('100%').height(38).backgroundColor(this.c.card).fontColor(this.c.sub)
            .onClick(() => { this.showGearPick = false; })
        }.padding(20).backgroundColor(this.c.bg).borderRadius(18).width('86%')
      }
    }
    .width('100%').height('100%').backgroundColor(this.c.bg)
  }

  private metricCells(): Array<Array<string>> {
    const a: Activity = this.activity;
    const out: Array<Array<string>> = [
      ['距离', fmtKm(a.km), 'km'],
      ['时长', fmtDurClock(a.durS), ''],
      ['平均心率', fmtNum(a.hr), 'bpm'],
      ['最大心率', fmtNum(a.maxHr), 'bpm'],
      ['训练负荷', fmtNum(a.tss), 'TSS'],
      ['消耗', fmtNum(a.cal), 'kcal'],
      ['爬升', fmtNum(a.elev, 1), 'm'],
      ['步频', fmtNum(a.cadence), 'spm'],
      ['步幅', fmtNum(a.stride, 1), 'cm'],
      ['RPE', fmtNum(a.rpe), '']
    ];
    if (a.paceS > 0) {
      out.splice(2, 0, ['平均配速', fmtPace(a.paceS), '/km']);
    }
    return out;
  }
}
