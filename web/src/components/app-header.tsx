'use client';

import { LogOut, RefreshCw } from 'lucide-react';
import type { Role } from '@/lib/domain/auth-schemas';
import type { NavTabItem } from '@/components/mobile-bottom-nav';
import { OfflineBanner } from '@/components/offline-banner';

interface AppHeaderProps<T extends string> {
  mobileTitle: string;
  userEmail: string;
  userRole: Role;
  syncing: boolean;
  tabs: ReadonlyArray<NavTabItem<T>>;
  activeTab: T;
  onSelectTab: (tab: T) => void;
  onSync: () => void;
  onLogout: () => void;
}

export function AppHeader<T extends string>({
  mobileTitle,
  userEmail,
  userRole,
  syncing,
  tabs,
  activeTab,
  onSelectTab,
  onSync,
  onLogout,
}: AppHeaderProps<T>) {
  return (
    <header className="safe-top sticky top-0 z-20 border-b border-slate-200 bg-white/95 backdrop-blur">
      <OfflineBanner />
      <div className="mx-auto flex max-w-5xl items-center justify-between gap-2 px-4 py-2.5 md:py-3">
        <div className="flex min-w-0 items-center gap-2.5">
          <img src="/icon-192.png" alt="Put & Track" className="h-9 w-9 shrink-0 rounded-xl" />
          <div className="min-w-0">
            <h1 className="truncate text-base font-bold text-slate-900 md:hidden">
              {mobileTitle}
            </h1>
            <h1 className="hidden text-base font-bold text-slate-900 md:block">Put &amp; Track</h1>
            <p className="truncate text-xs text-slate-500">
              {userEmail} {userRole === 'ADMIN' ? '• ADMIN' : ''}
            </p>
          </div>
        </div>

        <div className="flex shrink-0 items-center gap-1.5 sm:gap-2">
          <button
            type="button"
            onClick={onSync}
            disabled={syncing}
            aria-label="ซิงค์ข้อมูล"
            className="inline-flex h-10 items-center justify-center gap-1.5 rounded-xl border border-slate-200 bg-white px-3 text-xs font-medium text-slate-700 transition hover:bg-slate-50 active:scale-95"
          >
            <RefreshCw className={`h-4 w-4 ${syncing ? 'animate-spin text-sky-600' : ''}`} />
            <span className="hidden sm:inline">ซิงค์</span>
          </button>
          <button
            type="button"
            onClick={onLogout}
            aria-label="ออกจากระบบ"
            className="inline-flex h-10 items-center justify-center gap-1.5 rounded-xl border border-slate-200 bg-white px-3 text-xs font-medium text-slate-700 transition hover:bg-red-50 hover:text-red-600 active:scale-95"
          >
            <LogOut className="h-4 w-4" />
            <span className="hidden sm:inline">ออก</span>
          </button>
        </div>
      </div>

      <nav className="mx-auto hidden max-w-5xl gap-1 overflow-x-auto px-4 pb-2 md:flex">
        {tabs.map(({ key, label, icon: Icon }) => {
          const isActive = activeTab === key;
          return (
            <button
              key={key}
              type="button"
              onClick={() => onSelectTab(key)}
              className={`inline-flex items-center gap-1.5 rounded-xl px-3.5 py-2 text-sm font-medium transition ${
                isActive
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
  );
}
