import { getDatabase } from '@netlify/database';
import { createHmac, timingSafeEqual } from 'node:crypto';

export const db = () => getDatabase();
export const json = (statusCode, body) => ({ statusCode, headers: { 'content-type': 'application/json; charset=utf-8', 'cache-control': 'no-store' }, body: JSON.stringify(body) });
export const readBody = (event) => { try { return JSON.parse(event.body || '{}'); } catch { return null; } };

function b64(value) { return Buffer.from(value).toString('base64url'); }
export function signToken(payload) {
  const secret = process.env.NUTRIVA_JWT_SECRET;
  if (!secret || secret.length < 32) throw new Error('NUTRIVA_JWT_SECRET must be at least 32 characters');
  const head = b64(JSON.stringify({ alg: 'HS256', typ: 'JWT' }));
  const body = b64(JSON.stringify({ ...payload, exp: Math.floor(Date.now()/1000) + 60*60*8 }));
  const data = `${head}.${body}`;
  return `${data}.${createHmac('sha256', secret).update(data).digest('base64url')}`;
}
export function verifyToken(token) {
  const secret = process.env.NUTRIVA_JWT_SECRET;
  if (!secret || !token) return null;
  const parts = token.split('.'); if (parts.length !== 3) return null;
  const data = `${parts[0]}.${parts[1]}`;
  const expected = createHmac('sha256', secret).update(data).digest();
  let actual; try { actual = Buffer.from(parts[2], 'base64url'); } catch { return null; }
  if (actual.length !== expected.length || !timingSafeEqual(actual, expected)) return null;
  try { const p = JSON.parse(Buffer.from(parts[1], 'base64url').toString()); return p.exp > Math.floor(Date.now()/1000) ? p : null; } catch { return null; }
}
export function requireUser(event) {
  const auth = event.headers?.authorization || event.headers?.Authorization || '';
  return verifyToken(auth.startsWith('Bearer ') ? auth.slice(7) : null);
}
