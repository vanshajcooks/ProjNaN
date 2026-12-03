import { useState, useEffect } from "react";
import Sidebar from "../components/sidebar";
import { useAuth } from "../context/AuthContext";
import { api } from "../api/client";
import { Zap, Trophy, FolderKanban, GraduationCap, Bug, Wrench, Users, Award, GitBranch, Check } from "lucide-react";

function Profile() {
  const { user, refreshUser } = useAuth();
  const [userProjects, setUserProjects] = useState([]);
  const [classes, setClasses] = useState([]);
  const [githubUsername, setGithubUsername] = useState(user?.github_username || "");
  const [bio, setBio] = useState(user?.bio || "");
  const [savingProfile, setSavingProfile] = useState(false);
  const [profileMessage, setProfileMessage] = useState("");

  const handleSaveProfile = async (e) => {
    e.preventDefault();
    setSavingProfile(true);
    setProfileMessage("");
    try {
      await api.auth.updateProfile({
        github_username: githubUsername.trim(),
        bio: bio.trim(),
      });
      await refreshUser();
      setProfileMessage("Profile saved. Re-sync your project repository to claim GitHub commits.");
    } catch (err) {
      setProfileMessage(err.message || "Failed to save profile.");
    } finally {
      setSavingProfile(false);
    }
  };

  useEffect(() => {
    Promise.all([
      api.projects.getMy(),
      api.classes.getAll(),
    ]).then(([projsRes, classRes]) => {
      if (projsRes.success) setUserProjects(projsRes.data);
      if (classRes.success) setClasses(classRes.data);
    });
  }, []);

  const badges = [
    { title: "Bug Hunter", icon: <Bug size={24} color="#f87171" />, desc: "Resolved 5 verified issues in project repositories" },
    { title: "Builder", icon: <Wrench size={24} color="#38bdf8" />, desc: "Created 3 modular full-stack features" },
    { title: "Team Player", icon: <Users size={24} color="#34d399" />, desc: "Collaborated on cross-functional tasks across 2 milestones" },
  ];

  return (
    <div className="dashboard-page">
      <Sidebar projects={userProjects} />

      <main className="dashboard-main">
        <header className="dashboard-topbar">
          <div className="breadcrumb">
            <span>ProjNaN</span>
            <span>›</span>
            <span>Profile</span>
          </div>
        </header>

        <div className="dashboard-content">
          {/* PROFILE HERO CARD */}
          <div
            style={{
              padding: "36px",
              borderRadius: "16px",
              background: "var(--bg-surface)",
              border: "1.5px solid var(--border-medium)",
              boxShadow: "var(--shadow-card)",
              display: "flex",
              alignItems: "center",
              gap: "24px",
              marginBottom: "32px",
            }}
          >
            <div
              style={{
                width: "72px",
                height: "72px",
                borderRadius: "50%",
                background: "#111216",
                color: "#ffffff",
                fontSize: "24px",
                fontWeight: "800",
                fontFamily: "var(--font-display)",
                display: "flex",
                alignItems: "center",
                justifyContent: "center",
              }}
            >
              {user?.avatar || "U"}
            </div>

            <div>
              <div style={{ display: "flex", alignItems: "center", gap: "10px" }}>
                <h1 style={{ margin: 0, fontSize: "28px", fontFamily: "var(--font-display)", fontWeight: "800" }}>
                  {user?.name || "Developer"}
                </h1>
                <span
                  style={{
                    padding: "4px 10px",
                    borderRadius: "20px",
                    background: "var(--pillar-cobalt-bg)",
                    border: "1px solid var(--pillar-cobalt-border)",
                    color: "var(--pillar-cobalt)",
                    fontFamily: "var(--font-mono)",
                    fontSize: "10px",
                    fontWeight: "700",
                    textTransform: "uppercase",
                  }}
                >
                  {user?.role}
                </span>
              </div>
              <p style={{ margin: "6px 0 0", color: "var(--text-secondary)", fontSize: "13px" }}>
                @{user?.username} · {user?.email}
              </p>
              <p style={{ margin: "4px 0 0", color: "var(--text-muted)", fontSize: "12px" }}>
                {user?.bio || "Educational Software Engineering Portfolio"}
                {user?.github_username ? ` · GitHub: @${user.github_username}` : ""}
              </p>
            </div>
          </div>

          {/* GITHUB IDENTITY & BIO SETTINGS */}
          <form
            onSubmit={handleSaveProfile}
            style={{
              padding: "24px 28px",
              borderRadius: "16px",
              background: "var(--bg-surface)",
              border: "1.5px solid var(--border-medium)",
              boxShadow: "var(--shadow-card)",
              marginBottom: "32px",
            }}
          >
            <div style={{ display: "flex", alignItems: "center", gap: "8px", marginBottom: "14px" }}>
              <GitBranch size={16} color="var(--pillar-cobalt)" />
              <h3 style={{ margin: 0, fontSize: "16px", fontFamily: "var(--font-display)", fontWeight: "800", textTransform: "uppercase" }}>
                GitHub Identity &amp; Profile Settings
              </h3>
            </div>
            <p style={{ margin: "0 0 16px", fontSize: "12px", color: "var(--text-secondary)" }}>
              Set your exact GitHub username so commits, pull requests, and issues pushed to your team repository automatically award XP to your account.
            </p>
            <div style={{ display: "grid", gridTemplateColumns: "1fr 1.5fr", gap: "14px", marginBottom: "14px" }}>
              <div>
                <label style={{ display: "block", fontSize: "11px", fontWeight: "700", marginBottom: "6px", color: "var(--text-secondary)" }}>
                  GitHub Username
                </label>
                <input
                  type="text"
                  placeholder="e.g. vanshajcooks"
                  value={githubUsername}
                  onChange={(e) => setGithubUsername(e.target.value)}
                  style={{
                    width: "100%",
                    padding: "10px 12px",
                    borderRadius: "8px",
                    border: "1px solid var(--border-medium)",
                    background: "var(--bg-surface-subtle)",
                    color: "var(--text-primary)",
                    fontSize: "13px",
                    boxSizing: "border-box",
                  }}
                />
              </div>
              <div>
                <label style={{ display: "block", fontSize: "11px", fontWeight: "700", marginBottom: "6px", color: "var(--text-secondary)" }}>
                  Bio
                </label>
                <input
                  type="text"
                  placeholder="Short developer bio"
                  value={bio}
                  onChange={(e) => setBio(e.target.value)}
                  style={{
                    width: "100%",
                    padding: "10px 12px",
                    borderRadius: "8px",
                    border: "1px solid var(--border-medium)",
                    background: "var(--bg-surface-subtle)",
                    color: "var(--text-primary)",
                    fontSize: "13px",
                    boxSizing: "border-box",
                  }}
                />
              </div>
            </div>
            <div style={{ display: "flex", alignItems: "center", gap: "12px" }}>
              <button
                type="submit"
                className="primary-button"
                disabled={savingProfile}
                style={{ padding: "8px 16px", fontSize: "12px", display: "inline-flex", alignItems: "center", gap: "6px" }}
              >
                <Check size={14} />
                <span>{savingProfile ? "Saving..." : "Save Profile"}</span>
              </button>
              {profileMessage && (
                <span style={{ fontSize: "12px", color: "var(--pillar-emerald-dark)" }}>{profileMessage}</span>
              )}
            </div>
          </form>

          {/* STATS */}
          <div className="stats-grid" style={{ marginBottom: "32px" }}>
            <div className="stat-card">
              <span className="stat-icon" style={{ display: "flex", alignItems: "center", justifyContent: "center" }}><Zap size={18} color="var(--pillar-pink)" /></span>
              <h3 className="stat-value">{user?.xp?.toLocaleString() || 0}</h3>
              <div className="stat-label">Total XP</div>
            </div>

            <div className="stat-card">
              <span className="stat-icon" style={{ display: "flex", alignItems: "center", justifyContent: "center" }}><Trophy size={18} color="var(--pillar-amber)" /></span>
              <h3 className="stat-value">{user?.points?.toLocaleString() || 0}</h3>
              <div className="stat-label">Contribution Points</div>
            </div>

            <div className="stat-card">
              <span className="stat-icon" style={{ display: "flex", alignItems: "center", justifyContent: "center" }}><FolderKanban size={18} color="var(--pillar-cobalt)" /></span>
              <h3 className="stat-value">{userProjects.length}</h3>
              <div className="stat-label">Projects</div>
            </div>

            <div className="stat-card">
              <span className="stat-icon" style={{ display: "flex", alignItems: "center", justifyContent: "center" }}><GraduationCap size={18} color="var(--pillar-emerald)" /></span>
              <h3 className="stat-value">{classes.length}</h3>
              <div className="stat-label">Enrolled Classes</div>
            </div>
          </div>

          {/* BADGES & ACHIEVEMENTS */}
          <div
            style={{
              padding: "28px",
              borderRadius: "16px",
              background: "var(--bg-surface)",
              border: "1.5px solid var(--border-medium)",
              boxShadow: "var(--shadow-card)",
              marginBottom: "32px",
            }}
          >
            <h3 style={{ margin: "0 0 18px", fontSize: "18px", fontFamily: "var(--font-display)", fontWeight: "800", display: "flex", alignItems: "center", gap: "8px", textTransform: "uppercase" }}>
              <Award size={20} color="var(--pillar-pink)" /> Earned Achievements
            </h3>

            <div style={{ display: "grid", gridTemplateColumns: "repeat(auto-fill, minmax(260px, 1fr))", gap: "14px" }}>
              {badges.map((b, idx) => (
                <div
                  key={idx}
                  style={{
                    padding: "16px",
                    borderRadius: "10px",
                    background: "var(--bg-surface-subtle)",
                    border: "1px solid var(--border-subtle)",
                    display: "flex",
                    gap: "14px",
                    alignItems: "center",
                  }}
                >
                  <span style={{ display: "flex", alignItems: "center", justifyContent: "center", width: "42px", height: "42px", borderRadius: "10px", background: "var(--bg-surface)", border: "1px solid var(--border-subtle)" }}>{b.icon}</span>
                  <div>
                    <strong style={{ fontSize: "13px", display: "block", color: "var(--text-primary)" }}>{b.title}</strong>
                    <span style={{ fontSize: "11px", color: "var(--text-secondary)", display: "block", marginTop: "2px" }}>
                      {b.desc}
                    </span>
                  </div>
                </div>
              ))}
            </div>
          </div>

          {/* ENROLLED CLASSES */}
          <div
            style={{
              padding: "28px",
              borderRadius: "16px",
              background: "var(--bg-surface)",
              border: "1.5px solid var(--border-medium)",
              boxShadow: "var(--shadow-card)",
            }}
          >
            <h3 style={{ margin: "0 0 18px", fontSize: "18px", fontFamily: "var(--font-display)", fontWeight: "800", textTransform: "uppercase" }}>Classes & Courses</h3>

            <div style={{ display: "flex", flexDirection: "column", gap: "10px" }}>
              {classes.length > 0 ? (
                classes.map((c) => (
                  <div
                    key={c.id}
                    style={{
                      padding: "16px 20px",
                      borderRadius: "10px",
                      background: "var(--bg-surface-subtle)",
                      border: "1px solid var(--border-subtle)",
                      display: "flex",
                      justifyContent: "space-between",
                      alignItems: "center",
                    }}
                  >
                    <div>
                      <strong style={{ fontSize: "14px", color: "var(--text-primary)", display: "block" }}>{c.name}</strong>
                      <span style={{ fontSize: "11px", color: "var(--text-secondary)" }}>
                        Instructor: {c.teacher_name} · {c.student_count || 0} Students
                      </span>
                    </div>
                    <span
                      style={{
                        padding: "5px 10px",
                        borderRadius: "6px",
                        background: "var(--bg-surface)",
                        border: "1px solid var(--border-medium)",
                        color: "var(--text-primary)",
                        fontFamily: "var(--font-mono)",
                        fontSize: "11px",
                        fontWeight: "700",
                      }}
                    >
                      {c.code}
                    </span>
                  </div>
                ))
              ) : (
                <div style={{ color: "var(--text-muted)", fontSize: "13px" }}>Not enrolled in any classes yet.</div>
              )}
            </div>
          </div>
        </div>
      </main>
    </div>
  );
}

export default Profile;