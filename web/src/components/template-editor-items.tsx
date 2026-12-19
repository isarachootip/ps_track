'use client';

import { ArrowDown, ArrowUp, Plus, Trash2 } from 'lucide-react';

export interface EditableTemplateItemRow {
  key: string;
  id?: string;
  name: string;
  defaultQty: string;
  unit: string;
  step: string;
}

interface TemplateEditorItemsProps {
  rows: EditableTemplateItemRow[];
  onChange: (next: EditableTemplateItemRow[]) => void;
}

const CELL_INPUT =
  'w-full rounded-lg border border-slate-300 bg-white px-2.5 py-2 text-sm focus:border-violet-500 focus:outline-none';

export function TemplateEditorItems({ rows, onChange }: TemplateEditorItemsProps) {
  function updateRow(idx: number, patch: Partial<EditableTemplateItemRow>) {
    onChange(rows.map((row, i) => (i === idx ? { ...row, ...patch } : row)));
  }

  function addRow() {
    onChange([
      ...rows,
      {
        key: `new-${Date.now()}-${rows.length}`,
        name: '',
        defaultQty: '1',
        unit: 'กิโล',
        step: '1',
      },
    ]);
  }

  function removeRow(idx: number) {
    if (rows.length <= 1) return;
    onChange(rows.filter((_, i) => i !== idx));
  }

  function moveRow(idx: number, direction: -1 | 1) {
    const target = idx + direction;
    if (target < 0 || target >= rows.length) return;
    const copy = [...rows];
    const [moved] = copy.splice(idx, 1);
    if (!moved) return;
    copy.splice(target, 0, moved);
    onChange(copy);
  }

  return (
    <div className="space-y-2.5">
      <div className="flex items-center justify-between">
        <label className="text-sm font-semibold text-slate-800">
          รายการวัตถุดิบ / สินค้า ({rows.length})
        </label>
        <button
          type="button"
          onClick={addRow}
          className="inline-flex items-center gap-1 rounded-lg bg-violet-50 px-2.5 py-1.5 text-xs font-semibold text-violet-700 hover:bg-violet-100"
        >
          <Plus className="h-3.5 w-3.5" />
          เพิ่มรายการ
        </button>
      </div>

      <div className="hidden grid-cols-[2rem_minmax(0,1fr)_7.5rem_8.5rem_7.5rem_6.25rem] items-center gap-2 px-2 text-xs font-semibold text-slate-500 md:grid">
        <span className="text-center">#</span>
        <span>ชื่อรายการ</span>
        <span>จำนวนตั้งต้น</span>
        <span>หน่วย</span>
        <span>ขั้นปรับ (+/-)</span>
        <span className="text-right">จัดการ</span>
      </div>

      <div className="space-y-2">
        {rows.map((row, idx) => (
          <div
            key={row.key}
            className="grid grid-cols-3 gap-2 rounded-xl border border-slate-200 bg-slate-50/70 p-2.5 md:grid-cols-[2rem_minmax(0,1fr)_7.5rem_8.5rem_7.5rem_6.25rem] md:items-center md:p-2"
          >
            <span className="hidden text-center text-xs font-semibold text-slate-400 md:block">
              {idx + 1}
            </span>

            <div className="order-1 col-span-2 min-w-0 md:order-none md:col-span-1">
              <span className="mb-0.5 block text-[11px] text-slate-500 md:hidden">ชื่อรายการ</span>
              <input
                required
                placeholder="ชื่อรายการ เช่น ปลาดอลลี่"
                value={row.name}
                onChange={(e) => updateRow(idx, { name: e.target.value })}
                className={CELL_INPUT}
              />
            </div>

            <div className="order-3 md:order-none">
              <span className="mb-0.5 block text-[11px] text-slate-500 md:hidden">จำนวนตั้งต้น</span>
              <input
                type="number"
                min={0}
                step="any"
                required
                value={row.defaultQty}
                onChange={(e) => updateRow(idx, { defaultQty: e.target.value })}
                className={CELL_INPUT}
              />
            </div>

            <div className="order-4 md:order-none">
              <span className="mb-0.5 block text-[11px] text-slate-500 md:hidden">หน่วย</span>
              <input
                required
                placeholder="กิโล"
                value={row.unit}
                onChange={(e) => updateRow(idx, { unit: e.target.value })}
                className={CELL_INPUT}
              />
            </div>

            <div className="order-5 md:order-none">
              <span className="mb-0.5 block text-[11px] text-slate-500 md:hidden">
                ขั้นปรับ (+/-)
              </span>
              <input
                type="number"
                min={0.1}
                step="any"
                required
                value={row.step}
                onChange={(e) => updateRow(idx, { step: e.target.value })}
                className={CELL_INPUT}
              />
            </div>

            <div className="order-2 flex items-end justify-end gap-0.5 pb-0.5 sm:gap-1 md:order-none md:items-center md:pb-0">
              <button
                type="button"
                disabled={idx === 0}
                onClick={() => moveRow(idx, -1)}
                aria-label="เลื่อนขึ้น"
                className="rounded-lg p-1.5 text-slate-500 hover:bg-white disabled:opacity-30"
              >
                <ArrowUp className="h-4 w-4" />
              </button>
              <button
                type="button"
                disabled={idx === rows.length - 1}
                onClick={() => moveRow(idx, 1)}
                aria-label="เลื่อนลง"
                className="rounded-lg p-1.5 text-slate-500 hover:bg-white disabled:opacity-30"
              >
                <ArrowDown className="h-4 w-4" />
              </button>
              <button
                type="button"
                disabled={rows.length <= 1}
                onClick={() => removeRow(idx)}
                aria-label="ลบรายการ"
                className="rounded-lg p-1.5 text-red-500 hover:bg-red-50 disabled:opacity-30"
              >
                <Trash2 className="h-4 w-4" />
              </button>
            </div>
          </div>
        ))}
      </div>

      <button
        type="button"
        onClick={addRow}
        className="flex w-full items-center justify-center gap-1.5 rounded-xl border border-dashed border-violet-300 bg-violet-50/40 py-2 text-xs font-semibold text-violet-700 transition hover:bg-violet-50"
      >
        <Plus className="h-3.5 w-3.5" />
        เพิ่มรายการใหม่
      </button>
    </div>
  );
}
