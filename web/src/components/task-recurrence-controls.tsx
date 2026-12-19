'use client';

import { useState } from 'react';
import { Plus, X } from 'lucide-react';
import type { WirePersonalTemplate } from '@/lib/domain/personal-template-schemas';
import { requiresEndDate } from '@/lib/domain/recurrence';
import type { RepeatRuleValue } from '@/lib/domain/sync-schemas';

const INPUT_CLASS =
  'w-full rounded-xl border border-slate-300 bg-white px-3.5 py-2.5 text-base sm:text-sm focus:border-sky-500 focus:outline-none';

const REPEAT_OPTIONS: ReadonlyArray<{ value: RepeatRuleValue; label: string }> = [
  { value: 'none', label: 'ไม่ทำซ้ำ' },
  { value: 'daily', label: 'ทุกวัน' },
  { value: 'weekly', label: 'ทุกสัปดาห์' },
  { value: 'weekly_days', label: 'ระบุวันในสัปดาห์' },
  { value: 'monthly', label: 'ทุกเดือน' },
  { value: 'custom_dates', label: 'เลือกวันที่เอง' },
];

const WEEKDAY_CHIPS: ReadonlyArray<{ day: number; label: string }> = [
  { day: 1, label: 'จ.' },
  { day: 2, label: 'อ.' },
  { day: 3, label: 'พ.' },
  { day: 4, label: 'พฤ.' },
  { day: 5, label: 'ศ.' },
  { day: 6, label: 'ส.' },
  { day: 7, label: 'อา.' },
];

const REMINDER_OPTIONS: ReadonlyArray<{ value: string; label: string }> = [
  { value: '', label: 'ไม่แจ้งเตือน' },
  { value: '0', label: 'ตรงเวลา' },
  { value: '15', label: 'ก่อน 15 นาที' },
  { value: '60', label: 'ก่อน 1 ชม.' },
];

interface TaskRecurrenceControlsProps {
  templates: WirePersonalTemplate[];
  personalTemplateId: string;
  onSelectTemplate: (templateId: string) => void;
  repeatRule: RepeatRuleValue;
  onRepeatRuleChange: (rule: RepeatRuleValue) => void;
  repeatEndDate: string;
  onRepeatEndDateChange: (date: string) => void;
  repeatWeekdays: number[];
  onToggleWeekday: (day: number) => void;
  customDates: string[];
  onAddCustomDate: (date: string) => void;
  onRemoveCustomDate: (date: string) => void;
  reminderOffsetMinutes: number | null;
  onReminderChange: (minutes: number | null) => void;
}

export function TaskRecurrenceControls(props: TaskRecurrenceControlsProps) {
  const [customDateDraft, setCustomDateDraft] = useState('');
  const isMissingTemplate =
    Boolean(props.personalTemplateId) &&
    !props.templates.some((t) => t.id === props.personalTemplateId);

  return (
    <div className="space-y-3 rounded-xl border border-slate-200 bg-slate-50/70 p-3">
      <label className="block">
        <span className="mb-1 block text-xs font-medium text-slate-600">
          ผูก Personal Template (ไม่บังคับ)
        </span>
        <select
          value={props.personalTemplateId}
          onChange={(e) => props.onSelectTemplate(e.target.value)}
          className={INPUT_CLASS}
        >
          <option value="">ไม่ผูก Template</option>
          {isMissingTemplate && (
            <option value={props.personalTemplateId}>
              Template เดิม (ถูกปิดใช้งานหรือถูกลบแล้ว)
            </option>
          )}
          {props.templates.map((tpl) => (
            <option key={tpl.id} value={tpl.id}>
              {tpl.code} • {tpl.name}
            </option>
          ))}
        </select>
      </label>

      <div className="grid grid-cols-1 gap-3 sm:grid-cols-2">
        <label className="block">
          <span className="mb-1 block text-xs font-medium text-slate-600">ทำซ้ำ</span>
          <select
            value={props.repeatRule}
            onChange={(e) => props.onRepeatRuleChange(e.target.value as RepeatRuleValue)}
            className={INPUT_CLASS}
          >
            {REPEAT_OPTIONS.map((opt) => (
              <option key={opt.value} value={opt.value}>
                {opt.label}
              </option>
            ))}
          </select>
        </label>

        <label className="block">
          <span className="mb-1 block text-xs font-medium text-slate-600">แจ้งเตือน</span>
          <select
            value={props.reminderOffsetMinutes == null ? '' : String(props.reminderOffsetMinutes)}
            onChange={(e) =>
              props.onReminderChange(e.target.value === '' ? null : Number(e.target.value))
            }
            className={INPUT_CLASS}
          >
            {REMINDER_OPTIONS.map((opt) => (
              <option key={opt.value} value={opt.value}>
                {opt.label}
              </option>
            ))}
          </select>
        </label>
      </div>

      {props.repeatRule === 'weekly_days' && (
        <div>
          <span className="mb-1.5 block text-xs font-medium text-slate-600">
            เลือกวันในสัปดาห์ (เช่น เลือก อา. สำหรับสั่งของวันจันทร์ตอนค่ำ)
          </span>
          <div className="flex flex-wrap gap-1.5">
            {WEEKDAY_CHIPS.map(({ day, label }) => {
              const selected = props.repeatWeekdays.includes(day);
              return (
                <button
                  key={day}
                  type="button"
                  onClick={() => props.onToggleWeekday(day)}
                  className={`min-h-9 min-w-10 rounded-lg px-2.5 text-xs font-semibold transition ${
                    selected
                      ? 'bg-sky-600 text-white shadow-2xs'
                      : 'border border-slate-300 bg-white text-slate-600 hover:bg-slate-100'
                  }`}
                >
                  {label}
                </button>
              );
            })}
          </div>
        </div>
      )}

      {requiresEndDate(props.repeatRule) && (
        <label className="block">
          <span className="mb-1 block text-xs font-medium text-slate-600">
            ทำซ้ำถึงวันที่ *
          </span>
          <input
            type="date"
            required
            value={props.repeatEndDate}
            onChange={(e) => props.onRepeatEndDateChange(e.target.value)}
            className={INPUT_CLASS}
          />
        </label>
      )}

      {props.repeatRule === 'custom_dates' && (
        <div className="space-y-2">
          <span className="block text-xs font-medium text-slate-600">เลือกวันที่ต้องการ *</span>
          <div className="flex gap-2">
            <input
              type="date"
              value={customDateDraft}
              onChange={(e) => setCustomDateDraft(e.target.value)}
              className={INPUT_CLASS}
            />
            <button
              type="button"
              onClick={() => {
                if (!customDateDraft) return;
                props.onAddCustomDate(customDateDraft);
                setCustomDateDraft('');
              }}
              className="inline-flex shrink-0 items-center gap-1 rounded-xl bg-sky-600 px-3 text-xs font-semibold text-white hover:bg-sky-700"
            >
              <Plus className="h-3.5 w-3.5" />
              เพิ่มวัน
            </button>
          </div>
          {props.customDates.length > 0 && (
            <div className="flex flex-wrap gap-1.5">
              {props.customDates.map((iso) => (
                <span
                  key={iso}
                  className="inline-flex items-center gap-1 rounded-lg bg-sky-100 px-2.5 py-1 text-xs font-medium text-sky-800"
                >
                  {iso}
                  <button
                    type="button"
                    aria-label={`ลบวันที่ ${iso}`}
                    onClick={() => props.onRemoveCustomDate(iso)}
                    className="rounded-full p-0.5 hover:bg-sky-200"
                  >
                    <X className="h-3 w-3" />
                  </button>
                </span>
              ))}
            </div>
          )}
        </div>
      )}
    </div>
  );
}
