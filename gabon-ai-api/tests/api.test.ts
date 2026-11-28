import { describe, it, expect } from 'vitest';
import app from '../src/index';

const env = {
  FIREBASE_PROJECT_ID: 'agentai-be16f',
  OPENAI_MODEL: 'gpt-4o-mini',
  ALLOWED_ORIGINS: 'http://localhost:3000',
  OPENAI_API_KEY: 'test-only',
  USER_RATE_LIMITER: { limit: async () => ({ success: true }) }
};

describe('Gabon_AI API', () => {
  it('GET /health répond 200', async () => {
    const res = await app.request('/health', {}, env);
    expect(res.status).toBe(200);
    expect((await res.json() as {status: string}).status).toBe('ok');
  });
  it('GET / expose le service', async () => {
    const res = await app.request('/', {}, env);
    expect(res.status).toBe(200);
    expect((await res.json() as {service: string}).service).toBe('Gabon_AI API');
  });
  it('refuse les routes IA sans jeton Firebase', async () => {
    const res = await app.request('/api/ai/models', {}, env);
    expect(res.status).toBe(401);
  });
  it('renvoie 404 pour une route inconnue', async () => {
    const res = await app.request('/inconnue', {}, env);
    expect(res.status).toBe(404);
  });
});
