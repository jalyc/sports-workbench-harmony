import { PaletteColors } from '../common/Constants';
import { AuthStatus } from '../data/Models';
import { DataRepository } from '../data/DataRepository';

/** 原生登录 / 首次初始化页（与网页端登录页同主题色联动） */
@Component
export struct LoginView {
  @Prop c: PaletteColors;
  @Prop status: AuthStatus;
  onSuccess: () => void = () => {};

  @State username: string = 'admin';
  @State password: string = '';
  @State working: boolean = false;
  @State errorMsg: string = '';

  private async submit(): Promise<void> {
    if (this.username.trim().length === 0 || this.password.length === 0) {
      this.errorMsg = '请输入账号和密码';
      return;
    }
    this.working = true;
    this.errorMsg = '';
    try {
      const repo: DataRepository = DataRepository.getInstance();
      if (this.status.needSetup) {
        await repo.setup(this.username.trim(), this.password);
      } else {
        await repo.login(this.username.trim(), this.password);
      }
      this.onSuccess();
    } catch (e) {
      this.errorMsg = e instanceof Error ? e.message : '登录失败';
    } finally {
      this.working = false;
    }
  }

  build() {
    Column() {
      Column({ space: 8 }) {
        Text('🏃').fontSize(56)
        Text(this.status.siteName).fontSize(26).fontWeight(FontWeight.Bold).fontColor(this.c.ink)
        if (this.status.siteTagline.length > 0) {
          Text(this.status.siteTagline).fontSize(13).fontColor(this.c.sub).textAlign(TextAlign.Center)
        }
      }
      .margin({ top: 60, bottom: 36 })

      Column({ space: 14 }) {
        Text(this.status.needSetup ? '初始化主管理员' : '登录工作台')
          .fontSize(18).fontWeight(FontWeight.Bold).fontColor(this.c.ink).alignSelf(ItemAlign.Start)

        TextInput({ placeholder: '账号', text: this.username })
          .height(48).fontSize(15).backgroundColor(this.c.card)
          .border({ width: 1, color: this.c.line }).borderRadius(12)
          .onChange((v: string) => { this.username = v; })

        TextInput({ placeholder: '密码', text: this.password })
          .type(InputType.Password)
          .height(48).fontSize(15).backgroundColor(this.c.card)
          .border({ width: 1, color: this.c.line }).borderRadius(12)
          .onChange((v: string) => { this.password = v; })
          .onSubmit(() => { void this.submit(); })

        if (this.errorMsg.length > 0) {
          Text(this.errorMsg).fontSize(12).fontColor('#E11D48')
        }

        Button(this.working ? '处理中…' : (this.status.needSetup ? '创建并进入' : '登录'))
          .width('100%').height(48).fontSize(16).fontWeight(FontWeight.Bold)
          .backgroundColor(this.c.primary).fontColor('#FFFFFF').borderRadius(12)
          .enabled(!this.working)
          .onClick(() => { void this.submit(); })

        Text('数据与网页端共用同一服务器数据库')
          .fontSize(11).fontColor(this.c.sub).margin({ top: 6 })
      }
      .width('100%')
      .padding(22)
      .backgroundColor(this.c.card)
      .borderRadius(18)
      .shadow({ radius: 12, color: '#14000000', offsetX: 0, offsetY: 4 })

      Blank()
      Text('HarmonyOS 原生客户端 · ' + this.c.primary)
        .fontSize(11).fontColor(this.c.sub).margin({ bottom: 20 })
    }
    .width('100%')
    .height('100%')
    .backgroundColor(this.c.bg)
    .padding({ left: 20, right: 20 })
    .justifyContent(FlexAlign.Start)
  }
}
