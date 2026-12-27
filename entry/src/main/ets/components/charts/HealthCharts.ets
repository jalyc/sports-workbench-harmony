import { ChartPoint } from './Charts';

/** 迷你 sparkline（KPI 卡）：与网页版 wellSparkline 同口径 */
@Component
export struct SparklineCanvas {
  @Watch('onData')
  @Prop points: Array<number> = [];
  @Prop color: string = '#6366f1';
  @Prop chartWidth: number = 110;
  @Prop chartHeight: number = 28;
  private settings: RenderingContextSettings = new RenderingContextSettings(true);
  private ctx: CanvasRenderingContext2D = new CanvasRenderingContext2D(this.settings);
  private ready: boolean = false;

  onData(): void {
    if (this.ready) {
      this.draw();
    }
  }

  private draw(): void {
    const ctx: CanvasRenderingContext2D = this.ctx;
    const w: number = ctx.width;
    const h: number = ctx.height;
    ctx.clearRect(0, 0, w, h);
    const n: number = this.points.length;
    if (n === 0) {
      return;
    }
    const pad: number = 2;
    let mx: number = this.points[0];
    let mn: number = this.points[0];
    for (let i = 1; i < n; i++) {
      if (this.points[i] > mx) {
        mx = this.points[i];
      }
      if (this.points[i] < mn) {
        mn = this.points[i];
      }
    }
    const sp: number = (mx - mn) || 1;
    const xAt = (i: number): number => pad + (n === 1 ? (w - 2 * pad) / 2 : i / (n - 1) * (w - 2 * pad));
    const yAt = (v: number): number => pad + (1 - (v - mn) / sp) * (h - 2 * pad);
    ctx.strokeStyle = this.color;
    ctx.lineWidth = 2;
    ctx.globalAlpha = 0.85;
    ctx.beginPath();
    for (let i = 0; i < n; i++) {
      if (i === 0) {
        ctx.moveTo(xAt(i), yAt(this.points[i]));
      } else {
        ctx.lineTo(xAt(i), yAt(this.points[i]));
      }
    }
    ctx.stroke();
    ctx.globalAlpha = 1;
    const lx: number = xAt(n - 1);
    const ly: number = yAt(this.points[n - 1]);
    ctx.fillStyle = this.color;
    ctx.beginPath();
    ctx.arc(lx, ly, 2.6, 0, Math.PI * 2);
    ctx.fill();
  }

  build() {
    Canvas(this.ctx)
      .width(this.chartWidth)
      .height(this.chartHeight)
      .onReady(() => {
        this.ready = true;
        this.draw();
      })
  }
}

/** 健康指标趋势面积图（渐变填充 + 折线 + 刻度 + 数据点） */
@Component
export struct WellAreaCanvas {
  @Watch('onData')
  @Prop points: Array<ChartPoint> = [];
  @Prop color: string = '#6366f1';
  @Prop dec: number = 0;
  @Prop chartHeight: number = 220;
  @Prop gridColor: string = '#e8edf5';
  @Prop axisColor: string = '#94a3b8';
  private settings: RenderingContextSettings = new RenderingContextSettings(true);
  private ctx: CanvasRenderingContext2D = new CanvasRenderingContext2D(this.settings);
  private ready: boolean = false;

  onData(): void {
    if (this.ready) {
      this.draw();
    }
  }

  private draw(): void {
    const ctx: CanvasRenderingContext2D = this.ctx;
    const w: number = ctx.width;
    const h: number = ctx.height;
    ctx.clearRect(0, 0, w, h);
    const n: number = this.points.length;
    if (n === 0) {
      return;
    }
    const padL: number = 44;
    const padR: number = 12;
    const padT: number = 14;
    const padB: number = 24;
    const cw: number = w - padL - padR;
    const ch: number = h - padT - padB;
    let mx: number = this.points[0].value;
    let mn: number = this.points[0].value;
    for (let i = 1; i < n; i++) {
      if (this.points[i].value > mx) {
        mx = this.points[i].value;
      }
      if (this.points[i].value < mn) {
        mn = this.points[i].value;
      }
    }
    const span: number = (mx - mn) || 1;
    const padV: number = span * 0.12;
    const vmax: number = mx + padV;
    const vmin: number = mn - padV;
    const vspan: number = vmax - vmin;
    const xAt = (i: number): number => padL + (n === 1 ? cw / 2 : i / (n - 1) * cw);
    const yAt = (v: number): number => padT + (1 - (v - vmin) / vspan) * ch;

    // 网格与 Y 轴刻度
    ctx.font = '10px sans-serif';
    for (let g = 0; g <= 4; g++) {
      const gv: number = vmin + vspan * g / 4;
      const gy: number = yAt(gv);
      ctx.strokeStyle = this.gridColor;
      ctx.lineWidth = 1;
      ctx.beginPath();
      ctx.moveTo(padL, gy);
      ctx.lineTo(w - padR, gy);
      ctx.stroke();
      ctx.fillStyle = this.axisColor;
      ctx.textAlign = 'right';
      ctx.fillText(gv.toFixed(this.dec), padL - 6, gy + 3);
    }
    // X 轴日期
    const step: number = Math.max(1, Math.ceil(n / 6));
    ctx.fillStyle = this.axisColor;
    ctx.textAlign = 'center';
    for (let i = 0; i < n; i++) {
      if (i % step === 0 || i === n - 1) {
        const lb: string = this.points[i].label.length >= 10 ? this.points[i].label.slice(5, 10) : this.points[i].label;
        ctx.fillText(lb, xAt(i), h - 6);
      }
    }
    if (n > 1) {
      // 面积填充
      ctx.beginPath();
      ctx.moveTo(padL, padT + ch);
      for (let i = 0; i < n; i++) {
        ctx.lineTo(xAt(i), yAt(this.points[i].value));
      }
      ctx.lineTo(xAt(n - 1), padT + ch);
      ctx.closePath();
      ctx.globalAlpha = 0.16;
      ctx.fillStyle = this.color;
      ctx.fill();
      ctx.globalAlpha = 0.9;
      // 折线
      ctx.strokeStyle = this.color;
      ctx.lineWidth = 2.2;
      ctx.beginPath();
      for (let i = 0; i < n; i++) {
        if (i === 0) {
          ctx.moveTo(xAt(i), yAt(this.points[i].value));
        } else {
          ctx.lineTo(xAt(i), yAt(this.points[i].value));
        }
      }
      ctx.stroke();
      ctx.globalAlpha = 1;
    }
    if (n <= 40) {
      ctx.fillStyle = this.color;
      ctx.globalAlpha = 0.7;
      for (let i = 0; i < n; i++) {
        ctx.beginPath();
        ctx.arc(xAt(i), yAt(this.points[i].value), 2.4, 0, Math.PI * 2);
        ctx.fill();
      }
      ctx.globalAlpha = 1;
    }
    // 端点高亮
    const li: number = n - 1;
    ctx.fillStyle = this.color;
    ctx.beginPath();
    ctx.arc(xAt(li), yAt(this.points[li].value), 5, 0, Math.PI * 2);
    ctx.fill();
    ctx.strokeStyle = '#ffffff';
    ctx.lineWidth = 2;
    ctx.stroke();
  }

  build() {
    Canvas(this.ctx)
      .width('100%')
      .height(this.chartHeight)
      .onReady(() => {
        this.ready = true;
        this.draw();
      })
  }
}
