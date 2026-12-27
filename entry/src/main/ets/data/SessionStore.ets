import { preferences } from '@kit.ArkData';
import { TOKEN_KEY, USER_KEY, CONFIG_KEY } from '../common/Constants';
import { JsonObj, parseObj, getStr } from '../common/JsonUtil';
import { UserInfo, userFromJson } from './Models';

/** 会话与轻量偏好持久化：只保存 token / 用户 / 主题偏好，业务数据全部在服务器 */
export class SessionStore {
  private static store: preferences.Preferences | undefined = undefined;
  private static token: string = '';
  private static user: UserInfo = { uid: '', username: '', isAdmin: false };
  private static config: JsonObj = {} as JsonObj;
  private static ready: boolean = false;

  static async init(context: Context): Promise<void> {
    try {
      SessionStore.store = await preferences.getPreferences(context, 'sports_workbench_session');
      SessionStore.token = await SessionStore.store.get(TOKEN_KEY, '') as string;
      SessionStore.user = userFromJson(parseObj(await SessionStore.store.get(USER_KEY, '{}') as string));
      SessionStore.config = parseObj(await SessionStore.store.get(CONFIG_KEY, '{}') as string);
      SessionStore.ready = true;
    } catch (e) {
      SessionStore.ready = true;
    }
  }

  static isReady(): boolean {
    return SessionStore.ready;
  }

  static getToken(): string {
    return SessionStore.token;
  }

  static setToken(token: string): void {
    SessionStore.token = token;
    void SessionStore.persist(TOKEN_KEY, token);
  }

  static getUser(): UserInfo {
    return SessionStore.user;
  }

  static setUser(u: UserInfo): void {
    SessionStore.user = u;
    void SessionStore.persist(USER_KEY, JSON.stringify(u));
  }

  static getConfig(): JsonObj {
    return SessionStore.config;
  }

  static getConfigStr(key: string, fallback: string = ''): string {
    return getStr(SessionStore.config, key, fallback);
  }

  static setConfigValue(key: string, value: string): void {
    SessionStore.config[key] = value;
    void SessionStore.persist(CONFIG_KEY, JSON.stringify(SessionStore.config));
  }

  static async persist(key: string, value: string): Promise<void> {
    if (SessionStore.store === undefined) {
      return;
    }
    try {
      await SessionStore.store.put(key, value);
      await SessionStore.store.flush();
    } catch (e) {
    }
  }

  static clear(): void {
    SessionStore.token = '';
    SessionStore.user = { uid: '', username: '', isAdmin: false };
    void SessionStore.persist(TOKEN_KEY, '');
    void SessionStore.persist(USER_KEY, '{}');
  }
}
