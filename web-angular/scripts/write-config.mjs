import { writeFileSync } from 'node:fs';
import { assertPublicKey } from './key-guard.mjs';

const url = 'https://vbdemhrsfcsjojtckeor.supabase.co';
const key = process.env.SUPABASE_ANON_KEY ?? '';
assertPublicKey(key);
writeFileSync('public/config.json', JSON.stringify({ supabaseUrl: url, supabaseAnonKey: key }));
console.log(key ? 'Supabase activé.' : 'Supabase désactivé (SUPABASE_ANON_KEY absent).');
