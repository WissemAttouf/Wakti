import { Component } from '@angular/core';

@Component({
  selector: 'app-download',
  template: `
    <h1>Application Android</h1>
    <p>Rappel 5 minutes avant chaque prière et adhan à l'heure, même application fermée.</p>
    <a class="btn" href="https://github.com/WissemAttouf/Wakti/releases/latest/download/app-release.apk">Télécharger l'APK</a>
    <ol>
      <li>Ouvrez le fichier téléchargé.</li>
      <li>Autorisez l'installation depuis cette source si Android le demande.</li>
      <li>Autorisez la position, les notifications et les alarmes.</li>
    </ol>
  `,
})
export class Download {}
