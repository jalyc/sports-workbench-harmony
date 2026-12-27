import { PaletteColors, SPORT_ICON } from '../common/Constants';
import { fmtNum, fmtKm, fmtDurHm, fmtDateCn } from '../common/Format';
import { JsonObj, getStr, getNum, getBool, getArr, getObj, getStrArr } from '../common/JsonUtil';
import { allViewGear, GearViewResult } from '../common/GearRules';
import { ApiClient } from '../data/ApiClient';
import { ImageService } from '../data/ImageService';
import { DataRepository } from '../data/DataRepository';
import { SectionTitle, StateBox, AuthImage, TagChip, ConfirmSheet } from '../components/CommonComponents';

/** 我的装备：装备归属管理、类型筛选、装备卡全功能、新增/修改、简称/寿命、退役/纪念照、同步、详情与 AI 画像 */
interface GearCardParams {
  g: JsonObj;
  idx: number;
}

@Component
export struct GearView {
  @Prop c: PaletteColors;
  @Watch('onVersion')
  @Prop version: number = 0;
  onReload: () => void = () => {};
  onOpenActivity: (id: string) => void = () => {};

  @State gears: Array<JsonObj> = [];
  @State runs: Array<JsonObj> = [];
  @State assignTypes: Array<JsonObj> = [];
  @State loaded: boolean = false;
  @State toast: string = '';
  @State filterType: string = 'ALL';
  @State assignSport: string = 'ALL';
  @State assignShowAll: boolean = false;
  @State expandedId: string = '';
  @State imgTick: number = 0;

  @State showForm: boolean = false;
  @State editingId: string = '';
  @State fName: string = '';
  @State fType: string = 'Shoes';
  @State fPurchased: string = '';
  @State fNotes: string = '';
  @State fSports: Array<string> = [];
  @State saving: boolean = false;

  @State showAlias: boolean = false;
  @State aliasId: string = '';
  @State aliasVal: string = '';

  @State showLife: boolean = false;
  @State lifeId: string = '';
  @State lifeVal: string = '';

  @State confirmRetire: boolean = false;
  @State retireTargetId: string = '';
  @State retireTargetName: string = '';
  @State retireTo: boolean = false;

  @State showDel: boolean = false;
  @State delId: string = '';
  @State delName: string = '';
  @State delInput: string = '';

  @State detail: JsonObj | undefined = undefined;
  @State bigPath: string = '';
  @State aiText: string = '';
  @State aiLoading: boolean = false;

  aboutToAppear(): void {
    this.onVersion();
  }

  private onVersion(): void {
    this.loaded = false;
    void this.load();
  }

  private async load(): Promise<void> {
    try {
      const r: JsonObj = await ApiClient.getInstance().get('/api/gear');
      this.gears = getArr(r, 'gear');
      this.runs = getArr(r, 'runs');
      this.assignTypes = getArr(r, 'assign_types');
      this.imgTick++;
    } catch (e) {
      this.toast = e instanceof Error ? e.message : '装备加载失败';
    }
    this.loaded = true;
  }

  private typeLabel(t: string): string {
    if (t === 'Shoes') {
      return '跑鞋';
    }
    if (t === 'Bike') {
      return '自行车';
    }
    if (t === 'Wetsuit') {
      return '泳衣';
    }
    return '其他装备';
  }

  private typeIcon(t: string): string {
    if (t === 'Shoes') {
      return '👟';
    }
    if (t === 'Bike') {
      return '🚴';
    }
    if (t === 'Wetsuit') {
      return '🏊';
    }
    return '🎒';
  }

  private gearName(g: JsonObj): string {
    return getStr(g, 'name', '未指定装备');
  }

  private gearLabel(g: JsonObj): string {
    const a: string = getStr(g, 'alias');
    return a.length > 0 ? a : this.gearName(g);
  }

  private metricName(m: string): string {
    if (m === 'pace') {
      return '配速';
    }
    if (m === 'speed') {
      return '速度';
    }
    if (m === 'km') {
      return '距离';
    }
    if (m === 'min') {
      return '时长';
    }
    if (m === 'tss') {
      return '负荷';
    }
    if (m === 'elev') {
      return '爬升';
    }
    return m;
  }

  private normType(t: string): string {
    return (t === 'VirtualRun' || t === 'TrailRun') ? 'Run' : t;
  }

  private fitType(g: JsonObj, type: string): boolean {
    const sports: Array<string> = getStrArr(g, 'sports');
    if (sports.length === 0) {
      return true;
    }
    const k: string = this.normType(type);
    return sports.indexOf(type) >= 0 || sports.indexOf(k) >= 0;
  }

  private fitGears(run: JsonObj): Array<JsonObj> {
    const type: string = getStr(run, 'type');
    return this.gears.filter((g: JsonObj) => this.fitType(g, type));
  }

  private visibleRuns(): Array<JsonObj> {
    const out: Array<JsonObj> = this.assignSport === 'ALL'
      ? this.runs
      : this.runs.filter((r: JsonObj) => {
        const t: string = getStr(r, 'type');
        const k: string = this.normType(t);
        return t === this.assignSport || k === this.assignSport;
      });
    return this.assignShowAll ? out : out.slice(0, 15);
  }

  private typeCount(k: string): number {
    if (k === 'ALL') {
      return this.gears.length;
    }
    return this.gears.filter((g: JsonObj) => this.gearTypeKey(g) === k).length;
  }

  private gearTypeKey(g: JsonObj): string {
    const t: string = getStr(g, 'type', 'Shoes');
    if (t === 'Shoes' || t === 'Bike' || t === 'Wetsuit') {
      return t;
    }
    return 'Equipment';
  }

  private filteredGears(): Array<JsonObj> {
    if (this.filterType === 'ALL') {
      const vr: GearViewResult = allViewGear(this.gears, DataRepository.getInstance().getUiConfig());
      return vr.items;
    }
    return this.gears.filter((g: JsonObj) => this.gearTypeKey(g) === this.filterType);
  }

  /** 全部类型视图：scope=all 时按 gear_all_order 排序为纯数字序号；scope=某类型时保留名次徽章 */
  private plainRankNow(): boolean {
    if (this.filterType !== 'ALL') {
      return false;
    }
    const vr: GearViewResult = allViewGear(this.gears, DataRepository.getInstance().getUiConfig());
    return vr.plainRank;
  }

  private rankText(idx: number): string {
    if (this.plainRankNow()) {
      return String(idx + 1);
    }
    if (idx === 0) {
      return '🥇';
    }
    if (idx === 1) {
      return '🥈';
    }
    if (idx === 2) {
      return '🥉';
    }
    return String(idx + 1);
  }

  private pbLine(g: JsonObj): string {
    const v: string = getStr(g, 'fastest_pace', '--');
    if (v.length === 0 || v === '--') {
      return '暂无 PB 记录';
    }
    const metric: string = this.metricName(getStr(g, 'pb_metric', 'pace'));
    const km: number = getNum(g, 'fastest_km');
    return 'PB ' + metric + ' ' + v + (km > 0 ? ' · ' + fmtNum(km, 2) + ' km' : '');
  }

  private sportStats(g: JsonObj): Array<JsonObj> {
    return getArr(g, 'sport_stats');
  }

  private gearImgPath(g: JsonObj, suffix: string): string {
    return '/api/gear/image/' + encodeURIComponent(getStr(g, 'id')) + suffix;
  }

  private tickSuffix(): string {
    return '?t=' + String(this.imgTick);
  }

  private gearSessions(g: JsonObj): Array<JsonObj> {
    return getArr(g, 'sessions');
  }

  private gearAlert(g: JsonObj): boolean {
    const th: number = getNum(DataRepository.getInstance().getUiConfig(), 'gear_alert_km');
    return th > 0 && getNum(g, 'km') >= th;
  }

  private alertKm(): number {
    return getNum(DataRepository.getInstance().getUiConfig(), 'gear_alert_km');
  }

  private assignOptions(run: JsonObj): Array<SelectOption> {
    const out: Array<SelectOption> = [{ value: '— 未指定 —' }];
    const fit: Array<JsonObj> = this.fitGears(run);
    for (let i = 0; i < fit.length; i++) {
      out.push({ value: this.gearLabel(fit[i]) + '|' + getStr(fit[i], 'id') });
    }
    return out;
  }

  private assignCurrent(run: JsonObj): string {
    const cur: string = getStr(run, 'gear_id');
    if (cur.length === 0) {
      return '— 未指定 —';
    }
    const hit: JsonObj | undefined = this.gears.find((g: JsonObj) => getStr(g, 'id') === cur);
    return hit === undefined ? '— 未指定 —' : (this.gearLabel(hit) + '|' + cur);
  }

  private async onAssign(run: JsonObj, val: string): Promise<void> {
    const idx: number = val.lastIndexOf('|');
    const gid: string = idx >= 0 ? val.slice(idx + 1) : '';
    if (gid.length === 0) {
      this.toast = 'intervals.icu 不支持清除装备，请选择另一件装备更换';
      return;
    }
    try {
      await ApiClient.getInstance().post('/api/gear/assign', {
        'activity_id': getStr(run, 'id'), 'gear_id': gid
      });
      this.toast = '已回传 intervals.icu';
      await this.load();
      this.onReload();
    } catch (e) {
      this.toast = '保存失败：' + (e instanceof Error ? e.message : String(e));
    }
  }

  private openNew(): void {
    this.editingId = '';
    this.fName = '';
    this.fType = 'Shoes';
    this.fPurchased = '';
    this.fNotes = '';
    this.fSports = [];
    this.showForm = true;
  }

  private openEdit(g: JsonObj): void {
    this.editingId = getStr(g, 'id');
    this.fName = getStr(g, 'name');
    this.fType = this.gearTypeKey(g);
    this.fPurchased = getStr(g, 'purchased');
    this.fNotes = getStr(g, 'notes');
    this.fSports = getStrArr(g, 'sports').slice();
    this.showForm = true;
  }

  private toggleSport(k: string): void {
    if (this.fSports.indexOf(k) >= 0) {
      this.fSports = this.fSports.filter((x: string) => x !== k);
    } else {
      this.fSports = this.fSports.concat([k]);
    }
  }

  private sportOptions(): Array<JsonObj> {
    const list: Array<JsonObj> = getArr(DataRepository.getInstance().getRaw(), 'sport_list');
    return list.filter((s: JsonObj) => getStr(s, 'key') !== 'ALL');
  }

  private async saveForm(): Promise<void> {
    if (this.fName.trim().length === 0) {
      this.toast = '请填写装备名称';
      return;
    }
    this.saving = true;
    try {
      let gid: string = this.editingId;
      if (this.editingId.length > 0) {
        await ApiClient.getInstance().post('/api/gear/update', {
          'id': this.editingId, 'name': this.fName.trim(), 'type': this.fType,
          'purchased': this.fPurchased.trim(), 'notes': this.fNotes.trim()
        });
      } else {
        const r: JsonObj = await ApiClient.getInstance().post('/api/gear/create', {
          'name': this.fName.trim(), 'type': this.fType,
          'purchased': this.fPurchased.trim(), 'notes': this.fNotes.trim()
        });
        gid = getStr(r, 'id');
      }
      if (gid.length > 0) {
        try {
          await ApiClient.getInstance().post('/api/gear/sports', { 'id': gid, 'sports': this.fSports });
        } catch (e) {
        }
      }
      this.showForm = false;
      this.toast = this.editingId.length > 0 ? '✅ 装备已修改并同步到网站' : '✅ 装备已新增并写入 intervals.icu';
      await this.load();
      this.onReload();
    } catch (e) {
      this.toast = '保存失败：' + (e instanceof Error ? e.message : String(e));
    }
    this.saving = false;
  }

  private askRetire(g: JsonObj): void {
    this.retireTargetId = getStr(g, 'id');
    this.retireTargetName = this.gearName(g);
    this.retireTo = !getBool(g, 'retired');
    this.confirmRetire = true;
  }

  private async doRetire(): Promise<void> {
    try {
      await ApiClient.getInstance().post('/api/gear/retire', {
        'id': this.retireTargetId, 'retired': this.retireTo
      });
      this.toast = this.retireTo ? '✅ 已标记退役并同步 intervals.icu' : '✅ 已恢复为使用中';
      await this.load();
      this.onReload();
    } catch (e) {
      this.toast = e instanceof Error ? e.message : '操作失败';
    }
  }

  private askDelete(g: JsonObj): void {
    this.delId = getStr(g, 'id');
    this.delName = this.gearName(g);
    this.delInput = '';
    this.showDel = true;
  }

  private async doDelete(): Promise<void> {
    if (this.delInput.trim() !== this.delName.trim()) {
      this.toast = '输入名称不匹配，已取消删除';
      this.showDel = false;
      return;
    }
    try {
      await ApiClient.getInstance().post('/api/gear/delete', { 'id': this.delId });
      this.showDel = false;
      this.detail = undefined;
      this.toast = '✅ 装备已删除并同步到网站';
      await this.load();
      this.onReload();
    } catch (e) {
      this.toast = e instanceof Error ? e.message : '删除失败';
    }
  }

  private async uploadImage(g: JsonObj): Promise<void> {
    try {
      const ok: boolean = await ImageService.uploadGearImage(getStr(g, 'id'));
      if (ok) {
        this.toast = '✅ 装备图片已上传';
        await this.load();
      }
    } catch (e) {
      this.toast = e instanceof Error ? e.message : '上传失败';
    }
  }

  private async deleteImage(g: JsonObj): Promise<void> {
    try {
      await ApiClient.getInstance().del('/api/gear/image/' + encodeURIComponent(getStr(g, 'id')));
      this.toast = '装备图片已删除';
      this.imgTick++;
      await this.load();
    } catch (e) {
      this.toast = e instanceof Error ? e.message : '删除失败';
    }
  }

  private async uploadRetire(g: JsonObj, idx: number): Promise<void> {
    try {
      const ok: boolean = await ImageService.uploadGearRetireImage(getStr(g, 'id'), idx);
      if (ok) {
        this.toast = '✅ 退役纪念照已上传';
        await this.load();
      }
    } catch (e) {
      this.toast = e instanceof Error ? e.message : '上传失败';
    }
  }

  private async deleteRetire(g: JsonObj, idx: number): Promise<void> {
    try {
      await ApiClient.getInstance().del('/api/gear/retire-image/' + encodeURIComponent(getStr(g, 'id')) + '/' + String(idx));
      this.toast = '纪念照已删除';
      await this.load();
    } catch (e) {
      this.toast = e instanceof Error ? e.message : '删除失败';
    }
  }

  private openAlias(g: JsonObj): void {
    this.aliasId = getStr(g, 'id');
    this.aliasVal = getStr(g, 'alias');
    this.showAlias = true;
  }

  private async saveAlias(): Promise<void> {
    try {
      await ApiClient.getInstance().post('/api/gear/alias', {
        'id': this.aliasId, 'alias': this.aliasVal.trim()
      });
      this.showAlias = false;
      this.toast = '简称已保存';
      await this.load();
    } catch (e) {
      this.toast = e instanceof Error ? e.message : '保存失败';
    }
  }

  private openLife(g: JsonObj): void {
    this.lifeId = getStr(g, 'id');
    this.lifeVal = String(getNum(g, 'life_km'));
    this.showLife = true;
  }

  private async saveLife(): Promise<void> {
    const km: number = Number(this.lifeVal);
    if (!Number.isFinite(km) || km <= 0) {
      this.toast = '请输入大于 0 的寿命公里数';
      return;
    }
    try {
      await ApiClient.getInstance().post('/api/gear/life', { 'id': this.lifeId, 'km': km });
      this.showLife = false;
      this.toast = '寿命阈值已保存';
      await this.load();
    } catch (e) {
      this.toast = e instanceof Error ? e.message : '保存失败';
    }
  }

  private async syncGear(toSite: boolean): Promise<void> {
    try {
      if (toSite) {
        const r: JsonObj = await ApiClient.getInstance().post('/api/gear/sync-to-site');
        const failed: Array<string> = getStrArr(r, 'failed');
        this.toast = '✅ 已写回 ' + String(getNum(r, 'synced')) + '/' + String(getNum(r, 'total')) + ' 件装备' +
          (failed.length > 0 ? ' · 失败：' + failed.join('、') : '');
      } else {
        const r: JsonObj = await ApiClient.getInstance().post('/api/gear/sync-from-site');
        this.toast = '✅ 已从网站同步 ' + String(getNum(r, 'total')) + ' 件装备（本地图片/简称/寿命已保留）';
      }
      await this.load();
      this.onReload();
    } catch (e) {
      this.toast = e instanceof Error ? e.message : '同步失败';
    }
  }

  private async loadAiGear(): Promise<void> {
    const g: JsonObj | undefined = this.detail;
    if (g === undefined || this.aiLoading) {
      return;
    }
    this.aiLoading = true;
    this.aiText = '正在生成装备画像…';
    try {
      const r: JsonObj = await ApiClient.getInstance().post('/api/ai/gear', {
        'gear': g, 'sessions': getArr(g, 'sessions'), 'force': false
      });
      if (!getBool(r, 'ok')) {
        this.aiText = getStr(r, 'error', 'AI 暂不可用');
      } else {
        const ins: JsonObj = getObj(r, 'insight');
        const lines: Array<string> = [];
        const head: string = getStr(ins, 'headline');
        if (head.length > 0) {
          lines.push('【' + head + '】');
        }
        const role: string = getStr(ins, 'role');
        if (role.length > 0) {
          lines.push('定位：' + role);
        }
        const st: Array<string> = getStrArr(ins, 'strengths');
        if (st.length > 0) {
          lines.push('优势：' + st.join('；'));
        }
        const wear: string = getStr(ins, 'wear');
        if (wear.length > 0) {
          lines.push('磨损：' + wear);
        }
        const sug: string = getStr(ins, 'suggestion');
        if (sug.length > 0) {
          lines.push('建议：' + sug);
        }
        this.aiText = lines.length > 0 ? lines.join('\n') : '暂无画像内容';
      }
    } catch (e) {
      this.aiText = e instanceof Error ? e.message : '生成失败';
    }
    this.aiLoading = false;
  }

  @Builder
  GearCard(p: GearCardParams) {
    Column({ space: 8 }) {
      // 顶部：图片 + 名称/类型 + 操作
      Row({ space: 10 }) {
        Stack({ alignContent: Alignment.BottomEnd }) {
          if (getBool(p.g, 'has_image')) {
            AuthImage({
              c: this.c,
              path: this.gearImgPath(p.g, this.tickSuffix()),
              imgWidth: 68, imgHeight: 68, radius: 12
            })
          } else {
            Column() {
              Text(this.typeIcon(getStr(p.g, 'type'))).fontSize(32)
            }
            .width(68).height(68).backgroundColor(this.c.primarySoft).borderRadius(12)
            .justifyContent(FlexAlign.Center)
            .onClick(() => { void this.uploadImage(p.g); })
          }
          Text('📷').fontSize(13).backgroundColor('#CC000000').fontColor('#FFFFFF')
            .padding({ left: 4, right: 4, top: 1, bottom: 1 }).borderRadius(6)
            .onClick(() => { void this.uploadImage(p.g); })
        }
        Column({ space: 3 }) {
          Row({ space: 5 }) {
            Text(this.gearName(p.g)).fontSize(14).fontWeight(FontWeight.Bold).fontColor(this.c.ink)
              .maxLines(1).textOverflow({ overflow: TextOverflow.Ellipsis }).layoutWeight(1)
            Text(this.rankText(idx)).fontSize(12).fontColor(this.c.primary).fontWeight(FontWeight.Bold)
          }.width('100%')
          Text((getBool(p.g, 'retired') ? ('退役 ' + getStr(p.g, 'retired_date', '--') + ' · ') : '') +
            ('始于 ' + (getStr(p.g, 'purchased').length > 0 ? fmtDateCn(getStr(p.g, 'purchased')) : '--')) +
            (getStr(p.g, 'notes').length > 0 ? (' · ' + getStr(p.g, 'notes')) : ''))
            .fontSize(10).fontColor(this.c.ink3).maxLines(1).textOverflow({ overflow: TextOverflow.Ellipsis })
          Row({ space: 5 }) {
            Text(getStr(p.g, 'alias').length > 0 ? ('🏷 ' + getStr(p.g, 'alias')) : '✎ 简称')
              .fontSize(10).fontColor(this.c.primary).backgroundColor(this.c.primarySoft)
              .padding({ left: 6, right: 6, top: 2, bottom: 2 }).borderRadius(99)
              .onClick(() => { this.openAlias(p.g); })
            if (getStrArr(p.g, 'sports').length === 0) {
              Text('🌐 通用').fontSize(10).fontColor(this.c.ink2).backgroundColor(this.c.card2)
                .padding({ left: 6, right: 6, top: 2, bottom: 2 }).borderRadius(99)
            } else {
              ForEach(getStrArr(p.g, 'sports').slice(0, 2), (k: string) => {
                Text((SPORT_ICON[k] ?? '🏅') + ' ' + k).fontSize(10).fontColor(this.c.ink2)
                  .backgroundColor(this.c.card2).padding({ left: 6, right: 6, top: 2, bottom: 2 }).borderRadius(99)
              }, (k: string) => k)
            }
          }
        }.layoutWeight(1).alignItems(HorizontalAlign.Start)
      }.width('100%')

      // 操作行
      Row({ space: 6 }) {
        Text('✎ 修改').fontSize(11).fontColor(this.c.primary).backgroundColor(this.c.primarySoft)
          .padding({ left: 8, right: 8, top: 4, bottom: 4 }).borderRadius(8)
          .onClick(() => { this.openEdit(p.g); })
        Text((getBool(p.g, 'retired') ? '♻ 恢复' : '🏁 退役')).fontSize(11)
          .fontColor(getBool(p.g, 'retired') ? this.c.green : this.c.orange).backgroundColor(this.c.card2)
          .padding({ left: 8, right: 8, top: 4, bottom: 4 }).borderRadius(8)
          .onClick(() => { this.askRetire(p.g); })
        Text('⏳ 寿命').fontSize(11).fontColor(this.c.ink2).backgroundColor(this.c.card2)
          .padding({ left: 8, right: 8, top: 4, bottom: 4 }).borderRadius(8)
          .onClick(() => { this.openLife(p.g); })
        Blank()
        Text('🗑 删除').fontSize(11).fontColor(this.c.red).backgroundColor(this.c.redSoft)
          .padding({ left: 8, right: 8, top: 4, bottom: 4 }).borderRadius(8)
          .onClick(() => { this.askDelete(p.g); })
      }.width('100%')

      // 4 统计
      Row({ space: 6 }) {
        Column({ space: 1 }) {
          Text(String(getNum(p.g, 'session_count'))).fontSize(15).fontWeight(FontWeight.Bold).fontColor(this.c.ink)
          Text('场次').fontSize(9).fontColor(this.c.ink3)
        }.layoutWeight(1).padding(6).backgroundColor(this.c.card2).borderRadius(8)
        Column({ space: 1 }) {
          Text(String(getNum(p.g, 'race_count'))).fontSize(15).fontWeight(FontWeight.Bold).fontColor(this.c.ink)
          Text('赛事').fontSize(9).fontColor(this.c.ink3)
        }.layoutWeight(1).padding(6).backgroundColor(this.c.card2).borderRadius(8)
        Column({ space: 1 }) {
          Text(fmtNum(getNum(p.g, 'km'), 1)).fontSize(15).fontWeight(FontWeight.Bold).fontColor(this.c.ink)
          Text('里程 km').fontSize(9).fontColor(this.c.ink3)
        }.layoutWeight(1).padding(6).backgroundColor(this.c.card2).borderRadius(8)
        Column({ space: 1 }) {
          Text(fmtNum(getNum(p.g, 'hours'), 1)).fontSize(15).fontWeight(FontWeight.Bold).fontColor(this.c.ink)
          Text('时长 h').fontSize(9).fontColor(this.c.ink3)
        }.layoutWeight(1).padding(6).backgroundColor(this.c.card2).borderRadius(8)
      }.width('100%')

      // 寿命条 + PB 行
      Row({ space: 6 }) {
        Text('🏆 ' + this.pbLine(p.g)).fontSize(11).fontWeight(FontWeight.Medium).fontColor(this.c.primary)
          .maxLines(1).textOverflow({ overflow: TextOverflow.Ellipsis }).layoutWeight(1)
        if (getNum(p.g, 'life_pct') > 0) {
          Text('寿命 ' + String(getNum(p.g, 'life_pct')) + '% · 余 ' + fmtNum(getNum(p.g, 'life_left'), 1) + 'km')
            .fontSize(10).fontColor(getNum(p.g, 'life_pct') >= 90 ? this.c.red : this.c.ink3)
        }
      }.width('100%')
      if (this.gearAlert(p.g)) {
        Text('⚠️ 里程已达 ' + fmtNum(getNum(p.g, 'km'), 1) + ' km，超过提醒阈值 ' + String(this.alertKm()) + ' km，请考虑保养/更换')
          .fontSize(10).fontColor(this.c.red).width('100%')
      }
      if (this.sportStats(p.g).length > 0) {
        Column({ space: 3 }) {
          ForEach(this.sportStats(p.g), (st: JsonObj) => {
            Row({ space: 6 }) {
              Text('• ' + getStr(st, 'type')).fontSize(10).fontColor(this.c.ink2).fontWeight(FontWeight.Medium)
              Text(String(getNum(st, 'session_count')) + ' 场 · ' + fmtNum(getNum(st, 'km'), 1) + ' km · 赛 ' +
                String(getNum(st, 'race_count'))).fontSize(10).fontColor(this.c.ink3).layoutWeight(1)
              Text(getStr(st, 'fastest_pace', '--')).fontSize(10).fontWeight(FontWeight.Medium).fontColor(this.c.primary)
            }.width('100%')
          }, (st: JsonObj) => getStr(st, 'type'))
        }.width('100%')
      }

      // 退役纪念照 3 槽
      if (getBool(p.g, 'retired')) {
        Column({ space: 5 }) {
          Text('🎖️ 退役纪念照 ' + String(this.retireCount(p.g)) + '/3')
            .fontSize(11).fontWeight(FontWeight.Medium).fontColor(this.c.ink2)
          Row({ space: 8 }) {
            ForEach([0, 1, 2], (i: number) => {
              Stack({ alignContent: Alignment.TopEnd }) {
                if (this.retireHas(p.g, i)) {
                  AuthImage({
                    c: this.c,
                    path: '/api/gear/retire-image/' + encodeURIComponent(getStr(p.g, 'id')) + '/' + String(i) + this.tickSuffix(),
                    imgWidth: 72, imgHeight: 72, radius: 10
                  })
                  Text('✕').fontSize(10).fontColor('#FFFFFF').backgroundColor('#CC000000')
                    .padding({ left: 4, right: 4, top: 1, bottom: 1 }).borderRadius(8)
                    .onClick(() => { void this.deleteRetire(p.g, i); })
                } else {
                  Column({ space: 2 }) {
                    Text('＋').fontSize(18).fontColor(this.c.primary)
                    Text('上传').fontSize(9).fontColor(this.c.ink3)
                  }
                  .width(72).height(72).backgroundColor(this.c.primarySoft).borderRadius(10)
                  .justifyContent(FlexAlign.Center)
                  .onClick(() => { void this.uploadRetire(p.g, i); })
                }
              }
              .onClick(() => {
                if (this.retireHas(p.g, i)) {
                  this.bigPath = '/api/gear/retire-image/' + encodeURIComponent(getStr(p.g, 'id')) + '/' + String(i) + this.tickSuffix();
                }
              })
            }, (i: number) => 'ri' + String(i))
          }.width('100%')
        }.width('100%').alignItems(HorizontalAlign.Start)
      }

      // 场次折叠
      Row() {
        Text('▾ 累计 ' + String(getNum(p.g, 'session_count')) + ' 场 · ' + fmtNum(getNum(p.g, 'km'), 1) + ' km · 点击展开')
          .fontSize(11).fontColor(this.c.primary).layoutWeight(1)
        Text('详情 ›').fontSize(11).fontColor(this.c.primary)
          .onClick(() => { this.detail = p.g; this.aiText = ''; })
      }.width('100%')
      .onClick(() => {
        this.expandedId = this.expandedId === getStr(p.g, 'id') ? '' : getStr(p.g, 'id');
      })
      if (this.expandedId === getStr(p.g, 'id')) {
        Column({ space: 4 }) {
          if (this.gearSessions(p.g).length === 0) {
            Text('暂无关联活动，intervals.icu 中未给活动指定此装备').fontSize(11).fontColor(this.c.ink3)
          } else {
            ForEach(this.gearSessions(p.g), (s: JsonObj) => {
              Row({ space: 6 }) {
                if (getBool(s, 'is_pb')) {
                  Text('PB').fontSize(9).fontColor('#B45309').backgroundColor('#FEF3C7')
                    .padding({ left: 4, right: 4, top: 1, bottom: 1 }).borderRadius(4)
                }
                Text(getStr(s, 'date').length >= 10 ? getStr(s, 'date').slice(5).replace('-', '/') : getStr(s, 'date'))
                  .fontSize(10).fontColor(this.c.ink3).width(40)
                Text(getStr(s, 'name', '运动')).fontSize(11).fontColor(this.c.ink).layoutWeight(1)
                  .maxLines(1).textOverflow({ overflow: TextOverflow.Ellipsis })
                Text(fmtNum(getNum(s, 'km'), 2) + ' km').fontSize(10).fontColor(this.c.ink2)
                Text(getStr(s, 'pace', '--')).fontSize(10).fontColor(this.c.primary)
              }
              .width('100%').padding({ top: 4, bottom: 4 })
              .border({ width: { bottom: 1 }, color: this.c.line })
              .onClick(() => { this.onOpenActivity(getStr(s, 'id')); })
            }, (s: JsonObj) => getStr(s, 'id'))
          }
        }.width('100%')
      }
    }
    .width('100%')
    .padding(12)
    .backgroundColor(this.c.card)
    .borderRadius(16)
    .border({ width: 1, color: this.c.line })
    .alignItems(HorizontalAlign.Start)
  }

  private retireCount(g: JsonObj): number {
    let n: number = 0;
    for (let i = 0; i < 3; i++) {
      if (this.retireHas(g, i)) {
        n++;
      }
    }
    return n;
  }

  private retireHas(g: JsonObj, i: number): boolean {
    const arr: Array<JsonObj> = getArr(g, 'retire_imgs');
    if (i >= arr.length) {
      return false;
    }
    const v: Object | undefined = arr[i];
    if (typeof v === 'boolean') {
      return v as boolean;
    }
    if (typeof v === 'number') {
      return (v as number) !== 0;
    }
    return false;
  }

  private assignTypeOptions(): Array<SelectOption> {
    const out: Array<SelectOption> = [];
    out.push({ value: 'ALL|全部' });
    for (let i = 0; i < this.assignTypes.length; i++) {
      const t: JsonObj = this.assignTypes[i];
      out.push({ value: getStr(t, 'key') + '|' + getStr(t, 'icon', '🏅') + ' ' + getStr(t, 'label', getStr(t, 'key')) + ' (' + String(getNum(t, 'count')) + ')' });
    }
    return out;
  }

  build() {
    Column() {
      Row({ space: 8 }) {
        SectionTitle({ c: this.c, title: '我的装备', sub: '共 ' + String(this.gears.length) + ' 件' })
        Text('＋ 新增').fontSize(12).fontColor('#FFFFFF').backgroundColor(this.c.primary)
          .padding({ left: 10, right: 10, top: 6, bottom: 6 }).borderRadius(99)
          .onClick(() => { this.openNew(); })
      }.width('100%').padding({ left: 14, right: 14, top: 8 })

      if (this.toast.length > 0) {
        Text(this.toast).fontSize(12).fontColor('#FFFFFF').backgroundColor(this.c.primary)
          .padding({ left: 10, right: 10, top: 6, bottom: 6 }).borderRadius(8)
          .margin({ left: 14, right: 14, bottom: 6 })
          .onClick(() => { this.toast = ''; })
      }

      if (!this.loaded) {
        StateBox({ c: this.c, text: '正在加载装备…', loading: true })
      } else {
        Scroll() {
          Column({ space: 12 }) {
            // 同步工具条
            Row({ space: 8 }) {
              Text('⬆ 同步到网站').fontSize(11).fontColor(this.c.primary).backgroundColor(this.c.primarySoft)
                .padding({ left: 10, right: 10, top: 6, bottom: 6 }).borderRadius(99)
                .onClick(() => { void this.syncGear(true); })
              Text('⬇ 从网站同步').fontSize(11).fontColor(this.c.primary).backgroundColor(this.c.primarySoft)
                .padding({ left: 10, right: 10, top: 6, bottom: 6 }).borderRadius(99)
                .onClick(() => { void this.syncGear(false); })
            }.width('100%')

            // 装备归属管理
            Column({ space: 8 }) {
              Row() {
                Text('装备归属管理').fontSize(14).fontWeight(FontWeight.Bold).fontColor(this.c.ink)
                Blank()
                Select(this.assignTypeOptions())
                  .value(this.assignSport === 'ALL' ? 'ALL|全部' : (this.assignSport + '|' + this.assignSportLabel()))
                  .height(32).fontSize(11).fontColor(this.c.ink).backgroundColor(this.c.card2)
                  .onSelect((idx: number, val: string) => {
                    const p: string = val.indexOf('|');
                    this.assignSport = p > 0 ? val.slice(0, p) : 'ALL';
                    this.assignShowAll = false;
                  })
              }.width('100%')
              Text('为每场活动指定/更换装备，保存即回写 intervals.icu；下拉仅列出适配该运动类型的装备')
                .fontSize(10).fontColor(this.c.ink3)
              if (this.runs.length === 0) {
                Text('暂无运动活动').fontSize(12).fontColor(this.c.ink3)
              } else {
                ForEach(this.visibleRuns(), (run: JsonObj) => {
                  Row({ space: 6 }) {
                    Text(getStr(run, 'date').length >= 10 ? getStr(run, 'date').slice(5).replace('-', '/') : getStr(run, 'date'))
                      .fontSize(10).fontColor(this.c.ink3).width(38)
                    Text((getStr(run, 'type_icon', '🏅')) + ' ' + getStr(run, 'name', '运动'))
                      .fontSize(11).fontColor(this.c.ink).layoutWeight(1).maxLines(1)
                      .textOverflow({ overflow: TextOverflow.Ellipsis })
                    Text(fmtNum(getNum(run, 'km'), 1) + 'km').fontSize(10).fontColor(this.c.ink2).width(44)
                    Select(this.assignOptions(run))
                      .value(this.assignCurrent(run)).height(30).fontSize(10).fontColor(this.c.ink)
                      .backgroundColor(this.c.card2).width(120)
                      .onSelect((idx: number, val: string) => { void this.onAssign(run, val); })
                  }.width('100%').padding({ top: 4, bottom: 4 })
                  .border({ width: { bottom: 1 }, color: this.c.line })
                }, (run: JsonObj) => getStr(run, 'id'))
                if (!this.assignShowAll && this.runs.length > 15) {
                  Text('显示全部 ' + String(this.runs.length) + ' 条 ›').fontSize(11).fontColor(this.c.primary)
                    .onClick(() => { this.assignShowAll = true; })
                }
              }
            }
            .width('100%').padding(12).backgroundColor(this.c.card).borderRadius(16)
            .alignItems(HorizontalAlign.Start)

            // 装备类型筛选
            Flex({ wrap: FlexWrap.Wrap }) {
              ForEach(['ALL', 'Shoes', 'Bike', 'Wetsuit', 'Equipment'], (k: string) => {
                Text((k === 'ALL' ? '全部类型' : (this.typeIcon(k) + ' ' + this.typeLabel(k))) + '（' + String(this.typeCount(k)) + '）')
                  .fontSize(11).fontColor(this.filterType === k ? '#FFFFFF' : this.c.ink2)
                  .backgroundColor(this.filterType === k ? this.c.primary : this.c.card)
                  .padding({ left: 10, right: 10, top: 5, bottom: 5 }).borderRadius(99)
                  .margin({ right: 6, bottom: 6 })
                  .border({ width: 1, color: this.filterType === k ? this.c.primary : this.c.line })
                  .onClick(() => { this.filterType = k; })
              }, (k: string) => k)
            }.width('100%')

            if (this.filteredGears().length === 0) {
              Text(this.gears.length === 0 ? '暂无装备，点击右上角「＋ 新增」添加' : '该装备类型暂无装备')
                .fontSize(12).fontColor(this.c.ink3).padding(16)
            } else {
              ForEach(this.filteredGears(), (g: JsonObj, idx: number) => {
                this.GearCard({ g: g, idx: idx })
              }, (g: JsonObj) => getStr(g, 'id'))
            }
          }.padding({ left: 12, right: 12, bottom: 28 })
        }.layoutWeight(1)
      }

      // 新增/修改装备弹窗
      if (this.showForm) {
        Column() {
          Scroll() {
            Column({ space: 8 }) {
              Text(this.editingId.length > 0 ? '✎ 修改装备' : '＋ 新增装备')
                .fontSize(16).fontWeight(FontWeight.Bold).fontColor(this.c.ink)
              Text(this.editingId.length > 0
                ? '修改名称会同步到网站，所有关联此装备的运动记录名称都会一起改变。'
                : '新增后写入 intervals.icu，回来即可在装备清单看到。')
                .fontSize(11).fontColor(this.c.ink3)
              TextInput({ placeholder: '装备名称 *', text: this.fName }).height(42)
                .backgroundColor(this.c.bg).borderRadius(9).onChange((v: string) => { this.fName = v; })
              Row({ space: 6 }) {
                ForEach(['Shoes', 'Bike', 'Wetsuit', 'Equipment'], (t: string) => {
                  Text(this.typeIcon(t) + ' ' + this.typeLabel(t)).fontSize(11)
                    .fontColor(this.fType === t ? '#FFFFFF' : this.c.ink2)
                    .backgroundColor(this.fType === t ? this.c.primary : this.c.primarySoft)
                    .padding({ left: 8, right: 8, top: 5, bottom: 5 }).borderRadius(8)
                    .onClick(() => { this.fType = t; })
                }, (t: string) => t)
              }.width('100%')
              TextInput({ placeholder: '购买日期 YYYY-MM-DD', text: this.fPurchased }).height(42)
                .backgroundColor(this.c.bg).borderRadius(9).onChange((v: string) => { this.fPurchased = v; })
              TextInput({ placeholder: '备注（选填）', text: this.fNotes }).height(42)
                .backgroundColor(this.c.bg).borderRadius(9).onChange((v: string) => { this.fNotes = v; })
              Text('关联运动类型（不勾选＝通用装备，所有运动都显示）').fontSize(11).fontColor(this.c.ink3)
              Flex({ wrap: FlexWrap.Wrap }) {
                ForEach(this.sportOptions(), (s: JsonObj) => {
                  Text((getStr(s, 'icon', '🏅')) + ' ' + getStr(s, 'label', getStr(s, 'key')))
                    .fontSize(11)
                    .fontColor(this.fSports.indexOf(getStr(s, 'key')) >= 0 ? '#FFFFFF' : this.c.ink2)
                    .backgroundColor(this.fSports.indexOf(getStr(s, 'key')) >= 0 ? this.c.primary : this.c.card2)
                    .padding({ left: 8, right: 8, top: 5, bottom: 5 }).borderRadius(8)
                    .margin({ right: 5, bottom: 5 })
                    .onClick(() => { this.toggleSport(getStr(s, 'key')); })
                }, (s: JsonObj) => getStr(s, 'key'))
              }.width('100%')
              Row({ space: 10 }) {
                Button('取消').layoutWeight(1).height(38).backgroundColor(this.c.card2).fontColor(this.c.ink2)
                  .onClick(() => { this.showForm = false; })
                Button(this.saving ? '写入中…' : (this.editingId.length > 0 ? '保存修改' : '新增并写入'))
                  .layoutWeight(2).height(38).backgroundColor(this.c.primary).fontColor('#FFFFFF')
                  .onClick(() => { void this.saveForm(); })
              }.width('100%')
            }.padding(16)
          }
        }
        .width('92%').height('82%').backgroundColor(this.c.card).borderRadius(18).padding(2)
      }

      // 简称弹窗
      if (this.showAlias) {
        Column({ space: 10 }) {
          Text('设置简称（仅本平台显示，不回传网站）').fontSize(14).fontWeight(FontWeight.Bold).fontColor(this.c.ink)
          TextInput({ placeholder: '留空＝清除简称', text: this.aliasVal }).height(42)
            .backgroundColor(this.c.bg).borderRadius(9).onChange((v: string) => { this.aliasVal = v; })
          Row({ space: 10 }) {
            Button('取消').layoutWeight(1).backgroundColor(this.c.primarySoft).fontColor(this.c.primary)
              .onClick(() => { this.showAlias = false; })
            Button('保存').layoutWeight(1).backgroundColor(this.c.primary).fontColor('#FFFFFF')
              .onClick(() => { void this.saveAlias(); })
          }.width('100%')
        }.width('86%').padding(18).backgroundColor(this.c.card).borderRadius(16).alignItems(HorizontalAlign.Start)
      }

      // 寿命弹窗
      if (this.showLife) {
        Column({ space: 10 }) {
          Text('设置寿命阈值（公里）').fontSize(14).fontWeight(FontWeight.Bold).fontColor(this.c.ink)
          TextInput({ placeholder: '如 700（跑鞋）/ 5000（自行车）', text: this.lifeVal }).height(42)
            .backgroundColor(this.c.bg).borderRadius(9).onChange((v: string) => { this.lifeVal = v; })
          Row({ space: 10 }) {
            Button('取消').layoutWeight(1).backgroundColor(this.c.primarySoft).fontColor(this.c.primary)
              .onClick(() => { this.showLife = false; })
            Button('保存').layoutWeight(1).backgroundColor(this.c.primary).fontColor('#FFFFFF')
              .onClick(() => { void this.saveLife(); })
          }.width('100%')
        }.width('86%').padding(18).backgroundColor(this.c.card).borderRadius(16).alignItems(HorizontalAlign.Start)
      }

      // 删除确认（输入名称二次确认）
      if (this.showDel) {
        Column({ space: 10 }) {
          Text('⚠️ 慎重删除装备').fontSize(15).fontWeight(FontWeight.Bold).fontColor(this.c.red)
          Text('即将删除「' + this.delName + '」，删除后从网站永久移除、关联运动失去装备引用、本地图片/简称/寿命一并清除，且无法恢复。\n\n请输入装备名称以确认删除：')
            .fontSize(12).fontColor(this.c.ink2).lineHeight(19)
          TextInput({ placeholder: this.delName, text: this.delInput }).height(42)
            .backgroundColor(this.c.bg).borderRadius(9).onChange((v: string) => { this.delInput = v; })
          Row({ space: 10 }) {
            Button('取消').layoutWeight(1).backgroundColor(this.c.primarySoft).fontColor(this.c.primary)
              .onClick(() => { this.showDel = false; })
            Button('确认删除').layoutWeight(1).backgroundColor(this.c.red).fontColor('#FFFFFF')
              .onClick(() => { void this.doDelete(); })
          }.width('100%')
        }.width('88%').padding(18).backgroundColor(this.c.card).borderRadius(16).alignItems(HorizontalAlign.Start)
      }

      // 装备详情弹窗
      if (this.detail !== undefined) {
        Column() {
          Scroll() {
            Column({ space: 10 }) {
              Row({ space: 8 }) {
                Text((getStr(this.detail as JsonObj, 'alias').length > 0 ? getStr(this.detail as JsonObj, 'alias') : this.gearName(this.detail as JsonObj)))
                  .fontSize(17).fontWeight(FontWeight.Bold).fontColor(this.c.ink).layoutWeight(1)
                Text('✕').fontSize(16).fontColor(this.c.ink3)
                  .onClick(() => { this.detail = undefined; })
              }.width('100%')
              Row({ space: 8 }) {
                AuthImage({
                  c: this.c,
                  path: getBool(this.detail as JsonObj, 'has_image')
                    ? this.gearImgPath(this.detail as JsonObj, this.tickSuffix()) : '',
                  imgWidth: 72, imgHeight: 72, radius: 12
                })
                Column({ space: 3 }) {
                  Text(this.gearName(this.detail as JsonObj)).fontSize(13).fontColor(this.c.ink).fontWeight(FontWeight.Medium)
                  Text(this.typeLabel(this.gearTypeKey(this.detail as JsonObj)) + ' · 始于 ' +
                    (getStr(this.detail as JsonObj, 'purchased', '--'))).fontSize(11).fontColor(this.c.ink3)
                  Text('累计 ' + fmtNum(getNum(this.detail as JsonObj, 'km'), 1) + ' km · 时长 ' +
                    fmtNum(getNum(this.detail as JsonObj, 'hours'), 1) + ' h').fontSize(11).fontColor(this.c.ink3)
                  Text('🏆 ' + this.pbLine(this.detail as JsonObj)).fontSize(11).fontColor(this.c.primary)
                }.layoutWeight(1).alignItems(HorizontalAlign.Start)
              }.width('100%')
              Text('关联运动分项统计').fontSize(12).fontWeight(FontWeight.Bold).fontColor(this.c.ink).width('100%')
              ForEach(this.sportStats(this.detail as JsonObj), (st: JsonObj) => {
                Row({ space: 6 }) {
                  Text(getStr(st, 'type')).fontSize(11).fontColor(this.c.ink).width(64)
                  Text(String(getNum(st, 'session_count')) + ' 场 · ' + fmtNum(getNum(st, 'km'), 1) + ' km · 赛事 ' +
                    String(getNum(st, 'race_count'))).fontSize(11).fontColor(this.c.ink2).layoutWeight(1)
                  Text(this.metricName(getStr(st, 'pb_metric')) + ' ' + getStr(st, 'fastest_pace', '--'))
                    .fontSize(11).fontColor(this.c.primary)
                }.width('100%').padding({ top: 3, bottom: 3 })
              }, (st: JsonObj) => getStr(st, 'type'))
              if (this.sportStats(this.detail as JsonObj).length === 0) {
                Text('暂无分项统计').fontSize(11).fontColor(this.c.ink3)
              }
              Row({ space: 8 }) {
                Text('场次列表（点击查看活动详情）').fontSize(12).fontWeight(FontWeight.Bold).fontColor(this.c.ink).layoutWeight(1)
                Text('AI 装备画像 ✨').fontSize(11).fontColor(this.c.primary)
                  .onClick(() => { void this.loadAiGear(); })
              }.width('100%')
              if (this.aiText.length > 0) {
                Text(this.aiText).fontSize(12).fontColor(this.c.ink).lineHeight(19).width('100%')
                  .padding(10).backgroundColor(this.c.accentSoft).borderRadius(10)
              }
              ForEach(getArr(this.detail as JsonObj, 'sessions'), (s: JsonObj) => {
                Row({ space: 6 }) {
                  if (getBool(s, 'is_pb')) {
                    Text('PB').fontSize(9).fontColor('#B45309').backgroundColor('#FEF3C7')
                      .padding({ left: 4, right: 4, top: 1, bottom: 1 }).borderRadius(4)
                  }
                  Text(getStr(s, 'date').length >= 10 ? getStr(s, 'date').slice(5).replace('-', '/') : getStr(s, 'date'))
                    .fontSize(10).fontColor(this.c.ink3).width(40)
                  Text(getStr(s, 'name', '运动')).fontSize(11).fontColor(this.c.ink).layoutWeight(1)
                    .maxLines(1).textOverflow({ overflow: TextOverflow.Ellipsis })
                  Text(fmtNum(getNum(s, 'km'), 2) + ' km').fontSize(10).fontColor(this.c.ink2)
                  Text(getStr(s, 'pace', '--')).fontSize(10).fontColor(this.c.primary)
                }.width('100%').padding({ top: 4, bottom: 4 })
                .border({ width: { bottom: 1 }, color: this.c.line })
                .onClick(() => { this.detail = undefined; this.onOpenActivity(getStr(s, 'id')); })
              }, (s: JsonObj) => getStr(s, 'id'))
              Button('关闭').width('100%').height(38).backgroundColor(this.c.primary).fontColor('#FFFFFF')
                .onClick(() => { this.detail = undefined; })
            }.padding(16).alignItems(HorizontalAlign.Start)
          }
        }.width('92%').height('84%').backgroundColor(this.c.card).borderRadius(18)
      }

      // 大图查看
      if (this.bigPath.length > 0) {
        Column({ space: 12 }) {
          AuthImage({ c: this.c, path: this.bigPath, imgWidth: 300, imgHeight: 320, radius: 12 })
          Button('关闭').width(120).height(38).backgroundColor(this.c.primary).fontColor('#FFFFFF')
            .onClick(() => { this.bigPath = ''; })
        }.width('100%').height('100%').backgroundColor('#CC000000').justifyContent(FlexAlign.Center)
        .onClick(() => { this.bigPath = ''; })
      }

      ConfirmSheet({
        visible: $confirmRetire, c: this.c,
        title: this.retireTo ? '标记退役' : '恢复装备',
        message: this.retireTo
          ? ('确定将「' + this.retireTargetName + '」标记为退役？退役后保留在清单并同步到 intervals.icu。')
          : ('确定恢复「' + this.retireTargetName + '」为使用中？'),
        confirmText: this.retireTo ? '退役' : '恢复', danger: this.retireTo,
        onConfirm: () => { void this.doRetire(); }
      })
    }
    .width('100%').height('100%').backgroundColor(this.c.bg)
  }

  private assignSportLabel(): string {
    const hit: JsonObj | undefined = this.assignTypes.find((t: JsonObj) => getStr(t, 'key') === this.assignSport);
    if (hit === undefined) {
      return '';
    }
    return getStr(hit, 'icon', '🏅') + ' ' + getStr(hit, 'label', '') + ' (' + String(getNum(hit, 'count')) + ')';
  }
}
