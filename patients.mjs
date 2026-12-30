import { db, json, readBody, requireUser } from './_shared.mjs';

export async function handler(event) {
  const user = requireUser(event);
  if (!user) return json(401, { error: 'Autentikasi diperlukan.' });
  if (!['superadmin','nutritionist'].includes(user.role)) return json(403, { error: 'Akses ditolak.' });
  try {
    if (event.httpMethod === 'GET') {
      const result = user.role === 'superadmin'
        ? await db().sql`SELECT id, medical_record_no, full_name, date_of_birth, sex, phone, email, assigned_nutritionist_id, created_at FROM patients ORDER BY created_at DESC LIMIT 200`
        : await db().sql`SELECT id, medical_record_no, full_name, date_of_birth, sex, phone, email, assigned_nutritionist_id, created_at FROM patients WHERE assigned_nutritionist_id=${user.sub} ORDER BY created_at DESC LIMIT 200`;
      return json(200, { patients: result.rows || [] });
    }
    if (event.httpMethod === 'POST') {
      const body = readBody(event);
      if (!body || typeof body.fullName !== 'string' || !body.fullName.trim()) return json(400, { error: 'Nama pasien wajib diisi.' });
      const assigned = user.role === 'nutritionist' ? user.sub : (body.assignedNutritionistId || null);
      const result = await db().sql`INSERT INTO patients(full_name, medical_record_no, date_of_birth, sex, phone, email, address, assigned_nutritionist_id, created_by) VALUES (${body.fullName.trim()}, ${body.medicalRecordNo || null}, ${body.dateOfBirth || null}, ${body.sex || 'not_specified'}, ${body.phone || null}, ${body.email || null}, ${body.address || null}, ${assigned}, ${user.sub}) RETURNING id, medical_record_no, full_name, date_of_birth, sex, phone, email, assigned_nutritionist_id, created_at`;
      const patient = result.rows?.[0];
      await db().sql`INSERT INTO audit_logs(actor_user_id, action, entity_type, entity_id) VALUES (${user.sub}, 'patient_created', 'patient', ${patient.id})`;
      return json(201, { patient });
    }
    return json(405, { error: 'Method not allowed' });
  } catch (error) { console.error('patients error', error); return json(500, { error: 'Permintaan gagal diproses.' }); }
}
