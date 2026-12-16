'use client';

import { useState, type FormEvent } from 'react';
import { apiFetch, ClientApiError } from '@/lib/client-api';
import { minutesToTimeInput, timeInputToMinutes } from '@/lib/domain/date-format';
import type { TaskStatusValue, WireTask } from '@/lib/domain/sync-schemas';
import { DetectedLinksBar } from '@/components/linkified-text';
import { ModalSheet } from '@/components/modal-sheet';

interface TaskModalProps {
  task: WireTask | null;
  defaultDate?: string;
  onClose: () => void;
  onSaved: () => Promise<void>;
}

const INPUT_CLASS =
  'w-full rounded-xl border border-slate-300 bg-white px-3.5 py-2.5 text-base sm:text-sm focus:border-sky-500 focus:outline-none';

export function TaskModal({ task, defaultDate, onClose, onSaved }: TaskModalProps) {
  const [title, setTitle] = useState(task?.title ?? '');
  const [description, setDescription] = useState(task?.description ?? '');
  const [scheduledDate, setScheduledDate] = useState(task?.scheduledDate ?? defaultDate ?? '');
  const [startTime, setStartTime] = useState(minutesToTimeInput(task?.startMinutes));
  const [endTime, setEndTime] = useState(minutesToTimeInput(task?.endMinutes));
  const [status, setStatus] = useState<TaskStatusValue>(task?.status ?? 'open');
  const [saving, setSaving] = useState(false);
  const [error, setError] = useState<string | null>(null);

  async function handleSubmit(e: FormEvent) {
    e.preventDefault();
    setSaving(true);
    setError(null);
    try {
      const payload = {
        title,
        description: description.trim() || null,
        scheduledDate: scheduledDate || null,
        startMinutes: timeInputToMinutes(startTime),
        endMinutes: timeInputToMinutes(endTime),
        status,
      };
      if (task) {
        await apiFetch(`/api/tasks/${task.id}`, {
          method: 'PATCH',
          body: JSON.stringify(payload),
        });
      } else {
        await apiFetch('/api/tasks', {
          method: 'POST',
          body: JSON.stringify(payload),
        });
      }
      await onSaved();
      onClose();
    } catch (err) {
      setError(err instanceof ClientApiError ? err.message : 'บันทึกงานไม่สำเร็จ');
    } finally {
      setSaving(false);
    }
  }

  return (
    <ModalSheet title={task ? 'แก้ไขงาน' : 'เพิ่มงานใหม่'} onClose={onClose}>
      {error && (
        <div className="mb-3 rounded-xl bg-red-50 px-3.5 py-2.5 text-sm text-red-700">{error}</div>
      )}

      <form onSubmit={handleSubmit} className="space-y-4">
        <label className="block">
          <span className="mb-1 block text-xs font-medium text-slate-600">ชื่องาน</span>
          <input
            required
            placeholder="พิมพ์ชื่องาน..."
            value={title}
            onChange={(e) => setTitle(e.target.value)}
            className={INPUT_CLASS}
          />
        </label>

        <label className="block">
          <span className="mb-1 block text-xs font-medium text-slate-600">รายละเอียด</span>
          <textarea
            rows={3}
            placeholder="รายละเอียดหรือลิงก์เพิ่มเติม..."
            value={description}
            onChange={(e) => setDescription(e.target.value)}
            className={INPUT_CLASS}
          />
        </label>
        <DetectedLinksBar text={description} />

        <div className="grid grid-cols-1 gap-3 sm:grid-cols-3">
          <label className="block">
            <span className="mb-1 block text-xs font-medium text-slate-600">วันที่</span>
            <input
              type="date"
              value={scheduledDate}
              onChange={(e) => setScheduledDate(e.target.value)}
              className={INPUT_CLASS}
            />
          </label>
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
