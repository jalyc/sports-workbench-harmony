/**
 * 训练计划页：按网页版 view-plans 的 DOM 结构与数据口径 1:1 复刻。
 * 结构：顶部 Tabs(📅 训练 / 🏁 赛事) → 面板(添加 + 导出/同步按钮组 + 年份筛选 + 类型筛选 + 按过期分组列表)
 * 弹窗：新增/编辑训练计划、新增/编辑赛事、赛事一键排课、删除确认。
 */
import { PaletteColors, SPORT_ICON } from '../common/Constants';
import { JsonObj, getStr, getObj } from '../common/JsonUtil';
import { Dashboard, EventPlan, SportMeta } from '../data/Models';
import { DataRepository } from '../data/DataRepository';
import { ApiClient } from '../data/ApiClient';
import { FileService } from '../data/FileService';
import { AiCard } from '../components/AiCard';

interface BtnParams {
  c: PaletteColors;
  label: string;
  primary: boolean;
  small: boolean;
  onTap: () => void;
}

function btnGradient(p: BtnParams): Array<[ResourceColor, number]> {
  if (p.primary) {
    const a: [ResourceColor, number] = [p.c.indigo, 0];
    const b: [ResourceColor, number] = [p.c.violet, 1];
    const out: Array<[ResourceColor, number]> = [a, b];
    return out;
  }
  const t0: [ResourceColor, number] = ['#00000000', 0];
  const t1: [ResourceColor, number] = ['#00000000', 1];
  const none: Array<[ResourceColor, number]> = [t0, t1];
  return none;
}

@Builder
function WBtn(p: BtnParams) {
  Text(p.label)
    .fontSize(p.small ? 11 : 12.5).fontWeight(FontWeight.Bold)
    .fontColor(p.primary ? '#FFFFFF' : p.c.ink2)
    .padding({
      left: p.small ? 12 : 20, right: p.small ? 12 : 20,
      top: p.small ? 6 : 10, bottom: p.small ? 6 : 10
    })
    .borderRadius(999)
    .backgroundColor(p.primary ? p.c.indigo : p.c.card2)
    .border({ width: p.primary ? 0 : 1, color: p.c.line })
    .linearGradient({ angle: 120, colors: btnGradient(p) })
    .onClick(() => { p.onTap(); })
}

interface FormFieldParams {
  c: PaletteColors;
  label: string;
  value: string;
  hint: string;
  full: boolean;
  onChange: (v: string) => void;
}

@Builder
function WTextField(p: FormFieldParams) {
  Column({ space: 6 }) {
    Text(p.label).fontSize(11.5).fontWeight(FontWeight.Bold).fontColor(p.c.ink2)
    TextInput({ text: p.value, placeholder: p.hint })
      .height(42).fontSize(13).fontColor(p.c.ink).backgroundColor(p.c.card2)
      .border({ width: 1, color: p.c.line }).borderRadius(12)
      .onChange((v: string) => { p.onChange(v); })
  }
  .width('100%')
  .alignItems(HorizontalAlign.Start)
}

@Component
export struct PlansView {
  @Prop c: PaletteColors;
  @Watch('onVersion')
  @Prop version: number = 0;
  @Prop aiEnabled: boolean = false;
  onOpenPlanDetail: (plan: EventPlan) => void = () => {};
  onReload: () => void = () => {};

  @State plans: Array<EventPlan> = [];
  @State tabIdx: number = 0;
  @State yearFilter: string = 'all';
  @State typeFilter: string = 'ALL';
  @State showForm: boolean = false;
  @State formEditId: string = '';
  @State fName: string = '';
  @State fDate: string = '';
  @State fTime: string = '07:00';
  @State fType: string = 'Run';
  @State fCategory: string = 'WORKOUT';
  @State fDesc: string = '';
  @State fRaceId: string = '';
  @State showGen: boolean = false;
  @State genRace: EventPlan | undefined = undefined;
  @State genStart: string = '';
  @State genFreq: number = 3;
  @State genIntensity: string = 'balanced';
  @State genLongDay: number = 6;
  @State genTaper: number = 1;
  @State genGoal: string = '';
  @State delTarget: EventPlan | undefined = undefined;
  @State toast: string = '';
  @State busy: boolean = false;

  aboutToAppear(): void {
    this.onVersion();
    if (this.plans.length === 0) {
      void this.reload();
    }
  }

  private onVersion(): void {
    this.plans = DataRepository.getInstance().getPlans().slice();
  }

  private async reload(): Promise<void> {
    try {
      const list: Array<EventPlan> = await DataRepository.getInstance().loadPlans();
      this.plans = list.slice();
    } catch (e) {
      this.toast = e instanceof Error ? e.message : '加载计划失败';
    }
  }

  // ---------- 基础工具 ----------
  private pad2(n: number): string {
    return n < 10 ? ('0' + String(n)) : String(n);
  }

  private today(): string {
    const t: Date = new Date();
    return String(t.getFullYear()) + '-' + this.pad2(t.getMonth() + 1) + '-' + this.pad2(t.getDate());
  }

  private mmdd(date: string): string {
    return date.length >= 10 ? (date.slice(5, 7) + '/' + date.slice(8, 10)) : date;
  }

  private isRace(p: EventPlan): boolean {
    return p.category.startsWith('RACE');
  }

  private isExpired(p: EventPlan): boolean {
    return p.date < this.today();
  }

  private allRaces(): Array<EventPlan> {
    const out: Array<EventPlan> = [];
    for (let i = 0; i < this.plans.length; i++) {
      if (this.isRace(this.plans[i])) {
        out.push(this.plans[i]);
      }
    }
    return out;
  }

  private allWorks(): Array<EventPlan> {
    const out: Array<EventPlan> = [];
    for (let i = 0; i < this.plans.length; i++) {
      if (!this.isRace(this.plans[i])) {
        out.push(this.plans[i]);
      }
    }
    return out;
  }

  private sportMeta(key: string): SportMeta | undefined {
    const d: Dashboard | undefined = DataRepository.getInstance().getDashboard();
    if (d === undefined) {
      return undefined;
    }
    for (let i = 0; i < d.sportList.length; i++) {
      if (d.sportList[i].key === key) {
        return d.sportList[i];
      }
    }
    return undefined;
  }

  private typeLabel(key: string): string {
    const m: SportMeta | undefined = this.sportMeta(key);
    if (m !== undefined && m.label.length > 0) {
      return (SPORT_ICON[key] ?? '🏅') + ' ' + m.label;
    }
    const map: Record<string, string> = {
      'Run': '跑步', 'Ride': '骑行', 'Swim': '游泳', 'Workout': '力量训练', 'Walk': '步行',
      'Hike': '徒步', 'Tennis': '网球', 'Badminton': '羽毛球', 'Other': '其他'
    };
    const lb: string | undefined = map[key];
    return (lb === undefined ? key : lb);
  }

  // ---------- 筛选 ----------
  private listSource(): Array<EventPlan> {
    return this.tabIdx === 0 ? this.allWorks() : this.allRaces();
  }

  private years(): Array<string> {
    const src: Array<EventPlan> = this.listSource();
    const out: Array<string> = [];
    for (let i = 0; i < src.length; i++) {
      const y: string = src[i].date.slice(0, 4);
      if (y.length === 4 && out.indexOf(y) < 0) {
        out.push(y);
      }
    }
    out.sort((a: string, b: string) => b.localeCompare(a));
    return out;
  }

  private typeKeys(): Array<string> {
    const out: Array<string> = ['ALL'];
    const d: Dashboard | undefined = DataRepository.getInstance().getDashboard();
    if (d !== undefined) {
      for (let i = 0; i < d.sportList.length; i++) {
        const k: string = d.sportList[i].key;
        if (k !== 'ALL' && out.indexOf(k) < 0) {
          out.push(k);
        }
      }
    }
    const src: Array<EventPlan> = this.listSource();
    for (let i = 0; i < src.length; i++) {
      const k: string = src[i].type.length > 0 ? src[i].type : 'Other';
      if (out.indexOf(k) < 0) {
        out.push(k);
      }
    }
    return out;
  }

  private typeCount(key: string): number {
    const src: Array<EventPlan> = this.listSource();
    let n: number = 0;
    for (let i = 0; i < src.length; i++) {
      const t: string = src[i].type.length > 0 ? src[i].type : 'Other';
      if (t === key) {
        n++;
      }
    }
    return n;
  }

  private typeOptions(): Array<SelectOption> {
    const keys: Array<string> = this.typeKeys();
    const out: Array<SelectOption> = [];
    for (let i = 0; i < keys.length; i++) {
      const k: string = keys[i];
      if (k === 'ALL') {
        out.push({ value: '🏟️ 全部运动' });
      } else {
        out.push({ value: this.typeLabel(k) + ' (' + String(this.typeCount(k)) + ')' });
      }
    }
    return out;
  }

  private typeIndex(): number {
    const keys: Array<string> = this.typeKeys();
    for (let i = 0; i < keys.length; i++) {
      if (keys[i] === this.typeFilter) {
        return i;
      }
    }
    return 0;
  }

  private yearOptions(): Array<SelectOption> {
    const out: Array<SelectOption> = [{ value: '全部年份' }];
    const ys: Array<string> = this.years();
    for (let i = 0; i < ys.length; i++) {
      out.push({ value: ys[i] + ' 年' });
    }
    return out;
  }

  private yearIndex(): number {
    if (this.yearFilter === 'all') {
      return 0;
    }
    const ys: Array<string> = this.years();
    for (let i = 0; i < ys.length; i++) {
      if (ys[i] === this.yearFilter) {
        return i + 1;
      }
    }
    return 0;
  }

  /** 应用年份 + 类型筛选 */
  private filtered(): Array<EventPlan> {
    const src: Array<EventPlan> = this.listSource();
    const out: Array<EventPlan> = [];
    for (let i = 0; i < src.length; i++) {
      const p: EventPlan = src[i];
      if (this.yearFilter !== 'all' && p.date.slice(0, 4) !== this.yearFilter) {
        continue;
      }
      if (this.typeFilter !== 'ALL') {
        const k: string = (this.typeFilter === 'VirtualRun' || this.typeFilter === 'TrailRun') ? 'Run' : this.typeFilter;
        const pt: string = p.type.length > 0 ? p.type : 'Other';
        if (pt !== this.typeFilter && pt !== k) {
          continue;
        }
      }
      out.push(p);
    }
    return out;
  }

  private groupFuture(): Array<EventPlan> {
    const today: string = this.today();
    const out: Array<EventPlan> = [];
    const list: Array<EventPlan> = this.filtered();
    for (let i = 0; i < list.length; i++) {
      if (list[i].date >= today) {
        out.push(list[i]);
      }
    }
    out.sort((a: EventPlan, b: EventPlan) => a.date.localeCompare(b.date));
    return out;
  }

  private groupPast(): Array<EventPlan> {
    const today: string = this.today();
    const out: Array<EventPlan> = [];
    const list: Array<EventPlan> = this.filtered();
    for (let i = 0; i < list.length; i++) {
      if (list[i].date < today) {
        out.push(list[i]);
      }
    }
    out.sort((a: EventPlan, b: EventPlan) => b.date.localeCompare(a.date));
    return out;
  }

  // ---------- 标签映射 ----------
  private catLabel(p: EventPlan): string {
    const c: string = p.category;
    if (c === 'WORKOUT' || c === '') {
      return '训练';
    }
    if (c === 'NOTE') {
      return '休息';
    }
    if (c === 'RACE_A') {
      return 'A 级';
    }
    if (c === 'RACE_B') {
      return 'B 级';
    }
    if (c === 'RACE_C') {
      return 'C 级';
    }
    return c;
  }

  private catSoft(p: EventPlan): string {
    const c: string = p.category;
    if (c === 'NOTE') {
      return this.c.greenSoft;
    }
    if (c === 'RACE_A') {
      return this.c.redSoft;
    }
    if (c === 'RACE_B') {
      return this.c.orangeSoft;
    }
    if (c === 'RACE_C') {
      return this.c.violetSoft;
    }
    return this.c.indigoSoft;
  }

  private catInk(p: EventPlan): string {
    const c: string = p.category;
    if (c === 'NOTE') {
      return this.c.green;
    }
    if (c === 'RACE_A') {
      return this.c.red;
    }
    if (c === 'RACE_B') {
      return this.c.orangeDeep;
    }
    if (c === 'RACE_C') {
      return this.c.violetDeep;
    }
    return this.c.indigoDeep;
  }

  private stateLabel(p: EventPlan): string {
    if (this.isExpired(p)) {
      return this.tabIdx === 0 ? '已过期' : '已结束';
    }
    if (p.date === this.today()) {
      return '进行中';
    }
    return this.tabIdx === 0 ? '待进行' : '待开赛';
  }

  private stateSoft(p: EventPlan): string {
    if (this.isExpired(p)) {
      return 'rgba(120,120,135,0.14)';
    }
    if (p.date === this.today()) {
      return this.c.orangeSoft;
    }
    return this.c.greenSoft;
  }

  private stateInk(p: EventPlan): string {
    if (this.isExpired(p)) {
      return this.c.ink3;
    }
    if (p.date === this.today()) {
      return this.c.orangeDeep;
    }
    return this.c.green;
  }

  // ---------- 动作 ----------
  private openNew(): void {
    this.formEditId = '';
    this.fName = '';
    this.fDate = this.today();
    this.fTime = '07:00';
    this.fType = 'Run';
    this.fCategory = this.tabIdx === 0 ? 'WORKOUT' : 'RACE_A';
    this.fDesc = '';
    this.fRaceId = '';
    this.showForm = true;
  }

  private openEdit(p: EventPlan): void {
    this.formEditId = p.id;
    this.fName = p.name;
    this.fDate = p.date;
    this.fTime = p.time.length > 0 ? p.time : '07:00';
    this.fType = p.type.length > 0 ? p.type : 'Run';
    this.fCategory = p.category.length > 0 ? p.category : (this.tabIdx === 0 ? 'WORKOUT' : 'RACE_A');
    this.fDesc = p.description;
    this.fRaceId = getStr(p.raw, 'race_id', '');
    this.showForm = true;
  }

  private formTypeKeys(): Array<string> {
    const out: Array<string> = ['Run', 'Ride', 'Swim', 'Workout'];
    const d: Dashboard | undefined = DataRepository.getInstance().getDashboard();
    if (d !== undefined) {
      for (let i = 0; i < d.sportList.length; i++) {
        const k: string = d.sportList[i].key;
        if (k !== 'ALL' && out.indexOf(k) < 0) {
          out.push(k);
        }
      }
    }
    if (this.fType.length > 0 && out.indexOf(this.fType) < 0) {
      out.unshift(this.fType);
    }
    return out;
  }

  private formTypeOptions(): Array<SelectOption> {
    const keys: Array<string> = this.formTypeKeys();
    const out: Array<SelectOption> = [];
    for (let i = 0; i < keys.length; i++) {
      out.push({ value: this.typeLabel(keys[i]) });
    }
    return out;
  }

  private formTypeIndex(): number {
    const keys: Array<string> = this.formTypeKeys();
    for (let i = 0; i < keys.length; i++) {
      if (keys[i] === this.fType) {
        return i;
      }
    }
    return 0;
  }

  private formCatOptions(): Array<SelectOption> {
    if (this.tabIdx === 0) {
      return [{ value: '训练计划' }, { value: '备注/休息' }];
    }
    return [{ value: 'A 级赛事' }, { value: 'B 级赛事' }, { value: 'C 级赛事' }];
  }

  private formCatIndex(): number {
    if (this.tabIdx === 0) {
      return this.fCategory === 'NOTE' ? 1 : 0;
    }
    if (this.fCategory === 'RACE_B') {
      return 1;
    }
    if (this.fCategory === 'RACE_C') {
      return 2;
    }
    return 0;
  }

  private pickFormCat(idx: number): void {
    if (this.tabIdx === 0) {
      this.fCategory = idx === 1 ? 'NOTE' : 'WORKOUT';
    } else {
      this.fCategory = idx === 1 ? 'RACE_B' : (idx === 2 ? 'RACE_C' : 'RACE_A');
    }
  }

  private raceLinkOptions(): Array<SelectOption> {
    const out: Array<SelectOption> = [{ value: '不关联赛事' }];
    const rs: Array<EventPlan> = this.allRaces();
    for (let i = 0; i < rs.length; i++) {
      out.push({ value: '🏁 ' + (rs[i].name.length > 0 ? rs[i].name : '赛事') + ' · ' + rs[i].date });
    }
    return out;
  }

  private raceLinkIndex(): number {
    const rs: Array<EventPlan> = this.allRaces();
    for (let i = 0; i < rs.length; i++) {
      if (rs[i].id === this.fRaceId) {
        return i + 1;
      }
    }
    return 0;
  }

  private pickRaceLink(idx: number): void {
    const rs: Array<EventPlan> = this.allRaces();
    if (idx >= 1 && idx - 1 < rs.length) {
      const r: EventPlan = rs[idx - 1];
      this.fRaceId = r.id;
      if (r.date.length >= 10) {
        this.fDate = r.date;
      }
      if (r.type.length > 0) {
        this.fType = r.type;
      }
    } else {
      this.fRaceId = '';
    }
  }

  private closeForm(): void {
    this.showForm = false;
    this.formEditId = '';
  }

  private async saveForm(): Promise<void> {
    const name: string = this.fName.trim();
    const date: string = this.fDate.trim();
    if (name.length === 0 || date.length < 10) {
      this.toast = this.tabIdx === 0 ? '请填写日期和训练主题' : '请填写赛事名称和比赛日期';
      return;
    }
    if (this.busy) {
      return;
    }
    this.busy = true;
    const editId: string = this.formEditId;
    try {
      if (this.tabIdx === 0) {
        const body: JsonObj = {
          'date': date, 'time': this.fTime.length > 0 ? this.fTime : '07:00',
          'type': this.fType, 'category': this.fCategory, 'name': name,
          'description': this.fDesc.trim(), 'race_id': this.fRaceId
        };
        if (editId.length > 0) {
          await ApiClient.getInstance().put('/api/plan/' + editId, body);
        } else {
          await ApiClient.getInstance().post('/api/plan', body);
        }
        this.toast = editId.length > 0 ? '✅ 计划已更新并写回日历' : '✅ 计划已写入 intervals.icu 日历';
      } else {
        const body: JsonObj = {
          'date': date, 'time': this.fTime.length > 0 ? this.fTime : '07:00',
          'type': this.fType, 'category': this.fCategory, 'name': name,
          'description': this.fDesc.trim()
        };
        if (editId.length > 0) {
          await ApiClient.getInstance().put('/api/plan/' + editId, body);
          this.toast = '✅ 赛事已更新并写回日历';
        } else {
          const r: JsonObj = await ApiClient.getInstance().post('/api/plan', body);
          this.toast = '✅ 赛事已写入 intervals.icu 日历';
          const raceNew: EventPlan = {
            id: getStr(getObj(r, 'plan'), 'id', ''), date: date, time: this.fTime,
            name: name, description: this.fDesc.trim(), category: this.fCategory,
            type: this.fType, externalId: '', raw: {} as JsonObj
          };
          this.genRace = raceNew;
        }
      }
      this.closeForm();
      await this.reload();
      this.onReload();
      if (this.tabIdx === 1 && editId.length === 0 && this.genRace !== undefined) {
        this.openGen(this.genRace as EventPlan);
      }
    } catch (e) {
      this.toast = '写入失败：' + (e instanceof Error ? e.message : '未知错误');
    } finally {
      this.busy = false;
    }
  }

  private openDel(p: EventPlan): void {
    this.delTarget = p;
  }

  private closeDel(): void {
    this.delTarget = undefined;
  }

  private async confirmDelete(): Promise<void> {
    const t: EventPlan | undefined = this.delTarget;
    if (t === undefined) {
      return;
    }
    try {
      if (this.isRace(t)) {
        await ApiClient.getInstance().del('/api/race-plan/cascade/' + t.id);
        this.toast = '✅ 赛事及关联训练已删除';
      } else {
        await ApiClient.getInstance().del('/api/plan/' + t.id);
        this.toast = '✅ 计划已删除';
      }
      this.delTarget = undefined;
      await this.reload();
      this.onReload();
    } catch (e) {
      this.toast = '删除失败：' + (e instanceof Error ? e.message : '未知错误');
    }
  }

  private async syncToSite(): Promise<void> {
    if (this.busy) {
      return;
    }
    this.busy = true;
    try {
      const scope: string = this.tabIdx === 0 ? 'plan' : 'race';
      const j: JsonObj = await ApiClient.getInstance().post('/api/plans/sync-to-site', { 'scope': scope });
      let msg: string = '✅ 已同步 ' + String(j['synced'] ?? 0) + ' 条到网站';
      const ded: number = Number(j['deduped'] ?? 0);
      const skip: number = Number(j['skipped'] ?? 0);
      if (ded > 0) {
        msg += ' · 去重 ' + String(ded) + ' 条';
      }
      if (skip > 0) {
        msg += ' · 网站原生 ' + String(skip) + ' 条未改动';
      }
      this.toast = msg;
      await this.reload();
    } catch (e) {
      this.toast = '同步失败：' + (e instanceof Error ? e.message : '未知错误');
    } finally {
      this.busy = false;
    }
  }

  private async reloadFromSite(): Promise<void> {
    this.toast = '⏳ 正在从网站拉取…';
    try {
      await this.reload();
      this.toast = '✅ 已从网站拉取最新计划';
    } catch (e) {
      this.toast = '拉取失败：' + (e instanceof Error ? e.message : '未知错误');
    }
  }

  private async exportExcel(): Promise<void> {
    try {
      const list: Array<EventPlan> = this.filtered();
      if (list.length === 0) {
        this.toast = '当前筛选下没有可导出的训练计划';
        return;
      }
      const arr: Array<JsonObj> = [];
      for (let i = 0; i < list.length; i++) {
        arr.push(list[i].raw);
      }
      const yearLabel: string = this.yearFilter === 'all' ? '全部年份' : (this.yearFilter + '年');
      const sportLabel: string = this.typeFilter === 'ALL' ? '全部' : this.typeLabel(this.typeFilter);
      const payload: JsonObj = { 'plans': arr, 'year': yearLabel, 'sport': sportLabel };
      const name: string = await FileService.downloadExcel(payload, '训练计划.xlsx');
      this.toast = name.length > 0 ? ('✅ 已导出 ' + String(list.length) + ' 条 · ' + name) : '已取消导出';
    } catch (e) {
      this.toast = '❌ 导出失败：' + (e instanceof Error ? e.message : '未知错误');
    }
  }

  // ---------- 赛事一键排课 ----------
  private openGen(race: EventPlan): void {
    this.genRace = race;
    this.genStart = this.today();
    this.genFreq = 3;
    this.genIntensity = 'balanced';
    this.genLongDay = 6;
    this.genTaper = 1;
    this.genGoal = '';
    this.showGen = true;
  }

  private closeGen(): void {
    this.showGen = false;
    this.genRace = undefined;
  }

  private genDays(): number {
    const r: EventPlan | undefined = this.genRace;
    if (r === undefined) {
      return 0;
    }
    const a: number = new Date(this.genStart + 'T00:00:00').getTime();
    const b: number = new Date(r.date + 'T00:00:00').getTime();
    if (isNaN(a) || isNaN(b) || b <= a) {
      return 0;
    }
    return Math.floor((b - a) / 86400000);
  }

  private genPreview(): string {
    const r: EventPlan | undefined = this.genRace;
    if (r === undefined) {
      return '';
    }
    const days: number = this.genDays();
    const weeks: number = Math.floor(days / 7);
    const est: number = days > 0 ? Math.round(days / 7 * this.genFreq) : 0;
    const goalTxt: string = this.genGoal.trim().length > 0
      ? ('✨ AI 将参考目标「' + this.genGoal.trim() + '」与近期同类配速逐节排课')
      : '✨ AI 将参考近期同类配速逐节排课（填目标会更贴合）';
    return '💡 从 ' + this.genStart + ' 排至比赛前一天 ' + r.date + '，约 ' + String(weeks) +
      ' 周、预计 ' + String(est) + ' 节训练计划（每周 ' + String(this.genFreq) + ' 次）。' + goalTxt +
      '。生成后训练计划会关联本赛事：删除赛事时会一并删除。';
  }

  private genFreqOptions(): Array<SelectOption> {
    return [{ value: '2 次' }, { value: '3 次' }, { value: '4 次' }, { value: '5 次' }];
  }

  private genIntensityOptions(): Array<SelectOption> {
    return [{ value: '轻松为主' }, { value: '均衡' }, { value: '强度较高' }];
  }

  private genIntensityIndex(): number {
    if (this.genIntensity === 'easy') {
      return 0;
    }
    if (this.genIntensity === 'hard') {
      return 2;
    }
    return 1;
  }

  private pickGenIntensity(idx: number): void {
    this.genIntensity = idx === 0 ? 'easy' : (idx === 2 ? 'hard' : 'balanced');
  }

  private genLongDayOptions(): Array<SelectOption> {
    return [{ value: '周六' }, { value: '周日' }, { value: '周一' }, { value: '周二' },
      { value: '周三' }, { value: '周四' }, { value: '周五' }];
  }

  private genLongDayIndex(): number {
    const map: Array<number> = [5, 6, 0, 1, 2, 3, 4];
    const i: number = map.indexOf(this.genLongDay);
    return i < 0 ? 1 : i;
  }

  private genLongDayLabel(): string {
    const names: Array<string> = ['周六', '周日', '周一', '周二', '周三', '周四', '周五'];
    const i: number = this.genLongDayIndex();
    return names[i];
  }

  private pickGenLongDay(idx: number): void {
    const map: Array<number> = [5, 6, 0, 1, 2, 3, 4];
    if (idx >= 0 && idx < map.length) {
      this.genLongDay = map[idx];
    }
  }

  private genTaperOptions(): Array<SelectOption> {
    return [{ value: '不减量' }, { value: '最后 1 周减量' }, { value: '最后 2 周减量' }];
  }

  private async runGen(): Promise<void> {
    const r: EventPlan | undefined = this.genRace;
    if (r === undefined) {
      return;
    }
    if (this.genStart.length < 10 || this.genStart >= r.date) {
      this.toast = '起始日期需早于比赛日期';
      return;
    }
    if (this.busy) {
      return;
    }
    this.busy = true;
    try {
      const payload: JsonObj = {
        'race_id': r.id, 'race_date': r.date, 'race_type': r.type.length > 0 ? r.type : 'Run',
        'start_date': this.genStart, 'freq': this.genFreq, 'intensity': this.genIntensity,
        'long_day': this.genLongDay, 'taper': this.genTaper, 'goal': this.genGoal.trim(),
        'use_ai': true, 'race_name': r.name, 'race_level': r.category
      };
      const j: JsonObj = await ApiClient.getInstance().post('/api/race-plan/generate', payload);
      const src: string = getStr(j, 'source', '');
      const created: number = Number(j['created'] ?? 0);
      if (src === 'ai') {
        this.toast = '✨ AI 已生成 ' + String(created) + ' 节备赛课';
      } else {
        this.toast = '✅ 已生成 ' + String(created) + ' 节训练计划并同步到网站';
      }
      this.closeGen();
      await this.reload();
      this.onReload();
    } catch (e) {
      this.toast = '生成失败：' + (e instanceof Error ? e.message : '未知错误');
    } finally {
      this.busy = false;
    }
  }

  // ---------- 子视图 ----------
  @Builder
  TabSwitch() {
    Row() {
      Row({ space: 3 }) {
        Text('📅 训练')
          .fontSize(12).fontWeight(FontWeight.Bold)
          .fontColor(this.tabIdx === 0 ? '#FFFFFF' : this.c.ink2)
          .backgroundColor(this.tabIdx === 0 ? this.c.indigo : '#00000000')
          .padding({ left: 15, right: 15, top: 7, bottom: 7 }).borderRadius(999)
          .onClick(() => {
            if (this.tabIdx !== 0) {
              this.tabIdx = 0;
              this.yearFilter = 'all';
              this.typeFilter = 'ALL';
              void this.reload();
            }
          })
        Text('🏁 赛事')
          .fontSize(12).fontWeight(FontWeight.Bold)
          .fontColor(this.tabIdx === 1 ? '#FFFFFF' : this.c.ink2)
          .backgroundColor(this.tabIdx === 1 ? this.c.indigo : '#00000000')
          .padding({ left: 15, right: 15, top: 7, bottom: 7 }).borderRadius(999)
          .onClick(() => {
            if (this.tabIdx !== 1) {
              this.tabIdx = 1;
              this.yearFilter = 'all';
              this.typeFilter = 'ALL';
              void this.reload();
            }
          })
      }
      .padding(4)
      .backgroundColor(this.c.card2)
      .borderRadius(999)
      .border({ width: 1, color: this.c.line })
    }
    .width('100%')
    .justifyContent(FlexAlign.Center)
    .margin({ bottom: 16 })
  }

  @Builder
  YearBar() {
    if (this.years().length > 1) {
      Row({ space: 8 }) {
        Text('📅 年份').fontSize(11).fontWeight(FontWeight.Bold).fontColor(this.c.ink2)
        Select(this.yearOptions())
          .selected(this.yearIndex())
          .value(this.yearFilter === 'all' ? '全部年份' : (this.yearFilter + ' 年'))
          .font({ size: 11.5, weight: FontWeight.Bold }).fontColor(this.c.indigo)
          .backgroundColor(this.c.card).border({ width: 1, color: this.c.line })
          .borderRadius(9)
          .onSelect((idx: number, _v: string) => {
            if (idx === 0) {
              this.yearFilter = 'all';
            } else {
              const ys: Array<string> = this.years();
              if (idx - 1 < ys.length) {
                this.yearFilter = ys[idx - 1];
              }
            }
          })
        Blank()
        Text('共 ' + String(this.filtered().length) + ' 条')
          .fontSize(10.5).fontColor(this.c.ink3).fontWeight(FontWeight.Medium)
      }
      .width('100%')
      .margin({ bottom: 11 })
    }
  }

  @Builder
  TypeBar() {
    Row() {
      Row({ space: 7 }) {
        Text('运动类型').fontSize(11).fontWeight(FontWeight.Bold).fontColor(this.c.ink2)
        Select(this.typeOptions())
          .selected(this.typeIndex())
          .value(this.typeFilter === 'ALL' ? '🏟️ 全部运动' : this.typeLabel(this.typeFilter))
          .font({ size: 11.5, weight: FontWeight.Bold }).fontColor(this.c.indigoDeep)
          .backgroundColor(this.c.card).border({ width: 0, color: this.c.line })
          .borderRadius(999)
          .onSelect((idx: number, _v: string) => {
            const keys: Array<string> = this.typeKeys();
            if (idx >= 0 && idx < keys.length) {
              this.typeFilter = keys[idx];
            }
          })
      }
      .padding({ left: 11, right: 6, top: 4, bottom: 4 })
      .backgroundColor(this.c.indigoSoft)
      .borderRadius(999)
      .border({ width: 1, color: this.c.line })
      .alignItems(VerticalAlign.Center)
    }
    .width('100%')
    .justifyContent(FlexAlign.Center)
    .margin({ bottom: 12 })
  }

  @Builder
  PlanRow(p: EventPlan) {
    Column({ space: 6 }) {
      Row({ space: 7 }) {
        Text(this.mmdd(p.date))
          .fontSize(12).fontWeight(FontWeight.Bolder)
          .fontColor(this.isExpired(p) ? this.c.ink3 : this.c.indigo)
        Text(this.catLabel(p))
          .fontSize(10).fontWeight(FontWeight.Bold)
          .fontColor(this.catInk(p)).backgroundColor(this.catSoft(p))
          .padding({ left: 9, right: 9, top: 3, bottom: 3 }).borderRadius(999)
        Text(this.stateLabel(p))
          .fontSize(9.5).fontWeight(FontWeight.Bold)
          .fontColor(this.stateInk(p)).backgroundColor(this.stateSoft(p))
          .padding({ left: 8, right: 8, top: 3, bottom: 3 }).borderRadius(999)
        Blank()
        if (this.tabIdx === 1) {
          Text('＋')
            .fontSize(14).fontWeight(FontWeight.Bold).fontColor(this.c.green)
            .width(30).height(30).textAlign(TextAlign.Center)
            .backgroundColor(this.c.greenSoft)
            .border({ width: 1, color: this.c.green }).borderRadius(9)
            .onClick(() => { this.openGen(p); })
        }
        Text('✎')
          .fontSize(14).fontColor(this.c.indigo)
          .width(30).height(30).textAlign(TextAlign.Center)
          .backgroundColor(this.c.indigoSoft)
          .border({ width: 1, color: this.c.indigo }).borderRadius(9)
          .onClick(() => { this.openEdit(p); })
        Text('🗑')
          .fontSize(14).fontColor(this.c.red)
          .width(30).height(30).textAlign(TextAlign.Center)
          .backgroundColor(this.c.redSoft)
          .border({ width: 1, color: this.c.red }).borderRadius(9)
          .onClick(() => { this.openDel(p); })
      }
      .width('100%')
      .alignItems(VerticalAlign.Center)

      Text((this.tabIdx === 1 ? '🏁 ' : '') + (p.name.length > 0 ? p.name : (this.tabIdx === 1 ? '未命名赛事' : '未命名')))
        .fontSize(13.5).fontWeight(FontWeight.Bold)
        .fontColor(this.isExpired(p) ? this.c.ink3 : this.c.ink)
        .lineHeight(19).width('100%')
      if (p.description.trim().length > 0) {
        Text(p.description.trim().slice(0, 60))
          .fontSize(11).fontColor(this.c.ink3).lineHeight(16)
          .maxLines(1).textOverflow({ overflow: TextOverflow.Ellipsis }).width('100%')
      }
    }
    .padding({ left: 13, right: 13, top: 12, bottom: 12 })
    .backgroundColor(this.c.card2)
    .borderRadius(14)
    .border({ width: 1, color: this.c.line })
    .margin({ bottom: 9 })
    .width('100%')
    .alignItems(HorizontalAlign.Start)
    .onClick(() => {
      if (this.tabIdx === 0) {
        this.onOpenPlanDetail(p);
      }
    })
  }

  @Builder
  GroupTitle(text: string) {
    Row({ space: 7 }) {
      Text(text).fontSize(10.5).fontWeight(FontWeight.Bolder).fontColor(this.c.ink3)
      Divider().layoutWeight(1).color(this.c.line).strokeWidth(1)
    }
    .width('100%')
    .margin({ top: 4, bottom: 8 })
  }

  @Builder
  PlanPanel() {
    Column() {
      Flex({ wrap: FlexWrap.Wrap, justifyContent: FlexAlign.SpaceBetween, alignItems: ItemAlign.Center }) {
        WBtn({
          c: this.c, label: '➕ 添加训练', primary: true, small: true,
          onTap: () => { this.openNew(); }
        })
        Row({ space: 7 }) {
          WBtn({
            c: this.c, label: '📥 导出Excel', primary: false, small: true,
            onTap: () => { void this.exportExcel(); }
          })
          WBtn({
            c: this.c, label: '⬆️ 同步到网站', primary: false, small: true,
            onTap: () => { void this.syncToSite(); }
          })
          WBtn({
            c: this.c, label: '🔄 从网站同步', primary: false, small: true,
            onTap: () => { void this.reloadFromSite(); }
          })
        }
        .margin({ top: 4, bottom: 4 })
      }
      .width('100%')
      .margin({ bottom: 14 })

      this.YearBar()
      this.TypeBar()

      if (this.filtered().length === 0) {
        Text(this.listSource().length > 0 ? '当前筛选下暂无训练计划' : '暂无训练计划，请在上方表单新增一条')
          .fontSize(13).fontColor(this.c.ink3).textAlign(TextAlign.Center)
          .width('100%').padding({ top: 28, bottom: 28 })
      } else {
        if (this.groupFuture().length > 0) {
          this.GroupTitle('即将到来')
          ForEach(this.groupFuture(), (p: EventPlan) => {
            this.PlanRow(p)
          }, (p: EventPlan) => p.id)
        }
        if (this.groupPast().length > 0) {
          this.GroupTitle('已过期')
          ForEach(this.groupPast(), (p: EventPlan) => {
            this.PlanRow(p)
          }, (p: EventPlan) => p.id)
        }
      }
    }
    .padding({ left: 20, right: 20, top: 20, bottom: 20 })
    .backgroundColor(this.c.card)
    .borderRadius(26)
    .border({ width: 1, color: this.c.line })
    .width('100%')
    .alignItems(HorizontalAlign.Start)
  }

  @Builder
  RacePanel() {
    Column() {
      Flex({ wrap: FlexWrap.Wrap, justifyContent: FlexAlign.SpaceBetween, alignItems: ItemAlign.Center }) {
        WBtn({
          c: this.c, label: '➕ 添加赛事', primary: true, small: true,
          onTap: () => { this.openNew(); }
        })
        Row({ space: 7 }) {
          WBtn({
            c: this.c, label: '⬆️ 同步到网站', primary: false, small: true,
            onTap: () => { void this.syncToSite(); }
          })
          WBtn({
            c: this.c, label: '🔄 从网站同步', primary: false, small: true,
            onTap: () => { void this.reloadFromSite(); }
          })
        }
        .margin({ top: 4, bottom: 4 })
      }
      .width('100%')
      .margin({ bottom: 14 })

      this.YearBar()
      this.TypeBar()

      if (this.filtered().length === 0) {
        Text(this.listSource().length > 0 ? '当前筛选下暂无赛事' : '暂无赛事，请在上方表单新增一场，或在 intervals.icu 日历添加后点「从网站同步」')
          .fontSize(13).fontColor(this.c.ink3).textAlign(TextAlign.Center)
          .width('100%').padding({ top: 28, bottom: 28 })
      } else {
        if (this.groupFuture().length > 0) {
          this.GroupTitle('即将到来')
          ForEach(this.groupFuture(), (p: EventPlan) => {
            this.PlanRow(p)
          }, (p: EventPlan) => p.id)
        }
        if (this.groupPast().length > 0) {
          this.GroupTitle('已过期')
          ForEach(this.groupPast(), (p: EventPlan) => {
            this.PlanRow(p)
          }, (p: EventPlan) => p.id)
        }
      }
    }
    .padding({ left: 20, right: 20, top: 20, bottom: 20 })
    .backgroundColor(this.c.card)
    .borderRadius(26)
    .border({ width: 1, color: this.c.line })
    .width('100%')
    .alignItems(HorizontalAlign.Start)
  }

  @Builder
  FormDialog() {
    Column() {
      Scroll() {
        Column({ space: 12 }) {
          Row() {
            Text((this.formEditId.length > 0 ? '✎ ' : '➕ ') +
              (this.tabIdx === 0 ? (this.formEditId.length > 0 ? '编辑训练计划' : '新增训练计划')
                : (this.formEditId.length > 0 ? '编辑赛事' : '新增赛事')))
              .fontSize(20).fontWeight(FontWeight.Bolder).fontColor(this.c.ink)
            Blank()
            Text('✕').fontSize(15).fontColor(this.c.ink2)
              .width(32).height(32).textAlign(TextAlign.Center)
              .backgroundColor(this.c.card2).borderRadius(999)
              .border({ width: 1, color: this.c.line })
              .onClick(() => { this.closeForm(); })
          }.width('100%').alignItems(VerticalAlign.Center)

          Text(this.tabIdx === 0 ? '保存即写入 intervals.icu 日历'
            : '保存即写入 intervals.icu 日历 · 赛事自动成为首页倒计时并双向同步')
            .fontSize(12).fontColor(this.c.ink3).width('100%')

          if (this.tabIdx === 0) {
            Row({ space: 10 }) {
              Column({ space: 6 }) {
                Text('日期').fontSize(11.5).fontWeight(FontWeight.Bold).fontColor(this.c.ink2)
                TextInput({ text: this.fDate, placeholder: 'YYYY-MM-DD' })
                  .height(42).fontSize(13).fontColor(this.c.ink).backgroundColor(this.c.card2)
                  .border({ width: 1, color: this.c.line }).borderRadius(12)
                  .onChange((v: string) => { this.fDate = v; })
              }.layoutWeight(1).alignItems(HorizontalAlign.Start)
              Column({ space: 6 }) {
                Text('时间').fontSize(11.5).fontWeight(FontWeight.Bold).fontColor(this.c.ink2)
                TextInput({ text: this.fTime, placeholder: 'HH:MM' })
                  .height(42).fontSize(13).fontColor(this.c.ink).backgroundColor(this.c.card2)
                  .border({ width: 1, color: this.c.line }).borderRadius(12)
                  .onChange((v: string) => { this.fTime = v; })
              }.layoutWeight(1).alignItems(HorizontalAlign.Start)
            }.width('100%').alignItems(VerticalAlign.Top)

            Row({ space: 10 }) {
              Column({ space: 6 }) {
                Text('运动类型').fontSize(11.5).fontWeight(FontWeight.Bold).fontColor(this.c.ink2)
                Select(this.formTypeOptions())
                  .selected(this.formTypeIndex()).value(this.typeLabel(this.fType))
                  .font({ size: 13 }).fontColor(this.c.ink).backgroundColor(this.c.card2)
                  .border({ width: 1, color: this.c.line }).borderRadius(12).width('100%')
                  .onSelect((idx: number, _v: string) => {
                    const ks: Array<string> = this.formTypeKeys();
                    if (idx >= 0 && idx < ks.length) {
                      this.fType = ks[idx];
                    }
                  })
              }.layoutWeight(1).alignItems(HorizontalAlign.Start)
              Column({ space: 6 }) {
                Text('类别').fontSize(11.5).fontWeight(FontWeight.Bold).fontColor(this.c.ink2)
                Select(this.formCatOptions())
                  .selected(this.formCatIndex())
                  .value(this.fCategory === 'NOTE' ? '备注/休息' : '训练计划')
                  .font({ size: 13 }).fontColor(this.c.ink).backgroundColor(this.c.card2)
                  .border({ width: 1, color: this.c.line }).borderRadius(12).width('100%')
                  .onSelect((idx: number, _v: string) => { this.pickFormCat(idx); })
              }.layoutWeight(1).alignItems(HorizontalAlign.Start)
            }.width('100%').alignItems(VerticalAlign.Top)

            Column({ space: 6 }) {
              Text('关联赛事（可选 · 关联后删除赛事会一并删除此训练）')
                .fontSize(11.5).fontWeight(FontWeight.Bold).fontColor(this.c.ink2)
              Select(this.raceLinkOptions())
                .selected(this.raceLinkIndex())
                .value(this.fRaceId.length > 0 ? '已关联赛事' : '不关联赛事')
                .font({ size: 13 }).fontColor(this.c.ink).backgroundColor(this.c.card2)
                .border({ width: 1, color: this.c.line }).borderRadius(12).width('100%')
                .onSelect((idx: number, _v: string) => { this.pickRaceLink(idx); })
            }.width('100%').alignItems(HorizontalAlign.Start)

            WTextField({
              c: this.c, label: '训练主题', value: this.fName,
              hint: '如：有氧耐力跑 / 赛前唤醒', full: true,
              onChange: (v: string) => { this.fName = v; }
            })

            Column({ space: 6 }) {
              Text('训练内容 / 配速目标').fontSize(11.5).fontWeight(FontWeight.Bold).fontColor(this.c.ink2)
              TextArea({ text: this.fDesc, placeholder: '如：10km Z2 配速 6:05~6:53，心率≤162' })
                .height(110).fontSize(13).fontColor(this.c.ink).backgroundColor(this.c.card2)
                .border({ width: 1, color: this.c.line }).borderRadius(12).width('100%')
                .onChange((v: string) => { this.fDesc = v; })
            }.width('100%').alignItems(HorizontalAlign.Start)
          } else {
            WTextField({
              c: this.c, label: '赛事名称', value: this.fName,
              hint: '如：赣州马拉松', full: true,
              onChange: (v: string) => { this.fName = v; }
            })
            Row({ space: 10 }) {
              Column({ space: 6 }) {
                Text('比赛日期').fontSize(11.5).fontWeight(FontWeight.Bold).fontColor(this.c.ink2)
                TextInput({ text: this.fDate, placeholder: 'YYYY-MM-DD' })
                  .height(42).fontSize(13).fontColor(this.c.ink).backgroundColor(this.c.card2)
                  .border({ width: 1, color: this.c.line }).borderRadius(12)
                  .onChange((v: string) => { this.fDate = v; })
              }.layoutWeight(1).alignItems(HorizontalAlign.Start)
              Column({ space: 6 }) {
                Text('起跑时间').fontSize(11.5).fontWeight(FontWeight.Bold).fontColor(this.c.ink2)
                TextInput({ text: this.fTime, placeholder: 'HH:MM' })
                  .height(42).fontSize(13).fontColor(this.c.ink).backgroundColor(this.c.card2)
                  .border({ width: 1, color: this.c.line }).borderRadius(12)
                  .onChange((v: string) => { this.fTime = v; })
              }.layoutWeight(1).alignItems(HorizontalAlign.Start)
            }.width('100%').alignItems(VerticalAlign.Top)

            Row({ space: 10 }) {
              Column({ space: 6 }) {
                Text('赛事级别').fontSize(11.5).fontWeight(FontWeight.Bold).fontColor(this.c.ink2)
                Select(this.formCatOptions())
                  .selected(this.formCatIndex())
                  .value(this.fCategory === 'RACE_B' ? 'B 级赛事' : (this.fCategory === 'RACE_C' ? 'C 级赛事' : 'A 级赛事'))
                  .font({ size: 13 }).fontColor(this.c.ink).backgroundColor(this.c.card2)
                  .border({ width: 1, color: this.c.line }).borderRadius(12).width('100%')
                  .onSelect((idx: number, _v: string) => { this.pickFormCat(idx); })
              }.layoutWeight(1).alignItems(HorizontalAlign.Start)
              Column({ space: 6 }) {
                Text('运动类型').fontSize(11.5).fontWeight(FontWeight.Bold).fontColor(this.c.ink2)
                Select(this.formTypeOptions())
                  .selected(this.formTypeIndex()).value(this.typeLabel(this.fType))
                  .font({ size: 13 }).fontColor(this.c.ink).backgroundColor(this.c.card2)
                  .border({ width: 1, color: this.c.line }).borderRadius(12).width('100%')
                  .onSelect((idx: number, _v: string) => {
                    const ks: Array<string> = this.formTypeKeys();
                    if (idx >= 0 && idx < ks.length) {
                      this.fType = ks[idx];
                    }
                  })
              }.layoutWeight(1).alignItems(HorizontalAlign.Start)
            }.width('100%').alignItems(VerticalAlign.Top)

            WTextField({
              c: this.c, label: '地点 / 目标备注', value: this.fDesc,
              hint: '如：赣州 · 目标 4 小时完赛', full: true,
              onChange: (v: string) => { this.fDesc = v; }
            })
          }

          Row({ space: 10 }) {
            Text('清空')
              .fontSize(13).fontWeight(FontWeight.Bold).fontColor(this.c.ink2)
              .textAlign(TextAlign.Center).height(42).layoutWeight(1)
              .backgroundColor(this.c.card2).borderRadius(11)
              .border({ width: 1, color: this.c.line })
              .onClick(() => {
                this.fName = '';
                this.fDesc = '';
                this.fDate = this.today();
                this.fTime = '07:00';
                this.fType = 'Run';
                this.fCategory = this.tabIdx === 0 ? 'WORKOUT' : 'RACE_A';
                this.fRaceId = '';
              })
            Text(this.busy ? '⏳ 写入中…'
              : (this.formEditId.length > 0
                ? (this.tabIdx === 0 ? '💾 更新计划' : '💾 更新赛事')
                : (this.tabIdx === 0 ? '💾 保存并写入日历' : '💾 保存赛事并写入日历')))
              .fontSize(13).fontWeight(FontWeight.Bold).fontColor('#FFFFFF')
              .textAlign(TextAlign.Center).height(42).layoutWeight(2)
              .backgroundColor(this.c.indigo).borderRadius(11)
              .onClick(() => { if (!this.busy) { void this.saveForm(); } })
          }
          .width('100%')
          .margin({ top: 6 })
        }
        .padding(24)
        .backgroundColor(this.c.card)
        .alignItems(HorizontalAlign.Start)
      }
      .scrollBar(BarState.Off)
      .borderRadius(26)
      .constraintSize({ maxHeight: '88%' })
      .onClick(() => {})
    }
    .width('100%').height('100%')
    .backgroundColor('rgba(15,23,42,0.55)')
    .justifyContent(FlexAlign.Center)
    .padding(20)
    .onClick(() => { this.closeForm(); })
  }

  @Builder
  GenDialog() {
    Column() {
      Scroll() {
        Column({ space: 12 }) {
          Row() {
            Text('📅 训练计划安排').fontSize(20).fontWeight(FontWeight.Bolder).fontColor(this.c.ink)
            Blank()
            Text('✕').fontSize(15).fontColor(this.c.ink2)
              .width(32).height(32).textAlign(TextAlign.Center)
              .backgroundColor(this.c.card2).borderRadius(999)
              .border({ width: 1, color: this.c.line })
              .onClick(() => { this.closeGen(); })
          }.width('100%').alignItems(VerticalAlign.Center)

          Text('✨ AI 将参考比赛目标与近期同类运动配速，生成逐节备赛课表')
            .fontSize(12).fontColor(this.c.ink3).width('100%')

          if (this.genRace !== undefined) {
            Row({ space: 10 }) {
              Text('🏁').fontSize(22)
              Column({ space: 2 }) {
                Text((this.genRace as EventPlan).name.length > 0 ? (this.genRace as EventPlan).name : '赛事')
                  .fontSize(13.5).fontWeight(FontWeight.Bold).fontColor(this.c.ink)
                Text((this.genRace as EventPlan).date + ' · ' +
                  this.catLabel(this.genRace as EventPlan) + ' · ' +
                  this.typeLabel((this.genRace as EventPlan).type))
                  .fontSize(11).fontColor(this.c.ink3)
              }.layoutWeight(1).alignItems(HorizontalAlign.Start)
            }
            .width('100%')
            .padding(12)
            .backgroundColor(this.c.indigoSoft)
            .borderRadius(12)
          }

          Row({ space: 10 }) {
            Column({ space: 6 }) {
              Text('起始日期').fontSize(11.5).fontWeight(FontWeight.Bold).fontColor(this.c.ink2)
              TextInput({ text: this.genStart, placeholder: 'YYYY-MM-DD' })
                .height(42).fontSize(13).fontColor(this.c.ink).backgroundColor(this.c.card2)
                .border({ width: 1, color: this.c.line }).borderRadius(12)
                .onChange((v: string) => { this.genStart = v; })
            }.layoutWeight(1).alignItems(HorizontalAlign.Start)
            Column({ space: 6 }) {
              Text('每周训练次数').fontSize(11.5).fontWeight(FontWeight.Bold).fontColor(this.c.ink2)
              Select(this.genFreqOptions())
                .selected(this.genFreq - 2).value(String(this.genFreq) + ' 次')
                .font({ size: 13 }).fontColor(this.c.ink).backgroundColor(this.c.card2)
                .border({ width: 1, color: this.c.line }).borderRadius(12).width('100%')
                .onSelect((idx: number, _v: string) => { this.genFreq = idx + 2; })
            }.layoutWeight(1).alignItems(HorizontalAlign.Start)
          }.width('100%').alignItems(VerticalAlign.Top)

          Row({ space: 10 }) {
            Column({ space: 6 }) {
              Text('训练强度').fontSize(11.5).fontWeight(FontWeight.Bold).fontColor(this.c.ink2)
              Select(this.genIntensityOptions())
                .selected(this.genIntensityIndex())
                .value(this.genIntensity === 'easy' ? '轻松为主' : (this.genIntensity === 'hard' ? '强度较高' : '均衡'))
                .font({ size: 13 }).fontColor(this.c.ink).backgroundColor(this.c.card2)
                .border({ width: 1, color: this.c.line }).borderRadius(12).width('100%')
                .onSelect((idx: number, _v: string) => { this.pickGenIntensity(idx); })
            }.layoutWeight(1).alignItems(HorizontalAlign.Start)
            Column({ space: 6 }) {
              Text('长距离安排在').fontSize(11.5).fontWeight(FontWeight.Bold).fontColor(this.c.ink2)
              Select(this.genLongDayOptions())
                .selected(this.genLongDayIndex())
                .value(this.genLongDayLabel())
                .font({ size: 13 }).fontColor(this.c.ink).backgroundColor(this.c.card2)
                .border({ width: 1, color: this.c.line }).borderRadius(12).width('100%')
                .onSelect((idx: number, _v: string) => { this.pickGenLongDay(idx); })
            }.layoutWeight(1).alignItems(HorizontalAlign.Start)
          }.width('100%').alignItems(VerticalAlign.Top)

          Column({ space: 6 }) {
            Text('赛前减量').fontSize(11.5).fontWeight(FontWeight.Bold).fontColor(this.c.ink2)
            Select(this.genTaperOptions())
              .selected(this.genTaper)
              .value(this.genTaper === 0 ? '不减量' : (this.genTaper === 1 ? '最后 1 周减量' : '最后 2 周减量'))
              .font({ size: 13 }).fontColor(this.c.ink).backgroundColor(this.c.card2)
              .border({ width: 1, color: this.c.line }).borderRadius(12).width('100%')
              .onSelect((idx: number, _v: string) => { this.genTaper = idx; })
          }.width('100%').alignItems(HorizontalAlign.Start)

          WTextField({
            c: this.c, label: '比赛目标（选填）', value: this.genGoal,
            hint: '例如 3:30 完赛 / 4:30每公里 / 180W', full: true,
            onChange: (v: string) => { this.genGoal = v; }
          })

          Text(this.genPreview())
            .fontSize(11).fontColor(this.c.ink2).lineHeight(17)
            .padding(10).width('100%')
            .backgroundColor(this.c.indigoSoft).borderRadius(10)

          Row({ space: 10 }) {
            Text('关闭，暂不创建')
              .fontSize(13).fontWeight(FontWeight.Bold).fontColor(this.c.ink2)
              .textAlign(TextAlign.Center).height(42).layoutWeight(1)
              .backgroundColor(this.c.card2).borderRadius(11)
              .border({ width: 1, color: this.c.line })
              .onClick(() => { this.closeGen(); })
            Text(this.busy ? '⏳ 生成并写入中…' : '⚡ 一键生成并同步')
              .fontSize(13).fontWeight(FontWeight.Bold).fontColor('#FFFFFF')
              .textAlign(TextAlign.Center).height(42).layoutWeight(1)
              .backgroundColor(this.c.indigo).borderRadius(11)
              .onClick(() => { if (!this.busy) { void this.runGen(); } })
          }.width('100%').margin({ top: 6 })
        }
        .padding(24)
        .backgroundColor(this.c.card)
        .alignItems(HorizontalAlign.Start)
      }
      .scrollBar(BarState.Off)
      .borderRadius(26)
      .constraintSize({ maxHeight: '88%' })
      .onClick(() => {})
    }
    .width('100%').height('100%')
    .backgroundColor('rgba(15,23,42,0.55)')
    .justifyContent(FlexAlign.Center)
    .padding(20)
    .onClick(() => { this.closeGen(); })
  }

  @Builder
  DelDialog() {
    if (this.delTarget !== undefined) {
      Column() {
        Column({ space: 10 }) {
          Text(this.isRace(this.delTarget as EventPlan) ? '⚠️ 删除赛事（含关联训练计划）' : '⚠️ 删除训练计划')
            .fontSize(16).fontWeight(FontWeight.Bolder).fontColor(this.c.ink).width('100%')
          Text(this.isRace(this.delTarget as EventPlan)
            ? ('你正在删除赛事「' + (this.delTarget as EventPlan).name + '」。其名下自动生成的训练计划会一并删除，并同步从 intervals.icu 日历移除，操作不可撤销。')
            : ('你正在删除训练计划「' + (this.delTarget as EventPlan).name + '」。将同步从 intervals.icu 日历删除，操作不可撤销。'))
            .fontSize(12.5).fontColor(this.c.ink3).lineHeight(19).width('100%')
          Row({ space: 10 }) {
            Text('取消').fontSize(13).fontWeight(FontWeight.Bold).fontColor(this.c.ink2)
              .textAlign(TextAlign.Center).height(40).layoutWeight(1)
              .backgroundColor(this.c.card2).borderRadius(11)
              .border({ width: 1, color: this.c.line })
              .onClick(() => { this.closeDel(); })
            Text('删除').fontSize(13).fontWeight(FontWeight.Bold).fontColor('#FFFFFF')
              .textAlign(TextAlign.Center).height(40).layoutWeight(1)
              .backgroundColor(this.c.red).borderRadius(11)
              .onClick(() => { void this.confirmDelete(); })
          }.width('100%').margin({ top: 8 })
        }
        .padding(24)
        .backgroundColor(this.c.card)
        .borderRadius(24)
        .width('86%')
        .onClick(() => {})
      }
      .width('100%').height('100%')
      .backgroundColor('rgba(15,23,42,0.55)')
      .justifyContent(FlexAlign.Center)
      .onClick(() => { this.closeDel(); })
    }
  }

  build() {
    Stack() {
      Column() {
        Scroll() {
          Column() {
            this.TabSwitch()
            if (this.aiEnabled) {
              AiCard({ c: this.c, title: 'AI 训练建议', endpoint: '/api/ai/advice', autoLoad: true })
            }
            if (this.tabIdx === 0) {
              this.PlanPanel()
            } else {
              this.RacePanel()
            }
          }
          .padding({ left: 14, right: 14, top: 10, bottom: 40 })
          .width('100%')
        }
        .scrollBar(BarState.Off)
        .width('100%')
        .layoutWeight(1)
      }
      .width('100%').height('100%')

      if (this.toast.length > 0) {
        Column() {
          Text(this.toast).fontSize(12).fontWeight(FontWeight.Bold).fontColor('#FFFFFF')
            .backgroundColor('rgba(15,23,42,0.86)')
            .padding({ left: 14, right: 14, top: 8, bottom: 8 }).borderRadius(999)
            .maxLines(2).textOverflow({ overflow: TextOverflow.Ellipsis })
        }
        .width('100%').padding({ left: 16, right: 16 })
        .alignItems(HorizontalAlign.Center)
        .position({ x: 0, y: '86%' })
        .onClick(() => { this.toast = ''; })
      }

      if (this.showForm) {
        this.FormDialog()
      }
      if (this.showGen) {
        this.GenDialog()
      }
      this.DelDialog()
    }
    .width('100%').height('100%')
  }
}
