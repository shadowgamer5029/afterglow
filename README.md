# Afterglow

This repository contains two parts:

- `docs/` — a static landing-page preview that can be hosted directly on **GitHub Pages**.
- `src/` and `supabase/` — the Next.js + Supabase full-stack application foundation.

## Publish the static website on GitHub Pages

1. Create a GitHub repository and push the contents of this project to its `main` branch.
2. Open **Settings → Pages** in the repository.
3. Under **Build and deployment**, choose **GitHub Actions** as the source.
4. The included workflow (`.github/workflows/pages.yml`) deploys the `docs/` folder automatically after you push changes.
5. When the workflow finishes, GitHub will show your website URL under **Settings → Pages → Visit site**. It normally looks like `https://YOUR-USERNAME.github.io/YOUR-REPOSITORY/`.

Edit `docs/index.html` to customize the GitHub Pages website.

## Important: GitHub Pages is static hosting

GitHub Pages cannot run the Next.js server, API routes, middleware, Supabase service-role operations, or private admin endpoints. The `docs/` website is therefore a public static preview/landing page; it does not provide real login, account recovery, database access, or admin functionality.

To run the **real full-stack app**, deploy the Next.js project to a server-capable host such as Vercel and connect it to Supabase. You can keep this GitHub Pages landing page and link its buttons to your deployed app.

## Full-stack application setup

1. Install Node.js 20.9+ and create a Supabase project.
2. Copy `.env.example` to `.env.local` and fill in the Supabase URL, anon key, service-role key, app URL, and `ADMIN_EMAIL`.
3. In Supabase SQL Editor, run `supabase/migrations/001_initial_schema.sql`.
4. Configure Google OAuth in Google Cloud and Supabase Authentication → Providers → Google. Add `${NEXT_PUBLIC_APP_URL}/auth/callback` as an allowed redirect URL.
5. Install and run:

   ```bash
   npm install
   npm run dev
   ```

6. Sign up using the email in `ADMIN_EMAIL`, confirm the email, then run `npm run admin:bootstrap` from a trusted local terminal. Sign out and back in so the JWT includes the new admin role.

## Security notes

- The Supabase service-role key is server-only. Never add a `NEXT_PUBLIC_` prefix to it.
- Admin authorization is checked server-side and in the database using the signed `app_metadata.role` claim. The bootstrap script assigns the initial role; ordinary profile updates cannot self-promote.
- Passwords are managed by Supabase Auth; the application does not store or expose plaintext passwords or password hashes.
- The unauthenticated support flow uses a random, expiring bearer token. Only its SHA-256 hash is stored. This is protected transport/storage, **not end-to-end encryption**.
- Before public deployment, add persistent rate limiting, CAPTCHA/abuse controls, email notifications for new tickets, and test RLS with separate member/admin accounts.
- Support ticket replies and one-click reset-link issuance still need their final action/UI implementation before production use.
