/// The app's own link for Google and Facebook to return to. It must be in the
/// Supabase project's Redirect URLs, and the Android/iOS link filters accept it.
const oauthAppRedirect = 'smartcrops://login-callback';

/// Where the provider sends the Farmer after sign-in.
///
/// Without an explicit address Supabase falls back to its Site URL, which on a
/// phone is not a place the phone can reach.
String oauthRedirectUrl({required bool isWeb, String? webOrigin}) =>
    isWeb ? '$webOrigin/' : oauthAppRedirect;
