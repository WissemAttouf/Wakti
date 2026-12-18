import { Component } from '@angular/core';
import { RouterLink, RouterLinkActive, RouterOutlet } from '@angular/router';

@Component({
  selector: 'app-root',
  imports: [RouterOutlet, RouterLink, RouterLinkActive],
  template: `
    <header><a routerLink="/" class="brand">وقتي <span>Wakti</span></a><a routerLink="/android" class="btn">Android</a></header>
    <nav aria-label="Principal">
      @for (l of links; track l[0]) {
        <a [routerLink]="l[0]" routerLinkActive="on" [routerLinkActiveOptions]="{ exact: true }">{{ l[1] }}</a>
      }
    </nav>
    <main><router-outlet /></main>
  `,
})
export class App {
  readonly links = [['/', 'Prières'], ['/qibla', 'Qibla'], ['/douas', 'Douas'], ['/coran', 'Coran'], ['/compte', 'Compte']];
}
