-- Enable the necessary extensions
CREATE EXTENSION IF NOT EXISTS "uuid-ossp";

-- Athletes table
CREATE TABLE IF NOT EXISTS public.athletes (
    id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    user_id UUID NOT NULL REFERENCES auth.users(id) ON DELETE CASCADE,
    name TEXT NOT NULL,
    age INTEGER,
    gender TEXT,
    state TEXT,
    district TEXT,
    height FLOAT,
    weight FLOAT,
    phone TEXT,
    profile_image_url TEXT,
    created_at TIMESTAMPTZ DEFAULT NOW(),
    updated_at TIMESTAMPTZ DEFAULT NOW()
);

-- Test Results table
CREATE TABLE IF NOT EXISTS public.test_results (
    id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    athlete_id UUID NOT NULL REFERENCES public.athletes(id) ON DELETE CASCADE,
    test_type TEXT NOT NULL, -- e.g., 'situps', 'jump', 'shuttle'
    score FLOAT NOT NULL,
    benchmark_level TEXT, -- e.g., 'beginner', 'intermediate', 'advanced'
    cheat_flag BOOLEAN DEFAULT FALSE,
    cheat_reason TEXT,
    video_url TEXT,
    raw_data JSONB, -- To store detailed movement analysis if needed
    timestamp TIMESTAMPTZ DEFAULT NOW()
);

-- Flagged Cases table
CREATE TABLE IF NOT EXISTS public.flagged_cases (
    id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    test_id UUID NOT NULL REFERENCES public.test_results(id) ON DELETE CASCADE,
    reason TEXT NOT NULL,
    reviewer_id UUID REFERENCES auth.users(id),
    status TEXT DEFAULT 'pending', -- 'pending', 'approved', 'rejected'
    notes TEXT,
    created_at TIMESTAMPTZ DEFAULT NOW()
);

-- RLS (Row Level Security) Policies
ALTER TABLE public.athletes ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.test_results ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.flagged_cases ENABLE ROW LEVEL SECURITY;

-- Athletes: Only the athlete or admins can read/write their own profile
CREATE POLICY "Athletes can view their own profile" ON public.athletes
    FOR SELECT USING (auth.uid() = user_id);

CREATE POLICY "Athletes can update their own profile" ON public.athletes
    FOR UPDATE USING (auth.uid() = user_id);

CREATE POLICY "Athletes can insert their own profile" ON public.athletes
    FOR INSERT WITH CHECK (auth.uid() = user_id);

-- Test Results: Athletes can view/insert their own results, Admins can view all
CREATE POLICY "Athletes can view their own test results" ON public.test_results
    FOR SELECT USING (EXISTS (SELECT 1 FROM public.athletes WHERE id = athlete_id AND user_id = auth.uid()));

CREATE POLICY "Athletes can insert their own test results" ON public.test_results
    FOR INSERT WITH CHECK (EXISTS (SELECT 1 FROM public.athletes WHERE id = athlete_id AND user_id = auth.uid()));

-- Flagged Cases: Admins only
-- (Assuming we add a role checking mechanism or just let admins read all)
-- For now, let's keep it simple for development.
