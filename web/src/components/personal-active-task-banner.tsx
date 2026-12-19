'use client';

import { CheckCircle2, Clock, X } from 'lucide-react';
import { formatMinutesLabel } from '@/lib/domain/date-format';
import { isClosedStatus } from '@/lib/domain/sync-merge';
import type { WireTask } from '@/lib/domain/sync-schemas';

interface PersonalActiveTaskBannerProps {
  task: WireTask;
  completing: boolean;
  onMarkDone: () => void;
  onDismiss: () => void;
}

export function PersonalActiveTaskBanner({
  task,
  completing,
  onMarkDone,
  onDismiss,
}: PersonalActiveTaskBannerProps) {
  const closed = isClosedStatus(task.status);

  return (
    <div className="flex flex-wrap items-center justify-between gap-3 rounded-2xl border border-violet-200 bg-violet-50 px-4 py-3 shadow-2xs">
      <div className="min-w-0 flex-1">
        <p className="text-xs font-semibold text-violet-700">
          กำลังสั่งวัตถุดิบตามตารางเวลา
        </p>
        <p className="truncate text-sm font-bold text-slate-900">{task.title}</p>
        <div className="mt-0.5 flex items-center gap-1.5 text-xs text-slate-600">
          <Clock className="h-3.5 w-3.5 shrink-0 text-violet-600" />
          <span>{task.scheduledDate ?? 'ไม่ระบุวัน'}</span>
          {task.startMinutes != null && (
            <span>• {formatMinutesLabel(task.startMinutes)}</span>
          )}
        </div>
      </div>

      <div className="flex shrink-0 items-center gap-2">
        {closed ? (
          <span className="inline-flex items-center gap-1 rounded-xl bg-emerald-100 px-3 py-2 text-xs font-semibold text-emerald-800">
            <CheckCircle2 className="h-4 w-4" />
            สั่งแล้ว
          </span>
        ) : (
          <button
            type="button"
            disabled={completing}
            onClick={onMarkDone}
            className="inline-flex items-center gap-1.5 rounded-xl bg-emerald-600 px-3.5 py-2 text-xs font-semibold text-white shadow-2xs transition hover:bg-emerald-700 disabled:opacity-60"
          >
            <CheckCircle2 className="h-4 w-4" />
            {completing ? 'กำลังบันทึก...' : 'ทำเครื่องหมายว่าสั่งแล้ว'}
          </button>
        )}
        <button
          type="button"
          aria-label="ปิดแถบงาน"
          onClick={onDismiss}
          className="rounded-xl p-2 text-slate-500 hover:bg-violet-100 hover:text-slate-700"
        >
          <X className="h-4 w-4" />
        </button>
      </div>
    </div>
  );
}
