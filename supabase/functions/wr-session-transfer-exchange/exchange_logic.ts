// Logic thuần của Edge Function `wr-session-transfer-exchange`.
// Không import `jsr:` hoặc Supabase SDK để chạy `deno test` hoàn toàn offline.

export const ALLOWED_ORIGINS = new Set<string>([
  'https://www.workreflection.app',
  'https://workreflection.app',
  'http://localhost:8080',
  'http://localhost:5173',
]);

export function buildCorsHeaders(
  origin: string | null,
): Record<string, string> {
  const headers: Record<string, string> = {
    'Access-Control-Allow-Headers':
      'authorization, x-client-info, apikey, content-type',
    'Access-Control-Allow-Methods': 'POST, OPTIONS',
    Vary: 'Origin',
  };
  if (origin && ALLOWED_ORIGINS.has(origin)) {
    headers['Access-Control-Allow-Origin'] = origin;
  }
  return headers;
}

export function maskEmail(email: string): string {
  const trimmed = email.trim();
  const atIndex = trimmed.indexOf('@');
  if (atIndex < 0 || atIndex === trimmed.length - 1) return '***';
  const local = trimmed.slice(0, atIndex);
  const domain = trimmed.slice(atIndex + 1);
  if (!local) return `***@${domain}`;
  return `${local[0]}***@${domain}`;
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

export interface TransferTokenRow {
  user_id: string;
  workshop_key: string;
  expires_at: string;
  used_at: string | null;
}

export interface ExchangeDeps {
  findValidToken(
    tokenHash: string,
    workshopKey: string,
    nowIso: string,
  ): Promise<TransferTokenRow | null>;
  consumeToken(
    tokenHash: string,
    workshopKey: string,
    nowIso: string,
  ): Promise<{ user_id: string } | null>;
  getUserEmail(userId: string): Promise<string | null>;
  generateMagicLink(email: string): Promise<string | null>;
  now?: () => number;
}

export interface ExchangeResult {
  status: number;
  body: Record<string, unknown>;
}

export async function handleExchange(
  body: unknown,
  deps: ExchangeDeps,
): Promise<ExchangeResult> {
  if (!body || typeof body !== 'object') {
    return { status: 400, body: { code: 'bad_request' } };
  }

  const payload = body as Record<string, unknown>;
  const token = typeof payload.token === 'string' ? payload.token.trim() : '';
  const workshopKey = typeof payload.workshopKey === 'string'
    ? payload.workshopKey.trim()
    : '';
  if (!token || !workshopKey) {
    return { status: 401, body: { code: 'invalid_or_expired' } };
  }

  const rawCurrentUserId = payload.currentUserId;
  const currentUserId =
    typeof rawCurrentUserId === 'string' && rawCurrentUserId.trim().length > 0
      ? rawCurrentUserId.trim()
      : null;
  const confirmSwitch = payload.confirmSwitch === true;

  const nowIso = new Date((deps.now ?? Date.now)()).toISOString();
  const tokenHash = await sha256Hex(token);

  const row = await deps.findValidToken(tokenHash, workshopKey, nowIso);
  if (!row) {
    return { status: 401, body: { code: 'invalid_or_expired' } };
  }

  // Cùng tài khoản đang đăng nhập trên web: tiêu thụ token nguyên tử và báo đã đăng nhập.
  if (currentUserId && currentUserId === row.user_id) {
    const consumed = await deps.consumeToken(tokenHash, workshopKey, nowIso);
    if (!consumed) {
      return { status: 401, body: { code: 'invalid_or_expired' } };
    }
    return { status: 200, body: { status: 'already_signed_in' } };
  }

  // Điểm bổ sung #3: khác tài khoản và chưa xác nhận đổi → KHÔNG tiêu thụ token.
  if (currentUserId && currentUserId !== row.user_id && !confirmSwitch) {
    const email = await deps.getUserEmail(row.user_id);
    if (!email) {
      return { status: 401, body: { code: 'invalid_or_expired' } };
    }
    return {
      status: 200,
      body: {
        status: 'account_mismatch',
        targetEmailMasked: maskEmail(email),
      },
    };
  }

  // Chưa đăng nhập hoặc đã xác nhận đổi tài khoản: tiêu thụ nguyên tử rồi phát magic link.
  const consumed = await deps.consumeToken(tokenHash, workshopKey, nowIso);
  if (!consumed) {
    return { status: 401, body: { code: 'invalid_or_expired' } };
  }

  const email = await deps.getUserEmail(consumed.user_id);
  if (!email) {
    return { status: 500, body: { code: 'user_lookup_failed' } };
  }

  const hashedToken = await deps.generateMagicLink(email);
  if (!hashedToken) {
    return { status: 500, body: { code: 'link_generation_failed' } };
  }

  return {
    status: 200,
    body: {
      status: 'ok',
      tokenHash: hashedToken,
      type: 'magiclink',
    },
  };
}
