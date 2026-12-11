import type { Metadata } from 'next';
import type { ReactNode } from 'react';
import '@/app/globals.css';

export const metadata: Metadata = {
  title: 'Put & Track — จัดการงาน ตารางเวลา และโน้ต',
  description: 'Put & Track Web App เชื่อมต่อซิงค์ข้อมูลแบบเรียลไทม์กับแอปมือถือ',
  icons: { icon: '/icon.png' },
};

export default function RootLayout({ children }: { children: ReactNode }) {
  return (
    <html lang="th">
      <body className="min-h-screen antialiased">{children}</body>
    </html>
  );
}
