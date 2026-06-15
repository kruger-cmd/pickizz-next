-- Streaks table (view-once ephemeral content)
CREATE TABLE public.streaks (
  id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
  sender_id UUID NOT NULL REFERENCES public.profiles(id) ON DELETE CASCADE,
  recipient_id UUID NOT NULL REFERENCES public.profiles(id) ON DELETE CASCADE,
  media_url TEXT NOT NULL,
  media_type TEXT NOT NULL CHECK (media_type IN ('image', 'video')),
  caption TEXT,
  viewed BOOLEAN DEFAULT FALSE,
  viewed_at TIMESTAMPTZ,
  expires_at TIMESTAMPTZ NOT NULL,
  created_at TIMESTAMPTZ DEFAULT NOW()
);

-- Indexes
CREATE INDEX idx_streaks_recipient ON public.streaks (recipient_id, expires_at DESC) WHERE viewed = FALSE;
CREATE INDEX idx_streaks_sender ON public.streaks (sender_id, created_at DESC);
CREATE INDEX idx_streaks_expires ON public.streaks (expires_at) WHERE expires_at < NOW();

-- Enable RLS
ALTER TABLE public.streaks ENABLE ROW LEVEL SECURITY;

-- Policies
CREATE POLICY "Users can view streaks sent to them" ON public.streaks
  FOR SELECT USING (auth.uid() = recipient_id);

CREATE POLICY "Users can view streaks they sent" ON public.streaks
  FOR SELECT USING (auth.uid() = sender_id);

CREATE POLICY "Users can insert streaks they send" ON public.streaks
  FOR INSERT WITH CHECK (auth.uid() = sender_id);

CREATE POLICY "Recipients can mark streaks as viewed" ON public.streaks
  FOR UPDATE USING (auth.uid() = recipient_id)
  WITH CHECK (auth.uid() = recipient_id AND viewed = TRUE);

-- Function to clean up expired streaks (run via pg_cron or scheduled job)
CREATE OR REPLACE FUNCTION public.cleanup_expired_streaks()
RETURNS INTEGER AS $$
DECLARE
  deleted_count INTEGER;
BEGIN
  DELETE FROM public.streaks
  WHERE expires_at < NOW()
  AND viewed = TRUE;
  
  GET DIAGNOSTICS deleted_count = ROW_COUNT;
  RETURN deleted_count;
END;
$$ LANGUAGE plpgsql;

-- Optional: Auto-expire unviewed streaks after 24h (handled by expires_at check in queries)
-- No additional trigger needed - app checks expires_at

-- Realtime publication for streaks
-- Run in Supabase dashboard: 
-- ALTER PUBLICATION supabase_realtime ADD TABLE public.streaks;