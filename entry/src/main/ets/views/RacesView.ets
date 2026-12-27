import { PaletteColors, SPORT_ICON } from '../common/Constants';
import { fmtKm, fmtNum, fmtDurHm, fmtDurClock, fmtPace, fmtDateCn } from '../common/Format';
import { JsonObj, getStr, getNum, getBool, getArr, getObj, getStrArr, hasKey, keysOf } from '../common/JsonUtil';
import { Dashboard, Activity } from '../data/Models';
import { DataRepository } from '../data/DataRepository';
import { ApiClient } from '../data/ApiClient';
import { SectionTitle, KpiCell, StateBox, AuthImage } from '../components/CommonComponents';
import { AiCard } from '../components/AiCard';

interface DistBarItem {
  label: string;
  count: number;
  pct: number;
  color: string;
}

interface DistPanelParams {
  title: string;
  badge: string;
  items: Array<DistBarItem>;
  emptyText: string;
}

interface WallCellParams {
  wg: WallGroup;
  cell: WallCell;
}

interface RaceKpiItem {
  ico: string;
  value: string;
  unit: string;
  label: string;
  sub: string;
  color: string;
  aid: string;
}

interface WallGroup {
  aid: string;
  name: string;
  meta: string;
  ico: string;
  cells: Array<WallCell>;
}

interface WallCell {
  key: string;
  path: string;
  tag: string;
  delPath: string;
  kind: string;
  idx: number;
}

/** 我的赛事：4 KPI、年度/类型/距离分布、类型筛选、赛事列表（PB 标记）、纪念墙、AI PB 点评 */
@Component
export struct RacesView {
  @Prop c: PaletteColors;
  @Watch('onVersion')
  @Prop version: number = 0;
  onOpenActivity: (id: string) => void = () => {};
  onReload: () => void = () => {};

  @State dash: Dashboard | undefined = undefined;
  @State sport: string = 'ALL';
  @State toast: string = '';
  @State bigPath: string = '';
  @State bigDelPath: string = '';
  @State imgTick: number = 0;

  aboutToAppear(): void {
    this.onVersion();
  }

  private onVersion(): void {
    this.dash = DataRepository.getInstance().getDashboard();
    this.imgTick++;
  }

  private allRaces(): Array<Activity> {
    const d: Dashboard | undefined = this.dash;
    if (d === undefined) {
      return [];
    }
    const out: Array<Activity> = d.activities.filter((a: Activity) =>
      a.race || hasKey(d.races, a.id));
    out.sort((a: Activity, b: Activity) => b.date.localeCompare(a.date));
    return out;
  }

  private canonType(t: string): string {
    return (t === 'VirtualRun' || t === 'TrailRun') ? 'Run' : t;
  }

  private typeName(t: string): string {
    const map: Record<string, string> = {
      'Run': '跑步', 'Ride': '骑行', 'Swim': '游泳', 'Walk': '步行', 'Hike': '徒步',
      'Workout': '训练', 'WeightTraining': '力量', 'Tennis': '网球', 'Badminton': '羽毛球',
      'Basketball': '篮球', 'Football': '足球', 'Yoga': '瑜伽', 'Crossfit': '综合训练',
      'Row': '划船', 'Ski': '滑雪', 'Soccer': '足球'
    };
    const hit: string | undefined = map[t];
    return hit === undefined ? t : hit;
  }

  private isDistType(t: string): boolean {
    const k: string = this.canonType(t);
    return k === 'Run' || k === 'Ride' || k === 'Swim' || k === 'Walk' || k === 'Hike' || k === 'Row' || k === 'Ski';
  }

  private pbKind(t: string): string {
    const k: string = this.canonType(t);
    if (k === 'Run' || k === 'Walk' || k === 'Swim' || k === 'Hike') {
      return 'pace';
    }
    if (k === 'Ride' || k === 'Row' || k === 'Ski') {
      return 'speed';
    }
    return 'tss';
  }

  private raceName(a: Activity): string {
    const d: Dashboard | undefined = this.dash;
    if (d !== undefined && hasKey(d.races, a.id)) {
      return getStr(d.races, a.id, a.name);
    }
    return a.name.length > 0 ? a.name : (fmtDateCn(a.date) + ' 赛事');
  }

  private pbMinKm(): number {
    return getNum(DataRepository.getInstance().getUiConfig(), 'pb_min_km', 3);
  }

  private filteredRaces(): Array<Activity> {
    const all: Array<Activity> = this.allRaces();
    if (this.sport === 'ALL') {
      return all;
    }
    return all.filter((a: Activity) => this.canonType(a.type) === this.sport);
  }

  private sportKeys(): Array<string> {
    const all: Array<Activity> = this.allRaces();
    const out: Array<string> = [];
    for (let i = 0; i < all.length; i++) {
      const k: string = this.canonType(all[i].type);
      if (out.indexOf(k) < 0) {
        out.push(k);
      }
    }
    return out;
  }

  /** 选定单一类型时按 PB 规则选一条（配速最低/速度最高/TSS 最高），全部视图不标 PB */
  private pbId(): string {
    if (this.sport === 'ALL') {
      return '';
    }
    const list: Array<Activity> = this.filteredRaces();
    if (list.length === 0) {
      return '';
    }
    const kind: string = this.pbKind(this.sport);
    const minKm: number = this.pbMinKm();
    let best: Activity | undefined = undefined;
    let bestScore: number = 0;
    for (let i = 0; i < list.length; i++) {
      const a: Activity = list[i];
      let score: number = 0;
      if (kind === 'pace') {
        if (a.km < minKm || a.paceS <= 0) {
          continue;
        }
        score = -a.paceS;
      } else if (kind === 'speed') {
        if (a.km < minKm || a.km <= 0 || a.durS <= 0) {
          continue;
        }
        score = a.km * 3600 / a.durS;
      } else {
        if (a.tss <= 0) {
          continue;
        }
        score = a.tss;
      }
      if (best === undefined || score > bestScore) {
        best = a;
        bestScore = score;
      }
    }
    return best === undefined ? '' : best.id;
  }

  private kpis(): Array<RaceKpiItem> {
    const races: Array<Activity> = this.filteredRaces();
    let totalS: number = 0;
    const types: Array<string> = [];
    const tcount: Record<string, number> = {};
    let longest: Activity | undefined = undefined;
    for (let i = 0; i < races.length; i++) {
      const a: Activity = races[i];
      totalS += a.durS;
      const k: string = this.canonType(a.type);
      if (types.indexOf(k) < 0) {
        types.push(k);
      }
      tcount[k] = (tcount[k] ?? 0) + 1;
      if (this.isDistType(a.type) && (longest === undefined || a.km > longest.km)) {
        longest = a;
      }
    }
    types.sort((x: string, y: string) => (tcount[y] ?? 0) - (tcount[x] ?? 0));
    const parts: Array<string> = [];
    for (let i = 0; i < types.length; i++) {
      parts.push((SPORT_ICON[types[i]] ?? '🏅') + ' ' + this.typeName(types[i]) + ' ' + String(tcount[types[i]] ?? 0) + ' 场');
    }
    const out: Array<RaceKpiItem> = [];
    out.push({
      ico: '🏁', value: String(races.length), unit: '场', label: '赛事完赛次数', sub: '',
      color: this.c.red, aid: ''
    });
    out.push({
      ico: '⏱️', value: fmtDurHm(totalS), unit: '', label: '赛事累计时长', sub: '',
      color: this.c.indigo, aid: ''
    });
    out.push({
      ico: '🏅', value: String(types.length), unit: '类', label: '赛事运动类型', sub: parts.join(' · '),
      color: this.c.cyan, aid: ''
    });
    out.push({
      ico: '🥇', value: longest === undefined ? '--' : fmtNum(longest.km, 2), unit: 'km', label: '最长距离赛事',
      sub: longest === undefined ? '' : this.raceName(longest), color: this.c.orange,
      aid: longest === undefined ? '' : longest.id
    });
    return out;
  }

  private yearBars(): Array<DistBarItem> {
    const races: Array<Activity> = this.filteredRaces();
    const byYear: Record<string, number> = {};
    const years: Array<string> = [];
    for (let i = 0; i < races.length; i++) {
      const y: string = races[i].date.slice(0, 4);
      if (years.indexOf(y) < 0) {
        years.push(y);
      }
      byYear[y] = (byYear[y] ?? 0) + 1;
    }
    years.sort((a: string, b: string) => b.localeCompare(a));
    let max: number = 1;
    for (let i = 0; i < years.length; i++) {
      if (byYear[years[i]] > max) {
        max = byYear[years[i]];
      }
    }
    const out: Array<DistBarItem> = [];
    for (let i = 0; i < years.length; i++) {
      out.push({
        label: years[i] + ' 年', count: byYear[years[i]],
        pct: Math.round(byYear[years[i]] / max * 100), color: this.c.orangeDeep
      });
    }
    return out;
  }

  private sportBars(): Array<DistBarItem> {
    const races: Array<Activity> = this.allRaces();
    const byS: Record<string, number> = {};
    const keys: Array<string> = [];
    for (let i = 0; i < races.length; i++) {
      const k: string = this.canonType(races[i].type);
      if (keys.indexOf(k) < 0) {
        keys.push(k);
      }
      byS[k] = (byS[k] ?? 0) + 1;
    }
    keys.sort((a: string, b: string) => (byS[b] ?? 0) - (byS[a] ?? 0));
    let max: number = 1;
    for (let i = 0; i < keys.length; i++) {
      if (byS[keys[i]] > max) {
        max = byS[keys[i]];
      }
    }
    const colors: Array<string> = [this.c.indigo, this.c.cyan, this.c.green, this.c.orange, this.c.red, this.c.violet, this.c.pink];
    const out: Array<DistBarItem> = [];
    for (let i = 0; i < keys.length; i++) {
      out.push({
        label: (SPORT_ICON[keys[i]] ?? '🏅') + ' ' + this.typeName(keys[i]),
        count: byS[keys[i]], pct: Math.round(byS[keys[i]] / max * 100),
        color: colors[i % colors.length]
      });
    }
    return out;
  }

  private distBars(): Array<DistBarItem> {
    const races: Array<Activity> = this.allRaces().filter((a: Activity) => this.isDistType(a.type));
    const labels: Array<string> = ['10km 以下', '10–21km', '半马 21–30km', '全马 30–45km', '45km 以上'];
    const mins: Array<number> = [0, 10, 21, 30, 45];
    const maxs: Array<number> = [10, 21, 30, 45, 1000000];
    const counts: Array<number> = [0, 0, 0, 0, 0];
    let max: number = 1;
    for (let i = 0; i < races.length; i++) {
      const k: number = races[i].km;
      for (let j = 0; j < labels.length; j++) {
        if (k >= mins[j] && k < maxs[j]) {
          counts[j]++;
          if (counts[j] > max) {
            max = counts[j];
          }
        }
      }
    }
    const out: Array<DistBarItem> = [];
    for (let j = 0; j < labels.length; j++) {
      out.push({ label: labels[j], count: counts[j], pct: Math.round(counts[j] / max * 100), color: this.c.red });
    }
    return out;
  }

  private raceImages(a: Activity): JsonObj {
    return getObj(a.raw, 'race_images');
  }

  private hasCert(a: Activity): boolean {
    return getBool(this.raceImages(a), 'cert');
  }

  private hasMedal(a: Activity): boolean {
    return getBool(this.raceImages(a), 'medal');
  }

  private hasPhoto(a: Activity, idx: number): boolean {
    const ph: Array<JsonObj> = getArr(a.raw, 'photos');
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

  private photoCount(a: Activity): number {
    let n: number = 0;
    for (let i = 0; i < 2; i++) {
      if (this.hasPhoto(a, i)) {
        n++;
      }
    }
    return n;
  }

  private badges(a: Activity): string {
    let s: string = '';
    if (this.hasCert(a)) {
      s += '📜';
    }
    if (this.hasMedal(a)) {
      s += '🏅';
    }
    const pc: number = this.photoCount(a);
    if (pc > 0) {
      s += '📷' + String(pc);
    }
    return s;
  }

  private mainVal(a: Activity): string {
    if (this.isDistType(a.type)) {
      if (this.pbKind(a.type) === 'speed' && a.km > 0 && a.durS > 0) {
        return (a.km * 3600 / a.durS).toFixed(1);
      }
      return a.paceS > 0 ? fmtPace(a.paceS) : '--';
    }
    return fmtDurHm(a.durS);
  }

  private mainLbl(a: Activity): string {
    if (this.isDistType(a.type)) {
      return this.pbKind(a.type) === 'speed' ? '速度 km/h' : '配速 /km';
    }
    return '时长';
  }

  private wallGroups(): Array<WallGroup> {
    const races: Array<Activity> = this.filteredRaces();
    const out: Array<WallGroup> = [];
    for (let i = 0; i < races.length; i++) {
      const a: Activity = races[i];
      const cells: Array<WallCell> = [];
      const enc: string = encodeURIComponent(a.id);
      const suf: string = '?t=' + String(this.imgTick);
      if (this.hasCert(a)) {
        cells.push({
          key: a.id + '-cert', path: '/api/activity/race-image/' + enc + '/cert/thumb' + suf,
          tag: '📜 成绩证书', delPath: '/api/activity/race-image/' + enc + '/cert', kind: 'cert', idx: 0
        });
      }
      if (this.hasMedal(a)) {
        cells.push({
          key: a.id + '-medal', path: '/api/activity/race-image/' + enc + '/medal/thumb' + suf,
          tag: '🏅 奖牌', delPath: '/api/activity/race-image/' + enc + '/medal', kind: 'medal', idx: 0
        });
      }
      for (let j = 0; j < 2; j++) {
        if (this.hasPhoto(a, j)) {
          cells.push({
            key: a.id + '-p' + String(j), path: '/api/activity/photo/' + enc + '/' + String(j) + '/thumb' + suf,
            tag: '📷 瞬间 ' + String(j + 1), delPath: '/api/activity/photo/' + enc + '/' + String(j), kind: 'photo', idx: j
          });
        }
      }
      if (cells.length > 0) {
        out.push({
          aid: a.id, name: this.raceName(a),
          meta: this.typeName(a.type) + ' · ' + a.date,
          ico: SPORT_ICON[this.canonType(a.type)] ?? '🏁', cells: cells
        });
      }
    }
    return out;
  }

  private async deleteBig(): Promise<void> {
    if (this.bigDelPath.length === 0) {
      return;
    }
    try {
      await ApiClient.getInstance().del(this.bigDelPath);
      this.bigPath = '';
      this.bigDelPath = '';
      this.toast = '纪念图已删除';
      this.onReload();
    } catch (e) {
      this.toast = e instanceof Error ? e.message : '删除失败';
    }
  }

  private bigPathOf(cellPath: string): string {
    // thumb → 原图（去掉 /thumb）
    return cellPath.replace('/thumb', '').replace(new RegExp('\\?t=\\d+$'), '');
  }

  @Builder
  DistPanel(p: DistPanelParams) {
    Column({ space: 7 }) {
      Row() {
        Text(p.title).fontSize(13).fontWeight(FontWeight.Bold).fontColor(this.c.ink)
        Blank()
        Text(p.badge).fontSize(10).fontColor(this.c.ink2).backgroundColor(this.c.card2)
          .padding({ left: 8, right: 8, top: 2, bottom: 2 }).borderRadius(99)
      }.width('100%')
      if (p.items.length === 0) {
        Text(p.emptyText).fontSize(11).fontColor(this.c.ink3)
      } else {
        ForEach(p.items, (it: DistBarItem) => {
          Row({ space: 7 }) {
            Text(it.label).fontSize(10).fontColor(this.c.ink2).width(74).maxLines(1)
              .textOverflow({ overflow: TextOverflow.Ellipsis })
            Stack() {
              Row() {
                Text('').height(9).borderRadius(99).backgroundColor(it.color)
                  .width(Math.max(2, it.pct) + '%')
              }.width('100%')
            }.layoutWeight(1).height(9).backgroundColor(this.c.card2).borderRadius(99)
            Text(String(it.count)).fontSize(11).fontWeight(FontWeight.Bold).fontColor(this.c.ink2).width(24)
              .textAlign(TextAlign.End)
          }.width('100%')
        }, (it: DistBarItem) => it.label)
      }
    }
    .width('100%').padding(12).backgroundColor(this.c.card).borderRadius(14)
    .border({ width: 1, color: this.c.line }).alignItems(HorizontalAlign.Start)
  }

  @Builder
  KpiCard(k: RaceKpiItem) {
    Column({ space: 4 }) {
      Row({ space: 8 }) {
        Text(k.ico).fontSize(20).width(34).height(34).textAlign(TextAlign.Center)
          .backgroundColor(this.c.card2).borderRadius(10)
        Column({ space: 1 }) {
          Row({ space: 2 }) {
            Text(k.value).fontSize(19).fontWeight(FontWeight.Bold).fontColor(this.c.ink).maxLines(1)
            if (k.unit.length > 0) {
              Text(k.unit).fontSize(10).fontColor(this.c.ink3)
            }
          }.alignItems(VerticalAlign.Bottom)
          Text(k.label).fontSize(10).fontColor(this.c.ink2)
        }.layoutWeight(1).alignItems(HorizontalAlign.Start)
      }.width('100%')
      if (k.sub.length > 0) {
        Text(k.sub).fontSize(9).fontColor(this.c.ink3).maxLines(2)
          .textOverflow({ overflow: TextOverflow.Ellipsis })
      }
    }
    .width('48.5%').padding(10).backgroundColor(this.c.card).borderRadius(14)
    .border({ width: 1, color: this.c.line }).alignItems(HorizontalAlign.Start)
    .onClick(() => {
      if (k.aid.length > 0) {
        this.onOpenActivity(k.aid);
      }
    })
  }

  @Builder
  RaceRow(a: Activity) {
    Row({ space: 8 }) {
      Column({ space: 0 }) {
        Text(this.isDistType(a.type) ? fmtNum(a.km, 1) : String(a.tss)).fontSize(15).fontWeight(FontWeight.Bold).fontColor('#FFFFFF')
        Text(this.isDistType(a.type) ? 'km' : 'TSS').fontSize(9).fontColor('#E0E7FF')
      }.width(54).height(54).borderRadius(12).justifyContent(FlexAlign.Center)
      .backgroundColor(this.pbId() === a.id ? this.c.indigo : this.c.cyan)

      Column({ space: 3 }) {
        Row({ space: 4 }) {
          if (this.pbId() === a.id) {
            Text('PB').fontSize(9).fontColor('#B45309').backgroundColor('#FEF3C7')
              .padding({ left: 4, right: 4, top: 1, bottom: 1 }).borderRadius(4)
          }
          Text((SPORT_ICON[this.canonType(a.type)] ?? '🏁') + ' ' + this.raceName(a))
            .fontSize(13).fontWeight(FontWeight.Bold).fontColor(this.c.ink).maxLines(1)
            .textOverflow({ overflow: TextOverflow.Ellipsis }).layoutWeight(1)
          if (this.badges(a).length > 0) {
            Text(this.badges(a)).fontSize(10).fontColor(this.c.ink2)
          }
        }.width('100%')
        Text(this.typeName(a.type) + ' · ' + a.date + (a.device.length > 0 ? (' · ' + a.device) : ''))
          .fontSize(10).fontColor(this.c.ink3).maxLines(1).textOverflow({ overflow: TextOverflow.Ellipsis })
      }.layoutWeight(1).alignItems(HorizontalAlign.Start)

      Column({ space: 2 }) {
        Text(this.mainVal(a)).fontSize(12).fontWeight(FontWeight.Bold).fontColor(this.c.ink)
        Text(this.mainLbl(a)).fontSize(8).fontColor(this.c.ink3)
      }
      Column({ space: 2 }) {
        Text(String(a.tss)).fontSize(12).fontWeight(FontWeight.Bold).fontColor(this.c.ink)
        Text('TSS').fontSize(8).fontColor(this.c.ink3)
      }
    }
    .width('100%').padding(10).backgroundColor(this.c.card2).borderRadius(12)
    .border({ width: 1, color: this.c.line })
    .onClick(() => { this.onOpenActivity(a.id); })
  }

  @Builder
  WallCellView(p: WallCellParams) {
    Column({ space: 3 }) {
      AuthImage({
        c: this.c, path: p.cell.path,
        imgWidth: 100, imgHeight: 92, radius: 10
      })
      Text(p.cell.tag).fontSize(9).fontColor(this.c.ink2).maxLines(1)
    }
    .onClick(() => {
      this.bigPath = this.bigPathOf(p.cell.path);
      this.bigDelPath = p.cell.delPath;
    })
  }

  build() {
    Column() {
      Row({ space: 8 }) {
        Circle().width(8).height(8).fill(this.c.primary)
        Text('我的赛事').fontSize(17).fontWeight(FontWeight.Bold).fontColor(this.c.ink)
        Blank()
        Text('已标记为赛事的完赛记录').fontSize(11).fontColor(this.c.ink3)
      }.width('100%').padding({ left: 14, right: 14, top: 8, bottom: 6 })

      if (this.dash === undefined) {
        StateBox({ c: this.c, text: '正在加载赛事…', loading: true })
      } else {
        Scroll() {
          Column({ space: 12 }) {
            if (this.toast.length > 0) {
              Text(this.toast).fontSize(12).fontColor('#FFFFFF').backgroundColor(this.c.primary)
                .padding({ left: 10, right: 10, top: 6, bottom: 6 }).borderRadius(8).width('100%')
                .onClick(() => { this.toast = ''; })
            }

            // AI PB 点评聚合卡
            AiCard({ c: this.c, title: 'AI PB 点评', endpoint: '/api/ai/pb', autoLoad: true })

            // 4 KPI
            Flex({ wrap: FlexWrap.Wrap, justifyContent: FlexAlign.SpaceBetween }) {
              ForEach(this.kpis(), (k: RaceKpiItem) => {
                this.KpiCard(k)
              }, (k: RaceKpiItem) => k.label)
            }.width('100%')

            // 三条分布
            this.DistPanel({ title: '📅 赛事年度分布', badge: '按年', items: this.yearBars(), emptyText: '暂无赛事数据' })
            this.DistPanel({ title: '🏅 运动类型分布', badge: '按赛事', items: this.sportBars(), emptyText: '暂无赛事数据' })
            this.DistPanel({ title: '📏 赛事距离分布', badge: '仅距离型', items: this.distBars(), emptyText: '当前无距离型赛事' })

            // 类型筛选 + 列表
            Row() {
              Circle().width(7).height(7).fill(this.c.primary)
              Text('赛事列表').fontSize(15).fontWeight(FontWeight.Bold).fontColor(this.c.ink)
              Blank()
              Text(this.filteredRaces().length > 0 ? ('共 ' + String(this.filteredRaces().length) + ' 场 · 点击看详情') : '')
                .fontSize(10).fontColor(this.c.ink3)
            }.width('100%')
            Flex({ wrap: FlexWrap.Wrap }) {
              Text('🏟️ 全部运动').fontSize(11)
                .fontColor(this.sport === 'ALL' ? '#FFFFFF' : this.c.ink2)
                .backgroundColor(this.sport === 'ALL' ? this.c.primary : this.c.card)
                .padding({ left: 9, right: 9, top: 5, bottom: 5 }).borderRadius(99)
                .border({ width: 1, color: this.sport === 'ALL' ? this.c.primary : this.c.line })
                .margin({ right: 6, bottom: 6 })
                .onClick(() => { this.sport = 'ALL'; })
              ForEach(this.sportKeys(), (k: string) => {
                Text((SPORT_ICON[k] ?? '🏅') + ' ' + this.typeName(k)).fontSize(11)
                  .fontColor(this.sport === k ? '#FFFFFF' : this.c.ink2)
                  .backgroundColor(this.sport === k ? this.c.primary : this.c.card)
                  .padding({ left: 9, right: 9, top: 5, bottom: 5 }).borderRadius(99)
                  .border({ width: 1, color: this.sport === k ? this.c.primary : this.c.line })
                  .margin({ right: 6, bottom: 6 })
                  .onClick(() => { this.sport = k; })
              }, (k: string) => k)
            }.width('100%')

            if (this.filteredRaces().length === 0) {
              Column({ space: 6 }) {
                Text('🏁').fontSize(34)
                Text('还没有赛事记录。在任意运动详情里点「🏁 标赛事」，这场运动就会出现在这里并同步到 intervals.icu。')
                  .fontSize(12).fontColor(this.c.ink3).textAlign(TextAlign.Center).lineHeight(19)
              }.width('100%').padding(20).backgroundColor(this.c.card).borderRadius(16)
            } else {
              Column({ space: 8 }) {
                ForEach(this.filteredRaces(), (a: Activity) => {
                  this.RaceRow(a)
                }, (a: Activity) => a.id)
              }.width('100%')
            }

            // 纪念墙
            Row() {
              Circle().width(7).height(7).fill(this.c.primary)
              Text('赛事纪念墙').fontSize(15).fontWeight(FontWeight.Bold).fontColor(this.c.ink)
              Blank()
              Text('证书 · 奖牌 · 瞬间照片').fontSize(10).fontColor(this.c.ink3)
            }.width('100%')
            if (this.wallGroups().length === 0) {
              Column({ space: 6 }) {
                Text('🖼️').fontSize(34)
                Text('还没有纪念图。在赛事详情里上传成绩证书、奖牌或本场瞬间照片，它们就会展示在这里。')
                  .fontSize(12).fontColor(this.c.ink3).textAlign(TextAlign.Center).lineHeight(19)
              }.width('100%').padding(20).backgroundColor(this.c.card).borderRadius(16)
            } else {
              ForEach(this.wallGroups(), (wg: WallGroup) => {
                Column({ space: 8 }) {
                  Row({ space: 8 }) {
                    Text(wg.ico).fontSize(22).width(38).height(38).textAlign(TextAlign.Center)
                      .backgroundColor(this.c.primarySoft).borderRadius(10)
                    Column({ space: 2 }) {
                      Text(wg.name).fontSize(13).fontWeight(FontWeight.Bold).fontColor(this.c.ink).maxLines(1)
                      Text(wg.meta).fontSize(10).fontColor(this.c.ink3)
                    }.layoutWeight(1).alignItems(HorizontalAlign.Start)
                    Text(String(wg.cells.length) + ' 张').fontSize(10).fontColor(this.c.ink2)
                      .backgroundColor(this.c.card2).padding({ left: 8, right: 8, top: 3, bottom: 3 }).borderRadius(99)
                  }.width('100%')
                  .onClick(() => { this.onOpenActivity(wg.aid); })
                  Flex({ wrap: FlexWrap.Wrap }) {
                    ForEach(wg.cells, (cell: WallCell) => {
                      Column() {
                        this.WallCellView({ wg: wg, cell: cell })
                      }.margin({ right: 8, bottom: 8 })
                    }, (cell: WallCell) => cell.key)
                  }.width('100%')
                }
                .width('100%').padding(12).backgroundColor(this.c.card).borderRadius(16)
                .border({ width: 1, color: this.c.line }).alignItems(HorizontalAlign.Start)
              }, (wg: WallGroup) => wg.aid)
            }
          }.padding({ left: 12, right: 12, bottom: 28 })
        }.layoutWeight(1)
      }

      // 大图查看
      if (this.bigPath.length > 0) {
        Column({ space: 12 }) {
          AuthImage({ c: this.c, path: this.bigPath, imgWidth: 300, imgHeight: 320, radius: 12 })
          Row({ space: 12 }) {
            Button('删除此图').height(38).backgroundColor(this.c.red).fontColor('#FFFFFF')
              .onClick(() => { void this.deleteBig(); })
            Button('关闭').height(38).backgroundColor(this.c.primary).fontColor('#FFFFFF')
              .onClick(() => { this.bigPath = ''; this.bigDelPath = ''; })
          }
        }.width('100%').height('100%').backgroundColor('#CC000000').justifyContent(FlexAlign.Center)
        .onClick(() => { this.bigPath = ''; this.bigDelPath = ''; })
      }
    }
    .width('100%').height('100%').backgroundColor(this.c.bg)
  }
}
