NUTRIVA — FULL-STACK DATABASE STARTER (DEVELOPMENT ONLY)

This package extends the NUTRIVA static UI prototype with a Netlify Functions + Netlify Database (PostgreSQL) starter.
It is NOT a clinically deployable or production-secure patient management system yet. Do not enter real patient data.

WHAT IS INCLUDED
- Existing NUTRIVA HTML/CSS/JS prototype
- PostgreSQL schema migration: netlify/database/migrations/001_initial_schema.sql
- Netlify Functions: authentication, one-time initial superadmin bootstrap, basic patient list/create API
- Password hashing using scrypt; signed 8-hour bearer tokens
- Basic role restrictions and audit log events

IMPORTANT LIMITATIONS
- The current browser UI is not yet connected to these APIs; the prototype still behaves as a front-end demo.
- Patient portal, full clinical NCP workflows, file upload storage, PDF report generation, password reset, MFA, rate limiting, session revocation, consent management, retention/deletion workflows, and full audit coverage still need implementation and testing.
- This starter is not a substitute for a security review, privacy impact assessment, clinical validation, or compliance review under Indonesia's PDP Law.
- Do not use with real patient data until those items are complete.

DEPLOYMENT PATH (NOT NETLIFY DROP)
1. Create a private GitHub repository and upload the extracted project files.
2. In Netlify, choose Add new project > Import an existing project, connect the private GitHub repository.
3. Ensure the project uses Node 20.12.2 or newer and the repo root as the base directory.
4. Before first production deploy, configure secure environment variables in Netlify:
   - NUTRIVA_JWT_SECRET: random secret with at least 32 characters (use a password manager to generate one).
   - NUTRIVA_SETUP_KEY: separate one-time random secret; do not reuse the JWT secret.
5. Netlify Database is available only on credit-based plans. From the project terminal/Netlify Agent Runner, run `netlify database init` if needed, then install dependencies (`npm install`) and deploy. Confirm the database is provisioned and the migration is applied in Data & Storage > Database.
6. One-time initial admin bootstrap: POST to `/.netlify/functions/setup-admin` with header `x-setup-key: <NUTRIVA_SETUP_KEY>` and JSON body {"fullName":"Administrator","email":"admin@example.com","password":"a-long-unique-password"}. Do this only once over HTTPS.
7. IMMEDIATELY delete netlify/functions/setup-admin.mjs from the repository and redeploy. Remove NUTRIVA_SETUP_KEY from Netlify environment variables.
8. Login POST `/.netlify/functions/auth` with {"email":"...","password":"..."}. Use returned token as Authorization: Bearer <token>.
9. Patient API: GET/POST `/.netlify/functions/patients`. Only superadmin and assigned nutritionist can access this initial API.

CREDIT CAUTION
Netlify Database consumes credits for compute and bandwidth on credit-based plans. Check current usage and plan limits before provisioning or running repeated tests. A static ZIP upload to Netlify Drop does not provision this database or deploy these functions.

NEXT DEVELOPMENT MILESTONES
- Wire the NUTRIVA UI to authenticated APIs.
- Add patient self-service access with strict patient ownership checks.
- Add full CRUD and review workflows for assessment, PES diagnosis, intervention, meal plans, and monitoring.
- Add secure private document storage (do not store uploaded files in PostgreSQL rows).
- Generate PDF reports only from validated, authorized records.
- Add MFA, rate limiting, password reset, CSRF protections as appropriate, security headers/CSP, backups, retention controls, and independent security testing.
