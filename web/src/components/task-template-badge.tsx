'use client';

import { AlertTriangle, ClipboardList } from 'lucide-react';
import type { WirePersonalTemplate } from '@/lib/domain/personal-template-schemas';
import type { WireTask } from '@/lib/domain/sync-schemas';

interface TaskTemplateBadgeProps {
  task: WireTask;
  templates: WirePersonalTemplate[];
  onOpenTemplateTask: (task: WireTask) => void;
}

export function TaskTemplateBadge({
  task,
  templates,
  onOpenTemplateTask,
}: TaskTemplateBadgeProps) {
  if (!task.personalTemplateId) return null;

  const matched = templates.find((t) => t.id === task.personalTemplateId);

  if (!matched) {
    return (
      <div className="mt-2 inline-flex items-center gap-1.5 rounded-lg border border-amber-200 bg-amber-50 px-2.5 py-1 text-xs font-medium text-amber-800">
        <AlertTriangle className="h-3.5 w-3.5 shrink-0" />
        <span>Template นี้ถูกปิดใช้งานหรือถูกลบแล้ว</span>
      </div>
    );
  }

  return (
    <div className="mt-2 flex flex-wrap items-center gap-2">
      <button
        type="button"
        onClick={() => onOpenTemplateTask(task)}
        className="inline-flex items-center gap-1.5 rounded-lg border border-violet-200 bg-violet-50 px-2.5 py-1 text-xs font-semibold text-violet-700 transition hover:bg-violet-100 active:scale-[0.98]"
      >
        <ClipboardList className="h-3.5 w-3.5 shrink-0" />
        <span>เปิดสั่งวัตถุดิบ ({matched.code})</span>
      </button>
    </div>
  );
}
