// Unit test thuần cho `mint_logic.ts` — chạy offline, không phụ thuộc jsr:.
// Chạy: deno test supabase/functions/wr-session-transfer-mint/mint_test.ts

import {
  generateTransferToken,
  handleMint,
  isUuid,
  type MintTokenRow,
  PRUNE_OLDER_THAN_MS,
  sha256Hex,
  TOKEN_TTL_SECONDS,
} from './mint_logic.ts';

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

Deno.test('từ chối người dùng chưa đăng nhập', async () => {
  const res = await handleMint(null, { workshopKey: 'test-1' }, {
    findActiveWorkshop: async () => true,
    insertToken: async () => ({ error: null }),
    pruneExpired: async () => {},
  });
  assertEquals(res.status, 401);
  assertEquals(res.body.code, 'unauthorized');
});

Deno.test('từ chối guest ẩn danh với 403 guest_fallback', async () => {
  const res = await handleMint(
    { id: 'anon-1', is_anonymous: true, email: 'anon@example.com' },
    { workshopKey: 'test-1' },
    {
      findActiveWorkshop: async () => true,
      insertToken: async () => ({ error: null }),
      pruneExpired: async () => {},
    },
  );
  assertEquals(res.status, 403);
  assertEquals(res.body.code, 'guest_fallback');
});

Deno.test('từ chối người dùng không có email với 403 guest_fallback', async () => {
  const res = await handleMint(
    { id: 'user-no-email', is_anonymous: false, email: null },
    { workshopKey: 'test-1' },
    {
      findActiveWorkshop: async () => true,
      insertToken: async () => ({ error: null }),
      pruneExpired: async () => {},
    },
  );
  assertEquals(res.status, 403);
  assertEquals(res.body.code, 'guest_fallback');
});

Deno.test('từ chối workshopKey rỗng hoặc thiếu', async () => {
  const res = await handleMint(
    { id: 'user-1', is_anonymous: false, email: 'an@gmail.com' },
    { workshopKey: '   ' },
    {
      findActiveWorkshop: async () => true,
      insertToken: async () => ({ error: null }),
      pruneExpired: async () => {},
    },
  );
  assertEquals(res.status, 400);
  assertEquals(res.body.code, 'invalid_workshop_key');
});

Deno.test('từ chối workshop không tồn tại hoặc không active', async () => {
  let inserted = false;
  const res = await handleMint(
    { id: 'user-1', is_anonymous: false, email: 'an@gmail.com' },
    { workshopKey: 'workshop-inactive' },
    {
      findActiveWorkshop: async () => false,
      insertToken: async () => {
        inserted = true;
        return { error: null };
      },
      pruneExpired: async () => {},
    },
  );
  assertEquals(res.status, 404);
  assertEquals(res.body.code, 'workshop_not_found');
  assertEquals(inserted, false);
});

Deno.test('mint hợp lệ lưu SHA-256 hash, TTL 60s, trả token base64url và prune best-effort', async () => {
  const fixedNow = Date.parse('2026-12-31T05:00:00.000Z');
  const storedRows: MintTokenRow[] = [];
  const prunedCalls: string[] = [];
  const lookedUpKeys: string[] = [];

  const res = await handleMint(
    { id: 'user-1', is_anonymous: false, email: 'an@gmail.com' },
    { workshopKey: '  tra-chieu-03  ' },
    {
      now: () => fixedNow,
      findActiveWorkshop: async (key) => {
        lookedUpKeys.push(key);
        return key === 'tra-chieu-03';
      },
      insertToken: async (row) => {
        storedRows.push(row);
        return { error: null };
      },
      pruneExpired: async (beforeIso) => {
        prunedCalls.push(beforeIso);
        throw new Error('prune failure ignored');
      },
    },
  );

  assertEquals(res.status, 200);
  assertEquals(res.body.expiresIn, TOKEN_TTL_SECONDS);
  const token = res.body.token as string;
  assert(typeof token === 'string' && token.length >= 43, 'expected 32-byte base64url token');
  assert(/^[A-Za-z0-9\-_]+$/.test(token), 'token must be base64url');
  assertEquals(lookedUpKeys, ['tra-chieu-03']);
  assertEquals(storedRows.length, 1);
  const stored = storedRows[0];
  assertEquals(stored.user_id, 'user-1');
  assertEquals(stored.workshop_key, 'tra-chieu-03');
  assertEquals(stored.token_hash, await sha256Hex(token));
  assertEquals(
    stored.expires_at,
    new Date(fixedNow + TOKEN_TTL_SECONDS * 1000).toISOString(),
  );
  assertEquals(
    prunedCalls,
    [new Date(fixedNow - PRUNE_OLDER_THAN_MS).toISOString()],
  );
});

Deno.test('trả 500 nếu ghi DB thất bại', async () => {
  const res = await handleMint(
    { id: 'user-1', is_anonymous: false, email: 'an@gmail.com' },
    { workshopKey: 'test-1' },
    {
      findActiveWorkshop: async () => true,
      insertToken: async () => ({ error: new Error('db down') }),
      pruneExpired: async () => {},
    },
  );
  assertEquals(res.status, 500);
  assertEquals(res.body.code, 'insert_failed');
});

Deno.test('isUuid và generateTransferToken', () => {
  assert(isUuid('6f1c2a3b-4d5e-4f60-8a7b-9c0d1e2f3a4b'));
  assert(!isUuid('tra-chieu-03'));
  const t1 = generateTransferToken();
  const t2 = generateTransferToken();
  assert(t1 !== t2, 'tokens should be random');
  assert(/^[A-Za-z0-9\-_]{43}$/.test(t1), '32 bytes base64url has length 43');
});
