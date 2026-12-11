export interface NoteColorSwatch {
  readonly index: number;
  readonly name: string;
  readonly bg: string;
  readonly border: string;
  readonly swatch: string;
  readonly accent: string;
}

export const NOTE_COLORS: readonly NoteColorSwatch[] = [
  {
    index: 0,
    name: 'เหลืองครีม',
    bg: '#FFF6CC',
    border: '#F2D675',
    swatch: '#FDE047',
    accent: '#D97706',
  },
  {
    index: 1,
    name: 'ชมพูบลัช',
    bg: '#FFE4EC',
    border: '#F7B2C8',
    swatch: '#F472B6',
    accent: '#DB2777',
  },
  {
    index: 2,
    name: 'ฟ้าสกาย',
    bg: '#E0F2FE',
    border: '#93D5FB',
    swatch: '#38BDF8',
    accent: '#0284C7',
  },
  {
    index: 3,
    name: 'เขียวมิ้นต์',
    bg: '#DCFCE7',
    border: '#86EFAC',
    swatch: '#34D399',
    accent: '#059669',
  },
  {
    index: 4,
    name: 'ม่วงลาเวนเดอร์',
    bg: '#EDE9FE',
    border: '#C4B5FD',
    swatch: '#A78BFA',
    accent: '#7C3AED',
  },
  {
    index: 5,
    name: 'ส้มพีช',
    bg: '#FFEDD5',
    border: '#FDBA74',
    swatch: '#FB923C',
    accent: '#EA580C',
  },
] as const;

export function getNoteColor(index: number): NoteColorSwatch {
  const safe = index >= 0 && index < NOTE_COLORS.length ? index : 0;
  return NOTE_COLORS[safe]!;
}
