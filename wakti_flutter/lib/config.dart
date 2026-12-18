/// Valeurs injectées au build : --dart-define=SUPABASE_URL=... --dart-define=SUPABASE_ANON_KEY=...
/// (clé publique « anon » de Supabase, jamais la clé service_role).
const supabaseUrl = String.fromEnvironment('SUPABASE_URL');
const supabaseAnonKey = String.fromEnvironment('SUPABASE_ANON_KEY');
bool get supabaseConfigured => supabaseUrl.isNotEmpty && supabaseAnonKey.isNotEmpty;
