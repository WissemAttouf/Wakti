import { Component, computed, signal } from '@angular/core';

interface Dua { cat: string; title: string; arabic: string; translation: string; source: string }

@Component({
  selector: 'app-duas',
  template: `
    <h1>Douas</h1>
    <input type="search" aria-label="Rechercher une doua" placeholder="Rechercher" (input)="q.set($any($event.target).value)" />
    @for (d of list(); track d.title) {
      <article class="card">
        <h2>{{ d.title }}</h2>
        <p class="ar" lang="ar" dir="rtl">{{ d.arabic }}</p>
        <p>{{ d.translation }}</p>
        <small class="muted">{{ d.cat }} · {{ d.source }}</small>
      </article>
    } @empty { <p class="muted">Aucune doua trouvée.</p> }
  `,
})
export class Duas {
  readonly q = signal('');
  private readonly all = signal<Dua[]>([]);
  readonly list = computed(() => {
    const q = this.q().toLowerCase();
    return this.all().filter((d) => (d.title + d.translation + d.arabic + d.cat).toLowerCase().includes(q));
  });
  constructor() { void fetch('duas.json').then((r) => r.json()).then((d) => this.all.set(d)); }
}
