'use client';

import { useState, type FormEvent } from 'react';
import { apiFetch, ClientApiError } from '@/lib/client-api';
import {
  getLocalIsoDate,
  minutesToTimeInput,
  timeInputToMinutes,
} from '@/lib/domain/date-format';
import type { WirePersonalTemplate } from '@/lib/domain/personal-template-schemas';
import {
  addDaysIso,
  getIsoWeekday,
  parseWeekdaysString,
  validateTaskScheduleInput,
} from '@/lib/domain/recurrence';
import type {
  RecurrenceEditScopeValue,
  RepeatRuleValue,
  TaskStatusValue,
  WireTask,
} from '@/lib/domain/sync-schemas';
import { DetectedLinksBar } from '@/components/linkified-text';
import { ModalSheet } from '@/components/modal-sheet';
import { TaskRecurrenceControls } from '@/components/task-recurrence-controls';

interface TaskModalProps {
  task: WireTask | null;
  templates: WirePersonalTemplate[];
  defaultDate?: string;
  defaultTemplateId?: string;
  defaultTitle?: string;
  editScope?: RecurrenceEditScopeValue;
  onClose: () => void;
  onSaved: () => Promise<void>;
}

const INPUT_CLASS =
  'w-full rounded-xl border border-slate-300 bg-white px-3.5 py-2.5 text-base sm:text-sm focus:border-sky-500 focus:outline-none';

export function TaskModal({
  task,
  templates,
  defaultDate,
  defaultTemplateId,
  defaultTitle,
  editScope = 'single_only',
  onClose,
  onSaved,
}: TaskModalProps) {
  const [title, setTitle] = useState(task?.title ?? defaultTitle ?? '');
  const [description, setDescription] = useState(task?.description ?? '');
  const [scheduledDate, setScheduledDate] = useState(task?.scheduledDate ?? defaultDate ?? '');
  const [startTime, setStartTime] = useState(minutesToTimeInput(task?.startMinutes));
  const [endTime, setEndTime] = useState(minutesToTimeInput(task?.endMinutes));
  const [repeatRule, setRepeatRule] = useState<RepeatRuleValue>(task?.repeatRule ?? 'none');
  const [repeatEndDate, setRepeatEndDate] = useState(task?.repeatEndDate ?? '');
  const [repeatWeekdays, setRepeatWeekdays] = useState<number[]>(() =>
    parseWeekdaysString(task?.repeatWeekdays),
  );
  const [customDates, setCustomDates] = useState<string[]>(() =>
    task?.repeatRule === 'custom_dates' && task?.scheduledDate ? [task.scheduledDate] : [],
  );
  const [reminderOffsetMinutes, setReminderOffsetMinutes] = useState<number | null>(
    task?.reminderOffsetMinutes ?? null,
  );
  const [personalTemplateId, setPersonalTemplateId] = useState(
    task?.personalTemplateId ?? defaultTemplateId ?? '',
  );
  const [status, setStatus] = useState<TaskStatusValue>(task?.status ?? 'open');
  const [saving, setSaving] = useState(false);
  const [error, setError] = useState<string | null>(null);

  function handleSelectTemplate(nextId: string) {
    setPersonalTemplateId(nextId);
    if (!title.trim() && nextId) {
      const tpl = templates.find((t) => t.id === nextId);
      if (tpl) setTitle(`${tpl.name} (${tpl.code})`);
    }
  }

  function handleRepeatRuleChange(nextRule: RepeatRuleValue) {
    setRepeatRule(nextRule);
    if (nextRule === 'none') {
      setRepeatEndDate('');
      setRepeatWeekdays([]);
      setCustomDates([]);
      return;
    }
    if (nextRule === 'custom_dates') {
      setRepeatEndDate('');
      if (customDates.length === 0 && scheduledDate) {
        setCustomDates([scheduledDate]);
      }
      return;
    }
    const baseDate = scheduledDate || getLocalIsoDate();
    if (!scheduledDate) setScheduledDate(baseDate);
    if (!repeatEndDate || repeatEndDate < baseDate) {
      setRepeatEndDate(addDaysIso(baseDate, 89));
    }
    if (nextRule === 'weekly_days' && repeatWeekdays.length === 0) {
      setRepeatWeekdays([getIsoWeekday(baseDate)]);
    }
  }

  function toggleWeekday(day: number) {
    setRepeatWeekdays((prev) =>
      prev.includes(day) ? prev.filter((d) => d !== day) : [...prev, day].sort((a, b) => a - b),
    );
  }

  async function handleSubmit(e: FormEvent) {
    e.preventDefault();
    const startMinutes = timeInputToMinutes(startTime);
    const endMinutes = timeInputToMinutes(endTime);
    const effectiveDate =
      repeatRule === 'custom_dates' ? (customDates[0] ?? null) : scheduledDate || null;

    const validationError = validateTaskScheduleInput({
      scheduledDate: effectiveDate,
      startMinutes,
      endMinutes,
      repeatRule,
      repeatEndDate: repeatEndDate || null,
      repeatWeekdays,
      customDates,
      reminderOffsetMinutes,
    });
    if (validationError) {
      setError(validationError);
      return;
    }

    setSaving(true);
    setError(null);
    try {
      const payload = {
        title: title.trim(),
        description: description.trim() || null,
        scheduledDate: effectiveDate,
        startMinutes,
        endMinutes,
        repeatRule,
        repeatEndDate: repeatEndDate || null,
        repeatWeekdays,
        customDates,
        reminderOffsetMinutes,
        personalTemplateId: personalTemplateId || null,
        status,
        ...(task ? { editScope } : {}),
      };
      await apiFetch(task ? `/api/tasks/${task.id}` : '/api/tasks', {
        method: task ? 'PATCH' : 'POST',
        body: JSON.stringify(payload),
      });
      await onSaved();
      onClose();
    } catch (err) {
      setError(err instanceof ClientApiError ? err.message : 'บันทึกงานไม่สำเร็จ');
    } finally {
      setSaving(false);
    }
  }

  return (
    <ModalSheet title={task ? 'แก้ไขงาน' : 'เพิ่มงาน / ตารางเวลา'} onClose={onClose}>
      {error && (
        <div className="mb-3 rounded-xl bg-red-50 px-3.5 py-2.5 text-sm text-red-700">{error}</div>
      )}

      <form onSubmit={handleSubmit} className="space-y-4">
        <label className="block">
          <span className="mb-1 block text-xs font-medium text-slate-600">ชื่องาน</span>
          <input
            required
            placeholder="เช่น สั่งวัตถุดิบ (raw1) สำหรับวันจันทร์"
            value={title}
            onChange={(e) => setTitle(e.target.value)}
            className={INPUT_CLASS}
          />
        </label>

        <label className="block">
          <span className="mb-1 block text-xs font-medium text-slate-600">รายละเอียด</span>
          <textarea
            rows={2}
            placeholder="รายละเอียดหรือลิงก์เพิ่มเติม..."
            value={description}
            onChange={(e) => setDescription(e.target.value)}
            className={INPUT_CLASS}
          />
        </label>
        <DetectedLinksBar text={description} />

        <div className="grid grid-cols-1 gap-3 sm:grid-cols-3">
          {repeatRule !== 'custom_dates' && (
            <label className="block">
              <span className="mb-1 block text-xs font-medium text-slate-600">วันที่</span>
              <input
                type="date"
                value={scheduledDate}
                onChange={(e) => setScheduledDate(e.target.value)}
                className={INPUT_CLASS}
              />
            </label>
          )}
          <div className="grid grid-cols-2 gap-3 sm:col-span-2">
            <label className="block">
              <span className="mb-1 block text-xs font-medium text-slate-600">เริ่มเวลา</span>
              <input
                type="time"
                value={startTime}
                onChange={(e) => setStartTime(e.target.value)}
                className={INPUT_CLASS}
              />
            </label>
            <label className="block">
              <span className="mb-1 block text-xs font-medium text-slate-600">สิ้นสุด</span>
              <input
                type="time"
                value={endTime}
                onChange={(e) => setEndTime(e.target.value)}
                className={INPUT_CLASS}
              />
            </label>
          </div>
        </div>

        <TaskRecurrenceControls
          templates={templates}
          personalTemplateId={personalTemplateId}
          onSelectTemplate={handleSelectTemplate}
          repeatRule={repeatRule}
          onRepeatRuleChange={handleRepeatRuleChange}
          repeatEndDate={repeatEndDate}
          onRepeatEndDateChange={setRepeatEndDate}
          repeatWeekdays={repeatWeekdays}
          onToggleWeekday={toggleWeekday}
          customDates={customDates}
          onAddCustomDate={(iso) =>
            setCustomDates((prev) => Array.from(new Set([...prev, iso])).sort())
          }
          onRemoveCustomDate={(iso) => setCustomDates((prev) => prev.filter((d) => d !== iso))}
          reminderOffsetMinutes={reminderOffsetMinutes}
          onReminderChange={setReminderOffsetMinutes}
        />

        <label className="block">
          <span className="mb-1 block text-xs font-medium text-slate-600">สถานะ</span>
          <select
            value={status}
            onChange={(e) => setStatus(e.target.value as TaskStatusValue)}
            className={INPUT_CLASS}
          >
            <option value="open">เปิดงาน</option>
            <option value="in_progress">กำลังทำ</option>
            <option value="completed">เสร็จแล้ว</option>
            <option value="cancelled">ยกเลิก</option>
          </select>
        </label>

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
