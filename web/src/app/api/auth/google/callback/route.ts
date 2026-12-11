import { NextRequest, NextResponse } from 'next/server';
import type { OAuthPlatform } from '@/lib/domain/auth-schemas';
import { verifyOAuthState } from '@/lib/domain/crypto';
import { getEnv } from '@/lib/domain/env';
import { AppError } from '@/lib/domain/errors';
import { attachSessionCookies } from '@/lib/services/auth-guard';
import { authService } from '@/lib/services/auth-service';
import {
  exchangeGoogleAuthCode,
  verifyGoogleIdToken,
} from '@/lib/services/google-oauth';

const OAUTH_NONCE_COOKIE = 'pt_oauth_nonce';

function buildRedirect(
  platform: OAuthPlatform,
  appUrl: string,
  errorCode: string,
): NextResponse {
  const target =
    platform === 'mobile'
      ? `pstrack://auth/callback?error=${encodeURIComponent(errorCode)}`
      : `${appUrl}/login?error=${encodeURIComponent(errorCode)}`;
  const res = NextResponse.redirect(target);
  res.cookies.set(OAUTH_NONCE_COOKIE, '', {
    httpOnly: true,
    path: '/api/auth/google',
    maxAge: 0,
  });
  return res;
}

export async function GET(request: NextRequest): Promise<NextResponse> {
  let platform: OAuthPlatform = 'web';
  let appUrl = request.nextUrl.origin;

  try {
    const env = getEnv();
    appUrl = env.APP_URL;

    const search = request.nextUrl.searchParams;
    const rawState = search.get('state') ?? '';
    const statePayload = rawState ? await verifyOAuthState(rawState, env.JWT_SECRET) : null;
    if (statePayload) {
      platform = statePayload.platform;
    }

    const googleError = search.get('error');
    if (googleError) {
      return buildRedirect(
        platform,
        appUrl,
        googleError === 'access_denied' ? 'cancelled' : 'oauth_failed',
      );
    }

    const code = search.get('code');
    if (!statePayload || !code) {
      return buildRedirect(platform, appUrl, 'invalid_state');
    }

    if (platform === 'web') {
      const cookieNonce = request.cookies.get(OAUTH_NONCE_COOKIE)?.value;
      if (!cookieNonce || cookieNonce !== statePayload.nonce) {
        return buildRedirect('web', appUrl, 'invalid_state');
      }
    }

    const redirectUri = `${env.APP_URL}/api/auth/google/callback`;
    const { idToken } = await exchangeGoogleAuthCode({
      code,
      clientId: env.GOOGLE_CLIENT_ID,
      clientSecret: env.GOOGLE_CLIENT_SECRET,
      redirectUri,
    });

    const { email } = await verifyGoogleIdToken(idToken, env.GOOGLE_CLIENT_ID);

    if (platform === 'mobile') {
      const exchangeCode = await authService.createMobileExchangeCode(email);
      return NextResponse.redirect(
        `pstrack://auth/callback?code=${encodeURIComponent(exchangeCode)}`,
      );
    }

    const session = await authService.loginWithGoogleEmail(email);
    const response = NextResponse.redirect(`${env.APP_URL}/app`);
    attachSessionCookies(response, session);
    response.cookies.set(OAUTH_NONCE_COOKIE, '', {
      httpOnly: true,
      path: '/api/auth/google',
      maxAge: 0,
    });
    return response;
  } catch (err) {
    if (err instanceof AppError && err.statusCode === 403) {
      return buildRedirect(platform, appUrl, 'not_whitelisted');
    }
    console.error('[Google OAuth Callback Error]', err);
    return buildRedirect(platform, appUrl, 'oauth_failed');
  }
}
