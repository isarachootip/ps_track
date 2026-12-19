'use client';

import { useState } from 'react';
import { ClipboardList, ShieldCheck } from 'lucide-react';
import { AdminTemplatesPanel } from '@/components/admin-templates-panel';
import { AdminWhitelistPanel } from '@/components/admin-whitelist-panel';

type AdminSubTab = 'templates' | 'whitelist';

interface AdminHubPanelProps {
  onTemplatesChanged?: () => void;
}

export function AdminHubPanel({ onTemplatesChanged }: AdminHubPanelProps) {
  const [subTab, setSubTab] = useState<AdminSubTab>('templates');

  return (
    <div className="space-y-4">
      <div className="inline-flex rounded-xl border border-slate-200 bg-white p-1 shadow-2xs">
        <button
          type="button"
          onClick={() => setSubTab('templates')}
          className={`inline-flex items-center gap-1.5 rounded-lg px-3.5 py-2 text-sm font-semibold transition ${
            subTab === 'templates'
              ? 'bg-violet-600 text-white'
              : 'text-slate-600 hover:bg-slate-100'
          }`}
        >
          <ClipboardList className="h-4 w-4" />
          Personal Templates
        </button>
        <button
          type="button"
          onClick={() => setSubTab('whitelist')}
          className={`inline-flex items-center gap-1.5 rounded-lg px-3.5 py-2 text-sm font-semibold transition ${
            subTab === 'whitelist'
              ? 'bg-sky-600 text-white'
              : 'text-slate-600 hover:bg-slate-100'
          }`}
        >
          <ShieldCheck className="h-4 w-4" />
          Whitelist Email
        </button>
      </div>

      {subTab === 'templates' ? (
        <AdminTemplatesPanel onTemplatesChanged={onTemplatesChanged} />
      ) : (
        <AdminWhitelistPanel />
      )}
    </div>
  );
}
