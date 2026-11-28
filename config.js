// NIT KKR CLUBS — connection settings
// Paste your values from Supabase → Project Settings → API (or "API Keys").
// The anon / publishable key is SAFE to put here and on GitHub: the database's
// Row Level Security rules decide what each user may do.
// NEVER put the service_role / secret key in this file.
window.NITKKR_CONFIG = {
  SUPABASE_URL: 'https://YOUR-PROJECT.supabase.co',
  SUPABASE_ANON_KEY: 'YOUR-ANON-KEY',
  // Logins are built as <roll number>@EMAIL_DOMAIN and <admin id>@EMAIL_DOMAIN.
  // No emails are ever sent (email confirmation is turned off), so this is just an identifier.
  EMAIL_DOMAIN: 'nitkkr.ac.in'
};
