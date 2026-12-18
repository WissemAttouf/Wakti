/** Une clé secrète ne doit jamais se retrouver dans le code envoyé au navigateur. */
export function assertPublicKey(key) {
  if (!key) return;
  if (key.startsWith('sb_secret_')) throw new Error('Clé Supabase SECRÈTE refusée.');
  if (key.startsWith('eyJ')) {
    const payload = JSON.parse(atob(key.split('.')[1].replace(/-/g, '+').replace(/_/g, '/')));
    if (payload.role !== 'anon') throw new Error('Seule la clé « anon » est acceptée.');
  }
}
