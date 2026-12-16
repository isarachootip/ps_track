'use client';

import { useMemo, useState } from 'react';
import { Plus, Trash2, Pencil, CheckCircle2, Circle, Clock } from 'lucide-react';
import { apiFetch } from '@/lib/client-api';
import { isClosedStatus } from '@/lib/domain/sync-merge';
import type { TaskStatusValue, WireTask } from '@/lib/domain/sync-schemas';
import { TaskModal } from '@/components/task-modal';
import { LinkifiedText } from '@/components/linkified-text';

interface TasksPanelProps {
  tasks: WireTask[];
  onChanged: () => Promise<void>;
}

const STATUS_LABELS: Record<TaskStatusValue, string> = {
  open: 'เปิดงาน',
  in_progress: 'กำลังทำ',
  completed: 'เสร็จแล้ว',
  cancelled: 'ยกเลิก',
};

function formatTimeRange(start?: number | null, end?: number | null): string | null {
  if (start == null) return null;
  const fmt = (m: number) =>
    `${Math.floor(m / 60).toString().padStart(2, '0')}:${(m % 60).toString().padStart(2, '0')}`;
  return end != null ? `${fmt(start)} - ${fmt(end)}` : fmt(start);
}

export function TasksPanel({ tasks, onChanged }: TasksPanelProps) {
  const [filter, setFilter] = useState<'active' | 'today' | 'closed'>('active');
  const [editing, setEditing] = useState<WireTask | null | undefined>(undefined);

  const todayIso = new Date().toISOString().slice(0, 10);

  const filtered = useMemo(() => {
    return tasks.filter((t) => {
      const closed = isClosedStatus(t.status);
      if (filter === 'closed') return closed;
      if (filter === 'today') return !closed && t.scheduledDate === todayIso;
      return !closed;
    });
  }, [tasks, filter, todayIso]);

  async function toggleDone(task: WireTask) {
    const nextStatus: TaskStatusValue = isClosedStatus(task.status) ? 'open' : 'completed';
    await apiFetch(`/api/tasks/${task.id}`, {
      method: 'PATCH',
      body: JSON.stringify({ status: nextStatus }),
    });
    await onChanged();
  }

  async function removeTask(id: string) {
    await apiFetch(`/api/tasks/${id}`, { method: 'DELETE' });
    await onChanged();
  }

  return (
    <section className="space-y-4">
      <div className="flex flex-wrap items-center justify-between gap-3">
        <div className="flex gap-1.5 rounded-xl bg-white p-1 shadow-xs ring-1 ring-slate-200">
          {([
            ['active', 'ยังไม่ปิด'],
            ['today', 'วันนี้'],
            ['closed', 'ปิดแล้ว'],
          ] as const).map(([key, label]) => (
            <button
              key={key}
              type="button"
              onClick={() => setFilter(key)}
              className={`rounded-lg px-3 py-1.5 text-xs font-medium transition ${
                filter === key
                  ? 'bg-sky-600 text-white'
                  : 'text-slate-600 hover:bg-slate-100'
              }`}
            >
              {label}
            </button>
          ))}
        </div>

        <button
          type="button"
          onClick={() => setEditing(null)}
          className="inline-flex items-center gap-1.5 rounded-xl bg-sky-600 px-4 py-2 text-sm font-semibold text-white shadow-xs hover:bg-sky-700"
        >
          <Plus className="h-4 w-4" />
          เพิ่มงาน
        </button>
      </div>

      {filtered.length === 0 ? (
        <div className="rounded-2xl border border-dashed border-slate-300 bg-white p-10 text-center text-sm text-slate-500">
          ไม่มีรายการงานในหมวดนี้
        </div>
      ) : (
        <ul className="space-y-2.5">
          {filtered.map((task) => {
            const closed = isClosedStatus(task.status);
            const timeRange = formatTimeRange(task.startMinutes, task.endMinutes);
            return (
              <li
                key={task.id}
                className="flex items-start gap-3 rounded-2xl border border-slate-200 bg-white p-4 shadow-2xs"
              >
                <button
                  type="button"
                  onClick={() => void toggleDone(task)}
                  className="mt-0.5 text-sky-600 hover:text-sky-700"
                  aria-label="สลับสถานะเสร็จ"
                >
                  {closed ? (
                    <CheckCircle2 className="h-5 w-5 text-emerald-600" />
                  ) : (
                    <Circle className="h-5 w-5" />
                  )}
                </button>

                <div className="min-w-0 flex-1">
                  <div className="flex flex-wrap items-center gap-2">
                    <span
                      className={`font-semibold text-slate-900 ${
                        closed ? 'text-slate-400 line-through' : ''
                      }`}
                    >
                      {task.title}
                    </span>
                    <span className="rounded-full bg-slate-100 px-2 py-0.5 text-xs text-slate-600">
                      {STATUS_LABELS[task.status]}
                    </span>
                  </div>
                  {task.description && (
                    <p className="mt-1 break-words text-sm whitespace-pre-line text-slate-600">
                      <LinkifiedText text={task.description} />
                    </p>
                  )}
                  {(task.scheduledDate || timeRange) && (
                    <div className="mt-2 flex items-center gap-2 text-xs text-slate-500">
                      <Clock className="h-3.5 w-3.5" />
                      <span>{task.scheduledDate ?? 'ไม่ระบุวัน'}</span>
                      {timeRange && <span>• {timeRange}</span>}
                    </div>
                  )}
                </div>

                <div className="flex items-center gap-1">
                  <button
                    type="button"
                    onClick={() => setEditing(task)}
                    className="rounded-lg p-1.5 text-slate-400 hover:bg-slate-100 hover:text-slate-700"
                  >
                    <Pencil className="h-4 w-4" />
                  </button>
                  <button
                    type="button"
                    onClick={() => void removeTask(task.id)}
                    className="rounded-lg p-1.5 text-slate-400 hover:bg-red-50 hover:text-red-600"
                  >
                    <Trash2 className="h-4 w-4" />
                  </button>
                </div>
              </li>
            );
          })}
        </ul>
      )}

      {editing !== undefined && (
        <TaskModal
          task={editing}
          onClose={() => setEditing(undefined)}
          onSaved={onChanged}
        />
      )}
    </section>
  );
}
