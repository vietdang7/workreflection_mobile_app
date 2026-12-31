// Unit test thuần cho `exchange_logic.ts` — chạy offline, không phụ thuộc jsr:.
// Chạy: deno test supabase/functions/wr-session-transfer-exchange/exchange_test.ts

import {
  buildCorsHeaders,
  type ExchangeDeps,
  handleExchange,
  maskEmail,
  sha256Hex,
  type TransferTokenRow,
} from './exchange_logic.ts';

function assert(cond: unknown, message = 'Assertion failed'): asserts cond {
  if (!cond) throw new Error(message);
}

function assertEquals<T>(actual: T, expected: T, message?: string): void {
  const a = JSON.stringify(actual);
  const e = JSON.stringify(expected);
  if (a !== e) {
    throw new Error(message ?? `Expected ${e}, got ${a}`);
  }
}

interface StoreRow extends TransferTokenRow {
  token_hash: string;
}

function createFakeStore(
  rows: StoreRow[],
  emails: Record<string, string>,
  nowMs: number,
): ExchangeDeps & { rows: StoreRow[]; generateCalls: string[]; consumeCalls: number } {
  const generateCalls: string[] = [];
  const state = {
    rows,
    generateCalls,
    consumeCalls: 0,
    now: () => nowMs,
    async findValidToken(tokenHash: string, workshopKey: string, nowIso: string) {
      const found = state.rows.find(
        (r) =>
          r.token_hash === tokenHash &&
          r.workshop_key === workshopKey &&
          r.used_at === null &&
          r.expires_at > nowIso,
      );
      return found ?? null;
    },
    async consumeToken(tokenHash: string, workshopKey: string, nowIso: string) {
      state.consumeCalls += 1;
      const found = state.rows.find(
        (r) =>
          r.token_hash === tokenHash &&
          r.workshop_key === workshopKey &&
          r.used_at === null &&
          r.expires_at > nowIso,
      );
      if (!found) return null;
      found.used_at = nowIso;
      return { user_id: found.user_id };
    },
    async getUserEmail(userId: string) {
      return emails[userId] ?? null;
    },
    async generateMagicLink(email: string) {
      state.generateCalls.push(email);
      return `hashed_magic_${email}`;
    },
  };
  return state;
}

const NOW = Date.parse('2026-12-31T05:00:00.000Z');
const FUTURE = new Date(NOW + 60_000).toISOString();
const PAST = new Date(NOW - 1_000).toISOString();

Deno.test('maskEmail che bớt phần local', () => {
  assertEquals(maskEmail('anh@gmail.com'), 'a***@gmail.com');
  assertEquals(maskEmail('a@gmail.com'), 'a***@gmail.com');
  assertEquals(maskEmail('  Minh.Nguyen@workreflection.app '), 'M***@workreflection.app');
  assertEquals(maskEmail('invalid-email'), '***');
  assertEquals(maskEmail('@gmail.com'), '***@gmail.com');
});

Deno.test('CORS allow-list phản chiếu origin hợp lệ và ẩn origin lạ', () => {
  assertEquals(
    buildCorsHeaders('https://www.workreflection.app')['Access-Control-Allow-Origin'],
    'https://www.workreflection.app',
  );
  assertEquals(
    buildCorsHeaders('https://workreflection.app')['Access-Control-Allow-Origin'],
    'https://workreflection.app',
  );
  assertEquals(
    buildCorsHeaders('http://localhost:8080')['Access-Control-Allow-Origin'],
    'http://localhost:8080',
  );
  assertEquals(
    buildCorsHeaders('http://localhost:5173')['Access-Control-Allow-Origin'],
    'http://localhost:5173',
  );
  assert(
    !('Access-Control-Allow-Origin' in buildCorsHeaders('https://evil.example')),
    'unknown origin must not receive Allow-Origin',
  );
  assert(
    !('Access-Control-Allow-Origin' in buildCorsHeaders(null)),
    'null origin must not receive Allow-Origin',
  );
});

Deno.test('exchange hợp lệ khi web chưa đăng nhập trả tokenHash và tiêu thụ token', async () => {
  const rawToken = 'tok-valid-1';
  const store = createFakeStore(
    [{
      token_hash: await sha256Hex(rawToken),
      user_id: 'user-a',
      workshop_key: 'tra-chieu-03',
      expires_at: FUTURE,
      used_at: null,
    }],
    { 'user-a': 'anh@gmail.com' },
    NOW,
  );

  const res = await handleExchange(
    { token: rawToken, workshopKey: 'tra-chieu-03' },
    store,
  );
  assertEquals(res.status, 200);
  assertEquals(res.body, {
    status: 'ok',
    tokenHash: 'hashed_magic_anh@gmail.com',
    type: 'magiclink',
  });
  assertEquals(store.rows[0].used_at, new Date(NOW).toISOString());
  assertEquals(store.generateCalls, ['anh@gmail.com']);
});

Deno.test('cùng tài khoản trả already_signed_in và tiêu thụ token', async () => {
  const rawToken = 'tok-same-user';
  const store = createFakeStore(
    [{
      token_hash: await sha256Hex(rawToken),
      user_id: 'user-a',
      workshop_key: 'tra-chieu-03',
      expires_at: FUTURE,
      used_at: null,
    }],
    { 'user-a': 'anh@gmail.com' },
    NOW,
  );

  const res = await handleExchange(
    { token: rawToken, workshopKey: 'tra-chieu-03', currentUserId: 'user-a' },
    store,
  );
  assertEquals(res.status, 200);
  assertEquals(res.body, { status: 'already_signed_in' });
  assertEquals(store.rows[0].used_at, new Date(NOW).toISOString());
  assertEquals(store.generateCalls.length, 0);
});

Deno.test('khác tài khoản chưa xác nhận trả account_mismatch và KHÔNG tiêu thụ token', async () => {
  const rawToken = 'tok-mismatch';
  const store = createFakeStore(
    [{
      token_hash: await sha256Hex(rawToken),
      user_id: 'user-a',
      workshop_key: 'tra-chieu-03',
      expires_at: FUTURE,
      used_at: null,
    }],
    { 'user-a': 'anh@gmail.com', 'user-b': 'binh@gmail.com' },
    NOW,
  );

  const res = await handleExchange(
    { token: rawToken, workshopKey: 'tra-chieu-03', currentUserId: 'user-b' },
    store,
  );
  assertEquals(res.status, 200);
  assertEquals(res.body, {
    status: 'account_mismatch',
    targetEmailMasked: 'a***@gmail.com',
  });
  assertEquals(store.rows[0].used_at, null);
  assertEquals(store.consumeCalls, 0);
  assertEquals(store.generateCalls.length, 0);

  // Xác nhận đổi tài khoản với cùng token đó phải thành công và tiêu thụ token.
  const confirmed = await handleExchange(
    {
      token: rawToken,
      workshopKey: 'tra-chieu-03',
      currentUserId: 'user-b',
      confirmSwitch: true,
    },
    store,
  );
  assertEquals(confirmed.status, 200);
  assertEquals(confirmed.body, {
    status: 'ok',
    tokenHash: 'hashed_magic_anh@gmail.com',
    type: 'magiclink',
  });
  assertEquals(store.rows[0].used_at, new Date(NOW).toISOString());
  assertEquals(store.consumeCalls, 1);
  assertEquals(store.generateCalls, ['anh@gmail.com']);
});

Deno.test('replay lần 2 bị từ chối 401 invalid_or_expired', async () => {
  const rawToken = 'tok-replay';
  const store = createFakeStore(
    [{
      token_hash: await sha256Hex(rawToken),
      user_id: 'user-a',
      workshop_key: 'tra-chieu-03',
      expires_at: FUTURE,
      used_at: null,
    }],
    { 'user-a': 'anh@gmail.com' },
    NOW,
  );

  const first = await handleExchange(
    { token: rawToken, workshopKey: 'tra-chieu-03' },
    store,
  );
  assertEquals(first.status, 200);

  const second = await handleExchange(
    { token: rawToken, workshopKey: 'tra-chieu-03' },
    store,
  );
  assertEquals(second.status, 401);
  assertEquals(second.body, { code: 'invalid_or_expired' });
});

Deno.test('token hết hạn bị từ chối 401 invalid_or_expired', async () => {
  const rawToken = 'tok-expired';
  const store = createFakeStore(
    [{
      token_hash: await sha256Hex(rawToken),
      user_id: 'user-a',
      workshop_key: 'tra-chieu-03',
      expires_at: PAST,
      used_at: null,
    }],
    { 'user-a': 'anh@gmail.com' },
    NOW,
  );

  const res = await handleExchange(
    { token: rawToken, workshopKey: 'tra-chieu-03' },
    store,
  );
  assertEquals(res.status, 401);
  assertEquals(res.body, { code: 'invalid_or_expired' });
});

Deno.test('sai workshopKey bị từ chối 401 invalid_or_expired', async () => {
  const rawToken = 'tok-wrong-ws';
  const store = createFakeStore(
    [{
      token_hash: await sha256Hex(rawToken),
      user_id: 'user-a',
      workshop_key: 'tra-chieu-03',
      expires_at: FUTURE,
      used_at: null,
    }],
    { 'user-a': 'anh@gmail.com' },
    NOW,
  );

  const res = await handleExchange(
    { token: rawToken, workshopKey: 'tra-chieu-99' },
    store,
  );
  assertEquals(res.status, 401);
  assertEquals(res.body, { code: 'invalid_or_expired' });
  assertEquals(store.rows[0].used_at, null);
});
