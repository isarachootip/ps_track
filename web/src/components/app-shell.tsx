'use client';

import { useCallback, useEffect, useMemo, useState } from 'react';
import { useRouter } from 'next/navigation';
import { CalendarDays, CheckSquare, ClipboardList, ShieldCheck, StickyNote } from 'lucide-react';
import { apiFetch } from '@/lib/client-api';
import { getLocalIsoDate } from '@/lib/domain/date-format';
import type { Role } from '@/lib/domain/auth-schemas';
import type { WirePersonalTemplate } from '@/lib/domain/personal-template-schemas';
import type { WireNote, WireTask } from '@/lib/domain/sync-schemas';
import { AdminHubPanel } from '@/components/admin-hub-panel';
import { AppHeader } from '@/components/app-header';
import { MobileBottomNav, type NavTabItem } from '@/components/mobile-bottom-nav';
import { NoteModal } from '@/components/note-modal';
import { NotesPanel } from '@/components/notes-panel';
import { PersonalPanel } from '@/components/personal-panel';
import { SchedulePanel } from '@/components/schedule-panel';
import { TaskModal } from '@/components/task-modal';
import { TasksPanel } from '@/components/tasks-panel';

type TabKey = 'tasks' | 'schedule' | 'notes' | 'personal' | 'admin';

interface SessionUser {
  email: string;
  role: Role;
}

const MOBILE_TITLES: Record<TabKey, string> = {
  tasks: 'Put & Track',
  schedule: 'ตารางเวลา',
  notes: 'โน้ตด่วน',
  personal: 'ส่วนตัว',
  admin: 'จัดการระบบ',
};

export function AppShell() {
  const router = useRouter();
  const [user, setUser] = useState<SessionUser | null>(null);
  const [tab, setTab] = useState<TabKey>('tasks');
  const [selectedDate, setSelectedDate] = useState<string>(() => getLocalIsoDate());
  const [tasks, setTasks] = useState<WireTask[]>([]);
  const [notes, setNotes] = useState<WireNote[]>([]);
  const [templates, setTemplates] = useState<WirePersonalTemplate[]>([]);
  const [selectedTemplateId, setSelectedTemplateId] = useState('');
  const [activeOrderTaskId, setActiveOrderTaskId] = useState<string | null>(null);
  const [scheduleTemplate, setScheduleTemplate] = useState<WirePersonalTemplate | null>(null);
  const [loading, setLoading] = useState(true);
  const [syncing, setSyncing] = useState(false);
  const [quickCreate, setQuickCreate] = useState<'task' | 'note' | null>(null);

  const loadData = useCallback(async () => {
    setSyncing(true);
    try {
      const [tasksRes, notesRes, tplRes] = await Promise.all([
        apiFetch<{ tasks: WireTask[] }>('/api/tasks'),
        apiFetch<{ notes: WireNote[] }>('/api/notes'),
        apiFetch<{ templates: WirePersonalTemplate[] }>('/api/personal/templates'),
      ]);
      setTasks(tasksRes.tasks);
      setNotes(notesRes.notes);
      setTemplates(tplRes.templates);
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

  const activeOrderTask = useMemo(
    () => (activeOrderTaskId ? tasks.find((t) => t.id === activeOrderTaskId) ?? null : null),
    [activeOrderTaskId, tasks],
  );

  function handleOpenTemplateTask(task: WireTask) {
    if (!task.personalTemplateId) return;
    setSelectedTemplateId(task.personalTemplateId);
    setActiveOrderTaskId(task.id);
    setTab('personal');
  }

  async function handleMarkActiveTaskDone(task: WireTask) {
    await apiFetch(`/api/tasks/${task.id}`, {
      method: 'PATCH',
      body: JSON.stringify({ status: 'completed' }),
    });
    await loadData();
  }

  async function handleLogout() {
    await apiFetch('/api/auth/logout', { method: 'POST', body: '{}' }).catch(() => undefined);
    router.replace('/login');
  }

  if (loading || !user) {
    return (
      <div className="flex min-h-dvh items-center justify-center text-sm text-slate-500">
        กำลังโหลด Put &amp; Track...
      </div>
    );
  }

  const tabs: Array<NavTabItem<TabKey>> = [
    { key: 'tasks', label: 'งาน', icon: CheckSquare },
    { key: 'schedule', label: 'ตารางเวลา', icon: CalendarDays },
    { key: 'notes', label: 'โน้ต', icon: StickyNote },
    { key: 'personal', label: 'ส่วนตัว', icon: ClipboardList },
    ...(user.role === 'ADMIN'
      ? [{ key: 'admin' as const, label: 'จัดการ', icon: ShieldCheck }]
      : []),
  ];

  const showQuickAdd = tab !== 'admin' && tab !== 'personal';
  const quickAddLabel = tab === 'notes' ? 'จดโน้ต' : 'เพิ่มงาน';

  return (
    <div className="min-h-dvh bg-slate-50">
      <AppHeader
        mobileTitle={MOBILE_TITLES[tab]}
        userEmail={user.email}
        userRole={user.role}
        syncing={syncing}
        tabs={tabs}
        activeTab={tab}
        onSelectTab={setTab}
        onSync={() => void loadData()}
        onLogout={() => void handleLogout()}
      />

      <main className="mx-auto max-w-5xl px-4 pt-4 pb-28 md:py-6">
        {tab === 'tasks' && (
          <TasksPanel
            tasks={tasks}
            templates={templates}
            onOpenTemplateTask={handleOpenTemplateTask}
            onChanged={loadData}
          />
        )}
        {tab === 'schedule' && (
          <SchedulePanel
            tasks={tasks}
            templates={templates}
            selectedDate={selectedDate}
            onSelectDate={setSelectedDate}
            onOpenTemplateTask={handleOpenTemplateTask}
            onChanged={loadData}
          />
        )}
        {tab === 'notes' && <NotesPanel notes={notes} onChanged={loadData} />}
        {tab === 'personal' && (
          <PersonalPanel
            templates={templates}
            selectedTemplateId={selectedTemplateId}
            onSelectTemplate={setSelectedTemplateId}
            activeOrderTask={activeOrderTask}
            onMarkActiveTaskDone={handleMarkActiveTaskDone}
            onDismissActiveTask={() => setActiveOrderTaskId(null)}
            onScheduleTemplate={(tpl) => setScheduleTemplate(tpl)}
            onRefresh={() => void loadData()}
          />
        )}
        {tab === 'admin' && user.role === 'ADMIN' && (
          <AdminHubPanel onTemplatesChanged={() => void loadData()} />
        )}
      </main>

      <MobileBottomNav
        tabs={tabs}
        activeTab={tab}
        onSelectTab={setTab}
        quickAddLabel={showQuickAdd ? quickAddLabel : undefined}
        onQuickAdd={showQuickAdd ? () => setQuickCreate(tab === 'notes' ? 'note' : 'task') : undefined}
      />

      {quickCreate === 'task' && (
        <TaskModal
          task={null}
          templates={templates}
          defaultDate={tab === 'schedule' ? selectedDate : undefined}
          onClose={() => setQuickCreate(null)}
          onSaved={loadData}
        />
      )}

      {scheduleTemplate && (
        <TaskModal
          task={null}
          templates={templates}
          defaultDate={getLocalIsoDate()}
          defaultTemplateId={scheduleTemplate.id}
          defaultTitle={`${scheduleTemplate.name} (${scheduleTemplate.code})`}
          onClose={() => setScheduleTemplate(null)}
          onSaved={loadData}
        />
      )}

      {quickCreate === 'note' && (
        <NoteModal note={null} onClose={() => setQuickCreate(null)} onSaved={loadData} />
      )}
    </div>
  );
}
