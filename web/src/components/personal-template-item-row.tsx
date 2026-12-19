'use client';

import { ChevronDown, ChevronUp } from 'lucide-react';
import { formatQuantity, stepQuantity } from '@/lib/domain/personal-template-format';
import type { WirePersonalTemplateItem } from '@/lib/domain/personal-template-schemas';

interface PersonalTemplateItemRowProps {
  item: WirePersonalTemplateItem;
  quantity: number;
  onChange: (nextQty: number) => void;
}

export function PersonalTemplateItemRow({
  item,
  quantity,
  onChange,
}: PersonalTemplateItemRowProps) {
  const isZero = quantity <= 0;

  return (
    <li
      className={`flex items-center justify-between gap-3 py-3 transition ${
        isZero ? 'opacity-45' : ''
      }`}
    >
      <div className="min-w-0">
        <p className="truncate text-sm font-semibold text-slate-900">{item.name}</p>
        {quantity !== item.defaultQty && (
          <p className="text-xs text-violet-600">
            ค่าเริ่มต้น {formatQuantity(item.defaultQty)} {item.unit}
          </p>
        )}
      </div>

      <div className="flex shrink-0 items-center gap-1.5">
        <button
          type="button"
          aria-label={`ลดจำนวน ${item.name}`}
          onClick={() => onChange(stepQuantity(quantity, -item.step))}
          className="flex h-9 w-9 items-center justify-center rounded-xl border border-slate-200 bg-slate-50 text-slate-700 hover:bg-violet-50 hover:text-violet-700 active:scale-95"
        >
          <ChevronDown className="h-5 w-5" />
        </button>
        <input
          type="number"
          min={0}
          step="any"
          aria-label={`จำนวน ${item.name}`}
          value={formatQuantity(quantity)}
          onChange={(e) => {
            const val = Number(e.target.value);
            if (Number.isFinite(val) && val >= 0) onChange(val);
          }}
          className="h-9 w-16 rounded-xl border border-slate-200 bg-white text-center text-sm font-bold text-slate-900 focus:border-violet-500 focus:outline-none"
        />
        <button
          type="button"
          aria-label={`เพิ่มจำนวน ${item.name}`}
          onClick={() => onChange(stepQuantity(quantity, item.step))}
          className="flex h-9 w-9 items-center justify-center rounded-xl border border-slate-200 bg-slate-50 text-slate-700 hover:bg-violet-50 hover:text-violet-700 active:scale-95"
        >
          <ChevronUp className="h-5 w-5" />
        </button>
        <span className="w-12 text-xs font-medium text-slate-600">{item.unit}</span>
      </div>
    </li>
  );
}
