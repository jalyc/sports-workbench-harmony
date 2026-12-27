/**
 * ArkTS 严格类型下安全访问动态 JSON 的工具集。
 * 不使用 any / unknown，所有后端返回均按 Record<string, Object> 逐层取值。
 */
export type JsonObj = Record<string, Object>;

export function asObj(v: Object | undefined): JsonObj {
  if (v !== undefined && v !== null && typeof v === 'object' && !Array.isArray(v)) {
    return v as JsonObj;
  }
  return {} as JsonObj;
}

export function parseObj(text: string): JsonObj {
  try {
    return asObj(JSON.parse(text) as Object);
  } catch (e) {
    return {} as JsonObj;
  }
}

export function parseArr(text: string): Array<JsonObj> {
  try {
    const v: Object = JSON.parse(text) as Object;
    if (Array.isArray(v)) {
      return objArr(v);
    }
  } catch (e) {
  }
  return [];
}

export function objArr(v: Object | undefined): Array<JsonObj> {
  if (v !== undefined && Array.isArray(v)) {
    const out: Array<JsonObj> = [];
    for (let i = 0; i < v.length; i++) {
      out.push(asObj(v[i]));
    }
    return out;
  }
  return [];
}

export function getStr(o: JsonObj, key: string, fallback: string = ''): string {
  const v: Object | undefined = o[key];
  if (v === undefined || v === null) {
    return fallback;
  }
  if (typeof v === 'string') {
    return v as string;
  }
  if (typeof v === 'number' || typeof v === 'boolean') {
    return String(v);
  }
  return fallback;
}

export function getNum(o: JsonObj, key: string, fallback: number = 0): number {
  const v: Object | undefined = o[key];
  if (v === undefined || v === null) {
    return fallback;
  }
  if (typeof v === 'number') {
    const n: number = v as number;
    return Number.isFinite(n) ? n : fallback;
  }
  if (typeof v === 'string') {
    const n: number = Number(v as string);
    return Number.isFinite(n) ? n : fallback;
  }
  return fallback;
}

export function getBool(o: JsonObj, key: string, fallback: boolean = false): boolean {
  const v: Object | undefined = o[key];
  if (v === undefined || v === null) {
    return fallback;
  }
  if (typeof v === 'boolean') {
    return v as boolean;
  }
  if (typeof v === 'number') {
    return (v as number) !== 0;
  }
  if (typeof v === 'string') {
    return (v as string) === 'true' || (v as string) === '1';
  }
  return fallback;
}

export function hasKey(o: JsonObj, key: string): boolean {
  return Object.prototype.hasOwnProperty.call(o, key);
}

export function getObj(o: JsonObj, key: string): JsonObj {
  return asObj(o[key]);
}

export function getArr(o: JsonObj, key: string): Array<JsonObj> {
  return objArr(o[key]);
}

export function getStrArr(o: JsonObj, key: string): Array<string> {
  const v: Object | undefined = o[key];
  const out: Array<string> = [];
  if (v !== undefined && Array.isArray(v)) {
    for (let i = 0; i < v.length; i++) {
      const item: Object = v[i];
      if (typeof item === 'string') {
        out.push(item as string);
      }
    }
  }
  return out;
}

export function keysOf(o: JsonObj): Array<string> {
  return Object.keys(o);
}

export function mergeObj(base: JsonObj, patch: JsonObj): JsonObj {
  const out: JsonObj = {} as JsonObj;
  for (const k of Object.keys(base)) {
    out[k] = base[k];
  }
  for (const k of Object.keys(patch)) {
    out[k] = patch[k];
  }
  return out;
}
