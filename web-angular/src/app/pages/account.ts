import { Component, inject, signal } from '@angular/core';
import { FormsModule } from '@angular/forms';
import { Store } from '../core/store';

@Component({
  selector: 'app-account',
  imports: [FormsModule],
  template: `
    <h1>Compte</h1>
    @if (!s.cloud()) { <p class="card muted">La connexion n'est pas encore activée sur cette version.</p> }
    @else if (s.user(); as u) {
      <p class="card">Connecté : {{ u.email }}</p>
      <button (click)="s.cloud()!.auth.signOut()">Se déconnecter</button>
    } @else {
      <form (ngSubmit)="submit(false)">
        <label>E-mail <input type="email" name="email" autocomplete="email" required [(ngModel)]="email" /></label>
        <label>Mot de passe <input type="password" name="password" autocomplete="current-password" required [(ngModel)]="password" /></label>
        <button type="submit">Connexion</button>
        <button type="button" (click)="submit(true)">Créer un compte</button>
      </form>
      <p role="status" class="warn">{{ message() }}</p>
    }
  `,
})
export class Account {
  readonly s = inject(Store);
  readonly message = signal('');
  email = '';
  password = '';

  async submit(signUp: boolean) {
    const auth = this.s.cloud()!.auth;
    const c = { email: this.email.trim(), password: this.password };
    const { error } = signUp ? await auth.signUp(c) : await auth.signInWithPassword(c);
    this.message.set(error ? error.message : signUp ? 'Compte créé. Vérifiez votre e-mail.' : '');
  }
}
