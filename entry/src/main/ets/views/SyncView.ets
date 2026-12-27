import { PaletteColors } from '../common/Constants';
import { fmtNum, fmtDateCn } from '../common/Format';
import { JsonObj, getStr, getNum, getBool, getObj } from '../common/JsonUtil';
import { Dashboard } from '../data/Models';
import { DataRepository } from '../data/DataRepository';
import { ApiClient } from '../data/ApiClient';
import { SessionStore } from '../data/SessionStore';
import { SectionTitle, StateBox, KpiCell } from '../components/CommonComponents';

/** 数据同步：一键同步、参数同步、个人资料只读卡、intervals 连接状态、用户切换 */
@Component
export struct SyncView {
  @Prop c: PaletteColors;
  @Prop version: number = 0;
  @Watch('onVersion')
  onReload: () => void = () => {};
  onLogout: () => void = () => {};

  @State dash: Dashboard | undefined = undefined;
  @State toast: string = '';
  @State working: boolean = false;
  @State profileOpen: boolean = false;
  @State settingsOpen: boolean = false;
  @State cfg: JsonObj = {} as JsonObj;

  aboutToAppear(): void {
    this.onVersion();
    void this.loadSettings();
  }

  private onVersion(): void {
    this.dash = DataRepository.getInstance().getDashboard();
  }

  private async loadSettings(): Promise<void> {
    try {
      this.cfg = await DataRepository.getInstance().loadSettings();
    } catch (e) {
    }
  }

  private async doSync(): Promise<void> {
    this.working = true;
    this.toast = '正在从服务器同步最新数据…';
    try {
      await DataRepository.getInstance().refresh();
      this.onVersion();
      this.toast = '同步完成，数据已更新';
      this.onReload();
    } catch (e) {
      this.toast = e instanceof Error ? e.message : '同步失败';
    } finally {
      this.working = false;
    }
  }

  private async doSyncParams(): Promise<void> {
    this.working = true;
    this.toast = '正在刷新服务器参数…';
    try {
      await ApiClient.getInstance().get('/api/refresh');
      await this.loadSettings();
      this.onVersion();
      this.toast = '参数已同步';
      this.onReload();
    } catch (e) {
      this.toast = e instanceof Error ? e.message : '参数同步失败';
    } finally {
      this.working = false;
    }
  }

  private async doSyncGear(): Promise<void> {
    this.working = true;
    try {
      await ApiClient.getInstance().post('/api/gear/sync-from-site');
      this.toast = '装备同步完成';
      this.onReload();
    } catch (e) {
      this.toast = e instanceof Error ? e.message : '装备同步失败';
    } finally {
      this.working = false;
    }
  }

  build() {
    Column() {
      Scroll() {
        Column({ space: 14 }) {
          SectionTitle({ c: this.c, title: '数据同步中心', sub: '与网页端共用同一数据库' })

          if (this.toast.length > 0) {
            Text(this.toast).fontSize(12).fontColor(this.c.card)
              .backgroundColor(this.c.primary).padding({ left: 10, right: 10, top: 6, bottom: 6 })
              .borderRadius(8).width('100%')
          }

          Column({ space: 10 }) {
            Text('同步操作').fontSize(15).fontWeight(FontWeight.Bold).fontColor(this.c.ink)
            Button(this.working ? '同步中…' : '🔄 一键同步全部数据')
              .width('100%').height(46).backgroundColor(this.c.primary).fontColor('#FFFFFF')
              .enabled(!this.working).onClick(() => { void this.doSync(); })
            Row({ space: 10 }) {
              Button('刷新参数').layoutWeight(1).height(40)
                .backgroundColor(this.c.primarySoft).fontColor(this.c.primary)
                .onClick(() => { void this.doSyncParams(); })
              Button('同步装备').layoutWeight(1).height(40)
                .backgroundColor(this.c.primarySoft).fontColor(this.c.primary)
                .onClick(() => { void this.doSyncGear(); })
            }.width('100%')
          }.padding(14).backgroundColor(this.c.card).borderRadius(16)

          Column({ space: 10 }) {
            Row() {
              Text('👤 个人信息（只读）').fontSize(15).fontWeight(FontWeight.Bold).fontColor(this.c.ink)
              Blank()
              Text(this.profileOpen ? '收起' : '展开').fontSize(12).fontColor(this.c.primary)
                .onClick(() => { this.profileOpen = !this.profileOpen; })
            }.width('100%')
            if (this.profileOpen) {
              Row({ space: 8 }) {
                KpiCell({ c: this.c, label: '运动员', value: this.dash?.athlete.name ?? '--' })
                KpiCell({ c: this.c, label: '当前体重', value: fmtNum(this.dash?.athlete.weight ?? 0, 2), unit: 'kg' })
                KpiCell({ c: this.c, label: '最大心率', value: fmtNum(this.dash?.athlete.maxHr ?? 0), unit: 'bpm' })
              }.width('100%')
              Text('时区：' + (this.dash?.athlete.timezone ?? '--') + ' · FTP：' + fmtNum(this.dash?.athlete.ftp ?? 0))
                .fontSize(12).fontColor(this.c.sub)
              Text('个人资料由服务器网页端维护，此处只读展示，避免双端写冲突。')
                .fontSize(11).fontColor(this.c.sub)
            }
          }.padding(14).backgroundColor(this.c.card).borderRadius(16)

          Column({ space: 10 }) {
            Row() {
              Text('⚙️ 运动设置').fontSize(15).fontWeight(FontWeight.Bold).fontColor(this.c.ink)
              Blank()
              Text(this.settingsOpen ? '收起' : '展开').fontSize(12).fontColor(this.c.primary)
                .onClick(() => { this.settingsOpen = !this.settingsOpen; })
            }.width('100%')
            if (this.settingsOpen) {
              ForEach(Object.keys(this.cfg).slice(0, 24), (k: string) => {
                Row() {
                  Text(k).fontSize(12).fontColor(this.c.sub).layoutWeight(1)
                  Text(String(this.cfg[k])).fontSize(12).fontColor(this.c.ink).maxLines(2)
                }.padding({ top: 4, bottom: 4 }).width('100%')
              }, (k: string) => k)
            }
          }.padding(14).backgroundColor(this.c.card).borderRadius(16)

          Column({ space: 8 }) {
            Text('会话').fontSize(15).fontWeight(FontWeight.Bold).fontColor(this.c.ink)
            Text('当前用户：' + SessionStore.getUser().username + (SessionStore.getUser().isAdmin ? '（管理员）' : ''))
              .fontSize(13).fontColor(this.c.sub)
            Text('服务器：' + ApiClient.getInstance().getUrl()).fontSize(12).fontColor(this.c.sub)
            Text('数据更新时间：' + (this.dash?.generated ?? '--')).fontSize(11).fontColor(this.c.sub)
            Button('退出登录').width('100%').height(42).backgroundColor('#FFF1F2').fontColor('#E11D48')
              .onClick(() => { this.onLogout(); })
          }.padding(14).backgroundColor(this.c.card).borderRadius(16)
        }.padding({ left: 12, right: 12, top: 12, bottom: 28 })
      }
      .width('100%')
      .layoutWeight(1)
    }
    .width('100%')
    .height('100%')
    .backgroundColor(this.c.bg)
  }
}
