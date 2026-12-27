import { PaletteColors } from '../common/Constants';
import { fmtKm, fmtNum, fmtDurHm, fmtPace, fmtDateCn } from '../common/Format';
import { JsonObj, getStr, getNum, getBool, getArr, getObj } from '../common/JsonUtil';
import { DataRepository } from '../data/DataRepository';
import { ApiClient } from '../data/ApiClient';
import { ImageService } from '../data/ImageService';
import { SectionTitle, KpiCell, StateBox, AuthImage, TagChip, ConfirmSheet } from '../components/CommonComponents';
import { AiCard } from '../components/AiCard';

/** 我的装备：卡片列表、图片上传、增删改、寿命、关联运动、PB、退役照、双向同步 */
@Component
export struct GearView {
  @Prop c: PaletteColors;
  @Watch('onVersion')
  @Prop version: number = 0;
  onReload: () => void = () => {};

  @State gears: Array<JsonObj> = [];
  @State loaded: boolean = false;
  @State filter: string = '全部';
  @State selected: JsonObj | undefined = undefined;
  @State showForm: boolean = false;
  @State confirmDel: boolean = false;
  @State toast: string = '';
  @State fId: string = '';
  @State fName: string = '';
  @State fAlias: string = '';
  @State fType: string = '跑鞋';
  @State fPurchased: string = '';
  @State fLifeKm: string = '';
  @State fNotes: string = '';

  aboutToAppear(): void {
    this.onVersion();
  }

  private onVersion(): void {
    this.loaded = false;
    void this.load();
  }

  private async load(): Promise<void> {
    try {
      this.gears = await DataRepository.getInstance().loadGears();
    } catch (e) {
      this.toast = e instanceof Error ? e.message : '加载失败';
    }
    this.loaded = true;
  }

  private selectedObj(): JsonObj {
    return this.selected === undefined ? ({} as JsonObj) : (this.selected as JsonObj);
  }

  private visibleGears(): Array<JsonObj> {
    if (this.filter === '全部') {
      return this.gears;
    }
    if (this.filter === '在用') {
      return this.gears.filter((g: JsonObj) => !getBool(g, 'retired'));
    }
    if (this.filter === '已退役') {
      return this.gears.filter((g: JsonObj) => getBool(g, 'retired'));
    }
    return this.gears;
  }

  private openNew(): void {
    this.fId = '';
    this.fName = '';
    this.fAlias = '';
    this.fType = '跑鞋';
    this.fPurchased = '';
    this.fLifeKm = '';
    this.fNotes = '';
    this.showForm = true;
  }

  private openEdit(g: JsonObj): void {
    this.fId = getStr(g, 'id');
    this.fName = getStr(g, 'name');
    this.fAlias = getStr(g, 'alias');
    this.fType = getStr(g, 'type');
    this.fPurchased = getStr(g, 'purchased');
    this.fLifeKm = getNum(g, 'life_km') > 0 ? String(getNum(g, 'life_km')) : '';
    this.fNotes = getStr(g, 'notes');
    this.showForm = true;
  }

  private async save(): Promise<void> {
    if (this.fName.trim().length === 0) {
      this.toast = '请填写装备名称';
      return;
    }
    const body: JsonObj = {
      'id': this.fId, 'name': this.fName.trim(), 'alias': this.fAlias.trim(),
      'type': this.fType, 'purchased': this.fPurchased,
      'life_km': this.fLifeKm.length > 0 ? Number(this.fLifeKm) : 0,
      'notes': this.fNotes
    };
    try {
      if (this.fId.length > 0) {
        await ApiClient.getInstance().post('/api/gear/update', body);
      } else {
        await ApiClient.getInstance().post('/api/gear/create', body);
      }
      this.showForm = false;
      this.toast = '已保存';
      await this.load();
      this.onReload();
    } catch (e) {
      this.toast = e instanceof Error ? e.message : '保存失败';
    }
  }

  private async del(): Promise<void> {
    try {
      await ApiClient.getInstance().post('/api/gear/delete', { 'id': this.fId });
      this.showForm = false;
      this.selected = undefined;
      this.toast = '已删除';
      await this.load();
      this.onReload();
    } catch (e) {
      this.toast = e instanceof Error ? e.message : '删除失败';
    }
  }

  private async uploadImage(gid: string): Promise<void> {
    try {
      const ok: boolean = await ImageService.uploadGearImage(gid);
      this.toast = ok ? '图片已上传到服务器' : '已取消';
      await this.load();
    } catch (e) {
      this.toast = e instanceof Error ? e.message : '上传失败';
    }
  }

  private async syncGear(scope: string): Promise<void> {
    try {
      const path: string = scope === 'to' ? '/api/gear/sync-to-site' : '/api/gear/sync-from-site';
      await ApiClient.getInstance().post(path);
      this.toast = '装备同步完成';
      await this.load();
      this.onReload();
    } catch (e) {
      this.toast = e instanceof Error ? e.message : '同步失败';
    }
  }

  build() {
    Column() {
      Row({ space: 8 }) {
        SectionTitle({ c: this.c, title: '我的装备', sub: '共 ' + String(this.gears.length) + ' 件' })
        Blank()
        Text('＋').fontSize(22).fontColor(this.c.primary)
          .onClick(() => { this.openNew(); })
      }.width('100%').padding({ left: 14, right: 14, top: 10 })

      Row({ space: 8 }) {
        ForEach(['全部', '在用', '已退役'], (t: string) => {
          Text(t).fontSize(12)
            .fontColor(this.filter === t ? this.c.card : this.c.primary)
            .backgroundColor(this.filter === t ? this.c.primary : this.c.primarySoft)
            .padding({ left: 10, right: 10, top: 5, bottom: 5 }).borderRadius(99)
            .onClick(() => { this.filter = t; })
        }, (t: string) => t)
        Blank()
        Text('↕ 同步').fontSize(12).fontColor(this.c.primary)
          .onClick(() => { void this.syncGear('from'); })
      }.width('100%').padding({ left: 14, right: 14, bottom: 8 })

      if (this.toast.length > 0) {
        Text(this.toast).fontSize(12).fontColor(this.c.card).backgroundColor(this.c.primary)
          .padding({ left: 10, right: 10, top: 5, bottom: 5 }).borderRadius(8)
          .margin({ left: 14, right: 14, bottom: 8 }).onClick(() => { this.toast = ''; })
      }

      if (!this.loaded) {
        StateBox({ c: this.c, text: '正在加载装备…', loading: true })
      } else {
        Scroll() {
          Column({ space: 12 }) {
            ForEach(this.visibleGears(), (g: JsonObj) => {
              Column({ space: 8 }) {
                Row({ space: 12 }) {
                  AuthImage({
                    c: this.c,
                    path: getBool(g, 'has_image') ? '/api/gear/image/' + encodeURIComponent(getStr(g, 'id')) : '',
                    imgWidth: 64, imgHeight: 64, radius: 12
                  })
                  Column({ space: 4 }) {
                    Text(getStr(g, 'alias') || getStr(g, 'name')).fontSize(15)
                      .fontWeight(FontWeight.Bold).fontColor(this.c.ink).maxLines(1)
                    Row({ space: 6 }) {
                      TagChip({ c: this.c, text: getStr(g, 'type') })
                      if (getBool(g, 'retired')) {
                        TagChip({ c: this.c, text: '已退役' })
                      }
                    }
                    Text(fmtKm(getNum(g, 'km')) + ' km · ' + fmtNum(getNum(g, 'session_count')) + ' 次')
                      .fontSize(11).fontColor(this.c.sub)
                  }.layoutWeight(1).alignItems(HorizontalAlign.Start)
                  Column({ space: 4 }) {
                    Text('📷').fontSize(18).fontColor(this.c.primary)
                      .onClick(() => { void this.uploadImage(getStr(g, 'id')); })
                    Text('✏️').fontSize(16).onClick(() => { this.openEdit(g); })
                  }
                }.width('100%')
                if (getNum(g, 'life_km') > 0) {
                  Row() {
                    Text('寿命 ' + fmtNum(getNum(g, 'life_pct')) + '% · 剩余 ' + fmtKm(getNum(g, 'life_left')) + ' km')
                      .fontSize(11).fontColor(this.c.sub)
                  }
                }
                if (getStr(g, 'pb_metric').length > 0) {
                  Text('PB：' + getStr(g, 'pb_metric')).fontSize(12).fontColor(this.c.primary)
                }
                Text('查看详情 ›').fontSize(12).fontColor(this.c.primary).alignSelf(ItemAlign.End)
                  .onClick(() => { this.selected = g; })
              }
              .padding(12).backgroundColor(this.c.card).borderRadius(16)
              .alignItems(HorizontalAlign.Start)
            }, (g: JsonObj) => getStr(g, 'id'))
            AiCard({ c: this.c, title: '装备 AI 画像', endpoint: '/api/ai/gear', body: {} as JsonObj })
          }.padding({ left: 12, right: 12, bottom: 28 })
        }.layoutWeight(1)
      }

      // 装备详情弹层
      if (this.selected !== undefined) {
        Column() {
          Scroll() {
            Column({ space: 10 }) {
              Text(getStr(this.selectedObj(), 'name')).fontSize(18).fontWeight(FontWeight.Bold).fontColor(this.c.ink)
              Row({ space: 8 }) {
                KpiCell({ c: this.c, label: '总距离', value: fmtKm(getNum(this.selectedObj(), 'km')), unit: 'km' })
                KpiCell({ c: this.c, label: '使用时数', value: fmtDurHm(getNum(this.selectedObj(), 'hours') * 3600) })
                KpiCell({ c: this.c, label: '次数', value: fmtNum(getNum(this.selectedObj(), 'session_count')) })
              }.width('100%')
              if (getStr(this.selectedObj(), 'purchased').length > 0) {
                Text('购入：' + fmtDateCn(getStr(this.selectedObj(), 'purchased')) + ' · 服役 ' + fmtNum(getNum(this.selectedObj(), 'days')) + ' 天')
                  .fontSize(12).fontColor(this.c.sub)
              }
              if (getNum(this.selectedObj(), 'fastest_pace') > 0) {
                Text('最快配速：' + fmtPace(getNum(this.selectedObj(), 'fastest_pace')) + '/km（' + fmtKm(getNum(this.selectedObj(), 'fastest_km')) + ' km）')
                  .fontSize(13).fontColor(this.c.primary)
              }
              if (getStr(this.selectedObj(), 'notes').length > 0) {
                Text('备注：' + getStr(this.selectedObj(), 'notes')).fontSize(12).fontColor(this.c.sub)
              }
              Row({ space: 10 }) {
                Button('编辑').layoutWeight(1).backgroundColor(this.c.primarySoft).fontColor(this.c.primary)
                  .onClick(() => { this.openEdit(this.selectedObj()); })
                Button('更换照片').layoutWeight(1).backgroundColor(this.c.primarySoft).fontColor(this.c.primary)
                  .onClick(() => { void this.uploadImage(getStr(this.selectedObj(), 'id')); })
                Button('关闭').layoutWeight(1).backgroundColor(this.c.primary).fontColor('#FFFFFF')
                  .onClick(() => { this.selected = undefined; })
              }.width('100%')
            }.padding(16).backgroundColor(this.c.card).borderRadius(18)
          }
        }.width('100%').height('100%').backgroundColor('#CC000000')
          .justifyContent(FlexAlign.Center).padding(20)
          .onClick(() => { this.selected = undefined; })
      }

      if (this.showForm) {
        Column() {
          Scroll() {
            Column({ space: 10 }) {
              Text(this.fId.length > 0 ? '编辑装备' : '新增装备')
                .fontSize(17).fontWeight(FontWeight.Bold).fontColor(this.c.ink)
              TextInput({ placeholder: '名称', text: this.fName }).height(44)
                .backgroundColor(this.c.bg).borderRadius(10).onChange((v: string) => { this.fName = v; })
              TextInput({ placeholder: '简称/别名', text: this.fAlias }).height(44)
                .backgroundColor(this.c.bg).borderRadius(10).onChange((v: string) => { this.fAlias = v; })
              TextInput({ placeholder: '类型（跑鞋/公路车…）', text: this.fType }).height(44)
                .backgroundColor(this.c.bg).borderRadius(10).onChange((v: string) => { this.fType = v; })
              TextInput({ placeholder: '购入日期 YYYY-MM-DD', text: this.fPurchased }).height(44)
                .backgroundColor(this.c.bg).borderRadius(10).onChange((v: string) => { this.fPurchased = v; })
              TextInput({ placeholder: '寿命上限 km（0=不限）', text: this.fLifeKm }).height(44)
                .backgroundColor(this.c.bg).borderRadius(10).onChange((v: string) => { this.fLifeKm = v; })
              TextInput({ placeholder: '备注', text: this.fNotes }).height(70)
                .backgroundColor(this.c.bg).borderRadius(10).onChange((v: string) => { this.fNotes = v; })
              Row({ space: 10 }) {
                if (this.fId.length > 0) {
                  Button('删除').layoutWeight(1).backgroundColor('#E11D48').fontColor('#FFFFFF')
                    .onClick(() => { this.confirmDel = true; })
                }
                Button('取消').layoutWeight(1).backgroundColor(this.c.primarySoft).fontColor(this.c.primary)
                  .onClick(() => { this.showForm = false; })
                Button('保存').layoutWeight(1).backgroundColor(this.c.primary).fontColor('#FFFFFF')
                  .onClick(() => { void this.save(); })
              }.width('100%')
            }.padding(16)
          }
        }.width('100%').height('100%').backgroundColor('#CC000000')
          .justifyContent(FlexAlign.Center).padding(20)
          .onClick(() => { this.showForm = false; })
      }

      ConfirmSheet({
        visible: $confirmDel, c: this.c, title: '删除这件装备？',
        message: '删除后不可恢复', danger: true,
        onConfirm: () => { void this.del(); }
      })
    }
    .width('100%').height('100%').backgroundColor(this.c.bg)
  }
}
