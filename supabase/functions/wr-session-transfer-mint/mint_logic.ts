// Logic thuần của Edge Function `wr-session-transfer-mint`.
// Không import `jsr:` hoặc Supabase SDK để chạy `deno test` hoàn toàn offline.

export const TOKEN_TTL_SECONDS = 60;
export const PRUNE_OLDER_THAN_MS = 60 * 60 * 1000;
const MAX_WORKSHOP_KEY_LEN = 200;

const UUID_RE =
  /^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$/i;

export function isUuid(value: string): boolean {
  return UUID_RE.test(value);
}

export function bytesToBase64Url(bytes: Uint8Array): string {
  let binary = '';
  for (let i = 0; i < bytes.length; i++) {
    binary += String.fromCharCode(bytes[i]);
  }
  return btoa(binary)
    .replace(/\+/g, '-')
    .replace(/\//g, '_')
    .replace(/=+$/g, '');
}

export function generateTransferToken(): string {
  const bytes = new Uint8Array(32);
  crypto.getRandomValues(bytes);
  return bytesToBase64Url(bytes);
}

export async function sha256Hex(value: string): Promise<string> {
  const encoded = new TextEncoder().encode(value);
  const digest = await crypto.subtle.digest('SHA-256', encoded);
  const bytes = new Uint8Array(digest);
  let hex = '';
  for (let i = 0; i < bytes.length; i++) {
    hex += bytes[i].toString(16).padStart(2, '0');
  }
  return hex;
}

export interface MintUser {
  id: string;
  is_anonymous?: boolean;
  email?: string | null;
}

export interface MintTokenRow {
  token_hash: string;
  user_id: string;
  workshop_key: string;
  expires_at: string;
}

export interface MintDeps {
  findActiveWorkshop(workshopKey: string): Promise<boolean>;
  insertToken(row: MintTokenRow): Promise<{ error: unknown | null }>;
  pruneExpired(beforeIso: string): Promise<void>;
  now?: () => number;
  generateToken?: () => string;
}

export interface MintResult {
  status: number;
  body: Record<string, unknown>;
}

export async function handleMint(
  user: MintUser | null,
  body: unknown,
  deps: MintDeps,
): Promise<MintResult> {
  if (!user || !user.id) {
    return { status: 401, body: { code: 'unauthorized' } };
  }

  if (user.is_anonymous === true || !user.email || !user.email.trim()) {
    return { status: 403, body: { code: 'guest_fallback' } };
  }

  const rawKey = (body && typeof body === 'object')
    ? (body as Record<string, unknown>).workshopKey
    : undefined;
  const workshopKey = typeof rawKey === 'string' ? rawKey.trim() : '';
  if (!workshopKey || workshopKey.length > MAX_WORKSHOP_KEY_LEN) {
    return { status: 400, body: { code: 'invalid_workshop_key' } };
  }

  const exists = await deps.findActiveWorkshop(workshopKey);
  if (!exists) {
    return { status: 404, body: { code: 'workshop_not_found' } };
  }

  const nowMs = (deps.now ?? Date.now)();
  const token = (deps.generateToken ?? generateTransferToken)();
  const tokenHash = await sha256Hex(token);
  const expiresAt = new Date(nowMs + TOKEN_TTL_SECONDS * 1000).toISOString();

  const { error } = await deps.insertToken({
    token_hash: tokenHash,
    user_id: user.id,
    workshop_key: workshopKey,
    expires_at: expiresAt,
  });
  if (error) {
    return { status: 500, body: { code: 'insert_failed' } };
  }

  // Dọn best-effort các token đã hết hạn quá 1 giờ; lỗi dọn không làm hỏng mint.
  try {
    await deps.pruneExpired(new Date(nowMs - PRUNE_OLDER_THAN_MS).toISOString());
  } catch (_) {
    // Bỏ qua lỗi dọn dẹp.
  }

  return {
    status: 200,
    body: { token, expiresIn: TOKEN_TTL_SECONDS },
  };
}
