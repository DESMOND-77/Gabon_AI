import { createRemoteJWKSet, jwtVerify } from 'jose';
import type { MiddlewareHandler } from 'hono';
import type { AppEnv } from '../types';

const firebaseJwks = createRemoteJWKSet(
  new URL('https://www.googleapis.com/service_accounts/v1/jwk/securetoken@system.gserviceaccount.com')
);

export const firebaseAuth: MiddlewareHandler<AppEnv> = async (c, next) => {
  const match = (c.req.header('Authorization') || '').match(/^Bearer\s+(.+)$/i);
  if (!match) return c.json({ error: 'unauthorized', message: 'Firebase ID token manquant.' }, 401);

  try {
    const projectId = c.env.FIREBASE_PROJECT_ID;
    if (!projectId) return c.json({ error: 'server_configuration_error' }, 500);
    const { payload } = await jwtVerify(match[1], firebaseJwks, {
      issuer: `https://securetoken.google.com/${projectId}`,
      audience: projectId,
      algorithms: ['RS256']
    });
    if (!payload.sub || typeof payload.sub !== 'string') {
      return c.json({ error: 'unauthorized', message: 'Jeton Firebase invalide.' }, 401);
    }
    c.set('userId', payload.sub);
    await next();
  } catch {
    return c.json({ error: 'unauthorized', message: 'Jeton Firebase invalide ou expiré.' }, 401);
  }
};
