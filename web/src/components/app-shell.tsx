'use client';

import { useCallback, useEffect, useState } from 'react';
import { useRouter } from 'next/navigation';
import {
  CalendarDays,
  CheckSquare,
  LogOut,
  RefreshCw,
  ShieldCheck,
  StickyNote,
} from 'lucide-react';
import { apiFetch } from '@/lib/client-api';
import type { Role } from '@/lib/domain/auth-schemas';
import type { WireNote, WireTask } from '@/lib/domain/sync-schemas';
import { TasksPanel } from '@/components/tasks-panel';
import { SchedulePanel } from '@/components/schedule-panel';
import { NotesPanel } from '@/components/notes-panel';
import { AdminWhitelistPanel } from '@/components/admin-whitelist-panel';

type TabKey = 'tasks' | 'schedule' | 'notes' | 'admin';

interface SessionUser {
  email: string;
  role: Role;
}

export function AppShell() {
  const router = useRouter();
  const [user, setUser] = useState<SessionUser | null>(null);
  const [tab, setTab] = useState<TabKey>('tasks');
  const [tasks, setTasks] = useState<WireTask[]>([]);
  const [notes, setNotes] = useState<WireNote[]>([]);
  const [loading, setLoading] = useState(true);
  const [syncing, setSyncing] = useState(false);

  const loadData = useCallback(async () => {
    setSyncing(true);
    try {
      const [tasksRes, notesRes] = await Promise.all([
        apiFetch<{ tasks: WireTask[] }>('/api/tasks'),
        apiFetch<{ notes: WireNote[] }>('/api/notes'),
      ]);
      setTasks(tasksRes.tasks);
      setNotes(notesRes.notes);
    } finally {
      setSyncing(false);
    }
  }, []);

  useEffect(() => {
    let active = true;
    async function boot() {
      try {
        const me = await apiFetch<{ user: SessionUser | null }>('/api/auth/me', undefined, false);
        if (!active) return;
        if (!me.user) {
          router.replace('/login');
          return;
        }
        setUser(me.user);
        await loadData();
      } catch {
        if (active) router.replace('/login');
      } finally {
        if (active) setLoading(false);
      }
    }
    void boot();
    return () => {
      active = false;
    };
  }, [loadData, router]);

  async function handleLogout() {
    await apiFetch('/api/auth/logout', { method: 'POST', body: '{}' }).catch(() => undefined);
    router.replace('/login');
  }

  if (loading || !user) {
    return (
      <div className="flex min-h-screen items-center justify-center text-sm text-slate-500">
        กำลังโหลด Put &amp; Track...
      </div>
    );
  }

  const tabs: Array<{ key: TabKey; label: string; icon: typeof CheckSquare }> = [
    { key: 'tasks', label: 'งาน', icon: CheckSquare },
    { key: 'schedule', label: 'ตารางเวลา', icon: CalendarDays },
    { key: 'notes', label: 'โน้ต', icon: StickyNote },
    ...(user.role === 'ADMIN'
      ? [{ key: 'admin' as const, label: 'Whitelist', icon: ShieldCheck }]
      : []),
  ];

  return (
    <div className="min-h-screen bg-slate-50">
      <header className="sticky top-0 z-20 border-b border-slate-200 bg-white/95 backdrop-blur">
        <div className="mx-auto flex max-w-5xl items-center justify-between gap-3 px-4 py-3">
          <div className="flex items-center gap-2.5">
            <img src="/icon.png" alt="Put & Track" className="h-9 w-9 rounded-lg" />
            <div>
              <h1 className="text-base font-bold text-slate-900">Put &amp; Track</h1>
              <p className="text-xs text-slate-500">
                {user.email} {user.role === 'ADMIN' ? '• ADMIN' : ''}
              </p>
            </div>
          </div>

          <div className="flex items-center gap-2">
            <button
              type="button"
              onClick={() => void loadData()}
              disabled={syncing}
              className="inline-flex items-center gap-1.5 rounded-lg border border-slate-200 bg-white px-3 py-1.5 text-xs font-medium text-slate-700 hover:bg-slate-50"
            >
              <RefreshCw className={`h-3.5 w-3.5 ${syncing ? 'animate-spin' : ''}`} />
              ซิงค์
            </button>
            <button
              type="button"
              onClick={() => void handleLogout()}
              className="inline-flex items-center gap-1.5 rounded-lg border border-slate-200 bg-white px-3 py-1.5 text-xs font-medium text-slate-700 hover:bg-red-50 hover:text-red-600"
            >
              <LogOut className="h-3.5 w-3.5" />
              ออก
            </button>
          </div>
        </div>

        <nav className="mx-auto flex max-w-5xl gap-1 overflow-x-auto px-4 pb-2">
          {tabs.map(({ key, label, icon: Icon }) => {
            const activeTab = tab === key;
            return (
              <button
                key={key}
                type="button"
                onClick={() => setTab(key)}
                className={`inline-flex items-center gap-1.5 rounded-xl px-3.5 py-2 text-sm font-medium transition ${
                  activeTab
                    ? 'bg-sky-600 text-white shadow-xs'
                    : 'text-slate-600 hover:bg-slate-100'
                }`}
              >
                <Icon className="h-4 w-4" />
                {label}
              </button>
            );
          })}
        </nav>
      </header>

      <main className="mx-auto max-w-5xl px-4 py-6">
        {tab === 'tasks' && <TasksPanel tasks={tasks} onChanged={loadData} />}
        {tab === 'schedule' && <SchedulePanel tasks={tasks} onChanged={loadData} />}
        {tab === 'notes' && <NotesPanel notes={notes} onChanged={loadData} />}
        {tab === 'admin' && user.role === 'ADMIN' && <AdminWhitelistPanel />}
      </main>
    </div>
  );
}
