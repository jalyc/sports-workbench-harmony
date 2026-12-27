import { PaletteColors } from '../../common/Constants';
import { xAxisLabel } from '../../common/Format';

export interface ChartPoint {
  label: string;
  value: number;
  extra?: number;
}

/** 原生 Canvas 柱状图：月度运动量、周跑量、强度分布等 */
@Component
export struct BarChartCanvas {
  @Prop points: Array<ChartPoint> = [];
  @Prop c: PaletteColors;
  @Prop chartHeight: number = 170;
  @Prop unit: string = '';
  @Prop highlightLast: boolean = true;
  private settings: RenderingContextSettings = new RenderingContextSettings(true);
  private ctx: CanvasRenderingContext2D = new CanvasRenderingContext2D(this.settings);

  aboutToReuse(params: Record<string, Object>): void {
    const v: Object | undefined = params['points'];
    if (v !== undefined && Array.isArray(v)) {
      this.points = v as Array<ChartPoint>;
    }
  }

  private draw(): void {
    const ctx: CanvasRenderingContext2D = this.ctx;
    const w: number = ctx.width;
    const h: number = ctx.height;
    ctx.clearRect(0, 0, w, h);
    if (this.points.length === 0) {
      return;
    }
    let maxV: number = 0;
    for (let i = 0; i < this.points.length; i++) {
      if (this.points[i].value > maxV) {
        maxV = this.points[i].value;
      }
    }
    if (maxV <= 0) {
      maxV = 1;
    }
    const padL: number = 36;
    const padR: number = 8;
    const padT: number = 14;
    const padB: number = 26;
    const plotW: number = w - padL - padR;
    const plotH: number = h - padT - padB;

    // 网格线
    ctx.strokeStyle = this.c.line;
    ctx.lineWidth = 1;
    for (let g = 0; g <= 3; g++) {
      const y: number = padT + plotH * g / 3;
      ctx.beginPath();
      ctx.moveTo(padL, y);
      ctx.lineTo(w - padR, y);
      ctx.stroke();
      ctx.fillStyle = this.c.sub;
      ctx.font = '10px sans-serif';
      ctx.textAlign = 'right';
      ctx.fillText((maxV * (3 - g) / 3).toFixed(0), padL - 4, y + 3);
    }
    const n: number = this.points.length;
    const slot: number = plotW / n;
    const barW: number = Math.max(3, Math.min(22, slot * 0.62));
    for (let i = 0; i < n; i++) {
      const p: ChartPoint = this.points[i];
      const x: number = padL + slot * i + (slot - barW) / 2;
      const bh: number = Math.max(1, plotH * p.value / maxV);
      const y: number = padT + plotH - bh;
      const active: boolean = this.highlightLast && i === n - 1;
      ctx.fillStyle = active ? '#EC4899' : this.c.primary;
      ctx.fillRect(x, y, barW, bh);
      ctx.fillStyle = this.c.sub;
      ctx.font = '10px sans-serif';
      ctx.textAlign = 'center';
      if (n <= 14 || i % 2 === 0) {
        ctx.fillText(p.label, x + barW / 2, h - 8);
      }
    }
  }

  build() {
    Column() {
      Canvas(this.ctx)
        .width('100%')
        .height(this.chartHeight)
        .onReady(() => { this.draw(); })
    }
    .width('100%')
  }
}

/** 原生 Canvas 折线图：负荷 CTL/ATL/TSB、体重、健康趋势；支持第二条辅助线 */
@Component
export struct LineChartCanvas {
  @Prop points: Array<ChartPoint> = [];
  @Prop c: PaletteColors;
  @Prop chartHeight: number = 180;
  @Prop crossYear: boolean = false;
  @Prop showSecond: boolean = false;
  @Prop secondColor: string = '#EC4899';
  private settings: RenderingContextSettings = new RenderingContextSettings(true);
  private ctx: CanvasRenderingContext2D = new CanvasRenderingContext2D(this.settings);

  private draw(): void {
    const ctx: CanvasRenderingContext2D = this.ctx;
    const w: number = ctx.width;
    const h: number = ctx.height;
    ctx.clearRect(0, 0, w, h);
    if (this.points.length < 2) {
      return;
    }
    let minV: number = Number.MAX_VALUE;
    let maxV: number = -Number.MAX_VALUE;
    for (let i = 0; i < this.points.length; i++) {
      const p: ChartPoint = this.points[i];
      if (p.value < minV) {
        minV = p.value;
      }
      if (p.value > maxV) {
        maxV = p.value;
      }
      if (this.showSecond && p.extra !== undefined) {
        if (p.extra < minV) {
          minV = p.extra;
        }
        if (p.extra > maxV) {
          maxV = p.extra;
        }
      }
    }
    if (maxV - minV < 0.001) {
      minV = minV - 1;
      maxV = maxV + 1;
    }
    const pad: number = 12;
    const padL: number = 40;
    const padB: number = 24;
    const plotW: number = w - padL - pad;
    const plotH: number = h - pad - padB;
    const n: number = this.points.length;
    const xAt = (i: number): number => padL + plotW * i / (n - 1);
    const yAt = (v: number): number => pad + plotH * (1 - (v - minV) / (maxV - minV));

    ctx.strokeStyle = this.c.line;
    ctx.lineWidth = 1;
    for (let g = 0; g <= 3; g++) {
      const y: number = pad + plotH * g / 3;
      ctx.beginPath();
      ctx.moveTo(padL, y);
      ctx.lineTo(w - pad, y);
      ctx.stroke();
      ctx.fillStyle = this.c.sub;
      ctx.font = '10px sans-serif';
      ctx.textAlign = 'right';
      ctx.fillText((maxV - (maxV - minV) * g / 3).toFixed(1), padL - 4, y + 3);
    }

    const drawSeries = (useExtra: boolean, color: string): void => {
      ctx.strokeStyle = color;
      ctx.lineWidth = 2;
      ctx.beginPath();
      for (let i = 0; i < n; i++) {
        const p: ChartPoint = this.points[i];
        const v: number = useExtra ? (p.extra ?? p.value) : p.value;
        const x: number = xAt(i);
        const y: number = yAt(v);
        if (i === 0) {
          ctx.moveTo(x, y);
        } else {
          ctx.lineTo(x, y);
        }
      }
      ctx.stroke();
    };
    if (this.showSecond) {
      drawSeries(true, this.secondColor);
    }
    drawSeries(false, this.c.primary);

    ctx.fillStyle = this.c.sub;
    ctx.font = '10px sans-serif';
    ctx.textAlign = 'center';
    const step: number = Math.max(1, Math.floor(n / 5));
    for (let i = 0; i < n; i += step) {
      ctx.fillText(xAxisLabel(this.points[i].label, this.crossYear), xAt(i), h - 6);
    }
  }

  build() {
    Canvas(this.ctx)
      .width('100%')
      .height(this.chartHeight)
      .onReady(() => { this.draw(); })
  }
}

/** 原生 Canvas 年度训练热力图（GitHub 风格日历） */
@Component
export struct HeatCalendarCanvas {
  @Prop dayValues: Record<string, number> = {};
  @Prop c: PaletteColors;
  private settings: RenderingContextSettings = new RenderingContextSettings(true);
  private ctx: CanvasRenderingContext2D = new CanvasRenderingContext2D(this.settings);

  private draw(): void {
    const ctx: CanvasRenderingContext2D = this.ctx;
    const w: number = ctx.width;
    const h: number = ctx.height;
    ctx.clearRect(0, 0, w, h);
    const keys: Array<string> = Object.keys(this.dayValues);
    if (keys.length === 0) {
      return;
    }
    let maxV: number = 0;
    for (let i = 0; i < keys.length; i++) {
      const v: number = Number(this.dayValues[keys[i]]);
      if (v > maxV) {
        maxV = v;
      }
    }
    if (maxV <= 0) {
      maxV = 1;
    }
    const cols: number = 26;
    const cell: number = Math.max(6, Math.floor((w - 16) / cols) - 2);
    const rows: number = 7;
    for (let i = 0; i < keys.length; i++) {
      const d: string = keys[i];
      const ms: number = Date.parse(d + 'T00:00:00Z');
      if (!Number.isFinite(ms)) {
        continue;
      }
      const dayIdx: number = Math.floor((ms - Date.parse('2026-01-01T00:00:00Z')) / 86400000);
      if (dayIdx < 0) {
        continue;
      }
      const col: number = Math.floor(dayIdx / rows);
      const row: number = dayIdx % rows;
      const v: number = Number(this.dayValues[d]);
      const ratio: number = v / maxV;
      if (ratio <= 0) {
        ctx.fillStyle = this.c.line;
      } else if (ratio < 0.33) {
        ctx.fillStyle = this.c.primarySoft;
      } else if (ratio < 0.66) {
        ctx.fillStyle = this.c.primary;
      } else {
        ctx.fillStyle = this.c.primaryDeep;
      }
      ctx.fillRect(8 + col * (cell + 2), 8 + row * (cell + 2), cell, cell);
    }
  }

  build() {
    Canvas(this.ctx)
      .width('100%')
      .height(Math.max(90, 7 * 12 + 16))
      .onReady(() => { this.draw(); })
  }
}
