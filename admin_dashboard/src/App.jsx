import React, { useState, useEffect } from 'react';
import './index.css';
import { getRecentAssessments, updateAssessmentStatus, getSystemStats } from './services/adminService';

const StatCard = ({ label, value, trend }) => (
  <div className="stat-card">
    <div className="stat-label">{label}</div>
    <div className="stat-value">{value}</div>
    {trend && (
      <div style={{ color: trend > 0 ? '#34C759' : '#FF3B30', fontSize: '0.75rem', marginTop: '0.5rem' }}>
        {trend > 0 ? '↑' : '↓'} {Math.abs(trend)}% from last week
      </div>
    )}
  </div>
);

const ReviewModal = ({ athlete, onClose, onAction }) => {
  const [notes, setNotes] = useState('');
  if (!athlete) return null;

  return (
    <div className="modal-overlay" style={{
      position: 'fixed', top: 0, left: 0, width: '100%', height: '100%',
      backgroundColor: 'rgba(0,0,0,0.85)', display: 'flex', justifyContent: 'center', alignItems: 'center', zIndex: 1000,
      backdropFilter: 'blur(10px)'
    }}>
      <div className="modal-content" style={{
        background: 'var(--secondary-bg)', padding: '2.5rem', borderRadius: '24px', width: '90%', maxWidth: '900px',
        border: '1px solid var(--glass-border)', boxShadow: '0 20px 50px rgba(0,0,0,0.5)'
      }}>
        <div style={{ display: 'flex', justifyContent: 'space-between', marginBottom: '2rem' }}>
          <div>
            <h2 style={{ margin: 0, fontSize: '1.5rem' }}>Verify Performance Recording</h2>
            <p style={{ color: '#888', margin: '5px 0 0 0' }}>{athlete.name} | {athlete.state} | {athlete.test}</p>
          </div>
          <button onClick={onClose} style={{ background: 'none', border: 'none', color: '#666', fontSize: '2rem', cursor: 'pointer' }}>×</button>
        </div>

        <div style={{ display: 'grid', gridTemplateColumns: 'minmax(0, 3fr) 2fr', gap: '2rem' }}>
          <div style={{ position: 'relative' }}>
            <div style={{ width: '100%', aspectRatio: '16/9', background: '#000', borderRadius: '16px', overflow: 'hidden', border: '1px solid var(--glass-border)' }}>
              <video width="100%" height="100%" controls autoPlay src={athlete.videoUrl} />
            </div>
            <div style={{ position: 'absolute', top: '10px', left: '10px', background: 'rgba(57, 255, 20, 0.2)', color: 'var(--primary-neon)', padding: '4px 10px', borderRadius: '8px', fontSize: '0.75rem', fontWeight: 700 }}>
              AI TRACKING ACTIVE
            </div>
          </div>

          <div style={{ display: 'flex', flexDirection: 'column', gap: '1.5rem' }}>
            <div style={{ background: 'rgba(255,255,255,0.03)', padding: '1.5rem', borderRadius: '16px', border: '1px solid var(--glass-border)' }}>
              <h3 style={{ fontSize: '0.875rem', marginBottom: '1.25rem', color: '#666', borderBottom: '1px solid rgba(255,255,255,0.05)', paddingBottom: '0.5rem' }}>AI ANALYSIS METRICS</h3>
              <div style={{ display: 'flex', justifyContent: 'space-between', marginBottom: '12px' }}>
                <span style={{ color: '#aaa' }}>Detected Reps:</span>
                <span style={{ color: 'var(--primary-neon)', fontWeight: 800, fontSize: '1.25rem' }}>{athlete.score}</span>
              </div>
              <div style={{ display: 'flex', justifyContent: 'space-between', marginBottom: '12px' }}>
                <span style={{ color: '#aaa' }}>Cheat Probability:</span>
                <span style={{ color: athlete.status === 'Flagged' ? 'var(--danger)' : 'var(--success)', fontWeight: 700 }}>
                  {athlete.status === 'Flagged' ? '82%' : '4%'}
                </span>
              </div>
              {athlete.cheatReason && (
                <div style={{ marginTop: '1rem', background: 'rgba(255, 59, 48, 0.05)', padding: '10px', borderRadius: '8px', color: 'var(--danger)', fontSize: '0.8125rem', borderLeft: '3px solid var(--danger)' }}>
                  <strong>FLAG:</strong> {athlete.cheatReason}
                </div>
              )}
            </div>

            <div>
              <h3 style={{ fontSize: '0.875rem', marginBottom: '0.75rem', color: '#666' }}>ADMIN NOTES</h3>
              <textarea 
                value={notes}
                onChange={(e) => setNotes(e.target.value)}
                placeholder="Observation notes for the athlete..."
                style={{ width: '100%', background: 'rgba(255,255,255,0.02)', border: '1px solid var(--glass-border)', borderRadius: '12px', padding: '12px', resize: 'none', minHeight: '80px', color: 'white' }}
              />
            </div>

            <div style={{ marginTop: 'auto', display: 'grid', gridTemplateColumns: '1fr 1fr', gap: '1rem' }}>
              <button 
                onClick={() => onAction(athlete.id, 'Approved', notes)} 
                style={{ background: 'var(--success)', border: 'none', padding: '15px', borderRadius: '12px', color: 'white', fontWeight: 800, cursor: 'pointer', transition: 'all 0.2s ease' }}
              >
                CERTIFY PERFORMANCE
              </button>
              <button 
                onClick={() => onAction(athlete.id, 'Rejected', notes)} 
                style={{ background: 'transparent', border: '1px solid var(--danger)', padding: '15px', borderRadius: '12px', color: 'var(--danger)', fontWeight: 800, cursor: 'pointer', transition: 'all 0.2s ease' }}
              >
                REJECT & NOTIFY
              </button>
            </div>
          </div>
        </div>
      </div>
    </div>
  );
};

const App = () => {
  const [activeTab, setActiveTab] = useState('Overview');
  const [assessments, setAssessments] = useState([]);
  const [stats, setStats] = useState(null);
  const [loading, setLoading] = useState(true);
  const [selectedAthlete, setSelectedAthlete] = useState(null);
  const [filter, setFilter] = useState('All');

  useEffect(() => {
    const fetchData = async () => {
      const data = await getRecentAssessments();
      const s = await getSystemStats();
      setAssessments(data);
      setStats(s);
      setLoading(false);
    };
    fetchData();
  }, []);

  const handleAction = async (id, status, notes) => {
    await updateAssessmentStatus(id, status, notes);
    setAssessments(assessments.map(a => a.id === id ? { ...a, status } : a));
    setSelectedAthlete(null);
  };

  const filteredAssessments = filter === 'All' 
    ? assessments 
    : assessments.filter(a => a.test.includes(filter));

  if (loading) return (
    <div style={{ height: '100vh', display: 'flex', justifyContent: 'center', alignItems: 'center', background: '#0a0a0a' }}>
      <div className="loader" style={{ width: '40px', height: '40px', border: '5px solid #1a1a1a', borderTop: '5px solid var(--primary-neon)', borderRadius: '50%', animation: 'spin 1s linear infinite' }}></div>
      <style>{`@keyframes spin { 0% { transform: rotate(0deg); } 100% { transform: rotate(360deg); } }`}</style>
    </div>
  );

  return (
    <div className="dashboard-container">
      <nav className="sidebar">
        <div className="logo">SAI TALENTSCAN</div>
        <div className={`nav-item ${activeTab === 'Overview' ? 'active' : ''}`} onClick={() => setActiveTab('Overview')}>
          Dashboard
        </div>
        <div className={`nav-item ${activeTab === 'Athletes' ? 'active' : ''}`} onClick={() => setActiveTab('Athletes')}>
          Athlete Registry
        </div>
        <div className={`nav-item ${activeTab === 'Analytics' ? 'active' : ''}`} onClick={() => setActiveTab('Analytics')}>
          Regional Performance
        </div>
        <div style={{ marginTop: 'auto' }} className="nav-item">System Admin</div>
      </nav>

      <main className="main-content">
        <header style={{ marginBottom: '3rem', display: 'flex', justifyContent: 'space-between', alignItems: 'center' }}>
          <div>
            <h1 style={{ fontSize: '2rem', margin: 0 }}>Good Morning, Admin 👋</h1>
            <p style={{ color: '#888', marginTop: '0.5rem' }}>{assessments.filter(a => a.status === 'Pending').length} pending verifications today.</p>
          </div>
          <div style={{ background: 'var(--card-bg)', padding: '0.75rem 1.5rem', borderRadius: '15px', border: '1px solid var(--glass-border)', display: 'flex', gap: '20px' }}>
            <span style={{ color: '#666' }}>VERSION 1.2.0</span>
            <span style={{ color: 'var(--primary-neon)', fontWeight: 700 }}>LIVE</span>
          </div>
        </header>

        <section className="stats-grid">
          <StatCard label="Live Athletes" value={stats.totalAthletes} trend={stats.trends.athletes} />
          <StatCard label="Tests Processed" value={stats.totalTests} trend={stats.trends.tests} />
          <StatCard label="Flagged Anomalies" value={stats.flaggedCases} trend={stats.trends.flagged} />
          <StatCard label="State Talent Index" value={stats.talentIndex} trend={stats.trends.talent} />
        </section>

        <section className="animate-fade-in" style={{ background: 'rgba(255,255,255,0.02)', padding: '2rem', borderRadius: '24px', border: '1px solid var(--glass-border)' }}>
          <div style={{ display: 'flex', justifyContent: 'space-between', alignItems: 'center', marginBottom: '2rem' }}>
            <h2 style={{ fontSize: '1.25rem', margin: 0 }}>Recent Assessments</h2>
            <div style={{ display: 'flex', gap: '10px' }}>
              {['All', 'Sit-ups', 'Jump', 'Shuttle'].map(f => (
                <button 
                  key={f}
                  onClick={() => setFilter(f)}
                  style={{ 
                    background: filter === f ? 'var(--primary-neon)' : 'rgba(255,255,255,0.05)', 
                    color: filter === f ? '#000' : '#888', 
                    border: 'none', padding: '6px 15px', borderRadius: '8px', cursor: 'pointer', fontWeight: 600, transition: 'all 0.2s'
                  }}
                >
                  {f}
                </button>
              ))}
            </div>
          </div>
          
          <table className="data-table">
            <thead>
              <tr><th>Athlete Name</th><th>State</th><th>Test Type</th><th>AI Score</th><th>Status</th><th>Review</th></tr>
            </thead>
            <tbody>
              {filteredAssessments.map((athlete) => (
                <tr key={athlete.id}>
                  <td style={{ fontWeight: 600, color: 'white' }}>{athlete.name}</td>
                  <td style={{ color: '#888' }}>{athlete.state}</td>
                  <td>{athlete.test}</td>
                  <td style={{ fontWeight: 800, color: 'var(--primary-neon)' }}>{athlete.score}</td>
                  <td><span className={`badge ${athlete.status.toLowerCase()}`}>{athlete.status}</span></td>
                  <td><button onClick={() => setSelectedAthlete(athlete)} style={{ background: 'var(--card-bg)', border: '1px solid var(--glass-border)', color: 'var(--accent-blue)', cursor: 'pointer', padding: '6px 15px', borderRadius: '8px', fontWeight: 600 }}>VERIFY</button></td>
                </tr>
              ))}
            </tbody>
          </table>
        </section>
      </main>

      <ReviewModal athlete={selectedAthlete} onClose={() => setSelectedAthlete(null)} onAction={handleAction} />
    </div>
  );
};

export default App;
