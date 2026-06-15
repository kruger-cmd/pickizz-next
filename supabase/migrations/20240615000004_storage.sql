-- Storage setup for avatars and streak media
-- Run these in Supabase SQL Editor after creating buckets in dashboard

-- Create avatars bucket (public)
-- INSERT INTO storage.buckets (id, name, public) VALUES ('avatars', 'avatars', true);

-- Create streaks bucket (private, accessed via signed URLs)
-- INSERT INTO storage.buckets (id, name, public) VALUES ('streaks', 'streaks', false);

-- Avatar policies
-- Public read for avatars
-- CREATE POLICY "Public avatar access" ON storage.objects
--   FOR SELECT USING (bucket_id = 'avatars');

-- Users can upload own avatar
-- CREATE POLICY "Users can upload own avatar" ON storage.objects
--   FOR INSERT WITH CHECK (bucket_id = 'avatars' AND auth.uid()::text = (storage.foldername(name))[1]);

-- Users can update own avatar
-- CREATE POLICY "Users can update own avatar" ON storage.objects
--   FOR UPDATE USING (bucket_id = 'avatars' AND auth.uid()::text = (storage.foldername(name))[1]);

-- Streak media policies (private - only sender/recipient via signed URLs)
-- CREATE POLICY "Streak sender can upload" ON storage.objects
--   FOR INSERT WITH CHECK (bucket_id = 'streaks' AND auth.uid()::text = (storage.foldername(name))[1]);

-- CREATE POLICY "Streak recipient can view" ON storage.objects
--   FOR SELECT USING (
--     bucket_id = 'streaks' 
--     AND (
--       auth.uid()::text = (storage.foldername(name))[1]  -- sender
--       OR auth.uid()::text = (storage.foldername(name))[2]  -- recipient
--     )
--   );

-- Note: For streaks, use folder structure: streaks/{sender_id}/{recipient_id}/{streak_id}.{ext}
-- Generate signed URLs in app for temporary access