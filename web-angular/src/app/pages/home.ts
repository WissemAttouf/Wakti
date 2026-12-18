import { Component, computed, inject, OnDestroy, signal } from '@angular/core';
import { DatePipe } from '@angular/common';
import { Store } from '../core/store';
import { countdown, LABELS, nextPrayer, PRAYERS } from '../core/logic';

@Component({
  selector: 'app-home',
  imports: [DatePipe],
  template: `
    <h1>Prières</h1>
    @if (s.error()) { <p class="card warn">{{ s.error() }} <button (click)="s.locate()">Réessayer</button></p> }
    @if (next(); as n) {
      <section class="hero">
        <span class="muted">Prochaine prière</span>
        <div class="row"><strong>{{ labels[n.name][0] }}</strong><b>{{ n.time | date: 'HH:mm' }}</b></div>
        <div class="count">{{ count() }}</div>
        <button (click)="play(n.name)">{{ playing() ? 'Arrêter' : "Écouter l'adhan" }}</button>
      </section>
      <ul>
        @for (p of prayers; track p) {
          <li class="card row" [class.on]="n.name === p">
            <span>{{ labels[p][0] }} <small class="muted">{{ labels[p][1] }}</small></span>
            <b>{{ s.days()[0][p] | date: 'HH:mm' }}</b>
          </li>
        }
      </ul>
      <p class="muted">Pour l'adhan même application fermée, installez l'application Android.</p>
    } @else if (!s.error()) { <p class="muted">Chargement des horaires…</p> }
  `,
})
export class Home implements OnDestroy {
  readonly s = inject(Store);
  readonly prayers = PRAYERS;
  readonly labels = LABELS;
  readonly playing = signal(false);
  private readonly now = signal(new Date());
  readonly next = computed(() => nextPrayer(this.s.days(), this.now()));
  readonly count = computed(() => countdown((this.next()?.time.getTime() ?? 0) - this.now().getTime()));
  private readonly timer = setInterval(() => this.now.set(new Date()), 1000);
  private audio?: HTMLAudioElement;

  play(name: string) {
    if (this.playing()) { this.audio?.pause(); this.playing.set(false); return; }
    const file = name === 'Fajr' ? 'fajr' : name === 'Maghrib' ? 'maghrib' : 'standard';
    this.audio = new Audio(`audio/adhan-${file}.mp3`);
    this.audio.onended = () => this.playing.set(false);
    void this.audio.play().then(() => this.playing.set(true));
  }

  ngOnDestroy() { clearInterval(this.timer); this.audio?.pause(); }
}
