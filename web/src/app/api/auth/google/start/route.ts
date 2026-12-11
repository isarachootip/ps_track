import { NextRequest, NextResponse } from 'next/server';
import { oauthPlatformSchema, type OAuthPlatform } from '@/lib/domain/auth-schemas';
import { generateOAuthNonce, signOAuthState } from '@/lib/domain/crypto';
import { getEnv } from '@/lib/domain/env';
import { buildGoogleAuthUrl } from '@/lib/services/google-oauth';

const OAUTH_NONCE_COOKIE = 'pt_oauth_nonce';

function errorRedirect(platform: OAuthPlatform, request: NextRequest, code: string): NextResponse {
  if (platform === 'mobile') {
    return NextResponse.redirect(`pstrack://auth/callback?error=${encodeURIComponent(code)}`);
  }
  const fallbackOrigin = request.nextUrl.origin;
  return NextResponse.redirect(`${fallbackOrigin}/login?error=${encodeURIComponent(code)}`);
}

export async function GET(request: NextRequest): Promise<NextResponse> {
  const rawPlatform = request.nextUrl.searchParams.get('platform') ?? 'web';
  const parsedPlatform = oauthPlatformSchema.safeParse(rawPlatform);
  const platform: OAuthPlatform = parsedPlatform.success ? parsedPlatform.data : 'web';

  try {
    const env = getEnv();
    const nonce = generateOAuthNonce();
    const state = await signOAuthState({ platform, nonce }, env.JWT_SECRET);
    const redirectUri = `${env.APP_URL}/api/auth/google/callback`;
    const authUrl = buildGoogleAuthUrl({
      clientId: env.GOOGLE_CLIENT_ID,
      redirectUri,
      state,
    });

    const response = NextResponse.redirect(authUrl);
    if (platform === 'web') {
      response.cookies.set(OAUTH_NONCE_COOKIE, nonce, {
        httpOnly: true,
        sameSite: 'lax',
        secure: env.NODE_ENV === 'production',
        path: '/api/auth/google',
        maxAge: 10 * 60,
      });
    }
    return response;
  } catch (err) {
    console.error('[Google OAuth Start Error]', err);
    return errorRedirect(platform, request, 'oauth_not_configured');
  }
}
