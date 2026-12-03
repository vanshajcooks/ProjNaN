import { useState, useEffect } from "react";
import {
  Zap,
  Trophy,
  Award,
  Check,
  X,
  ArrowRight,
  Plus,
  Trash2,
} from "lucide-react";
import Sidebar from "../components/sidebar";
import { useAuth } from "../context/AuthContext";
import { api } from "../api/client";

function Arena() {
  const { user } = useAuth();
  const isTeacher = user?.role === "teacher";

  const [userProjects, setUserProjects] = useState([]);
  const [classes, setClasses] = useState([]);
  const [selectedClassId, setSelectedClassId] = useState("");
  const [dashboardData, setDashboardData] = useState(null);
  const [challenges, setChallenges] = useState([]);
  const [leaderboard, setLeaderboard] = useState([]);
  const [achievements, setAchievements] = useState([]);
  const [activeTab, setActiveTab] = useState("challenges");
  const [loading, setLoading] = useState(true);

  // Evidence submission modal
  const [completingChallenge, setCompletingChallenge] = useState(null);
  const [evidenceText, setEvidenceText] = useState("");
  const [submitting, setSubmitting] = useState(false);
  const [bannerMessage, setBannerMessage] = useState("");

  // Teacher Create Challenge modal
  const [showCreateModal, setShowCreateModal] = useState(false);
  const [newTitle, setNewTitle] = useState("");
  const [newDesc, setNewDesc] = useState("");
  const [newXp, setNewXp] = useState(150);
  const [newTag, setNewTag] = useState("Challenge");
  const [newDifficulty, setNewDifficulty] = useState("Medium");
  const [creating, setCreating] = useState(false);

  const loadArenaData = async (classFilter = selectedClassId) => {
    try {
      setLoading(true);
      const [projsRes, classRes, dashRes, arenaRes, leaderRes, achRes] = await Promise.allSettled([
        api.projects.getMy(),
        api.classes.getAll(),
        api.progress.getDashboard(),
        api.gamification.getArena(),
        api.gamification.getLeaderboard(10, classFilter || null),
        api.gamification.getAchievements(),
      ]);

      if (projsRes.status === "fulfilled" && projsRes.value?.success) {
        setUserProjects(projsRes.value.data || []);
      }
      if (classRes.status === "fulfilled" && classRes.value?.success) {
        setClasses(classRes.value.data || []);
      }
      if (dashRes.status === "fulfilled" && dashRes.value?.success) {
        setDashboardData(dashRes.value.data);
      }
      if (arenaRes.status === "fulfilled" && arenaRes.value?.success) {
        setChallenges(arenaRes.value.data || []);
      }
      if (leaderRes.status === "fulfilled" && leaderRes.value?.success) {
        setLeaderboard(leaderRes.value.data || []);
      }
      if (achRes.status === "fulfilled" && achRes.value?.success) {
        setAchievements(achRes.value.data || []);
      }
    } catch (err) {
      console.error("Failed to load arena data:", err);
    } finally {
      setLoading(false);
    }
  };

  useEffect(() => {
    const t = setTimeout(() => {
      loadArenaData();
    }, 0);
    return () => clearTimeout(t);
    // eslint-disable-next-line react-hooks/exhaustive-deps
  }, []);

  const handleClassFilterChange = async (e) => {
    const val = e.target.value;
    setSelectedClassId(val);
    try {
      const res = await api.gamification.getLeaderboard(10, val || null);
      if (res?.success) setLeaderboard(res.data || []);
    } catch (err) {
      console.error("Failed to filter leaderboard:", err);
    }
  };

  const handleCreateChallenge = async (e) => {
    e.preventDefault();
    setCreating(true);
    try {
      await api.gamification.createChallenge({
        title: newTitle,
        description: newDesc,
        xpReward: Number(newXp) || 150,
        tag: newTag,
        difficulty: newDifficulty,
      });
      setShowCreateModal(false);
      setNewTitle("");
      setNewDesc("");
      setNewXp(150);
      setNewTag("Challenge");
      setNewDifficulty("Medium");
      setBannerMessage("New Arena challenge created!");
      loadArenaData();
      setTimeout(() => setBannerMessage(""), 4000);
    } catch (err) {
      alert(err.message || "Failed to create challenge.");
    } finally {
      setCreating(false);
    }
  };

  const handleDeleteChallenge = async (challengeId) => {
    if (!window.confirm("Delete this Arena challenge?")) return;
    try {
      await api.gamification.deleteChallenge(challengeId);
      setBannerMessage("Challenge deleted.");
      loadArenaData();
      setTimeout(() => setBannerMessage(""), 4000);
    } catch (err) {
      alert(err.message || "Failed to delete challenge.");
    }
  };

  const handleAcceptChallenge = async (challengeId) => {
    try {
      const res = await api.gamification.acceptChallenge(challengeId);
      setBannerMessage(res.message || "Challenge accepted! Submit evidence once completed to earn XP.");
      loadArenaData();
      setTimeout(() => setBannerMessage(""), 4000);
    } catch (err) {
      alert(err.message || "Failed to accept challenge.");
    }
  };

  const handleCompleteChallenge = async (e) => {
    e.preventDefault();
    if (!completingChallenge) return;
    setSubmitting(true);
    try {
      const res = await api.gamification.completeChallenge(completingChallenge.id, evidenceText);
      setBannerMessage(res.message || `Challenge completed! +${res.earnedXp} XP awarded!`);
      setCompletingChallenge(null);
      setEvidenceText("");
      loadArenaData();
      setTimeout(() => setBannerMessage(""), 5000);
    } catch (err) {
      alert(err.message || "Failed to complete challenge.");
    } finally {
      setSubmitting(false);
    }
  };

  return (
    <div className="dashboard-page">
      <Sidebar projects={userProjects} />

      <main className="dashboard-main">
        <header className="dashboard-topbar">
          <div className="breadcrumb">
            <span>ProjNaN</span>
            <span>›</span>
            <span>Weekly Arena</span>
          </div>
        </header>

        <div className="dashboard-content">
          <section className="welcome-section" style={{ width: "100%" }}>
            <div style={{ display: "flex", justifyContent: "space-between", alignItems: "flex-start", gap: "16px", flexWrap: "wrap", width: "100%" }}>
              <div>
                <div className="welcome-label">{isTeacher ? "FACULTY CHALLENGE MANAGEMENT" : "COMPETITIVE CODE SPRINT"}</div>
                <h1>Weekly Arena</h1>
                <p className="welcome-description">
                  {isTeacher
                    ? "Author weekly engineering challenges, manage XP rewards, and monitor student leaderboard standings."
                    : "Tackle weekly software engineering challenges, submit PR/commit evidence to earn bonus XP, and climb the developer leaderboard."}
                </p>
              </div>
              {isTeacher && (
                <button
                  onClick={() => setShowCreateModal(true)}
                  className="primary-button"
                  style={{ display: "inline-flex", alignItems: "center", gap: "6px", padding: "10px 16px", fontSize: "12.5px", flexShrink: 0 }}
                >
                  <Plus size={15} />
                  <span>New Challenge</span>
                </button>
              )}
            </div>
          </section>

          {bannerMessage && (
            <div
              style={{
                padding: "12px 18px",
                borderRadius: "8px",
                background: "rgba(34, 197, 94, 0.15)",
                border: "1px solid #15803d",
                color: "#4ade80",
                fontSize: "12px",
                fontWeight: "600",
                marginBottom: "24px",
                display: "flex",
                alignItems: "center",
                justifyContent: "space-between",
              }}
            >
              <span style={{ display: "inline-flex", alignItems: "center", gap: "6px" }}>
                <Check size={14} />
                <span>{bannerMessage}</span>
              </span>
              <button
                onClick={() => setBannerMessage("")}
                style={{ background: "none", border: "none", color: "#4ade80", cursor: "pointer", display: "flex", alignItems: "center" }}
              >
                <X size={15} />
              </button>
            </div>
          )}

          {/* ARENA TABS */}
          <div
            style={{
              display: "flex",
              gap: "10px",
              borderBottom: "1px solid var(--border-subtle)",
              paddingBottom: "14px",
              marginBottom: "28px",
            }}
          >
            <button
              onClick={() => setActiveTab("challenges")}
              style={{
                padding: "8px 18px",
                borderRadius: "8px",
                border: "1.5px solid",
                borderColor: activeTab === "challenges" ? "var(--text-primary)" : "var(--border-medium)",
                background: activeTab === "challenges" ? "var(--text-primary)" : "var(--bg-surface)",
                color: activeTab === "challenges" ? "var(--text-inverse)" : "var(--text-secondary)",
                fontFamily: "var(--font-sans)",
                fontSize: "12.5px",
                fontWeight: "600",
                cursor: "pointer",
                display: "inline-flex",
                alignItems: "center",
                gap: "6px",
                transition: "all 0.15s ease",
              }}
            >
              <Zap size={14} color={activeTab === "challenges" ? "#ffffff" : "var(--pillar-pink)"} />
              <span>Active Challenges ({challenges.length})</span>
            </button>
            <button
              onClick={() => setActiveTab("leaderboard")}
              style={{
                padding: "8px 18px",
                borderRadius: "8px",
                border: "1.5px solid",
                borderColor: activeTab === "leaderboard" ? "var(--text-primary)" : "var(--border-medium)",
                background: activeTab === "leaderboard" ? "var(--text-primary)" : "var(--bg-surface)",
                color: activeTab === "leaderboard" ? "var(--text-inverse)" : "var(--text-secondary)",
                fontFamily: "var(--font-sans)",
                fontSize: "12.5px",
                fontWeight: "600",
                cursor: "pointer",
                display: "inline-flex",
                alignItems: "center",
                gap: "6px",
                transition: "all 0.15s ease",
              }}
            >
              <Trophy size={14} color={activeTab === "leaderboard" ? "#ffffff" : "var(--pillar-amber)"} />
              <span>Live Leaderboard</span>
            </button>
            {!isTeacher && (
              <button
                onClick={() => setActiveTab("achievements")}
                style={{
                  padding: "8px 18px",
                  borderRadius: "8px",
                  border: "1.5px solid",
                  borderColor: activeTab === "achievements" ? "var(--text-primary)" : "var(--border-medium)",
                  background: activeTab === "achievements" ? "var(--text-primary)" : "var(--bg-surface)",
                  color: activeTab === "achievements" ? "var(--text-inverse)" : "var(--text-secondary)",
                  fontFamily: "var(--font-sans)",
                  fontSize: "12.5px",
                  fontWeight: "600",
                  cursor: "pointer",
                  display: "inline-flex",
                  alignItems: "center",
                  gap: "6px",
                  transition: "all 0.15s ease",
                }}
              >
                <Award size={14} color={activeTab === "achievements" ? "#ffffff" : "var(--pillar-cobalt)"} />
                <span>Badges & Achievements ({achievements.length})</span>
              </button>
            )}
          </div>

          {activeTab === "challenges" && (
            <>
              {/* CHALLENGES GRID */}
              <div
                style={{
                  display: "grid",
                  gridTemplateColumns: "repeat(auto-fill, minmax(300px, 1fr))",
                  gap: "20px",
                  marginBottom: "36px",
                  alignItems: "stretch",
                }}
              >
                {loading ? (
                  <div style={{ color: "#71717a", padding: "20px 0" }}>Loading challenges...</div>
                ) : challenges.length > 0 ? (
                  challenges.map((c) => (
                    <div
                      key={c.id}
                      style={{
                        padding: "22px 24px",
                        borderRadius: "14px",
                        background: "var(--bg-surface)",
                        border: c.user_status === "completed" ? "1.5px solid var(--pillar-emerald)" : (c.user_status === "accepted" ? "1.5px solid var(--pillar-cobalt)" : "1.5px solid var(--border-medium)"),
                        boxShadow: "var(--shadow-card)",
                        display: "flex",
                        flexDirection: "column",
                        justifyContent: "space-between",
                        gap: "20px",
                        boxSizing: "border-box",
                      }}
                    >
                      <div>
                        <div style={{ display: "flex", justifyContent: "space-between", alignItems: "center", gap: "10px", marginBottom: "14px" }}>
                          <span
                            style={{
                              padding: "4px 8px",
                              borderRadius: "6px",
                              background: "var(--bg-surface-subtle)",
                              border: "1px solid var(--border-subtle)",
                              color: "var(--text-secondary)",
                              fontFamily: "var(--font-mono)",
                              fontSize: "10px",
                              fontWeight: "700",
                              textTransform: "uppercase",
                            }}
                          >
                            {c.tag || "Challenge"} · {c.difficulty || "Standard"}
                          </span>
                          <div style={{ display: "flex", alignItems: "center", gap: "8px" }}>
                            <span style={{ color: "var(--pillar-amber)", fontFamily: "var(--font-mono)", fontSize: "13px", fontWeight: "800" }}>+{c.xp_reward} XP</span>
                            {isTeacher && (
                              <button
                                onClick={() => handleDeleteChallenge(c.id)}
                                title="Delete challenge"
                                style={{
                                  background: "none",
                                  border: "none",
                                  color: "#f87171",
                                  cursor: "pointer",
                                  padding: "2px",
                                  display: "inline-flex",
                                  alignItems: "center",
                                }}
                              >
                                <Trash2 size={14} />
                              </button>
                            )}
                          </div>
                        </div>
                        <h3 style={{ margin: "0 0 8px", fontSize: "17px", fontFamily: "var(--font-display)", fontWeight: "700", color: "var(--text-primary)", lineHeight: "1.3" }}>{c.title}</h3>
                        <p style={{ margin: 0, color: "var(--text-secondary)", fontSize: "12.5px", lineHeight: "1.55" }}>
                          {c.description}
                        </p>
                      </div>

                      <div>
                        {isTeacher ? (
                          <div
                            style={{
                              width: "100%",
                              boxSizing: "border-box",
                              padding: "9px 12px",
                              borderRadius: "6px",
                              background: "var(--bg-surface-subtle)",
                              border: "1px solid var(--border-subtle)",
                              color: "var(--text-secondary)",
                              textAlign: "center",
                              fontFamily: "var(--font-mono)",
                              fontSize: "11px",
                              fontWeight: "600",
                            }}
                          >
                            Active for Students · +{c.xp_reward} XP
                          </div>
                        ) : c.user_status === "completed" ? (
                          <div
                            style={{
                              width: "100%",
                              boxSizing: "border-box",
                              padding: "10px 12px",
                              borderRadius: "6px",
                              background: "var(--pillar-emerald-bg)",
                              border: "1px solid var(--pillar-emerald-border)",
                              color: "var(--pillar-emerald-dark)",
                              textAlign: "center",
                              fontFamily: "var(--font-mono)",
                              fontSize: "11px",
                              fontWeight: "700",
                              display: "flex",
                              alignItems: "center",
                              justifyContent: "center",
                              gap: "6px",
                            }}
                          >
                            <Check size={14} />
                            <span>Completed (+{c.xp_reward} XP)</span>
                          </div>
                        ) : c.user_status === "accepted" ? (
                          <button
                            className="primary-button"
                            style={{ width: "100%", fontSize: "12px", padding: "10px", display: "inline-flex", alignItems: "center", justifyContent: "center", gap: "6px" }}
                            onClick={() => {
                              setCompletingChallenge(c);
                              setEvidenceText("");
                            }}
                          >
                            <span>Submit Evidence & Claim XP</span>
                            <ArrowRight size={13} />
                          </button>
                        ) : (
                          <button
                            className="secondary-button"
                            style={{ width: "100%", fontSize: "12px", padding: "10px", display: "inline-flex", alignItems: "center", justifyContent: "center", gap: "6px" }}
                            onClick={() => handleAcceptChallenge(c.id)}
                          >
                            <span>Accept Challenge</span>
                            <ArrowRight size={13} />
                          </button>
                        )}
                      </div>
                    </div>
                  ))
                ) : (
                  <div style={{ color: "var(--text-muted)", padding: "20px 0" }}>No challenges available.</div>
                )}
              </div>

              {/* CONTRIBUTIONS OVERVIEW (Students only) */}
              {!isTeacher && (
                <div
                  style={{
                    padding: "28px",
                    borderRadius: "16px",
                    background: "var(--bg-surface)",
                    border: "1.5px solid var(--border-medium)",
                    boxShadow: "var(--shadow-card)",
                  }}
                >
                  <h3 style={{ margin: "0 0 16px", fontSize: "18px", fontFamily: "var(--font-display)", fontWeight: "800", textTransform: "uppercase" }}>Your Recent Contribution History</h3>
                  <div style={{ display: "flex", flexDirection: "column", gap: "10px" }}>
                    {dashboardData?.recentActivities?.length > 0 ? (
                      dashboardData.recentActivities.map((act) => (
                        <div
                          key={act.id}
                          style={{
                            display: "flex",
                            justifyContent: "space-between",
                            alignItems: "center",
                            padding: "12px 0",
                            borderBottom: "1px solid var(--border-subtle)",
                          }}
                        >
                          <div>
                            <strong style={{ fontSize: "13px", display: "block", color: "var(--text-primary)" }}>
                              {act.description}
                            </strong>
                            <span style={{ fontSize: "10px", color: "var(--text-muted)", fontFamily: "var(--font-mono)" }}>
                              {act.project_name || "General"} · {new Date(act.recorded_at).toLocaleDateString()}
                            </span>
                          </div>
                          <span style={{ color: "var(--pillar-pink)", fontFamily: "var(--font-mono)", fontSize: "12px", fontWeight: "700" }}>
                            +{act.xp} XP
                          </span>
                        </div>
                      ))
                    ) : (
                      <div style={{ color: "var(--text-muted)", fontSize: "12px", padding: "10px 0" }}>
                        No recent activities recorded yet. Complete challenges or tasks to build your activity feed!
                      </div>
                    )}
                  </div>
                </div>
              )}
            </>
          )}

          {activeTab === "leaderboard" && (
            <div
              style={{
                padding: "28px",
                borderRadius: "16px",
                background: "var(--bg-surface)",
                border: "1.5px solid var(--border-medium)",
                boxShadow: "var(--shadow-card)",
              }}
            >
              <div style={{ display: "flex", justifyContent: "space-between", alignItems: "center", marginBottom: "20px", gap: "12px", flexWrap: "wrap" }}>
                <div>
                  <h3 style={{ margin: "0 0 4px", fontSize: "20px", fontFamily: "var(--font-display)", fontWeight: "800", textTransform: "uppercase" }}>Student Developer Rankings</h3>
                  <p style={{ margin: 0, color: "var(--text-secondary)", fontSize: "13px" }}>
                    Ranked by total earned XP and verified software contributions.
                  </p>
                </div>
                <select
                  value={selectedClassId}
                  onChange={handleClassFilterChange}
                  style={{
                    padding: "8px 12px",
                    borderRadius: "8px",
                    border: "1.5px solid var(--border-medium)",
                    background: "var(--bg-surface-subtle)",
                    color: "var(--text-primary)",
                    fontFamily: "var(--font-mono)",
                    fontSize: "12px",
                    cursor: "pointer",
                  }}
                >
                  <option value="">All Classes (Global)</option>
                  {classes.map((cls) => (
                    <option key={cls.id} value={cls.id}>
                      {cls.name} ({cls.code})
                    </option>
                  ))}
                </select>
              </div>

              <div style={{ display: "flex", flexDirection: "column", gap: "10px" }}>
                {leaderboard.length > 0 ? (
                  leaderboard.map((student) => {
                    const isTop3 = student.position <= 3;
                    const posColor =
                      student.position === 1 ? "var(--pillar-amber)" : student.position === 2 ? "var(--text-secondary)" : student.position === 3 ? "var(--pillar-amber-dark)" : "var(--text-muted)";

                    return (
                      <div
                        key={student.id}
                        style={{
                          display: "flex",
                          justifyContent: "space-between",
                          alignItems: "center",
                          padding: "16px 20px",
                          borderRadius: "12px",
                          background: isTop3 ? "var(--bg-surface-subtle)" : "var(--bg-surface)",
                          border: isTop3 ? "1.5px solid var(--border-strong)" : "1px solid var(--border-subtle)",
                        }}
                      >
                        <div style={{ display: "flex", alignItems: "center", gap: "16px" }}>
                          <span style={{ fontFamily: "var(--font-display)", fontSize: "16px", fontWeight: "800", color: posColor, width: "26px", textAlign: "center" }}>
                            #{student.position}
                          </span>
                          <div
                            style={{
                              width: "38px",
                              height: "38px",
                              borderRadius: "50%",
                              background: "#111216",
                              color: "#ffffff",
                              display: "flex",
                              alignItems: "center",
                              justifyContent: "center",
                              fontFamily: "var(--font-display)",
                              fontSize: "13px",
                              fontWeight: "700",
                            }}
                          >
                            {student.avatar || student.name?.[0] || "S"}
                          </div>
                          <div>
                            <strong style={{ fontSize: "14px", color: "var(--text-primary)", display: "block" }}>{student.name}</strong>
                            <span style={{ fontSize: "11px", color: "var(--text-secondary)" }}>
                              @{student.username} · {student.rank || "Student"} · {student.challenges_completed || 0} challenges · {student.badge_count || 0} badges
                              {student.badges?.length > 0 && ` (${student.badges.map((b) => b.badge_icon).join(" ")})`}
                            </span>
                          </div>
                        </div>

                        <div style={{ textAlign: "right" }}>
                          <span style={{ display: "block", fontFamily: "var(--font-mono)", fontSize: "14px", fontWeight: "700", color: "var(--pillar-pink)" }}>
                            {student.xp?.toLocaleString() || 0} XP
                          </span>
                          <span style={{ fontSize: "11px", color: "var(--text-muted)", fontFamily: "var(--font-mono)" }}>
                            {student.points || 0} points
                          </span>
                        </div>
                      </div>
                    );
                  })
                ) : (
                  <div style={{ padding: "20px 0", color: "var(--text-muted)", textAlign: "center", fontSize: "13px" }}>
                    No leaderboard data available yet.
                  </div>
                )}
              </div>
            </div>
          )}

          {activeTab === "achievements" && (
            <div
              style={{
                padding: "24px",
                borderRadius: "10px",
                background: "#0d0e13",
                border: "1px solid #252832",
              }}
            >
              <div style={{ marginBottom: "20px" }}>
                <h3 style={{ margin: "0 0 4px", fontSize: "16px" }}>Earned Developer Badges</h3>
                <p style={{ margin: 0, color: "#71717a", fontSize: "11px" }}>
                  Milestones and merit awards earned through verified code commits, challenge completions, and community contributions.
                </p>
              </div>

              <div
                style={{
                  display: "grid",
                  gridTemplateColumns: "repeat(auto-fill, minmax(280px, 1fr))",
                  gap: "16px",
                }}
              >
                {achievements.length > 0 ? (
                  achievements.map((ach) => (
                    <div
                      key={ach.id}
                      style={{
                        padding: "20px",
                        borderRadius: "10px",
                        background: "#111218",
                        border: "1px solid #2b253d",
                        display: "flex",
                        gap: "16px",
                        alignItems: "center",
                      }}
                    >
                      <div
                        style={{
                          width: "50px",
                          height: "50px",
                          borderRadius: "12px",
                          background: "#1b1429",
                          border: "1px solid #3b2865",
                          display: "flex",
                          alignItems: "center",
                          justifyContent: "center",
                          flexShrink: 0,
                        }}
                      >
                        <Award size={24} color="#c084fc" />
                      </div>
                      <div style={{ flex: 1 }}>
                        <div style={{ display: "flex", justifyContent: "space-between", alignItems: "center", marginBottom: "4px" }}>
                          <h4 style={{ margin: 0, fontSize: "14px", color: "#f4f4f5" }}>{ach.title}</h4>
                          <span style={{ fontSize: "11px", fontWeight: "700", color: "#f59e0b" }}>
                            +{ach.xp_reward} XP
                          </span>
                        </div>
                        <p style={{ margin: "0 0 6px", fontSize: "11px", color: "#a1a1aa", lineHeight: "1.4" }}>
                          {ach.description}
                        </p>
                        <span style={{ fontSize: "9px", color: "#71717a" }}>
                          Unlocked {new Date(ach.unlocked_at).toLocaleDateString()}
                        </span>
                      </div>
                    </div>
                  ))
                ) : (
                  <div style={{ padding: "40px 0", color: "#71717a", textAlign: "center", fontSize: "12px", gridColumn: "1 / -1" }}>
                    No badges unlocked yet. Record contributions, complete tasks, or win weekly challenges to earn achievements!
                  </div>
                )}
              </div>
            </div>
          )}
        </div>
      </main>

      {/* COMPLETE CHALLENGE MODAL */}
      {completingChallenge && (
        <div
          style={{
            position: "fixed",
            inset: 0,
            background: "rgba(0,0,0,0.75)",
            backdropFilter: "blur(6px)",
            display: "flex",
            alignItems: "center",
            justifyContent: "center",
            zIndex: 100,
            padding: "20px",
          }}
        >
          <div className="auth-box" style={{ maxWidth: "460px", background: "#101116", border: "1px solid #282a34" }}>
            <div style={{ display: "flex", justifyContent: "space-between", alignItems: "center", marginBottom: "16px" }}>
              <h2 style={{ fontSize: "18px", margin: 0 }}>Claim Challenge XP</h2>
              <button
                onClick={() => setCompletingChallenge(null)}
                style={{ background: "none", border: "none", color: "#858995", cursor: "pointer", display: "flex", alignItems: "center" }}
              >
                <X size={18} />
              </button>
            </div>

            <p style={{ color: "#a1a1aa", fontSize: "12px", marginBottom: "12px" }}>
              Challenge: <strong style={{ color: "#f4f4f5" }}>{completingChallenge.title}</strong>
            </p>
            <div style={{ padding: "8px 12px", borderRadius: "6px", background: "#1b1429", border: "1px solid #3b2865", color: "#c084fc", fontSize: "11px", fontWeight: "600", marginBottom: "16px" }}>
              Reward: +{completingChallenge.xp_reward} XP and Contribution Points
            </div>

            <form onSubmit={handleCompleteChallenge}>
              <label>Submission Evidence (Commit hash, PR URL, or resolution description)</label>
              <textarea
                rows="4"
                placeholder="e.g. Refactored module in PR #16 (commit 8b1f23) with unit tests passing."
                value={evidenceText}
                onChange={(e) => setEvidenceText(e.target.value)}
                style={{
                  width: "100%",
                  padding: "10px",
                  borderRadius: "7px",
                  border: "1px solid #2b2e38",
                  background: "#0b0c10",
                  color: "#eeeeef",
                  fontSize: "12px",
                  marginBottom: "16px",
                  fontFamily: "inherit",
                }}
                required
              />

              <div style={{ display: "flex", gap: "10px" }}>
                <button
                  type="button"
                  onClick={() => setCompletingChallenge(null)}
                  className="secondary-button"
                  style={{ flex: 1 }}
                >
                  Cancel
                </button>
                <button
                  type="submit"
                  className="primary-button"
                  style={{ flex: 1 }}
                  disabled={submitting}
                >
                  {submitting ? "Claiming..." : "Submit & Claim XP"}
                </button>
              </div>
            </form>
          </div>
        </div>
      )}

      {/* TEACHER CREATE CHALLENGE MODAL */}
      {showCreateModal && (
        <div
          style={{
            position: "fixed",
            inset: 0,
            background: "rgba(0,0,0,0.7)",
            display: "flex",
            alignItems: "center",
            justifyContent: "center",
            zIndex: 1000,
            padding: "20px",
          }}
        >
          <div
            style={{
              width: "100%",
              maxWidth: "460px",
              background: "#13141a",
              border: "1px solid #262934",
              borderRadius: "14px",
              padding: "24px",
            }}
          >
            <h3 style={{ margin: "0 0 14px", fontSize: "17px", color: "#fff" }}>Create Arena Challenge</h3>
            <form onSubmit={handleCreateChallenge}>
              <input
                type="text"
                placeholder="Challenge title"
                value={newTitle}
                onChange={(e) => setNewTitle(e.target.value)}
                required
                style={{ width: "100%", padding: "10px", borderRadius: "7px", border: "1px solid #2b2e38", background: "#0b0c10", color: "#eeeeef", fontSize: "12px", marginBottom: "10px" }}
              />
              <textarea
                rows="3"
                placeholder="Description & completion criteria"
                value={newDesc}
                onChange={(e) => setNewDesc(e.target.value)}
                required
                style={{ width: "100%", padding: "10px", borderRadius: "7px", border: "1px solid #2b2e38", background: "#0b0c10", color: "#eeeeef", fontSize: "12px", marginBottom: "10px", fontFamily: "inherit" }}
              />
              <div style={{ display: "grid", gridTemplateColumns: "1fr 1fr 1fr", gap: "8px", marginBottom: "16px" }}>
                <input
                  type="number"
                  min="10"
                  placeholder="XP"
                  value={newXp}
                  onChange={(e) => setNewXp(e.target.value)}
                  style={{ padding: "8px", borderRadius: "7px", border: "1px solid #2b2e38", background: "#0b0c10", color: "#eeeeef", fontSize: "12px" }}
                />
                <input
                  type="text"
                  placeholder="Tag (e.g. Testing)"
                  value={newTag}
                  onChange={(e) => setNewTag(e.target.value)}
                  style={{ padding: "8px", borderRadius: "7px", border: "1px solid #2b2e38", background: "#0b0c10", color: "#eeeeef", fontSize: "12px" }}
                />
                <select
                  value={newDifficulty}
                  onChange={(e) => setNewDifficulty(e.target.value)}
                  style={{ padding: "8px", borderRadius: "7px", border: "1px solid #2b2e38", background: "#0b0c10", color: "#eeeeef", fontSize: "12px" }}
                >
                  <option value="Easy">Easy</option>
                  <option value="Medium">Medium</option>
                  <option value="Hard">Hard</option>
                </select>
              </div>
              <div style={{ display: "flex", gap: "10px" }}>
                <button type="button" onClick={() => setShowCreateModal(false)} className="secondary-button" style={{ flex: 1 }}>
                  Cancel
                </button>
                <button type="submit" className="primary-button" style={{ flex: 1 }} disabled={creating}>
                  {creating ? "Creating..." : "Create Challenge"}
                </button>
              </div>
            </form>
          </div>
        </div>
      )}
    </div>
  );
}

export default Arena;