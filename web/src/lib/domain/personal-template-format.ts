import type { WirePersonalTemplate } from '@/lib/domain/personal-template-schemas';

export function stepQuantity(current: number, delta: number): number {
  const safeCurrent = Number.isFinite(current) ? current : 0;
  const safeDelta = Number.isFinite(delta) ? delta : 0;
  const next = Math.max(0, safeCurrent + safeDelta);
  return Math.round(next * 1000) / 1000;
}

export function formatQuantity(value: number): string {
  const rounded = Math.round(Math.max(0, value) * 1000) / 1000;
  if (Number.isInteger(rounded)) {
    return String(rounded);
  }
  return String(rounded);
}

function formatThaiNumericDate(date: Date): string {
  const dd = String(date.getDate()).padStart(2, '0');
  const mm = String(date.getMonth() + 1).padStart(2, '0');
  const yyyy = date.getFullYear();
  return `${dd}/${mm}/${yyyy}`;
}

export function formatTemplateOrderText(
  template: WirePersonalTemplate,
  quantities: Readonly<Record<string, number>>,
  now: Date = new Date(),
): string | null {
  const lines: string[] = [];

  for (const item of template.items) {
    const qty = quantities[item.id] ?? item.defaultQty;
    if (!Number.isFinite(qty) || qty <= 0) continue;
    lines.push(`- ${item.name} ${formatQuantity(qty)} ${item.unit}`);
  }

  if (lines.length === 0) {
    return null;
  }

  const header = `${template.name} (${template.code}) - ${formatThaiNumericDate(now)}`;
  return [header, ...lines].join('\n');
}
