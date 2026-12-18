# Wakti (Flutter)

Horaires de prière, **rappel N min avant**, **adhan à l'heure exacte**, **Qibla via l'API Aladhan**, douas hors ligne, Coran, compte Supabase, FCM.

## Alertes
- Programmées localement (`flutter_local_notifications`, alarmes exactes) : fonctionnent hors ligne et après redémarrage. Fenêtre glissante de ~2 mois, recalculée à chaque ouverture.
- FCM (`firebase_messaging`) : activé dès que `android/app/google-services.json` est présent (sujet `wakti-all`, jeton enregistré dans `wakti_fcm_tokens`). Messages *data* attendus : `{type: adhan|reminder, prayer: Fajr|Dhuhr|Asr|Maghrib|Isha}`.

## Supabase
Appliquer `../supabase/wakti_fcm_tokens.sql` (RLS : chaque utilisateur ne voit que ses jetons). Clé **publique** uniquement dans l'APK.

## Build
`SUPABASE_URL=... SUPABASE_ANON_KEY=... ./scripts/build_apk.sh`
La signature release utilise `android/key.properties` + `android/wakti-release.jks` (non versionnés : à sauvegarder !).
