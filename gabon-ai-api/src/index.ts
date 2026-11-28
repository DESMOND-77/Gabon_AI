import { Hono } from 'hono';
import { cors } from 'hono/cors';
import { bodyLimit } from 'hono/body-limit';
import ai from './routes/ai';
import type { AppEnv } from './types';

const app = new Hono<AppEnv>();
app.use('*', async (c, next) => {
  const allowed = (c.env.ALLOWED_ORIGINS || '').split(',').map(x => x.trim()).filter(Boolean);
  return cors({
    origin: origin => !origin ? '' : (allowed.includes(origin) ? origin : ''),
    allowMethods: ['GET', 'POST', 'OPTIONS'],
    allowHeaders: ['Authorization', 'Content-Type'],
    maxAge: 600
  })(c, next);
});
app.use('/api/*', bodyLimit({ maxSize: 16 * 1024 }));
app.get('/', c => c.json({ service: 'Gabon_AI API', status: 'online', version: '1.0.0' }));
app.get('/health', c => c.json({ status: 'ok', service: 'Gabon_AI API', timestamp: new Date().toISOString() }));
app.route('/api/ai', ai);
app.notFound(c => c.json({ error: 'not_found' }, 404));
app.onError((error, c) => {
  console.error('Unhandled API error', error.message);
  return c.json({ error: 'internal_server_error' }, 500);
});
export default app;
