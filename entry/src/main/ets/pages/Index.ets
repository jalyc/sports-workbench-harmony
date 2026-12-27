import { DEFAULT_NAV, NAV_ICON, NavItem, PaletteColors, PALETTES } from '../common/Constants';
import { colorsOf, resolveThemeMode } from '../common/Theme';
import { JsonObj, getStr, getStrArr, getArr, getObj, getBool } from '../common/JsonUtil';
import { Activity, AuthStatus, EventPlan, userFromJson } from '../data/Models';
import { SessionStore } from '../data/SessionStore';
import { DataRepository } from '../data/DataRepository';
import { ApiClient } from '../data/ApiClient';
import { LoginView } from '../views/LoginView';
import { HeroView } from '../views/HeroView';
import { OverviewView } from '../views/OverviewView';
import { AnalysisView } from '../views/AnalysisView';
import { LoadView } from '../views/LoadView';
import { PlansView } from '../views/PlansView';
import { SyncView } from '../views/SyncView';
import { HealthView } from '../views/HealthView';
import { GearView } from '../views/GearView';
import { RacesView } from '../views/RacesView';
import { AdminView } from '../views/AdminView';
import { ActivityDetailView } from '../views/ActivityDetailView';
import { PlanDetailView } from '../views/PlanDetailView';
import { ReportDialog } from '../views/ReportDialogs';

/**
 * 运动工作台 HarmonyOS 原生入口页（100% ArkTS / ArkUI，无 WebView）
 * 与网页端共用 https://sp.lyc.fan 的同一套 API 与 SQLite 数据库。
 */
@Entry
@Component
struct Index {
  @StorageLink('paletteKey') paletteKey: string = 'indigo';
  @StorageLink('darkMode') darkMode: boolean = false;

  @State c: PaletteColors = colorsOf('indigo', false);
  @State booting: boolean = true;
  @State loggedIn: boolean = false;
  @State authStatus: AuthStatus = {
    authenticated: false, needSetup: false, hasKey: false,
    user: { uid: '', username: '', isAdmin: false },
    siteName: '运动工作台', siteTagline: '', loginPalette: 'indigo'
  };
  @State dataVersion: number = 0;
  @State refreshing: boolean = false;
  @State navItems: Array<NavItem> = DEFAULT_NAV.slice();
  @State uiConfig: JsonObj = {} as JsonObj;
  @State tabIdx: number = 0;
  @State toast: string = '';
  @State activeActivityId: string = '';
  @State activePlan: EventPlan | undefined = undefined;
  @State reportKind: string = '';
  @State reportLabel: string = '';
  private tabsController: TabsController = new TabsController();

  aboutToAppear(): void {
    this.paletteKey = SessionStore.getConfigStr('palette', 'indigo');
    this.darkMode = resolveThemeMode(SessionStore.getConfigStr('theme_mode', 'auto'));
    this.c = colorsOf(this.paletteKey, this.darkMode);
    void this.boot();
  }

  private syncTheme(): void {
    this.c = colorsOf(this.paletteKey, this.darkMode);
  }

  private showHero(): boolean {
    const mods: Object | undefined = this.uiConfig['overview_modules'];
    if (mods === undefined || mods === null || typeof mods !== 'object') {
      return true;
    }
    return getBool(mods as JsonObj, 'countdown', true);
  }

  private onThemeToggle(): void {
    this.darkMode = !this.darkMode;
    SessionStore.setConfigValue('theme_mode', this.darkMode ? 'dark' : 'light');
    this.syncTheme();
  }

  private async boot(): Promise<void> {
    this.booting = true;
    try {
      const status: AuthStatus = await DataRepository.getInstance().authStatus();
      this.authStatus = status;
      this.loggedIn = status.authenticated;
      if (status.authenticated) {
        await this.loadData();
      }
    } catch (e) {
      this.toast = e instanceof Error ? e.message : '无法连接服务器';
    }
    this.booting = false;
  }

  private async loadData(): Promise<void> {
    const repo: DataRepository = DataRepository.getInstance();
    await repo.loadAll();
    try {
      const ui: JsonObj = await repo.loadUiConfig();
      this.uiConfig = ui;
      this.applyNavConfig(ui);
      const key: string = getStr(ui, 'color_preset', getStr(ui, 'palette', this.paletteKey));
      if (key.length > 0 && PALETTES[key] !== undefined) {
        this.paletteKey = key;
        SessionStore.setConfigValue('palette', key);
      }
      const mode: string = getStr(ui, 'theme_mode', 'auto');
      SessionStore.setConfigValue('theme_mode', mode);
      this.darkMode = resolveThemeMode(mode);
      this.syncTheme();
    } catch (e) {
    }
    try { await repo.loadPlans(); } catch (e) {}
    try { await repo.loadGears(); } catch (e) {}
    this.dataVersion++;
  }

  private applyNavConfig(ui: JsonObj): void {
    const arrOrder: Array<string> = getStrArr(ui, 'nav_order');
    let order: Array<string> = arrOrder;
    if (order.length === 0) {
      order = getStr(ui, 'nav_order', '').split(',').filter((s: string) => s.length > 0);
    }
    const labels: JsonObj = getObj(ui, 'nav_labels');
    const out: Array<NavItem> = [];
    const keys: Array<string> = order.length > 0 ? order : [];
    if (order.length === 0) {
      for (let i = 0; i < DEFAULT_NAV.length; i++) {
        keys.push(DEFAULT_NAV[i].key);
      }
    }
    for (let i = 0; i < keys.length; i++) {
      const k: string = keys[i];
      const def: NavItem | undefined = DEFAULT_NAV.find((n: NavItem) => n.key === k);
      if (def === undefined) {
        continue;
      }
      const label: string = getStr(labels, k, def.label);
      out.push({
        key: def.key,
        label: label.replace(new RegExp('^[^\\u4e00-\\u9fa5A-Za-z0-9]+\\s*'), ''),
        icon: getStr(ui, 'nav_icon_' + k, NAV_ICON[k] ?? def.icon)
      });
    }
    if (out.length > 0) {
      this.navItems = out;
      if (this.tabIdx >= out.length) {
        this.tabIdx = 0;
      }
    }
  }

  private async onLoginSuccess(): Promise<void> {
    this.loggedIn = true;
    await this.loadData();
  }

  private async onLogout(): Promise<void> {
    await DataRepository.getInstance().logout();
    this.loggedIn = false;
    this.activeActivityId = '';
    this.activePlan = undefined;
  }

  private async onRefresh(): Promise<void> {
    this.refreshing = true;
    try {
      await this.loadData();
      this.toast = '已同步最新数据';
    } catch (e) {
      this.toast = e instanceof Error ? e.message : '刷新失败';
    }
    this.refreshing = false;
  }

  private tabIndexOf(key: string): number {
    for (let i = 0; i < this.navItems.length; i++) {
      if (this.navItems[i].key === key) {
        return i;
      }
    }
    return -1;
  }

  /** 网页版 .nav-btn.active 的 linear-gradient(120deg, var(--indigo), var(--violet)) */
  private navGradient(active: boolean): Array<[ResourceColor, number]> {
    if (active) {
      const out: Array<[ResourceColor, number]> = [[this.c.indigo, 0], [this.c.violet, 1]];
      return out;
    }
    const none: Array<[ResourceColor, number]> = [['#00000000', 0], ['#00000000', 1]];
    return none;
  }

  @Builder
  TabItem(item: NavItem) {
    Text(item.icon + ' ' + item.label)
      .fontSize(13).fontWeight(FontWeight.Bold)
      .fontColor(this.tabIdx === this.tabIndexOf(item.key) ? '#FFFFFF' : this.c.ink2)
      .padding({ left: 17, right: 17, top: 10, bottom: 10 })
      .borderRadius(999)
      .backgroundColor(this.tabIdx === this.tabIndexOf(item.key) ? this.c.indigo : '#00000000')
      .linearGradient({ angle: 120, colors: this.navGradient(this.tabIdx === this.tabIndexOf(item.key)) })
      .margin({ right: 8 })
  }

  @Builder
  ViewFor(key: string) {
    if (key === 'overview') {
      OverviewView({
        c: this.c, version: this.dataVersion, uiConfig: DataRepository.getInstance().getUiConfig(),
        onOpenActivity: (id: string) => { this.activeActivityId = id; },
        onOpenPlan: (p: EventPlan) => { this.activePlan = p; },
        onOpenReport: (kind: string, label: string) => {
          this.reportKind = kind;
          this.reportLabel = label;
        },
        onOpenGear: (_gid: string) => { this.tabIdx = this.navItems.findIndex((x: NavItem) => x.key === 'gear'); }
      })
    } else if (key === 'analysis') {
      AnalysisView({
        c: this.c, version: this.dataVersion,
        onOpenActivity: (id: string) => { this.activeActivityId = id; }
      })
    } else if (key === 'load') {
      LoadView({
        c: this.c, version: this.dataVersion,
        onOpenActivity: (id: string) => { this.activeActivityId = id; }
      })
    } else if (key === 'plans') {
      PlansView({
        c: this.c, version: this.dataVersion,
        onOpenPlanDetail: (p: EventPlan) => { this.activePlan = p; },
        onReload: () => { void this.loadData(); }
      })
    } else if (key === 'sync') {
      SyncView({
        c: this.c, version: this.dataVersion,
        onReload: () => { void this.loadData(); },
        onLogout: () => { void this.onLogout(); }
      })
    } else if (key === 'health') {
      HealthView({
        c: this.c, version: this.dataVersion,
        onReload: () => { void this.loadData(); }
      })
    } else if (key === 'gear') {
      GearView({
        c: this.c, version: this.dataVersion,
        onReload: () => { void this.loadData(); }
      })
    } else if (key === 'races') {
      RacesView({
        c: this.c, version: this.dataVersion,
        onOpenActivity: (id: string) => { this.activeActivityId = id; },
        onReload: () => { void this.loadData(); }
      })
    } else if (key === 'admin') {
      AdminView({
        c: this.c,
        onThemeChanged: () => {
          this.paletteKey = SessionStore.getConfigStr('palette', 'indigo');
          this.darkMode = resolveThemeMode(SessionStore.getConfigStr('theme_mode', 'auto'));
          this.syncTheme();
        },
        onReload: () => { void this.loadData(); }
      })
    } else {
      Column() { Text('未知页面').fontColor(this.c.sub) }
    }
  }

  private activeActivity(): Activity | undefined {
    const dash = DataRepository.getInstance().getDashboard();
    if (dash === undefined) {
      return undefined;
    }
    return dash.activities.find((a: Activity) => a.id === this.activeActivityId);
  }

  onBackPress(): boolean {
    if (this.activeActivityId.length > 0) {
      this.activeActivityId = '';
      return true;
    }
    if (this.activePlan !== undefined) {
      this.activePlan = undefined;
      return true;
    }
    if (this.reportLabel.length > 0) {
      this.reportLabel = '';
      return true;
    }
    return false;
  }

  build() {
    Stack() {
      if (this.booting) {
        Column({ space: 12 }) {
          LoadingProgress().width(40).height(40).color(this.c.primary)
          Text('正在连接运动工作台…').fontSize(13).fontColor(this.c.sub)
        }.width('100%').height('100%').backgroundColor(this.c.bg).justifyContent(FlexAlign.Center)
      } else if (!this.loggedIn) {
        LoginView({
          c: this.c, status: this.authStatus,
          onSuccess: () => { void this.onLoginSuccess(); }
        })
      } else {
        Column() {
          Refresh({ refreshing: $$this.refreshing }) {
            Column() {
              if (this.showHero()) {
                HeroView({
                  c: this.c, darkMode: this.darkMode, uiConfig: this.uiConfig, version: this.dataVersion,
                  onOpenPlan: (p: EventPlan) => { this.activePlan = p; },
                  onThemeToggle: () => { this.onThemeToggle(); },
                  onAuthToggle: () => { void this.onLogout(); }
                })
              }
              Tabs({ barPosition: BarPosition.Start, index: this.tabIdx, controller: this.tabsController }) {
                ForEach(this.navItems, (item: NavItem) => {
                  TabContent() {
                    this.ViewFor(item.key)
                  }.tabBar(this.TabItem(item))
                }, (item: NavItem) => item.key)
              }
              .barMode(BarMode.Scrollable)
              .scrollable(false)
              .barBackgroundColor('#00000000')
              .barHeight(60)
              .onChange((idx: number) => { this.tabIdx = idx; })
              .width('100%')
              .layoutWeight(1)
            }
            .width('100%').height('100%')
          }
          .onRefreshing(() => { void this.onRefresh(); })
          .backgroundColor(this.c.bg)
        }
        .width('100%').height('100%')
      }

      // 活动详情全屏覆盖
      if (this.activeActivityId.length > 0 && this.activeActivity() !== undefined) {
        ActivityDetailView({
          c: this.c, activity: this.activeActivity() as Activity,
          gears: DataRepository.getInstance().getGears(),
          onClose: () => { this.activeActivityId = ''; },
          onReload: () => { void this.loadData(); }
        })
      }

      // 训练计划详情弹窗
      if (this.activePlan !== undefined) {
        Column() {
          PlanDetailView({
            c: this.c, plan: this.activePlan as EventPlan,
            onClose: () => { this.activePlan = undefined; },
            onEdit: () => {
              this.activePlan = undefined;
              this.tabIdx = this.navItems.findIndex((x: NavItem) => x.key === 'plans');
            }
          })
        }
        .width('100%').height('100%').backgroundColor('#99000000')
        .justifyContent(FlexAlign.Center)
      }

      // 月报 / 年报弹窗
      if (this.reportLabel.length > 0) {
        ReportDialog({
          c: this.c, kind: this.reportKind, label: this.reportLabel,
          onClose: () => { this.reportLabel = ''; }
        })
      }

      if (this.toast.length > 0) {
        Column() {
          Text(this.toast).fontSize(12).fontColor('#FFFFFF').backgroundColor('#CC1E1B4B')
            .padding({ left: 14, right: 14, top: 8, bottom: 8 }).borderRadius(99)
            .maxLines(1).textOverflow({ overflow: TextOverflow.Ellipsis })
        }
        .width('100%').padding({ left: 16, right: 16 })
        .alignItems(HorizontalAlign.Center)
        .position({ x: 0, y: '86%' }).zIndex(99)
        .onClick(() => { this.toast = ''; })
      }
    }
    .width('100%')
    .height('100%')
    .backgroundColor(this.c.bg)
  }
}
