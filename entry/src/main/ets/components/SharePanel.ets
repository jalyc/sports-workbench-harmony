import { image } from '@kit.ImageKit';
import { photoAccessHelper } from '@kit.MediaLibraryKit';
import { fileIo as fs } from '@kit.CoreFileKit';
import { PaletteColors } from '../common/Constants';
import { JsonObj, getStr, getNum, getBool, getArr, getObj, getStrArr, hasKey, parseObj } from '../common/JsonUtil';
import { fmtNum, fmtDurClock } from '../common/Format';
import { ApiClient } from '../data/ApiClient';
import { ImageService } from '../data/ImageService';
import { SessionStore } from '../data/SessionStore';

/** 12 套长图配色模板（与网页端 SHARE_THEMES 一一对应） */
interface ShareTheme {
  key: string;
  name: string;
  c1: string;
  c2: string;
  bg: string;
  card: string;
  line: string;
  ink: string;
  sub: string;
  dim: string;
  accent: string;
  hot: string;
  track: string;
  headInk: string;
  dark: boolean;
  lightHead: boolean;
  palette: string;
}

interface ShareModuleDef {
  key: string;
  label: string;
  noSort: boolean;
  availKind: string;
}

interface AiGroupSpec {
  label: string;
  key: string;
  color: string;
  ico: string;
  line: boolean;
}

interface AiBlockSpec {
  kind: string;
  label: string;
  color: string;
  lines: Array<string>;
}

interface MetricCell {
  num: string;
  unit: string;
  label: string;
}

interface InsightRow {
  label: string;
  value: string;
}

interface RaceMarkRow {
  label: string;
  lines: Array<string>;
}

const SHARE_W: number = 720;
const SHARE_PAD: number = 40;
const SHARE_VIEW_W: number = 320;
const SHARE_MAX_VP: number = 1850;
const SHARE_FONT_LARGE: number = 1.12;

const SHARE_THEMES: Array<ShareTheme> = [
  {
    key: 'abyss', name: '深渊蓝', c1: '#1b2a4a', c2: '#3a1f35', bg: '#14161c', card: '#1e212a',
    line: '#2b2f3a', ink: '#ffffff', sub: '#a8b0c0', dim: '#7b8496', accent: '#818cf8',
    hot: '#ff6b5e', track: '#2b2f3a', headInk: '#c7cfdd', dark: true, lightHead: false, palette: ''
  },
  {
    key: 'ember', name: '赤焰橙', c1: '#4a1f12', c2: '#5a1622', bg: '#1a1412', card: '#2a201c',
    line: '#3a2b24', ink: '#ffffff', sub: '#d3b7a8', dim: '#a88473', accent: '#fb923c',
    hot: '#ff5722', track: '#3a2b24', headInk: '#f0cdb8', dark: true, lightHead: false, palette: ''
  },
  {
    key: 'forest', name: '森林绿', c1: '#12332b', c2: '#1b2a24', bg: '#101a17', card: '#182722',
    line: '#254039', ink: '#ffffff', sub: '#a8c6bb', dim: '#7a9b8e', accent: '#34d399',
    hot: '#f59e0b', track: '#254039', headInk: '#bcdcd0', dark: true, lightHead: false, palette: 'forest'
  },
  {
    key: 'nocturne', name: '极夜紫', c1: '#2a1546', c2: '#3a1f4a', bg: '#17131f', card: '#221b30',
    line: '#342a46', ink: '#ffffff', sub: '#bdb0cf', dim: '#8e80a3', accent: '#c084fc',
    hot: '#f472b6', track: '#342a46', headInk: '#d6c7e8', dark: true, lightHead: false, palette: ''
  },
  {
    key: 'paper', name: '暖阳黄', c1: '#fef3c7', c2: '#fde68a', bg: '#fffdf7', card: '#fffaf0',
    line: '#f4e7c8', ink: '#0f172a', sub: '#475569', dim: '#94a3b8', accent: '#d97706',
    hot: '#e11d48', track: '#f7eeda', headInk: '#92400e', dark: false, lightHead: true, palette: 'indigo'
  },
  {
    key: 'mist', name: '雾蓝', c1: '#1d4ed8', c2: '#0891b2', bg: '#f2f7fd', card: '#ffffff',
    line: '#dbe6f3', ink: '#0f172a', sub: '#475569', dim: '#94a3b8', accent: '#2563eb',
    hot: '#ea580c', track: '#e3edf8', headInk: '#dbeafe', dark: false, lightHead: false, palette: 'ocean'
  },
  {
    key: 'sage', name: '浅绿', c1: '#047857', c2: '#0d9488', bg: '#f2faf6', card: '#ffffff',
    line: '#d9ece1', ink: '#0f172a', sub: '#475569', dim: '#94a3b8', accent: '#059669',
    hot: '#ea580c', track: '#e2f0e9', headInk: '#d1fae5', dark: false, lightHead: false, palette: 'forest-alt'
  },
  {
    key: 'cream', name: '米黄', c1: '#c2410c', c2: '#ea580c', bg: '#fdf9f3', card: '#ffffff',
    line: '#f0e5d6', ink: '#0f172a', sub: '#475569', dim: '#94a3b8', accent: '#ea580c',
    hot: '#e11d48', track: '#f2e9dc', headInk: '#ffedd5', dark: false, lightHead: false, palette: 'sunset'
  },
  {
    key: 'blush', name: '浅粉', c1: '#be185d', c2: '#c026d3', bg: '#fdf5f9', card: '#ffffff',
    line: '#f3dfe9', ink: '#0f172a', sub: '#475569', dim: '#94a3b8', accent: '#db2777',
    hot: '#ea580c', track: '#f5e4ee', headInk: '#fce7f3', dark: false, lightHead: false, palette: 'rose'
  },
  {
    key: 'slate', name: '浅灰', c1: '#334155', c2: '#475569', bg: '#f6f7f9', card: '#ffffff',
    line: '#e2e8f0', ink: '#0f172a', sub: '#475569', dim: '#94a3b8', accent: '#475569',
    hot: '#e11d48', track: '#e9edf3', headInk: '#e2e8f0', dark: false, lightHead: false, palette: ''
  },
  {
    key: 'snow', name: '雪白', c1: '#f8fafc', c2: '#e8edf4', bg: '#ffffff', card: '#ffffff',
    line: '#e8edf4', ink: '#0f172a', sub: '#475569', dim: '#94a3b8', accent: '#334155',
    hot: '#dc2626', track: '#eef2f7', headInk: '#334155', dark: false, lightHead: true, palette: ''
  },
  {
    key: 'sky', name: '天青', c1: '#e0f2fe', c2: '#bae6fd', bg: '#f7fcff', card: '#ffffff',
    line: '#d7ecf7', ink: '#0f172a', sub: '#475569', dim: '#94a3b8', accent: '#0284c7',
    hot: '#ea580c', track: '#e3f2fb', headInk: '#075985', dark: false, lightHead: false, palette: ''
  }
];

/** 可勾选模块（默认顺序 = 出图顺序）；availKind: all|ai|raceAi|race|gear|photo */
const SHARE_MODULES: Array<ShareModuleDef> = [
  { key: 'paceBar', label: '最快/最慢条', noSort: false, availKind: 'all' },
  { key: 'metrics', label: '核心指标', noSort: false, availKind: 'all' },
  { key: 'hrZones', label: '心率区间', noSort: false, availKind: 'all' },
  { key: 'paceZones', label: '配速区间', noSort: false, availKind: 'all' },
  { key: 'insights', label: '进阶分析', noSort: false, availKind: 'all' },
  { key: 'splits', label: '每公里分段', noSort: false, availKind: 'all' },
  { key: 'ai', label: 'AI 教练解读', noSort: false, availKind: 'ai' },
  { key: 'pb', label: 'AI PB 点评', noSort: false, availKind: 'ai' },
  { key: 'race', label: 'AI 赛事复盘', noSort: false, availKind: 'raceAi' },
  { key: 'raceMark', label: '赛事标记', noSort: false, availKind: 'race' },
  { key: 'gearMark', label: '装备标记（头图）', noSort: true, availKind: 'gear' },
  { key: 'photoBg', label: '照片背景（头图）', noSort: true, availKind: 'photo' }
];

const SHARE_CFG_KEY: string = 'share_cfg';

function themeByKey(k: string): ShareTheme {
  for (let i = 0; i < SHARE_THEMES.length; i++) {
    if (SHARE_THEMES[i].key === k) {
      return SHARE_THEMES[i];
    }
  }
  return SHARE_THEMES[4];
}

function hexDigits(h: string): Array<number> {
  let s: string = h;
  if (s.indexOf('#') === 0) {
    s = s.slice(1);
  }
  const out: Array<number> = [0, 0, 0];
  if (s.length >= 6) {
    out[0] = parseInt(s.slice(0, 2), 16);
    out[1] = parseInt(s.slice(2, 4), 16);
    out[2] = parseInt(s.slice(4, 6), 16);
  }
  return out;
}

function hex2(v: number): string {
  const s: string = Math.max(0, Math.min(255, Math.round(v))).toString(16);
  return s.length < 2 ? ('0' + s) : s;
}

function shareMix(a: string, b: string, t: number): string {
  const A: Array<number> = hexDigits(a);
  const B: Array<number> = hexDigits(b);
  return '#' + hex2(A[0] + (B[0] - A[0]) * t) + hex2(A[1] + (B[1] - A[1]) * t) +
  hex2(A[2] + (B[2] - A[2]) * t);
}

function shareRgba(h: string, a: number): string {
  const A: Array<number> = hexDigits(h);
  return 'rgba(' + String(A[0]) + ',' + String(A[1]) + ',' + String(A[2]) + ',' + String(a) + ')';
}

function pad2(n: number): string {
  return n < 10 ? ('0' + String(n)) : String(n);
}

function rectArrHas(v: Object | undefined): boolean {
  if (v === undefined || v === null || !Array.isArray(v)) {
    return false;
  }
  const arr: Array<Object> = v as Array<Object>;
  return arr.length > 0 && arr[0] === true;
}

/** 纯 Canvas 长图绘制器：逐行复刻网页端 _drawShareCanvas 的布局/文案/配色 */
class SharePainter {
  ctx: CanvasRenderingContext2D;
  d: JsonObj;
  T: ShareTheme;
  mods: JsonObj;
  order: Array<string>;
  aiData: JsonObj;
  pbData: JsonObj;
  raceData: JsonObj;
  gearImg: image.PixelMap | undefined;
  photoImg: image.PixelMap | undefined;
  photoPxW: number;
  photoPxH: number;
  FK: number;
  W: number;
  PAD: number;
  CW: number;
  PADX: number;
  INNERW: number;
  CR: number;
  GAP: number;
  y: number = 0;
  FS_hero: number = 70;
  FS_section: number = 18;
  FS_value: number = 33;
  FS_valueMid: number = 28;
  FS_valueLong: number = 24;
  FS_label: number = 14;
  FS_body: number = 15;
  FS_cap: number = 12;
  cInk: string;
  cSub: string;
  cDim: string;
  cCard: string;
  cLine: string;
  cHot: string;
  cIndigo: string;
  cTrack: string;
  scGood: string;
  scWarn: string;
  scInfo: string;
  an: JsonObj;
  isDist: boolean;
  paceUnit: string;
  speedType: boolean;
  paceTail: string;
  lightHead: boolean;
  headMain: string;
  headSub: string;
  HS: string;
  photoReady: boolean;
  PHOTO_BG_END: number;
  hasRace: boolean;
  raceName: string;
  hasGear: boolean;
  hasPhoto: boolean;

  constructor(ctx: CanvasRenderingContext2D, d: JsonObj, T: ShareTheme, mods: JsonObj,
    order: Array<string>, aiData: JsonObj, pbData: JsonObj, raceData: JsonObj,
    gearImg: image.PixelMap | undefined, photoImg: image.PixelMap | undefined,
    photoPxW: number, photoPxH: number, FK: number) {
    this.ctx = ctx;
    this.d = d;
    this.T = T;
    this.mods = mods;
    this.order = order;
    this.aiData = aiData;
    this.pbData = pbData;
    this.raceData = raceData;
    this.gearImg = gearImg;
    this.photoImg = photoImg;
    this.photoPxW = photoPxW;
    this.photoPxH = photoPxH;
    this.FK = FK;
    this.W = SHARE_W / FK;
    this.PAD = SHARE_PAD;
    this.CW = this.W - this.PAD * 2;
    this.PADX = this.PAD + 16;
    this.INNERW = this.CW - 32;
    this.CR = 16;
    this.GAP = 18;
    this.cInk = T.ink;
    this.cSub = T.sub;
    this.cDim = T.dim;
    this.cCard = T.card;
    this.cLine = T.line;
    this.cHot = T.hot;
    this.cIndigo = T.accent;
    this.cTrack = T.track;
    this.scGood = shareMix('#10b981', T.ink, 0.04);
    this.scWarn = shareMix('#f59e0b', T.ink, 0.04);
    this.scInfo = T.accent;
    this.an = getObj(d, 'analysis');
    this.isDist = getStr(d, 'distance_sport').length > 0;
    this.paceUnit = getStr(d, 'pace_unit');
    this.speedType = this.paceUnit === 'km/h' || this.paceUnit === 'min/500m';
    const parts: Array<string> = this.paceUnit.split('/');
    this.paceTail = parts.length >= 2 ? parts[1] : 'km';
    this.lightHead = T.lightHead;
    this.raceName = getStr(d, 'race');
    this.hasRace = this.raceName.length > 0;
    const gr: JsonObj = getObj(d, 'gear');
    this.hasGear = getStr(gr, 'id').length > 0 && getStr(gr, 'name').length > 0;
    this.hasPhoto = rectArrHas(d['photos']);
    const photoOn: boolean = this.mods['photoBg'] !== false && this.hasPhoto;
    this.photoReady = photoOn && this.photoImg !== undefined && this.photoPxW > 0 && this.photoPxH > 0;
    this.PHOTO_BG_END = this.photoReady ? 920 : 0;
    this.headMain = this.lightHead ? T.ink : '#ffffff';
    this.headSub = T.headInk;
    this.HS = this.photoReady ? (this.lightHead ? 'rgba(255,255,255,.85)' : 'rgba(0,0,0,.62)') : '';
  }

  private fontStr(size: number, weight: number): string {
    let w: string = '400';
    if (weight >= 800) {
      w = '800';
    } else if (weight >= 700) {
      w = '700';
    } else if (weight >= 600) {
      w = '600';
    } else if (weight >= 500) {
      w = '500';
    }
    return w + ' ' + String(size) + 'px sans-serif';
  }

  private measure(s: string, size: number, weight: number): number {
    this.ctx.font = this.fontStr(size, weight);
    return this.ctx.measureText(s).width;
  }

  private text(s: string, x: number, yy: number, size: number, color: string, weight: number,
    align: string, shadow: string): void {
    const ctx: CanvasRenderingContext2D = this.ctx;
    ctx.font = this.fontStr(size, weight);
    ctx.fillStyle = color;
    if (align === 'right') {
      ctx.textAlign = 'right';
    } else if (align === 'center') {
      ctx.textAlign = 'center';
    } else {
      ctx.textAlign = 'left';
    }
    ctx.textBaseline = 'alphabetic';
    if (shadow.length > 0) {
      ctx.shadowColor = shadow;
      ctx.shadowBlur = 8;
      ctx.shadowOffsetX = 0;
      ctx.shadowOffsetY = 2;
    }
    ctx.fillText(s, x, yy);
    if (shadow.length > 0) {
      ctx.shadowColor = 'transparent';
      ctx.shadowBlur = 0;
      ctx.shadowOffsetX = 0;
      ctx.shadowOffsetY = 0;
    }
  }

  private roundRect(x: number, yy: number, w: number, h: number, r: number): void {
    const ctx: CanvasRenderingContext2D = this.ctx;
    const rr: number = Math.min(r, w / 2, h / 2);
    ctx.beginPath();
    ctx.moveTo(x + rr, yy);
    ctx.arcTo(x + w, yy, x + w, yy + h, rr);
    ctx.arcTo(x + w, yy + h, x, yy + h, rr);
    ctx.arcTo(x, yy + h, x, yy, rr);
    ctx.arcTo(x, yy, x + w, yy, rr);
    ctx.closePath();
  }

  private card(x: number, yy: number, w: number, h: number, r: number): void {
    const ctx: CanvasRenderingContext2D = this.ctx;
    this.roundRect(x, yy, w, h, r);
    if (this.PHOTO_BG_END > 0 && yy < this.PHOTO_BG_END) {
      const cg = ctx.createLinearGradient(0, yy, 0, yy + h);
      if (this.lightHead) {
        cg.addColorStop(0, shareRgba(this.T.bg, 0.52));
        cg.addColorStop(0.6, shareRgba(this.T.bg, 0.72));
        cg.addColorStop(1, shareRgba(this.T.bg, 0.87));
      } else {
        cg.addColorStop(0, shareRgba(this.T.card, 0.54));
        cg.addColorStop(0.6, shareRgba(this.T.card, 0.74));
        cg.addColorStop(1, shareRgba(this.T.card, 0.89));
      }
      ctx.fillStyle = cg;
    } else {
      ctx.fillStyle = this.cCard;
    }
    ctx.fill();
  }

  private sectionTitle(label: string, yy: number): void {
    const ctx: CanvasRenderingContext2D = this.ctx;
    ctx.fillStyle = this.cIndigo;
    this.roundRect(this.PAD, yy - 13, 4, 17, 2);
    ctx.fill();
    this.text(label, this.PAD + 14, yy, this.FS_section, this.cInk, 800, 'left', '');
  }

  private wrap(str: string, maxW: number, fs: number): Array<string> {
    const out: Array<string> = [];
    const chars: Array<string> = str.split('');
    let buf: string = '';
    this.ctx.font = this.fontStr(fs, 600);
    for (let i = 0; i < chars.length; i++) {
      const ch: string = chars[i];
      if (ch === '\n') {
        if (buf.length > 0) {
          out.push(buf);
          buf = '';
        }
        continue;
      }
      if (this.ctx.measureText(buf + ch).width > maxW && buf.length > 0) {
        out.push(buf);
        buf = ch;
      } else {
        buf += ch;
      }
    }
    if (buf.length > 0) {
      out.push(buf);
    }
    if (out.length === 0) {
      out.push('');
    }
    return out;
  }

  private zoneRamp(n: number): Array<string> {
    const out: Array<string> = [];
    const cnt: number = Math.max(1, n);
    for (let i = 0; i < cnt; i++) {
      out.push(shareMix(this.T.accent, this.T.hot, cnt > 1 ? i / (cnt - 1) : 0));
    }
    return out;
  }

  private modOn(key: string): boolean {
    return this.mods[key] !== false;
  }

  private rawStr(o: JsonObj, key: string): string {
    const v: Object | undefined = o[key];
    if (v === undefined || v === null) {
      return '';
    }
    if (typeof v === 'number') {
      return String(v as number);
    }
    if (typeof v === 'string') {
      return v as string;
    }
    return '';
  }

  private listOf(o: JsonObj, key: string): Array<string> {
    const v: Object | undefined = o[key];
    const out: Array<string> = [];
    if (v === undefined || v === null) {
      return out;
    }
    if (Array.isArray(v)) {
      const arr: Array<Object> = v as Array<Object>;
      for (let i = 0; i < arr.length; i++) {
        const it: Object = arr[i];
        if (typeof it === 'string' && (it as string).length > 0) {
          out.push(it as string);
        }
      }
      return out;
    }
    if (typeof v === 'string' && (v as string).length > 0) {
      out.push(v as string);
    }
    return out;
  }

  private lineStr(o: JsonObj, key: string): string {
    const v: Object | undefined = o[key];
    if (v === undefined || v === null) {
      return '';
    }
    if (typeof v === 'string') {
      return v as string;
    }
    if (typeof v === 'number') {
      return String(v as number);
    }
    return '';
  }

  draw(): number {
    const ctx: CanvasRenderingContext2D = this.ctx;
    ctx.fillStyle = this.T.bg;
    ctx.fillRect(0, 0, this.W, 4300);
    this.drawHeader();
    this.y = 250 + 24;
    for (let i = 0; i < this.order.length; i++) {
      const k: string = this.order[i];
      if (!this.modOn(k)) {
        continue;
      }
      this.drawModule(k);
    }
    this.y += 6;
    ctx.fillStyle = this.cLine;
    ctx.fillRect(this.PAD, this.y, this.CW, 1);
    this.y += 30;
    this.text('李亚纯 · 运动台', this.PAD, this.y, this.FS_label, this.cSub, 700, 'left', '');
    const now: Date = new Date();
    const stamp: string = String(now.getFullYear()) + '-' + pad2(now.getMonth() + 1) + '-' + pad2(now.getDate()) +
      ' ' + pad2(now.getHours()) + ':' + pad2(now.getMinutes());
    this.text('生成于 ' + stamp, this.W - this.PAD, this.y, this.FS_cap, this.cDim, 500, 'right', '');
    this.y += 34;
    return Math.ceil(this.y);
  }

  private drawHeader(): void {
    const ctx: CanvasRenderingContext2D = this.ctx;
    const W: number = this.W;
    const PAD: number = this.PAD;
    const headH: number = 250;
    let photoDrawX: number = 0;
    let photoDrawY: number = 0;
    let photoDrawW: number = 0;
    let photoDrawH: number = 0;
    if (this.photoReady && this.photoImg !== undefined) {
      const sc: number = Math.max(W / this.photoPxW, this.PHOTO_BG_END / this.photoPxH);
      photoDrawW = this.photoPxW * sc;
      photoDrawH = this.photoPxH * sc;
      photoDrawX = (W - photoDrawW) / 2;
      photoDrawY = 0;
    }
    const g = ctx.createLinearGradient(0, 0, W, headH);
    g.addColorStop(0, this.T.c1);
    g.addColorStop(0.55, this.T.c2);
    if (this.lightHead) {
      g.addColorStop(1, this.T.bg);
    } else {
      g.addColorStop(1, this.T.hot);
    }
    ctx.fillStyle = g;
    ctx.fillRect(0, 0, W, headH);
    if (this.photoReady && this.photoImg !== undefined) {
      const pImg: image.PixelMap = this.photoImg;
      ctx.save();
      ctx.beginPath();
      ctx.rect(0, 0, W, this.PHOTO_BG_END);
      ctx.clip();
      try {
        ctx.drawImage(pImg, photoDrawX, photoDrawY, photoDrawW, photoDrawH);
      } catch (e) {
      }
      ctx.restore();
      const veil = ctx.createLinearGradient(0, 0, 0, this.PHOTO_BG_END);
      if (this.lightHead) {
        veil.addColorStop(0, shareRgba(this.T.bg, 0.54));
        veil.addColorStop(0.14, shareRgba(this.T.bg, 0.26));
        veil.addColorStop(0.28, shareRgba(this.T.bg, 0.13));
        veil.addColorStop(0.82, shareRgba(this.T.bg, 0.18));
        veil.addColorStop(0.92, shareRgba(this.T.bg, 0.62));
        veil.addColorStop(1, this.T.bg);
      } else {
        veil.addColorStop(0, shareRgba(this.T.c1, 0.58));
        veil.addColorStop(0.14, shareRgba(this.T.c1, 0.32));
        veil.addColorStop(0.28, shareRgba(this.T.c1, 0.17));
        veil.addColorStop(0.82, shareRgba(this.T.c1, 0.22));
        veil.addColorStop(0.92, shareRgba(this.T.bg, 0.66));
        veil.addColorStop(1, this.T.bg);
      }
      ctx.fillStyle = veil;
      ctx.fillRect(0, 0, W, this.PHOTO_BG_END);
    }
    if (!this.photoReady) {
      ctx.globalAlpha = this.lightHead ? 0.05 : 0.09;
      ctx.fillStyle = this.lightHead ? '#0f172a' : '#ffffff';
      const dots: Array<Array<number>> = [[650, 70, 110], [90, 215, 80], [610, 225, 55]];
      for (let i = 0; i < dots.length; i++) {
        ctx.beginPath();
        ctx.arc(dots[i][0] * this.W / 720, dots[i][1], dots[i][2], 0, Math.PI * 2);
        ctx.fill();
      }
      ctx.globalAlpha = 1;
    }
    const headMain: string = this.headMain;
    const headSub: string = this.headSub;
    const HS: string = this.HS;
    this.text('李亚纯 · 运动台', W - PAD, 46, this.FS_label + 2, headSub, 800, 'right', HS);
    const showRaceTitle: boolean = this.hasRace;
    let headTitle: string = showRaceTitle ? this.raceName : getStr(this.d, 'name', '训练活动');
    const headTitleFs: number = this.FS_value + 6;
    const flagW: number = showRaceTitle ? 42 : 0;
    const titleX: number = PAD + flagW;
    const maxTitleW: number = W - PAD - titleX - 8;
    if (this.measure(headTitle, headTitleFs, 800) > maxTitleW) {
      let t: string = headTitle;
      while (t.length > 1 && this.measure(t + '…', headTitleFs, 800) > maxTitleW) {
        t = t.slice(0, t.length - 1);
      }
      headTitle = t + '…';
    }
    if (showRaceTitle) {
      const fx: number = PAD + 2;
      const top: number = 56;
      const poleH: number = 36;
      ctx.fillStyle = headMain;
      ctx.fillRect(fx, top, 4, poleH);
      ctx.beginPath();
      ctx.moveTo(fx + 4, top);
      ctx.lineTo(fx + 30, top + 10);
      ctx.lineTo(fx + 4, top + 20);
      ctx.closePath();
      ctx.fill();
    }
    this.text(headTitle, titleX, 90, headTitleFs, headMain, 800, 'left', HS);
    const dateStr: string = getStr(this.d, 'date').split('T').join(' ');
    const devStr: string = getStr(this.d, 'device');
    let subLine: string = getStr(this.d, 'type_label', '运动') + '  ·  ' + dateStr;
    if (devStr.length > 0) {
      subLine += '  ·  ' + devStr;
    }
    this.text(subLine, PAD, 124, this.FS_body, headSub, 500, 'left', HS);
    const kmVal: number = getNum(this.d, 'km');
    if (this.isDist && kmVal > 0) {
      const kmTxt: string = this.rawStr(this.d, 'km');
      this.text(kmTxt, PAD, 214, this.FS_hero, headMain, 800, 'left', HS);
      const dw: number = this.measure(kmTxt, this.FS_hero, 800);
      this.text('公里', PAD + dw + 12, 210, 20, headSub, 600, 'left', HS);
    } else {
      const durTxt: string = fmtDurClock(getNum(this.d, 'duration_s'));
      this.text(durTxt, PAD, 210, 56, headMain, 800, 'left', HS);
      const dw: number = this.measure(durTxt, 56, 800);
      this.text('运动时长', PAD + dw + 14, 208, 19, headSub, 600, 'left', HS);
    }
    const gr: JsonObj = getObj(this.d, 'gear');
    if (this.modOn('gearMark') && this.hasGear) {
      const capName: string = getStr(gr, 'name');
      const gAlias: string = getStr(gr, 'alias');
      const capAlias: string = (gAlias.length > 0 && gAlias !== capName) ? gAlias : '';
      const preLabel: string = '本次使用：';
      const preW: number = this.measure(preLabel, this.FS_label, 700);
      const nameW: number = this.measure(capName, this.FS_body + 2, 800);
      let aliasW: number = 0;
      if (capAlias.length > 0) {
        aliasW = this.measure(capAlias, this.FS_cap, 700) + 16;
      }
      const icoD: number = 30;
      const gapL: number = 12;
      const midGap: number = 10;
      const gapR: number = 14;
      const capW: number = gapL + icoD + midGap + preW + nameW + (capAlias.length > 0 ? (midGap + aliasW) : 0) + gapR;
      const capX: number = W - PAD / 2 - capW;
      const capCY: number = 194;
      const capH: number = 46;
      const capY: number = capCY - capH / 2;
      ctx.fillStyle = this.lightHead ? shareMix(this.T.accent, this.T.card, 0.86) : 'rgba(255,255,255,.16)';
      this.roundRect(capX, capY, capW, capH, capH / 2);
      ctx.fill();
      const icoX: number = capX + gapL;
      const icoY: number = capCY - icoD / 2;
      ctx.save();
      ctx.beginPath();
      ctx.arc(icoX + icoD / 2, icoY + icoD / 2, icoD / 2, 0, Math.PI * 2);
      ctx.clip();
      ctx.fillStyle = this.lightHead ? '#e2e8f0' : 'rgba(255,255,255,.85)';
      ctx.fillRect(icoX, icoY, icoD, icoD);
      const gi: image.PixelMap | undefined = this.gearImg;
      if (gi !== undefined) {
        try {
          ctx.drawImage(gi, icoX, icoY, icoD, icoD);
        } catch (e) {
        }
      }
      ctx.restore();
      const tx: number = icoX + icoD + midGap;
      this.text(preLabel, tx, capCY + 7, this.FS_label, headSub, 700, 'left', '');
      this.text(capName, tx + preW, capCY + 7, this.FS_body + 2, headMain, 800, 'left', '');
      if (capAlias.length > 0) {
        const ax: number = tx + preW + nameW + midGap;
        ctx.fillStyle = this.lightHead ? 'rgba(217,119,6,.16)' : 'rgba(251,191,36,.24)';
        this.roundRect(ax, capCY - 13, aliasW, 26, 13);
        ctx.fill();
        this.text(capAlias, ax + 8, capCY + 5, this.FS_cap, this.lightHead ? '#b45309' : '#fbbf24', 700, 'left', '');
      }
    }
  }

  private drawModule(k: string): void {
    if (k === 'paceBar') {
      this.drawPaceBar();
    } else if (k === 'metrics') {
      this.drawMetrics();
    } else if (k === 'hrZones') {
      this.drawZones('zones', '心率区间分布');
    } else if (k === 'paceZones') {
      this.drawZones('pace_zones', '配速区间分布');
    } else if (k === 'insights') {
      this.drawInsights();
    } else if (k === 'splits') {
      this.drawSplits();
    } else if (k === 'ai') {
      this.drawAi('AI 教练解读', this.aiGroups(), this.aiData);
    } else if (k === 'pb') {
      this.drawAi('AI PB 点评', this.pbGroups(), this.pbData);
    } else if (k === 'race') {
      if (!this.hasRace) {
        return;
      }
      this.drawAi('AI 赛事复盘', this.raceGroups(), this.raceData);
    } else if (k === 'raceMark') {
      if (this.hasRace) {
        this.drawRaceMark();
      }
    }
  }

  private aiGroups(): Array<AiGroupSpec> {
    const out: Array<AiGroupSpec> = [];
    out.push({ label: '亮点', key: 'highlights', color: this.scGood, ico: '·', line: false });
    out.push({ label: '注意', key: 'concerns', color: this.scWarn, ico: '·', line: false });
    out.push({ label: '建议', key: 'suggestions', color: this.scInfo, ico: '·', line: false });
    return out;
  }

  private pbGroups(): Array<AiGroupSpec> {
    const out: Array<AiGroupSpec> = [];
    out.push({ label: '突破关键', key: 'why', color: this.scGood, ico: '·', line: false });
    out.push({ label: '对比', key: 'compare', color: this.scInfo, ico: '', line: true });
    out.push({ label: '如何复制 / 超越', key: 'repeat', color: this.scInfo, ico: '·', line: false });
    return out;
  }

  private raceGroups(): Array<AiGroupSpec> {
    const out: Array<AiGroupSpec> = [];
    out.push({ label: '表现', key: 'performance', color: this.scInfo, ico: '', line: true });
    out.push({ label: '策略', key: 'tactics', color: this.scInfo, ico: '', line: true });
    out.push({ label: '亮点', key: 'highlights', color: this.scGood, ico: '·', line: false });
    out.push({ label: '下次备赛', key: 'next_time', color: this.scInfo, ico: '·', line: false });
    return out;
  }

  private drawAi(title: string, groups: Array<AiGroupSpec>, data: JsonObj): void {
    if (this.detailEmpty(data)) {
      return;
    }
    const ctx: CanvasRenderingContext2D = this.ctx;
    const PAD: number = this.PAD;
    const PADX: number = this.PADX;
    const CW: number = this.CW;
    const INNERW: number = this.INNERW;
    const LH: number = 26;
    const SEP: number = 12;
    const ONE_GAP: number = 10;
    const TITLE_H: number = 38;
    const blocks: Array<AiBlockSpec> = [];
    const headline: string = this.lineStr(data, 'headline');
    if (headline.length > 0) {
      blocks.push({ kind: 'headline', label: '', color: '', lines: this.wrap(headline, INNERW - 8, this.FS_body) });
    }
    for (let i = 0; i < groups.length; i++) {
      const g: AiGroupSpec = groups[i];
      if (g.line) {
        const v: string = this.lineStr(data, g.key);
        if (v.length > 0) {
          blocks.push({
            kind: 'group', label: g.label, color: g.color,
            lines: this.wrap(v, INNERW - 30, this.FS_body)
          });
        }
      } else {
        const list: Array<string> = this.listOf(data, g.key);
        if (list.length > 0) {
          const lines: Array<string> = [];
          for (let j = 0; j < list.length; j++) {
            const prefix: string = g.ico.length > 0 ? (g.ico + '  ') : '';
            const wl: Array<string> = this.wrap(prefix + list[j], INNERW - 30, this.FS_body);
            for (let m = 0; m < wl.length; m++) {
              lines.push(wl[m]);
            }
          }
          blocks.push({ kind: 'group', label: g.label, color: g.color, lines: lines });
        }
      }
    }
    const oneLiner: string = this.lineStr(data, 'one_liner');
    if (oneLiner.length > 0) {
      blocks.push({
        kind: 'one', label: '', color: '',
        lines: this.wrap(oneLiner, INNERW - 30, this.FS_body)
      });
    }
    if (blocks.length === 0) {
      return;
    }
    let inner: number = 0;
    for (let i = 0; i < blocks.length; i++) {
      const b: AiBlockSpec = blocks[i];
      inner += this.blockHeight(b, LH, ONE_GAP) + SEP;
    }
    inner -= SEP;
    const ch: number = 18 + TITLE_H + inner + 18;
    this.card(PAD, this.y, CW, ch, this.CR);
    let cy: number = this.y + 16;
    this.text(title, PADX, cy + 20, this.FS_section + 2, this.cInk, 800, 'left', '');
    ctx.fillStyle = this.cIndigo;
    this.roundRect(PADX, cy + 27, 30, 3, 1.5);
    ctx.fill();
    ctx.fillStyle = this.cLine;
    ctx.fillRect(PADX, cy + TITLE_H - 8, INNERW, 1);
    cy += TITLE_H;
    for (let i = 0; i < blocks.length; i++) {
      const b: AiBlockSpec = blocks[i];
      if (b.kind === 'headline') {
        ctx.fillStyle = this.cIndigo;
        this.roundRect(PADX, cy + 4, 4, LH - 6, 2);
        ctx.fill();
        for (let j = 0; j < b.lines.length; j++) {
          this.text(b.lines[j], PADX + 14, cy + 18 + j * LH, this.FS_body, this.cSub, 700, 'left', '');
        }
      } else if (b.kind === 'one') {
        const obY: number = cy + ONE_GAP - 2;
        const obH: number = b.lines.length * LH + 10;
        ctx.fillStyle = shareMix(this.T.accent, this.T.card, 0.86);
        this.roundRect(PADX, obY, INNERW, obH, 10);
        ctx.fill();
        for (let j = 0; j < b.lines.length; j++) {
          this.text(b.lines[j], PADX + 14, obY + obH / 2 + this.FS_body * 0.36 + j * LH,
            this.FS_body, this.cInk, 700, 'left', '');
        }
      } else {
        ctx.fillStyle = b.color;
        ctx.beginPath();
        ctx.arc(PADX + 6, cy + 12, 4.5, 0, Math.PI * 2);
        ctx.fill();
        this.text(b.label, PADX + 18, cy + 17, this.FS_body, b.color, 800, 'left', '');
        for (let j = 0; j < b.lines.length; j++) {
          this.text(b.lines[j], PADX + 2, cy + 17 + LH + j * LH, this.FS_body, this.cSub, 600, 'left', '');
        }
      }
      cy += this.blockHeight(b, LH, ONE_GAP);
      if (i < blocks.length - 1) {
        ctx.fillStyle = this.cLine;
        ctx.fillRect(PADX, cy + SEP / 2, INNERW, 1);
        cy += SEP;
      }
    }
    this.y += ch + 14;
  }

  private blockHeight(b: AiBlockSpec, LH: number, ONE_GAP: number): number {
    const labelH: number = b.label.length > 0 ? LH : 0;
    return labelH + b.lines.length * LH + 6 + (b.kind === 'one' ? ONE_GAP : 0);
  }

  private detailEmpty(data: JsonObj): boolean {
    if (Object.keys(data).length === 0) {
      return true;
    }
    if (this.lineStr(data, 'headline').length > 0 || this.lineStr(data, 'one_liner').length > 0) {
      return false;
    }
    const keys: Array<string> = ['highlights', 'concerns', 'suggestions', 'why', 'compare', 'repeat',
      'performance', 'tactics', 'next_time'];
    for (let i = 0; i < keys.length; i++) {
      if (this.listOf(data, keys[i]).length > 0 || this.lineStr(data, keys[i]).length > 0) {
        return false;
      }
    }
    return true;
  }

  private drawPaceBar(): void {
    const ctx: CanvasRenderingContext2D = this.ctx;
    const fastest: JsonObj = getObj(this.an, 'fastest_km');
    const slowest: JsonObj = getObj(this.an, 'slowest_km');
    if (!(this.isDist && getNum(fastest, 'km') > 0 && getNum(slowest, 'km') > 0)) {
      return;
    }
    const barH: number = 104;
    this.card(this.PAD, this.y, this.CW, barH, this.CR);
    let fv: string;
    let sv: string;
    if (this.speedType) {
      fv = getStr(fastest, 'speed_kmh', '--') + ' km/h';
      sv = getStr(slowest, 'speed_kmh', '--') + ' km/h';
    } else {
      fv = getStr(fastest, 'pace', '--');
      sv = getStr(slowest, 'pace', '--');
    }
    this.sectionTitle('最快 / 最慢公里', this.y + 32);
    const bx: number = this.PADX;
    const by: number = this.y + 52;
    const bw: number = this.INNERW;
    const bg = ctx.createLinearGradient(bx, 0, bx + bw, 0);
    bg.addColorStop(0, shareMix(this.T.accent, this.T.card, 0.45));
    bg.addColorStop(1, this.cHot);
    ctx.fillStyle = bg;
    this.roundRect(bx, by, bw, 10, 5);
    ctx.fill();
    this.text('最慢  ' + sv, bx, by + 34, this.FS_label, this.cSub, 700, 'left', '');
    this.text('最快  ' + fv, bx + bw, by + 34, this.FS_label, this.cHot, 800, 'right', '');
    this.y += barH + this.GAP;
  }

  private drawMetrics(): void {
    const ctx: CanvasRenderingContext2D = this.ctx;
    const pairs: Array<MetricCell> = [];
    const d: JsonObj = this.d;
    if (getNum(d, 'duration_s') > 0) {
      pairs.push({ num: fmtDurClock(getNum(d, 'duration_s')), unit: '', label: '运动时间' });
    }
    if (this.isDist) {
      if (this.speedType) {
        if (getNum(d, 'avg_speed_kmh') > 0) {
          pairs.push({ num: fmtNum(getNum(d, 'avg_speed_kmh'), 1), unit: 'km/h', label: '平均速度' });
        }
      } else {
        const ap: string = getStr(d, 'avg_pace');
        if (ap.length > 0 && ap !== '--') {
          pairs.push({ num: ap, unit: '/' + this.paceTail, label: '平均配速' });
        }
      }
    }
    if (getNum(d, 'calories') > 0) {
      pairs.push({ num: String(Math.round(getNum(d, 'calories'))), unit: '千卡', label: '总消耗热量' });
    }
    if (this.isDist) {
      if (getNum(d, 'cadence') > 0) {
        pairs.push({ num: this.rawStr(d, 'cadence'), unit: '步/分', label: '平均步频' });
      }
      if (getNum(d, 'stride') > 0) {
        pairs.push({ num: String(Math.round(getNum(d, 'stride') * 100)), unit: '厘米', label: '平均步幅' });
      }
      if (getNum(d, 'elevation') > 0) {
        pairs.push({ num: fmtNum(getNum(d, 'elevation'), 1), unit: '米', label: '累计爬升' });
      }
      if (getNum(d, 'elevation_loss') > 0) {
        pairs.push({ num: fmtNum(getNum(d, 'elevation_loss'), 1), unit: '米', label: '累计下降' });
      }
    }
    if (getNum(d, 'avg_hr') > 0) {
      pairs.push({ num: String(Math.round(getNum(d, 'avg_hr'))), unit: '次/分', label: '平均心率' });
    }
    if (getNum(d, 'max_hr') > 0) {
      pairs.push({ num: String(Math.round(getNum(d, 'max_hr'))), unit: '次/分', label: '最大心率' });
    }
    if (getNum(d, 'tss') > 0) {
      pairs.push({ num: String(Math.round(getNum(d, 'tss'))), unit: '', label: 'TSS 负荷' });
    }
    if (getNum(d, 'intensity') > 0) {
      pairs.push({ num: fmtNum(getNum(d, 'intensity'), 1), unit: '', label: '强度系数' });
    }
    if (!this.isDist && getNum(d, 'km') > 0) {
      pairs.push({ num: this.rawStr(d, 'km'), unit: 'km', label: '距离' });
    }
    let grid: Array<MetricCell> = pairs.filter((p: MetricCell) => p.num.length > 0);
    const extras: Array<MetricCell> = [];
    if (this.isDist && getNum(d, 'max_speed_kmh') > 0) {
      extras.push({ num: fmtNum(getNum(d, 'max_speed_kmh'), 1), unit: 'km/h', label: '最大速度' });
    }
    if (getNum(d, 'trimp') > 0) {
      extras.push({ num: String(Math.round(getNum(d, 'trimp'))), unit: '', label: 'TRIMP' });
    }
    if (getNum(d, 'altitude_range') > 0) {
      extras.push({ num: fmtNum(getNum(d, 'altitude_range'), 1), unit: '米', label: '海拔范围' });
    }
    if (hasKey(d, 'avg_altitude') && d['avg_altitude'] !== null && d['avg_altitude'] !== undefined) {
      const av: number = getNum(d, 'avg_altitude');
      if (Math.abs(av) > 0) {
        extras.push({ num: fmtNum(av, 1), unit: '米', label: '平均海拔' });
      }
    }
    let ei: number = 0;
    while (grid.length % 3 !== 0 && ei < extras.length) {
      grid.push(extras[ei]);
      ei++;
    }
    if (grid.length % 3 !== 0) {
      grid = grid.slice(0, Math.floor(grid.length / 3) * 3);
    }
    if (grid.length === 0) {
      return;
    }
    const cols: number = 3;
    const cellH: number = 84;
    const rows: number = grid.length / cols;
    const gh: number = rows * cellH + 18;
    this.card(this.PAD, this.y, this.CW, gh, this.CR);
    for (let i = 0; i < grid.length; i++) {
      const p: MetricCell = grid[i];
      const row: number = Math.floor(i / cols);
      const col: number = i % cols;
      const inRow: number = Math.min(cols, grid.length - row * cols);
      const cellW: number = this.INNERW / inRow;
      const baseX: number = this.PADX + col * cellW;
      const cy: number = this.y + 16 + row * cellH;
      let fsz: number = this.FS_value;
      if (p.num.length >= 9) {
        fsz = this.FS_valueLong;
      } else if (p.num.length >= 6) {
        fsz = this.FS_valueMid;
      }
      const nw: number = this.measure(p.num, fsz, 800);
      const uw: number = p.unit.length > 0 ? this.measure(p.unit, this.FS_label, 700) : 0;
      this.text(p.num, baseX, cy + 42, fsz, this.cInk, 800, 'left', '');
      if (p.unit.length > 0) {
        this.text(p.unit, baseX + nw + 6, cy + 42, this.FS_label, this.cSub, 700, 'left', '');
      }
      this.text(p.label, baseX, cy + 66, this.FS_label, this.cSub, 600, 'left', '');
      if (row < rows - 1) {
        ctx.fillStyle = this.cLine;
        ctx.fillRect(this.PADX, cy + cellH - 3, this.INNERW, 1);
      }
      if (uw < 0) {
        break;
      }
    }
    this.y += gh + this.GAP;
  }

  private drawZones(field: string, title: string): void {
    const ctx: CanvasRenderingContext2D = this.ctx;
    const zones: Array<JsonObj> = getArr(this.d, field);
    if (zones.length === 0) {
      return;
    }
    const zc: Array<string> = this.zoneRamp(zones.length);
    const rowH: number = 36;
    const zh: number = 46 + zones.length * rowH + 6;
    this.card(this.PAD, this.y, this.CW, zh, this.CR);
    this.sectionTitle(title, this.y + 30);
    for (let i = 0; i < zones.length; i++) {
      const z: JsonObj = zones[i];
      const ry: number = this.y + 50 + i * rowH;
      this.text(getStr(z, 'name'), this.PADX, ry + 15, this.FS_label, this.cSub, 600, 'left', '');
      const bx: number = this.PADX + 118;
      const bw: number = this.CW - 118 - 88;
      ctx.fillStyle = this.cTrack;
      this.roundRect(bx, ry + 4, bw, 12, 6);
      ctx.fill();
      const pct: number = Math.max(0, Math.min(100, getNum(z, 'pct')));
      if (pct > 0) {
        ctx.fillStyle = zc[i];
        this.roundRect(bx, ry + 4, Math.max(6, bw * pct / 100), 12, 6);
        ctx.fill();
      }
      this.text(String(Math.round(pct)) + '%', this.W - this.PAD - 16, ry + 15, this.FS_label, this.cInk, 700, 'right', '');
    }
    this.y += zh + this.GAP;
  }

  private drawInsights(): void {
    const ctx: CanvasRenderingContext2D = this.ctx;
    const an: JsonObj = this.an;
    const rows: Array<InsightRow> = [];
    const fastest: JsonObj = getObj(an, 'fastest_km');
    const slowest: JsonObj = getObj(an, 'slowest_km');
    if (this.isDist && getNum(fastest, 'km') > 0) {
      const fv: string = this.speedType ? (getStr(fastest, 'speed_kmh', '--') + ' km/h') : getStr(fastest, 'pace', '--');
      const fkm: string = this.rawStr(fastest, 'km');
      rows.push({ label: '最快公里', value: fv + ' · 第 ' + fkm + ' km' });
      if (getNum(slowest, 'km') > 0) {
        const sv: string = this.speedType ? (getStr(slowest, 'speed_kmh', '--') + ' km/h') : getStr(slowest, 'pace', '--');
        rows.push({ label: '最慢公里', value: sv + ' · 第 ' + this.rawStr(slowest, 'km') + ' km' });
      }
    }
    if (this.isDist && getStr(an, 'first_half_pace').length > 0) {
      const dSec: number = getNum(an, 'split_delta_sec');
      const dKmh: number = getNum(an, 'split_delta_kmh');
      let delta: string;
      if (this.speedType) {
        if (dKmh > 0) {
          delta = '后程快 ' + String(dKmh) + ' km/h';
        } else if (dKmh < 0) {
          delta = '后程慢 ' + String(-dKmh) + ' km/h';
        } else {
          delta = '前后持平';
        }
      } else {
        if (dSec > 0) {
          delta = '后程慢 ' + String(dSec) + ' 秒/km';
        } else if (dSec < 0) {
          delta = '后程快 ' + String(-dSec) + ' 秒/km';
        } else {
          delta = '前后持平';
        }
      }
      rows.push({
        label: '前半 / 后半程',
        value: getStr(an, 'first_half_pace') + ' → ' + getStr(an, 'second_half_pace')
      });
      rows.push({ label: '配速策略', value: delta });
    }
    if (hasKey(an, 'hr_drift') && an['hr_drift'] !== null && an['hr_drift'] !== undefined) {
      const drift: number = getNum(an, 'hr_drift');
      rows.push({
        label: '心率漂移',
        value: (drift > 0 ? '+' : '') + String(drift) + ' bpm · ' + String(Math.round(getNum(an, 'hr_first_half'))) +
        ' → ' + String(Math.round(getNum(an, 'hr_second_half')))
      });
    }
    if (rows.length === 0) {
      return;
    }
    const rowH: number = 40;
    const ih: number = 46 + rows.length * rowH + 6;
    this.card(this.PAD, this.y, this.CW, ih, this.CR);
    this.sectionTitle('进阶分析', this.y + 30);
    for (let i = 0; i < rows.length; i++) {
      const ry: number = this.y + 50 + i * rowH;
      this.text(rows[i].label, this.PADX, ry + 16, this.FS_label, this.cSub, 600, 'left', '');
      this.text(rows[i].value, this.W - this.PAD - 16, ry + 16, this.FS_body, this.cInk, 700, 'right', '');
      if (i < rows.length - 1) {
        ctx.fillStyle = this.cLine;
        ctx.fillRect(this.PADX, ry + 26, this.INNERW, 1);
      }
    }
    this.y += ih + this.GAP;
  }

  private drawSplits(): void {
    const all: Array<JsonObj> = getArr(this.d, 'splits');
    if (all.length === 0) {
      return;
    }
    const partial: Array<JsonObj> = [];
    const fullAll: Array<JsonObj> = [];
    for (let i = 0; i < all.length; i++) {
      if (getBool(all[i], 'partial')) {
        partial.push(all[i]);
      } else {
        fullAll.push(all[i]);
      }
    }
    const limit: number = partial.length > 0 ? 15 : 16;
    const full: Array<JsonObj> = fullAll.slice(0, limit);
    const show: Array<JsonObj> = full.concat(partial);
    const cols: number = 4;
    const rows: number = Math.ceil(show.length / cols);
    const cellH: number = 62;
    const sh: number = 46 + rows * cellH + 6;
    this.card(this.PAD, this.y, this.CW, sh, this.CR);
    this.sectionTitle('每公里分段', this.y + 30);
    for (let i = 0; i < show.length; i++) {
      const s: JsonObj = show[i];
      const col: number = i % cols;
      const row: number = Math.floor(i / cols);
      const cx: number = this.PADX + col * this.INNERW / cols;
      const cy: number = this.y + 50 + row * cellH;
      const kmStr: string = this.rawStr(s, 'km');
      const kmLabel: string = getBool(s, 'partial') ? ('末 ' + kmStr + ' km') : (kmStr + ' km');
      this.text(kmLabel, cx, cy + 14, this.FS_cap, this.cSub, 600, 'left', '');
      let val: string;
      if (this.speedType) {
        val = getNum(s, 'speed_kmh') > 0 ? (getStr(s, 'speed_kmh', '--') + ' km/h') : '-- km/h';
      } else {
        val = getStr(s, 'pace', '--');
      }
      this.text(val, cx, cy + 38, this.FS_body + 2, this.cIndigo, 800, 'left', '');
      if (getNum(s, 'hr') > 0) {
        this.text(String(Math.round(getNum(s, 'hr'))) + ' bpm', cx, cy + 55, this.FS_cap, this.cDim, 500, 'left', '');
      }
    }
    this.y += sh + this.GAP;
  }

  private drawRaceMark(): void {
    const ctx: CanvasRenderingContext2D = this.ctx;
    const rr: JsonObj = getObj(this.d, 'race_result');
    const rows: Array<RaceMarkRow> = [];
    const maxW: number = this.CW - 32 - 96;
    const add = (label: string, v: string): void => {
      if (v.length === 0 || v === '--') {
        return;
      }
      rows.push({ label: label, lines: this.wrap(v, maxW, this.FS_body) });
    };
    add('赛事名称', this.raceName);
    add('名次', this.rawStr(rr, 'rank'));
    add('组别', this.rawStr(rr, 'group'));
    add('净成绩', this.rawStr(rr, 'net_time'));
    add('枪时成绩', this.rawStr(rr, 'gun_time'));
    add('备注', this.rawStr(rr, 'note'));
    if (rows.length === 0) {
      return;
    }
    const rowH: number = 40;
    let mh: number = 46 + 6;
    for (let i = 0; i < rows.length; i++) {
      mh += Math.max(rowH, rows[i].lines.length * 20 + 22);
    }
    this.card(this.PAD, this.y, this.CW, mh, this.CR);
    this.sectionTitle('赛事标记', this.y + 30);
    let ry: number = this.y + 50;
    for (let i = 0; i < rows.length; i++) {
      const r: RaceMarkRow = rows[i];
      const h: number = Math.max(rowH, r.lines.length * 20 + 22);
      this.text(r.label, this.PADX, ry + 16, this.FS_label, this.cSub, 600, 'left', '');
      for (let j = 0; j < r.lines.length; j++) {
        this.text(r.lines[j], this.W - this.PAD - 16, ry + 16 + j * 20, this.FS_body, this.cInk, 700, 'right', '');
      }
      if (i < rows.length - 1) {
        ctx.fillStyle = this.cLine;
        ctx.fillRect(this.PADX, ry + h - 12, this.INNERW, 1);
      }
      ry += h;
    }
    this.y += mh + this.GAP;
  }
}

interface ThemeChipParam {
  t: ShareTheme;
}

interface ModChipParam {
  m: ShareModuleDef;
  sortable: boolean;
  on: boolean;
}

/** 长图预览与保存：内部持有 Canvas 上下文，负责按需加载装备图/照片并绘制 */
@Component
export struct ShareCanvasView {
  @Prop c: PaletteColors;
  @Prop detail: JsonObj;
  @Prop themeKey: string = 'paper';
  @Prop fontSize: string = 'normal';
  @Prop mods: JsonObj = {} as JsonObj;
  @Prop orderArr: Array<string> = [];
  @Prop aiData: JsonObj = {} as JsonObj;
  @Prop pbData: JsonObj = {} as JsonObj;
  @Prop raceData: JsonObj = {} as JsonObj;
  @Watch('onCfg')
  @Prop cfgTick: number = 0;
  onBack: () => void = () => {};
  onToast: (msg: string) => void = (msg: string) => {};

  @State boxH: number = 420;
  private settings: RenderingContextSettings = new RenderingContextSettings(true);
  private rctx: CanvasRenderingContext2D = new CanvasRenderingContext2D(this.settings);
  private ready: boolean = false;
  private gearImg: image.PixelMap | undefined = undefined;
  private photoImg: image.PixelMap | undefined = undefined;
  private photoPxW: number = 0;
  private photoPxH: number = 0;
  private imgReqKey: string = '';
  private imgLoaded: boolean = false;

  aboutToAppear(): void {
    void this.loadImages();
  }

  onCfg(): void {
    if (this.ready) {
      this.draw();
    }
  }

  private modOn(key: string): boolean {
    return this.mods[key] !== false;
  }

  private async loadImages(): Promise<void> {
    const aid: string = getStr(this.detail, 'id');
    const gr: JsonObj = getObj(this.detail, 'gear');
    const gid: string = getStr(gr, 'id');
    const hasGearImg: boolean = getBool(gr, 'has_image');
    const hasPhoto: boolean = rectArrHas(this.detail['photos']);
    const key: string = aid + '|' + gid + '|' + (hasGearImg ? '1' : '0') + '|' + (hasPhoto ? '1' : '0');
    if (key === this.imgReqKey && this.imgLoaded) {
      return;
    }
    this.imgReqKey = key;
    this.imgLoaded = true;
    if (hasGearImg && gid.length > 0) {
      const pm: image.PixelMap | undefined = await ImageService.load('/api/gear/image/' + encodeURIComponent(gid));
      this.gearImg = pm;
    }
    if (hasPhoto && aid.length > 0) {
      const pm2: image.PixelMap | undefined =
        await ImageService.load('/api/activity/photo/' + encodeURIComponent(aid) + '/0');
      if (pm2 !== undefined) {
        this.photoImg = pm2;
        try {
          const info: image.ImageInfo = await pm2.getImageInfo();
          this.photoPxW = info.size.width;
          this.photoPxH = info.size.height;
        } catch (e) {
          this.photoPxW = 0;
          this.photoPxH = 0;
        }
      }
    }
    if (this.ready) {
      this.draw();
    }
  }

  private draw(): void {
    if (!this.ready) {
      return;
    }
    try {
      const FK: number = this.fontSize === 'large' ? SHARE_FONT_LARGE : 1;
      const k: number = SHARE_VIEW_W * FK / SHARE_W;
      const ctx: CanvasRenderingContext2D = this.rctx;
      ctx.clearRect(0, 0, SHARE_VIEW_W, SHARE_MAX_VP);
      ctx.save();
      ctx.scale(k, k);
      const T: ShareTheme = themeByKey(this.themeKey);
      const painter: SharePainter = new SharePainter(ctx, this.detail, T, this.mods, this.orderArr,
        this.aiData, this.pbData, this.raceData, this.gearImg, this.photoImg, this.photoPxW, this.photoPxH, FK);
      const realH: number = painter.draw();
      ctx.restore();
      const hvp: number = Math.min(SHARE_MAX_VP, Math.ceil(realH * k) + 4);
      if (Math.abs(hvp - this.boxH) > 1) {
        this.boxH = hvp;
      }
    } catch (e) {
      this.onToast('生成图片失败：' + (e instanceof Error ? e.message : '未知错误'));
    }
  }

  private async saveToGallery(result: SaveButtonOnClickResult): Promise<void> {
    if (result !== SaveButtonOnClickResult.SUCCESS) {
      this.onToast('未获得保存到相册的授权');
      return;
    }
    try {
      const w: number = SHARE_VIEW_W;
      const h: number = Math.max(10, Math.round(this.boxH));
      const pm: image.PixelMap = this.rctx.getPixelMap(0, 0, w, h);
      const packer: image.ImagePacker = image.createImagePacker();
      const opts: image.PackingOption = { format: 'image/jpeg', quality: 95 };
      const data: ArrayBuffer = await packer.packToData(pm, opts);
      const helper: photoAccessHelper.PhotoAccessHelper = photoAccessHelper.getPhotoAccessHelper(getContext(this));
      const uri: string = await helper.createAsset(photoAccessHelper.PhotoType.IMAGE, 'jpg');
      const file: fs.File = fs.openSync(uri, fs.OpenMode.READ_WRITE);
      fs.writeSync(file.fd, data);
      fs.closeSync(file);
      try {
        await pm.release();
      } catch (e) {
      }
      this.onToast('已保存到相册');
    } catch (e) {
      this.onToast('保存失败：' + (e instanceof Error ? e.message : '未知错误'));
    }
  }

  build() {
    Column() {
      Scroll() {
        Column() {
          Canvas(this.rctx)
            .width(SHARE_VIEW_W)
            .height(SHARE_MAX_VP)
            .onReady(() => {
              this.ready = true;
              void this.loadImages();
              this.draw();
            })
          if (this.boxH >= SHARE_MAX_VP - 2) {
            Text('内容较长，已按最大高度截断').fontSize(10).fontColor(this.c.ink3).margin({ top: 4 })
          }
        }
        .width('100%')
        .height(this.boxH)
        .clip(true)
        .borderRadius(12)
        .backgroundColor(this.c.card2)
      }
      .scrollBar(BarState.Auto)
      .layoutWeight(1)
      .width('100%')

      Row({ space: 10 }) {
        Button('返回调整')
          .height(40)
          .layoutWeight(1)
          .fontSize(13)
          .backgroundColor(this.c.card2)
          .fontColor(this.c.ink)
          .onClick(() => { this.onBack(); })
        SaveButton({ icon: SaveIconStyle.FULL_FILLED, text: SaveDescription.SAVE_IMAGE, buttonType: ButtonType.Capsule })
          .height(40)
          .layoutWeight(1)
          .onClick((event: ClickEvent, result: SaveButtonOnClickResult) => {
            void this.saveToGallery(result);
          })
      }
      .width('100%')
      .padding({ top: 10, bottom: 4 })
    }
    .width('100%')
    .layoutWeight(1)
  }
}

/**
 * 数据长图面板：12 套配色模板 + 字号档位 + 模块勾选/排序 + 全选/全不选 + 生成预览 + 保存到相册。
 * 与网页端 SHARE_THEMES / SHARE_MODULES / loadShareCfg / generateShareImage 100% 同口径。
 */
@Component
export struct SharePanel {
  @Prop c: PaletteColors;
  @Prop detail: JsonObj;
  @Prop aiEnabled: boolean = false;
  @Prop activityType: string = '';
  onClose: () => void = () => {};

  @State themeKey: string = 'paper';
  @State fontSize: string = 'normal';
  @State mods: JsonObj = {} as JsonObj;
  @State orderArr: Array<string> = [];
  @State aiData: JsonObj = {} as JsonObj;
  @State pbData: JsonObj = {} as JsonObj;
  @State raceData: JsonObj = {} as JsonObj;
  @State cfgTick: number = 0;
  @State showPreview: boolean = false;
  @State toastText: string = '';
  private aiLoading: boolean = false;
  private aiLoaded: boolean = false;
  private pbLoaded: boolean = false;
  private raceLoaded: boolean = false;

  aboutToAppear(): void {
    this.loadCfg();
  }

  private hasRace(): boolean {
    return getStr(this.detail, 'race').length > 0;
  }

  private hasGear(): boolean {
    const gr: JsonObj = getObj(this.detail, 'gear');
    return getStr(gr, 'id').length > 0 && getStr(gr, 'name').length > 0;
  }

  private hasPhoto(): boolean {
    return rectArrHas(this.detail['photos']);
  }

  private modAvail(m: ShareModuleDef): boolean {
    if (m.availKind === 'ai') {
      return this.aiEnabled;
    }
    if (m.availKind === 'raceAi') {
      return this.aiEnabled && this.hasRace();
    }
    if (m.availKind === 'race') {
      return this.hasRace();
    }
    if (m.availKind === 'gear') {
      return this.hasGear();
    }
    if (m.availKind === 'photo') {
      return this.hasPhoto();
    }
    return true;
  }

  private defaultTheme(): string {
    const isDark: boolean = this.c.card.toLowerCase() !== '#ffffff';
    if (isDark) {
      return 'abyss';
    }
    const palette: string = this.paletteGuess();
    for (let i = 0; i < SHARE_THEMES.length; i++) {
      const t: ShareTheme = SHARE_THEMES[i];
      if (!t.dark && t.palette === palette) {
        return t.key;
      }
    }
    return 'paper';
  }

  private paletteGuess(): string {
    const bg: string = this.c.bg.toLowerCase();
    if (bg === '#eef7f2') {
      return 'forest';
    }
    if (bg === '#fdf6ee') {
      return 'sunset';
    }
    if (bg === '#eef5fd') {
      return 'ocean';
    }
    if (bg === '#fdf0f5') {
      return 'rose';
    }
    return 'indigo';
  }

  private loadCfg(): void {
    const raw: JsonObj = parseObj(SessionStore_get(SHARE_CFG_KEY));
    const defTheme: string = this.defaultTheme();
    let theme: string = defTheme;
    const savedTheme: string = getStr(raw, 'theme');
    if (savedTheme.length > 0) {
      for (let i = 0; i < SHARE_THEMES.length; i++) {
        if (SHARE_THEMES[i].key === savedTheme) {
          theme = savedTheme;
          break;
        }
      }
    }
    this.themeKey = theme;
    const fs: string = getStr(raw, 'fontSize', 'normal');
    this.fontSize = fs === 'large' ? 'large' : 'normal';
    const rawMods: JsonObj = getObj(raw, 'mods');
    const nextMods: JsonObj = {} as JsonObj;
    for (let i = 0; i < SHARE_MODULES.length; i++) {
      const k: string = SHARE_MODULES[i].key;
      nextMods[k] = rawMods[k] !== false;
    }
    this.mods = nextMods;
    const savedOrder: Array<string> = getStrArr(raw, 'order');
    const nextOrder: Array<string> = [];
    for (let i = 0; i < savedOrder.length; i++) {
      const k: string = savedOrder[i];
      if (this.isKnownMod(k) && nextOrder.indexOf(k) < 0) {
        nextOrder.push(k);
      }
    }
    for (let i = 0; i < SHARE_MODULES.length; i++) {
      const k: string = SHARE_MODULES[i].key;
      if (nextOrder.indexOf(k) < 0) {
        nextOrder.push(k);
      }
    }
    this.orderArr = nextOrder;
    this.cfgTick++;
  }

  private isKnownMod(k: string): boolean {
    for (let i = 0; i < SHARE_MODULES.length; i++) {
      if (SHARE_MODULES[i].key === k) {
        return true;
      }
    }
    return false;
  }

  private saveCfg(): void {
    const cfg: JsonObj = {} as JsonObj;
    cfg['theme'] = this.themeKey;
    cfg['fontSize'] = this.fontSize;
    const m: JsonObj = {} as JsonObj;
    for (let i = 0; i < SHARE_MODULES.length; i++) {
      const k: string = SHARE_MODULES[i].key;
      m[k] = this.mods[k] !== false;
    }
    cfg['mods'] = m;
    const ord: Array<Object> = [];
    for (let i = 0; i < this.orderArr.length; i++) {
      ord.push(this.orderArr[i]);
    }
    cfg['order'] = ord;
    SessionStore_set(SHARE_CFG_KEY, JSON.stringify(cfg));
    this.cfgTick++;
  }

  private sortedMods(): Array<ShareModuleDef> {
    const out: Array<ShareModuleDef> = [];
    for (let i = 0; i < this.orderArr.length; i++) {
      const k: string = this.orderArr[i];
      for (let j = 0; j < SHARE_MODULES.length; j++) {
        const m: ShareModuleDef = SHARE_MODULES[j];
        if (m.key === k && !m.noSort && this.modAvail(m)) {
          out.push(m);
          break;
        }
      }
    }
    for (let j = 0; j < SHARE_MODULES.length; j++) {
      const m: ShareModuleDef = SHARE_MODULES[j];
      if (m.noSort && this.modAvail(m)) {
        out.push(m);
      }
    }
    return out;
  }

  private selectedCount(): number {
    let n: number = 0;
    for (let i = 0; i < SHARE_MODULES.length; i++) {
      const m: ShareModuleDef = SHARE_MODULES[i];
      if (this.modAvail(m) && this.mods[m.key] !== false) {
        n++;
      }
    }
    return n;
  }

  private availCount(): number {
    let n: number = 0;
    for (let i = 0; i < SHARE_MODULES.length; i++) {
      if (this.modAvail(SHARE_MODULES[i])) {
        n++;
      }
    }
    return n;
  }

  private pickTheme(k: string): void {
    this.themeKey = k;
    this.saveCfg();
  }

  private pickFont(k: string): void {
    this.fontSize = k;
    this.saveCfg();
  }

  private toggleMod(key: string): void {
    const next: JsonObj = {} as JsonObj;
    for (let i = 0; i < SHARE_MODULES.length; i++) {
      const k: string = SHARE_MODULES[i].key;
      next[k] = this.mods[k] !== false;
    }
    next[key] = !(this.mods[key] !== false);
    this.mods = next;
    this.saveCfg();
    if (next[key] === true) {
      void this.ensureAi();
    }
  }

  private selectAll(on: boolean): void {
    const next: JsonObj = {} as JsonObj;
    for (let i = 0; i < SHARE_MODULES.length; i++) {
      const k: string = SHARE_MODULES[i].key;
      next[k] = on;
    }
    this.mods = next;
    this.saveCfg();
    if (on) {
      void this.ensureAi();
    }
  }

  private moveMod(key: string, dir: number): void {
    const vis: Array<string> = [];
    const sorted: Array<ShareModuleDef> = this.sortedMods();
    for (let i = 0; i < sorted.length; i++) {
      if (!sorted[i].noSort) {
        vis.push(sorted[i].key);
      }
    }
    const i0: number = vis.indexOf(key);
    const j0: number = i0 + dir;
    if (i0 < 0 || j0 < 0 || j0 >= vis.length) {
      return;
    }
    const a: number = this.orderArr.indexOf(key);
    const b: number = this.orderArr.indexOf(vis[j0]);
    if (a < 0 || b < 0) {
      return;
    }
    const next: Array<string> = [];
    for (let i = 0; i < this.orderArr.length; i++) {
      next.push(this.orderArr[i]);
    }
    const tmp: string = next[a];
    next[a] = next[b];
    next[b] = tmp;
    this.orderArr = next;
    this.saveCfg();
  }

  private async ensureAi(): Promise<void> {
    const aid: string = getStr(this.detail, 'id');
    if (aid.length === 0 || !this.aiEnabled || this.aiLoading) {
      return;
    }
    const needAi: boolean = this.modAvail(SHARE_MODULES[6]) && this.mods['ai'] !== false && !this.aiLoaded;
    const needPb: boolean = this.modAvail(SHARE_MODULES[7]) && this.mods['pb'] !== false && !this.pbLoaded;
    const needRace: boolean = this.modAvail(SHARE_MODULES[8]) && this.mods['race'] !== false && !this.raceLoaded;
    if (!needAi && !needPb && !needRace) {
      return;
    }
    this.aiLoading = true;
    try {
      if (needAi) {
        try {
          const r: JsonObj = await ApiClient.getInstance().get('/api/ai/activity/' + encodeURIComponent(aid));
          if (getBool(r, 'ok')) {
            const ins: JsonObj = getObj(r, 'insight');
            if (Object.keys(ins).length > 0) {
              this.aiData = ins;
              this.aiLoaded = true;
              this.cfgTick++;
            }
          }
        } catch (e) {
        }
      }
      if (needPb) {
        try {
          const r: JsonObj = await ApiClient.getInstance().get('/api/ai/pb/' + encodeURIComponent(aid));
          if (getBool(r, 'ok')) {
            const ins: JsonObj = getObj(r, 'insight');
            if (Object.keys(ins).length > 0) {
              this.pbData = ins;
              this.pbLoaded = true;
              this.cfgTick++;
            }
          }
        } catch (e) {
        }
      }
      if (needRace) {
        try {
          const r: JsonObj = await ApiClient.getInstance().get('/api/ai/race/' + encodeURIComponent(aid));
          if (getBool(r, 'ok')) {
            const ins: JsonObj = getObj(r, 'insight');
            if (Object.keys(ins).length > 0) {
              this.raceData = ins;
              this.raceLoaded = true;
              this.cfgTick++;
            }
          }
        } catch (e) {
        }
      }
    } finally {
      this.aiLoading = false;
    }
  }

  private openPreview(): void {
    this.showPreview = true;
    void this.ensureAi();
  }

  private showToast(msg: string): void {
    this.toastText = msg;
  }

  @Builder
  ThemeChip(p: ThemeChipParam) {
    Column({ space: 4 }) {
      Row()
        .width('100%')
        .height(20)
        .borderRadius(5)
        .linearGradient({ angle: 120, colors: [[p.t.c1, 0], [p.t.c2, 1]] })
      Text(p.t.name)
        .fontSize(10)
        .fontWeight(this.themeKey === p.t.key ? FontWeight.Bold : FontWeight.Normal)
        .fontColor(this.themeKey === p.t.key ? this.c.indigo : this.c.ink2)
        .maxLines(1)
    }
    .width('23%')
    .padding(6)
    .borderRadius(9)
    .backgroundColor(this.themeKey === p.t.key ? this.c.indigoSoft : this.c.card2)
    .border({ width: this.themeKey === p.t.key ? 1.5 : 0, color: this.c.indigo })
    .margin({ right: '1.3%', bottom: 7 })
    .onClick(() => { this.pickTheme(p.t.key); })
  }

  @Builder
  ModChip(p: ModChipParam) {
    Row({ space: 4 }) {
      Text((p.on ? '✓ ' : '') + p.m.label)
        .fontSize(11)
        .fontWeight(p.on ? FontWeight.Bold : FontWeight.Normal)
        .fontColor(p.on ? this.c.indigo : this.c.ink2)
        .maxLines(1)
        .textOverflow({ overflow: TextOverflow.Ellipsis })
        .layoutWeight(1)
        .onClick(() => { this.toggleMod(p.m.key); })
      if (p.sortable) {
        Text('↑')
          .fontSize(13)
          .fontColor(this.c.ink3)
          .padding({ left: 4, right: 3, top: 4, bottom: 4 })
          .onClick(() => { this.moveMod(p.m.key, -1); })
        Text('↓')
          .fontSize(13)
          .fontColor(this.c.ink3)
          .padding({ left: 3, right: 4, top: 4, bottom: 4 })
          .onClick(() => { this.moveMod(p.m.key, 1); })
      } else {
        Text('⌁').fontSize(12).fontColor(this.c.ink3).padding({ left: 4, right: 4 })
      }
    }
    .width('31.5%')
    .padding({ left: 8, right: 4, top: 9, bottom: 9 })
    .borderRadius(10)
    .backgroundColor(p.on ? this.c.indigoSoft : this.c.card2)
    .border({ width: 1, color: p.on ? this.c.indigo : this.c.line })
    .margin({ right: '1.8%', bottom: 7 })
  }

  build() {
    Stack() {
      Column() {
        // 顶部标题栏
        Row() {
          Text('🖼️ 运动数据长图').fontSize(15).fontWeight(FontWeight.Bold).fontColor(this.c.ink)
          Blank()
          Text('✕').fontSize(17).fontColor(this.c.ink2).padding(6)
            .onClick(() => { this.onClose(); })
        }
        .width('100%')
        .padding({ left: 14, right: 10, top: 12, bottom: 8 })

        if (!this.showPreview) {
          Scroll() {
            Column() {
              Text('🎨 选择模板').fontSize(12).fontWeight(FontWeight.Bold).fontColor(this.c.ink).margin({ bottom: 8 })
              Flex({ wrap: FlexWrap.Wrap }) {
                ForEach(SHARE_THEMES, (t: ShareTheme) => {
                  this.ThemeChip({ t: t })
                }, (t: ShareTheme) => t.key)
              }
              .width('100%')

              Text('🔠 字号大小').fontSize(12).fontWeight(FontWeight.Bold).fontColor(this.c.ink).margin({ top: 6, bottom: 8 })
              Row({ space: 8 }) {
                Column({ space: 2 }) {
                  Text('标准').fontSize(12).fontWeight(FontWeight.Bold).fontColor(this.fontSize === 'normal' ? this.c.indigo : this.c.ink2)
                  Text('常规字号').fontSize(9).fontColor(this.c.ink3)
                }
                .layoutWeight(1).padding(9).borderRadius(10)
                .backgroundColor(this.fontSize === 'normal' ? this.c.indigoSoft : this.c.card2)
                .border({ width: 1, color: this.fontSize === 'normal' ? this.c.indigo : this.c.line })
                .onClick(() => { this.pickFont('normal'); })

                Column({ space: 2 }) {
                  Text('偏大').fontSize(13).fontWeight(FontWeight.Bold).fontColor(this.fontSize === 'large' ? this.c.indigo : this.c.ink2)
                  Text('字更大更清晰').fontSize(9).fontColor(this.c.ink3)
                }
                .layoutWeight(1).padding(9).borderRadius(10)
                .backgroundColor(this.fontSize === 'large' ? this.c.indigoSoft : this.c.card2)
                .border({ width: 1, color: this.fontSize === 'large' ? this.c.indigo : this.c.line })
                .onClick(() => { this.pickFont('large'); })
              }
              .width('100%')

              Row() {
                Text('🧩 选择模块').fontSize(12).fontWeight(FontWeight.Bold).fontColor(this.c.ink)
                Text('已选 ' + String(this.selectedCount()) + '/' + String(this.availCount()) + ' · 可用上下键排序')
                  .fontSize(10).fontColor(this.c.ink3).margin({ left: 8 })
              }
              .width('100%')
              .margin({ top: 14, bottom: 8 })

              Flex({ wrap: FlexWrap.Wrap }) {
                ForEach(this.sortedMods(), (m: ShareModuleDef) => {
                  this.ModChip({ m: m, sortable: !m.noSort, on: this.mods[m.key] !== false })
                }, (m: ShareModuleDef) => m.key + (this.mods[m.key] !== false ? '1' : '0'))
              }
              .width('100%')

              Row({ space: 8 }) {
                Button('全选').height(38).layoutWeight(1).fontSize(12)
                  .backgroundColor(this.c.card2).fontColor(this.c.ink)
                  .onClick(() => { this.selectAll(true); })
                Button('全不选').height(38).layoutWeight(1).fontSize(12)
                  .backgroundColor(this.c.card2).fontColor(this.c.ink)
                  .onClick(() => { this.selectAll(false); })
                Button('🖼️ 生成').height(38).layoutWeight(1.4).fontSize(12)
                  .backgroundColor(this.c.indigo).fontColor('#FFFFFF')
                  .onClick(() => { this.openPreview(); })
              }
              .width('100%')
              .margin({ top: 8, bottom: 12 })
            }
            .width('100%')
            .padding({ left: 12, right: 12 })
          }
          .scrollBar(BarState.Auto)
          .layoutWeight(1)
          .width('100%')
        } else {
          Column() {
            Text('运动数据长图 · 保存到相册').fontSize(10).fontColor(this.c.ink3).margin({ top: 2, bottom: 6 })
            ShareCanvasView({
              c: this.c,
              detail: this.detail,
              themeKey: this.themeKey,
              fontSize: this.fontSize,
              mods: this.mods,
              orderArr: this.orderArr,
              aiData: this.aiData,
              pbData: this.pbData,
              raceData: this.raceData,
              cfgTick: this.cfgTick,
              onBack: () => { this.showPreview = false; },
              onToast: (msg: string) => { this.showToast(msg); }
            })
          }
          .width('100%')
          .layoutWeight(1)
          .padding({ left: 10, right: 10 })
        }
      }
      .width('94%')
      .height('94%')
      .backgroundColor(this.c.card)
      .borderRadius(18)
      .clip(true)

      if (this.toastText.length > 0) {
        Column() {
          Text(this.toastText).fontSize(12).fontColor('#FFFFFF').backgroundColor('#CC1E1B4B')
            .padding({ left: 14, right: 14, top: 8, bottom: 8 }).borderRadius(99)
        }
        .width('100%')
        .alignItems(HorizontalAlign.Center)
        .position({ x: 0, y: '84%' })
        .zIndex(99)
        .onClick(() => { this.toastText = ''; })
      }
    }
    .width('100%')
    .height('100%')
    .backgroundColor('#99000000')
    .justifyContent(FlexAlign.Center)
    .alignItems(HorizontalAlign.Center)
  }
}

function SessionStore_get(key: string): string {
  return SessionStore.getConfigStr(key, '{}');
}

function SessionStore_set(key: string, val: string): void {
  SessionStore.setConfigValue(key, val);
}
