'use client';

import type { RecurrenceEditScopeValue } from '@/lib/domain/sync-schemas';
import { ModalSheet } from '@/components/modal-sheet';

interface RecurrenceScopeDialogProps {
  title: string;
  onSelect: (scope: RecurrenceEditScopeValue) => void;
  onClose: () => void;
}

export function RecurrenceScopeDialog({
  title,
  onSelect,
  onClose,
}: RecurrenceScopeDialogProps) {
  return (
    <ModalSheet title={title} onClose={onClose}>
      <p className="mb-4 text-sm text-slate-600">
        งานนี้เป็นส่วนหนึ่งของรายการทำซ้ำ กรุณาเลือกขอบเขตที่ต้องการดำเนินการ
      </p>
      <div className="space-y-2">
        <button
          type="button"
          onClick={() => onSelect('single_only')}
          className="flex w-full flex-col items-start rounded-xl border border-slate-200 bg-white px-4 py-3 text-left transition hover:border-sky-300 hover:bg-sky-50"
        >
          <span className="text-sm font-semibold text-slate-900">เฉพาะรายการวันนี้</span>
          <span className="text-xs text-slate-500">ปรับเปลี่ยนเฉพาะรายการนี้รายการเดียว</span>
        </button>
        <button
          type="button"
          onClick={() => onSelect('this_and_following')}
          className="flex w-full flex-col items-start rounded-xl border border-slate-200 bg-white px-4 py-3 text-left transition hover:border-sky-300 hover:bg-sky-50"
        >
          <span className="text-sm font-semibold text-slate-900">
            รายการนี้และวันถัดไปทั้งหมด
          </span>
          <span className="text-xs text-slate-500">
            รายการก่อนหน้าจะยังคงเดิม และอัปเดตตั้งแต่รายการนี้เป็นต้นไป
          </span>
        </button>
      </div>
      <div className="mt-4 flex justify-end">
        <button
          type="button"
          onClick={onClose}
          className="rounded-xl border border-slate-200 px-4 py-2 text-sm font-medium text-slate-600 hover:bg-slate-50"
        >
          ยกเลิก
        </button>
      </div>
    </ModalSheet>
  );
}
