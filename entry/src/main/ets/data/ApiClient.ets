import { http } from '@kit.NetworkKit';
import { API_BASE_URL } from '../common/Constants';
import { JsonObj, parseObj, getStr } from '../common/JsonUtil';
import { SessionStore } from './SessionStore';

/**
 * 统一网络层：与网页端共用 https://sp.lyc.fan 的同一套 FastAPI 接口与 SQLite 数据库。
 * 所有请求（含图片）统一携带 X-Admin-Token，与后端 _req_token() 对齐。
 */
export class ApiError extends Error {
  status: number;
  constructor(message: string, status: number = 0) {
    super(message);
    this.name = 'ApiError';
    this.status = status;
  }
}

export class ApiClient {
  private static instance: ApiClient = new ApiClient();
  private baseUrl: string = API_BASE_URL;

  static getInstance(): ApiClient {
    return ApiClient.instance;
  }

  setBaseUrl(url: string): void {
    if (url.length > 0) {
      this.baseUrl = url.replace(new RegExp('/+$'), '');
    }
  }

  getUrl(): string {
    return this.baseUrl;
  }

  private buildHeaders(jsonBody: boolean): Record<string, string> {
    const h: Record<string, string> = {
      'X-Admin-Token': SessionStore.getToken(),
      'Accept': 'application/json'
    };
    if (jsonBody) {
      h['Content-Type'] = 'application/json; charset=utf-8';
    }
    return h;
  }

  async request(method: string, path: string, body?: JsonObj): Promise<JsonObj> {
    const req: http.HttpRequest = http.createHttp();
    const fullUrl: string = path.startsWith('http') ? path : (this.baseUrl + path);
    const hasBody: boolean = body !== undefined && (method === 'POST' || method === 'PUT' || method === 'PATCH' || method === 'DELETE');
    const options: http.HttpRequestOptions = {
      method: method as http.RequestMethod,
      header: this.buildHeaders(hasBody),
      expectDataType: http.HttpDataType.STRING,
      connectTimeout: 20000,
      readTimeout: 45000,
      usingCache: false
    };
    if (hasBody && body !== undefined) {
      options.extraData = JSON.stringify(body);
    }
    try {
      const res: http.HttpResponse = await req.request(fullUrl, options);
      const code: number = res.responseCode;
      const text: string = typeof res.result === 'string' ? (res.result as string) : String(res.result ?? '');
      if (code < 200 || code >= 300) {
        const errObj: JsonObj = parseObj(text);
        throw new ApiError(getStr(errObj, 'error', '请求失败(' + String(code) + ')'), code);
      }
      const parsed: JsonObj = parseObj(text);
      if (getStr(parsed, 'ok') === 'false') {
        throw new ApiError(getStr(parsed, 'error', '服务器返回错误'), code);
      }
      return parsed;
    } catch (e) {
      const msg: string = e instanceof Error ? e.message : String(e);
      if (e instanceof ApiError) {
        if (e.status === 401) {
          SessionStore.setToken('');
        }
        throw new ApiError(msg, e.status);
      }
      if (msg.indexOf('401') >= 0) {
        SessionStore.setToken('');
        throw new ApiError('登录已过期，请重新登录', 401);
      }
      throw new ApiError('网络连接失败：' + msg, 0);
    } finally {
      try {
        req.destroy();
      } catch (e) {
      }
    }
  }

  async get(path: string): Promise<JsonObj> {
    return this.request('GET', path);
  }

  async post(path: string, body?: JsonObj): Promise<JsonObj> {
    return this.request('POST', path, body ?? ({} as JsonObj));
  }

  async put(path: string, body?: JsonObj): Promise<JsonObj> {
    return this.request('PUT', path, body ?? ({} as JsonObj));
  }

  async del(path: string, body?: JsonObj): Promise<JsonObj> {
    return this.request('DELETE', path, body);
  }

  /** 下载需要鉴权的图片字节（ArrayBuffer），供 ImageService 解码 PixelMap */
  async getBytes(path: string): Promise<ArrayBuffer> {
    const req: http.HttpRequest = http.createHttp();
    const fullUrl: string = path.startsWith('http') ? path : (this.baseUrl + path);
    const options: http.HttpRequestOptions = {
      method: http.RequestMethod.GET,
      header: this.buildHeaders(false),
      expectDataType: http.HttpDataType.ARRAY_BUFFER,
      connectTimeout: 15000,
      readTimeout: 30000,
      usingCache: true
    };
    try {
      const res: http.HttpResponse = await req.request(fullUrl, options);
      if (res.responseCode < 200 || res.responseCode >= 300) {
        throw new ApiError('图片加载失败(' + String(res.responseCode) + ')', res.responseCode);
      }
      if (res.result instanceof ArrayBuffer) {
        return res.result as ArrayBuffer;
      }
      throw new ApiError('图片数据格式错误');
    } catch (e) {
      if (e instanceof ApiError) {
        throw new ApiError(e.message, e.status);
      }
      const msg: string = e instanceof Error ? e.message : String(e);
      throw new ApiError('图片加载失败：' + msg, 0);
    } finally {
      try {
        req.destroy();
      } catch (e) {
      }
    }
  }

  /** 图片接口完整路径（供头像/装备/活动照片/赛事证书等使用） */
  imageUrl(path: string): string {
    if (path.startsWith('http')) {
      return path;
    }
    return this.baseUrl + (path.startsWith('/') ? path : ('/' + path));
  }
}
