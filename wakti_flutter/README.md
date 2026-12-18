# Wakti (Android, Flutter)

L'application affiche le site https://wakti-ashen.vercel.app (mêmes fonctions, même design) et ajoute les **alarmes natives** : rappel N minutes avant chaque prière et **adhan à l'heure exacte**, même application fermée.

- La position, la méthode et l'école choisies dans le site sont lues par l'application : les alarmes suivent les horaires affichés.
- Bouton cloche : réglage du rappel, des prières concernées, test de l'adhan.
- Internet nécessaire pour charger le site ; les alarmes déjà programmées (~2 mois) sonnent hors ligne.
- Connexion Google indisponible dans l'application (refusée par Google dans une WebView).
- FCM : actif seulement si `android/app/google-services.json` est présent.

## Build
`flutter test && flutter build apk --release` — signature : `android/key.properties` et `android/wakti-release.jks` (non versionnés, à sauvegarder).
