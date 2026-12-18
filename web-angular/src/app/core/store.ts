import { Injectable, signal } from '@angular/core';
import { createClient, SupabaseClient, User } from '@supabase/supabase-js';
import { Day, PRAYERS, toggleMark } from './logic';

const read = <T>(k: string, d: T): T => {
  try { return JSON.parse(localStorage.getItem('wk.' + k) ?? '') as T; } catch { return d; }
};
const write = (k: string, v: unknown) => localStorage.setItem('wk.' + k, JSON.stringify(v));

@Injectable({ providedIn: 'root' })
export class Store {
  readonly coords = signal<{ lat: number; lng: number } | null>(read('coords', null));
  readonly days = signal<Day[]>([]);
  readonly error = signal('');
  readonly marks = signal<string[]>(read('marks', []));
  readonly user = signal<User | null>(null);
  readonly cloud = signal<SupabaseClient | null>(null);

  constructor() { void this.initCloud(); void this.locate(); }

  private async initCloud() {
    try {
      const c = await (await fetch('config.json')).json();
      if (!c.supabaseAnonKey) return;
      const sb = createClient(c.supabaseUrl, c.supabaseAnonKey);
      this.cloud.set(sb);
      sb.auth.onAuthStateChange((_e, s) => {
        this.user.set(s?.user ?? null);
        // Hors du callback : un appel Supabase direct ici peut bloquer l'auth.
        if (s?.user) setTimeout(() => void this.pullMarks());
      });
    } catch (e) { console.warn('Supabase indisponible', e); }
  }

  private async pullMarks() {
    const sb = this.cloud(), u = this.user();
    if (!sb || !u) return;
    const { data, error } = await sb.from('wakti_user_data').select('marks').eq('user_id', u.id).maybeSingle();
    if (error || !Array.isArray(data?.marks)) return;
    this.saveMarks([...new Set([...this.marks(), ...(data.marks as string[])])]);
  }

  private saveMarks(m: string[]) { this.marks.set(m); write('marks', m); }

  async toggle(surah: number, index: number) {
    this.saveMarks(toggleMark(this.marks(), surah, index));
    const sb = this.cloud(), u = this.user();
    if (!sb || !u) return;
    // Seule la colonne « marks » est écrite : les autres données du compte restent intactes.
    const { error } = await sb.from('wakti_user_data').upsert(
      { user_id: u.id, marks: this.marks(), updated_at: new Date().toISOString() },
      { onConflict: 'user_id' });
    if (error) console.warn('Synchronisation impossible', error.message);
  }

  locate(): Promise<void> {
    this.error.set('');
    return new Promise((done) => {
      const fallback = () => {
        if (this.coords()) void this.loadTimes().then(done);
        else { this.error.set('Autorisez la localisation pour voir vos horaires.'); done(); }
      };
      if (!navigator.geolocation) return fallback();
      navigator.geolocation.getCurrentPosition((p) => {
        const c = { lat: p.coords.latitude, lng: p.coords.longitude };
        this.coords.set(c); write('coords', c);
        void this.loadTimes().then(done);
      }, fallback, { timeout: 15000 });
    });
  }

  private async loadTimes() {
    const c = this.coords()!;
    try {
      const now = new Date();
      const months = [now, new Date(now.getFullYear(), now.getMonth() + 1, 1)];
      const lists = await Promise.all(months.map(async (m) => {
        const r = await fetch(`https://api.aladhan.com/v1/calendar/${m.getFullYear()}/${m.getMonth() + 1}` +
          `?latitude=${c.lat}&longitude=${c.lng}&method=3&iso8601=true`);
        if (!r.ok) throw new Error(String(r.status));
        return (await r.json()).data as { timings: Record<string, string> }[];
      }));
      const today = new Date().setHours(0, 0, 0, 0);
      this.days.set(lists.flat()
        .map((d) => Object.fromEntries(PRAYERS.map((p) => [p, new Date(d.timings[p].slice(0, 25))])) as Day)
        .filter((d) => d.Dhuhr.getTime() >= today));
    } catch { this.error.set('Horaires indisponibles. Vérifiez votre connexion.'); }
  }
}
