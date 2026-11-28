export type ScanAuthorization =
  | { ok: true; userId: string }
  | { ok: false; status: 400 | 401 | 403; error: string };

export function authorizeScanRequest(
  authenticatedUserId: string | null | undefined,
  requestedUserId: unknown,
): ScanAuthorization {
  if (!authenticatedUserId) {
    return { ok: false, status: 401, error: 'Authentication required' };
  }
  if (typeof requestedUserId !== 'string' || requestedUserId.trim().length === 0) {
    return { ok: false, status: 400, error: 'Missing required parameters: imageUrl or userId' };
  }
  if (requestedUserId !== authenticatedUserId) {
    return { ok: false, status: 403, error: 'userId does not match the authenticated farmer' };
  }
  return { ok: true, userId: authenticatedUserId };
}

export function buildCorsHeaders(
  origin: string | null | undefined,
  allowedOrigins: readonly string[],
): Record<string, string> {
  const headers: Record<string, string> = {
    'Access-Control-Allow-Headers': 'authorization, x-client-info, apikey, content-type',
    'Access-Control-Allow-Methods': 'POST, OPTIONS',
    Vary: 'Origin',
  };
  if (origin && allowedOrigins.includes(origin)) {
    headers['Access-Control-Allow-Origin'] = origin;
  }
  return headers;
}

export type ImageUrlCheck = { ok: true } | { ok: false; error: string };

/**
 * The function downloads the photo itself, so it must only be pointed at the
 * Farmer's own folder in this project's scan-images bucket. Anything else would
 * let a caller make the server fetch an arbitrary address.
 */
export function validateScanImageUrl(
  imageUrl: unknown,
  supabaseUrl: string,
  userId: string,
): ImageUrlCheck {
  const refused: ImageUrlCheck = { ok: false, error: 'imageUrl is not one of your uploaded scan photos' };
  if (typeof imageUrl !== 'string') return refused;

  let url: URL;
  let project: URL;
  try {
    url = new URL(imageUrl);
    project = new URL(supabaseUrl);
  } catch {
    return refused;
  }

  // The URL parser resolves "../", so compare the cleaned-up path.
  const folder = `/storage/v1/object/public/scan-images/${userId}/`;
  if (url.origin !== project.origin || !url.pathname.startsWith(folder)) return refused;
  return { ok: true };
}
