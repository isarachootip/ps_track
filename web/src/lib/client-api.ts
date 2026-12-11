export class ClientApiError extends Error {
  constructor(
    public readonly status: number,
    message: string,
  ) {
    super(message);
    this.name = 'ClientApiError';
  }
}

async function rawFetch(path: string, init?: RequestInit): Promise<Response> {
  return fetch(path, {
    ...init,
    credentials: 'include',
    headers: {
      'Content-Type': 'application/json',
      ...(init?.headers ?? {}),
    },
  });
}

export async function apiFetch<T>(
  path: string,
  init?: RequestInit,
  allowRefresh = true,
): Promise<T> {
  let response = await rawFetch(path, init);

  if (response.status === 401 && allowRefresh && !path.startsWith('/api/auth/')) {
    const refreshRes = await rawFetch('/api/auth/refresh', { method: 'POST', body: '{}' });
    if (refreshRes.ok) {
      response = await rawFetch(path, init);
    }
  }

  const text = await response.text();
  const data = text ? (JSON.parse(text) as Record<string, unknown>) : {};

  if (!response.ok) {
    const msg =
      typeof data.message === 'string' ? data.message : `เกิดข้อผิดพลาด (${response.status})`;
    throw new ClientApiError(response.status, msg);
  }
  return data as T;
}
