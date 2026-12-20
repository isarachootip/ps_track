'use client';

import { useState, type FormEvent } from 'react';
import { ChevronDown, ChevronUp, Plus, Trash2 } from 'lucide-react';
import {
  formatQuantity,
  stepQuantity,
  type ManualOrderItem,
} from '@/lib/domain/personal-template-format';

interface PersonalManualItemsSectionProps {
  items: readonly ManualOrderItem[];
  onAdd: (item: { name: string; quantity: number; unit: string }) => void;
  onChangeQuantity: (id: string, nextQty: number) => void;
  onRemove: (id: string) => void;
}

export function PersonalManualItemsSection({
  items,
  onAdd,
  onChangeQuantity,
  onRemove,
}: PersonalManualItemsSectionProps) {
  const [name, setName] = useState('');
  const [qtyText, setQtyText] = useState('1');
  const [unit, setUnit] = useState('');

  function handleSubmit(e: FormEvent) {
    e.preventDefault();
    const trimmed = name.trim();
    if (!trimmed) return;
    const parsed = Number(qtyText);
    const quantity = Number.isFinite(parsed) && parsed > 0 ? parsed : 1;
    onAdd({ name: trimmed, quantity, unit: unit.trim() });
    setName('');
    setQtyText('1');
    setUnit('');
  }

  return (
    <div className="mt-4 border-t border-dashed border-slate-200 pt-4">
      <div className="mb-2 flex items-center justify-between">
        <h3 className="text-xs font-bold text-slate-700">
          รายการเพิ่มเอง (เฉพาะรอบนี้)
        </h3>
        {items.length > 0 && (
          <span className="rounded-full bg-violet-100 px-2 py-0.5 text-[11px] font-semibold text-violet-700">
            +{items.length} รายการ
          </span>
        )}
      </div>

      {items.length > 0 && (
        <ul className="mb-3 divide-y divide-slate-100 rounded-xl border border-violet-100 bg-violet-50/40 px-3">
          {items.map((item) => {
            const isZero = item.quantity <= 0;
            return (
              <li
                key={item.id}
                className={`flex items-center justify-between gap-2 py-2.5 ${
                  isZero ? 'opacity-45' : ''
                }`}
              >
                <div className="min-w-0">
                  <p className="truncate text-sm font-semibold text-slate-900">
                    {item.name}
                  </p>
                  <p className="text-[11px] text-violet-600">เพิ่มเอง</p>
                </div>

                <div className="flex shrink-0 items-center gap-1">
                  <button
                    type="button"
                    aria-label={`ลดจำนวน ${item.name}`}
                    onClick={() => onChangeQuantity(item.id, stepQuantity(item.quantity, -1))}
                    className="flex h-8 w-8 items-center justify-center rounded-lg border border-slate-200 bg-white text-slate-700 hover:bg-violet-50 hover:text-violet-700"
                  >
                    <ChevronDown className="h-4 w-4" />
                  </button>
                  <input
                    type="number"
                    min={0}
                    step="any"
                    aria-label={`จำนวน ${item.name}`}
                    value={formatQuantity(item.quantity)}
                    onChange={(e) => {
                      const val = Number(e.target.value);
                      if (Number.isFinite(val) && val >= 0) {
                        onChangeQuantity(item.id, val);
                      }
                    }}
                    className="h-8 w-14 rounded-lg border border-slate-200 bg-white text-center text-sm font-bold text-slate-900 focus:border-violet-500 focus:outline-none"
                  />
                  <button
                    type="button"
                    aria-label={`เพิ่มจำนวน ${item.name}`}
                    onClick={() => onChangeQuantity(item.id, stepQuantity(item.quantity, 1))}
                    className="flex h-8 w-8 items-center justify-center rounded-lg border border-slate-200 bg-white text-slate-700 hover:bg-violet-50 hover:text-violet-700"
                  >
                    <ChevronUp className="h-4 w-4" />
                  </button>
                  {item.unit && (
                    <span className="max-w-14 truncate pl-1 text-xs font-medium text-slate-600">
                      {item.unit}
                    </span>
                  )}
                  <button
                    type="button"
                    aria-label={`ลบ ${item.name}`}
                    onClick={() => onRemove(item.id)}
                    className="ml-0.5 flex h-8 w-8 items-center justify-center rounded-lg text-slate-400 hover:bg-red-50 hover:text-red-600"
                  >
                    <Trash2 className="h-4 w-4" />
                  </button>
                </div>
              </li>
            );
          })}
        </ul>
      )}

      <form
        onSubmit={handleSubmit}
        className="grid grid-cols-1 gap-2 sm:grid-cols-[1fr_84px_104px_auto]"
      >
        <input
          type="text"
          placeholder="ชื่อวัตถุดิบเพิ่มเติม เช่น ต้นหอม"
          value={name}
          onChange={(e) => setName(e.target.value)}
          className="h-10 rounded-xl border border-slate-300 bg-white px-3 text-sm focus:border-violet-500 focus:outline-none"
        />
        <input
          type="number"
          min={0.1}
          step="any"
          placeholder="จำนวน"
          aria-label="จำนวนรายการเพิ่มเอง"
          value={qtyText}
          onChange={(e) => setQtyText(e.target.value)}
          className="h-10 rounded-xl border border-slate-300 bg-white px-3 text-center text-sm focus:border-violet-500 focus:outline-none"
        />
        <input
          type="text"
          placeholder="หน่วย (ถ้ามี)"
          value={unit}
          onChange={(e) => setUnit(e.target.value)}
          className="h-10 rounded-xl border border-slate-300 bg-white px-3 text-sm focus:border-violet-500 focus:outline-none"
        />
        <button
          type="submit"
          disabled={!name.trim()}
          className="inline-flex h-10 items-center justify-center gap-1 rounded-xl bg-violet-600 px-3.5 text-xs font-semibold text-white hover:bg-violet-700 disabled:opacity-40"
        >
          <Plus className="h-4 w-4" />
          เพิ่มรายการ
        </button>
      </form>
    </div>
  );
}
