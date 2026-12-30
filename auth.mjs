import { scrypt as scryptCb, timingSafeEqual } from 'node:crypto';
import { promisify } from 'node:util';
import { db, json, readBody, signToken } from './_shared.mjs';
const scrypt = promisify(scryptCb);

export async function handler(event) {
  if (event.httpMethod !== 'POST') return json(405, { error: 'Method not allowed' });
  const body = readBody(event); if (!body || typeof body.email !== 'string' || typeof body.password !== 'string') return json(400, { error: 'Email dan password wajib diisi.' });
  try {
    const result = await db().sql`SELECT id, email, password_hash, full_name, role, is_active FROM users WHERE lower(email)=lower(${body.email.trim()}) LIMIT 1`;
    const user = result.rows?.[0];
    if (!user || !user.is_active) return json(401, { error: 'Email atau kata sandi tidak sesuai.' });
    const [salt, hash] = user.password_hash.split(':');
    const candidate = await scrypt(body.password, salt, 64);
    const stored = Buffer.from(hash, 'hex');
    if (stored.length !== candidate.length || !timingSafeEqual(stored, candidate)) return json(401, { error: 'Email atau kata sandi tidak sesuai.' });
    const token = signToken({ sub: user.id, role: user.role, email: user.email });
    await db().sql`INSERT INTO audit_logs(actor_user_id, action, entity_type, entity_id) VALUES (${user.id}, 'login', 'user', ${user.id})`;
    return json(200, { token, user: { id: user.id, email: user.email, fullName: user.full_name, role: user.role } });
  } catch (error) { console.error('auth error', error); return json(500, { error: 'Layanan autentikasi belum siap. Periksa konfigurasi database dan secret.' }); }
}
