-- ═══════════════════════════════════════════════════════════════
--  Dr.AIMSS — YouTube Videos Table Schema & Hardened RLS
--  Run AFTER 01_security_and_registration_codes.sql
-- ═══════════════════════════════════════════════════════════════

CREATE TABLE IF NOT EXISTS public.yt_videos (
  id             UUID        PRIMARY KEY DEFAULT gen_random_uuid(),
  title          TEXT        NOT NULL,
  video_id       TEXT        NOT NULL,              -- YouTube video ID (11 chars)
  category       TEXT        NOT NULL DEFAULT 'General',
  description    TEXT,
  uploaded_by    TEXT        NOT NULL DEFAULT '',   -- teacher/admin email
  institution_id TEXT        NOT NULL DEFAULT '',
  class_name     TEXT        NOT NULL DEFAULT 'all', -- '6'..'12' or 'all'
  board          TEXT        NOT NULL DEFAULT 'all', -- 'stateboard','cbse' or 'all'
  created_at     TIMESTAMPTZ DEFAULT now()
);

-- Ensure columns exist on legacy deployments
DO $$
BEGIN
  IF NOT EXISTS (
    SELECT 1 FROM information_schema.columns
    WHERE table_schema = 'public' AND table_name = 'yt_videos' AND column_name = 'class_name'
  ) THEN
    ALTER TABLE public.yt_videos ADD COLUMN class_name TEXT NOT NULL DEFAULT 'all';
  END IF;

  IF NOT EXISTS (
    SELECT 1 FROM information_schema.columns
    WHERE table_schema = 'public' AND table_name = 'yt_videos' AND column_name = 'board'
  ) THEN
    ALTER TABLE public.yt_videos ADD COLUMN board TEXT NOT NULL DEFAULT 'all';
  END IF;

  IF NOT EXISTS (
    SELECT 1 FROM information_schema.columns
    WHERE table_schema = 'public' AND table_name = 'yt_videos' AND column_name = 'uploaded_by'
  ) THEN
    ALTER TABLE public.yt_videos ADD COLUMN uploaded_by TEXT NOT NULL DEFAULT '';
  END IF;
END $$;

ALTER TABLE public.yt_videos ENABLE ROW LEVEL SECURITY;

DROP POLICY IF EXISTS "Teachers can insert yt_videos"   ON public.yt_videos;
DROP POLICY IF EXISTS "Teachers can delete yt_videos"   ON public.yt_videos;
DROP POLICY IF EXISTS "Anyone can view yt_videos"       ON public.yt_videos;
DROP POLICY IF EXISTS "Users can view institution yt_videos" ON public.yt_videos;

CREATE POLICY "Teachers can insert yt_videos"
ON public.yt_videos FOR INSERT TO authenticated
WITH CHECK (public.get_my_role() IN ('teacher', 'admin'));

CREATE POLICY "Teachers can delete yt_videos"
ON public.yt_videos FOR DELETE TO authenticated
USING (
  uploaded_by = auth.email()
  OR public.get_my_role() = 'admin'
);

CREATE POLICY "Users can view institution yt_videos"
ON public.yt_videos FOR SELECT TO authenticated
USING (
  public.get_my_role() = 'admin'
  OR upper(trim(coalesce(institution_id, ''))) = upper(trim(coalesce(public.get_my_institution(), '')))
  OR coalesce(trim(institution_id), '') = ''
);

CREATE INDEX IF NOT EXISTS idx_yt_videos_institution
  ON public.yt_videos (institution_id, created_at DESC);
CREATE INDEX IF NOT EXISTS idx_yt_videos_category
  ON public.yt_videos (category);
CREATE INDEX IF NOT EXISTS idx_yt_videos_class
  ON public.yt_videos (institution_id, class_name, board);

SELECT 'yt_videos table + hardened RLS ready' AS status;
