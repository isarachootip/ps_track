import type { ManualOrderItem } from '@/lib/domain/personal-template-format';

const DRAFT_KEY_PREFIX = 'ps_track_personal_draft_v1:';
const MANUAL_KEY_PREFIX = 'ps_track_personal_manual_v1:';

export function loadPersonalDraft(templateId: string): Record<string, number> {
  if (typeof window === 'undefined') return {};
  try {
    const raw = window.localStorage.getItem(`${DRAFT_KEY_PREFIX}${templateId}`);
    if (!raw) return {};
    const parsed = JSON.parse(raw) as Record<string, unknown>;
    const result: Record<string, number> = {};
    for (const [k, v] of Object.entries(parsed)) {
      if (typeof v === 'number' && Number.isFinite(v) && v >= 0) {
        result[k] = v;
      }
    }
    return result;
  } catch {
    return {};
  }
}

export function savePersonalDraft(
  templateId: string,
  draft: Record<string, number>,
): void {
  if (typeof window === 'undefined') return;
  try {
    if (Object.keys(draft).length === 0) {
      window.localStorage.removeItem(`${DRAFT_KEY_PREFIX}${templateId}`);
    } else {
      window.localStorage.setItem(
        `${DRAFT_KEY_PREFIX}${templateId}`,
        JSON.stringify(draft),
      );
    }
  } catch {
    // Ignore storage quota errors.
  }
}

export function loadManualOrderItems(templateId: string): ManualOrderItem[] {
  if (typeof window === 'undefined') return [];
  try {
    const raw = window.localStorage.getItem(`${MANUAL_KEY_PREFIX}${templateId}`);
    if (!raw) return [];
    const parsed = JSON.parse(raw) as unknown;
    if (!Array.isArray(parsed)) return [];
    const items: ManualOrderItem[] = [];
    for (const entry of parsed) {
      if (typeof entry !== 'object' || entry === null) continue;
      const obj = entry as Record<string, unknown>;
      if (
        typeof obj.id === 'string' &&
        obj.id.length > 0 &&
        typeof obj.name === 'string' &&
        obj.name.trim().length > 0 &&
        typeof obj.quantity === 'number' &&
        Number.isFinite(obj.quantity) &&
        obj.quantity >= 0
      ) {
        items.push({
          id: obj.id,
          name: obj.name.trim(),
          quantity: obj.quantity,
          unit: typeof obj.unit === 'string' ? obj.unit.trim() : '',
        });
      }
    }
    return items;
  } catch {
    return [];
  }
}

export function saveManualOrderItems(
  templateId: string,
  items: readonly ManualOrderItem[],
): void {
  if (typeof window === 'undefined') return;
  try {
    if (items.length === 0) {
      window.localStorage.removeItem(`${MANUAL_KEY_PREFIX}${templateId}`);
    } else {
      window.localStorage.setItem(
        `${MANUAL_KEY_PREFIX}${templateId}`,
        JSON.stringify(items),
      );
    }
  } catch {
    // Ignore storage quota errors.
  }
}
