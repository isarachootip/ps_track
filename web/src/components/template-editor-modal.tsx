'use client';

import { useState, type FormEvent } from 'react';
import { apiFetch, ClientApiError } from '@/lib/client-api';
import type { AdminPersonalTemplate } from '@/lib/domain/personal-template-schemas';
import { ModalSheet } from '@/components/modal-sheet';
import { TemplateEmailPicker } from '@/components/template-email-picker';
import {
  TemplateEditorItems,
  type EditableTemplateItemRow,
} from '@/components/template-editor-items';

interface TemplateEditorModalProps {
  template: AdminPersonalTemplate | null;
  availableEmails: string[];
  onClose: () => void;
  onSaved: () => void;
}

const INPUT_CLASS =
  'w-full rounded-xl border border-slate-300 bg-white px-3 py-2 text-sm focus:border-violet-500 focus:outline-none';

export function TemplateEditorModal({
  template,
  availableEmails,
  onClose,
  onSaved,
}: TemplateEditorModalProps) {
  const [code, setCode] = useState(template?.code ?? '');
  const [name, setName] = useState(template?.name ?? 'สั่งวัตถุดิบ');
  const [category, setCategory] = useState(template?.category ?? 'สั่งวัตถุดิบ');
  const [description, setDescription] = useState(template?.description ?? '');
  const [isActive, setIsActive] = useState(template?.isActive ?? true);
  const [assignedEmails, setAssignedEmails] = useState<string[]>(
    template?.assignedEmails ?? [],
  );
  const [rows, setRows] = useState<EditableTemplateItemRow[]>(() =>
    template && template.items.length > 0
      ? template.items.map((item) => ({
          key: item.id,
          id: item.id,
          name: item.name,
          defaultQty: String(item.defaultQty),
          unit: item.unit,
          step: String(item.step),
        }))
      : [{ key: 'init-0', name: 'ปลาดอลลี่', defaultQty: '4', unit: 'กิโล', step: '1' }],
  );
  const [error, setError] = useState<string | null>(null);
  const [saving, setSaving] = useState(false);

  function toggleEmail(email: string) {
    setAssignedEmails((prev) =>
      prev.includes(email) ? prev.filter((e) => e !== email) : [...prev, email],
    );
  }

  async function handleSubmit(e: FormEvent) {
    e.preventDefault();
    setError(null);
    setSaving(true);
    try {
      const payload = {
        code: code.trim(),
        name: name.trim(),
        category: category.trim() || 'สั่งวัตถุดิบ',
        description: description.trim() || null,
        isActive,
        assignedEmails,
        items: rows.map((row) => ({
          ...(row.id ? { id: row.id } : {}),
          name: row.name.trim(),
          defaultQty: Number(row.defaultQty),
          unit: row.unit.trim(),
          step: Number(row.step) || 1,
        })),
      };

      const url = template ? `/api/admin/templates/${template.id}` : '/api/admin/templates';
      await apiFetch(url, {
        method: template ? 'PATCH' : 'POST',
        body: JSON.stringify(payload),
      });
      onSaved();
      onClose();
    } catch (err) {
      setError(err instanceof ClientApiError ? err.message : 'บันทึก Template ไม่สำเร็จ');
    } finally {
      setSaving(false);
    }
  }

  return (
    <ModalSheet
      title={template ? `แก้ไข Template (${template.code})` : 'สร้าง Template ใหม่'}
      size="wide"
      onClose={onClose}
    >
      <form onSubmit={handleSubmit} className="space-y-4">
        {error && (
          <div className="rounded-xl border border-red-200 bg-red-50 px-3 py-2 text-sm text-red-700">
            {error}
          </div>
        )}

        <div className="grid grid-cols-1 gap-3 sm:grid-cols-2 lg:grid-cols-[1fr_1.5fr_1fr_auto]">
          <div>
            <label className="mb-1 block text-xs font-semibold text-slate-700">
              รหัส Template *
            </label>
            <input
              required
              placeholder="เช่น Raw1"
              value={code}
              onChange={(e) => setCode(e.target.value)}
              className={INPUT_CLASS}
            />
          </div>
          <div>
            <label className="mb-1 block text-xs font-semibold text-slate-700">
              ชื่อ Template *
            </label>
            <input
              required
              placeholder="เช่น สั่งวัตถุดิบ"
              value={name}
              onChange={(e) => setName(e.target.value)}
              className={INPUT_CLASS}
            />
          </div>
          <div>
            <label className="mb-1 block text-xs font-semibold text-slate-700">หมวดหมู่</label>
            <input
              placeholder="สั่งวัตถุดิบ"
              value={category}
              onChange={(e) => setCategory(e.target.value)}
              className={INPUT_CLASS}
            />
          </div>
          <div className="flex items-end pb-2">
            <label className="inline-flex cursor-pointer items-center gap-2 text-sm font-medium whitespace-nowrap text-slate-700">
              <input
                type="checkbox"
                checked={isActive}
                onChange={(e) => setIsActive(e.target.checked)}
                className="h-4 w-4 rounded accent-violet-600"
              />
              เปิดใช้งาน Template นี้
            </label>
          </div>
        </div>

        <div>
          <label className="mb-1 block text-xs font-semibold text-slate-700">
            คำอธิบาย (ถ้ามี)
          </label>
          <input
            placeholder="รายละเอียดเพิ่มเติม..."
            value={description}
            onChange={(e) => setDescription(e.target.value)}
            className={INPUT_CLASS}
          />
        </div>

        <TemplateEditorItems rows={rows} onChange={setRows} />

        <TemplateEmailPicker
          availableEmails={availableEmails}
          selectedEmails={assignedEmails}
          onToggle={toggleEmail}
        />

        <div className="flex justify-end gap-2 pt-2">
          <button
            type="button"
            onClick={onClose}
            className="rounded-xl border border-slate-200 px-4 py-2 text-sm font-semibold text-slate-600 hover:bg-slate-50"
          >
            ยกเลิก
          </button>
          <button
            type="submit"
            disabled={saving}
            className="rounded-xl bg-violet-600 px-5 py-2 text-sm font-semibold text-white hover:bg-violet-700 disabled:opacity-60"
          >
            {saving ? 'กำลังบันทึก...' : 'บันทึก Template'}
          </button>
        </div>
      </form>
    </ModalSheet>
  );
}
