import { useState, useEffect } from "react";
import { useNavigate } from "react-router-dom";
import { Compass, Search } from "lucide-react";
import Sidebar from "../components/sidebar";
import Projectcard from "../components/projectcard";
import { api } from "../api/client";

function Explore() {
  const navigate = useNavigate();
  const [projects, setProjects] = useState([]);
  const [userProjects, setUserProjects] = useState([]);
  const [search, setSearch] = useState("");
  const [loading, setLoading] = useState(true);

  useEffect(() => {
    const loadData = async () => {
      try {
        setLoading(true);
        const [allRes, myRes] = await Promise.all([
          api.projects.getAll({ search: search.trim() || undefined }),
          api.projects.getMy(),
        ]);
        if (allRes.success) setProjects(allRes.data);
        if (myRes.success) setUserProjects(myRes.data);
      } catch (err) {
        console.error("Failed to load projects:", err);
      } finally {
        setLoading(false);
      }
    };

    const timer = setTimeout(() => {
      loadData();
    }, 200);

    return () => clearTimeout(timer);
  }, [search]);

  return (
    <div className="dashboard-page">
      <Sidebar projects={userProjects} />

      <main className="dashboard-main">
        <header className="dashboard-topbar">
          <div className="breadcrumb">
            <span style={{ cursor: "pointer" }} onClick={() => navigate("/dashboard")}>
              ProjNaN
            </span>
            <span>›</span>
            <span>Explore Projects</span>
          </div>
        </header>

        <div className="dashboard-content">
          <section className="welcome-section">
            <div>
              <div className="welcome-label">DISCOVER & COLLABORATE</div>
              <h1 style={{ display: "flex", alignItems: "center", gap: "10px" }}>
                <span>Explore Projects</span>
                <Compass size={22} color="#a78bfa" />
              </h1>
              <p className="welcome-description">
                Discover active class capstones, open source initiatives, and developer teams.
              </p>
            </div>
          </section>

          {/* SEARCH BAR */}
          <div style={{ marginBottom: "28px", maxWidth: "500px", position: "relative" }}>
            <Search
              size={16}
              color="#71717a"
              style={{ position: "absolute", left: "14px", top: "50%", transform: "translateY(-50%)" }}
            />
            <input
              type="text"
              placeholder="Search by project name or technology..."
              value={search}
              onChange={(e) => setSearch(e.target.value)}
              style={{
                width: "100%",
                height: "46px",
                padding: "0 16px 0 42px",
                borderRadius: "var(--radius-full)",
                background: "var(--bg-surface)",
                border: "1.5px solid var(--border-medium)",
                color: "var(--text-primary)",
                fontFamily: "var(--font-sans)",
                fontSize: "13px",
                outline: "none",
                boxShadow: "var(--shadow-subtle)",
              }}
            />
          </div>

          {loading ? (
            <div style={{ color: "var(--text-muted)" }}>Loading projects...</div>
          ) : projects.length > 0 ? (
            <div className="project-grid">
              {projects.map((project) => (
                <Projectcard key={project.id} project={project} />
              ))}
            </div>
          ) : (
            <div
              style={{
                padding: "48px",
                borderRadius: "var(--radius-lg)",
                background: "var(--bg-surface)",
                border: "1.5px dashed var(--border-medium)",
                textAlign: "center",
                color: "var(--text-muted)",
                fontSize: "13px",
              }}
            >
              No matching projects found.
            </div>
          )}
        </div>
      </main>
    </div>
  );
}

export default Explore;