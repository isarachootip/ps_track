'use client';

import { useMemo, useState } from 'react';
import { CheckCircle2, Circle, Clock, Pencil, Plus, Repeat, Trash2 } from 'lucide-react';
import { apiFetch } from '@/lib/client-api';
import { formatTimeRange, getLocalIsoDate } from '@/lib/domain/date-format';
import type { WirePersonalTemplate } from '@/lib/domain/personal-template-schemas';
import { isClosedStatus } from '@/lib/domain/sync-merge';
import type {
  RecurrenceEditScopeValue,
  TaskStatusValue,
  WireTask,
} from '@/lib/domain/sync-schemas';
import { LinkifiedText } from '@/components/linkified-text';
import { RecurrenceScopeDialog } from '@/components/recurrence-scope-dialog';
import { TaskModal } from '@/components/task-modal';
import { TaskTemplateBadge } from '@/components/task-template-badge';

interface TasksPanelProps {
  tasks: WireTask[];
  templates: WirePersonalTemplate[];
  onOpenTemplateTask: (task: WireTask) => void;
  onChanged: () => Promise<void>;
}

const STATUS_LABELS: Record<TaskStatusValue, string> = {
  open: 'เปิดงาน',
  in_progress: 'กำลังทำ',
  completed: 'เสร็จแล้ว',
  cancelled: 'ยกเลิก',
};

export function TasksPanel({
  tasks,
  templates,
  onOpenTemplateTask,
  onChanged,
}: TasksPanelProps) {
  const [filter, setFilter] = useState<'active' | 'today' | 'closed'>('active');
  const [editing, setEditing] = useState<{
    task: WireTask | null;
    scope: RecurrenceEditScopeValue;
  } | null>(null);
  const [pendingScope, setPendingScope] = useState<{
    task: WireTask;
    action: 'edit' | 'delete';
  } | null>(null);

  const todayIso = getLocalIsoDate();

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

  function requestEdit(task: WireTask) {
    if (task.recurrenceGroupId) {
      setPendingScope({ task, action: 'edit' });
      return;
    }
    setEditing({ task, scope: 'single_only' });
  }

  function requestDelete(task: WireTask) {
    if (task.recurrenceGroupId) {
      setPendingScope({ task, action: 'delete' });
      return;
    }
    void performDelete(task.id, 'single_only');
  }

  async function performDelete(id: string, scope: RecurrenceEditScopeValue) {
    await apiFetch(`/api/tasks/${id}?scope=${scope}`, { method: 'DELETE' });
    await onChanged();
  }

  return (
    <section className="space-y-4">
      <div className="flex flex-wrap items-center justify-between gap-3">
        <div className="grid w-full grid-cols-3 gap-1 rounded-xl bg-white p-1 shadow-xs ring-1 ring-slate-200 md:flex md:w-auto">
          {([
            ['active', 'ยังไม่ปิด'],
            ['today', 'วันนี้'],
            ['closed', 'ปิดแล้ว'],
          ] as const).map(([key, label]) => (
            <button
              key={key}
              type="button"
              onClick={() => setFilter(key)}
              className={`min-h-10 rounded-lg px-3 py-1.5 text-xs font-medium transition md:min-h-8 ${
                filter === key
                  ? 'bg-sky-600 text-white shadow-2xs'
                  : 'text-slate-600 hover:bg-slate-100'
              }`}
            >
              {label}
            </button>
          ))}
        </div>

        <button
          type="button"
          onClick={() => setEditing({ task: null, scope: 'single_only' })}
          className="hidden items-center gap-1.5 rounded-xl bg-sky-600 px-4 py-2 text-sm font-semibold text-white shadow-xs hover:bg-sky-700 md:inline-flex"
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
                className="flex items-start gap-2 rounded-2xl border border-slate-200 bg-white p-3.5 shadow-2xs sm:gap-3 sm:p-4"
              >
                <button
                  type="button"
                  onClick={() => void toggleDone(task)}
                  className="-m-1 flex h-10 w-10 shrink-0 items-center justify-center rounded-xl text-sky-600 transition hover:bg-sky-50 hover:text-sky-700 active:scale-95"
                  aria-label="สลับสถานะเสร็จ"
                >
                  {closed ? (
                    <CheckCircle2 className="h-5 w-5 text-emerald-600" />
                  ) : (
                    <Circle className="h-5 w-5" />
                  )}
                </button>

                <div className="min-w-0 flex-1 pt-0.5">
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
                    {task.repeatRule !== 'none' && (
                      <span className="inline-flex items-center gap-1 rounded-full bg-sky-50 px-2 py-0.5 text-xs font-medium text-sky-700">
                        <Repeat className="h-3 w-3" />
                        ทำซ้ำ
                      </span>
                    )}
                  </div>
                  {task.description && (
                    <p className="mt-1 break-words text-sm whitespace-pre-line text-slate-600">
                      <LinkifiedText text={task.description} />
                    </p>
                  )}
                  {(task.scheduledDate || timeRange) && (
                    <div className="mt-2 flex items-center gap-2 text-xs text-slate-500">
                      <Clock className="h-3.5 w-3.5 shrink-0" />
                      <span>{task.scheduledDate ?? 'ไม่ระบุวัน'}</span>
                      {timeRange && <span>• {timeRange}</span>}
                    </div>
                  )}
                  <TaskTemplateBadge
                    task={task}
                    templates={templates}
                    onOpenTemplateTask={onOpenTemplateTask}
                  />
                </div>

                <div className="flex shrink-0 items-center gap-0.5">
                  <button
                    type="button"
                    aria-label="แก้ไขงาน"
                    onClick={() => requestEdit(task)}
                    className="flex h-10 w-10 items-center justify-center rounded-xl text-slate-400 transition hover:bg-slate-100 hover:text-slate-700 active:scale-95"
                  >
                    <Pencil className="h-4 w-4" />
                  </button>
                  <button
                    type="button"
                    aria-label="ลบงาน"
                    onClick={() => requestDelete(task)}
                    className="flex h-10 w-10 items-center justify-center rounded-xl text-slate-400 transition hover:bg-red-50 hover:text-red-600 active:scale-95"
                  >
                    <Trash2 className="h-4 w-4" />
                  </button>
                </div>
              </li>
            );
          })}
        </ul>
      )}

      {pendingScope && (
        <RecurrenceScopeDialog
          title={pendingScope.action === 'edit' ? 'แก้ไขงานทำซ้ำ' : 'ลบงานทำซ้ำ'}
          onClose={() => setPendingScope(null)}
          onSelect={(scope) => {
            const current = pendingScope;
            setPendingScope(null);
            if (current.action === 'edit') {
              setEditing({ task: current.task, scope });
            } else {
              void performDelete(current.task.id, scope);
            }
          }}
        />
      )}

      {editing && (
        <TaskModal
          task={editing.task}
          templates={templates}
          editScope={editing.scope}
          onClose={() => setEditing(null)}
          onSaved={onChanged}
        />
      )}
    </section>
  );
}
