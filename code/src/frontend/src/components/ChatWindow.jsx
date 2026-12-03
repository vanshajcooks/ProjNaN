import { useState, useEffect } from "react";
import { useNavigate } from "react-router-dom";
import {
  MessageSquare,
  Code2,
  Bot,
  CheckSquare,
  Megaphone,
  Lock,
  ShieldCheck,
  ArrowLeft,
  Plus,
} from "lucide-react";
import MessageBubble from "./MessageBubble";
import ChatInput from "./ChatInput";
import { useAuth } from "../context/AuthContext";
import { api } from "../api/client";

function ChatWindow() {
  const navigate = useNavigate();
  const { user } = useAuth();
  const [projects, setProjects] = useState([]);
  const [selectedProject, setSelectedProject] = useState(null);
  const [projectMembers, setProjectMembers] = useState([]);
  const [channels, setChannels] = useState([]);
  const [activeChannel, setActiveChannel] = useState(null);
  const [messages, setMessages] = useState([]);
  const [, setLoading] = useState(true);

  const [isRealtimeLive, setIsRealtimeLive] = useState(false);
  const [showChannelModal, setShowChannelModal] = useState(false);
  const [newChannelName, setNewChannelName] = useState("");
  const [newChannelIcon, setNewChannelIcon] = useState("#");
  const [creatingChannel, setCreatingChannel] = useState(false);

  // Default fallback channels if project has no channels yet
  const defaultChannels = [
    { id: "general", name: "General", count: 4 },
    { id: "development", name: "Development", count: 0 },
    { id: "ai", name: "AI / ML", count: 0 },
    { id: "tasks", name: "Tasks", count: 0 },
    { id: "announcements", name: "Announcements", count: 0 },
  ];

  const getChannelIcon = (nameOrId) => {
    const key = (nameOrId || "").toString().toLowerCase();
    if (key.includes("dev") || key.includes("code")) return <Code2 size={15} />;
    if (key.includes("ai") || key.includes("ml")) return <Bot size={15} />;
    if (key.includes("task")) return <CheckSquare size={15} />;
    if (key.includes("announc")) return <Megaphone size={15} />;
    return <MessageSquare size={15} />;
  };

  // Load user's projects
  useEffect(() => {
    api.projects.getMy().then((res) => {
      if (res.success && res.data.length > 0) {
        setProjects(res.data);
        setSelectedProject(res.data[0]);
      } else {
        setProjects([]);
        setSelectedProject(null);
      }
    }).catch(() => {
      setProjects([]);
      setSelectedProject(null);
    });
  }, []);

  // Load channels and real project members when selectedProject changes
  useEffect(() => {
    if (!selectedProject) return;

    api.projects.getById(selectedProject.id)
      .then((res) => {
        if (res.success && res.data?.members) {
          setProjectMembers(res.data.members);
        } else {
          setProjectMembers([]);
        }
      })
      .catch(() => setProjectMembers([]));

    api.chat.getChannels(selectedProject.id)
      .then((res) => {
        if (res.success && res.data.length > 0) {
          setChannels(res.data);
          setActiveChannel(res.data[0]);
        } else {
          setChannels(defaultChannels);
          setActiveChannel(defaultChannels[0]);
        }
      })
      .catch(() => {
        setChannels(defaultChannels);
        setActiveChannel(defaultChannels[0]);
      });
    // eslint-disable-next-line react-hooks/exhaustive-deps
  }, [selectedProject]);

  // Load messages when activeChannel changes
  useEffect(() => {
    if (!selectedProject || !activeChannel || typeof activeChannel.id !== "number") {
      Promise.resolve().then(() => {
        setMessages([]);
        setLoading(false);
      });
      return;
    }

    const t = setTimeout(() => {
      setLoading(true);
      api.chat.getMessages(activeChannel.id)
        .then((res) => {
          if (res.success) {
            setMessages(
              res.data.map((m) => ({
                ...m,
                own: m.senderId === user?.id,
              }))
            );
          }
        })
        .catch((err) => console.error("Failed to load messages:", err))
        .finally(() => setLoading(false));
    }, 0);
    return () => clearTimeout(t);
  }, [selectedProject, activeChannel, user]);

  // Real-time Server-Sent Events (SSE) subscription for active channel
  useEffect(() => {
    if (!activeChannel || typeof activeChannel.id !== "number") {
      Promise.resolve().then(() => setIsRealtimeLive(false));
      return;
    }

    const token = localStorage.getItem("projnan_token") || localStorage.getItem("token");
    const baseUrl = import.meta.env.VITE_API_URL || "/api";
    const sseUrl = `${baseUrl}/chat/channels/${activeChannel.id}/stream?token=${encodeURIComponent(token || "")}`;

    const eventSource = new EventSource(sseUrl);

    eventSource.onopen = () => {
      setIsRealtimeLive(true);
    };

    eventSource.onerror = () => {
      setIsRealtimeLive(false);
    };

    eventSource.addEventListener("connected", () => {
      setIsRealtimeLive(true);
    });

    eventSource.addEventListener("chat_message", (e) => {
      try {
        const payload = JSON.parse(e.data);
        const msg = payload.data;
        if (!msg) return;

        setMessages((prev) => {
          if (prev.some((m) => m.id === msg.id)) {
            return prev;
          }
          const optIdx = prev.findIndex(
            (m) => m.optimistic && m.message === msg.message && m.senderId === msg.senderId
          );
          if (optIdx !== -1) {
            const updated = [...prev];
            updated[optIdx] = { ...msg, own: msg.senderId === user?.id };
            return updated;
          }
          return [
            ...prev,
            {
              id: msg.id,
              channelId: msg.channelId,
              sender: msg.sender,
              initials: msg.initials,
              message: msg.message,
              senderId: msg.senderId,
              time: msg.time,
              own: msg.senderId === user?.id,
            },
          ];
        });
      } catch (err) {
        console.error("Failed to parse live chat event:", err);
      }
    });

    eventSource.addEventListener("message_deleted", (e) => {
      try {
        const payload = JSON.parse(e.data);
        const { messageId } = payload.data || {};
        if (messageId) {
          setMessages((prev) => prev.filter((m) => m.id !== messageId));
        }
      } catch (err) {
        console.error("Failed to parse message deletion event:", err);
      }
    });

    return () => {
      eventSource.close();
      setIsRealtimeLive(false);
    };
  }, [selectedProject, activeChannel, user]);

  const handleSendMessage = async (text) => {
    if (!text.trim()) return;

    // Optimistic message update
    const tempMsg = {
      id: `temp-${Date.now()}`,
      sender: user?.name || "You",
      initials: user?.avatar || "U",
      message: text.trim(),
      senderId: user?.id,
      time: new Date().toLocaleTimeString([], { hour: "2-digit", minute: "2-digit" }),
      own: true,
      optimistic: true,
    };

    setMessages((prev) => [...prev, tempMsg]);

    if (activeChannel && typeof activeChannel.id === "number") {
      try {
        await api.chat.sendMessage(activeChannel.id, text.trim());
      } catch (err) {
        console.error("Failed to persist message:", err);
        setMessages((prev) => prev.filter((m) => m.id !== tempMsg.id));
        alert(err.message || "Failed to send message.");
      }
    }
  };

  const handleCreateChannel = async (e) => {
    e.preventDefault();
    if (!newChannelName.trim() || !selectedProject) return;

    setCreatingChannel(true);
    try {
      const res = await api.chat.createChannel(selectedProject.id, {
        name: newChannelName.trim(),
        icon: newChannelIcon,
      });

      if (res.success && res.data) {
        setChannels((prev) => [...prev, res.data]);
        setActiveChannel(res.data);
        setNewChannelName("");
        setShowChannelModal(false);
      }
    } catch (err) {
      alert(err.message || "Failed to create channel");
    } finally {
      setCreatingChannel(false);
    }
  };

  const members = projectMembers.length > 0
    ? projectMembers.map((m) => ({
        name: m.name,
        role: m.id === user?.id ? "You" : (m.team_role || m.role || "Member"),
        initials: m.avatar || m.name?.substring(0, 2).toUpperCase() || "U",
        online: true,
      }))
    : [
        { name: user?.name || "You", role: "You", initials: user?.avatar || "U", online: true },
      ];

  return (
    <div className="chat-layout">
      {/* =========================
          LEFT SIDEBAR
      ========================= */}
      <aside className="chat-sidebar">
        <div className="chat-sidebar-header" style={{ display: "flex", justifyContent: "space-between", alignItems: "center" }}>
          <div
            className="navbar-logo"
            style={{ cursor: "pointer", fontSize: "20px" }}
            onClick={() => navigate("/dashboard")}
            title="Go to Dashboard"
          >
            PROJ<span>NaN.</span>
          </div>
          <button
            onClick={() => navigate("/dashboard")}
            style={{
              background: "#181326",
              border: "1px solid #3b2a5c",
              color: "#a78bfa",
              borderRadius: "6px",
              padding: "5px 9px",
              fontSize: "11px",
              fontWeight: "600",
              cursor: "pointer",
              display: "flex",
              alignItems: "center",
              gap: "5px",
            }}
            title="Return to Dashboard"
          >
            <ArrowLeft size={13} />
            <span>Dashboard</span>
          </button>
        </div>

        <div className="project-section">
          <div className="project-heading">
            <span>PROJECT</span>
          </div>

          {projects.length > 1 ? (
            <select
              value={selectedProject?.id || ""}
              onChange={(e) => {
                const next = projects.find((p) => Number(p.id) === Number(e.target.value));
                if (next) setSelectedProject(next);
              }}
              style={{
                width: "100%",
                padding: "10px 12px",
                borderRadius: "8px",
                border: "1px solid var(--border-medium)",
                background: "var(--bg-surface-subtle)",
                color: "var(--text-primary)",
                fontFamily: "var(--font-sans)",
                fontSize: "13px",
                fontWeight: "600",
                cursor: "pointer",
                outline: "none",
              }}
            >
              {projects.map((p) => (
                <option key={p.id} value={p.id}>
                  {p.name}
                </option>
              ))}
            </select>
          ) : (
            <div className="project-info">
              <div className="project-avatar">
                {selectedProject ? selectedProject.name.substring(0, 2).toUpperCase() : "PN"}
              </div>
              <div>
                <strong>{selectedProject?.name || "No Project"}</strong>
                <span>Active project</span>
              </div>
            </div>
          )}
        </div>

        <div className="channel-section">
          <div className="section-title" style={{ display: "flex", justifyContent: "space-between", alignItems: "center" }}>
            <span>CHANNELS</span>
            {selectedProject && (
              <button
                type="button"
                onClick={() => setShowChannelModal(true)}
                style={{
                  background: "rgba(167, 139, 250, 0.15)",
                  border: "1px solid rgba(167, 139, 250, 0.3)",
                  color: "#c4b5fd",
                  borderRadius: "4px",
                  cursor: "pointer",
                  display: "inline-flex",
                  alignItems: "center",
                  justifyContent: "center",
                  width: "20px",
                  height: "20px",
                  padding: 0,
                }}
                title="Create New Channel"
              >
                <Plus size={12} />
              </button>
            )}
          </div>

          {channels.map((channel) => (
            <button
              key={channel.id}
              className={`channel-item ${
                activeChannel?.id === channel.id ? "active" : ""
              }`}
              onClick={() => setActiveChannel(channel)}
            >
              <span className="channel-icon" style={{ display: "inline-flex", alignItems: "center" }}>
                {getChannelIcon(channel.name || channel.id)}
              </span>
              <span className="channel-name">{channel.name}</span>
              {channel.message_count > 0 && (
                <span className="channel-count">{channel.message_count}</span>
              )}
            </button>
          ))}
        </div>

        <div className="members-section">
          <div className="section-title">
            <span>MEMBERS — {members.length}</span>
          </div>

          <div className="member-list">
            {members.map((member) => (
              <div className="member-item" key={member.name}>
                <div className="member-avatar">
                  {member.initials}
                  <span
                    className={`member-status ${
                      member.online ? "online" : "offline"
                    }`}
                  />
                </div>
                <div className="member-details">
                  <strong>{member.name}</strong>
                  <span>{member.role}</span>
                </div>
              </div>
            ))}
          </div>
        </div>

        <div className="sidebar-bottom">
          <div className="encryption-status">
            <Lock size={15} color="#a78bfa" />
            <div>
              <strong>Encrypted Group</strong>
              <small>Secure project communication</small>
            </div>
          </div>
        </div>
      </aside>

      {/* =========================
          MAIN CHAT
      ========================= */}
      <main className="chat-main">
        {/* Header */}
        <header className="chat-header">
          <div className="chat-header-left">
            <div className="channel-avatar">#</div>
            <div>
              <h1>{selectedProject ? (activeChannel?.name || "General") : "Team Chat"}</h1>
              <p>{selectedProject?.name || "No active project workspace"}</p>
            </div>
          </div>

          <div className="chat-header-right">
            {selectedProject && (
              <div className="online-users" style={{ display: "inline-flex", alignItems: "center", gap: "6px" }}>
                <span
                  className="status-dot"
                  style={{
                    backgroundColor: isRealtimeLive ? "#22c55e" : "#eab308",
                    boxShadow: isRealtimeLive ? "0 0 8px rgba(34, 197, 94, 0.7)" : "none",
                  }}
                />
                <span>{isRealtimeLive ? "Live Sync (Connected)" : "Connecting..."}</span>
              </div>
            )}
            <div className="encrypted-badge" style={{ display: "inline-flex", alignItems: "center", gap: "5px" }}>
              <Lock size={12} />
              <span>End-to-end encrypted</span>
            </div>
          </div>
        </header>

        {/* Security banner */}
        <div className="security-banner">
          <div className="security-icon" style={{ display: "flex", alignItems: "center", justifyContent: "center" }}>
            <ShieldCheck size={18} color="#a78bfa" />
          </div>
          <div>
            <strong>Messages are encrypted</strong>
            <p>Only members of this project group can access these conversations.</p>
          </div>
        </div>

        {/* Messages */}
        <section className="messages-container">
          {!selectedProject ? (
            <div style={{ textAlign: "center", padding: "64px 20px", color: "var(--text-secondary)" }}>
              <h3 style={{ margin: "0 0 8px", color: "var(--text-primary)", fontSize: "16px" }}>No project workspace yet</h3>
              <p style={{ margin: "0 0 20px", fontSize: "13px", color: "var(--text-muted)" }}>
                Join a class or create a project from your Dashboard to unlock team chat channels.
              </p>
              <button
                type="button"
                onClick={() => navigate("/dashboard")}
                className="primary-button"
                style={{ padding: "10px 18px", fontSize: "12.5px" }}
              >
                Go to Dashboard
              </button>
            </div>
          ) : (
            <>
              <div className="date-divider">
                <span />
                <p>TODAY</p>
                <span />
              </div>

              {messages.length > 0 ? (
                messages.map((message) => (
                  <MessageBubble key={message.id} message={message} />
                ))
              ) : (
                <div style={{ textAlign: "center", padding: "40px 20px", color: "var(--text-muted)", fontSize: "13px" }}>
                  No messages in #{activeChannel?.name || "general"} yet. Start the conversation below.
                </div>
              )}
            </>
          )}
        </section>

        {/* Input */}
        {selectedProject && activeChannel && (
          <ChatInput
            onSend={handleSendMessage}
            channelName={activeChannel?.slug || activeChannel?.name?.toLowerCase() || "general"}
          />
        )}

        <div className="chat-footer">
          ProjNaN secure project communication
        </div>
      </main>

      {/* Channel Creation Modal */}
      {showChannelModal && (
        <div
          style={{
            position: "fixed",
            top: 0,
            left: 0,
            right: 0,
            bottom: 0,
            background: "rgba(10, 10, 15, 0.75)",
            backdropFilter: "blur(4px)",
            display: "flex",
            alignItems: "center",
            justifyContent: "center",
            zIndex: 1000,
          }}
        >
          <div
            style={{
              background: "#161622",
              border: "1px solid rgba(167, 139, 250, 0.25)",
              borderRadius: "12px",
              padding: "24px",
              width: "100%",
              maxWidth: "400px",
              boxShadow: "0 20px 40px rgba(0,0,0,0.5)",
            }}
          >
            <h3 style={{ margin: "0 0 16px 0", color: "#f8fafc", fontSize: "16px", fontWeight: "600" }}>
              Create New Channel
            </h3>
            <form onSubmit={handleCreateChannel}>
              <div style={{ marginBottom: "16px" }}>
                <label style={{ display: "block", fontSize: "12px", color: "#94a3b8", marginBottom: "6px" }}>
                  Channel Name
                </label>
                <input
                  type="text"
                  placeholder="e.g. Frontend Architecture"
                  value={newChannelName}
                  onChange={(e) => setNewChannelName(e.target.value)}
                  required
                  autoFocus
                  style={{
                    width: "100%",
                    padding: "10px 12px",
                    background: "#0d0d15",
                    border: "1px solid #2d2d42",
                    borderRadius: "6px",
                    color: "#f8fafc",
                    fontSize: "14px",
                    outline: "none",
                  }}
                />
              </div>

              <div style={{ marginBottom: "20px" }}>
                <label style={{ display: "block", fontSize: "12px", color: "#94a3b8", marginBottom: "6px" }}>
                  Channel Tag
                </label>
                <div style={{ display: "flex", gap: "8px" }}>
                  {["#", "</>", "AI", "UI", "QA", "LOG", "OPS"].map((ic) => (
                    <button
                      type="button"
                      key={ic}
                      onClick={() => setNewChannelIcon(ic)}
                      style={{
                        minWidth: "38px",
                        height: "34px",
                        padding: "0 8px",
                        borderRadius: "6px",
                        border: newChannelIcon === ic ? "2px solid #a78bfa" : "1px solid #2d2d42",
                        background: newChannelIcon === ic ? "rgba(167, 139, 250, 0.2)" : "#0d0d15",
                        color: newChannelIcon === ic ? "#c4b5fd" : "#94a3b8",
                        cursor: "pointer",
                        fontFamily: "var(--font-mono)",
                        fontSize: "11px",
                        fontWeight: "700",
                        display: "flex",
                        alignItems: "center",
                        justifyContent: "center",
                      }}
                    >
                      {ic}
                    </button>
                  ))}
                </div>
              </div>

              <div style={{ display: "flex", justifyContent: "flex-end", gap: "10px" }}>
                <button
                  type="button"
                  onClick={() => setShowChannelModal(false)}
                  style={{
                    padding: "8px 14px",
                    background: "transparent",
                    border: "1px solid #2d2d42",
                    borderRadius: "6px",
                    color: "#94a3b8",
                    fontSize: "13px",
                    cursor: "pointer",
                  }}
                >
                  Cancel
                </button>
                <button
                  type="submit"
                  disabled={creatingChannel || !newChannelName.trim()}
                  style={{
                    padding: "8px 16px",
                    background: "#6366f1",
                    border: "none",
                    borderRadius: "6px",
                    color: "#ffffff",
                    fontSize: "13px",
                    fontWeight: "600",
                    cursor: creatingChannel ? "not-allowed" : "pointer",
                    opacity: creatingChannel || !newChannelName.trim() ? 0.6 : 1,
                  }}
                >
                  {creatingChannel ? "Creating..." : "Create Channel"}
                </button>
              </div>
            </form>
          </div>
        </div>
      )}
    </div>
  );
}

export default ChatWindow;