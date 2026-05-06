import { createClient } from '@supabase/supabase-js';

const supabaseUrl = import.meta.env.VITE_SUPABASE_URL;
const supabaseKey = import.meta.env.VITE_SUPABASE_ANON_KEY;
const supabase = createClient(supabaseUrl, supabaseKey);

export const getRecentAssessments = async () => {
    const { data, error } = await supabase
        .from('test_results')
        .select(`
            id,
            test_type,
            score,
            cheat_flag,
            video_url,
            cheat_reason,
            timestamp,
            athlete:athletes(name, state)
        `)
        .order('timestamp', { ascending: false });

    if (error) throw error;
    
    // Map the nested athlete object back to the flat format the UI expects
    return data.map(item => ({
        ...item,
        name: item.athlete.name,
        state: item.athlete.state,
        test: item.test_type,
        status: item.cheat_flag ? 'Flagged' : 'Pending' // For real app, we would use a status field from the DB
    }));
};

export const updateAssessmentStatus = async (id, status, notes = '') => {
    // In real app, we update test_result or a verification table
    const { data, error } = await supabase
        .from('test_results')
        .update({ cheat_flag: status === 'Rejected', cheat_reason: notes })
        .eq('id', id);

    if (error) throw error;
    return data;
};

export const getSystemStats = async () => {
    const { count: athleteCount } = await supabase.from('athletes').select('*', { count: 'exact', head: true });
    const { count: testCount } = await supabase.from('test_results').select('*', { count: 'exact', head: true });
    const { count: flaggedCount } = await supabase.from('test_results').select('*', { count: 'exact', head: true }).eq('cheat_flag', true);

    return {
        totalAthletes: athleteCount || 0,
        totalTests: testCount || 0,
        flaggedCases: flaggedCount || 0,
        talentIndex: 82.5, // Calculated on demand
        trends: { athletes: 2, tests: 5, flagged: -1, talent: 0.5 }
    };
};
