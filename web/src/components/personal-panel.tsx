'use client';

import { useEffect, useMemo, useState } from 'react';
import { Check, ClipboardList, Copy, RefreshCw, RotateCcw, Share2 } from 'lucide-react';
import { formatTemplateOrderText } from '@/lib/domain/personal-template-format';
import type { WirePersonalTemplate } from '@/lib/domain/personal-template-schemas';
import { loadPersonalDraft, savePersonalDraft } from '@/lib/personal-draft-storage';
import { PersonalTemplateItemRow } from '@/components/personal-template-item-row';

interface PersonalPanelProps {
  templates: WirePersonalTemplate[];
  onRefresh: () => void;
}

export function PersonalPanel({ templates, onRefresh }: PersonalPanelProps) {
  const [selectedId, setSelectedId] = useState<string>('');
  const [drafts, setDrafts] = useState<Record<string, Record<string, number>>>({});
  const [copied, setCopied] = useState(false);

  const activeTemplate = useMemo(
    () => templates.find((t) => t.id === selectedId) ?? templates[0] ?? null,
    [templates, selectedId],
  );

  useEffect(() => {
    if (!activeTemplate) return;
    if (selectedId !== activeTemplate.id) {
      setSelectedId(activeTemplate.id);
    }
    setDrafts((prev) => {
      if (prev[activeTemplate.id]) return prev;
      return { ...prev, [activeTemplate.id]: loadPersonalDraft(activeTemplate.id) };
    });
  }, [activeTemplate, selectedId]);

  if (!activeTemplate) {
    return (
      <section className="rounded-2xl border border-slate-200 bg-white p-8 text-center shadow-2xs">
        <ClipboardList className="mx-auto mb-3 h-10 w-10 text-violet-400" />
        <h2 className="text-base font-bold text-slate-900">ยังไม่มี Template ส่วนตัว</h2>
        <p className="mt-1 text-sm text-slate-500">
          ผู้ดูแลระบบสามารถตั้งค่า Template (เช่น สั่งวัตถุดิบ Raw1) และกำหนดให้บัญชีของคุณได้ที่หน้าจัดการ
        </p>
        <button
          type="button"
          onClick={onRefresh}
          className="mt-4 inline-flex items-center gap-1.5 rounded-xl bg-violet-600 px-4 py-2 text-sm font-semibold text-white hover:bg-violet-700"
        >
          <RefreshCw className="h-4 w-4" />
          ซิงค์ข้อมูล
        </button>
      </section>
    );
  }

  const currentDraft = drafts[activeTemplate.id] ?? {};
  const previewText = formatTemplateOrderText(activeTemplate, currentDraft);

  function setItemQty(itemId: string, nextQty: number) {
    if (!activeTemplate) return;
    const clamped = Math.round(Math.max(0, nextQty) * 1000) / 1000;
    const updated = { ...currentDraft, [itemId]: clamped };
    savePersonalDraft(activeTemplate.id, updated);
    setDrafts((prev) => ({ ...prev, [activeTemplate.id]: updated }));
  }

  function handleReset() {
    if (!activeTemplate) return;
    savePersonalDraft(activeTemplate.id, {});
    setDrafts((prev) => ({ ...prev, [activeTemplate.id]: {} }));
  }

  async function handleCopy() {
    if (!previewText) return;
    await navigator.clipboard.writeText(previewText);
    setCopied(true);
    setTimeout(() => setCopied(false), 1800);
  }

  async function handleShare() {
    if (!previewText || !activeTemplate) return;
    if (typeof navigator !== 'undefined' && navigator.share) {
      try {
        await navigator.share({
          title: `${activeTemplate.name} (${activeTemplate.code})`,
          text: previewText,
        });
        return;
      } catch {
        // Fallback to copy if share cancelled/unsupported.
      }
    }
    await handleCopy();
  }

  return (
    <section className="space-y-4">
      <div className="flex flex-wrap items-center gap-2">
        {templates.map((tpl) => (
          <button
            key={tpl.id}
            type="button"
            onClick={() => setSelectedId(tpl.id)}
            className={`rounded-xl px-3.5 py-2 text-sm font-semibold transition ${
              tpl.id === activeTemplate.id
                ? 'bg-violet-600 text-white shadow-xs'
                : 'border border-slate-200 bg-white text-slate-700 hover:bg-violet-50'
            }`}
          >
            {tpl.code} • {tpl.name}
          </button>
        ))}
      </div>

      <div className="rounded-2xl border border-slate-200 bg-white p-4 shadow-2xs sm:p-5">
        <div className="mb-3 flex flex-wrap items-center justify-between gap-2 border-b border-slate-100 pb-3">
          <div>
            <h2 className="text-base font-bold text-slate-900">
              {activeTemplate.name}{' '}
              <span className="rounded-md bg-violet-100 px-2 py-0.5 text-xs font-semibold text-violet-700">
                {activeTemplate.code}
              </span>
            </h2>
            {activeTemplate.description && (
              <p className="mt-0.5 text-xs text-slate-500">{activeTemplate.description}</p>
            )}
          </div>
          <button
            type="button"
            onClick={handleReset}
            className="inline-flex items-center gap-1 rounded-xl border border-slate-200 px-3 py-1.5 text-xs font-medium text-slate-600 hover:bg-slate-50"
          >
            <RotateCcw className="h-3.5 w-3.5" />
            รีเซ็ตค่าเริ่มต้น
          </button>
        </div>

        <ul className="divide-y divide-slate-100">
          {activeTemplate.items.map((item) => (
            <PersonalTemplateItemRow
              key={item.id}
              item={item}
              quantity={currentDraft[item.id] ?? item.defaultQty}
              onChange={(next) => setItemQty(item.id, next)}
            />
          ))}
        </ul>

        <div className="mt-4 flex flex-wrap items-center gap-2 border-t border-slate-100 pt-4">
          <button
            type="button"
            disabled={!previewText}
            onClick={() => void handleCopy()}
            className="inline-flex flex-1 items-center justify-center gap-1.5 rounded-xl bg-violet-600 px-4 py-2.5 text-sm font-semibold text-white hover:bg-violet-700 disabled:opacity-40"
          >
            {copied ? <Check className="h-4 w-4" /> : <Copy className="h-4 w-4" />}
            {copied ? 'คัดลอกแล้ว!' : 'คัดลอกข้อความ'}
          </button>
          <button
            type="button"
            disabled={!previewText}
            onClick={() => void handleShare()}
            className="inline-flex items-center justify-center gap-1.5 rounded-xl border border-violet-200 bg-violet-50 px-4 py-2.5 text-sm font-semibold text-violet-700 hover:bg-violet-100 disabled:opacity-40"
          >
            <Share2 className="h-4 w-4" />
            แชร์
          </button>
        </div>

        {previewText && (
          <pre className="mt-3 whitespace-pre-wrap rounded-xl bg-slate-50 p-3 font-sans text-xs text-slate-700">
            {previewText}
          </pre>
        )}
      </div>
    </section>
  );
}
