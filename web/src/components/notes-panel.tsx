'use client';

import { useState } from 'react';
import { Pin, Plus, Trash2, Pencil } from 'lucide-react';
import { apiFetch } from '@/lib/client-api';
import { getNoteColor } from '@/lib/domain/note-colors';
import type { WireNote } from '@/lib/domain/sync-schemas';
import { NoteModal } from '@/components/note-modal';
import { LinkifiedText } from '@/components/linkified-text';

interface NotesPanelProps {
  notes: WireNote[];
  onChanged: () => Promise<void>;
}

export function NotesPanel({ notes, onChanged }: NotesPanelProps) {
  const [editing, setEditing] = useState<WireNote | null | undefined>(undefined);

  async function togglePin(note: WireNote) {
    await apiFetch(`/api/notes/${note.id}`, {
      method: 'PATCH',
      body: JSON.stringify({ isPinned: !note.isPinned }),
    });
    await onChanged();
  }

  async function removeNote(id: string) {
    await apiFetch(`/api/notes/${id}`, { method: 'DELETE' });
    await onChanged();
  }

  return (
    <section className="space-y-4">
      <div className="flex items-center justify-between">
        <h2 className="text-base font-bold text-slate-900">โน้ตด่วน ({notes.length})</h2>
        <button
          type="button"
          onClick={() => setEditing(null)}
          className="hidden items-center gap-1.5 rounded-xl bg-sky-600 px-4 py-2 text-sm font-semibold text-white hover:bg-sky-700 md:inline-flex"
        >
          <Plus className="h-4 w-4" />
          สร้างโน้ต
        </button>
      </div>

      {notes.length === 0 ? (
        <div className="rounded-2xl border border-dashed border-slate-300 bg-white p-10 text-center text-sm text-slate-500">
          ยังไม่มีโน้ต เริ่มสร้างโน้ตแรกของคุณได้เลย
        </div>
      ) : (
        <div className="grid gap-3 sm:grid-cols-2 sm:gap-4 lg:grid-cols-3">
          {notes.map((note) => {
            const palette = getNoteColor(note.colorIndex);
            return (
              <article
                key={note.id}
                style={{ backgroundColor: palette.bg, borderColor: palette.border }}
                className="flex flex-col rounded-2xl border p-4 shadow-2xs"
              >
                <div className="mb-2 flex items-start justify-between gap-2">
                  <h3 className="pt-1 font-bold text-slate-900">
                    {note.title || '(ไม่มีหัวข้อ)'}
                  </h3>
                  <div className="-mr-1.5 flex shrink-0 items-center gap-0.5">
                    <button
                      type="button"
                      aria-label={note.isPinned ? 'ยกเลิกปักหมุด' : 'ปักหมุดโน้ต'}
                      onClick={() => void togglePin(note)}
                      className={`flex h-9 w-9 items-center justify-center rounded-xl transition active:scale-95 ${
                        note.isPinned
                          ? 'text-amber-700 hover:bg-black/5'
                          : 'text-slate-400 hover:bg-black/5 hover:text-slate-700'
                      }`}
                    >
                      <Pin className="h-4 w-4" />
                    </button>
                    <button
                      type="button"
                      aria-label="แก้ไขโน้ต"
                      onClick={() => setEditing(note)}
                      className="flex h-9 w-9 items-center justify-center rounded-xl text-slate-500 transition hover:bg-black/5 hover:text-slate-800 active:scale-95"
                    >
                      <Pencil className="h-4 w-4" />
                    </button>
                    <button
                      type="button"
                      aria-label="ลบโน้ต"
                      onClick={() => void removeNote(note.id)}
                      className="flex h-9 w-9 items-center justify-center rounded-xl text-slate-500 transition hover:bg-red-50 hover:text-red-600 active:scale-95"
                    >
                      <Trash2 className="h-4 w-4" />
                    </button>
                  </div>
                </div>
                <p className="flex-1 break-words text-sm whitespace-pre-line text-slate-700">
                  <LinkifiedText text={note.content} />
                </p>
              </article>
            );
          })}
        </div>
      )}

      {editing !== undefined && (
        <NoteModal
          note={editing}
          onClose={() => setEditing(undefined)}
          onSaved={onChanged}
        />
      )}
    </section>
  );
}
