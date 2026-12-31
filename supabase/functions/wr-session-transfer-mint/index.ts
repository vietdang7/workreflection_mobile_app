// Edge Function `wr-session-transfer-mint` — cấp mã chuyển phiên một lần
// (TTL 60s) để mobile app mở trang đăng ký Trà chiều trên web.
//
// KHÔNG tự deploy lên Supabase khi chưa review migration
// `20261231120000_cc_session_transfer_tokens.sql`.

import { createClient } from 'jsr:@supabase/supabase-js@2';
import { handleMint, isUuid } from './mint_logic.ts';

const CORS_HEADERS = {
  'Access-Control-Allow-Origin': '*',
  'Access-Control-Allow-Headers':
    'authorization, x-client-info, apikey, content-type',
  'Access-Control-Allow-Methods': 'POST, OPTIONS',
};

function json(body: Record<string, unknown>, status = 200): Response {
  return new Response(JSON.stringify(body), {
    status,
    headers: {
      ...CORS_HEADERS,
      'Content-Type': 'application/json',
      'Cache-Control': 'no-store',
    },
  });
}

Deno.serve(async (req: Request): Promise<Response> => {
  if (req.method === 'OPTIONS') {
    return new Response('ok', { headers: CORS_HEADERS });
  }
  if (req.method !== 'POST') {
    return json({ code: 'method_not_allowed' }, 405);
  }

  const authHeader = req.headers.get('Authorization') ?? '';
  if (!authHeader.startsWith('Bearer ')) {
    return json({ code: 'unauthorized' }, 401);
  }

  const supabaseUrl = Deno.env.get('SUPABASE_URL')!;
  const authClient = createClient(
    supabaseUrl,
    Deno.env.get('SUPABASE_ANON_KEY')!,
    { global: { headers: { Authorization: authHeader } } },
  );
  const { data: userData, error: authError } = await authClient.auth.getUser();
  const user = userData?.user;
  if (authError || !user) {
    return json({ code: 'unauthorized' }, 401);
  }

  let body: unknown;
  try {
    body = await req.json();
  } catch (_) {
    return json({ code: 'bad_request' }, 400);
  }

  const db = createClient(
    supabaseUrl,
    Deno.env.get('SUPABASE_SERVICE_ROLE_KEY')!,
    { auth: { persistSession: false } },
  );

  const result = await handleMint(
    {
      id: user.id,
      is_anonymous: user.is_anonymous,
      email: user.email,
    },
    body,
    {
      async findActiveWorkshop(workshopKey: string): Promise<boolean> {
        const column = isUuid(workshopKey) ? 'id' : 'slug';
        const { data, error } = await db
          .from('cc_workshops')
          .select('id')
          .eq(column, workshopKey)
          .eq('is_active', true)
          .maybeSingle();
        if (error) {
          console.error('cc_workshops lookup error:', error.message);
          return false;
        }
        return Boolean(data);
      },
      async insertToken(row) {
        const { error } = await db
          .from('cc_session_transfer_tokens')
          .insert(row);
        if (error) {
          console.error('insert transfer token error:', error.message);
        }
        return { error };
      },
      async pruneExpired(beforeIso: string) {
        const { error } = await db
          .from('cc_session_transfer_tokens')
          .delete()
          .lt('expires_at', beforeIso);
        if (error) {
          console.error('prune transfer tokens error:', error.message);
        }
      },
    },
  );

  return json(result.body, result.status);
});
