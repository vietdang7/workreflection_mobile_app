// Edge Function `wr-session-transfer-exchange` — đổi mã chuyển phiên một lần
// từ app sang magiclink hashed_token để web tự đăng nhập khi mở trang Trà chiều.
//
// KHÔNG tự deploy lên Supabase khi chưa review migration
// `20261231120000_cc_session_transfer_tokens.sql`.

import { createClient } from 'jsr:@supabase/supabase-js@2';
import { buildCorsHeaders, handleExchange } from './exchange_logic.ts';

function json(
  body: Record<string, unknown>,
  status: number,
  corsHeaders: Record<string, string>,
): Response {
  return new Response(JSON.stringify(body), {
    status,
    headers: {
      ...corsHeaders,
      'Content-Type': 'application/json',
      'Cache-Control': 'no-store',
    },
  });
}

Deno.serve(async (req: Request): Promise<Response> => {
  const corsHeaders = buildCorsHeaders(req.headers.get('Origin'));

  if (req.method === 'OPTIONS') {
    return new Response('ok', { headers: corsHeaders });
  }
  if (req.method !== 'POST') {
    return json({ code: 'method_not_allowed' }, 405, corsHeaders);
  }

  let body: unknown;
  try {
    body = await req.json();
  } catch (_) {
    return json({ code: 'bad_request' }, 400, corsHeaders);
  }

  const db = createClient(
    Deno.env.get('SUPABASE_URL')!,
    Deno.env.get('SUPABASE_SERVICE_ROLE_KEY')!,
    { auth: { persistSession: false } },
  );

  const result = await handleExchange(body, {
    async findValidToken(tokenHash, workshopKey, nowIso) {
      const { data, error } = await db
        .from('cc_session_transfer_tokens')
        .select('user_id, workshop_key, expires_at, used_at')
        .eq('token_hash', tokenHash)
        .eq('workshop_key', workshopKey)
        .is('used_at', null)
        .gt('expires_at', nowIso)
        .maybeSingle();
      if (error) {
        console.error('lookup transfer token error:', error.message);
        return null;
      }
      return data;
    },
    async consumeToken(tokenHash, workshopKey, nowIso) {
      const { data, error } = await db
        .from('cc_session_transfer_tokens')
        .update({ used_at: nowIso })
        .eq('token_hash', tokenHash)
        .eq('workshop_key', workshopKey)
        .is('used_at', null)
        .gt('expires_at', nowIso)
        .select('user_id')
        .maybeSingle();
      if (error) {
        console.error('consume transfer token error:', error.message);
        return null;
      }
      return data;
    },
    async getUserEmail(userId) {
      const { data, error } = await db.auth.admin.getUserById(userId);
      if (error || !data?.user?.email) {
        if (error) console.error('getUserById error:', error.message);
        return null;
      }
      return data.user.email;
    },
    async generateMagicLink(email) {
      const { data, error } = await db.auth.admin.generateLink({
        type: 'magiclink',
        email,
      });
      if (error || !data?.properties?.hashed_token) {
        if (error) console.error('generateLink error:', error.message);
        return null;
      }
      return data.properties.hashed_token;
    },
  });

  return json(result.body, result.status, corsHeaders);
});
