#!/usr/bin/env bash
# Usage : SUPABASE_URL=https://xxx.supabase.co SUPABASE_ANON_KEY=<clé publique> ./scripts/build_apk.sh
# Refuse les clés secrètes : une clé « sb_secret_ » ou « service_role » ne doit JAMAIS être embarquée dans un APK.
set -euo pipefail
: "${SUPABASE_URL:?SUPABASE_URL manquant}"
: "${SUPABASE_ANON_KEY:?SUPABASE_ANON_KEY manquant}"
case "$SUPABASE_ANON_KEY" in
  sb_secret_*) echo "ERREUR : clé secrète détectée. Utilisez la clé publique (sb_publishable_... ou anon)."; exit 1;;
esac
if [[ "$SUPABASE_ANON_KEY" == eyJ* ]]; then
  role=$(echo "$SUPABASE_ANON_KEY" | cut -d. -f2 | tr '_-' '/+' | base64 -d 2>/dev/null | grep -o '"role":"[a-z_]*"' || true)
  [[ "$role" == *service_role* ]] && { echo "ERREUR : clé service_role détectée."; exit 1; }
fi
flutter test
flutter build apk --release \
  --dart-define=SUPABASE_URL="$SUPABASE_URL" \
  --dart-define=SUPABASE_ANON_KEY="$SUPABASE_ANON_KEY"
echo "APK : build/app/outputs/flutter-apk/app-release.apk"
