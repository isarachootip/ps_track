'use client';

import { useCallback, useEffect, useState, type FormEvent } from 'react';
import { Plus, ShieldCheck } from 'lucide-react';
import { apiFetch, ClientApiError } from '@/lib/client-api';
import type { Role } from '@/lib/domain/auth-schemas';
import { WhitelistList, type WhitelistRow } from '@/components/whitelist-list';

const INPUT_CLASS =
  'rounded-xl border border-slate-300 bg-white px-3.5 py-2.5 text-base sm:text-sm focus:border-sky-500 focus:outline-none';

export function AdminWhitelistPanel() {
  const [entries, setEntries] = useState<WhitelistRow[]>([]);
  const [email, setEmail] = useState('');
  const [role, setRole] = useState<Role>('USER');
  const [note, setNote] = useState('');
  const [error, setError] = useState<string | null>(null);
  const [submitting, setSubmitting] = useState(false);

  const load = useCallback(async () => {
    try {
      const res = await apiFetch<{ entries: WhitelistRow[] }>('/api/admin/whitelist');
      setEntries(res.entries);
    } catch (err) {
      setError(err instanceof ClientApiError ? err.message : 'โหลดรายการไม่สำเร็จ');
    }
  }, []);

  useEffect(() => {
    void load();
  }, [load]);

  async function handleAdd(e: FormEvent) {
    e.preventDefault();
    setError(null);
    setSubmitting(true);
    try {
      await apiFetch('/api/admin/whitelist', {
        method: 'POST',
        body: JSON.stringify({ email, role, note: note.trim() || null }),
      });
      setEmail('');
      setNote('');
      setRole('USER');
      await load();
    } catch (err) {
      setError(err instanceof ClientApiError ? err.message : 'เพิ่มอีเมลไม่สำเร็จ');
    } finally {
      setSubmitting(false);
    }
  }

  async function toggleActive(row: WhitelistRow) {
    setError(null);
    try {
      await apiFetch(`/api/admin/whitelist/${row.id}`, {
        method: 'PATCH',
        body: JSON.stringify({ isActive: !row.isActive }),
      });
      await load();
    } catch (err) {
      setError(err instanceof ClientApiError ? err.message : 'อัปเดตสิทธิ์ไม่สำเร็จ');
    }
  }

  async function handleDelete(id: string) {
    setError(null);
    try {
      await apiFetch(`/api/admin/whitelist/${id}`, { method: 'DELETE' });
      await load();
    } catch (err) {
      setError(err instanceof ClientApiError ? err.message : 'ลบรายการไม่สำเร็จ');
    }
  }

  return (
    <section className="space-y-4">
      <div className="rounded-2xl border border-slate-200 bg-white p-4 shadow-2xs sm:p-5">
        <div className="mb-4 flex items-center gap-2">
          <ShieldCheck className="h-5 w-5 text-sky-600" />
          <h2 className="text-base font-bold text-slate-900">จัดการ Whitelist Email</h2>
        </div>

        {error && (
          <div className="mb-4 rounded-xl border border-red-200 bg-red-50 px-3 py-2 text-sm text-red-700">
            {error}
          </div>
        )}

        <form onSubmit={handleAdd} className="grid gap-3 md:grid-cols-[1fr_130px_1fr_auto]">
          <input
            type="email"
            required
            placeholder="user@gmail.com"
            value={email}
            onChange={(e) => setEmail(e.target.value)}
            className={INPUT_CLASS}
          />
          <select
            value={role}
            onChange={(e) => setRole(e.target.value as Role)}
            className={INPUT_CLASS}
          >
            <option value="USER">USER</option>
            <option value="ADMIN">ADMIN</option>
          </select>
          <input
            placeholder="หมายเหตุ (ถ้ามี)"
            value={note}
            onChange={(e) => setNote(e.target.value)}
            className={INPUT_CLASS}
          />
          <button
            type="submit"
            disabled={submitting}
            className="inline-flex min-h-11 items-center justify-center gap-1.5 rounded-xl bg-sky-600 px-4 py-2 text-sm font-semibold text-white hover:bg-sky-700 disabled:opacity-60"
          >
            <Plus className="h-4 w-4" />
            เพิ่ม
          </button>
        </form>
      </div>

      <WhitelistList
        entries={entries}
        onToggleActive={(row) => void toggleActive(row)}
        onDelete={(id) => void handleDelete(id)}
      />
    </section>
  );
}
