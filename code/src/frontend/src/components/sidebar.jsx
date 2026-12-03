import { useState, useEffect, useRef } from "react";
import { useNavigate, useLocation } from "react-router-dom";
import { motion, AnimatePresence } from "framer-motion";
import {
  LayoutDashboard,
  Bell,
  Compass,
  CheckSquare,
  MessageSquare,
  Zap,
  LogOut,
  X,
  ArrowRight,
} from "lucide-react";
import { useAuth } from "../context/AuthContext";
import { api } from "../api/client";
import "../pages/Dashboard.css";

function Sidebar({ projects = [] }) {
  const navigate = useNavigate();
  const location = useLocation();
  const { user, logout } = useAuth();

  const [notifications, setNotifications] = useState([]);
  const [unreadCount, setUnreadCount] = useState(0);
  const [showNotifications, setShowNotifications] = useState(false);
  const popoverRef = useRef(null);

  const loadNotifications = async () => {
    try {
      const res = await api.notifications.getAll({ limit: 15 });
      if (res.success && res.data) {
        setNotifications(res.data.items || []);
        setUnreadCount(res.data.unreadCount || 0);
      }
    } catch (err) {
      console.warn("Could not load notifications:", err);
    }
  };

  useEffect(() => {
    if (user) {
      const initTimer = setTimeout(() => {
        loadNotifications();
      }, 0);
      const interval = setInterval(loadNotifications, 15000); // Polling every 15s
      return () => {
        clearTimeout(initTimer);
        clearInterval(interval);
      };
    }
  }, [user]);

  // Click outside to dismiss floating notifications popover
  useEffect(() => {
    const handleClickOutside = (e) => {
      if (popoverRef.current && !popoverRef.current.contains(e.target)) {
        setShowNotifications(false);
      }
    };
    if (showNotifications) {
      document.addEventListener("mousedown", handleClickOutside);
    }
    return () => {
      document.removeEventListener("mousedown", handleClickOutside);
    };
  }, [showNotifications]);

  const handleMarkAllRead = async () => {
    try {
      await api.notifications.markAllRead();
      loadNotifications();
    } catch (err) {
      console.error(err);
    }
  };

  const handleMarkRead = async (id) => {
    try {
      await api.notifications.markRead(id);
      loadNotifications();
    } catch (err) {
      console.error(err);
    }
  };

  const isActive = (path) => location.pathname === path;

  return (
    <aside className="dashboard-sidebar">
      <div
        className="dashboard-logo"
        style={{ cursor: "pointer" }}
        onClick={() => navigate("/dashboard")}
      >
        PROJ<span>NaN.</span>
      </div>

      <nav className="dashboard-nav">
        <div className="dashboard-nav-title">WORKSPACE</div>

        <button
          className={`dashboard-nav-item ${isActive("/dashboard") ? "active" : ""}`}
          onClick={() => navigate("/dashboard")}
        >
          <span className="dashboard-nav-icon">
            <LayoutDashboard size={16} />
          </span>
          <span>Dashboard</span>
        </button>

        {/* NOTIFICATIONS ITEM & FLOATING POPOVER */}
        <div className="nav-popover-wrapper" ref={popoverRef} style={{ position: "relative" }}>
          <button
            className={`dashboard-nav-item ${showNotifications ? "active" : ""}`}
            onClick={() => setShowNotifications(!showNotifications)}
          >
            <span className="dashboard-nav-icon" style={{ position: "relative" }}>
              <Bell size={16} />
              {unreadCount > 0 && (
                <span className="alarm-indicator-dot" />
              )}
            </span>
            <span style={{ display: "flex", alignItems: "center", justifyContent: "space-between", width: "100%" }}>
              <span>Notifications</span>
              {unreadCount > 0 && (
                <span className="alarm-count-badge">
                  {unreadCount}
                </span>
              )}
            </span>
          </button>

          {/* FLOATING POPOVER (DOES NOT PUSH OR DISPLACE ANY DIVS) */}
          <AnimatePresence>
            {showNotifications && (
              <motion.div
                initial={{ opacity: 0, scale: 0.95, x: 10 }}
                animate={{ opacity: 1, scale: 1, x: 0 }}
                exit={{ opacity: 0, scale: 0.95, x: 10 }}
                transition={{ duration: 0.18, ease: "easeOut" }}
                className="notifications-floating-popover"
              >
                <div className="popover-header">
                  <div style={{ display: "flex", alignItems: "center", gap: "8px" }}>
                    <span className="pulse-dot"></span>
                    <strong>ALERTS & UPDATES</strong>
                  </div>
                  <div style={{ display: "flex", alignItems: "center", gap: "10px" }}>
                    {unreadCount > 0 && (
                      <button onClick={handleMarkAllRead} className="mark-all-btn">
                        Mark all read
                      </button>
                    )}
                    <button
                      onClick={() => setShowNotifications(false)}
                      className="popover-close-btn"
                      aria-label="Close notifications"
                    >
                      <X size={14} />
                    </button>
                  </div>
                </div>

                <div className="popover-list">
                  {notifications.length > 0 ? (
                    notifications.map((n) => (
                      <div
                        key={n.id}
                        onClick={() => handleMarkRead(n.id)}
                        className={`popover-item ${n.is_read ? "read" : "unread"}`}
                      >
                        <div className="popover-item-top">
                          <strong className="popover-item-title">{n.title}</strong>
                          <span className="popover-item-time">
                            {new Date(n.created_at).toLocaleTimeString([], { hour: "2-digit", minute: "2-digit" })}
                          </span>
                        </div>
                        <p className="popover-item-msg">{n.message}</p>
                      </div>
                    ))
                  ) : (
                    <div className="popover-empty">
                      <span>No notifications yet</span>
                      <small>You're all caught up!</small>
                    </div>
                  )}
                </div>
              </motion.div>
            )}
          </AnimatePresence>
        </div>

        <button
          className={`dashboard-nav-item ${isActive("/projects") ? "active" : ""}`}
          onClick={() => navigate("/projects")}
        >
          <span className="dashboard-nav-icon">
            <Compass size={16} />
          </span>
          <span>Explore Projects</span>
        </button>

        <button
          className={`dashboard-nav-item ${isActive("/tasks") ? "active" : ""}`}
          onClick={() => navigate("/tasks")}
        >
          <span className="dashboard-nav-icon">
            <CheckSquare size={16} />
          </span>
          <span>My Tasks</span>
        </button>

        <button
          className={`dashboard-nav-item ${isActive("/chat") ? "active" : ""}`}
          onClick={() => navigate("/chat")}
        >
          <span className="dashboard-nav-icon">
            <MessageSquare size={16} />
          </span>
          <span>Group Chat</span>
        </button>

        <button
          className={`dashboard-nav-item ${isActive("/arena") ? "active" : ""}`}
          onClick={() => navigate("/arena")}
        >
          <span className="dashboard-nav-icon">
            <Zap size={16} />
          </span>
          <span>Weekly Arena</span>
        </button>

        {projects && projects.length > 0 && (
          <div className="sidebar-projects-section">
            <div className="dashboard-nav-title sidebar-projects-header">
              <span>YOUR PROJECTS</span>
              <span className="sidebar-project-badge">{projects.length}</span>
            </div>
            <div className="sidebar-projects-list">
              {projects.slice(0, 5).map((p) => {
                const initials = p.name
                  .split(" ")
                  .map((w) => w[0])
                  .join("")
                  .substring(0, 2)
                  .toUpperCase();
                return (
                  <button
                    key={p.id}
                    className={`dashboard-nav-item ${
                      location.pathname === `/projects/${p.id}` ? "active" : ""
                    }`}
                    onClick={() => navigate(`/projects/${p.id}`)}
                    title={p.name}
                  >
                    <span className="dashboard-nav-icon sidebar-project-initials">{initials}</span>
                    <span className="sidebar-project-name">{p.name}</span>
                  </button>
                );
              })}
            </div>
            {projects.length > 5 && (
              <button
                className="sidebar-view-all-projects-btn"
                onClick={() => navigate("/projects")}
                title="Browse and search all projects"
              >
                <span>View all ({projects.length})</span>
                <ArrowRight size={12} />
              </button>
            )}
          </div>
        )}
      </nav>

      <div className="dashboard-sidebar-bottom">
        <div
          className="user-mini"
          style={{ cursor: "pointer" }}
          onClick={() => navigate("/profile")}
        >
          <div className="user-avatar">{user?.avatar || "U"}</div>
          <div className="user-mini-info">
            <strong>{user?.name || "User"}</strong>
            <span>
              {user?.role === "teacher" ? "Instructor" : user?.rank || "Student"} · {user?.xp || 0} XP
            </span>
          </div>
        </div>
        <button
          onClick={logout}
          style={{
            width: "100%",
            marginTop: "8px",
            padding: "8px 10px",
            border: "1px solid var(--border-subtle)",
            borderRadius: "var(--radius-sm)",
            background: "var(--bg-surface-subtle)",
            color: "var(--text-secondary)",
            fontSize: "12px",
            fontWeight: "600",
            cursor: "pointer",
            display: "flex",
            alignItems: "center",
            justifyContent: "center",
            gap: "8px",
            transition: "all 0.15s ease",
          }}
        >
          <LogOut size={13} />
          <span>Log Out</span>
        </button>
      </div>
    </aside>
  );
}

export default Sidebar;
