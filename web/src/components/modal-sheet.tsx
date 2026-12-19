'use client';

import { useEffect, type ReactNode } from 'react';
import { X } from 'lucide-react';

type ModalSheetSize = 'default' | 'wide';

interface ModalSheetProps {
  title: string;
  onClose: () => void;
  size?: ModalSheetSize;
  children: ReactNode;
}

const SIZE_CLASSES: Record<ModalSheetSize, string> = {
  default: 'sm:max-w-lg',
  wide: 'sm:max-w-[94vw] xl:max-w-6xl',
};

export function ModalSheet({ title, onClose, size = 'default', children }: ModalSheetProps) {
  useEffect(() => {
    const previousOverflow = document.body.style.overflow;
    document.body.style.overflow = 'hidden';

    function handleKeyDown(e: KeyboardEvent) {
      if (e.key === 'Escape') onClose();
    }
    window.addEventListener('keydown', handleKeyDown);
    return () => {
      document.body.style.overflow = previousOverflow;
      window.removeEventListener('keydown', handleKeyDown);
    };
  }, [onClose]);

  return (
    <div
      role="dialog"
      aria-modal="true"
      aria-label={title}
      onClick={(e) => {
        if (e.target === e.currentTarget) onClose();
      }}
      className="fixed inset-0 z-50 flex items-end justify-center bg-slate-900/45 backdrop-blur-[1px] sm:items-center sm:p-4"
    >
      <div
        className={`safe-bottom flex max-h-[92dvh] w-full flex-col rounded-t-3xl bg-white shadow-2xl sm:rounded-2xl ${SIZE_CLASSES[size]}`}
      >
        <div className="flex justify-center pt-2.5 sm:hidden">
          <span className="h-1 w-10 rounded-full bg-slate-300" aria-hidden="true" />
        </div>

        <div className="flex items-center justify-between border-b border-slate-100 px-5 pt-3 pb-3 sm:px-6 sm:pt-5">
          <h2 className="text-lg font-bold text-slate-900">{title}</h2>
          <button
            type="button"
            onClick={onClose}
            aria-label="ปิดหน้าต่าง"
            className="flex h-10 w-10 items-center justify-center rounded-xl text-slate-400 transition hover:bg-slate-100 hover:text-slate-700"
          >
            <X className="h-5 w-5" />
          </button>
        </div>

        <div className="overflow-y-auto overscroll-contain px-5 py-4 sm:px-6 sm:py-5">
          {children}
        </div>
      </div>
    </div>
  );
}
