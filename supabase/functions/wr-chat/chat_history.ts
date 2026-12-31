// Nạp lịch sử của một cuộc trò chuyện để làm ngữ cảnh cho model.
//
// Tách khỏi `index.ts` để `deno test` chạy được mà không cần mạng.

import type { SupabaseClient } from 'jsr:@supabase/supabase-js@2';

export type ChatRow = { role: 'user' | 'assistant'; content: string };

export type LoadChatHistoryOptions = {
  userId: string;
  /// null = cuộc mới, chưa có lịch sử.
  conversationId: string | null;
  limit: number;
  /// true (app mới): bỏ các lượt trước lần thu hồi quyền đọc gần nhất.
  /// false (app cũ): giữ nguyên hành vi cũ.
  respectEpisodePermissions: boolean;
};

/// Trả các lượt MỚI NHẤT TRƯỚC; người gọi tự đảo lại theo thứ tự thời gian.
///
/// Trợ lý thường nhắc lại nguyên văn ghi nhận trong câu trả lời, nên nạp lại các
/// lượt cũ là đưa đúng phần người dùng vừa thu hồi cho model đọc. Chặn ở đây chứ
/// không ở app, vì mở lại app hay mở lại cuộc cũ đều đi qua chỗ này.
export async function loadChatHistory(
  db: SupabaseClient,
  options: LoadChatHistoryOptions,
): Promise<ChatRow[]> {
  const { userId, conversationId, limit, respectEpisodePermissions } = options;
  if (!conversationId) return [];

  let cutoff: string | null = null;
  if (respectEpisodePermissions) {
    const { data, error } = await db
      .from('wr_ai_consent')
      .select('chat_history_cutoff_at')
      .eq('user_id', userId)
      .maybeSingle();
    // Không biết mốc thu hồi thì coi như không được đọc: trợ lý quên vài lượt
    // còn hơn đọc lại thứ người dùng đã thu hồi.
    if (error) {
      console.error('Không đọc được mốc thu hồi:', error.message);
      return [];
    }
    cutoff = (data?.chat_history_cutoff_at as string | null | undefined) ?? null;
  }

  let query = db
    .from('wr_chat_messages')
    .select('role, content')
    .eq('conversation_id', conversationId);
  if (cutoff) query = query.gt('created_at', cutoff);

  const { data } = await query
    .order('created_at', { ascending: false })
    .limit(limit);
  return (data ?? []) as ChatRow[];
}
