import type { WirePersonalTemplate } from '@/lib/domain/personal-template-schemas';

export interface ManualOrderItem {
  id: string;
  name: string;
  quantity: number;
  unit: string;
}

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

function formatOrderLine(name: string, qty: number, unit: string): string {
  const trimmedName = name.trim();
  const trimmedUnit = unit.trim();
  const qtyLabel = formatQuantity(qty);
  return trimmedUnit
    ? `- ${trimmedName} ${qtyLabel} ${trimmedUnit}`
    : `- ${trimmedName} ${qtyLabel}`;
}

export function formatTemplateOrderText(
  template: WirePersonalTemplate,
  quantities: Readonly<Record<string, number>>,
  now: Date = new Date(),
  manualItems: readonly ManualOrderItem[] = [],
): string | null {
  const lines: string[] = [];

  for (const item of template.items) {
    const qty = quantities[item.id] ?? item.defaultQty;
    if (!Number.isFinite(qty) || qty <= 0) continue;
    lines.push(formatOrderLine(item.name, qty, item.unit));
  }

  for (const item of manualItems) {
    const trimmedName = item.name.trim();
    if (!trimmedName || !Number.isFinite(item.quantity) || item.quantity <= 0) continue;
    lines.push(formatOrderLine(trimmedName, item.quantity, item.unit));
  }

  if (lines.length === 0) {
    return null;
  }

  const header = `${template.name} (${template.code}) - ${formatThaiNumericDate(now)}`;
  return [header, ...lines].join('\n');
}
