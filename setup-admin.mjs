import { randomBytes, scrypt as scryptCb } from 'node:crypto';
import { promisify } from 'node:util';
import { db, json, readBody } from './_shared.mjs';
const scrypt = promisify(scryptCb);

// One-time bootstrap endpoint. Configure NUTRIVA_SETUP_KEY as a secret, call once, then REMOVE this function and redeploy.
export async function handler(event) {
  if (event.httpMethod !== 'POST') return json(405, { error: 'Method not allowed' });
  const key = event.headers?.['x-setup-key'];
  if (!process.env.NUTRIVA_SETUP_KEY || key !== process.env.NUTRIVA_SETUP_KEY) return json(403, { error: 'Forbidden' });
  const body = readBody(event);
  if (!body || !/^[^\s@]+@[^\s@]+\.[^\s@]+$/.test(body.email || '') || (body.password || '').length < 12 || !body.fullName) return json(400, { error: 'Nama, email valid, dan password minimal 12 karakter wajib diisi.' });
  try {
    const salt = randomBytes(16).toString('hex');
    const hash = (await scrypt(body.password, salt, 64)).toString('hex');
    const stored = `${salt}:${hash}`;
    const result = await db().sql`INSERT INTO users(email,password_hash,full_name,role) VALUES (${body.email.toLowerCase()},${stored},${body.fullName},'superadmin') ON CONFLICT (email) DO NOTHING RETURNING id`;
    if (!result.rows?.length) return json(409, { error: 'Email sudah terdaftar. Bootstrap tidak mengubah akun yang ada.' });
    return json(201, { message: 'Superadmin awal berhasil dibuat. Hapus fungsi setup-admin.mjs dan redeploy sekarang.' });
  } catch (error) { console.error('setup admin error', error); return json(500, { error: 'Gagal membuat akun. Pastikan migrasi database sudah diterapkan.' }); }
}
