/** 与网页端一致的时间、配速、距离、数值格式化口径 */
export function fmtNum(n: number, digits: number = 0): string {
  if (!Number.isFinite(n)) {
    return '--';
  }
  return n.toFixed(digits);
}

export function fmtKm(km: number, digits: number = 2): string {
  if (!Number.isFinite(km) || km <= 0) {
    return '0.00';
  }
  return km.toFixed(digits);
}

/** 秒数 → 带秒的时钟格式 H:MM:SS / MM:SS（第 242 章口径） */
export function fmtDurClock(sec: number): string {
  if (!Number.isFinite(sec) || sec <= 0) {
    return '0:00:00';
  }
  const s: number = Math.floor(sec);
  const h: number = Math.floor(s / 3600);
  const m: number = Math.floor((s % 3600) / 60);
  const ss: number = s % 60;
  const ssStr: string = ss < 10 ? '0' + String(ss) : String(ss);
  if (h > 0) {
    const mStr: string = m < 10 ? '0' + String(m) : String(m);
    return String(h) + ':' + mStr + ':' + ssStr;
  }
  return String(m) + ':' + ssStr;
}

export function fmtDurHm(sec: number): string {
  if (!Number.isFinite(sec) || sec <= 0) {
    return '0h0m';
  }
  const m: number = Math.floor(sec / 60);
  return String(Math.floor(m / 60)) + 'h' + String(m % 60) + 'm';
}

/** 每公里秒数 → M'SS" */
export function fmtPace(paceSec: number): string {
  if (!Number.isFinite(paceSec) || paceSec <= 0 || paceSec > 3600) {
    return '--';
  }
  const m: number = Math.floor(paceSec / 60);
  const s: number = Math.round(paceSec % 60);
  if (s === 60) {
    return String(m + 1) + "'00\"";
  }
  return String(m) + "'" + (s < 10 ? '0' + String(s) : String(s)) + '"';
}

/** 每公里秒数 →  km/h */
export function fmtSpeed(paceSec: number): string {
  if (!Number.isFinite(paceSec) || paceSec <= 0) {
    return '--';
  }
  return (3600 / paceSec).toFixed(1);
}

export function fmtDateCn(iso: string): string {
  if (iso.length < 10) {
    return iso;
  }
  return iso.slice(0, 4) + '-' + iso.slice(5, 7) + '-' + iso.slice(8, 10);
}

export function fmtDateShort(iso: string): string {
  if (iso.length < 10) {
    return iso;
  }
  return iso.slice(5, 7) + '/' + iso.slice(8, 10);
}

/** 跨年坐标轴标签（第 260 章口径） */
export function xAxisLabel(iso: string, crossYear: boolean): string {
  if (iso.length < 10) {
    return iso;
  }
  if (crossYear) {
    return iso.slice(2, 4) + '/' + iso.slice(5, 7) + '-' + iso.slice(8, 10);
  }
  return iso.slice(5, 7) + '-' + iso.slice(8, 10);
}

/** 自然日过滤（第 259 章口径：按日期而非条数） */
export function filterRecentDays<T>(arr: Array<T>, days: number, dateKey: (item: T) => string): Array<T> {
  if (arr.length === 0) {
    return [];
  }
  let maxDate: string = '';
  for (let i = 0; i < arr.length; i++) {
    const d: string = dateKey(arr[i]);
    if (d > maxDate) {
      maxDate = d;
    }
  }
  if (maxDate.length < 10 || days <= 0) {
    return arr.slice();
  }
  const startMs: number = Date.parse(maxDate + 'T00:00:00Z') - (days - 1) * 86400000;
  const out: Array<T> = [];
  for (let i = 0; i < arr.length; i++) {
    const d: string = dateKey(arr[i]);
    if (d.length >= 10) {
      const ms: number = Date.parse(d + 'T00:00:00Z');
      if (ms >= startMs && ms <= Date.parse(maxDate + 'T00:00:00Z')) {
        out.push(arr[i]);
      }
    }
  }
  return out;
}

export function todayIso(): string {
  const d: Date = new Date();
  const y: number = d.getFullYear();
  const m: number = d.getMonth() + 1;
  const day: number = d.getDate();
  return String(y) + '-' + (m < 10 ? '0' + String(m) : String(m)) + '-' + (day < 10 ? '0' + String(day) : String(day));
}
