import { Routes } from '@angular/router';
import { Home } from './pages/home';

export const routes: Routes = [
  { path: '', component: Home, title: 'Wakti · Prières' },
  { path: 'qibla', title: 'Wakti · Qibla', loadComponent: () => import('./pages/qibla').then((m) => m.Qibla) },
  { path: 'douas', title: 'Wakti · Douas', loadComponent: () => import('./pages/duas').then((m) => m.Duas) },
  { path: 'coran', title: 'Wakti · Coran', loadComponent: () => import('./pages/quran').then((m) => m.Quran) },
  { path: 'compte', title: 'Wakti · Compte', loadComponent: () => import('./pages/account').then((m) => m.Account) },
  { path: 'android', title: 'Wakti · Application Android', loadComponent: () => import('./pages/download').then((m) => m.Download) },
  { path: '**', redirectTo: '' },
];
