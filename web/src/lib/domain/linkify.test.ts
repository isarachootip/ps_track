import { describe, expect, it } from 'vitest';
import { extractUniqueLinks, parseTextLinks } from '@/lib/domain/linkify';

describe('parseTextLinks', () => {
  it('returns plain text segment when no links exist', () => {
    expect(parseTextLinks('ไม่มีลิงก์ในข้อความนี้')).toEqual([
      { type: 'text', value: 'ไม่มีลิงก์ในข้อความนี้' },
    ]);
  });

  it('returns empty array for empty string', () => {
    expect(parseTextLinks('')).toEqual([]);
  });

  it('parses standalone https URL', () => {
    expect(parseTextLinks('https://jhousec.online/th')).toEqual([
      {
        type: 'link',
        text: 'https://jhousec.online/th',
        href: 'https://jhousec.online/th',
      },
    ]);
  });

  it('parses http and www URLs mixed with Thai text and newlines', () => {
    const input = 'เว็บหลัก https://jhousec.online/th\nสำรอง www.example.com/docs?q=1 และ http://localhost:3000/app';
    expect(parseTextLinks(input)).toEqual([
      { type: 'text', value: 'เว็บหลัก ' },
      { type: 'link', text: 'https://jhousec.online/th', href: 'https://jhousec.online/th' },
      { type: 'text', value: '\nสำรอง ' },
      { type: 'link', text: 'www.example.com/docs?q=1', href: 'https://www.example.com/docs?q=1' },
      { type: 'text', value: ' และ ' },
      { type: 'link', text: 'http://localhost:3000/app', href: 'http://localhost:3000/app' },
    ]);
  });

  it('strips trailing punctuation while preserving balanced parentheses', () => {
    const input = 'ดูที่ (https://example.com/page_(1)). แล้วตามด้วย https://a.co/x, จบ!';
    expect(parseTextLinks(input)).toEqual([
      { type: 'text', value: 'ดูที่ (' },
      {
        type: 'link',
        text: 'https://example.com/page_(1)',
        href: 'https://example.com/page_(1)',
      },
      { type: 'text', value: '). แล้วตามด้วย ' },
      { type: 'link', text: 'https://a.co/x', href: 'https://a.co/x' },
      { type: 'text', value: ', จบ!' },
    ]);
  });

  it('ignores unsafe schemes and email addresses', () => {
    const input = 'javascript:alert(1) data:text/html,hi contact@jhousec.online';
    expect(parseTextLinks(input)).toEqual([{ type: 'text', value: input }]);
  });
});

describe('extractUniqueLinks', () => {
  it('deduplicates links by normalized href while keeping order', () => {
    const input =
      'https://jhousec.online/th และ https://jhousec.online/th และ www.example.com';
    expect(extractUniqueLinks(input)).toEqual([
      { text: 'https://jhousec.online/th', href: 'https://jhousec.online/th' },
      { text: 'www.example.com', href: 'https://www.example.com' },
    ]);
  });
});
