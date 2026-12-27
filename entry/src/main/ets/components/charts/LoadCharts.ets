/** 负荷分析专用原生 Canvas 图：CTL/ATL/TSB 三曲线、运动负荷构成饼图、CTL×RHR 双轴图 */
import { PaletteColors } from '../../common/Constants';
import { LoadPoint, WellnessPoint } from '../../data/Models';

/** CTL / ATL / TSB 三曲线 + 面积渐变 + 网格 + ATL 上穿 CTL 交叉点 */
@Component
export struct LdCurvesCanvas {
  @Prop points: Array<LoadPoint> = [];
  @Prop c: PaletteColors;
  @Prop chartHeight: number = 230;
  private settings: RenderingContextSettings = new RenderingContextSettings(true);
  private ctx: CanvasRenderingContext2D = new CanvasRenderingContext2D(this.settings);

  aboutToReuse(params: Record<string, Object>): void {
    const v: Object | undefined = params['points'];
    if (v !== undefined && Array.isArray(v)) {
      this.points = v as Array<LoadPoint>;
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
    const padL: number = 38;
    const padR: number = 12;
    const padT: number = 14;
    const padB: number = 26;
    const cw: number = w - padL - padR;
    const ch: number = h - padT - padB;
    let mn: number = Number.MAX_VALUE;
    let mx: number = -Number.MAX_VALUE;
    for (let i = 0; i < n; i++) {
      const p: LoadPoint = this.points[i];
      if (p.ctl < mn) { mn = p.ctl; }
      if (p.atl < mn) { mn = p.atl; }
      if (p.tsb < mn) { mn = p.tsb; }
      if (p.ctl > mx) { mx = p.ctl; }
      if (p.atl > mx) { mx = p.atl; }
      if (p.tsb > mx) { mx = p.tsb; }
    }
    const span: number = (mx - mn) || 1;
    const vmax: number = mx + span * 0.12;
    const vmin: number = mn - span * 0.12;
    const vs: number = vmax - vmin;
    const X = (i: number): number => padL + (i / (n - 1)) * cw;
    const Y = (v: number): number => padT + (1 - (v - vmin) / vs) * ch;

    // 网格 + Y 轴刻度
    ctx.font = '10px sans-serif';
    ctx.textAlign = 'right';
    for (let g = 0; g <= 4; g++) {
      const gv: number = vmin + vs * g / 4;
      const gy: number = Y(gv);
      ctx.strokeStyle = '#E2E8F0';
      ctx.lineWidth = 1;
      ctx.beginPath();
      ctx.moveTo(padL, gy);
      ctx.lineTo(w - padR, gy);
      ctx.stroke();
      ctx.fillStyle = '#94A3B8';
      ctx.fillText(String(Math.round(gv)), padL - 6, gy + 3);
    }
    // X 轴日期（最多 6 个）
    const step: number = Math.max(1, Math.ceil(n / 6));
    ctx.textAlign = 'center';
    for (let i = 0; i < n; i++) {
      if (i % step === 0 || i === n - 1) {
        const dt: string = this.points[i].date;
        ctx.fillText(dt.slice(5, 7) + '/' + dt.slice(8, 10), X(i), h - 7);
      }
    }
    // 三条渐变面积 + 折线
    const cols: Array<string> = ['#6366F1', '#F97316', '#10B981'];
    for (let k = 0; k < 3; k++) {
      const get = (i: number): number => k === 0 ? this.points[i].ctl : (k === 1 ? this.points[i].atl : this.points[i].tsb);
      ctx.beginPath();
      ctx.moveTo(X(0), padT + ch);
      for (let i = 0; i < n; i++) {
        ctx.lineTo(X(i), Y(get(i)));
      }
      ctx.lineTo(X(n - 1), padT + ch);
      ctx.fillStyle = k === 0 ? 'rgba(99,102,241,0.16)' : (k === 1 ? 'rgba(249,115,22,0.13)' : 'rgba(16,185,129,0.11)');
      ctx.fill();
      ctx.beginPath();
      for (let i = 0; i < n; i++) {
        if (i === 0) {
          ctx.moveTo(X(i), Y(get(i)));
        } else {
          ctx.lineTo(X(i), Y(get(i)));
        }
      }
      ctx.strokeStyle = cols[k];
      ctx.lineWidth = 2;
      ctx.stroke();
    }
    // ATL 上穿 CTL 交叉点标注
    for (let i = 1; i < n; i++) {
      if (this.points[i].atl > this.points[i].ctl && this.points[i - 1].atl <= this.points[i - 1].ctl) {
        ctx.strokeStyle = '#EC4899';
        ctx.lineWidth = 1;
        ctx.beginPath();
        ctx.moveTo(X(i), padT);
        ctx.lineTo(X(i), padT + ch);
        ctx.stroke();
        ctx.fillStyle = '#EC4899';
        ctx.fillRect(X(i) - 3, Y(this.points[i].atl) - 3, 6, 6);
      }
    }
    // 端点高亮
    for (let k = 0; k < 3; k++) {
      const v: number = k === 0 ? this.points[n - 1].ctl : (k === 1 ? this.points[n - 1].atl : this.points[n - 1].tsb);
      ctx.fillStyle = cols[k];
      ctx.fillRect(X(n - 1) - 4, Y(v) - 4, 8, 8);
    }
  }

  build() {
    Canvas(this.ctx)
      .width('100%')
      .height(this.chartHeight)
      .onReady(() => { this.draw(); })
  }
}

export interface PieSlice {
  label: string;
  value: number;
  color: string;
  pct: number;
}

/** 各运动负荷构成饼图（按 TSS 占比） */
@Component
export struct LdPieCanvas {
  @Prop slices: Array<PieSlice> = [];
  @Prop chartHeight: number = 180;
  private settings: RenderingContextSettings = new RenderingContextSettings(true);
  private ctx: CanvasRenderingContext2D = new CanvasRenderingContext2D(this.settings);

  aboutToReuse(params: Record<string, Object>): void {
    const v: Object | undefined = params['slices'];
    if (v !== undefined && Array.isArray(v)) {
      this.slices = v as Array<PieSlice>;
    }
  }

  private draw(): void {
    const ctx: CanvasRenderingContext2D = this.ctx;
    const w: number = ctx.width;
    const h: number = ctx.height;
    ctx.clearRect(0, 0, w, h);
    const total: number = this.slices.length;
    if (total === 0) {
      return;
    }
    const r: number = Math.min(w * 0.28, h * 0.40);
    const cx: number = w * 0.28;
    const cy: number = h * 0.5;
    let a0: number = -Math.PI / 2;
    for (let i = 0; i < total; i++) {
      const a1: number = a0 + Math.PI * 2 * this.slices[i].pct / 100;
      ctx.beginPath();
      ctx.moveTo(cx, cy);
      ctx.arc(cx, cy, r, a0, a1);
      ctx.lineTo(cx, cy);
      ctx.fillStyle = this.slices[i].color;
      ctx.fill();
      a0 = a1;
    }
    // 中心留白形成环形
    ctx.beginPath();
    ctx.arc(cx, cy, r * 0.52, 0, Math.PI * 2);
    ctx.fillStyle = '#FFFFFF';
    ctx.fill();
    // 右侧图例
    ctx.font = '10px sans-serif';
    ctx.textAlign = 'left';
    for (let i = 0; i < total; i++) {
      const ly: number = 16 + i * 20;
      if (ly > h - 6) {
        break;
      }
      ctx.fillStyle = this.slices[i].color;
      ctx.fillRect(w * 0.52, ly - 8, 9, 9);
      ctx.fillStyle = '#475569';
      ctx.fillText(this.slices[i].label + ' ' + String(Math.round(this.slices[i].pct)) + '%', w * 0.52 + 14, ly);
    }
  }

  build() {
    Canvas(this.ctx)
      .width('100%')
      .height(this.chartHeight)
      .onReady(() => { this.draw(); })
  }
}

/** CTL 与静息心率双轴对照（近 90 天） */
@Component
export struct LdDualCanvas {
  @Prop points: Array<LoadPoint> = [];
  @Prop rhr: Array<number> = [];
  @Prop c: PaletteColors;
  @Prop chartHeight: number = 190;
  private settings: RenderingContextSettings = new RenderingContextSettings(true);
  private ctx: CanvasRenderingContext2D = new CanvasRenderingContext2D(this.settings);

  aboutToReuse(params: Record<string, Object>): void {
    const v: Object | undefined = params['points'];
    if (v !== undefined && Array.isArray(v)) {
      this.points = v as Array<LoadPoint>;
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
    const padL: number = 36;
    const padR: number = 36;
    const padT: number = 12;
    const padB: number = 24;
    const cw: number = w - padL - padR;
    const ch: number = h - padT - padB;
    let cMin: number = Number.MAX_VALUE;
    let cMax: number = -Number.MAX_VALUE;
    let rMin: number = Number.MAX_VALUE;
    let rMax: number = -Number.MAX_VALUE;
    for (let i = 0; i < n; i++) {
      const v: number = this.points[i].ctl;
      if (v < cMin) { cMin = v; }
      if (v > cMax) { cMax = v; }
      if (i < this.rhr.length && this.rhr[i] > 0) {
        const rv: number = this.rhr[i];
        if (rv < rMin) { rMin = rv; }
        if (rv > rMax) { rMax = rv; }
      }
    }
    const cSpan: number = (cMax - cMin) || 1;
    const rSpan: number = (rMax - rMin) || 1;
    const X = (i: number): number => padL + (i / (n - 1)) * cw;
    const YC = (v: number): number => padT + (1 - (v - cMin + cSpan * 0.1) / (cSpan * 1.2)) * ch;
    const YR = (v: number): number => padT + (1 - (v - rMin + rSpan * 0.1) / (rSpan * 1.2)) * ch;
    ctx.font = '10px sans-serif';
    ctx.textAlign = 'left';
    for (let g = 0; g <= 3; g++) {
      const gy: number = padT + ch * g / 3;
      ctx.strokeStyle = '#E2E8F0';
      ctx.lineWidth = 1;
      ctx.beginPath();
      ctx.moveTo(padL, gy);
      ctx.lineTo(w - padR, gy);
      ctx.stroke();
    }
    ctx.fillStyle = '#6366F1';
    ctx.fillText(String(Math.round(cMax)), 2, padT + 8);
    ctx.fillText(String(Math.round(cMin)), 2, padT + ch);
    ctx.fillStyle = '#10B981';
    ctx.textAlign = 'right';
    ctx.fillText(String(Math.round(rMax)), w - 2, padT + 8);
    ctx.fillText(String(Math.round(rMin)), w - 2, padT + ch);
    // CTL 线
    ctx.beginPath();
    for (let i = 0; i < n; i++) {
      if (i === 0) { ctx.moveTo(X(i), YC(this.points[i].ctl)); }
      else { ctx.lineTo(X(i), YC(this.points[i].ctl)); }
    }
    ctx.strokeStyle = '#6366F1';
    ctx.lineWidth = 2;
    ctx.stroke();
    // RHR 线
    ctx.beginPath();
    let started: boolean = false;
    for (let i = 0; i < n && i < this.rhr.length; i++) {
      if (this.rhr[i] <= 0) { continue; }
      if (!started) { ctx.moveTo(X(i), YR(this.rhr[i])); started = true; }
      else { ctx.lineTo(X(i), YR(this.rhr[i])); }
    }
    ctx.strokeStyle = '#10B981';
    ctx.lineWidth = 2;
    ctx.stroke();
    ctx.textAlign = 'center';
    ctx.fillStyle = '#94A3B8';
    const step: number = Math.max(1, Math.ceil(n / 5));
    for (let i = 0; i < n; i++) {
      if (i % step === 0) {
        const dt: string = this.points[i].date;
        ctx.fillText(dt.slice(5, 7) + '/' + dt.slice(8, 10), X(i), h - 6);
      }
    }
  }

  build() {
    Canvas(this.ctx)
      .width('100%')
      .height(this.chartHeight)
      .onReady(() => { this.draw(); })
  }
}
