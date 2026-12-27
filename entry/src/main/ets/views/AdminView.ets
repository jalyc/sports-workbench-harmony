import { PaletteColors, PALETTES, DEFAULT_NAV } from '../common/Constants';
import { JsonObj, getStr, getNum, getBool, getArr, getObj, keysOf } from '../common/JsonUtil';
import { DataRepository } from '../data/DataRepository';
import { ApiClient } from '../data/ApiClient';
import { SessionStore } from '../data/SessionStore';
import { SectionTitle, StateBox } from '../components/CommonComponents';

/** 后台设置：5 大分组，与网页端共用 /api/admin/config、/api/system/rules、/api/notify/config、/api/ai/config */
@Component
export struct AdminView {
  @Prop c: PaletteColors;
  @Prop onThemeChanged: () => void = () => {};
  @Prop onReload: () => void = () => {};

  @State groups: Array<string> = ['外观主题', '数据呈现', '训练统计', 'AI 与通知', '系统与用户'];
  @State groupIdx: number = 0;
  @State cfg: JsonObj = {} as JsonObj;
  @State ui: JsonObj = {} as JsonObj;
  @State rules: JsonObj = {} as JsonObj;
  @State notifyCfg: JsonObj = {} as JsonObj;
  @State aiCfg: JsonObj = {} as JsonObj;
  @State users: Array<JsonObj> = [];
  @State toast: string = '';
  @State loaded: boolean = false;
  @State paletteKey: string = 'indigo';
  @State themeMode: string = 'auto';
  @State heroMode: string = 'race';
  @State pbMinKm: string = '3';
  @State brandTitle: string = '';
  @State tagline: string = '';
  @State newUsername: string = '';
  @State newPassword: string = '';

  aboutToAppear(): void {
    void this.load();
  }

  private async load(): Promise<void> {
    const repo: DataRepository = DataRepository.getInstance();
    try {
      const r: JsonObj = await ApiClient.getInstance().get('/api/admin/config');
      this.cfg = Object.keys(getObj(r, 'config')).length > 0 ? getObj(r, 'config') : getObj(r, 'data');
      this.ui = getObj(this.cfg, 'ui_config');
      this.rules = await repo.loadSystemRules();
      this.notifyCfg = await repo.loadSettings();
      this.users = getArr(await ApiClient.getInstance().get('/api/admin/users'), 'users');
      this.syncFields();
    } catch (e) {
      this.toast = e instanceof Error ? e.message : '仅管理员可访问后台设置';
    }
    this.loaded = true;
  }

  private syncFields(): void {
    this.paletteKey = getStr(this.ui, 'palette', SessionStore.getConfigStr('palette', 'indigo'));
    this.themeMode = getStr(this.ui, 'theme_mode', SessionStore.getConfigStr('theme_mode', 'auto'));
    this.heroMode = getStr(this.ui, 'hero_mode', 'race');
    this.pbMinKm = getNum(this.ui, 'pb_min_km', 3) > 0 ? String(getNum(this.ui, 'pb_min_km', 3)) : '0';
    this.brandTitle = getStr(this.rules, 'site_name', '');
    this.tagline = getStr(this.rules, 'site_tagline', '');
  }

  private async saveUi(part: JsonObj): Promise<void> {
    try {
      await ApiClient.getInstance().post('/api/admin/config', { 'ui_config': part });
      this.toast = '已保存到服务器';
      this.onReload();
    } catch (e) {
      this.toast = e instanceof Error ? e.message : '保存失败';
    }
  }

  private async saveRules(): Promise<void> {
    try {
      await ApiClient.getInstance().post('/api/system/rules', {
        'site_name': this.brandTitle, 'site_tagline': this.tagline
      });
      this.toast = '系统规则已保存';
      this.onReload();
    } catch (e) {
      this.toast = e instanceof Error ? e.message : '保存失败';
    }
  }

  private async createUser(): Promise<void> {
    try {
      await ApiClient.getInstance().post('/api/admin/users', {
        'username': this.newUsername.trim(), 'password': this.newPassword
      });
      this.newUsername = '';
      this.newPassword = '';
      this.toast = '用户已创建';
      this.users = getArr(await ApiClient.getInstance().get('/api/admin/users'), 'users');
    } catch (e) {
      this.toast = e instanceof Error ? e.message : '创建失败';
    }
  }

  build() {
    Column() {
      Row({ space: 8 }) {
        SectionTitle({ c: this.c, title: '后台设置' })
        Blank()
        Text(SessionStore.getUser().username).fontSize(12).fontColor(this.c.sub)
      }.width('100%').padding({ left: 14, right: 14, top: 10 })

      Scroll() {
        Column({ space: 8 }) {
          Row({ space: 6 }) {
            ForEach(this.groups, (g: string, i: number) => {
              Text(g).fontSize(11)
                .fontColor(this.groupIdx === i ? this.c.card : this.c.primary)
                .backgroundColor(this.groupIdx === i ? this.c.primary : this.c.primarySoft)
                .padding({ left: 8, right: 8, top: 5, bottom: 5 }).borderRadius(99)
                .onClick(() => { this.groupIdx = i; })
            }, (g: string) => g)
          }.width('100%')

          if (this.toast.length > 0) {
            Text(this.toast).fontSize(12).fontColor(this.c.card).backgroundColor(this.c.primary)
              .padding({ left: 10, right: 10, top: 5, bottom: 5 }).borderRadius(8).width('100%')
              .onClick(() => { this.toast = ''; })
          }

          if (!this.loaded) {
            StateBox({ c: this.c, text: '正在加载配置…', loading: true })
          } else {
            Column({ space: 12 }) {
              if (this.groupIdx === 0) {
                Text('配色模板（5 套浅色 + 自动深色）').fontSize(14).fontWeight(FontWeight.Bold).fontColor(this.c.ink)
                Flex({ wrap: FlexWrap.Wrap }) {
                  ForEach(keysOf(PALETTES), (k: string) => {
                    Row({ space: 6 }) {
                      Circle().width(14).height(14).fill(PALETTES[k].primary)
                      Text(k).fontSize(12).fontColor(this.paletteKey === k ? this.c.card : this.c.ink)
                    }
                    .padding({ left: 10, right: 10, top: 6, bottom: 6 })
                    .backgroundColor(this.paletteKey === k ? this.c.primary : this.c.card)
                    .borderRadius(99)
                    .onClick(() => {
                      this.paletteKey = k;
                      SessionStore.setConfigValue('palette', k);
                      void this.saveUi({ 'palette': k });
                      this.onThemeChanged();
                    })
                  }, (k: string) => k)
                }
                Text('深色模式').fontSize(14).fontWeight(FontWeight.Bold).fontColor(this.c.ink)
                Row({ space: 8 }) {
                  ForEach(['auto', 'light', 'dark'], (m: string) => {
                    Text(m === 'auto' ? '自动' : (m === 'light' ? '浅色' : '深色')).fontSize(12)
                      .fontColor(this.themeMode === m ? this.c.card : this.c.primary)
                      .backgroundColor(this.themeMode === m ? this.c.primary : this.c.primarySoft)
                      .padding({ left: 10, right: 10, top: 5, bottom: 5 }).borderRadius(99)
                      .onClick(() => {
                        this.themeMode = m;
                        SessionStore.setConfigValue('theme_mode', m);
                        void this.saveUi({ 'theme_mode': m });
                        this.onThemeChanged();
                      })
                  }, (m: string) => m)
                }
                Text('Hero 展示模式').fontSize(14).fontWeight(FontWeight.Bold).fontColor(this.c.ink)
                Row({ space: 8 }) {
                  ForEach(['race', 'recent', 'mixed'], (m: string) => {
                    Text(m).fontSize(12)
                      .fontColor(this.heroMode === m ? this.c.card : this.c.primary)
                      .backgroundColor(this.heroMode === m ? this.c.primary : this.c.primarySoft)
                      .padding({ left: 10, right: 10, top: 5, bottom: 5 }).borderRadius(99)
                      .onClick(() => {
                        this.heroMode = m;
                        void this.saveUi({ 'hero_mode': m });
                      })
                  }, (m: string) => m)
                }
              } else if (this.groupIdx === 1) {
                Text('数据呈现').fontSize(14).fontWeight(FontWeight.Bold).fontColor(this.c.ink)
                SettingInput({ c: this.c, label: 'PB 最小距离(km)', value: $pbMinKm })
                SettingInput({ c: this.c, label: '品牌标题', value: $brandTitle })
                SettingInput({ c: this.c, label: '站点标语', value: $tagline })
                Button('保存数据呈现设置').width('100%').height(40)
                  .backgroundColor(this.c.primary).fontColor('#FFFFFF')
                  .onClick(() => {
                    void this.saveUi({ 'pb_min_km': Number(this.pbMinKm) });
                    void this.saveRules();
                  })
                Text('导航项（' + String(DEFAULT_NAV.length) + ' 项，改名与排序由网页端后台维护，两端共享）')
                  .fontSize(12).fontColor(this.c.sub)
              } else if (this.groupIdx === 2) {
                Text('训练统计口径').fontSize(14).fontWeight(FontWeight.Bold).fontColor(this.c.ink)
                Text('PB 规则、默认年度视图、装备排名、总览模块开关均存于服务器 ui_config，App 实时读取并联动展示。')
                  .fontSize(12).fontColor(this.c.sub).lineHeight(18)
                ForEach(Object.keys(this.ui).slice(0, 30), (k: string) => {
                  Row() {
                    Text(k).fontSize(11).fontColor(this.c.sub).layoutWeight(1)
                    Text(String(this.ui[k])).fontSize(11).fontColor(this.c.ink).maxLines(2)
                  }.padding({ top: 3, bottom: 3 })
                }, (k: string) => k)
              } else if (this.groupIdx === 3) {
                Text('AI 与通知').fontSize(14).fontWeight(FontWeight.Bold).fontColor(this.c.ink)
                Text('AI 模型 Key（BYOK）、通知渠道与模板均在网页端维护，App 直接调用同源 /api/ai/* 与 /api/notify/* 接口，配置即时生效。')
                  .fontSize(12).fontColor(this.c.sub).lineHeight(18)
                Row({ space: 8 }) {
                  Button('查看 AI 状态').layoutWeight(1).height(38)
                    .backgroundColor(this.c.primarySoft).fontColor(this.c.primary)
                    .onClick(async () => {
                      try {
                        const r: JsonObj = await ApiClient.getInstance().get('/api/ai/status');
                        this.toast = 'AI 已启用：' + (getBool(r, 'enabled') ? '是' : '否');
                      } catch (e) {
                        this.toast = e instanceof Error ? e.message : '查询失败';
                      }
                    })
                  Button('查看通知状态').layoutWeight(1).height(38)
                    .backgroundColor(this.c.primarySoft).fontColor(this.c.primary)
                    .onClick(async () => {
                      try {
                        const r: JsonObj = await ApiClient.getInstance().get('/api/notify/status');
                        this.toast = '通知已启用：' + (getBool(r, 'enabled') ? '是' : '否');
                      } catch (e) {
                        this.toast = e instanceof Error ? e.message : '查询失败';
                      }
                    })
                }
              } else {
                Text('用户管理（仅主管理员）').fontSize(14).fontWeight(FontWeight.Bold).fontColor(this.c.ink)
                ForEach(this.users, (u: JsonObj) => {
                  Row() {
                    Text(getStr(u, 'username')).fontSize(13).fontColor(this.c.ink).layoutWeight(1)
                    if (getBool(u, 'is_admin')) {
                      Text('管理员').fontSize(11).fontColor(this.c.primary)
                    }
                  }.padding(8).backgroundColor(this.c.primarySoft).borderRadius(8).width('100%')
                }, (u: JsonObj) => getStr(u, 'uid'))
                SettingInput({ c: this.c, label: '新账号', value: $newUsername })
                SettingInput({ c: this.c, label: '密码', value: $newPassword })
                Button('创建用户').width('100%').height(40)
                  .backgroundColor(this.c.primary).fontColor('#FFFFFF')
                  .onClick(() => { void this.createUser(); })
              }
            }
            .padding(14).backgroundColor(this.c.card).borderRadius(16)
          }
        }.padding({ left: 12, right: 12, bottom: 28 })
      }
      .width('100%')
      .layoutWeight(1)
    }
    .width('100%').height('100%').backgroundColor(this.c.bg)
  }
}

/** 后台表单输入行（@Link 双向绑定，符合 ArkUI 规范） */
@Component
struct SettingInput {
  @Prop c: PaletteColors;
  @Prop label: string = '';
  @Link value: string;

  build() {
    Row({ space: 8 }) {
      Text(this.label).fontSize(13).fontColor(this.c.sub).width(110)
      TextInput({ text: this.value }).layoutWeight(1).height(40)
        .backgroundColor(this.c.bg).borderRadius(8)
        .onChange((v: string) => { this.value = v; })
    }.width('100%').padding({ top: 4, bottom: 4 })
  }
}
