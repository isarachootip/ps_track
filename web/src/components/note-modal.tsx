'use client';

import { useState, type FormEvent } from 'react';
import { X } from 'lucide-react';
import { apiFetch, ClientApiError } from '@/lib/client-api';
import { NOTE_COLORS } from '@/lib/domain/note-colors';
import type { WireNote } from '@/lib/domain/sync-schemas';
import { DetectedLinksBar } from '@/components/linkified-text';

interface NoteModalProps {
  note: WireNote | null;
  onClose: () => void;
  onSaved: () => Promise<void>;
}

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
    <div className="fixed inset-0 z-50 flex items-center justify-center bg-slate-900/40 p-4">
      <div className="w-full max-w-lg rounded-2xl bg-white p-6 shadow-xl">
        <div className="mb-4 flex items-center justify-between">
          <h2 className="text-lg font-bold text-slate-900">
            {note ? 'แก้ไขโน้ต' : 'สร้างโน้ตใหม่'}
          </h2>
          <button type="button" onClick={onClose} className="text-slate-400 hover:text-slate-600">
            <X className="h-5 w-5" />
          </button>
        </div>

        {error && (
          <div className="mb-3 rounded-lg bg-red-50 px-3 py-2 text-sm text-red-700">{error}</div>
        )}

        <form onSubmit={handleSubmit} className="space-y-4">
          <input
            placeholder="หัวข้อโน้ต"
            value={title}
            onChange={(e) => setTitle(e.target.value)}
            className="w-full rounded-xl border border-slate-300 px-3 py-2 text-sm font-semibold focus:border-sky-500 focus:outline-none"
          />
          <textarea
            rows={5}
            placeholder="พิมพ์รายละเอียด..."
            value={content}
            onChange={(e) => setContent(e.target.value)}
            className="w-full rounded-xl border border-slate-300 px-3 py-2 text-sm focus:border-sky-500 focus:outline-none"
          />
          <DetectedLinksBar text={content} />

          <div className="flex flex-wrap items-center justify-between gap-3">
            <div className="flex items-center gap-2">
              {NOTE_COLORS.map((c) => (
                <button
                  key={c.index}
                  type="button"
                  title={c.name}
                  onClick={() => setColorIndex(c.index)}
                  style={{ backgroundColor: c.swatch }}
                  className={`h-7 w-7 rounded-full border-2 transition ${
                    colorIndex === c.index ? 'scale-110 border-slate-900' : 'border-transparent'
                  }`}
                />
              ))}
            </div>

            <label className="inline-flex items-center gap-2 text-xs font-medium text-slate-700">
              <input
                type="checkbox"
                checked={isPinned}
                onChange={(e) => setIsPinned(e.target.checked)}
                className="h-4 w-4 rounded border-slate-300"
              />
              ปักหมุดไว้ด้านบน
            </label>
          </div>

          <div className="flex justify-end gap-2 pt-2">
            <button
              type="button"
              onClick={onClose}
              className="rounded-xl border border-slate-200 px-4 py-2 text-sm text-slate-600 hover:bg-slate-50"
            >
              ยกเลิก
            </button>
            <button
              type="submit"
              disabled={saving}
              className="rounded-xl bg-sky-600 px-5 py-2 text-sm font-semibold text-white hover:bg-sky-700 disabled:opacity-60"
            >
              {saving ? 'กำลังบันทึก...' : 'บันทึก'}
            </button>
          </div>
        </form>
      </div>
    </div>
  );
}
