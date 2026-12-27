import { PaletteColors, SPORT_ICON } from '../common/Constants';
import { fmtKm, fmtNum, fmtDurClock, fmtDurHm, fmtPace } from '../common/Format';
import { JsonObj, getStr, getNum, getBool, getArr, getObj, getStrArr, hasKey, keysOf } from '../common/JsonUtil';
import { Activity } from '../data/Models';
import { ApiClient } from '../data/ApiClient';
import { ImageService } from '../data/ImageService';
import { DataRepository } from '../data/DataRepository';
import { AuthImage, StateBox } from '../components/CommonComponents';
import { AiCard } from '../components/AiCard';
import { SharePanel } from '../components/SharePanel';

interface RaceImgSlotParams {
  kind: string;
  label: string;
  ico: string;
}

interface InsightItem {
  label: string;
  value: string;
  note: string;
}

interface ZoneItem {
  name: string;
  sec: number;
  pct: number;
}

/** 活动详情（原生完整页）：核心指标、心率/配速区间、进阶分析、功率、分段、照片、赛事标记、纪念图、成绩证书识别、AI 卡、数据长图 */
@Component
export struct ActivityDetailView {
  @Prop c: PaletteColors;
  @Prop activity: Activity;
  @Prop gears: Array<JsonObj> = [];
  @Prop aiEnabled: boolean = false;
  @Prop aiVisionReady: boolean = false;
  onClose: () => void = () => {};
  onReload: () => void = () => {};

  @State detail: JsonObj = {} as JsonObj;
  @State loaded: boolean = false;
  @State ok: boolean = false;
  @State errText: string = '';
  @State toast: string = '';
  @State imgTick: number = 0;

  @State raceName: string = '';
  @State showRaceModal: boolean = false;
  @State raceInput: string = '';
  @State showGearPick: boolean = false;

  @State rrRank: string = '';
  @State rrGroup: string = '';
  @State rrNet: string = '';
  @State rrGun: string = '';
  @State rrNote: string = '';
  @State rrSource: string = '';
  @State recognizing: boolean = false;
  @State savingRR: boolean = false;

  @State bigPath: string = '';
  @State bigDelPath: string = '';
  @State showShare: boolean = false;

  aboutToAppear(): void {
    void this.load();
  }

  private async load(): Promise<void> {
    try {
      const r: JsonObj = await ApiClient.getInstance().get('/api/activity/' + encodeURIComponent(this.activity.id));
      if (!getBool(r, 'ok')) {
        this.errText = getStr(r, 'error', '加载失败');
        this.ok = false;
      } else {
        this.detail = getObj(r, 'detail');
        this.ok = true;
        this.raceName = getStr(this.detail, 'race');
        this.initResult(getObj(this.detail, 'race_result'));
        this.imgTick++;
      }
    } catch (e) {
      this.errText = e instanceof Error ? e.message : '加载失败';
      this.ok = false;
    }
    this.loaded = true;
  }

  private initResult(res: JsonObj): void {
    if (Object.keys(res).length === 0) {
      this.rrRank = '';
      this.rrGroup = '';
      this.rrNet = '';
      this.rrGun = '';
      this.rrNote = '';
      this.rrSource = '';
      return;
    }
    this.rrRank = getStr(res, 'rank');
    this.rrGroup = getStr(res, 'group');
    this.rrNet = getStr(res, 'net_time');
    this.rrGun = getStr(res, 'gun_time');
    this.rrNote = getStr(res, 'note');
    this.rrSource = getStr(res, 'source');
  }

  private isDist(): boolean {
    return getBool(this.detail, 'distance_sport');
  }

  private paceUnit(): string {
    return getStr(this.detail, 'pace_unit');
  }

  private isSpeedType(): boolean {
    const p: string = this.paceUnit();
    return p === 'km/h' || p === 'min/500m';
  }

  private dv(key: string): string {
    return getStr(this.detail, key);
  }

  private dn(key: string): number {
    return getNum(this.detail, key);
  }

  private metrics(): Array<Array<string>> {
    const out: Array<Array<string>> = [];
    const add = (v: string, l: string): void => {
      if (v.length > 0 && v !== '--') {
        out.push([v, l]);
      }
    };
    if (this.isDist()) {
      add(this.dn('km') > 0 ? fmtNum(this.dn('km'), 2) + ' km' : '', '距离');
      if (this.isSpeedType()) {
        add(this.dn('avg_speed_kmh') > 0 ? fmtNum(this.dn('avg_speed_kmh'), 1) + ' km/h' : '', '平均速度');
      } else {
        add(this.dv('avg_pace'), '平均配速 /' + (this.paceUnit().indexOf('/') >= 0 ? this.paceUnit().split('/')[1] : 'km'));
      }
      add(this.dn('max_speed_kmh') > 0 ? fmtNum(this.dn('max_speed_kmh'), 1) + ' km/h' : '', '最高速度');
      add(this.dn('elevation') > 0 ? fmtNum(this.dn('elevation'), 1) + ' m' : '', '累计爬升');
      add(this.dn('elevation_loss') > 0 ? fmtNum(this.dn('elevation_loss'), 1) + ' m' : '', '累计下降');
      add(this.dv('altitude_range'), '海拔范围');
      add(this.dn('cadence') > 0 ? String(this.dn('cadence')) + ' spm' : '', '平均步频');
      add(this.dn('stride') > 0 ? fmtNum(this.dn('stride'), 2) + ' m' : '', '平均步幅');
    }
    add(this.dn('tss') > 0 ? fmtNum(this.dn('tss')) : '', 'TSS 负荷');
    add(this.dn('duration_s') > 0 ? fmtDurClock(this.dn('duration_s')) : '', '运动时长');
    const el: number = this.dn('elapsed_s');
    const ds: number = this.dn('duration_s');
    add(el > 0 && Math.abs(el - ds) > 60 ? fmtDurClock(el) : '', '经过时间');
    add(this.dn('avg_hr') > 0 ? fmtNum(this.dn('avg_hr')) + ' bpm' : '', '平均心率');
    add(this.dn('max_hr') > 0 ? fmtNum(this.dn('max_hr')) + ' bpm' : '', '最大心率');
    add(this.dn('calories') > 0 ? fmtNum(this.dn('calories')) + ' kcal' : '', '消耗');
    add(this.dn('intensity') > 0 ? fmtNum(this.dn('intensity'), 1) : '', '强度系数');
    add(this.dn('trimp') > 0 ? fmtNum(this.dn('trimp')) : '', 'TRIMP');
    const full: number = Math.floor(out.length / 3) * 3;
    if (full > 0 && full < out.length) {
      return out.slice(0, full);
    }
    return out;
  }

  private zones(): Array<ZoneItem> {
    const arr: Array<JsonObj> = getArr(this.detail, 'zones');
    const out: Array<ZoneItem> = [];
    for (let i = 0; i < arr.length; i++) {
      out.push({
        name: getStr(arr[i], 'name', 'Z' + String(i + 1)),
        sec: getNum(arr[i], 'sec'),
        pct: getNum(arr[i], 'pct')
      });
    }
    return out;
  }

  private paceZones(): Array<ZoneItem> {
    const arr: Array<JsonObj> = getArr(this.detail, 'pace_zones');
    const out: Array<ZoneItem> = [];
    for (let i = 0; i < arr.length; i++) {
      out.push({
        name: getStr(arr[i], 'name', 'Z' + String(i + 1)),
        sec: getNum(arr[i], 'sec'),
        pct: getNum(arr[i], 'pct')
      });
    }
    return out;
  }

  private zoneColor(i: number): string {
    const arr: Array<string> = ['#94a3b8', '#06b6d4', '#10b981', '#f59e0b', '#ef4444', '#ec4899', '#8b5cf6'];
    return arr[i % arr.length];
  }

  private insightItems(): Array<InsightItem> {
    const a: JsonObj = getObj(this.detail, 'analysis');
    const out: Array<InsightItem> = [];
    const speedType: boolean = this.isSpeedType();
    if (this.isDist() && hasKey(a, 'fastest_km')) {
      const f: JsonObj = getObj(a, 'fastest_km');
      const s: JsonObj = getObj(a, 'slowest_km');
      const fv: string = speedType ? (getStr(f, 'speed_kmh', '--') + ' km/h') : getStr(f, 'pace', '--');
      const sv: string = speedType ? (getStr(s, 'speed_kmh', '--') + ' km/h') : getStr(s, 'pace', '--');
      out.push({
        label: speedType ? '最慢 / 最快公里速度' : '最慢 / 最快公里',
        value: '最慢 ' + sv + ' / 最快 ' + fv,
        note: '第 ' + getStr(s, 'km', '--') + ' km 最慢 · 第 ' + getStr(f, 'km', '--') + ' km 最快'
      });
    }
    if (this.isDist() && hasKey(a, 'first_half_pace')) {
      const fv: string = speedType ? (getStr(a, 'first_half_speed_kmh', '--') + ' km/h') : getStr(a, 'first_half_pace', '--');
      const sv: string = speedType ? (getStr(a, 'second_half_speed_kmh', '--') + ' km/h') : getStr(a, 'second_half_pace', '--');
      let note: string = '前后持平';
      if (speedType) {
        const d: number = getNum(a, 'split_delta_kmh');
        note = d > 0 ? ('后程快 ' + String(d) + ' km/h') : (d < 0 ? ('后程慢 ' + String(-d) + ' km/h') : '前后持平');
      } else {
        const d: number = getNum(a, 'split_delta_sec');
        note = d > 0 ? ('后程慢 ' + String(d) + ' 秒/km') : (d < 0 ? ('后程快 ' + String(-d) + ' 秒/km') : '前后持平');
      }
      out.push({
        label: '前半程 / 后半程' + (speedType ? '速度' : '配速'),
        value: '前半 ' + fv + ' / 后半 ' + sv, note: note
      });
    }
    if (this.isDist() && hasKey(a, 'hr_drift')) {
      const drift: number = getNum(a, 'hr_drift');
      out.push({
        label: '心率漂移（后半程 − 前半程）',
        value: (drift > 0 ? '+' : '') + String(drift) + ' bpm',
        note: String(getNum(a, 'hr_first_half')) + ' → ' + String(getNum(a, 'hr_second_half')) + ' bpm' +
          (drift > 5 ? ' · 漂移偏大，注意有氧基础' : '')
      });
    }
    if (!this.isDist()) {
      const segs: Array<JsonObj> = getArr(a, 'hr_segments');
      if (segs.length > 0) {
        let hi: JsonObj = segs[0];
        let lo: JsonObj = segs[0];
        for (let i = 1; i < segs.length; i++) {
          if (getNum(segs[i], 'hr') > getNum(hi, 'hr')) {
            hi = segs[i];
          }
          if (getNum(segs[i], 'hr') < getNum(lo, 'hr')) {
            lo = segs[i];
          }
        }
        out.push({
          label: '时段心率分布',
          value: String(getNum(hi, 'hr')) + ' / ' + String(getNum(lo, 'hr')) + ' bpm',
          note: '第 ' + String(getNum(hi, 'min')) + ' 分钟最高 · 第 ' + String(getNum(lo, 'min')) + ' 分钟最低'
        });
      }
    }
    return out;
  }

  private splitType(): string {
    return getStr(getObj(this.detail, 'analysis'), 'split_type');
  }

  private splits(): Array<JsonObj> {
    return getArr(this.detail, 'splits');
  }

  private hrSegments(): Array<JsonObj> {
    return getArr(getObj(this.detail, 'analysis'), 'hr_segments');
  }

  private hasPhoto(idx: number): boolean {
    const ph: Array<JsonObj> = getArr(this.detail, 'photos');
    if (idx >= ph.length) {
      return false;
    }
    const v: Object | undefined = ph[idx];
    if (typeof v === 'boolean') {
      return v as boolean;
    }
    if (typeof v === 'number') {
      return (v as number) !== 0;
    }
    return false;
  }

  private hasRaceImg(kind: string): boolean {
    return getBool(getObj(this.detail, 'race_images'), kind);
  }

  private gearObj(): JsonObj {
    return getObj(this.detail, 'gear');
  }

  private gearLabel(): string {
    const g: JsonObj = this.gearObj();
    const alias: string = getStr(g, 'alias');
    return alias.length > 0 ? alias : getStr(g, 'name');
  }

  private async saveRace(): Promise<void> {
    const nm: string = this.raceInput.trim();
    if (nm.length === 0) {
      this.toast = '赛事名称不能为空';
      return;
    }
    try {
      await ApiClient.getInstance().post('/api/race', {
        'id': this.activity.id, 'name': nm, 'action': 'set'
      });
      this.raceName = nm;
      this.showRaceModal = false;
      this.toast = '✅ 已标记为赛事并同步到网站';
      this.onReload();
    } catch (e) {
      this.toast = '保存失败：' + (e instanceof Error ? e.message : String(e));
    }
  }

  private async unsetRace(): Promise<void> {
    try {
      await ApiClient.getInstance().post('/api/race', { 'id': this.activity.id, 'action': 'unset' });
      this.raceName = '';
      this.toast = '已取消赛事标记';
      this.onReload();
    } catch (e) {
      this.toast = e instanceof Error ? e.message : '取消失败';
    }
  }

  private async assignGear(gid: string): Promise<void> {
    try {
      await ApiClient.getInstance().post('/api/gear/assign', {
        'activity_id': this.activity.id, 'gear_id': gid
      });
      this.showGearPick = false;
      this.toast = '✅ 装备已关联并写回 intervals.icu';
      await this.load();
      this.onReload();
    } catch (e) {
      this.toast = '关联失败：' + (e instanceof Error ? e.message : String(e));
    }
  }

  private async uploadPhoto(idx: number): Promise<void> {
    try {
      const ok: boolean = await ImageService.uploadActivityPhoto(this.activity.id, idx);
      if (ok) {
        this.toast = '✅ 照片已保存';
        await this.load();
        this.onReload();
      }
    } catch (e) {
      this.toast = e instanceof Error ? e.message : '上传失败';
    }
  }

  private async deletePhoto(idx: number): Promise<void> {
    try {
      await ApiClient.getInstance().del('/api/activity/photo/' + encodeURIComponent(this.activity.id) + '/' + String(idx));
      this.toast = '照片已删除';
      await this.load();
      this.onReload();
    } catch (e) {
      this.toast = e instanceof Error ? e.message : '删除失败';
    }
  }

  private async uploadRaceImg(kind: string): Promise<void> {
    try {
      const ok: boolean = await ImageService.uploadRaceImage(this.activity.id, kind);
      if (ok) {
        this.toast = '✅ ' + (kind === 'cert' ? '成绩证书' : '奖牌') + '已保存';
        await this.load();
        this.onReload();
      }
    } catch (e) {
      this.toast = e instanceof Error ? e.message : '上传失败';
    }
  }

  private async deleteRaceImg(kind: string): Promise<void> {
    try {
      await ApiClient.getInstance().del('/api/activity/race-image/' + encodeURIComponent(this.activity.id) + '/' + kind);
      this.toast = (kind === 'cert' ? '成绩证书' : '奖牌') + '已删除';
      await this.load();
      this.onReload();
    } catch (e) {
      this.toast = e instanceof Error ? e.message : '删除失败';
    }
  }

  private async recognize(): Promise<void> {
    if (this.recognizing) {
      return;
    }
    if (!this.hasRaceImg('cert')) {
      this.toast = '请先上传成绩证书图片';
      return;
    }
    this.recognizing = true;
    this.toast = '⏳ 正在识别证书…';
    try {
      const r: JsonObj = await ApiClient.getInstance().post('/api/activity/race-result/recognize', { 'id': this.activity.id });
      if (!getBool(r, 'ok')) {
        this.toast = '识别失败：' + getStr(r, 'error', '未知错误');
      } else {
        const v: JsonObj = getObj(r, 'result');
        this.rrRank = getStr(v, 'rank', this.rrRank);
        this.rrGroup = getStr(v, 'group', this.rrGroup);
        this.rrNet = getStr(v, 'net_time', this.rrNet);
        this.rrGun = getStr(v, 'gun_time', this.rrGun);
        this.rrNote = getStr(v, 'note', this.rrNote);
        this.rrSource = 'recognize';
        this.toast = '✅ 已识别证书成绩，请核对后点「保存成绩」';
      }
    } catch (e) {
      this.toast = '识别失败：' + (e instanceof Error ? e.message : String(e));
    }
    this.recognizing = false;
  }

  private async saveRaceResult(): Promise<void> {
    if (this.savingRR) {
      return;
    }
    if ((this.rrRank + this.rrGroup + this.rrNet + this.rrGun + this.rrNote).trim().length === 0) {
      this.toast = '请至少填写一项成绩';
      return;
    }
    this.savingRR = true;
    try {
      const r: JsonObj = await ApiClient.getInstance().post('/api/activity/race-result', {
        'id': this.activity.id, 'rank': this.rrRank, 'group': this.rrGroup,
        'net_time': this.rrNet, 'gun_time': this.rrGun, 'race_name': this.raceName,
        'note': this.rrNote, 'source': 'manual'
      });
      if (getBool(r, 'ok')) {
        this.initResult(getObj(r, 'result'));
        this.toast = '✅ 成绩已保存，赛事复盘将引用这些数据';
        this.onReload();
      } else {
        this.toast = getStr(r, 'error', '保存失败');
      }
    } catch (e) {
      this.toast = '保存失败：' + (e instanceof Error ? e.message : String(e));
    }
    this.savingRR = false;
  }

  private async clearRaceResult(): Promise<void> {
    try {
      await ApiClient.getInstance().del('/api/activity/race-result/' + encodeURIComponent(this.activity.id));
      this.initResult({} as JsonObj);
      this.toast = '成绩已清除';
    } catch (e) {
      this.toast = e instanceof Error ? e.message : '清除失败';
    }
  }

  private async deleteBig(): Promise<void> {
    if (this.bigDelPath.length === 0) {
      return;
    }
    try {
      await ApiClient.getInstance().del(this.bigDelPath);
      this.bigPath = '';
      this.bigDelPath = '';
      this.toast = '已删除';
      await this.load();
      this.onReload();
    } catch (e) {
      this.toast = e instanceof Error ? e.message : '删除失败';
    }
  }

  @Builder
  RaceImgSlot(p: RaceImgSlotParams) {
    if (this.hasRaceImg(p.kind)) {
      Stack({ alignContent: Alignment.TopEnd }) {
        Column() {
          AuthImage({
            c: this.c,
            path: '/api/activity/race-image/' + encodeURIComponent(this.activity.id) + '/' + p.kind + '/thumb?t=' + String(this.imgTick),
            imgWidth: 128, imgHeight: 96, radius: 10
          })
        }
        .onClick(() => {
          this.bigPath = '/api/activity/race-image/' + encodeURIComponent(this.activity.id) + '/' + p.kind + '?t=' + String(this.imgTick);
          this.bigDelPath = '/api/activity/race-image/' + encodeURIComponent(this.activity.id) + '/' + p.kind;
        })
        Text('✕').fontSize(10).fontColor('#FFFFFF').backgroundColor('#CC000000')
          .padding({ left: 5, right: 5, top: 1, bottom: 1 }).borderRadius(8)
          .onClick(() => { void this.deleteRaceImg(p.kind); })
      }
    } else {
      Column({ space: 4 }) {
        Text(p.ico).fontSize(24)
        Text('上传' + p.label).fontSize(10).fontColor(this.c.ink2)
      }
      .width(128).height(96).backgroundColor(this.c.card2).borderRadius(10)
      .border({ width: 1, color: this.c.line, style: BorderStyle.Dashed })
      .justifyContent(FlexAlign.Center)
      .onClick(() => { void this.uploadRaceImg(p.kind); })
    }
  }

  private pbMatch(pbObj: JsonObj): boolean {
    const best: JsonObj = getObj(pbObj, 'best');
    return this.activity.id.length > 0 && getStr(best, 'id') === this.activity.id;
  }

  /** 本场是否为 PB（类型桶/全部桶/各年度桶的最好成绩），用于决定是否展示「AI PB 点评」卡 */
  private isPbCandidate(): boolean {
    const d = DataRepository.getInstance().getDashboard();
    if (d === undefined) {
      return false;
    }
    const t: string = this.activity.type;
    const k: string = (t === 'VirtualRun' || t === 'TrailRun') ? 'Run' : t;
    if (this.pbMatch(getObj(getObj(d.bySport, k), 'pb'))) {
      return true;
    }
    if (this.pbMatch(getObj(getObj(d.bySport, 'ALL'), 'pb'))) {
      return true;
    }
    for (let i = 0; i < d.years.length; i++) {
      if (this.pbMatch(getObj(d.years[i], 'pb'))) {
        return true;
      }
    }
    return false;
  }

  build() {
    Column() {
      Row({ space: 8 }) {
        Text('‹').fontSize(28).fontColor(this.c.primary).width(28)
          .onClick(() => { this.onClose(); })
        Text(((SPORT_ICON[this.activity.type] ?? '🏅') + ' ' + this.dv('name')).trim())
          .fontSize(16).fontWeight(FontWeight.Bold).fontColor(this.c.ink).layoutWeight(1)
          .maxLines(1).textOverflow({ overflow: TextOverflow.Ellipsis })
        if (this.raceName.length > 0) {
          Text('🏁 赛事').fontSize(11).fontColor(this.c.red).backgroundColor(this.c.redSoft)
            .padding({ left: 8, right: 8, top: 3, bottom: 3 }).borderRadius(99)
        }
      }.width('100%').padding({ left: 10, right: 12, top: 8, bottom: 6 })

      if (!this.loaded) {
        StateBox({ c: this.c, text: '正在加载详细数据…', loading: true })
      } else if (!this.ok) {
        StateBox({ c: this.c, text: '加载失败：' + this.errText })
      } else {
        Scroll() {
          Column({ space: 12 }) {
            if (this.toast.length > 0) {
              Text(this.toast).fontSize(12).fontColor('#FFFFFF').backgroundColor(this.c.primary)
                .padding({ left: 10, right: 10, top: 6, bottom: 6 }).borderRadius(8).width('100%')
                .onClick(() => { this.toast = ''; })
            }

            // 标题区
            Column({ space: 5 }) {
              Text(this.dv('name').length > 0 ? this.dv('name') : '训练活动')
                .fontSize(19).fontWeight(FontWeight.Bold).fontColor(this.c.ink)
              Text(getStr(this.detail, 'type_icon', '🏅') + ' ' + getStr(this.detail, 'type_label', this.activity.type) +
                ' · ' + getStr(this.detail, 'date', this.activity.date).replace('T', ' ') +
                (this.dv('device').length > 0 ? (' · ' + this.dv('device')) : ''))
                .fontSize(11).fontColor(this.c.ink3)
              Row({ space: 8 }) {
                if (this.raceName.length === 0) {
                  Text('🏁 标赛事').fontSize(12).fontColor(this.c.primary).backgroundColor(this.c.primarySoft)
                    .padding({ left: 10, right: 10, top: 6, bottom: 6 }).borderRadius(99)
                    .onClick(() => {
                      this.raceInput = '';
                      this.showRaceModal = true;
                    })
                } else {
                  Text('🏁 ' + this.raceName + ' ✎').fontSize(12).fontColor(this.c.red).backgroundColor(this.c.redSoft)
                    .padding({ left: 10, right: 10, top: 6, bottom: 6 }).borderRadius(99)
                    .onClick(() => {
                      this.raceInput = this.raceName;
                      this.showRaceModal = true;
                    })
                  Text('✕').fontSize(12).fontColor(this.c.red).padding({ left: 6, right: 6, top: 6, bottom: 6 })
                    .onClick(() => { void this.unsetRace(); })
                }
                Text('👟 选装备').fontSize(12).fontColor(this.c.primary).backgroundColor(this.c.primarySoft)
                  .padding({ left: 10, right: 10, top: 6, bottom: 6 }).borderRadius(99)
                  .onClick(() => { this.showGearPick = true; })
                Text('🖼️ 生成数据图').fontSize(12).fontColor('#FFFFFF').backgroundColor(this.c.primary)
                  .padding({ left: 10, right: 10, top: 6, bottom: 6 }).borderRadius(99)
                  .onClick(() => { this.showShare = true; })
              }.width('100%')
            }
            .width('100%').padding(12).backgroundColor(this.c.card).borderRadius(16)
            .alignItems(HorizontalAlign.Start)

            // 装备行
            if (this.gearLabel().length > 0) {
              Row({ space: 8 }) {
                AuthImage({
                  c: this.c,
                  path: getBool(this.gearObj(), 'has_image')
                    ? ('/api/gear/image/' + encodeURIComponent(getStr(this.gearObj(), 'id')) + '?t=' + String(this.imgTick)) : '',
                  imgWidth: 34, imgHeight: 34, radius: 8
                })
                Text('👟 ' + this.gearLabel() + (getStr(this.gearObj(), 'name').length > 0 ? ('（' + getStr(this.gearObj(), 'name') + '）') : ''))
                  .fontSize(12).fontColor(this.c.ink).layoutWeight(1).maxLines(1)
                  .textOverflow({ overflow: TextOverflow.Ellipsis })
                Text('✎ 更换').fontSize(11).fontColor(this.c.primary)
                  .onClick(() => { this.showGearPick = true; })
              }.width('100%').padding(10).backgroundColor(this.c.card).borderRadius(12)
            }

            // 核心指标 3 列
            if (this.metrics().length > 0) {
              Column({ space: 6 }) {
                Text('核心指标').fontSize(13).fontWeight(FontWeight.Bold).fontColor(this.c.ink).width('100%')
                Flex({ wrap: FlexWrap.Wrap }) {
                  ForEach(this.metrics(), (kv: Array<string>) => {
                    Column({ space: 2 }) {
                      Text(kv[0]).fontSize(14).fontWeight(FontWeight.Bold).fontColor(this.c.ink).maxLines(1)
                        .textOverflow({ overflow: TextOverflow.Ellipsis })
                      Text(kv[1]).fontSize(10).fontColor(this.c.ink3).maxLines(1)
                    }
                    .width('32%').padding({ top: 8, bottom: 8, left: 4 })
                    .alignItems(HorizontalAlign.Start)
                  }, (kv: Array<string>) => kv[1])
                }.width('100%')
              }.width('100%').padding(12).backgroundColor(this.c.card).borderRadius(16)
              .alignItems(HorizontalAlign.Start)
            }

            // 心率区间
            if (this.zones().length > 0) {
              Column({ space: 6 }) {
                Text('心率区间分布').fontSize(13).fontWeight(FontWeight.Bold).fontColor(this.c.ink).width('100%')
                ForEach(this.zones(), (z: ZoneItem, i: number) => {
                  Row({ space: 7 }) {
                    Text(z.name).fontSize(11).fontColor(this.c.ink2).width(72).maxLines(1)
                    Stack() {
                      Row() {
                        Text('').height(10).borderRadius(99).backgroundColor(this.zoneColor(i))
                          .width(Math.min(100, Math.max(2, z.pct)) + '%')
                      }.width('100%')
                    }.layoutWeight(1).height(10).backgroundColor(this.c.card2).borderRadius(99)
                    Text(String(z.pct) + '%').fontSize(10).fontColor(this.c.ink2).width(34).textAlign(TextAlign.End)
                  }.width('100%')
                }, (z: ZoneItem, i: number) => z.name + String(i))
              }.width('100%').padding(12).backgroundColor(this.c.card).borderRadius(16)
              .alignItems(HorizontalAlign.Start)
            }

            // 配速区间
            if (this.paceZones().length > 0) {
              Column({ space: 6 }) {
                Text('配速区间分布').fontSize(13).fontWeight(FontWeight.Bold).fontColor(this.c.ink).width('100%')
                ForEach(this.paceZones(), (z: ZoneItem, i: number) => {
                  Row({ space: 7 }) {
                    Text(z.name).fontSize(11).fontColor(this.c.ink2).width(72).maxLines(1)
                    Stack() {
                      Row() {
                        Text('').height(10).borderRadius(99).backgroundColor(this.zoneColor(i + 1))
                          .width(Math.min(100, Math.max(2, z.pct)) + '%')
                      }.width('100%')
                    }.layoutWeight(1).height(10).backgroundColor(this.c.card2).borderRadius(99)
                    Text(String(z.pct) + '%').fontSize(10).fontColor(this.c.ink2).width(34).textAlign(TextAlign.End)
                  }.width('100%')
                }, (z: ZoneItem, i: number) => z.name + String(i))
              }.width('100%').padding(12).backgroundColor(this.c.card).borderRadius(16)
              .alignItems(HorizontalAlign.Start)
            }

            // 进阶分析
            if (this.insightItems().length > 0) {
              Column({ space: 8 }) {
                Text('进阶分析').fontSize(13).fontWeight(FontWeight.Bold).fontColor(this.c.ink).width('100%')
                ForEach(this.insightItems(), (it: InsightItem) => {
                  Column({ space: 3 }) {
                    Text(it.label).fontSize(11).fontColor(this.c.ink2).fontWeight(FontWeight.Medium)
                    Text(it.value).fontSize(15).fontWeight(FontWeight.Bold).fontColor(this.c.primary)
                    Text(it.note).fontSize(10).fontColor(this.c.ink3)
                  }
                  .width('100%').padding(10).backgroundColor(this.c.card2).borderRadius(10)
                  .alignItems(HorizontalAlign.Start)
                }, (it: InsightItem) => it.label)
                if (this.splitType().length > 0) {
                  Text('📊 策略：' + this.splitType() + (this.splitType().indexOf('负分段') >= 0 ? ' —— 后半程提速，执行很好 👍' : ''))
                    .fontSize(12).fontColor(this.c.ink).width('100%')
                    .padding(9).backgroundColor(this.c.primarySoft).borderRadius(10)
                }
              }.width('100%').padding(12).backgroundColor(this.c.card).borderRadius(16)
              .alignItems(HorizontalAlign.Start)
            }

            // 功率阈值
            if (this.dn('ftp') > 0 || getArr(this.detail, 'power_zones').length > 0) {
              Column({ space: 4 }) {
                Text('🚴 功率阈值').fontSize(13).fontWeight(FontWeight.Bold).fontColor(this.c.ink).width('100%')
                Text(this.dn('ftp') > 0 ? (String(this.dn('ftp')) + ' W') : '--')
                  .fontSize(15).fontWeight(FontWeight.Bold).fontColor(this.c.primary)
                Text('FTP 功能阈值功率' + (getArr(this.detail, 'power_zones').length > 0
                  ? (' · 功率区间 ' + getArr(this.detail, 'power_zones').map((x: JsonObj) => String(getNum(x, 'v'))).join(' / ') + ' W')
                  : ' · intervals.icu 未记录功率流'))
                  .fontSize(10).fontColor(this.c.ink3)
              }.width('100%').padding(12).backgroundColor(this.c.card).borderRadius(16)
              .alignItems(HorizontalAlign.Start)
            }

            // 分段
            if (this.splits().length > 0) {
              Column({ space: 6 }) {
                Text('每公里分段').fontSize(13).fontWeight(FontWeight.Bold).fontColor(this.c.ink).width('100%')
                Flex({ wrap: FlexWrap.Wrap }) {
                  ForEach(this.splits(), (s: JsonObj) => {
                    Column({ space: 1 }) {
                      Text(getBool(s, 'partial') ? ('末 ' + fmtNum(getNum(s, 'km'), 2) + ' km') : (String(getNum(s, 'km')) + ' km'))
                        .fontSize(9).fontColor(this.c.ink3)
                      Text(this.isSpeedType()
                        ? (getStr(s, 'speed_kmh', '--') + ' km/h')
                        : getStr(s, 'pace', fmtPace(getNum(s, 'sec'))))
                        .fontSize(12).fontWeight(FontWeight.Bold).fontColor(this.c.ink)
                      Text(String(getNum(s, 'hr')) + ' bpm').fontSize(9).fontColor(this.c.ink2)
                    }
                    .width('32%').padding({ top: 7, bottom: 7 }).margin({ right: '1%', bottom: 6 })
                    .backgroundColor(this.c.card2).borderRadius(9)
                  }, (s: JsonObj, i: number) => String(i))
                }.width('100%')
              }.width('100%').padding(12).backgroundColor(this.c.card).borderRadius(16)
              .alignItems(HorizontalAlign.Start)
            } else if (this.hrSegments().length > 0) {
              Column({ space: 6 }) {
                Text('时段心率（每 10 分钟）').fontSize(13).fontWeight(FontWeight.Bold).fontColor(this.c.ink).width('100%')
                Flex({ wrap: FlexWrap.Wrap }) {
                  ForEach(this.hrSegments(), (s: JsonObj, i: number) => {
                    Column({ space: 1 }) {
                      Text(String(getNum(s, 'min')) + ' 分').fontSize(9).fontColor(this.c.ink3)
                      Text(String(getNum(s, 'hr'))).fontSize(12).fontWeight(FontWeight.Bold).fontColor(this.c.ink)
                      Text('bpm').fontSize(9).fontColor(this.c.ink2)
                    }
                    .width('32%').padding({ top: 7, bottom: 7 }).margin({ right: '1%', bottom: 6 })
                    .backgroundColor(this.c.card2).borderRadius(9)
                  }, (s: JsonObj, i: number) => String(i))
                }.width('100%')
              }.width('100%').padding(12).backgroundColor(this.c.card).borderRadius(16)
              .alignItems(HorizontalAlign.Start)
            }

            // 本场瞬间照片
            Column({ space: 6 }) {
              Text('📷 本场瞬间 · 照片').fontSize(13).fontWeight(FontWeight.Bold).fontColor(this.c.ink).width('100%')
              Row({ space: 8 }) {
                ForEach([0, 1], (idx: number) => {
                  if (this.hasPhoto(idx)) {
                    Stack({ alignContent: Alignment.TopEnd }) {
                      Column() {
                        AuthImage({
                          c: this.c,
                          path: '/api/activity/photo/' + encodeURIComponent(this.activity.id) + '/' + String(idx) + '/thumb?t=' + String(this.imgTick),
                          imgWidth: 108, imgHeight: 108, radius: 10
                        })
                      }
                      .onClick(() => {
                        this.bigPath = '/api/activity/photo/' + encodeURIComponent(this.activity.id) + '/' + String(idx) + '?t=' + String(this.imgTick);
                        this.bigDelPath = '/api/activity/photo/' + encodeURIComponent(this.activity.id) + '/' + String(idx);
                      })
                      Text('✕').fontSize(10).fontColor('#FFFFFF').backgroundColor('#CC000000')
                        .padding({ left: 5, right: 5, top: 1, bottom: 1 }).borderRadius(8)
                        .onClick(() => { void this.deletePhoto(idx); })
                    }
                  } else {
                    Column({ space: 3 }) {
                      Text('＋').fontSize(24).fontColor(this.c.primary)
                      Text('上传照片').fontSize(10).fontColor(this.c.ink2)
                    }
                    .width(108).height(108).backgroundColor(this.c.primarySoft).borderRadius(10)
                    .border({ width: 1, color: this.c.line, style: BorderStyle.Dashed })
                    .justifyContent(FlexAlign.Center)
                    .onClick(() => { void this.uploadPhoto(idx); })
                  }
                }, (idx: number) => 'ph' + String(idx))
              }.width('100%')
              Text('每场最多 2 张 · 仅保存在本平台，不上传 intervals.icu').fontSize(10).fontColor(this.c.ink3)
            }.width('100%').padding(12).backgroundColor(this.c.card).borderRadius(16)
            .alignItems(HorizontalAlign.Start)

            // 赛事纪念图 + 成绩证书
            if (this.raceName.length > 0) {
              Column({ space: 8 }) {
                Text('🏅 赛事纪念 · 成绩与奖牌').fontSize(13).fontWeight(FontWeight.Bold).fontColor(this.c.ink).width('100%')
                Row({ space: 10 }) {
                  this.RaceImgSlot({ kind: 'cert', label: '成绩证书', ico: '📜' })
                  this.RaceImgSlot({ kind: 'medal', label: '奖牌', ico: '🏅' })
                }.width('100%')
                Text('上传成绩证书与奖牌照片 · 仅保存在本平台').fontSize(10).fontColor(this.c.ink3)

                // 成绩证书结构化字段
                Column({ space: 6 }) {
                  Row() {
                    Text('📜 成绩证书 · 复盘数据').fontSize(13).fontWeight(FontWeight.Bold).fontColor(this.c.ink)
                    Blank()
                    if (this.rrSource.length > 0) {
                      Text(this.rrSource === 'ai' ? 'AI 识别' : (this.rrSource === 'recognize' ? 'AI 识别（待保存）' : '手动填写'))
                        .fontSize(9).fontColor(this.c.primary).backgroundColor(this.c.primarySoft)
                        .padding({ left: 7, right: 7, top: 2, bottom: 2 }).borderRadius(99)
                    }
                  }.width('100%')
                  Row({ space: 6 }) {
                    Text('名次（净成绩）').fontSize(10).fontColor(this.c.ink3).width(88)
                    TextInput({ placeholder: '如 男子组第8名', text: this.rrRank }).layoutWeight(1).height(36).fontSize(12)
                      .backgroundColor(this.c.bg).borderRadius(8).onChange((v: string) => { this.rrRank = v; })
                  }.width('100%')
                  Row({ space: 6 }) {
                    Text('组别').fontSize(10).fontColor(this.c.ink3).width(88)
                    TextInput({ placeholder: '如 35-39岁', text: this.rrGroup }).layoutWeight(1).height(36).fontSize(12)
                      .backgroundColor(this.c.bg).borderRadius(8).onChange((v: string) => { this.rrGroup = v; })
                  }.width('100%')
                  Row({ space: 6 }) {
                    Text('净成绩').fontSize(10).fontColor(this.c.ink3).width(88)
                    TextInput({ placeholder: '如 01:56:01', text: this.rrNet }).layoutWeight(1).height(36).fontSize(12)
                      .backgroundColor(this.c.bg).borderRadius(8).onChange((v: string) => { this.rrNet = v; })
                  }.width('100%')
                  Row({ space: 6 }) {
                    Text('枪时成绩').fontSize(10).fontColor(this.c.ink3).width(88)
                    TextInput({ placeholder: '如 02:01:19', text: this.rrGun }).layoutWeight(1).height(36).fontSize(12)
                      .backgroundColor(this.c.bg).borderRadius(8).onChange((v: string) => { this.rrGun = v; })
                  }.width('100%')
                  Row({ space: 6 }) {
                    Text('赛事名称').fontSize(10).fontColor(this.c.ink3).width(88)
                    Text(this.raceName.length > 0 ? this.raceName : '（标记赛事时填写）')
                      .fontSize(12).fontColor(this.c.ink2).layoutWeight(1)
                      .padding({ top: 8, bottom: 8, left: 6 }).backgroundColor(this.c.card2).borderRadius(8)
                  }.width('100%')
                  Row({ space: 6 }) {
                    Text('备注').fontSize(10).fontColor(this.c.ink3).width(88)
                    TextInput({ placeholder: '平均配速/时速等（选填）', text: this.rrNote }).layoutWeight(1).height(36).fontSize(12)
                      .backgroundColor(this.c.bg).borderRadius(8).onChange((v: string) => { this.rrNote = v; })
                  }.width('100%')
                  Row({ space: 6 }) {
                    if (this.aiVisionReady) {
                      Text(this.recognizing ? '⏳ 识别中…' : '✨ 从证书识别').fontSize(11)
                        .fontColor(this.c.primary).backgroundColor(this.c.primarySoft)
                        .padding({ left: 9, right: 9, top: 7, bottom: 7 }).borderRadius(8)
                        .onClick(() => { void this.recognize(); })
                    }
                    Text(this.savingRR ? '保存中…' : '💾 保存成绩').fontSize(11).fontColor('#FFFFFF')
                      .backgroundColor(this.c.primary).padding({ left: 9, right: 9, top: 7, bottom: 7 }).borderRadius(8)
                      .onClick(() => { void this.saveRaceResult(); })
                    if (this.rrSource.length > 0) {
                      Text('清除').fontSize(11).fontColor(this.c.red).backgroundColor(this.c.redSoft)
                        .padding({ left: 9, right: 9, top: 7, bottom: 7 }).borderRadius(8)
                        .onClick(() => { void this.clearRaceResult(); })
                    }
                  }.width('100%')
                  Text('识别结果请核对后再保存；AI 复盘会引用这些真实成绩（严格隐私档除外）').fontSize(9).fontColor(this.c.ink3)
                }.width('100%').padding(10).backgroundColor(this.c.card2).borderRadius(12)
                .alignItems(HorizontalAlign.Start)
              }.width('100%').padding(12).backgroundColor(this.c.card).borderRadius(16)
              .alignItems(HorizontalAlign.Start)
            }

            // AI 卡（与网页端一致：PB 点评仅本场是 PB 时出现；追赶分析不适用时静默隐藏）
            if (this.aiEnabled) {
              AiCard({ c: this.c, title: 'AI 教练解读', endpoint: '/api/ai/activity/' + encodeURIComponent(this.activity.id), autoLoad: true })
              if (this.isPbCandidate()) {
                AiCard({ c: this.c, title: '🏆 AI PB 点评', endpoint: '/api/ai/pb/' + encodeURIComponent(this.activity.id), autoLoad: false })
              }
              AiCard({ c: this.c, title: '📈 与 PB 相比', endpoint: '/api/ai/chase/' + encodeURIComponent(this.activity.id), autoLoad: true, hideIfEmpty: true })
              if (this.raceName.length > 0) {
                AiCard({ c: this.c, title: '🏁 AI 赛事复盘', endpoint: '/api/ai/race/' + encodeURIComponent(this.activity.id), autoLoad: true })
              }
            }

            // 底部生成数据图按钮
            Button('🖼️ 生成数据图').width('100%').height(44).fontSize(14).fontWeight(FontWeight.Bold)
              .backgroundColor(this.c.primary).fontColor('#FFFFFF').borderRadius(12)
              .onClick(() => { this.showShare = true; })
          }.padding({ left: 12, right: 12, bottom: 28 })
        }.layoutWeight(1)
      }

      // 赛事标记弹窗
      if (this.showRaceModal) {
        Column({ space: 10 }) {
          Text(this.raceName.length > 0 ? '修改赛事名称' : '标记为赛事')
            .fontSize(16).fontWeight(FontWeight.Bold).fontColor(this.c.ink)
          Text(this.raceName.length > 0 ? '输入新的赛事名称，将同步到 intervals.icu' : '输入赛事名称（如：赣州马拉松），将同步到 intervals.icu')
            .fontSize(11).fontColor(this.c.ink3)
          TextInput({ placeholder: '例如：2026 赣州马拉松', text: this.raceInput }).height(42)
            .backgroundColor(this.c.bg).borderRadius(9).onChange((v: string) => { this.raceInput = v; })
          Row({ space: 10 }) {
            Button('取消').layoutWeight(1).backgroundColor(this.c.primarySoft).fontColor(this.c.primary)
              .onClick(() => { this.showRaceModal = false; })
            Button('保存').layoutWeight(1).backgroundColor(this.c.primary).fontColor('#FFFFFF')
              .onClick(() => { void this.saveRace(); })
          }.width('100%')
        }.width('86%').padding(18).backgroundColor(this.c.card).borderRadius(16).alignItems(HorizontalAlign.Start)
      }

      // 选择装备弹窗
      if (this.showGearPick) {
        Column() {
          Scroll() {
            Column({ space: 8 }) {
              Row() {
                Text('选择装备').fontSize(16).fontWeight(FontWeight.Bold).fontColor(this.c.ink)
                Blank()
                Text('✕').fontSize(16).fontColor(this.c.ink3)
                  .onClick(() => { this.showGearPick = false; })
              }.width('100%')
              Text('选择这次运动穿的装备，保存后写回 intervals.icu；intervals.icu 不支持清除装备，只能更换。')
                .fontSize(10).fontColor(this.c.ink3)
              if (this.gears.length === 0) {
                Text('暂无装备，请到「我的装备」新增或同步').fontSize(12).fontColor(this.c.ink3)
              }
              ForEach(this.gears, (g: JsonObj) => {
                Row({ space: 8 }) {
                  AuthImage({
                    c: this.c,
                    path: getBool(g, 'has_image') ? ('/api/gear/image/' + encodeURIComponent(getStr(g, 'id')) + '?t=' + String(this.imgTick)) : '',
                    imgWidth: 36, imgHeight: 36, radius: 8
                  })
                  Column({ space: 1 }) {
                    Text((getStr(g, 'alias').length > 0 ? getStr(g, 'alias') : getStr(g, 'name', '装备')))
                      .fontSize(13).fontWeight(FontWeight.Medium).fontColor(this.c.ink)
                    Text(getStr(g, 'type') + (getBool(g, 'retired') ? ' · 已退役' : '') + ' · ' + fmtNum(getNum(g, 'km'), 1) + ' km')
                      .fontSize(10).fontColor(this.c.ink3)
                  }.layoutWeight(1).alignItems(HorizontalAlign.Start)
                  Text(getStr(g, 'id') === getStr(this.gearObj(), 'id') ? '当前' : '选择').fontSize(11)
                    .fontColor(this.c.primary)
                }
                .width('100%').padding(9).backgroundColor(this.c.card2).borderRadius(10)
                .onClick(() => { void this.assignGear(getStr(g, 'id')); })
              }, (g: JsonObj) => getStr(g, 'id'))
            }.padding(16).alignItems(HorizontalAlign.Start)
          }
        }.width('88%').height('70%').backgroundColor(this.c.card).borderRadius(16)
      }

      // 大图查看
      if (this.bigPath.length > 0) {
        Column({ space: 12 }) {
          AuthImage({ c: this.c, path: this.bigPath, imgWidth: 300, imgHeight: 340, radius: 12 })
          Row({ space: 12 }) {
            Button('删除此图').height(38).backgroundColor(this.c.red).fontColor('#FFFFFF')
              .onClick(() => { void this.deleteBig(); })
            Button('关闭').height(38).backgroundColor(this.c.primary).fontColor('#FFFFFF')
              .onClick(() => { this.bigPath = ''; this.bigDelPath = ''; })
          }
        }.width('100%').height('100%').backgroundColor('#CC000000').justifyContent(FlexAlign.Center)
        .onClick(() => { this.bigPath = ''; this.bigDelPath = ''; })
      }

      // 数据长图面板
      if (this.showShare) {
        SharePanel({
          c: this.c, detail: this.detail, aiEnabled: this.aiEnabled,
          activityType: this.activity.type,
          onClose: () => { this.showShare = false; }
        })
      }
    }
    .width('100%').height('100%').backgroundColor(this.c.bg)
  }
}
