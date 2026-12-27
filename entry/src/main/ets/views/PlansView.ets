import { PaletteColors } from '../common/Constants';
import { fmtDateCn } from '../common/Format';
import { JsonObj, getStr, getNum, getArr, getObj } from '../common/JsonUtil';
import { parsePlanDesc, PlanSection } from '../common/PlanParser';
import { Dashboard, EventPlan, eventFromJson } from '../data/Models';
import { DataRepository } from '../data/DataRepository';
import { ApiClient } from '../data/ApiClient';
import { FileService } from '../data/FileService';
import { SectionTitle, StateBox, TagChip, ConfirmSheet } from '../components/CommonComponents';

/** 训练计划：按周分组、三段式详情、增删改、一键排课、Excel 导出、赛事管理 */
@Component
export struct PlansView {
  @Prop c: PaletteColors;
  @Prop version: number = 0;
  @Watch('onVersion')
  onOpenPlanDetail: (plan: EventPlan) => void = () => {};
  onReload: () => void = () => {};

  @State dash: Dashboard | undefined = undefined;
  @State tabIdx: number = 0;
  @State filterType: string = '全部';
  @State showForm: boolean = false;
  @State showGen: boolean = false;
  @State toast: string = '';
  @State confirmDel: boolean = false;
  @State editing: EventPlan | undefined = undefined;
  @State fName: string = '';
  @State fDate: string = '';
  @State fTime: string = '18:30';
  @State fType: string = 'Run';
  @State fCategory: string = 'WORKOUT';
  @State fDesc: string = '';
  @State gGoal: string = '半马破2';
  @State gRaceDate: string = '';
  @State gFreq: number = 4;
  @State gUseAi: boolean = true;

  aboutToAppear(): void {
    this.onVersion();
  }

  private onVersion(): void {
    this.dash = DataRepository.getInstance().getDashboard();
  }

  private plans(): Array<EventPlan> {
    const d: Dashboard | undefined = this.dash;
    if (d === undefined) {
      return [];
    }
    const out: Array<EventPlan> = [];
    for (let i = 0; i < d.events.length; i++) {
      const e: EventPlan = d.events[i];
      if (e.category === 'race' || e.category.startsWith('RACE')) {
        continue;
      }
      if (this.filterType !== '全部' && e.type !== this.filterType) {
        continue;
      }
      out.push(e);
    }
    return out.sort((a: EventPlan, b: EventPlan) => a.date.localeCompare(b.date));
  }

  private racePlans(): Array<EventPlan> {
    const d: Dashboard | undefined = this.dash;
    if (d === undefined) {
      return [];
    }
    const out: Array<EventPlan> = [];
    for (let i = 0; i < d.events.length; i++) {
      const e: EventPlan = d.events[i];
      if (e.category === 'race' || e.category.startsWith('RACE')) {
        out.push(e);
      }
    }
    return out;
  }

  private openNew(): void {
    this.editing = undefined;
    this.fName = '';
    this.fDate = new Date().toISOString().slice(0, 10);
    this.fTime = '18:30';
    this.fType = 'Run';
    this.fCategory = 'WORKOUT';
    this.fDesc = '训练详情：\n【1 动态热身】\n慢跑 10 分钟 + 动态拉伸\n【2 主训练】\nE 轻松跑 40 分钟\n【3 冷身】\n慢跑 5 分钟 + 静态拉伸\n【4 Sig建议】\n保持能连贯聊天的强度';
    this.showForm = true;
  }

  private openEdit(p: EventPlan): void {
    this.editing = p;
    this.fName = p.name;
    this.fDate = p.date;
    this.fTime = p.time;
    this.fType = p.type;
    this.fCategory = p.category;
    this.fDesc = p.description;
    this.showForm = true;
  }

  private async savePlan(): Promise<void> {
    if (this.fName.trim().length === 0 || this.fDate.length < 10) {
      this.toast = '请填写名称与日期';
      return;
    }
    const body: JsonObj = {
      'name': this.fName.trim(), 'date': this.fDate, 'time': this.fTime,
      'type': this.fType, 'category': this.fCategory, 'description': this.fDesc
    };
    try {
      if (this.editing !== undefined) {
        await ApiClient.getInstance().put('/api/plan/' + encodeURIComponent(this.editing.id), body);
      } else {
        await ApiClient.getInstance().post('/api/plan', body);
      }
      this.showForm = false;
      this.toast = '已保存';
      this.onReload();
    } catch (e) {
      this.toast = e instanceof Error ? e.message : '保存失败';
    }
  }

  private async delPlan(): Promise<void> {
    if (this.editing === undefined) {
      return;
    }
    try {
      await ApiClient.getInstance().del('/api/plan/' + encodeURIComponent(this.editing.id));
      this.showForm = false;
      this.toast = '已删除';
      this.onReload();
    } catch (e) {
      this.toast = e instanceof Error ? e.message : '删除失败';
    }
  }

  private async exportExcel(): Promise<void> {
    try {
      const list: Array<EventPlan> = this.plans();
      const arr: Array<JsonObj> = [];
      for (let i = 0; i < list.length; i++) {
        arr.push(list[i].raw);
      }
      const name: string = await FileService.downloadExcel(
        { 'plans': arr, 'year': '全部年份', 'sport': this.filterType },
        '训练计划.xlsx'
      );
      this.toast = name.length > 0 ? ('已导出：' + name) : '已取消导出';
    } catch (e) {
      this.toast = e instanceof Error ? e.message : '导出失败';
    }
  }

  private async generatePlan(): Promise<void> {
    try {
      const body: JsonObj = {
        'goal': this.gGoal, 'race_date': this.gRaceDate, 'freq': this.gFreq,
        'use_ai': this.gUseAi, 'intensity': 'balanced', 'taper': true
      };
      const r: JsonObj = await ApiClient.getInstance().post('/api/race-plan/generate', body);
      this.showGen = false;
      this.toast = getStr(r, 'message', '排课完成');
      this.onReload();
    } catch (e) {
      this.toast = e instanceof Error ? e.message : '排课失败';
    }
  }

  private async addRace(): Promise<void> {
    try {
      await ApiClient.getInstance().post('/api/race', { 'action': 'add', 'name': this.fName.trim(), 'date': this.fDate });
      this.showForm = false;
      this.toast = '赛事已添加';
      this.onReload();
    } catch (e) {
      this.toast = e instanceof Error ? e.message : '添加失败';
    }
  }

  build() {
    Column() {
      Row({ space: 8 }) {
        Text('训练计划').fontSize(18).fontWeight(FontWeight.Bold).fontColor(this.c.ink)
        Blank()
        Button('＋新增').fontSize(12).height(32).backgroundColor(this.c.primary).fontColor('#FFFFFF')
          .onClick(() => { this.openNew(); })
      }.width('100%').padding({ left: 14, right: 14, top: 10, bottom: 6 })

      Row({ space: 8 }) {
        ForEach(['计划列表', '赛事管理'], (t: string, i: number) => {
          Text(t).fontSize(13).fontColor(this.tabIdx === i ? this.c.card : this.c.primary)
            .backgroundColor(this.tabIdx === i ? this.c.primary : this.c.primarySoft)
            .padding({ left: 12, right: 12, top: 6, bottom: 6 }).borderRadius(99)
            .onClick(() => { this.tabIdx = i; })
        }, (t: string) => t)
        Blank()
        Text('📤 导出').fontSize(12).fontColor(this.c.primary).onClick(() => { void this.exportExcel(); })
        Text('✨ 排课').fontSize(12).fontColor(this.c.primary).onClick(() => { this.showGen = true; })
      }.width('100%').padding({ left: 14, right: 14, bottom: 8 })

      if (this.toast.length > 0) {
        Text(this.toast).fontSize(12).fontColor(this.c.card).backgroundColor(this.c.primaryDeep)
          .padding({ left: 10, right: 10, top: 5, bottom: 5 }).borderRadius(8)
          .margin({ left: 14, right: 14, bottom: 8 })
          .onClick(() => { this.toast = ''; })
      }

      if (this.dash === undefined) {
        StateBox({ c: this.c, text: '正在加载训练计划…', loading: true })
      } else if (this.tabIdx === 0) {
        Scroll() {
          Column({ space: 10 }) {
            ForEach(this.plans(), (p: EventPlan) => {
              Column({ space: 6 }) {
                Row({ space: 8 }) {
                  Text(fmtDateCn(p.date)).fontSize(12).fontColor(this.c.primary)
                  Text(p.name).fontSize(15).fontWeight(FontWeight.Bold).fontColor(this.c.ink).layoutWeight(1).maxLines(1)
                  TagChip({ c: this.c, text: getStr(p.raw, 'intensity', p.category) })
                }.width('100%')
                if (p.description.length > 0) {
                  Text(parsePlanDesc(p.description)[0].body).fontSize(12).fontColor(this.c.sub)
                    .maxLines(2).textOverflow({ overflow: TextOverflow.Ellipsis }).width('100%')
                }
                Row({ space: 12 }) {
                  Blank()
                  Text('详情 ›').fontSize(12).fontColor(this.c.primary)
                    .onClick(() => { this.onOpenPlanDetail(p); })
                  Text('编辑').fontSize(12).fontColor(this.c.sub)
                    .onClick(() => { this.openEdit(p); })
                }.width('100%')
              }
              .padding(12).backgroundColor(this.c.card).borderRadius(14)
              .alignItems(HorizontalAlign.Start)
            }, (p: EventPlan) => p.id)
          }.padding({ left: 12, right: 12, bottom: 28 })
        }.layoutWeight(1)
      } else {
        Scroll() {
          Column({ space: 10 }) {
            ForEach(this.racePlans(), (p: EventPlan) => {
              Row({ space: 10 }) {
                Text('🏅').fontSize(20)
                Column({ space: 2 }) {
                  Text(p.name).fontSize(14).fontWeight(FontWeight.Bold).fontColor(this.c.ink)
                  Text(fmtDateCn(p.date)).fontSize(11).fontColor(this.c.sub)
                }.layoutWeight(1).alignItems(HorizontalAlign.Start)
              }.padding(12).backgroundColor(this.c.card).borderRadius(14).width('100%')
            }, (p: EventPlan) => p.id)
            Button('＋新增赛事').width('100%').height(40).backgroundColor(this.c.primary)
              .fontColor('#FFFFFF').onClick(() => {
                this.editing = undefined;
                this.fName = '';
                this.fDate = new Date().toISOString().slice(0, 10);
                this.showForm = true;
              })
          }.padding({ left: 12, right: 12, bottom: 28 })
        }.layoutWeight(1)
      }

      // 计划编辑弹层
      if (this.showForm) {
        Column() {
          Scroll() {
            Column({ space: 12 }) {
              Text(this.editing !== undefined ? '编辑训练计划' : (this.tabIdx === 1 ? '新增赛事' : '新增训练计划'))
                .fontSize(17).fontWeight(FontWeight.Bold).fontColor(this.c.ink)
              TextInput({ placeholder: '名称', text: this.fName }).height(44)
                .backgroundColor(this.c.bg).borderRadius(10).onChange((v: string) => { this.fName = v; })
              TextInput({ placeholder: '日期 YYYY-MM-DD', text: this.fDate }).height(44)
                .backgroundColor(this.c.bg).borderRadius(10).onChange((v: string) => { this.fDate = v; })
              if (this.tabIdx === 0) {
                TextInput({ placeholder: '时间 HH:MM', text: this.fTime }).height(44)
                  .backgroundColor(this.c.bg).borderRadius(10).onChange((v: string) => { this.fTime = v; })
                TextInput({ placeholder: '运动类型（Run/Ride…）', text: this.fType }).height(44)
                  .backgroundColor(this.c.bg).borderRadius(10).onChange((v: string) => { this.fType = v; })
                TextInput({ placeholder: '训练详情（三段式）', text: this.fDesc }).height(180)
                  .backgroundColor(this.c.bg).borderRadius(10)
                  .onChange((v: string) => { this.fDesc = v; })
              }
              Row({ space: 10 }) {
                if (this.editing !== undefined && this.tabIdx === 0) {
                  Button('删除').layoutWeight(1).backgroundColor('#E11D48').fontColor('#FFFFFF')
                    .onClick(() => { this.confirmDel = true; })
                }
                Button('取消').layoutWeight(1).backgroundColor(this.c.primarySoft).fontColor(this.c.primary)
                  .onClick(() => { this.showForm = false; })
                Button('保存').layoutWeight(1).backgroundColor(this.c.primary).fontColor('#FFFFFF')
                  .onClick(() => { void (this.tabIdx === 1 ? this.addRace() : this.savePlan()); })
              }.width('100%')
            }.padding(16)
          }
        }
        .width('100%').height('100%').backgroundColor('#CC000000')
        .justifyContent(FlexAlign.Center)
        .padding(20)
        .onClick(() => { this.showForm = false; })
      }

      // 一键排课弹层
      if (this.showGen) {
        Column({ space: 12 }) {
          Text('✨ 一键生成排课').fontSize(17).fontWeight(FontWeight.Bold).fontColor(this.c.ink)
          TextInput({ placeholder: '目标赛事/目标', text: this.gGoal }).height(44)
            .backgroundColor(this.c.bg).borderRadius(10).onChange((v: string) => { this.gGoal = v; })
          TextInput({ placeholder: '比赛日期 YYYY-MM-DD', text: this.gRaceDate }).height(44)
            .backgroundColor(this.c.bg).borderRadius(10).onChange((v: string) => { this.gRaceDate = v; })
          Row({ space: 8 }) {
            Text('每周课数：' + String(this.gFreq)).fontSize(13).fontColor(this.c.ink)
            Button('−').width(36).height(30).backgroundColor(this.c.primarySoft)
              .onClick(() => { if (this.gFreq > 2) { this.gFreq--; } })
            Button('＋').width(36).height(30).backgroundColor(this.c.primarySoft)
              .onClick(() => { if (this.gFreq < 7) { this.gFreq++; } })
          }
          Row({ space: 10 }) {
            Button('取消').layoutWeight(1).backgroundColor(this.c.primarySoft).fontColor(this.c.primary)
              .onClick(() => { this.showGen = false; })
            Button('生成课表').layoutWeight(1).backgroundColor(this.c.primary).fontColor('#FFFFFF')
              .onClick(() => { void this.generatePlan(); })
          }.width('100%')
        }.padding(20).backgroundColor(this.c.card).borderRadius(18).width('86%')
      }

      ConfirmSheet({
        visible: $confirmDel, c: this.c, title: '删除这条训练计划？',
        message: '删除后不可恢复', danger: true,
        onConfirm: () => { void this.delPlan(); }
      })
    }
    .width('100%')
    .height('100%')
    .backgroundColor(this.c.bg)
  }
}
