import { image } from '@kit.ImageKit';
import { photoAccessHelper } from '@kit.MediaLibraryKit';
import { fileIo as fs } from '@kit.CoreFileKit';
import { util } from '@kit.ArkTS';
import { ApiClient } from './ApiClient';
import { JsonObj, getStr } from '../common/JsonUtil';

/**
 * 图片服务：与网页端共用服务器图片存储（/api 图片接口）。
 * 所有读取均带 X-Admin-Token，通过 ArrayBuffer 解码为 PixelMap；
 * 上传通过系统相册选择器 → base64 → JSON POST，与后端 UploadFile 接口完全对齐。
 */
export class ImageService {
  private static pixelCache: Map<string, image.PixelMap> = new Map<string, image.PixelMap>();
  private static pending: Map<string, Promise<image.PixelMap | undefined>> = new Map();

  static async load(path: string): Promise<image.PixelMap | undefined> {
    if (!path || path.length === 0) {
      return undefined;
    }
    const url: string = ApiClient.getInstance().imageUrl(path);
    const cached: image.PixelMap | undefined = ImageService.pixelCache.get(url);
    if (cached !== undefined) {
      return cached;
    }
    const running: Promise<image.PixelMap | undefined> | undefined = ImageService.pending.get(url);
    if (running !== undefined) {
      return running;
    }
    const task: Promise<image.PixelMap | undefined> = (async () => {
      try {
        const buf: ArrayBuffer = await ApiClient.getInstance().getBytes(url);
        const src: image.ImageSource = image.createImageSource(buf);
        const pm: image.PixelMap = await src.createPixelMap();
        if (ImageService.pixelCache.size > 80) {
          let firstKey: string = '';
          for (const k of ImageService.pixelCache.keys()) {
            firstKey = k;
            break;
          }
          if (firstKey.length > 0) {
            const old: image.PixelMap | undefined = ImageService.pixelCache.get(firstKey);
            ImageService.pixelCache.delete(firstKey);
            if (old !== undefined) {
              try {
                await old.release();
              } catch (e) {
              }
            }
          }
        }
        ImageService.pixelCache.set(url, pm);
        return pm;
      } catch (e) {
        return undefined;
      } finally {
        ImageService.pending.delete(url);
      }
    })();
    ImageService.pending.set(url, task);
    return task;
  }

  static clearCache(): void {
    ImageService.pixelCache.forEach((pm: image.PixelMap) => {
      try {
        void pm.release();
      } catch (e) {
      }
    });
    ImageService.pixelCache.clear();
  }

  /** 唤起系统相册选一张图片，返回纯 base64 字符串（不含 dataURL 前缀，上限 8MB） */
  static async pickBase64(): Promise<string> {
    let uri: string = '';
    try {
      const phPicker: photoAccessHelper.PhotoViewPicker = new photoAccessHelper.PhotoViewPicker();
      const result: photoAccessHelper.PhotoSelectResult = await phPicker.select({
        MIMEType: photoAccessHelper.PhotoViewMIMETypes.IMAGE_TYPE,
        maxSelectNumber: 1
      });
      if (result.photoUris.length > 0) {
        uri = result.photoUris[0];
      }
    } catch (e) {
      return '';
    }
    if (uri.length === 0) {
      return '';
    }
    let statSize: number = 0;
    try {
      statSize = fs.statSync(uri).size;
    } catch (e) {
      return '';
    }
    if (statSize > 8 * 1024 * 1024) {
      throw new Error('图片过大（上限 8MB）');
    }
    let file: fs.File | undefined = undefined;
    try {
      file = fs.openSync(uri, fs.OpenMode.READ_ONLY);
    } catch (e) {
      return '';
    }
    if (file === undefined) {
      return '';
    }
    const opened: fs.File = file;
    try {
      const buf: ArrayBuffer = new ArrayBuffer(statSize);
      try {
        fs.readSync(opened.fd, buf);
      } catch (e) {
        return '';
      }
      return new util.Base64Helper().encodeToStringSync(new Uint8Array(buf));
    } finally {
      try {
        fs.closeSync(opened);
      } catch (e) {
      }
    }
  }

  static async upload(path: string, body: JsonObj): Promise<JsonObj> {
    const r: JsonObj = await ApiClient.getInstance().post(path, body);
    ImageService.clearCache();
    return r;
  }

  static async uploadGearImage(gid: string): Promise<boolean> {
    const data: string = await ImageService.pickBase64();
    if (data.length === 0) {
      return false;
    }
    const r: JsonObj = await ImageService.upload('/api/gear/image', { 'id': gid, 'data': data });
    return getStr(r, 'ok') === 'true';
  }

  static async uploadActivityPhoto(aid: string, idx: number): Promise<boolean> {
    const data: string = await ImageService.pickBase64();
    if (data.length === 0) {
      return false;
    }
    const r: JsonObj = await ImageService.upload('/api/activity/photo', { 'id': aid, 'idx': idx, 'data': data });
    return getStr(r, 'ok') === 'true';
  }

  static async uploadRaceImage(aid: string, kind: string): Promise<boolean> {
    const data: string = await ImageService.pickBase64();
    if (data.length === 0) {
      return false;
    }
    const r: JsonObj = await ImageService.upload('/api/activity/race-image', { 'id': aid, 'kind': kind, 'data': data });
    return getStr(r, 'ok') === 'true';
  }

  static async uploadGearRetireImage(gid: string, idx: number): Promise<boolean> {
    const data: string = await ImageService.pickBase64();
    if (data.length === 0) {
      return false;
    }
    const r: JsonObj = await ImageService.upload('/api/gear/retire-image', { 'id': gid, 'idx': idx, 'data': data });
    return getStr(r, 'ok') === 'true';
  }

  static async uploadAvatar(): Promise<boolean> {
    const data: string = await ImageService.pickBase64();
    if (data.length === 0) {
      return false;
    }
    const r: JsonObj = await ImageService.upload('/api/avatar', { 'data': data });
    return getStr(r, 'ok') === 'true';
  }
}
