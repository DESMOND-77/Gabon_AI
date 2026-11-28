import { Hono } from 'hono';
import { firebaseAuth } from '../middleware/firebase-auth';
import { generateAnswer } from '../services/openai';
import type { AppEnv } from '../types';

const ai = new Hono<AppEnv>();
ai.use('*', firebaseAuth);

ai.get('/models', (c) => c.json({
  models: [{ id: c.env.OPENAI_MODEL || 'gpt-4o-mini', provider: 'openai' }]
}));

ai.post('/chat', async (c) => {
  const userId = c.get('userId');
  const rate = await c.env.USER_RATE_LIMITER.limit({ key: userId });
  if (!rate.success) return c.json({ error: 'rate_limit_exceeded', message: 'Trop de requêtes. Réessaie dans une minute.' }, 429);

  let body: unknown;
  try { body = await c.req.json(); }
  catch { return c.json({ error: 'invalid_json' }, 400); }

  if (!body || typeof body !== 'object' || !('message' in body)) {
    return c.json({ error: 'invalid_request', message: 'Le champ message est obligatoire.' }, 400);
  }
  const message = (body as { message?: unknown }).message;
  if (typeof message !== 'string' || !message.trim()) {
    return c.json({ error: 'invalid_message', message: 'Le message doit être une chaîne non vide.' }, 400);
  }
  if (message.length > 12000) {
    return c.json({ error: 'message_too_long', message: 'Le message dépasse 12 000 caractères.' }, 413);
  }
  if (!c.env.OPENAI_API_KEY) return c.json({ error: 'server_configuration_error' }, 503);

  try {
    const answer = await generateAnswer(c.env, message.trim());
    return c.json({ response: answer });
  } catch (error) {
    console.error('AI provider request failed', {
      userId, message: error instanceof Error ? error.message : 'unknown error'
    });
    return c.json({ error: 'ai_provider_error', message: 'Le service IA est momentanément indisponible.' }, 502);
  }
});
export default ai;
