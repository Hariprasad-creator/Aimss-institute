# Dr.AIMSS Educational Academy — Learning Platform

A multi-role web platform for **Dr.AIMSS Educational Academy** covering School Education (Classes 6–12, State Board & CBSE), Competitive Exam training (NEET/JEE/TNPSC/UPSC/NDA/MNS/CLAT/GATE/Banking/Railway/Police/CA/CMA/CS), and College programs.

Built with static HTML/CSS/JS, **Supabase** (Auth, Postgres with Row Level Security, Storage), **Vercel Serverless Functions** (`api/`), and **NVIDIA NIM** AI endpoints.

---

## Key Modules

- **Public Site & Catalog** (`index.html`, `courses.html`, `lectures.html`, `cbse.html`, `matric.html`)
- **Role-Based Auth** (`login.html`, `student-login.html`, `teacher-login.html`, `admin-login.html`) backed by Supabase Auth + server-side invite-code verification (`verify_registration_code` RPC)
- **Admission & Digital ID Card** (`admission.html`, `id-card.html`) — ₹99 admission flow UI, unique ID generation, printable digital ID card
- **Student Portal** (`student-dashboard.html`, `student-videos.html`, `study-materials.html`, `programming.html`, `mcq-store.html`, `mcq-test.html`, `ai-question-paper.html`, `ai-pdf-generator.html`, `ai-settings.html`)
- **AI Performance Analysis** (`assets/js/ai-performance.js`) — LLM-powered diagnosis, strengths, weak areas, 7-day study plan, teacher intervention tips, and admin cohort insights (with honest rule-based fallback if AI API is offline)
- **Teacher & Admin Portals** (`command-center.html`, `teacher-progress.html`, `rag-upload.html`, `admin-dashboard.html`)
- **Chunked File Storage** (`assets/js/drive.js`) — splits files larger than **2 MB** into `2 MB` chunks for reliable mobile uploads/downloads with magic-byte MIME detection (supports extensionless NCERT PDFs and large files up to Supabase bucket quota)
- **RAG Knowledge Base & AI Assistant** (`assets/js/rag-engine.js`, `assets/js/rag-upload.js`, `assets/js/ai-resilience.js`) — full-text search indexed in Supabase Postgres, proxied through `/api/ai` and `/api/models`

---

## Project Structure

```text
.
├── api/                         # Active Vercel serverless functions (ESM)
│   ├── ai.js                    # POST /api/ai     — NVIDIA NIM chat completions proxy
│   └── models.js                # GET  /api/models — Available NVIDIA NIM models proxy
├── assets/
│   ├── css/
│   │   ├── styles.css           # Core layout & component styles
│   │   └── theme-academic.css   # 2-color palette (Berry Rose #C2185B + Oxford Navy #1E3A5F)
│   ├── images/
│   │   ├── ai-bot.png
│   │   └── logo.jpg
│   └── js/
│       ├── ai-resilience.js     # AI proxy client, retry/backoff, optional user API key support
│       ├── courses.js           # Public course catalog renderer
│       ├── drive.js             # Supabase Storage v5 (2 MB chunked upload/download)
│       ├── main.js              # Shared navigation, AI assistant drawer, MCQ & video helpers
│       ├── payment-ui.js        # Razorpay-ready checkout UI (simulated UI until live keys wired)
│       ├── platform-store.js    # Client state: admissions, IDs, courses, slabs, timer, awards
│       ├── rag-engine.js        # Supabase Postgres FTS RAG query/indexing engine
│       ├── rag-upload.js        # OCR + RAG document upload controller
│       └── supabase-auth.js     # Supabase Auth, RBAC route guards, file validation
├── database/                    # Run in Supabase SQL Editor in numeric order (01 -> 07)
│   ├── 01_security_and_registration_codes.sql
│   ├── 02_yt_videos_schema_and_rls.sql
│   ├── 03_rag_documents_schema_and_rls.sql
│   ├── 04_storage_material_bucket_rls.sql
│   ├── 05_attendance_schema_and_rls.sql
│   ├── 06_cashback_schema_and_rls.sql
│   └── 07_token_usage_schema_and_rls.sql
├── *.html                       # 23 active website & portal pages
├── server.py                    # Hardened local development server (localhost:5000)
├── package.json                 # ESM module manifest (no runtime npm dependencies required)
├── vercel.json                  # Security headers, CSP, and API cache rules
├── .vercelignore                # Excludes database/, *.sql, *.py, *.md from static deploys
├── .env.example                 # Required environment variable names (no real secrets)
└── .gitignore
```

---

## Local Development

### Prerequisites
- Python 3.9+ (to run `server.py`)
- A valid `NVIDIA_API_KEY` (only required if testing `/api/ai` and `/api/models` locally)

### Start Locally

```bash
# Set environment variable (optional for static pages, required for AI proxy endpoints)
# macOS / Linux:
export NVIDIA_API_KEY="your_nvidia_nim_api_key"
# Windows PowerShell:
# $env:NVIDIA_API_KEY="your_nvidia_nim_api_key"

python server.py
```

Open `http://127.0.0.1:5000`.

`server.py` binds strictly to `127.0.0.1`, disables directory listings, blocks access to dotfiles / `*.sql` / `*.py` / `*.md` / `api/`, restricts CORS to localhost, and enforces a `1 MB` payload limit on `/api/*`.

---

## Environment Variables (Vercel)

Configure under **Vercel Dashboard → Project Settings → Environment Variables** (see `.env.example`):

| Variable | Required | Purpose |
| --- | --- | --- |
| `GEMINI_API_KEY` | Yes (recommended) | Primary server-side key for `/api/ai` and `/api/models` (auto-routes to `gemini-flash-lite-latest` with fallback) |
| `NVIDIA_API_KEY` | Optional | Fallback server-side key used if `GEMINI_API_KEY` is not set |
| `PORT` | Local only | Optional port override for `server.py` (default `5000`) |

Without `NVIDIA_API_KEY`, `/api/ai` and `/api/models` intentionally fail closed with HTTP `503`.

---

## Supabase Database Setup

Run the scripts in `database/` inside **Supabase Dashboard → SQL Editor** in order:

1. `01_security_and_registration_codes.sql` — Non-recursive `get_my_role()` / `get_my_institution()` helpers, hardened `profiles` and `yt_videos` RLS, `registration_codes` table (`pgcrypto` bcrypt), and RPCs (`verify_registration_code`, `set_institution_teacher_code`).
2. `02_yt_videos_schema_and_rls.sql` — Creates `yt_videos` table + institution-scoped RLS.
3. `03_rag_documents_schema_and_rls.sql` — Creates `rag_documents` table, FTS trigger, GIN/B-tree indexes, and institution-scoped RLS.
4. `04_storage_material_bucket_rls.sql` — Updates `material` bucket (`50 MB` per object, `allowed_mime_types = NULL` for chunk parts & extensionless PDFs) and sets `teacher`/`admin` write policies. *(Note: if Supabase blocks `storage.objects` policy DDL with `42501`, configure those 4 policies in **Storage → Policies → `material`** UI.)*
5. `05_attendance_schema_and_rls.sql` — Attendance schema & RLS.
6. `06_cashback_schema_and_rls.sql` — Student cashback table + `auth.uid()`/`institution_id`-scoped RPCs (`SET search_path = public`).
7. `07_token_usage_schema_and_rls.sql` — Token usage tracking + admin/teacher-only summary RPC (`SET search_path = public`).

After running `01_security_and_registration_codes.sql`, seed registration codes via bcrypt in SQL Editor (never commit plaintext codes):

```sql
INSERT INTO public.registration_codes (role, institution_id, code_hash, active)
VALUES
  ('admin',   'GLOBAL',    crypt('<STRONG_ADMIN_CODE>',   gen_salt('bf')), TRUE),
  ('teacher', 'DRAIMSS01', crypt('<STRONG_TEACHER_CODE>', gen_salt('bf')), TRUE)
ON CONFLICT (role, institution_id)
DO UPDATE SET code_hash = EXCLUDED.code_hash, active = TRUE;
```

---

## Security Notes

- **No hardcoded secrets** or legacy registration codes exist in client JS or git history of this repository.
- **Roleless auth fails closed:** `DrAuth.signIn()` and `guardPage()` reject and sign out users without an explicit provisioned role.
- **XSS & link safety:** Dynamic HTML rendering escapes untrusted text and validates YouTube IDs (`safeYtId`) and URLs (`safeLinkUrl`); external links enforce `rel="noopener noreferrer"` or explicit `opener = null`.
- **CSP & HTTP headers:** Configured in `vercel.json` (`X-Frame-Options: DENY`, `nosniff`, HSTS, CSP with `wasm-unsafe-eval` only for Tesseract OCR, and `Cache-Control: no-store` on `/api/*`).
- **Supabase client key:** The Supabase URL and **publishable/anon key** inside `assets/js/supabase-auth.js`, `assets/js/drive.js`, and `assets/js/rag-engine.js` are intentionally public client identifiers — data protection is enforced by Postgres & Storage RLS.

---

## Handover Status & Recommended Next Steps

- **Live/Ready:** Static pages, Supabase Auth & RBAC, RLS policies, chunked Storage uploads (`drive.js` v5, `2 MB` chunks), RAG indexing/chat, YouTube Video Drive, AI proxy endpoints (`/api/ai`, `/api/models`).
- **Pending Backend Wiring (Currently UI / `localStorage`):** Razorpay payment capture, webhook signature verification, server-side admission fee (`₹99`) enforcement, subscription expiry enforcement, and backend test-unlock validation (`assets/js/platform-store.js` & `assets/js/payment-ui.js`).
- **File Uploads > 50 MB:** Chunked uploads allow large PDFs (each part is `2 MB`), but for `250 MB+` videos prefer **YouTube (Unlisted)** links in Video Drive to save Supabase Storage quota and egress.
