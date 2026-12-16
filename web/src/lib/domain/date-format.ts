export function getLocalIsoDate(date: Date = new Date()): string {
  const year = date.getFullYear().toString().padStart(4, '0');
  const month = (date.getMonth() + 1).toString().padStart(2, '0');
  const day = date.getDate().toString().padStart(2, '0');
  return `${year}-${month}-${day}`;
}

export function minutesToTimeInput(minutes: number | null | undefined): string {
  if (minutes == null || !Number.isFinite(minutes) || minutes < 0) {
    return '';
  }
  const hh = Math.floor(minutes / 60)
    .toString()
    .padStart(2, '0');
  const mm = Math.floor(minutes % 60)
    .toString()
    .padStart(2, '0');
  return `${hh}:${mm}`;
}

export function timeInputToMinutes(value: string): number | null {
  if (!value) return null;
  const parts = value.split(':');
  if (parts.length !== 2) return null;
  const hours = Number(parts[0]);
  const minutes = Number(parts[1]);
  if (
    !Number.isInteger(hours) ||
    !Number.isInteger(minutes) ||
    hours < 0 ||
    hours > 23 ||
    minutes < 0 ||
    minutes > 59
  ) {
    return null;
  }
  return hours * 60 + minutes;
}

export function formatMinutesLabel(minutes: number | null | undefined): string {
  if (minutes == null) return 'ตลอดวัน';
  return minutesToTimeInput(minutes) || 'ตลอดวัน';
}

export function formatTimeRange(
  startMinutes: number | null | undefined,
  endMinutes: number | null | undefined,
): string | null {
  if (startMinutes == null) return null;
  const start = minutesToTimeInput(startMinutes);
  if (!start) return null;
  if (endMinutes == null) return start;
  const end = minutesToTimeInput(endMinutes);
  return end ? `${start} - ${end}` : start;
}
