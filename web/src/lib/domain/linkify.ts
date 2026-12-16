export interface TextSegment {
  readonly type: 'text';
  readonly value: string;
}

export interface LinkSegment {
  readonly type: 'link';
  readonly text: string;
  readonly href: string;
}

export type ParsedSegment = TextSegment | LinkSegment;

export interface ExtractedLink {
  readonly text: string;
  readonly href: string;
}

const URL_CANDIDATE_REGEX =
  /(?:https?:\/\/|(?<![a-zA-Z0-9@._-])www\.)[^\s<>"{}|\\^`]+/gi;

const TRAILING_PUNCTUATION = /[.,;:!?'"”’\]}]$/;

function trimTrailingPunctuation(raw: string): string {
  let result = raw;
  while (result.length > 0) {
    if (TRAILING_PUNCTUATION.test(result)) {
      result = result.slice(0, -1);
      continue;
    }
    if (result.endsWith(')')) {
      const opens = (result.match(/\(/g) ?? []).length;
      const closes = (result.match(/\)/g) ?? []).length;
      if (closes > opens) {
        result = result.slice(0, -1);
        continue;
      }
    }
    break;
  }
  return result;
}

function toSafeHttpHref(candidate: string): string | null {
  const normalized = /^https?:\/\//i.test(candidate) ? candidate : `https://${candidate}`;
  try {
    const parsed = new URL(normalized);
    if (parsed.protocol !== 'http:' && parsed.protocol !== 'https:') {
      return null;
    }
    if (!parsed.hostname || (!parsed.hostname.includes('.') && parsed.hostname !== 'localhost')) {
      return null;
    }
    return normalized;
  } catch {
    return null;
  }
}

function appendTextSegment(segments: ParsedSegment[], value: string): void {
  if (!value) return;
  const last = segments[segments.length - 1];
  if (last && last.type === 'text') {
    segments[segments.length - 1] = { type: 'text', value: last.value + value };
  } else {
    segments.push({ type: 'text', value });
  }
}

export function parseTextLinks(input: string): ParsedSegment[] {
  if (!input) return [];

  const segments: ParsedSegment[] = [];
  let cursor = 0;

  for (const match of input.matchAll(URL_CANDIDATE_REGEX)) {
    const start = match.index ?? 0;
    const raw = match[0];

    if (start > cursor) {
      appendTextSegment(segments, input.slice(cursor, start));
    }

    const trimmed = trimTrailingPunctuation(raw);
    const trailing = raw.slice(trimmed.length);
    const href = trimmed ? toSafeHttpHref(trimmed) : null;

    if (href) {
      segments.push({ type: 'link', text: trimmed, href });
      appendTextSegment(segments, trailing);
    } else {
      appendTextSegment(segments, raw);
    }

    cursor = start + raw.length;
  }

  if (cursor < input.length) {
    appendTextSegment(segments, input.slice(cursor));
  }

  return segments;
}

export function extractUniqueLinks(input: string): ExtractedLink[] {
  const seen = new Set<string>();
  const links: ExtractedLink[] = [];

  for (const segment of parseTextLinks(input)) {
    if (segment.type !== 'link') continue;
    const key = segment.href.toLowerCase();
    if (seen.has(key)) continue;
    seen.add(key);
    links.push({ text: segment.text, href: segment.href });
  }

  return links;
}
