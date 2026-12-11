import { cookies } from 'next/headers';
import { redirect } from 'next/navigation';
import { ACCESS_COOKIE, REFRESH_COOKIE } from '@/lib/services/auth-guard';

export default async function HomePage() {
  const cookieStore = await cookies();
  const hasSession =
    Boolean(cookieStore.get(ACCESS_COOKIE)?.value) ||
    Boolean(cookieStore.get(REFRESH_COOKIE)?.value);

  redirect(hasSession ? '/app' : '/login');
}
