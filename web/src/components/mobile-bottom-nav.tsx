'use client';

import type { ComponentType } from 'react';
import { Plus } from 'lucide-react';

export interface NavTabItem<T extends string> {
  key: T;
  label: string;
  icon: ComponentType<{ className?: string }>;
}

interface MobileBottomNavProps<T extends string> {
  tabs: ReadonlyArray<NavTabItem<T>>;
  activeTab: T;
  onSelectTab: (tab: T) => void;
  quickAddLabel?: string;
  onQuickAdd?: () => void;
}

export function MobileBottomNav<T extends string>({
  tabs,
  activeTab,
  onSelectTab,
  quickAddLabel,
  onQuickAdd,
}: MobileBottomNavProps<T>) {
  return (
    <>
      {onQuickAdd && quickAddLabel && (
        <button
          type="button"
          onClick={onQuickAdd}
          aria-label={quickAddLabel}
          className="fixed right-4 bottom-[calc(4.75rem+env(safe-area-inset-bottom))] z-30 inline-flex h-12 items-center gap-2 rounded-2xl bg-sky-600 px-4 text-sm font-semibold text-white shadow-lg shadow-sky-600/30 transition active:scale-95 hover:bg-sky-700 md:hidden"
        >
          <Plus className="h-5 w-5" />
          <span>{quickAddLabel}</span>
        </button>
      )}

      <nav
        aria-label="เมนูหลัก"
        className="safe-bottom fixed inset-x-0 bottom-0 z-30 border-t border-slate-200 bg-white/95 backdrop-blur md:hidden"
      >
        <div className="mx-auto flex max-w-lg items-stretch justify-around px-1 pt-1.5 pb-1">
          {tabs.map(({ key, label, icon: Icon }) => {
            const isActive = activeTab === key;
            return (
              <button
                key={key}
                type="button"
                onClick={() => onSelectTab(key)}
                aria-current={isActive ? 'page' : undefined}
                className={`flex min-h-[52px] flex-1 flex-col items-center justify-center gap-1 rounded-xl px-2 py-1 text-[11px] font-medium transition active:scale-95 ${
                  isActive ? 'text-sky-600' : 'text-slate-500'
                }`}
              >
                <span
                  className={`flex h-7 w-12 items-center justify-center rounded-full transition ${
                    isActive ? 'bg-sky-100 text-sky-700' : 'text-slate-500'
                  }`}
                >
                  <Icon className="h-4.5 w-4.5" />
                </span>
                <span className="truncate">{label}</span>
              </button>
            );
          })}
        </div>
      </nav>
    </>
  );
}
