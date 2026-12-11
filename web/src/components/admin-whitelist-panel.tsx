'use client';

import { useCallback, useEffect, useState, type FormEvent } from 'react';
import { Plus, Trash2, ShieldCheck } from 'lucide-react';
import { apiFetch, ClientApiError } from '@/lib/client-api';
import type { Role } from '@/lib/domain/auth-schemas';

interface WhitelistRow {
  id: string;
  email: string;
  role: Role;
  isActive: boolean;
  note: string | null;
}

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
    <section className="space-y-5">
      <div className="rounded-2xl border border-slate-200 bg-white p-5 shadow-2xs">
        <div className="mb-4 flex items-center gap-2">
          <ShieldCheck className="h-5 w-5 text-sky-600" />
          <h2 className="text-base font-bold text-slate-900">จัดการ Whitelist Email</h2>
        </div>

        {error && (
          <div className="mb-4 rounded-xl border border-red-200 bg-red-50 px-3 py-2 text-sm text-red-700">
            {error}
          </div>
        )}

        <form onSubmit={handleAdd} className="grid gap-3 sm:grid-cols-[1fr_130px_1fr_auto]">
          <input
            type="email"
            required
            placeholder="user@gmail.com"
            value={email}
            onChange={(e) => setEmail(e.target.value)}
            className="rounded-xl border border-slate-300 px-3 py-2 text-sm"
          />
          <select
            value={role}
            onChange={(e) => setRole(e.target.value as Role)}
            className="rounded-xl border border-slate-300 px-3 py-2 text-sm"
          >
            <option value="USER">USER</option>
            <option value="ADMIN">ADMIN</option>
          </select>
          <input
            placeholder="หมายเหตุ (ถ้ามี)"
            value={note}
            onChange={(e) => setNote(e.target.value)}
            className="rounded-xl border border-slate-300 px-3 py-2 text-sm"
          />
          <button
            type="submit"
            disabled={submitting}
            className="inline-flex items-center justify-center gap-1.5 rounded-xl bg-sky-600 px-4 py-2 text-sm font-semibold text-white hover:bg-sky-700 disabled:opacity-60"
          >
            <Plus className="h-4 w-4" />
            เพิ่ม
          </button>
        </form>
      </div>

      <div className="overflow-hidden rounded-2xl border border-slate-200 bg-white shadow-2xs">
        <table className="w-full text-left text-sm">
          <thead className="border-b border-slate-200 bg-slate-50 text-xs text-slate-500">
            <tr>
              <th className="px-4 py-3">อีเมล</th>
              <th className="px-4 py-3">บทบาท</th>
              <th className="px-4 py-3">สถานะ</th>
              <th className="px-4 py-3">หมายเหตุ</th>
              <th className="px-4 py-3 text-right">จัดการ</th>
            </tr>
          </thead>
          <tbody className="divide-y divide-slate-100">
            {entries.map((row) => (
              <tr key={row.id}>
                <td className="px-4 py-3 font-medium text-slate-900">{row.email}</td>
                <td className="px-4 py-3">
                  <span className="rounded-full bg-slate-100 px-2.5 py-0.5 text-xs font-medium text-slate-700">
                    {row.role}
                  </span>
                </td>
                <td className="px-4 py-3">
                  <button
                    type="button"
                    onClick={() => void toggleActive(row)}
                    className={`rounded-full px-2.5 py-0.5 text-xs font-semibold ${
                      row.isActive
                        ? 'bg-emerald-50 text-emerald-700'
                        : 'bg-slate-100 text-slate-500'
                    }`}
                  >
                    {row.isActive ? 'เปิดใช้งาน' : 'ปิดใช้งาน'}
                  </button>
                </td>
                <td className="px-4 py-3 text-xs text-slate-500">{row.note ?? '-'}</td>
                <td className="px-4 py-3 text-right">
                  <button
                    type="button"
                    onClick={() => void handleDelete(row.id)}
                    className="rounded-lg p-1.5 text-slate-400 hover:bg-red-50 hover:text-red-600"
                  >
                    <Trash2 className="h-4 w-4" />
                  </button>
                </td>
              </tr>
            ))}
          </tbody>
        </table>
      </div>
    </section>
  );
}
