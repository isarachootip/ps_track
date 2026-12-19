'use client';

interface TemplateEmailPickerProps {
  availableEmails: string[];
  selectedEmails: string[];
  onToggle: (email: string) => void;
}

export function TemplateEmailPicker({
  availableEmails,
  selectedEmails,
  onToggle,
}: TemplateEmailPickerProps) {
  const allEmails = Array.from(new Set([...availableEmails, ...selectedEmails])).sort();

  return (
    <div className="space-y-2">
      <label className="block text-sm font-semibold text-slate-800">
        กำหนดให้ผู้ใช้ (Assign Users) — เลือกแล้ว {selectedEmails.length} บัญชี
      </label>
      <div className="max-h-44 overflow-y-auto rounded-xl border border-slate-200 p-2.5">
        {allEmails.length === 0 ? (
          <p className="text-xs text-slate-500">ยังไม่มี Email ใน Whitelist</p>
        ) : (
          <div className="grid grid-cols-1 gap-1.5 sm:grid-cols-2 lg:grid-cols-3">
            {allEmails.map((email) => (
              <label
                key={email}
                className="flex cursor-pointer items-center gap-2 rounded-lg px-2 py-1 text-sm hover:bg-slate-50"
              >
                <input
                  type="checkbox"
                  checked={selectedEmails.includes(email)}
                  onChange={() => onToggle(email)}
                  className="h-4 w-4 shrink-0 rounded accent-violet-600"
                />
                <span className="truncate text-slate-700">{email}</span>
              </label>
            ))}
          </div>
        )}
      </div>
    </div>
  );
}
