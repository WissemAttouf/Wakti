import { Component, computed, effect, inject, OnDestroy, signal } from '@angular/core';
import { DecimalPipe } from '@angular/common';
import { Store } from '../core/store';
import { qiblaTurn } from '../core/logic';

@Component({
  selector: 'app-qibla',
  imports: [DecimalPipe],
  template: `
    <h1>Qibla</h1>
    @if (error()) { <p class="card warn">{{ error() }}</p> }
    @if (angle() !== null) {
      <div class="dial"><span class="needle" [style.transform]="'rotate(' + rotation() + 'deg)'">▲</span></div>
      <p class="count">{{ angle() | number: '1.0-1' }}°</p>
      <p class="muted">depuis le nord. @if (heading() === null) { Sur téléphone, activez la boussole. }</p>
      <button (click)="compass()">Activer la boussole</button>
    } @else if (!s.coords()) { <p class="muted">En attente de votre position.</p> }
  `,
})
export class Qibla implements OnDestroy {
  readonly s = inject(Store);
  readonly angle = signal<number | null>(null);
  readonly heading = signal<number | null>(null);
  readonly error = signal('');
  readonly rotation = computed(() => qiblaTurn(this.angle() ?? 0, this.heading() ?? 0));

  constructor() {
    effect(() => {
      const c = this.s.coords();
      if (!c) return;
      fetch(`https://api.aladhan.com/v1/qibla/${c.lat}/${c.lng}`)
        .then((r) => r.json())
        .then((j) => this.angle.set(j.data.direction))
        .catch(() => this.error.set('Direction indisponible. Vérifiez votre connexion.'));
    });
  }

  private readonly onTurn = (e: any) => {
    const h = e.webkitCompassHeading ?? (e.absolute && e.alpha !== null ? 360 - e.alpha : null);
    if (h !== null) this.heading.set(h);
  };

  async compass() {
    const D = (window as any).DeviceOrientationEvent;
    if (D?.requestPermission && (await D.requestPermission()) !== 'granted') return;
    window.addEventListener('deviceorientationabsolute', this.onTurn);
    window.addEventListener('deviceorientation', this.onTurn);
  }

  ngOnDestroy() {
    window.removeEventListener('deviceorientationabsolute', this.onTurn);
    window.removeEventListener('deviceorientation', this.onTurn);
  }
}
