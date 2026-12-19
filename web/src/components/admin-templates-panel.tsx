'use client';

import { useCallback, useEffect, useState } from 'react';
import { ClipboardList, Pencil, Plus, Trash2, Users } from 'lucide-react';
import { apiFetch, ClientApiError } from '@/lib/client-api';
import { formatQuantity } from '@/lib/domain/personal-template-format';
import type { AdminPersonalTemplate } from '@/lib/domain/personal-template-schemas';
import { TemplateEditorModal } from '@/components/template-editor-modal';
import type { WhitelistRow } from '@/components/whitelist-list';

interface AdminTemplatesPanelProps {
  onTemplatesChanged?: () => void;
}

export function AdminTemplatesPanel({ onTemplatesChanged }: AdminTemplatesPanelProps) {
  const [templates, setTemplates] = useState<AdminPersonalTemplate[]>([]);
  const [whitelistEmails, setWhitelistEmails] = useState<string[]>([]);
  const [editing, setEditing] = useState<AdminPersonalTemplate | 'new' | null>(null);
  const [error, setError] = useState<string | null>(null);

  const load = useCallback(async () => {
    try {
      const [tplRes, wlRes] = await Promise.all([
        apiFetch<{ templates: AdminPersonalTemplate[] }>('/api/admin/templates'),
        apiFetch<{ entries: WhitelistRow[] }>('/api/admin/whitelist'),
      ]);
      setTemplates(tplRes.templates);
      setWhitelistEmails(wlRes.entries.filter((e) => e.isActive).map((e) => e.email));
      setError(null);
    } catch (err) {
      setError(err instanceof ClientApiError ? err.message : 'โหลดรายการ Template ไม่สำเร็จ');
    }
  }, []);

  useEffect(() => {
    void load();
  }, [load]);

  async function handleDelete(tpl: AdminPersonalTemplate) {
    if (!window.confirm(`ต้องการลบ Template "${tpl.code} - ${tpl.name}" ใช่หรือไม่?`)) return;
    try {
      await apiFetch(`/api/admin/templates/${tpl.id}`, { method: 'DELETE' });
      await load();
      onTemplatesChanged?.();
    } catch (err) {
      setError(err instanceof ClientApiError ? err.message : 'ลบ Template ไม่สำเร็จ');
    }
  }

  return (
    <section className="space-y-4">
      <div className="flex flex-wrap items-center justify-between gap-2 rounded-2xl border border-slate-200 bg-white p-4 shadow-2xs">
        <div className="flex items-center gap-2">
          <ClipboardList className="h-5 w-5 text-violet-600" />
          <div>
            <h2 className="text-base font-bold text-slate-900">จัดการ Personal Templates</h2>
            <p className="text-xs text-slate-500">
              ตั้งค่า Template ส่วนตัว (เช่น Raw1 สั่งวัตถุดิบ) และกำหนดให้แต่ละบัญชี
            </p>
          </div>
        </div>
        <button
          type="button"
          onClick={() => setEditing('new')}
          className="inline-flex items-center gap-1.5 rounded-xl bg-violet-600 px-4 py-2 text-sm font-semibold text-white hover:bg-violet-700"
        >
          <Plus className="h-4 w-4" />
          สร้าง Template
        </button>
      </div>

      {error && (
        <div className="rounded-xl border border-red-200 bg-red-50 px-3 py-2 text-sm text-red-700">
          {error}
        </div>
      )}

      {templates.length === 0 ? (
        <div className="rounded-2xl border border-dashed border-slate-300 bg-white p-8 text-center text-sm text-slate-500">
          ยังไม่มี Template กดปุ่ม &ldquo;สร้าง Template&rdquo; เพื่อเริ่มตั้งค่า (เช่น Raw1)
        </div>
      ) : (
        <div className="grid gap-3 md:grid-cols-2">
          {templates.map((tpl) => (
            <div
              key={tpl.id}
              className="rounded-2xl border border-slate-200 bg-white p-4 shadow-2xs space-y-3"
            >
              <div className="flex items-start justify-between gap-2">
                <div className="min-w-0">
                  <div className="flex items-center gap-2">
                    <span className="rounded-md bg-violet-100 px-2 py-0.5 text-xs font-bold text-violet-700">
                      {tpl.code}
                    </span>
                    <h3 className="truncate text-sm font-bold text-slate-900">{tpl.name}</h3>
                    {!tpl.isActive && (
                      <span className="rounded-md bg-slate-100 px-2 py-0.5 text-[11px] text-slate-500">
                        ปิดใช้งาน
                      </span>
                    )}
                  </div>
                  {tpl.description && (
                    <p className="mt-1 text-xs text-slate-500">{tpl.description}</p>
                  )}
                </div>
                <div className="flex shrink-0 items-center gap-1">
                  <button
                    type="button"
                    onClick={() => setEditing(tpl)}
                    aria-label="แก้ไข Template"
                    className="rounded-lg p-1.5 text-slate-500 hover:bg-slate-100 hover:text-violet-700"
                  >
                    <Pencil className="h-4 w-4" />
                  </button>
                  <button
                    type="button"
                    onClick={() => void handleDelete(tpl)}
                    aria-label="ลบ Template"
                    className="rounded-lg p-1.5 text-slate-500 hover:bg-red-50 hover:text-red-600"
                  >
                    <Trash2 className="h-4 w-4" />
                  </button>
                </div>
              </div>

              <div className="flex flex-wrap gap-1.5">
                {tpl.items.slice(0, 5).map((item) => (
                  <span
                    key={item.id}
                    className="rounded-lg bg-slate-100 px-2 py-0.5 text-xs text-slate-700"
                  >
                    {item.name} {formatQuantity(item.defaultQty)} {item.unit}
                  </span>
                ))}
                {tpl.items.length > 5 && (
                  <span className="rounded-lg bg-slate-100 px-2 py-0.5 text-xs text-slate-500">
                    +{tpl.items.length - 5} รายการ
                  </span>
                )}
              </div>

              <div className="flex items-center gap-1.5 border-t border-slate-100 pt-2 text-xs text-slate-500">
                <Users className="h-3.5 w-3.5 shrink-0" />
                <span className="truncate">
                  {tpl.assignedEmails.length > 0
                    ? tpl.assignedEmails.join(', ')
                    : 'ยังไม่ได้กำหนดให้ผู้ใช้'}
                </span>
              </div>
            </div>
          ))}
        </div>
      )}

      {editing && (
        <TemplateEditorModal
          template={editing === 'new' ? null : editing}
          availableEmails={whitelistEmails}
          onClose={() => setEditing(null)}
          onSaved={() => {
            void load();
            onTemplatesChanged?.();
          }}
        />
      )}
    </section>
  );
}
