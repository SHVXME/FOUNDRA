import { createBrowserClient } from '@supabase/ssr';

export function createClient() {
  const url = process.env.NEXT_PUBLIC_SUPABASE_URL;
  const key = process.env.NEXT_PUBLIC_SUPABASE_ANON_KEY;
  if (!url || !key) return null;
  return createBrowserClient(url, key);
}

export function isUniversityEmail(email: string) {
  const domains = (process.env.NEXT_PUBLIC_UNIVERSITY_EMAIL_DOMAINS || '')
    .split(',').map((domain) => domain.trim().toLowerCase()).filter(Boolean);
  const domain = email.toLowerCase().split('@')[1] || '';
  return domains.length > 0 && domains.includes(domain);
}
