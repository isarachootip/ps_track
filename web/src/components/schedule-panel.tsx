'use client';

import { useMemo, useState } from 'react';
import { CalendarDays, Clock, Plus } from 'lucide-react';
import type { WireTask } from '@/lib/domain/sync-schemas';
import { isClosedStatus } from '@/lib/domain/sync-merge';
import { TaskModal } from '@/components/task-modal';
import { LinkifiedText } from '@/components/linkified-text';

interface SchedulePanelProps {
  tasks: WireTask[];
  onChanged: () => Promise<void>;
}

function fmtMinutes(min?: number | null): string {
  if (min == null) return 'ตลอดวัน';
  const hh = Math.floor(min / 60).toString().padStart(2, '0');
  const mm = (min % 60).toString().padStart(2, '0');
  return `${hh}:${mm}`;
}

export function SchedulePanel({ tasks, onChanged }: SchedulePanelProps) {
  const [selectedDate, setSelectedDate] = useState(
    () => new Date().toISOString().slice(0, 10),
  );
  const [creating, setCreating] = useState(false);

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

  return (
    <section className="grid gap-6 md:grid-cols-[260px_1fr]">
      <div className="space-y-4 rounded-2xl border border-slate-200 bg-white p-4 shadow-2xs">
        <label className="block">
          <span className="mb-1.5 flex items-center gap-1.5 text-xs font-semibold text-slate-600">
            <CalendarDays className="h-4 w-4 text-sky-600" />
            เลือกวันที่
          </span>
          <input
            type="date"
            value={selectedDate}
            onChange={(e) => setSelectedDate(e.target.value)}
            className="w-full rounded-xl border border-slate-300 px-3 py-2 text-sm"
          />
        </label>

        <div>
          <h3 className="mb-2 text-xs font-semibold text-slate-500">วันที่มีงานค้าง</h3>
          {upcomingDates.length === 0 ? (
            <p className="text-xs text-slate-400">ยังไม่มีงานที่กำหนดวันไว้</p>
          ) : (
            <div className="space-y-1">
              {upcomingDates.map(([date, count]) => (
                <button
                  key={date}
                  type="button"
                  onClick={() => setSelectedDate(date)}
                  className={`flex w-full items-center justify-between rounded-lg px-2.5 py-1.5 text-xs transition ${
                    selectedDate === date
                      ? 'bg-sky-50 font-semibold text-sky-700'
                      : 'text-slate-600 hover:bg-slate-50'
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
            onClick={() => setCreating(true)}
            className="inline-flex items-center gap-1.5 rounded-xl bg-sky-600 px-3.5 py-2 text-xs font-semibold text-white hover:bg-sky-700"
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
            {dayTasks.map((task) => (
              <div
                key={task.id}
                className="flex items-start gap-4 rounded-2xl border border-slate-200 bg-white p-4 shadow-2xs"
              >
                <div className="flex w-24 shrink-0 items-center gap-1 text-xs font-semibold text-sky-700">
                  <Clock className="h-3.5 w-3.5" />
                  <span>{fmtMinutes(task.startMinutes)}</span>
                </div>
                <div className="min-w-0 flex-1">
                  <p
                    className={`font-semibold ${
                      isClosedStatus(task.status)
                        ? 'text-slate-400 line-through'
                        : 'text-slate-900'
                    }`}
                  >
                    {task.title}
                  </p>
                  {task.description && (
                    <p className="mt-1 break-words text-sm whitespace-pre-line text-slate-600">
                      <LinkifiedText text={task.description} />
                    </p>
                  )}
                </div>
              </div>
            ))}
          </div>
        )}
      </div>

      {creating && (
        <TaskModal
          task={null}
          onClose={() => setCreating(false)}
          onSaved={onChanged}
        />
      )}
    </section>
  );
}
