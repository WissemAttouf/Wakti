import { Component, inject, OnDestroy, signal } from '@angular/core';
import { Store } from '../core/store';

@Component({
  selector: 'app-quran',
  template: `
    @if (current(); as c) {
      <button (click)="current.set(null); stop()">← Sourates</button>
      <h1>{{ c.name }}</h1>
      @for (a of ayahs(); track a.n; let i = $index) {
        <article class="card">
          <p class="ar" lang="ar" dir="rtl">{{ a.ar }} ﴿{{ a.n }}﴾</p>
          <p class="muted">{{ a.fr }}</p>
          <button (click)="play(c.number, a.n)">{{ playing() === a.n ? 'Pause' : 'Écouter' }}</button>
          <button [attr.aria-pressed]="s.marks().includes(c.number + ':' + i)" (click)="s.toggle(c.number, i)">
            {{ s.marks().includes(c.number + ':' + i) ? '★ Marqué' : '☆ Marquer' }}
          </button>
        </article>
      } @empty { <p class="muted">{{ error() || 'Chargement…' }}</p> }
    } @else {
      <h1>Coran</h1>
      @for (x of surahs(); track x.number) {
        <button class="card row" (click)="open(x)"><span>{{ x.number }}. {{ x.englishName }}</span><span class="ar-s">{{ x.name }}</span></button>
      } @empty { <p class="muted">{{ error() || 'Chargement…' }}</p> }
    }
  `,
})
export class Quran implements OnDestroy {
  readonly s = inject(Store);
  readonly surahs = signal<any[]>([]);
  readonly current = signal<{ number: number; name: string } | null>(null);
  readonly ayahs = signal<{ n: number; ar: string; fr: string }[]>([]);
  readonly playing = signal(0);
  readonly error = signal('');
  private audio = new Audio();

  constructor() {
    this.audio.onended = () => this.playing.set(0);
    this.get('surah').then((d) => this.surahs.set(d)).catch(() => this.error.set('Coran indisponible.'));
  }

  private async get(path: string) {
    const r = await fetch('https://api.alquran.cloud/v1/' + path);
    if (!r.ok) throw new Error(String(r.status));
    return (await r.json()).data;
  }

  async open(x: { number: number; englishName: string }) {
    this.current.set({ number: x.number, name: x.englishName });
    this.ayahs.set([]);
    this.error.set('');
    try {
      const [ar, fr] = await this.get(`surah/${x.number}/editions/quran-uthmani,fr.hamidullah`);
      if (this.current()?.number !== x.number) return;
      this.ayahs.set(ar.ayahs.map((a: any, i: number) => ({ n: a.numberInSurah, ar: a.text, fr: fr.ayahs[i].text })));
    } catch { this.error.set('Sourate indisponible.'); }
  }

  play(surah: number, ayah: number) {
    if (this.playing() === ayah) return this.stop();
    const pad = (v: number) => String(v).padStart(3, '0');
    this.audio.src = `https://everyayah.com/data/Alafasy_128kbps/${pad(surah)}${pad(ayah)}.mp3`;
    void this.audio.play().then(() => this.playing.set(ayah));
  }

  stop() { this.audio.pause(); this.playing.set(0); }
  ngOnDestroy() { this.stop(); }
}
