-- ============================================
-- SCHEMA SUPABASE - Association de Chasse
-- À exécuter dans le SQL Editor de Supabase
-- ============================================

-- 1. TABLE PROFILES (liée à auth.users)
CREATE TABLE IF NOT EXISTS profiles (
  id UUID PRIMARY KEY REFERENCES auth.users(id) ON DELETE CASCADE,
  first_name TEXT NOT NULL DEFAULT '',
  last_name TEXT NOT NULL DEFAULT '',
  email TEXT NOT NULL DEFAULT '',
  phone TEXT NOT NULL DEFAULT '',
  gouvernorat TEXT NOT NULL DEFAULT '',
  group_id TEXT,
  group_name TEXT,
  role TEXT NOT NULL DEFAULT 'member',      -- superAdmin, admin, member, guest
  status TEXT NOT NULL DEFAULT 'pending',   -- pending, approved, rejected
  license_number TEXT,
  profile_image_url TEXT,
  fcm_token TEXT,
  created_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

-- 2. TABLE GROUPS
CREATE TABLE IF NOT EXISTS groups (
  id TEXT PRIMARY KEY,
  name TEXT NOT NULL,
  gouvernorat TEXT NOT NULL,
  chef_uid UUID REFERENCES profiles(id),
  chef_name TEXT,
  created_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

-- 3. TABLE EVENTS (Battues)
CREATE TABLE IF NOT EXISTS events (
  id TEXT PRIMARY KEY,
  title TEXT NOT NULL,
  description TEXT NOT NULL DEFAULT '',
  date TIMESTAMPTZ NOT NULL,
  location TEXT NOT NULL DEFAULT '',
  group_id TEXT NOT NULL REFERENCES groups(id) ON DELETE CASCADE,
  created_by UUID REFERENCES profiles(id),
  participants TEXT[] DEFAULT '{}'
);

-- 4. TABLE HARVESTS (Prélèvements)
CREATE TABLE IF NOT EXISTS harvests (
  id TEXT PRIMARY KEY,
  species TEXT NOT NULL,
  weight DOUBLE PRECISION NOT NULL DEFAULT 0,
  hunter_uid UUID REFERENCES profiles(id),
  hunter_name TEXT NOT NULL DEFAULT '',
  group_id TEXT NOT NULL REFERENCES groups(id) ON DELETE CASCADE,
  date TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  location TEXT NOT NULL DEFAULT ''
);

-- 5. TABLE NEWS (Actualités)
CREATE TABLE IF NOT EXISTS news (
  id TEXT PRIMARY KEY,
  title TEXT NOT NULL,
  excerpt TEXT NOT NULL DEFAULT '',
  content TEXT NOT NULL DEFAULT '',
  author_name TEXT NOT NULL DEFAULT 'Anonyme',
  author_id UUID REFERENCES profiles(id),
  date TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  category TEXT NOT NULL DEFAULT 'Général',
  image_url TEXT,
  group_id TEXT NOT NULL REFERENCES groups(id) ON DELETE CASCADE
);

-- 6. TABLE NOTIFICATIONS
CREATE TABLE IF NOT EXISTS notifications (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  user_id UUID NOT NULL REFERENCES profiles(id) ON DELETE CASCADE,
  title TEXT NOT NULL,
  body TEXT NOT NULL DEFAULT '',
  timestamp TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  type TEXT NOT NULL DEFAULT 'message',     -- battue, news, message, admin
  related_id TEXT,
  is_read BOOLEAN NOT NULL DEFAULT FALSE
);

-- 7. TABLE MESSAGES (Chat de groupe)
CREATE TABLE IF NOT EXISTS messages (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  group_id TEXT NOT NULL REFERENCES groups(id) ON DELETE CASCADE,
  sender_id UUID NOT NULL REFERENCES profiles(id),
  sender_name TEXT NOT NULL DEFAULT 'Anonyme',
  sender_photo_url TEXT,
  text TEXT NOT NULL DEFAULT '',
  media_url TEXT,
  type TEXT NOT NULL DEFAULT 'text',        -- text, image, audio
  timestamp TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

-- 8. TABLE MEMBERS (Legacy)
CREATE TABLE IF NOT EXISTS members (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  first_name TEXT NOT NULL DEFAULT '',
  last_name TEXT NOT NULL DEFAULT '',
  email TEXT NOT NULL DEFAULT '',
  role TEXT NOT NULL DEFAULT 'Membre',
  phone TEXT NOT NULL DEFAULT '',
  has_paid_cotisation BOOLEAN NOT NULL DEFAULT FALSE,
  license_number TEXT,
  profile_image_url TEXT
);

-- 9. TABLE BAG_RECORDS (Tableau de chasse)
CREATE TABLE IF NOT EXISTS bag_records (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  species TEXT NOT NULL DEFAULT '',
  sex TEXT NOT NULL DEFAULT 'Indéterminé',
  weight DOUBLE PRECISION,
  sector TEXT NOT NULL DEFAULT '',
  date TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  hunter_id UUID REFERENCES profiles(id),
  hunter_name TEXT NOT NULL DEFAULT '',
  event_id TEXT REFERENCES events(id),
  notes TEXT,
  photo_url TEXT
);

-- 10. TABLE SETTINGS (Config globale)
CREATE TABLE IF NOT EXISTS settings (
  key TEXT PRIMARY KEY,
  value TEXT NOT NULL,
  updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

-- 11. TABLE LESSONS (Formation)
CREATE TABLE IF NOT EXISTS lessons (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  title TEXT NOT NULL,
  content TEXT NOT NULL DEFAULT '',
  image_url TEXT,
  video_url TEXT,
  category TEXT NOT NULL DEFAULT 'Général', -- Chasse, Tir, Sécurité, etc.
  author_id UUID REFERENCES profiles(id),
  group_id TEXT NOT NULL REFERENCES groups(id) ON DELETE CASCADE,
  created_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

-- 12. TABLE RECLAMATIONS (Réclamations / Feedback)
CREATE TABLE IF NOT EXISTS reclamations (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  user_id UUID NOT NULL REFERENCES profiles(id) ON DELETE CASCADE,
  user_name TEXT NOT NULL,
  subject TEXT NOT NULL,
  description TEXT NOT NULL,
  status TEXT NOT NULL DEFAULT 'open', -- open, in_progress, resolved, closed
  priority TEXT NOT NULL DEFAULT 'medium', -- low, medium, high
  group_id TEXT NOT NULL REFERENCES groups(id) ON DELETE CASCADE,
  created_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

-- Insertion initiale du numéro de version
INSERT INTO settings (key, value) VALUES ('app_version', '1.0.0') ON CONFLICT (key) DO NOTHING;

-- ============================================
-- TRIGGER : Créer un profil automatiquement à l'inscription
-- ============================================
CREATE OR REPLACE FUNCTION public.handle_new_user()
RETURNS TRIGGER AS $$
BEGIN
  INSERT INTO public.profiles (id, email, created_at)
  VALUES (NEW.id, NEW.email, NOW());
  RETURN NEW;
END;
$$ LANGUAGE plpgsql SECURITY DEFINER;

DROP TRIGGER IF EXISTS on_auth_user_created ON auth.users;
CREATE TRIGGER on_auth_user_created
  AFTER INSERT ON auth.users
  FOR EACH ROW EXECUTE FUNCTION public.handle_new_user();

-- Table de test Todos (optionnelle)
CREATE TABLE public.todos (
    id BIGINT GENERATED BY DEFAULT AS IDENTITY PRIMARY KEY,
    name TEXT NOT NULL,
    is_complete BOOLEAN DEFAULT FALSE,
    created_at TIMESTAMPTZ DEFAULT NOW()
);

-- Table des zones de chasse (partagées par groupe)
CREATE TABLE public.zones (
    id TEXT PRIMARY KEY,
    group_id TEXT REFERENCES public.groups(id) ON DELETE CASCADE,
    name TEXT NOT NULL,
    type INTEGER NOT NULL, -- Enum index
    points JSONB NOT NULL, -- Liste de {lat, lng}
    created_at TIMESTAMPTZ DEFAULT NOW()
);

-- ============================================
-- RLS (Row Level Security)
-- ============================================

-- Activer RLS sur toutes les tables
ALTER TABLE profiles ENABLE ROW LEVEL SECURITY;
ALTER TABLE groups ENABLE ROW LEVEL SECURITY;
ALTER TABLE events ENABLE ROW LEVEL SECURITY;
ALTER TABLE harvests ENABLE ROW LEVEL SECURITY;
ALTER TABLE news ENABLE ROW LEVEL SECURITY;
ALTER TABLE notifications ENABLE ROW LEVEL SECURITY;
ALTER TABLE messages ENABLE ROW LEVEL SECURITY;
ALTER TABLE members ENABLE ROW LEVEL SECURITY;
ALTER TABLE bag_records ENABLE ROW LEVEL SECURITY;
ALTER TABLE zones ENABLE ROW LEVEL SECURITY;
ALTER TABLE lessons ENABLE ROW LEVEL SECURITY;
ALTER TABLE reclamations ENABLE ROW LEVEL SECURITY;

-- Policies permissives pour commencer (à affiner plus tard)
CREATE POLICY "Profiles are viewable by authenticated users" ON profiles FOR SELECT TO authenticated USING (true);
CREATE POLICY "Users can update own profile" ON profiles FOR UPDATE TO authenticated USING (auth.uid() = id);
CREATE POLICY "Profiles are insertable by everyone" ON profiles FOR INSERT WITH CHECK (true);
-- Allow service role or admins to update any profile
CREATE POLICY "Admins can update any profile" ON profiles FOR UPDATE TO authenticated
  USING (EXISTS (SELECT 1 FROM profiles WHERE id = auth.uid() AND role IN ('admin', 'superAdmin')));

CREATE POLICY "Groups are viewable by all authenticated" ON groups FOR ALL TO authenticated USING (true);
CREATE POLICY "Events are viewable by all authenticated" ON events FOR ALL TO authenticated USING (true);
CREATE POLICY "Harvests are viewable by all authenticated" ON harvests FOR ALL TO authenticated USING (true);
CREATE POLICY "News is viewable by all authenticated" ON news FOR ALL TO authenticated USING (true);
CREATE POLICY "Notifications for user" ON notifications FOR ALL TO authenticated USING (true);
CREATE POLICY "Messages are viewable by all authenticated" ON messages FOR ALL TO authenticated USING (true);
CREATE POLICY "Members are viewable by all authenticated" ON members FOR ALL TO authenticated USING (true);
CREATE POLICY "Bag records are viewable by all authenticated" ON bag_records FOR ALL TO authenticated USING (true);
CREATE POLICY "Zones are viewable by all authenticated" ON zones FOR ALL TO authenticated USING (true);
CREATE POLICY "Lessons are viewable by all authenticated" ON lessons FOR ALL TO authenticated USING (true);
CREATE POLICY "Reclamations viewable by author and admins" ON reclamations FOR ALL TO authenticated 
  USING (auth.uid() = user_id OR EXISTS (SELECT 1 FROM profiles WHERE id = auth.uid() AND role IN ('admin', 'superAdmin')));
CREATE POLICY "Public todos access" ON todos FOR ALL TO public USING (true);

-- ============================================
-- REALTIME : Activer les publications temps réel
-- ============================================
ALTER PUBLICATION supabase_realtime ADD TABLE profiles;
ALTER PUBLICATION supabase_realtime ADD TABLE groups;
ALTER PUBLICATION supabase_realtime ADD TABLE events;
ALTER PUBLICATION supabase_realtime ADD TABLE harvests;
ALTER PUBLICATION supabase_realtime ADD TABLE news;
ALTER PUBLICATION supabase_realtime ADD TABLE notifications;
ALTER PUBLICATION supabase_realtime ADD TABLE messages;
ALTER PUBLICATION supabase_realtime ADD TABLE members;
ALTER PUBLICATION supabase_realtime ADD TABLE bag_records;
ALTER PUBLICATION supabase_realtime ADD TABLE zones;
ALTER PUBLICATION supabase_realtime ADD TABLE lessons;
ALTER PUBLICATION supabase_realtime ADD TABLE reclamations;

-- ============================================
-- STORAGE : Créer les buckets (à faire via Dashboard ou API)
-- ============================================
-- Bucket: user-photos (pour les photos de profil)
-- Bucket: chat-media (pour les images/audio du chat)
-- Bucket: news-images (pour les images d'actualités)
INSERT INTO storage.buckets (id, name, public) VALUES ('user-photos', 'user-photos', true) ON CONFLICT DO NOTHING;
INSERT INTO storage.buckets (id, name, public) VALUES ('chat-media', 'chat-media', true) ON CONFLICT DO NOTHING;
INSERT INTO storage.buckets (id, name, public) VALUES ('news-images', 'news-images', true) ON CONFLICT DO NOTHING;
INSERT INTO storage.buckets (id, name, public) VALUES ('lesson-media', 'lesson-media', true) ON CONFLICT DO NOTHING;

-- Storage policies
CREATE POLICY "Public read access" ON storage.objects FOR SELECT TO public USING (true);
CREATE POLICY "Authenticated upload" ON storage.objects FOR INSERT TO authenticated WITH CHECK (true);
CREATE POLICY "Authenticated update" ON storage.objects FOR UPDATE TO authenticated USING (true);
CREATE POLICY "Authenticated delete" ON storage.objects FOR DELETE TO authenticated USING (true);
