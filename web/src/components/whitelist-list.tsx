'use client';

import { Trash2 } from 'lucide-react';
import type { Role } from '@/lib/domain/auth-schemas';

export interface WhitelistRow {
  id: string;
  email: string;
  role: Role;
  isActive: boolean;
  note: string | null;
}

interface WhitelistListProps {
  entries: WhitelistRow[];
  onToggleActive: (row: WhitelistRow) => void;
  onDelete: (id: string) => void;
}

export function WhitelistList({ entries, onToggleActive, onDelete }: WhitelistListProps) {
  return (
    <>
      <div className="space-y-2.5 md:hidden">
        {entries.map((row) => (
          <div
            key={row.id}
            className="rounded-2xl border border-slate-200 bg-white p-4 shadow-2xs"
          >
            <div className="flex items-start justify-between gap-2">
              <div className="min-w-0">
                <p className="truncate font-semibold text-slate-900">{row.email}</p>
                {row.note && <p className="mt-0.5 text-xs text-slate-500">{row.note}</p>}
              </div>
              <button
                type="button"
                aria-label="ลบอีเมล"
                onClick={() => onDelete(row.id)}
                className="-mr-1.5 flex h-9 w-9 shrink-0 items-center justify-center rounded-xl text-slate-400 hover:bg-red-50 hover:text-red-600"
              >
                <Trash2 className="h-4 w-4" />
              </button>
            </div>
            <div className="mt-3 flex items-center gap-2">
              <span className="rounded-full bg-slate-100 px-2.5 py-1 text-xs font-medium text-slate-700">
                {row.role}
              </span>
              <button
                type="button"
                onClick={() => onToggleActive(row)}
                className={`min-h-8 rounded-full px-3 py-1 text-xs font-semibold ${
                  row.isActive ? 'bg-emerald-50 text-emerald-700' : 'bg-slate-100 text-slate-500'
                }`}
              >
                {row.isActive ? 'เปิดใช้งาน' : 'ปิดใช้งาน'}
              </button>
            </div>
          </div>
        ))}
      </div>

      <div className="hidden overflow-hidden rounded-2xl border border-slate-200 bg-white shadow-2xs md:block">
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
                    onClick={() => onToggleActive(row)}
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
                    aria-label="ลบอีเมล"
                    onClick={() => onDelete(row.id)}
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
    </>
  );
}
