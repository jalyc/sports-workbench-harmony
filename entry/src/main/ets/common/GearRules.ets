import { JsonObj, getStr, getStrArr } from './JsonUtil';

/**
 * 装备排序与「全部视图」规则（与网页端 server.py 清洗 + index.html allViewGear / gearActiveRuleLabel 同口径）。
 * 后端 GET /api/gear 已按 gear_rank 排好序；scope=all 时前端改按 gear_all_order 排序并显示纯数字序号；
 * scope=某运动类型时按装备 sports 标签过滤（通用装备始终纳入），沿用 gear_rank 顺序并保留冠军徽章。
 */
export interface GearViewResult {
  items: Array<JsonObj>;
  plainRank: boolean;
}

export function normGearSport(t: string): string {
  return (t === 'VirtualRun' || t === 'TrailRun') ? 'Run' : t;
}

/** 排序规则统一显示名（后台下拉与总览「我的装备」副标题共用） */
export function gearRuleLabel(key: string): string {
  if (key === 'purchased_desc' || key === 'latest') {
    return '最新购买';
  }
  if (key === 'purchased_asc') {
    return '最早购买';
  }
  if (key === 'last_used_desc') {
    return '最近使用';
  }
  if (key === 'speed') {
    return '平均速度最快';
  }
  if (key === 'km') {
    return '累计里程最长';
  }
  if (key === 'sessions') {
    return '使用次数最多';
  }
  if (key === 'races') {
    return '赛事次数最多';
  }
  return '综合成绩最优';
}

/** 当前视图实际生效的排序规则文案：全部运动+scope=all 看 gear_all_order，其余看 gear_rank */
export function gearActiveRuleLabel(ui: JsonObj, sportKey: string): string {
  const scope: string = getStr(ui, 'gear_all_scope', 'all');
  const useAll: boolean = sportKey === 'ALL' && (scope.length === 0 || scope === 'all');
  const key: string = useAll ? getStr(ui, 'gear_all_order', 'purchased_desc') : getStr(ui, 'gear_rank', 'pb');
  return gearRuleLabel(key);
}

/** 「全部」视图装备规则：scope=all 按 gear_all_order 排序（纯数字序号）；否则按运动类型过滤（保留名次徽章） */
export function allViewGear(list: Array<JsonObj>, ui: JsonObj): GearViewResult {
  let scope: string = getStr(ui, 'gear_all_scope', 'all');
  if (scope.length === 0) {
    scope = 'all';
  }
  let order: string = getStr(ui, 'gear_all_order', 'purchased_desc');
  if (order.length === 0) {
    order = 'purchased_desc';
  }
  if (scope !== 'all') {
    const k: string = normGearSport(scope);
    const items: Array<JsonObj> = list.filter((g: JsonObj) => {
      const s: Array<string> = getStrArr(g, 'sports');
      if (s.length === 0) {
        return true;
      }
      return s.indexOf(scope) >= 0 || s.indexOf(k) >= 0;
    });
    const res: GearViewResult = { items: items, plainRank: false };
    return res;
  }
  const items: Array<JsonObj> = list.slice();
  if (order === 'purchased_asc') {
    items.sort((a: JsonObj, b: JsonObj) => getStr(a, 'purchased').localeCompare(getStr(b, 'purchased')));
  } else if (order === 'last_used_desc') {
    items.sort((a: JsonObj, b: JsonObj) => getStr(b, 'last_used').localeCompare(getStr(a, 'last_used')));
  } else {
    items.sort((a: JsonObj, b: JsonObj) => getStr(b, 'purchased').localeCompare(getStr(a, 'purchased')));
  }
  const res: GearViewResult = { items: items, plainRank: true };
  return res;
}

/** 具体运动类型视图：只列鞋类（原口径）+ sports 匹配（通用装备纳入），沿用 gear_rank 顺序 */
export function sportViewGear(list: Array<JsonObj>, sportKey: string): GearViewResult {
  const k: string = normGearSport(sportKey);
  const items: Array<JsonObj> = list.filter((g: JsonObj) => {
    const t: string = getStr(g, 'type');
    if (t.length > 0 && t.toLowerCase().indexOf('shoe') < 0) {
      return false;
    }
    const s: Array<string> = getStrArr(g, 'sports');
    if (s.length === 0) {
      return true;
    }
    return s.indexOf(sportKey) >= 0 || s.indexOf(k) >= 0;
  });
  const res: GearViewResult = { items: items, plainRank: false };
  return res;
}
