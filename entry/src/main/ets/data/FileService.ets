import { http } from '@kit.NetworkKit';
import { picker, fileIo as fs } from '@kit.CoreFileKit';
import { ApiClient } from './ApiClient';
import { SessionStore } from './SessionStore';
import { JsonObj } from '../common/JsonUtil';

/** 文件导出服务：Excel 下载到系统文件选择器，与网页端 /api/plans/export 同源 */
export class FileService {
  /** 通用 GET 下载（带鉴权）并弹出系统文件保存选择器：用于 /api/admin/export?fmt=json|csv|zip */
  static async downloadGet(path: string, defaultName: string): Promise<string> {
    const req: http.HttpRequest = http.createHttp();
    const options: http.HttpRequestOptions = {
      method: http.RequestMethod.GET,
      header: {
        'X-Admin-Token': SessionStore.getToken()
      },
      expectDataType: http.HttpDataType.ARRAY_BUFFER,
      connectTimeout: 20000,
      readTimeout: 60000
    };
    try {
      const res: http.HttpResponse = await req.request(ApiClient.getInstance().getUrl() + path, options);
      if (res.responseCode < 200 || res.responseCode >= 300) {
        throw new Error('导出失败(' + String(res.responseCode) + ')');
      }
      if (!(res.result instanceof ArrayBuffer)) {
        throw new Error('导出文件格式错误');
      }
      const buf: ArrayBuffer = res.result as ArrayBuffer;
      const docPicker: picker.DocumentViewPicker = new picker.DocumentViewPicker();
      const saveOpt: picker.DocumentSaveOptions = { newFileNames: [defaultName] };
      let uris: Array<string> = [];
      try {
        uris = await docPicker.save(saveOpt);
      } catch (e) {
        return '';
      }
      if (uris.length === 0) {
        return '';
      }
      let file: fs.File | undefined = undefined;
      try {
        file = fs.openSync(uris[0], fs.OpenMode.WRITE_ONLY | fs.OpenMode.CREATE | fs.OpenMode.TRUNC);
      } catch (e) {
        return '';
      }
      if (file === undefined) {
        return '';
      }
      const opened: fs.File = file;
      try {
        fs.writeSync(opened.fd, buf);
      } catch (e) {
        return '';
      } finally {
        try {
          fs.closeSync(opened);
        } catch (e) {
        }
      }
      return defaultName;
    } catch (e) {
      return '';
    } finally {
      try {
        req.destroy();
      } catch (e) {
      }
    }
  }

  static async downloadExcel(body: JsonObj, defaultName: string): Promise<string> {
    const req: http.HttpRequest = http.createHttp();
    const options: http.HttpRequestOptions = {
      method: http.RequestMethod.POST,
      header: {
        'X-Admin-Token': SessionStore.getToken(),
        'Content-Type': 'application/json; charset=utf-8'
      },
      expectDataType: http.HttpDataType.ARRAY_BUFFER,
      connectTimeout: 20000,
      readTimeout: 60000,
      extraData: JSON.stringify(body)
    };
    try {
      const res: http.HttpResponse = await req.request(ApiClient.getInstance().getUrl() + '/api/plans/export', options);
      if (res.responseCode < 200 || res.responseCode >= 300) {
        throw new Error('导出失败(' + String(res.responseCode) + ')');
      }
      if (!(res.result instanceof ArrayBuffer)) {
        throw new Error('导出文件格式错误');
      }
      const buf: ArrayBuffer = res.result as ArrayBuffer;
      const docPicker: picker.DocumentViewPicker = new picker.DocumentViewPicker();
      const saveOpt: picker.DocumentSaveOptions = {
        newFileNames: [defaultName]
      };
      let uris: Array<string> = [];
      try {
        uris = await docPicker.save(saveOpt);
      } catch (e) {
        return '';
      }
      if (uris.length === 0) {
        return '';
      }
      let file: fs.File | undefined = undefined;
      try {
        file = fs.openSync(uris[0], fs.OpenMode.WRITE_ONLY | fs.OpenMode.CREATE | fs.OpenMode.TRUNC);
      } catch (e) {
        return '';
      }
      if (file === undefined) {
        return '';
      }
      const opened: fs.File = file;
      try {
        fs.writeSync(opened.fd, buf);
      } catch (e) {
        return '';
      } finally {
        try {
          fs.closeSync(opened);
        } catch (e) {
        }
      }
      return defaultName;
    } catch (e) {
      return '';
    } finally {
      try {
        req.destroy();
      } catch (e) {
      }
    }
  }
}
