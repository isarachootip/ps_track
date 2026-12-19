'use client';

import { useMemo, useState } from 'react';
import { CalendarDays, CheckCircle2, Circle, Clock, Pencil, Plus, Repeat } from 'lucide-react';
import { apiFetch } from '@/lib/client-api';
import { formatMinutesLabel, getLocalIsoDate } from '@/lib/domain/date-format';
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

interface SchedulePanelProps {
  tasks: WireTask[];
  templates: WirePersonalTemplate[];
  selectedDate: string;
  onSelectDate: (date: string) => void;
  onOpenTemplateTask: (task: WireTask) => void;
  onChanged: () => Promise<void>;
}

export function SchedulePanel({
  tasks,
  templates,
  selectedDate,
  onSelectDate,
  onOpenTemplateTask,
  onChanged,
}: SchedulePanelProps) {
  const [editing, setEditing] = useState<{
    task: WireTask | null;
    scope: RecurrenceEditScopeValue;
  } | null>(null);
  const [pendingScopeTask, setPendingScopeTask] = useState<WireTask | null>(null);
  const todayIso = getLocalIsoDate();

  const dayTasks = useMemo(() => {
    return tasks
      .filter((t) => t.scheduledDate === selectedDate)
      .sort((a, b) => (a.startMinutes ?? -1) - (b.startMinutes ?? -1));
  }, [tasks, selectedDate]);

  const upcomingDates = useMemo(() => {
    const counts = new Map<string, number>();
    for (const t of tasks) {
      if (t.scheduledDate && !isClosedStatus(t.status)) {
        counts.set(t.scheduledDate, (counts.get(t.scheduledDate) ?? 0) + 1);
      }
    }
    return Array.from(counts.entries())
      .sort(([a], [b]) => a.localeCompare(b))
      .slice(0, 10);
  }, [tasks]);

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
      setPendingScopeTask(task);
      return;
    }
    setEditing({ task, scope: 'single_only' });
  }

  return (
    <section className="grid gap-4 md:grid-cols-[260px_1fr] md:gap-6">
      <div className="space-y-4 rounded-2xl border border-slate-200 bg-white p-4 shadow-2xs">
        <div className="flex items-end gap-2">
          <label className="block flex-1">
            <span className="mb-1.5 flex items-center gap-1.5 text-xs font-semibold text-slate-600">
              <CalendarDays className="h-4 w-4 text-sky-600" />
              เลือกวันที่
            </span>
            <input
              type="date"
              value={selectedDate}
              onChange={(e) => onSelectDate(e.target.value)}
              className="w-full rounded-xl border border-slate-300 px-3 py-2 text-base sm:text-sm"
            />
          </label>
          {selectedDate !== todayIso && (
            <button
              type="button"
              onClick={() => onSelectDate(todayIso)}
              className="min-h-10 shrink-0 rounded-xl border border-sky-200 bg-sky-50 px-3 text-xs font-semibold text-sky-700 hover:bg-sky-100"
            >
              วันนี้
            </button>
          )}
        </div>

        <div>
          <h3 className="mb-2 text-xs font-semibold text-slate-500">วันที่มีงานค้าง</h3>
          {upcomingDates.length === 0 ? (
            <p className="text-xs text-slate-400">ยังไม่มีงานที่กำหนดวันไว้</p>
          ) : (
            <div className="no-scrollbar flex gap-2 overflow-x-auto pb-1 md:flex-col md:gap-1 md:overflow-visible md:pb-0">
              {upcomingDates.map(([date, count]) => (
                <button
                  key={date}
                  type="button"
                  onClick={() => onSelectDate(date)}
                  className={`flex shrink-0 items-center justify-between gap-2 rounded-xl border px-3 py-2 text-xs transition md:w-full md:border-transparent md:px-2.5 md:py-1.5 ${
                    selectedDate === date
                      ? 'border-sky-200 bg-sky-50 font-semibold text-sky-700'
                      : 'border-slate-200 bg-white text-slate-600 hover:bg-slate-50'
                  }`}
                >
                  <span>{date}</span>
                  <span className="rounded-full bg-slate-100 px-2 py-0.5 text-[11px]">
                    {count}
                  </span>
                </button>
              ))}
            </div>
          )}
        </div>
      </div>

      <div className="space-y-3">
        <div className="flex items-center justify-between">
          <h2 className="text-base font-bold text-slate-900">ตารางเวลาวันที่ {selectedDate}</h2>
          <button
            type="button"
            onClick={() => setEditing({ task: null, scope: 'single_only' })}
            className="hidden items-center gap-1.5 rounded-xl bg-sky-600 px-3.5 py-2 text-xs font-semibold text-white hover:bg-sky-700 md:inline-flex"
          >
            <Plus className="h-3.5 w-3.5" />
            เพิ่มลงตาราง
          </button>
        </div>

        {dayTasks.length === 0 ? (
          <div className="rounded-2xl border border-dashed border-slate-300 bg-white p-10 text-center text-sm text-slate-500">
            ไม่มีตารางงานในวันที่ {selectedDate}
          </div>
        ) : (
          <div className="space-y-2.5">
            {dayTasks.map((task) => {
              const closed = isClosedStatus(task.status);
              return (
                <div
                  key={task.id}
                  className="flex items-start gap-2.5 rounded-2xl border border-slate-200 bg-white p-3.5 shadow-2xs sm:gap-3 sm:p-4"
                >
                  <button
                    type="button"
                    onClick={() => void toggleDone(task)}
                    aria-label="สลับสถานะเสร็จ"
                    className="-m-1 flex h-10 w-10 shrink-0 items-center justify-center rounded-xl text-sky-600 transition hover:bg-sky-50 active:scale-95"
                  >
                    {closed ? (
                      <CheckCircle2 className="h-5 w-5 text-emerald-600" />
                    ) : (
                      <Circle className="h-5 w-5" />
                    )}
                  </button>

                  <div className="min-w-0 flex-1 pt-0.5">
                    <div className="mb-1 flex flex-wrap items-center gap-1.5">
                      <span className="inline-flex items-center gap-1 rounded-md bg-sky-50 px-2 py-0.5 text-xs font-semibold text-sky-700">
                        <Clock className="h-3 w-3" />
                        <span>{formatMinutesLabel(task.startMinutes)}</span>
                      </span>
                      {task.repeatRule !== 'none' && (
                        <span className="inline-flex items-center gap-1 rounded-md bg-slate-100 px-2 py-0.5 text-xs font-medium text-slate-600">
                          <Repeat className="h-3 w-3" />
                          ทำซ้ำ
                        </span>
                      )}
                    </div>
                    <p
                      className={`font-semibold ${
                        closed ? 'text-slate-400 line-through' : 'text-slate-900'
                      }`}
                    >
                      {task.title}
                    </p>
                    {task.description && (
                      <p className="mt-1 break-words text-sm whitespace-pre-line text-slate-600">
                        <LinkifiedText text={task.description} />
                      </p>
                    )}
                    <TaskTemplateBadge
                      task={task}
                      templates={templates}
                      onOpenTemplateTask={onOpenTemplateTask}
                    />
                  </div>

                  <button
                    type="button"
                    aria-label="แก้ไขงาน"
                    onClick={() => requestEdit(task)}
                    className="flex h-10 w-10 shrink-0 items-center justify-center rounded-xl text-slate-400 transition hover:bg-slate-100 hover:text-slate-700 active:scale-95"
                  >
                    <Pencil className="h-4 w-4" />
                  </button>
                </div>
              );
            })}
          </div>
        )}
      </div>

      {pendingScopeTask && (
        <RecurrenceScopeDialog
          title="แก้ไขงานทำซ้ำ"
          onClose={() => setPendingScopeTask(null)}
          onSelect={(scope) => {
            const target = pendingScopeTask;
            setPendingScopeTask(null);
            setEditing({ task: target, scope });
          }}
        />
      )}

      {editing && (
        <TaskModal
          task={editing.task}
          templates={templates}
          defaultDate={selectedDate}
          editScope={editing.scope}
          onClose={() => setEditing(null)}
          onSaved={onChanged}
        />
      )}
    </section>
  );
}
