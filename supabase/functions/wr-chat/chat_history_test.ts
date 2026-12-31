import { assertEquals } from 'jsr:@std/assert@1';
import { loadChatHistory } from './chat_history.ts';

const CUTOFF = '2026-12-31T05:00:00.000Z';
const MESSAGES = [
  { conversation_id: 'c1', role: 'user', content: 'sau thu hồi', created_at: '2026-12-31T06:00:00.000Z' },
  { conversation_id: 'c1', role: 'assistant', content: 'trước thu hồi', created_at: '2026-12-31T04:00:00.000Z' },
  { conversation_id: 'c2', role: 'user', content: 'cuộc khác', created_at: '2026-12-31T06:00:00.000Z' },
];

function fakeDb(cutoff: string | null, consentError = false) {
  const tables: string[] = [];
  const from = (table: string) => {
    tables.push(table);
    let rows = table === 'wr_chat_messages'
      ? [...MESSAGES]
      : [] as typeof MESSAGES;
    const self: Record<string, unknown> = {};
    self.select = self.order = () => self;
    self.eq = (col: string, val: unknown) => {
      if (table === 'wr_chat_messages') {
        rows = rows.filter((r) => (r as Record<string, unknown>)[col] === val);
      }
      return self;
    };
    self.gt = (_col: string, val: string) => {
      rows = rows.filter((r) => r.created_at > val);
      return self;
    };
    self.limit = (n: number) => Promise.resolve({ data: rows.slice(0, n) });
    self.maybeSingle = () =>
      Promise.resolve(
        consentError
          ? { data: null, error: { message: 'hỏng' } }
          : { data: { chat_history_cutoff_at: cutoff }, error: null },
      );
    return self;
  };
  // deno-lint-ignore no-explicit-any
  return { db: { from } as any, tables };
}

const load = (
  db: ReturnType<typeof fakeDb>['db'],
  respectEpisodePermissions: boolean,
  conversationId: string | null = 'c1',
) =>
  loadChatHistory(db, {
    userId: 'u1',
    conversationId,
    limit: 20,
    respectEpisodePermissions,
  }).then((rows) => rows.map((r) => r.content));

Deno.test('app mới: mở lại cuộc cũ KHÔNG nạp lượt trước lần thu hồi', async () => {
  assertEquals(await load(fakeDb(CUTOFF).db, true), ['sau thu hồi']);
});

Deno.test('app mới: chưa từng thu hồi thì giữ đủ lịch sử của đúng cuộc đó', async () => {
  assertEquals(await load(fakeDb(null).db, true), ['sau thu hồi', 'trước thu hồi']);
});

Deno.test('app mới: không đọc được mốc thu hồi thì không nạp lịch sử', async () => {
  assertEquals(await load(fakeDb(CUTOFF, true).db, true), []);
});

Deno.test('app cũ: giữ nguyên lịch sử và không đọc mốc thu hồi', async () => {
  const { db, tables } = fakeDb(CUTOFF);
  assertEquals(await load(db, false), ['sau thu hồi', 'trước thu hồi']);
  assertEquals(tables.includes('wr_ai_consent'), false);
});

Deno.test('cuộc mới thì không có lịch sử', async () => {
  assertEquals(await load(fakeDb(null).db, true, null), []);
});
