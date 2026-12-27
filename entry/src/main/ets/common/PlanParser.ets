/** 训练计划描述解析：与网页端 parsePlanDesc 对齐（三段式 + 非三段式兜底） */
export interface PlanSection {
  title: string;
  body: string;
}

export function parsePlanDesc(desc: string): Array<PlanSection> {
  const out: Array<PlanSection> = [];
  const lines: Array<string> = desc.split('\n');
  let cur: PlanSection | undefined = undefined;
  for (let i = 0; i < lines.length; i++) {
    const raw: string = lines[i].trim();
    if (raw.length === 0 || raw.startsWith('训练详情：')) {
      continue;
    }
    if (raw.startsWith('【') && raw.indexOf('】') > 0) {
      const end: number = raw.indexOf('】');
      const title: string = raw.slice(1, end);
      const body: string = raw.slice(end + 1).trim();
      cur = { title: title, body: body };
      out.push(cur);
    } else if (cur !== undefined) {
      cur.body = cur.body.length > 0 ? (cur.body + '\n' + raw) : raw;
    } else {
      // 非三段式兜底：箭头链拆动作，建议/提示/注意归 Sig
      const sigRe: RegExp = new RegExp('^(建议|提示|注意|重点|Sig)');
      if (sigRe.test(raw)) {
        out.push({ title: 'Sig建议', body: raw.replace(new RegExp('^(建议|提示|注意|重点)[：:]\\s*'), '') });
      } else if (raw.indexOf('→') >= 0) {
        out.push({ title: '训练内容', body: raw });
      } else {
        out.push({ title: '训练内容', body: raw });
      }
    }
  }
  if (out.length === 0) {
    out.push({ title: '训练内容', body: desc.trim().length > 0 ? desc.trim() : '暂无训练详情' });
  }
  return out;
}
