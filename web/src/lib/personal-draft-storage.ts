const DRAFT_KEY_PREFIX = 'ps_track_personal_draft_v1:';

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
