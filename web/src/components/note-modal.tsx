'use client';

import { useState, type FormEvent } from 'react';
import { apiFetch, ClientApiError } from '@/lib/client-api';
import { NOTE_COLORS } from '@/lib/domain/note-colors';
import type { WireNote } from '@/lib/domain/sync-schemas';
import { DetectedLinksBar } from '@/components/linkified-text';
import { ModalSheet } from '@/components/modal-sheet';

interface NoteModalProps {
  note: WireNote | null;
  onClose: () => void;
  onSaved: () => Promise<void>;
}

const INPUT_CLASS =
  'w-full rounded-xl border border-slate-300 bg-white px-3.5 py-2.5 text-base sm:text-sm focus:border-sky-500 focus:outline-none';

export function NoteModal({ note, onClose, onSaved }: NoteModalProps) {
  const [title, setTitle] = useState(note?.title ?? '');
  const [content, setContent] = useState(note?.content ?? '');
  const [colorIndex, setColorIndex] = useState(note?.colorIndex ?? 0);
  const [isPinned, setIsPinned] = useState(note?.isPinned ?? false);
  const [saving, setSaving] = useState(false);
  const [error, setError] = useState<string | null>(null);

  async function handleSubmit(e: FormEvent) {
    e.preventDefault();
    setSaving(true);
    setError(null);
    try {
      const payload = { title, content, colorIndex, isPinned };
      if (note) {
        await apiFetch(`/api/notes/${note.id}`, {
          method: 'PATCH',
          body: JSON.stringify(payload),
        });
      } else {
        await apiFetch('/api/notes', {
          method: 'POST',
          body: JSON.stringify(payload),
        });
      }
      await onSaved();
      onClose();
    } catch (err) {
      setError(err instanceof ClientApiError ? err.message : 'บันทึกโน้ตไม่สำเร็จ');
    } finally {
      setSaving(false);
    }
  }

  return (
    <ModalSheet title={note ? 'แก้ไขโน้ต' : 'สร้างโน้ตใหม่'} onClose={onClose}>
      {error && (
        <div className="mb-3 rounded-xl bg-red-50 px-3.5 py-2.5 text-sm text-red-700">{error}</div>
      )}

      <form onSubmit={handleSubmit} className="space-y-4">
        <input
          placeholder="หัวข้อโน้ต"
          value={title}
          onChange={(e) => setTitle(e.target.value)}
          className={`${INPUT_CLASS} font-semibold`}
        />
        <textarea
          rows={5}
          placeholder="พิมพ์รายละเอียด..."
          value={content}
          onChange={(e) => setContent(e.target.value)}
          className={INPUT_CLASS}
        />
        <DetectedLinksBar text={content} />

        <div className="flex flex-wrap items-center justify-between gap-3">
          <div className="flex items-center gap-2.5">
            {NOTE_COLORS.map((c) => (
              <button
                key={c.index}
                type="button"
                title={c.name}
                aria-label={`สีโน้ต ${c.name}`}
                onClick={() => setColorIndex(c.index)}
                style={{ backgroundColor: c.swatch }}
                className={`h-8 w-8 rounded-full border-2 transition ${
                  colorIndex === c.index ? 'scale-110 border-slate-900' : 'border-transparent'
                }`}
              />
            ))}
          </div>

          <label className="inline-flex min-h-10 cursor-pointer items-center gap-2 text-sm font-medium text-slate-700 sm:text-xs">
            <input
              type="checkbox"
              checked={isPinned}
              onChange={(e) => setIsPinned(e.target.checked)}
              className="h-4.5 w-4.5 rounded border-slate-300"
            />
            ปักหมุดไว้ด้านบน
          </label>
        </div>

        <div className="flex flex-col-reverse gap-2 pt-2 sm:flex-row sm:justify-end">
          <button
            type="button"
            onClick={onClose}
            className="min-h-11 rounded-xl border border-slate-200 px-4 py-2.5 text-sm font-medium text-slate-600 hover:bg-slate-50"
          >
            ยกเลิก
          </button>
          <button
            type="submit"
            disabled={saving}
            className="min-h-11 rounded-xl bg-sky-600 px-5 py-2.5 text-sm font-semibold text-white hover:bg-sky-700 disabled:opacity-60"
          >
            {saving ? 'กำลังบันทึก...' : 'บันทึก'}
          </button>
        </div>
      </form>
    </ModalSheet>
  );
}
