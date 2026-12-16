import { LoginForm } from '@/components/login-form';

interface LoginPageProps {
  searchParams: Promise<{ error?: string | string[] }>;
}

export default async function LoginPage({ searchParams }: LoginPageProps) {
  const params = await searchParams;
  const rawError = Array.isArray(params.error) ? params.error[0] : params.error;

  return (
    <main className="safe-top safe-bottom flex min-h-dvh items-center justify-center bg-gradient-to-br from-sky-50 via-white to-indigo-50 p-4">
      <LoginForm initialErrorCode={rawError ?? null} />
    </main>
  );
}
