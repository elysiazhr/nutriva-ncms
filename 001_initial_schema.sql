-- NUTRIVA initial relational schema. Apply via Netlify Database migrations.
CREATE EXTENSION IF NOT EXISTS pgcrypto;

CREATE TABLE IF NOT EXISTS users (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  email TEXT NOT NULL UNIQUE,
  password_hash TEXT NOT NULL,
  full_name TEXT NOT NULL,
  role TEXT NOT NULL CHECK (role IN ('patient','nutritionist','superadmin')),
  is_active BOOLEAN NOT NULL DEFAULT TRUE,
  created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

CREATE TABLE IF NOT EXISTS patients (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  user_id UUID UNIQUE REFERENCES users(id) ON DELETE SET NULL,
  medical_record_no TEXT UNIQUE,
  full_name TEXT NOT NULL,
  date_of_birth DATE,
  sex TEXT CHECK (sex IN ('female','male','other','not_specified')),
  phone TEXT,
  email TEXT,
  address TEXT,
  assigned_nutritionist_id UUID REFERENCES users(id) ON DELETE SET NULL,
  created_by UUID REFERENCES users(id) ON DELETE SET NULL,
  created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);
CREATE INDEX IF NOT EXISTS patients_assigned_nutritionist_idx ON patients(assigned_nutritionist_id);
CREATE INDEX IF NOT EXISTS patients_name_idx ON patients USING gin (to_tsvector('simple', full_name));

CREATE TABLE IF NOT EXISTS medical_history (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(), patient_id UUID NOT NULL REFERENCES patients(id) ON DELETE CASCADE,
  history_type TEXT NOT NULL, details JSONB NOT NULL DEFAULT '{}'::jsonb,
  recorded_by UUID REFERENCES users(id), created_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);
CREATE TABLE IF NOT EXISTS screening (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(), patient_id UUID NOT NULL REFERENCES patients(id) ON DELETE CASCADE,
  instrument_code TEXT NOT NULL, instrument_version TEXT, responses JSONB NOT NULL DEFAULT '{}'::jsonb,
  score NUMERIC, interpretation TEXT, validation_status TEXT NOT NULL DEFAULT 'pending' CHECK (validation_status IN ('pending','reviewed','rejected')),
  performed_by UUID REFERENCES users(id), created_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);
CREATE TABLE IF NOT EXISTS anthropometry (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(), patient_id UUID NOT NULL REFERENCES patients(id) ON DELETE CASCADE,
  measured_at TIMESTAMPTZ NOT NULL DEFAULT NOW(), weight_kg NUMERIC, height_cm NUMERIC, waist_cm NUMERIC,
  muac_cm NUMERIC, measurement_notes TEXT, recorded_by UUID REFERENCES users(id)
);
CREATE TABLE IF NOT EXISTS nutrition_assessment (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(), patient_id UUID NOT NULL REFERENCES patients(id) ON DELETE CASCADE,
  assessment_date DATE NOT NULL DEFAULT CURRENT_DATE, biochemical JSONB NOT NULL DEFAULT '{}'::jsonb,
  clinical JSONB NOT NULL DEFAULT '{}'::jsonb, dietary JSONB NOT NULL DEFAULT '{}'::jsonb,
  personal JSONB NOT NULL DEFAULT '{}'::jsonb, status TEXT NOT NULL DEFAULT 'draft' CHECK (status IN ('draft','reviewed','final')),
  created_by UUID REFERENCES users(id), created_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);
CREATE TABLE IF NOT EXISTS nutrition_diagnosis (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(), patient_id UUID NOT NULL REFERENCES patients(id) ON DELETE CASCADE,
  assessment_id UUID REFERENCES nutrition_assessment(id) ON DELETE SET NULL,
  problem TEXT NOT NULL, etiology TEXT NOT NULL, signs_symptoms TEXT NOT NULL,
  status TEXT NOT NULL DEFAULT 'active', created_by UUID REFERENCES users(id), created_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);
CREATE TABLE IF NOT EXISTS nutrition_intervention (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(), patient_id UUID NOT NULL REFERENCES patients(id) ON DELETE CASCADE,
  diagnosis_id UUID REFERENCES nutrition_diagnosis(id) ON DELETE SET NULL,
  goals JSONB NOT NULL DEFAULT '{}'::jsonb, intervention_plan JSONB NOT NULL DEFAULT '{}'::jsonb,
  start_date DATE, end_date DATE, created_by UUID REFERENCES users(id), created_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);
CREATE TABLE IF NOT EXISTS meal_plans (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(), patient_id UUID NOT NULL REFERENCES patients(id) ON DELETE CASCADE,
  plan_date DATE, title TEXT NOT NULL, meals JSONB NOT NULL DEFAULT '[]'::jsonb,
  energy_kcal NUMERIC, protein_g NUMERIC, fat_g NUMERIC, carbohydrate_g NUMERIC,
  status TEXT NOT NULL DEFAULT 'draft' CHECK (status IN ('draft','published','archived')),
  created_by UUID REFERENCES users(id), created_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);
CREATE TABLE IF NOT EXISTS monitoring (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(), patient_id UUID NOT NULL REFERENCES patients(id) ON DELETE CASCADE,
  recorded_at TIMESTAMPTZ NOT NULL DEFAULT NOW(), intake JSONB NOT NULL DEFAULT '{}'::jsonb,
  adherence NUMERIC, weight_kg NUMERIC, symptoms JSONB NOT NULL DEFAULT '[]'::jsonb,
  notes TEXT, recorded_by UUID REFERENCES users(id)
);
CREATE TABLE IF NOT EXISTS documents (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(), patient_id UUID NOT NULL REFERENCES patients(id) ON DELETE CASCADE,
  storage_key TEXT NOT NULL, original_filename TEXT NOT NULL, mime_type TEXT, file_size_bytes BIGINT,
  uploaded_by UUID REFERENCES users(id), created_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);
CREATE TABLE IF NOT EXISTS audit_logs (
  id BIGSERIAL PRIMARY KEY, actor_user_id UUID REFERENCES users(id), action TEXT NOT NULL,
  entity_type TEXT, entity_id TEXT, metadata JSONB NOT NULL DEFAULT '{}'::jsonb,
  created_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);
