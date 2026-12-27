import { PaletteColors } from '../common/Constants';

/** 首页专用原生 Canvas 图：每月里程柱图、每周里程柱图、训练状态三曲线、身体状态迷你柱 */

/** 两个 #RRGGBB 颜色线性插值（避免依赖 CanvasGradient API，保证 ArkTS 严格模式编译稳定） */
function mixHex(a: string, b: string, t: number): string {
  const ra: number = parseInt(a.slice(1, 3), 16);
  const ga: number = parseInt(a.slice(3, 5), 16);
  const ba: number = parseInt(a.slice(5, 7), 16);
  const rb: number = parseInt(b.slice(1, 3), 16);
  const gb: number = parseInt(b.slice(3, 5), 16);
  const bb: number = parseInt(b.slice(5, 7), 16);
  const r: number = Math.round(ra + (rb - ra) * t);
  const g: number = Math.round(ga + (gb - ga) * t);
  const bl: number = Math.round(ba + (bb - ba) * t);
  return '#' + (r < 16 ? '0' : '') + r.toString(16)
    + (g < 16 ? '0' : '') + g.toString(16)
    + (bl < 16 ? '0' : '') + bl.toString(16);
}

/** 竖直分段渐变圆顶柱 */
function drawGradBar(ctx: CanvasRenderingContext2D, bx: number, by: number, bw: number, bh: number,
  topColor: string, botColor: string): void {
  const steps: number = 16;
  const sh: number = bh / steps;
  const r: number = Math.min(6, bw / 2, bh / 2);
  for (let s = 0; s < steps; s++) {
    const sy: number = by + s * sh;
    ctx.fillStyle = mixHex(topColor, botColor, s / (steps - 1));
    if (s === 0) {
      ctx.beginPath();
      ctx.moveTo(bx + r, sy);
      ctx.lineTo(bx + bw - r, sy);
      ctx.quadraticCurveTo(bx + bw, sy, bx + bw, sy + r);
      ctx.lineTo(bx, sy + r);
      ctx.quadraticCurveTo(bx, sy, bx + r, sy);
      ctx.closePath();
      ctx.fill();
      ctx.fillRect(bx, sy + r, bw, Math.max(0, sh - r));
    } else {
      ctx.fillRect(bx, sy, bw, sh + 0.5);
    }
  }
}

/** 月度柱数据 */
export interface OvBarItem {
  label: string;
  value: number;
  current: boolean;
  top: boolean;
}

/** 每月里程柱图（对应网页 #yearBars / renderYear） */
@Component
export struct OvYearBarsCanvas {
  @Prop bars: Array<OvBarItem> = [];
  @Prop c: PaletteColors;
  @Prop chartHeight: number = 200;
  private settings: RenderingContextSettings = new RenderingContextSettings(true);
  private ctx: CanvasRenderingContext2D = new CanvasRenderingContext2D(this.settings);

  aboutToReuse(params: Record<string, Object>): void {
    const v: Object | undefined = params['bars'];
    if (v !== undefined && Array.isArray(v)) {
      this.bars = v as Array<OvBarItem>;
    }
  }

  private draw(): void {
    const ctx: CanvasRenderingContext2D = this.ctx;
    const w: number = ctx.width;
    const h: number = ctx.height;
    ctx.clearRect(0, 0, w, h);
    const n: number = this.bars.length;
    if (n === 0) {
      return;
    }
    let mx: number = 0;
    for (let i = 0; i < n; i++) {
      if (this.bars[i].value > mx) {
        mx = this.bars[i].value;
      }
    }
    if (mx <= 0) {
      mx = 1;
    }
    const gap: number = 3;
    const colW: number = (w - gap * (n - 1)) / n;
    const baseY: number = h - 22;
    const topY: number = 26;
    const avail: number = baseY - topY;
    // 底线
    ctx.strokeStyle = this.c.line;
    ctx.lineWidth = 2;
    ctx.beginPath();
    ctx.moveTo(0, baseY + 1);
    ctx.lineTo(w, baseY + 1);
    ctx.stroke();

    ctx.textAlign = 'center';
    for (let i = 0; i < n; i++) {
      const b: OvBarItem = this.bars[i];
      const x: number = i * (colW + gap);
      const bh: number = Math.max(3, b.value / mx * avail);
      const y: number = baseY - bh;
      const bw: number = Math.min(colW, 32);
      const bx: number = x + (colW - bw) / 2;
      if (b.current) {
        drawGradBar(ctx, bx, y, bw, bh, this.c.violet, this.c.pink);
      } else {
        drawGradBar(ctx, bx, y, bw, bh, this.c.indigo, '#818CF8');
      }

      // 柱顶数值 + 最高月星标
      ctx.font = 'bold 9px sans-serif';
      ctx.fillStyle = b.current ? this.c.pink : this.c.ink2;
      const txt: string = (b.top ? '⭐' : '') + String(b.value);
      ctx.fillText(txt, x + colW / 2, y - 6);

      ctx.font = '10px sans-serif';
      ctx.fillStyle = this.c.ink3;
      ctx.fillText(b.label, x + colW / 2, h - 5);
    }
  }

  build() {
    Canvas(this.ctx).width('100%').height(this.chartHeight + 'px')
      .onReady(() => { this.draw(); })
  }
}

/** 每周里程柱数据 */
export interface OvWeekBarItem {
  label: string;
  value: number;
  top: boolean;
}

/** 每周里程柱图（对应网页 #weekBars） */
@Component
export struct OvWeekBarsCanvas {
  @Prop bars: Array<OvWeekBarItem> = [];
  @Prop c: PaletteColors;
  @Prop chartHeight: number = 138;
  private settings: RenderingContextSettings = new RenderingContextSettings(true);
  private ctx: CanvasRenderingContext2D = new CanvasRenderingContext2D(this.settings);

  aboutToReuse(params: Record<string, Object>): void {
    const v: Object | undefined = params['bars'];
    if (v !== undefined && Array.isArray(v)) {
      this.bars = v as Array<OvWeekBarItem>;
    }
  }

  private draw(): void {
    const ctx: CanvasRenderingContext2D = this.ctx;
    const w: number = ctx.width;
    const h: number = ctx.height;
    ctx.clearRect(0, 0, w, h);
    const n: number = this.bars.length;
    if (n === 0) {
      return;
    }
    let mx: number = 0;
    for (let i = 0; i < n; i++) {
      if (this.bars[i].value > mx) {
        mx = this.bars[i].value;
      }
    }
    if (mx <= 0) {
      mx = 1;
    }
    const gap: number = 14;
    const colW: number = (w - gap * (n - 1)) / n;
    const baseY: number = h - 20;
    const avail: number = baseY - 26;
    ctx.textAlign = 'center';
    for (let i = 0; i < n; i++) {
      const b: OvWeekBarItem = this.bars[i];
      const x: number = i * (colW + gap);
      const bh: number = Math.max(3, b.value / mx * avail);
      const y: number = baseY - bh;
      const bw: number = Math.min(colW * 0.64, 60);
      const bx: number = x + (colW - bw) / 2;
      drawGradBar(ctx, bx, y, bw, bh, this.c.cyan, this.c.cyanLt);
      ctx.font = 'bold 11px sans-serif';
      ctx.fillStyle = this.c.ink2;
      ctx.fillText((b.top ? '⭐' : '') + String(b.value), x + colW / 2, y - 6);
      ctx.font = '10px sans-serif';
      ctx.fillStyle = this.c.ink3;
      ctx.fillText(b.label, x + colW / 2, h - 4);
    }
  }

  build() {
    Canvas(this.ctx).width('100%').height(this.chartHeight + 'px')
      .onReady(() => { this.draw(); })
  }
}

/** 训练状态曲线数据点 */
export interface OvLoadPt {
  date: string;
  ctl: number;
  atl: number;
  tsb: number;
}

/** 训练状态三曲线（对应网页 drawLoad，固定色 CTL 紫 / ATL 橙 / TSB 绿） */
@Component
export struct OvLoadChartCanvas {
  @Prop points: Array<OvLoadPt> = [];
  @Prop c: PaletteColors;
  @Prop chartHeight: number = 210;
  private settings: RenderingContextSettings = new RenderingContextSettings(true);
  private ctx: CanvasRenderingContext2D = new CanvasRenderingContext2D(this.settings);

  aboutToReuse(params: Record<string, Object>): void {
    const v: Object | undefined = params['points'];
    if (v !== undefined && Array.isArray(v)) {
      this.points = v as Array<OvLoadPt>;
    }
  }

  private draw(): void {
    const ctx: CanvasRenderingContext2D = this.ctx;
    const w: number = ctx.width;
    const h: number = ctx.height;
    ctx.clearRect(0, 0, w, h);
    const n: number = this.points.length;
    if (n < 2) {
      return;
    }
    const padL: number = 34;
    const padR: number = 12;
    const padT: number = 14;
    const padB: number = 26;
    const cw: number = w - padL - padR;
    const ch: number = h - padT - padB;
    let vmax: number = 10;
    let vmin: number = -10;
    for (let i = 0; i < n; i++) {
      const p: OvLoadPt = this.points[i];
      if (p.ctl > vmax) { vmax = p.ctl; }
      if (p.atl > vmax) { vmax = p.atl; }
      if (p.tsb > vmax) { vmax = p.tsb; }
      if (p.ctl < vmin) { vmin = p.ctl; }
      if (p.atl < vmin) { vmin = p.atl; }
      if (p.tsb < vmin) { vmin = p.tsb; }
    }
    vmax = Math.ceil(vmax / 10) * 10;
    vmin = Math.floor(vmin / 10) * 10;
    const X = (i: number): number => padL + (i / (n - 1)) * cw;
    const Y = (v: number): number => padT + (vmax - v) / (vmax - vmin) * ch;
    ctx.font = '10px sans-serif';
    for (let g = 0; g <= 4; g++) {
      const gv: number = vmin + (vmax - vmin) * g / 4;
      const gy: number = Y(gv);
      ctx.strokeStyle = this.c.line;
      ctx.lineWidth = 1;
      for (let dx: number = padL; dx < w - padR; dx += 9) {
        ctx.beginPath();
        ctx.moveTo(dx, gy);
        ctx.lineTo(Math.min(dx + 4, w - padR), gy);
        ctx.stroke();
      }
      ctx.textAlign = 'right';
      ctx.fillStyle = this.c.ink3;
      ctx.fillText(String(Math.round(gv)), padL - 7, gy + 3);
    }
    ctx.textAlign = 'center';
    for (let i = 0; i < n; i++) {
      if (i % 6 === 0 || i === n - 1) {
        const dt: string = this.points[i].date;
        ctx.fillText(dt.slice(5, 7) + '-' + dt.slice(8, 10), X(i), h - 6);
      }
    }
    const cols: Array<string> = ['#6366F1', '#F59E0B', '#10B981'];
    for (let k = 0; k < 3; k++) {
      ctx.strokeStyle = cols[k];
      ctx.lineWidth = 2.6;
      ctx.lineCap = 'round';
      ctx.lineJoin = 'round';
      ctx.beginPath();
      for (let i = 0; i < n; i++) {
        const p: OvLoadPt = this.points[i];
        const v: number = k === 0 ? p.ctl : (k === 1 ? p.atl : p.tsb);
        if (i === 0) {
          ctx.moveTo(X(i), Y(v));
        } else {
          ctx.lineTo(X(i), Y(v));
        }
      }
      ctx.stroke();
      const last: OvLoadPt = this.points[n - 1];
      const lv: number = k === 0 ? last.ctl : (k === 1 ? last.atl : last.tsb);
      ctx.fillStyle = cols[k];
      ctx.beginPath();
      ctx.arc(X(n - 1), Y(lv), 4, 0, 6.2832);
      ctx.fill();
    }
  }

  build() {
    Canvas(this.ctx).width('100%').height(this.chartHeight + 'px')
      .onReady(() => { this.draw(); })
  }
}
