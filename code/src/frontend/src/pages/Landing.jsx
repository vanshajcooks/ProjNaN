import { useState, useEffect, useRef } from "react";
import { Link } from "react-router-dom";
import { motion, AnimatePresence, useMotionValue, useSpring, useTransform } from "framer-motion";
import gsap from "gsap";
import { ScrollTrigger } from "gsap/ScrollTrigger";
import {
  ArrowRight,
  GitCommit,
  GitPullRequest,
  CheckCircle2,
  Code2,
  ShieldCheck,
  Terminal,
  Users,
  CheckSquare,
  Bug,
  Wrench,
  Zap,
  Flame,
  MousePointerClick,
  AlertTriangle,
} from "lucide-react";
import Navbar from "../components/navbar";

gsap.registerPlugin(ScrollTrigger);

// Lightweight Interactive Canvas Particle Background
function InteractiveParticleCanvas() {
  const canvasRef = useRef(null);

  useEffect(() => {
    const canvas = canvasRef.current;
    if (!canvas) return;
    const ctx = canvas.getContext("2d");
    let animationFrameId;

    let width = (canvas.width = canvas.offsetWidth);
    let height = (canvas.height = canvas.offsetHeight);

    const handleResize = () => {
      if (!canvas) return;
      width = canvas.width = canvas.offsetWidth;
      height = canvas.height = canvas.offsetHeight;
    };
    window.addEventListener("resize", handleResize);

    const mouse = { x: -1000, y: -1000 };
    const handleMouseMove = (e) => {
      const rect = canvas.getBoundingClientRect();
      mouse.x = e.clientX - rect.left;
      mouse.y = e.clientY - rect.top;
    };
    window.addEventListener("mousemove", handleMouseMove);

    // Particle nodes
    const particleCount = Math.min(50, Math.floor((width * height) / 18000));
    const particles = [];
    const colors = ["#3b82f6", "#10b981", "#f59e0b", "#f43f5e", "#a855f7"];

    for (let i = 0; i < particleCount; i++) {
      particles.push({
        x: Math.random() * width,
        y: Math.random() * height,
        vx: (Math.random() - 0.5) * 0.4,
        vy: (Math.random() - 0.5) * 0.4,
        radius: Math.random() * 1.8 + 1,
        color: colors[Math.floor(Math.random() * colors.length)],
        baseAlpha: Math.random() * 0.35 + 0.2,
      });
    }

    const render = () => {
      ctx.clearRect(0, 0, width, height);

      // Connect nodes
      for (let i = 0; i < particles.length; i++) {
        for (let j = i + 1; j < particles.length; j++) {
          const dx = particles[i].x - particles[j].x;
          const dy = particles[i].y - particles[j].y;
          const dist = Math.sqrt(dx * dx + dy * dy);
          if (dist < 110) {
            ctx.beginPath();
            ctx.moveTo(particles[i].x, particles[i].y);
            ctx.lineTo(particles[j].x, particles[j].y);
            ctx.strokeStyle = `rgba(148, 163, 184, ${(1 - dist / 110) * 0.12})`;
            ctx.lineWidth = 0.7;
            ctx.stroke();
          }
        }
      }

      // Draw and update particles
      particles.forEach((p) => {
        p.x += p.vx;
        p.y += p.vy;

        if (p.x < 0) p.x = width;
        if (p.x > width) p.x = 0;
        if (p.y < 0) p.y = height;
        if (p.y > height) p.y = 0;

        // Interaction with mouse
        const mdx = mouse.x - p.x;
        const mdy = mouse.y - p.y;
        const mdist = Math.sqrt(mdx * mdx + mdy * mdy);
        let alpha = p.baseAlpha;
        if (mdist < 140) {
          alpha = Math.min(1, p.baseAlpha + (1 - mdist / 140) * 0.6);
        }

        ctx.beginPath();
        ctx.arc(p.x, p.y, p.radius, 0, Math.PI * 2);
        ctx.fillStyle = p.color;
        ctx.globalAlpha = alpha;
        ctx.fill();
        ctx.globalAlpha = 1;
      });

      animationFrameId = requestAnimationFrame(render);
    };

    render();

    return () => {
      window.removeEventListener("resize", handleResize);
      window.removeEventListener("mousemove", handleMouseMove);
      cancelAnimationFrame(animationFrameId);
    };
  }, []);

  return (
    <canvas
      ref={canvasRef}
      className="interactive-particle-canvas"
      aria-hidden="true"
    />
  );
}

// 3D Tilt Developer Ticket Component using Framer Motion Spring
function TiltDeveloperTicket() {
  const x = useMotionValue(0);
  const y = useMotionValue(0);

  const mouseXSpring = useSpring(x, { stiffness: 220, damping: 20 });
  const mouseYSpring = useSpring(y, { stiffness: 220, damping: 20 });

  const rotateX = useTransform(mouseYSpring, [-0.5, 0.5], ["14deg", "-14deg"]);
  const rotateY = useTransform(mouseXSpring, [-0.5, 0.5], ["-14deg", "14deg"]);

  const handleMouseMove = (e) => {
    const rect = e.currentTarget.getBoundingClientRect();
    const width = rect.width;
    const height = rect.height;
    const mouseX = e.clientX - rect.left;
    const mouseY = e.clientY - rect.top;
    x.set(mouseX / width - 0.5);
    y.set(mouseY / height - 0.5);
  };

  const handleMouseLeave = () => {
    x.set(0);
    y.set(0);
  };

  return (
    <motion.div
      className="spotlight-ticket"
      style={{
        rotateX,
        rotateY,
        transformStyle: "preserve-3d",
      }}
      onMouseMove={handleMouseMove}
      onMouseLeave={handleMouseLeave}
      whileHover={{ scale: 1.02 }}
      transition={{ duration: 0.2 }}
    >
      <div className="profile-ticket-header" style={{ transform: "translateZ(30px)" }}>
        <div className="ticket-avatar">AT</div>
        <div>
          <h4 className="ticket-name">Alex Thorne</h4>
          <span className="mono-tag" style={{ color: "var(--text-secondary)" }}>
            Full-Stack • UCS 503
          </span>
        </div>
        <span className="status-live">● ACTIVE</span>
      </div>

      <div className="ticket-stats-grid" style={{ transform: "translateZ(20px)" }}>
        <div className="t-stat">
          <strong id="card-xp-counter">2,450</strong>
          <span>XP SCORE</span>
        </div>
        <div className="t-stat">
          <strong>1,820</strong>
          <span>CONTRIB PTS</span>
        </div>
        <div className="t-stat">
          <strong>8</strong>
          <span>PROJECTS</span>
        </div>
      </div>

      <div className="ticket-badges-list" style={{ transform: "translateZ(25px)" }}>
        <motion.div className="badge-tag" whileHover={{ y: -3 }}>
          <Bug size={13} color="#f43f5e" />
          <span>Bug Hunter</span>
        </motion.div>
        <motion.div className="badge-tag" whileHover={{ y: -3 }}>
          <Wrench size={13} color="#3b82f6" />
          <span>Builder</span>
        </motion.div>
        <motion.div className="badge-tag" whileHover={{ y: -3 }}>
          <Users size={13} color="#10b981" />
          <span>Team Player</span>
        </motion.div>
      </div>
    </motion.div>
  );
}

// Glowing Interactive Contribution Matrix (Hover to inspect commits & release XP)
function GlowingContributionMatrix() {
  const [activeFilter, setActiveFilter] = useState("xp");
  const [hoveredCommit, setHoveredCommit] = useState(null);

  const squadMembers = [
    {
      name: "Alex Thorne",
      handle: "@alex.dev",
      role: "Full-Stack Architect",
      color: "var(--pillar-cobalt)",
      glowClass: "glow-cobalt",
      level: "LVL 42",
      totalXp: "2,840 XP",
      commitsCount: 28,
      bars: [
        { day: "Mon", height: "65%", commits: 6, xp: "+420 XP", desc: "Auth PKCE + JWT Session Tokens", sha: "8f2a1b" },
        { day: "Tue", height: "85%", commits: 9, xp: "+580 XP", desc: "Vector DB RPC Integration", sha: "3c9d4e" },
        { day: "Wed", height: "50%", commits: 4, xp: "+320 XP", desc: "Websocket Reconnect State", sha: "5e1f7a" },
        { day: "Thu", height: "92%", commits: 11, xp: "+740 XP", desc: "Merged Distributed Consensus PR", sha: "7f8b92" },
        { day: "Fri", height: "70%", commits: 7, xp: "+480 XP", desc: "CI Evidence Validation Tests", sha: "1a4b8c" },
        { day: "Sat", height: "35%", commits: 3, xp: "+210 XP", desc: "Async Telemetry Queue Worker", sha: "9d3e5f" },
        { day: "Sun", height: "20%", commits: 1, xp: "+90 XP", desc: "README & API Documentation", sha: "2b6c0d" },
      ],
    },
    {
      name: "Priya Sharma",
      handle: "@priya.eng",
      role: "Systems & Drone OS",
      color: "var(--pillar-emerald)",
      glowClass: "glow-emerald",
      level: "LVL 39",
      totalXp: "2,420 XP",
      commitsCount: 24,
      bars: [
        { day: "Mon", height: "40%", commits: 3, xp: "+260 XP", desc: "Rust Embedded Flight Stack", sha: "4a8b1c" },
        { day: "Tue", height: "75%", commits: 8, xp: "+540 XP", desc: "Telemetry Sensor Buffer Fix", sha: "6c2d9e" },
        { day: "Wed", height: "88%", commits: 10, xp: "+690 XP", desc: "Zero-Knowledge Proof Audit", sha: "1f5e7a" },
        { day: "Thu", height: "60%", commits: 5, xp: "+380 XP", desc: "Obstacle Avoidance Heuristics", sha: "8b3c2d" },
        { day: "Fri", height: "72%", commits: 7, xp: "+460 XP", desc: "Wasm Compiler Optimization", sha: "3e9f4a" },
        { day: "Sat", height: "15%", commits: 1, xp: "+90 XP", desc: "Sprint Signoff Review", sha: "7c1b5e" },
        { day: "Sun", height: "0%", commits: 0, xp: "0 XP", desc: "Rest Day", sha: "---" },
      ],
    },
    {
      name: "Rahul Nair",
      handle: "@rahul.ai",
      role: "Infrastructure & Data",
      color: "var(--pillar-amber)",
      glowClass: "glow-amber",
      level: "LVL 45",
      totalXp: "2,680 XP",
      commitsCount: 26,
      bars: [
        { day: "Mon", height: "80%", commits: 8, xp: "+560 XP", desc: "PostgreSQL Migration & Sharding", sha: "2d4e6f" },
        { day: "Tue", height: "45%", commits: 4, xp: "+310 XP", desc: "Kafka Consumer Telemetry Group", sha: "7b1c3a" },
        { day: "Wed", height: "90%", commits: 11, xp: "+780 XP", desc: "Redis Cache Multi-Region Sync", sha: "5f8a2c" },
        { day: "Thu", height: "65%", commits: 6, xp: "+440 XP", desc: "Docker Compose Cluster Setup", sha: "9e3b7d" },
        { day: "Fri", height: "55%", commits: 5, xp: "+390 XP", desc: "Prometheus & Grafana Exporters", sha: "1c6f4a" },
        { day: "Sat", height: "30%", commits: 2, xp: "+200 XP", desc: "Rate Limiter Redis Token Bucket", sha: "4b8e2f" },
        { day: "Sun", height: "0%", commits: 0, xp: "0 XP", desc: "Rest Day", sha: "---" },
      ],
    },
    {
      name: "Inactive Teammate (Detected)",
      handle: "@freerider.ghost",
      role: "Zero Contribution Passenger",
      color: "#f43f5e",
      glowClass: "glow-pink",
      level: "LVL 01",
      totalXp: "0 XP",
      commitsCount: 0,
      bars: [
        { day: "Mon", height: "0%", commits: 0, xp: "0 XP", desc: "No commits recorded", sha: "---" },
        { day: "Tue", height: "0%", commits: 0, xp: "0 XP", desc: "No commits recorded", sha: "---" },
        { day: "Wed", height: "0%", commits: 0, xp: "0 XP", desc: "No commits recorded", sha: "---" },
        { day: "Thu", height: "0%", commits: 0, xp: "0 XP", desc: "No commits recorded", sha: "---" },
        { day: "Fri", height: "0%", commits: 0, xp: "0 XP", desc: "No commits recorded", sha: "---" },
        { day: "Sat", height: "0%", commits: 0, xp: "0 XP", desc: "No commits recorded", sha: "---" },
        { day: "Sun", height: "0%", commits: 0, xp: "0 XP", desc: "No commits recorded", sha: "---" },
      ],
    },
  ];

  return (
    <div className="glowing-contribution-board">
      <div className="board-top-controls">
        <div className="board-title-group">
          <span className="editorial-eyebrow">Sprint telemetry</span>
          <h3 className="board-heading">Sprint contribution matrix</h3>
          <p className="board-sub">
            Hover over any daily activity bar to inspect cryptographically verified commits, diff sizes, and released XP.
          </p>
        </div>

        <div className="board-filters">
          <button
            className={`filter-pill ${activeFilter === "xp" ? "active" : ""}`}
            onClick={() => setActiveFilter("xp")}
          >
            XP Progression
          </button>
          <button
            className={`filter-pill ${activeFilter === "commits" ? "active" : ""}`}
            onClick={() => setActiveFilter("commits")}
          >
            Commit Density
          </button>
          <button
            className={`filter-pill ${activeFilter === "audits" ? "active" : ""}`}
            onClick={() => setActiveFilter("audits")}
          >
            Audit Passes
          </button>
        </div>
      </div>

      {/* Hover Info Tooltip Bar */}
      <div className="board-hud-bar">
        {hoveredCommit ? (
          <div className="hud-content active-hud">
            <span className="hud-tag">{hoveredCommit.member}: {hoveredCommit.day}</span>
            <span className="hud-sha">commit {hoveredCommit.sha}</span>
            <span className="hud-desc">{hoveredCommit.desc}</span>
            <span className="hud-xp">{hoveredCommit.xp} ({hoveredCommit.commits} commits)</span>
          </div>
        ) : (
          <div className="hud-content">
            <span className="hud-idle">
              <MousePointerClick size={14} className="inline-icon" style={{ verticalAlign: "-2px", marginRight: "6px" }} />
              Hover over any contribution bar below to inspect cryptographic git proof
            </span>
          </div>
        )}
      </div>

      {/* 4 Teammates Tracks */}
      <div className="squad-tracks-grid">
        {squadMembers.map((member, mIdx) => (
          <div key={mIdx} className={`teammate-track-card ${member.commitsCount === 0 ? "inactive-passenger" : ""}`}>
            <div className="track-member-header">
              <div className="member-avatar" style={{ borderColor: member.color, color: member.color }}>
                {member.name.substring(0, 2).toUpperCase()}
              </div>
              <div className="member-meta">
                <strong>{member.name}</strong>
                <span className="member-role">{member.role}</span>
              </div>
              <div className="member-stats-right">
                <span className="member-lvl" style={{ color: member.color, fontFamily: "var(--font-mono)", fontSize: "11px", fontWeight: "600" }}>{member.level}</span>
                <span className="member-xp">{member.totalXp}</span>
              </div>
            </div>

            {/* The 7 Day Activity Bars that GLOW ON HOVER */}
            <div className="day-bars-row">
              {member.bars.map((b, dIdx) => (
                <div
                  key={dIdx}
                  className="bar-slot"
                  onMouseEnter={() =>
                    setHoveredCommit({
                      member: member.name,
                      day: b.day,
                      sha: b.sha,
                      desc: b.desc,
                      xp: b.xp,
                      commits: b.commits,
                    })
                  }
                  onMouseLeave={() => setHoveredCommit(null)}
                >
                  <div className="bar-pillar-track">
                    <div
                      className={`bar-fill-pillar ${member.glowClass}`}
                      style={{
                        height: b.height,
                        backgroundColor: member.color,
                      }}
                    />
                  </div>
                  <span className="bar-day-label">{b.day}</span>
                </div>
              ))}
            </div>

            <div className="track-footer-status">
              {member.commitsCount > 0 ? (
                <span>● {member.commitsCount} verified commits • 0 free-riding detected</span>
              ) : (
                <span style={{ color: "#f87171", display: "inline-flex", alignItems: "center", gap: "6px" }}>
                  <AlertTriangle size={13} color="#f87171" /> Zero commits recorded • Auto-penalized by audit engine
                </span>
              )}
            </div>
          </div>
        ))}
      </div>
    </div>
  );
}

function Landing() {
  const [activeAccordion, setActiveAccordion] = useState(0);

  const heroRef = useRef(null);
  const xpCounterRef = useRef(null);
  const commitsCounterRef = useRef(null);
  const streamSectionRef = useRef(null);
  const reputationSectionRef = useRef(null);

  // GSAP Animations with ScrollTrigger
  useEffect(() => {
    const ctx = gsap.context(() => {
      // 1. Hero XP Dynamic Counter Tween
      const xpObj = { val: 0 };
      gsap.to(xpObj, {
        val: 2450,
        duration: 2.2,
        ease: "power2.out",
        onUpdate: () => {
          if (xpCounterRef.current) {
            xpCounterRef.current.innerText = `${Math.floor(xpObj.val).toLocaleString()} XP`;
          }
        },
      });

      // 2. Section: Scrubbed Stream Ribbons & Packet Counter
      const commitObj = { val: 0 };
      ScrollTrigger.create({
        trigger: streamSectionRef.current,
        start: "top 75%",
        onEnter: () => {
          gsap.to(commitObj, {
            val: 148,
            duration: 1.8,
            ease: "power2.out",
            onUpdate: () => {
              if (commitsCounterRef.current) {
                commitsCounterRef.current.innerText = `${Math.floor(commitObj.val)} commits & pull requests`;
              }
            },
          });
        },
      });

      // Scrubbed ribbon heights and glow
      gsap.from(".ribbon-flow", {
        scaleY: 0.2,
        transformOrigin: "top center",
        opacity: 0.3,
        stagger: 0.12,
        ease: "power1.out",
        scrollTrigger: {
          trigger: streamSectionRef.current,
          start: "top 70%",
          end: "top 35%",
          scrub: 1.2,
        },
      });

      // 3. Reputation Stat Parallax
      gsap.from(".pink-stat-display", {
        scale: 0.88,
        opacity: 0.4,
        y: 40,
        ease: "none",
        scrollTrigger: {
          trigger: reputationSectionRef.current,
          start: "top 85%",
          end: "top 30%",
          scrub: 1.5,
        },
      });
    }, heroRef);

    return () => ctx.revert();
  }, []);

  const questsList = [
    {
      code: "QUEST #101",
      title: "Automated evidence verification",
      xp: "+420 XP",
      desc: "Connect your repo and verify your first pull request with deterministic commit hash matching.",
      status: "Available now",
    },
    {
      code: "QUEST #102",
      title: "Distributed consensus sprint",
      xp: "+780 XP",
      desc: "Implement multi-node raft replication with at least 12 passing integration test suites.",
      status: "In progress",
    },
    {
      code: "QUEST #103",
      title: "Zero-knowledge auth flow",
      xp: "+650 XP",
      desc: "Build token generation and PKCE authentication without third-party centralized trackers.",
      status: "Unlocked at LVL 40",
    },
  ];

  const architectureItems = [
    {
      title: "Deterministic reputation ledger",
      subtitle: "Lot-by-lot commit accounting, not a running average.",
      description:
        "Every commit hash, pull request, and code review rolled into one transparent developer XP score that employers and professors can independently verify. Eliminates free-riders completely.",
      icon: <ShieldCheck size={20} />,
    },
    {
      title: "Optimistic sprint Kanban",
      subtitle: "Instant responsiveness with transactional sync.",
      description:
        "Drag-and-drop task boards synced across all team members in real time. Local updates execute with zero latency and automatic reconciliation against the central workspace.",
      icon: <CheckSquare size={20} />,
    },
    {
      title: "GitHub telemetry ingestion",
      subtitle: "Direct git author verification from real repositories.",
      description:
        "Ingests push events, merged branches, line deltas, and pull request reviews automatically. No spreadsheets or manual self-reporting required.",
      icon: <GitCommit size={20} />,
    },
    {
      title: "Synergy squad matching",
      subtitle: "Skill-balanced team formation for coursework.",
      description:
        "Connect with motivated classmates matching your target tech stack (React, Node, PyTorch, Go) with transparent past contribution track records.",
      icon: <Users size={20} />,
    },
    {
      title: "Automated evidence auditing",
      subtitle: "Heuristic and rule-based completion checks.",
      description:
        "Tasks require commit SHA or PR evidence. ProjNaN's automated verification validates author identity, timestamp alignment, and diff magnitude before releasing XP.",
      icon: <Terminal size={20} />,
    },
    {
      title: "Gamified developer arena",
      subtitle: "Sprint challenges, streaks, and proof-of-work badges.",
      description:
        "Turn late-night engineering sprints into verifiable career badges: Bug Hunter, Full-Stack Builder, and Team Lead. Live class leaderboards highlight true builders.",
      icon: <Zap size={20} />,
    },
  ];

  return (
    <div className="landing-page" ref={heroRef}>
      {/* Top Announcement */}
      <div className="announcement-banner">
        <span className="announcement-badge">Release</span>
        <span className="announcement-text">
          Deterministic Git Telemetry Engine 2.0 is live for university engineering teams
        </span>
        <a href="#matrix" className="announcement-link">
          Inspect Activity Matrix <ArrowRight size={12} className="inline-arrow" />
        </a>
      </div>

      <Navbar />

      <main>
        {/* ========================================================
            HERO: CLEAN REPUTATION HUD + INTERACTIVE PARTICLES
            ======================================================== */}
        <section className="hero-matrix-section">
          <InteractiveParticleCanvas />

          <div className="hero-matrix-content">
            {/* Clean Eyebrow Badge */}
            <div className="hero-eyebrow">
              <span className="status-dot green" />
              <span>Telemetry Engine v2.0</span>
              <span className="eyebrow-divider">•</span>
              <span>University Capstone Ready</span>
            </div>

            {/* Natural Case Modern Geist Headline */}
            <h1 className="hero-headline">
              Engineering reputation, verified by your{" "}
              <span className="gradient-text">actual git commits.</span>
            </h1>

            {/* Senior Designer Metric HUD */}
            <div className="hero-metric-hud">
              <div className="hud-metric-segment">
                <span className="hud-metric-label">Squad Role</span>
                <span className="hud-metric-val">Staff Architect</span>
              </div>
              <div className="hud-metric-divider" />
              <div className="hud-metric-segment">
                <span className="hud-metric-label">Verified Telemetry</span>
                <span className="hud-metric-val" ref={xpCounterRef}>
                  2,450 XP
                </span>
              </div>
              <div className="hud-metric-divider" />
              <div className="hud-metric-segment">
                <span className="hud-metric-label">Sprint Rhythm</span>
                <span className="hud-metric-val">
                  <Flame size={14} color="#f59e0b" style={{ display: "inline", verticalAlign: "-2px", marginRight: "4px" }} />
                  14-day streak (3.5x)
                </span>
              </div>
            </div>

            <p className="hero-matrix-copy">
              Track real commits, audit pull requests, and turn late-night teamwork
              into verifiable reputation. No self-reported timesheets, zero free-riders.
            </p>

            <div className="hero-matrix-actions">
              <Link to="/register" className="matrix-btn-primary">
                <span>Start Building Squad</span>
                <ArrowRight size={16} />
              </Link>
              <Link to="/login" className="matrix-btn-secondary">
                <span>Explore Sprints</span>
              </Link>
            </div>

            <div className="hero-trust-bar">
              <span className="hero-trust-item">
                <CheckCircle2 size={14} color="#10b981" />
                <span>Cryptographic git SHAs</span>
              </span>
              <span className="hero-trust-item">
                <ShieldCheck size={14} color="#3b82f6" />
                <span>Automated diff verification</span>
              </span>
              <span className="hero-trust-item">
                <Users size={14} color="#f43f5e" />
                <span>Zero free-riders guaranteed</span>
              </span>
            </div>
          </div>
        </section>

        {/* ========================================================
            SECTION: GLOWING CONTRIBUTION MATRIX (BARS GLOW ON HOVER)
            ======================================================== */}
        <section className="contribution-matrix-section" id="matrix">
          <GlowingContributionMatrix />
        </section>

        {/* ========================================================
            SECTION: GAMIFIED DEVELOPER QUESTS & ARENA
            ======================================================== */}
        <section className="gamified-arena-section" id="quests">
          <div className="section-container">
            <span className="editorial-eyebrow">Sprint Arena Quests</span>
            <h2 className="editorial-huge-title">Turn late-night engineering into verifiable career XP.</h2>
            <p className="editorial-paragraph">
              Sprint milestones transform into gamified developer quests with transparent XP yields,
              peer review attestations, and proof-of-work badges.
            </p>

            <div className="quests-grid">
              {questsList.map((q, idx) => (
                <div key={idx} className="quest-card">
                  <div>
                    <div className="quest-top-row">
                      <span className="quest-code">{q.code}</span>
                      <span className="quest-xp-badge">{q.xp}</span>
                    </div>
                    <h3 className="quest-title">{q.title}</h3>
                    <p className="quest-desc">{q.desc}</p>
                  </div>
                  <div className="quest-footer">
                    <span className="quest-status">● {q.status}</span>
                    <span style={{ color: "var(--text-muted)" }}>Sprint #4</span>
                  </div>
                </div>
              ))}
            </div>
          </div>
        </section>

        {/* ========================================================
            SECTION: THE CONTRIBUTION PIPELINE
            ======================================================== */}
        <section className="stream-section" id="pipeline" ref={streamSectionRef}>
          <div className="section-container">
            <div className="stream-header-block">
              <span className="editorial-eyebrow">Contribution Pipeline</span>
              <h2 className="editorial-huge-title">Four streams, zero manual bookkeeping.</h2>
              <p className="editorial-paragraph">
                Every commit arrives via repository webhooks. Four telemetry buckets take their cut
                automatically before anyone has to fill out a spreadsheet.
              </p>
            </div>

            {/* River / Stream visual flow */}
            <div className="stream-visual-wrapper">
              <div className="stream-top-bar">
                <span className="mono-tag" style={{ color: "var(--text-secondary)" }}>THIS SPRINT INGESTION</span>
                <span className="stream-total" ref={commitsCounterRef}>
                  148 commits & pull requests
                </span>
              </div>

              {/* 4 Colored Stream Ribbons */}
              <div className="stream-ribbons">
                <div className="ribbon ribbon-amber">
                  <div className="ribbon-flow"></div>
                  <div className="ribbon-card">
                    <span className="indicator dot-amber"></span>
                    <strong>Architecture & Specs</strong>
                    <span>32 issues triaged</span>
                  </div>
                </div>
                <div className="ribbon ribbon-emerald">
                  <div className="ribbon-flow"></div>
                  <div className="ribbon-card">
                    <span className="indicator dot-emerald"></span>
                    <strong>Feature Commits</strong>
                    <span>64 tasks completed</span>
                  </div>
                </div>
                <div className="ribbon ribbon-cobalt">
                  <div className="ribbon-flow"></div>
                  <div className="ribbon-card">
                    <span className="indicator dot-cobalt"></span>
                    <strong>Peer Code Reviews</strong>
                    <span>28 PRs approved</span>
                  </div>
                </div>
                <div className="ribbon ribbon-pink">
                  <div className="ribbon-flow"></div>
                  <div className="ribbon-card">
                    <span className="indicator dot-pink"></span>
                    <strong>Verified Reputation</strong>
                    <span>+2,450 XP awarded</span>
                  </div>
                </div>
              </div>

              {/* Bottom Stream Footers */}
              <div className="stream-footers">
                <div>
                  <span style={{ color: "var(--pillar-amber)" }}>●</span>
                  <strong>32 Specs</strong>
                  <small>Fixed scope</small>
                </div>
                <div>
                  <span style={{ color: "var(--pillar-emerald)" }}>●</span>
                  <strong>64 Tasks</strong>
                  <small>Production ready</small>
                </div>
                <div>
                  <span style={{ color: "var(--pillar-cobalt)" }}>●</span>
                  <strong>28 Reviews</strong>
                  <small>Peer attested</small>
                </div>
                <div>
                  <span style={{ color: "var(--pillar-pink)" }}>●</span>
                  <strong>2,450 XP</strong>
                  <small>Proven accrual</small>
                </div>
              </div>
            </div>
          </div>
        </section>

        {/* ========================================================
            SECTION: GUILT-FREE REPUTATION (DARK OBSIDIAN VAULT)
            ======================================================== */}
        <section className="pink-reputation-section" id="accountability" ref={reputationSectionRef}>
          <div className="section-container">
            <span className="editorial-eyebrow" style={{ color: "var(--pillar-pink)" }}>
              Developer Accountability
            </span>
            <h2 className="pink-huge-title">Guilt-free developer reputation.</h2>
            <div className="pink-stat-display">100% Proven.</div>

            <p className="pink-copy">
              The pull request is merged. The CI checks passed. The instructor feedback is recorded.
              This is what you earned, and it is entirely yours. ProjNaN calculates credit deterministically
              from your actual git commits, so your portfolio is never passed off as guesswork.
            </p>

            <div className="pink-badges-row">
              <motion.div className="pink-pill" whileHover={{ scale: 1.05 }}>
                <Code2 size={16} color="var(--pillar-pink)" />
                <span>Zero free-riders</span>
              </motion.div>
              <motion.div className="pink-pill" whileHover={{ scale: 1.05 }}>
                <GitPullRequest size={16} color="var(--pillar-emerald)" />
                <span>Deterministic commit audits</span>
              </motion.div>
              <motion.div className="pink-pill" whileHover={{ scale: 1.05 }}>
                <CheckCircle2 size={16} color="var(--pillar-cobalt)" />
                <span>Peer-attested proof</span>
              </motion.div>
            </div>
          </div>
        </section>

        {/* ========================================================
            SECTION: CAPSTONE SQUAD STORIES (BENTO GRID)
            ======================================================== */}
        <section className="bento-section">
          <div className="section-container">
            <span className="editorial-eyebrow">Capstone Squad Stories</span>
            <h2 className="editorial-huge-title">Trusted by universities and student builders.</h2>

            <div className="bento-grid">
              {/* Card 1: Cobalt Quote */}
              <div className="bento-card bento-cobalt">
                <h3>
                  “Knowing the exact contribution share of every team member before grading
                  completely eliminated group project disputes.”
                </h3>
                <div className="bento-author">
                  <div>
                    <strong>Prof. Anita Sharma</strong>
                    <span>Senior Capstone Director • UCS Dept.</span>
                  </div>
                  <span className="mono-tag" style={{ color: "#93c5fd" }}>VERIFIED FACULTY</span>
                </div>
              </div>

              {/* Card 2: Sprint Highlight */}
              <div className="bento-card bento-video">
                <div>
                  <div className="mono-tag" style={{ color: "var(--pillar-emerald)", marginBottom: "12px" }}>
                    SPRINT SPOTLIGHT
                  </div>
                  <h4 style={{ fontFamily: "var(--font-display)", fontSize: "20px", margin: "0 0 8px 0" }}>
                    Autonomous Drone Navigation
                  </h4>
                  <p style={{ fontSize: "13px", color: "#94a3b8", lineHeight: "1.5" }}>
                    Rust + WebAssembly embedded flight stack. 14 pull requests audited and merged with zero latency.
                  </p>
                </div>
                <div style={{ display: "flex", gap: "8px", marginTop: "20px" }}>
                  <span className="badge-tag">RUST</span>
                  <span className="badge-tag">WASM</span>
                  <span className="badge-tag" style={{ color: "var(--pillar-emerald)" }}>+2,840 XP</span>
                </div>
              </div>

              {/* Card 3: Pink Badge Card */}
              <div className="bento-card bento-pink">
                <div>
                  <div className="mono-tag" style={{ color: "#fbcfe8", marginBottom: "8px" }}>AUDIT PROOF</div>
                  <h4 style={{ fontFamily: "var(--font-display)", fontSize: "22px", margin: 0 }}>
                    100% Cryptographic Provenance
                  </h4>
                </div>
                <p style={{ fontSize: "13px", color: "#fce7f3", margin: "14px 0 0" }}>
                  Every line count, test run, and review signoff backed by git commit SHAs.
                </p>
              </div>

              {/* Card 4: Purple Quote */}
              <div className="bento-card bento-purple">
                <p style={{ fontStyle: "italic", fontSize: "15px", lineHeight: "1.6", margin: 0 }}>
                  “No more arguing over who wrote the backend. ProjNaN audited our PRs and gave everyone transparent credit.”
                </p>
                <div className="bento-author" style={{ marginTop: "24px" }}>
                  <div>
                    <strong>Devika Patel</strong>
                    <span>Team Lead • Distributed DB Project</span>
                  </div>
                  <span className="mono-tag" style={{ color: "#c4b5fd" }}>STUDENT LEADER</span>
                </div>
              </div>
            </div>
          </div>
        </section>

        {/* ========================================================
            SECTION: SIX THINGS, DONE PROPERLY (SPRING ACCORDION)
            ======================================================== */}
        <section className="editorial-section" id="architecture">
          <div className="section-container">
            <span className="editorial-eyebrow">Core Architecture</span>
            <h2 className="editorial-huge-title">Six systems, engineered for transparent collaboration.</h2>

            <div className="architecture-list">
              {architectureItems.map((item, index) => {
                const isActive = activeAccordion === index;
                return (
                  <motion.div
                    key={index}
                    layout
                    className={`arch-card ${isActive ? "active-blue" : ""}`}
                    onClick={() => setActiveAccordion(isActive ? -1 : index)}
                    role="button"
                    tabIndex={0}
                    transition={{ type: "spring", stiffness: 350, damping: 30 }}
                  >
                    <div className="arch-card-header">
                      <div className="arch-card-left">
                        <span className="arch-bullet">●</span>
                        <h3 className="arch-title">{item.title}</h3>
                      </div>
                      <motion.div
                        className="arch-arrow"
                        animate={{ rotate: isActive ? 90 : 0 }}
                        transition={{ duration: 0.2 }}
                      >
                        <ArrowRight size={20} />
                      </motion.div>
                    </div>

                    <AnimatePresence>
                      {isActive && (
                        <motion.div
                          initial={{ opacity: 0, height: 0 }}
                          animate={{ opacity: 1, height: "auto" }}
                          exit={{ opacity: 0, height: 0 }}
                          transition={{ duration: 0.25, ease: "easeOut" }}
                        >
                          <p className="arch-description">{item.description}</p>
                        </motion.div>
                      )}
                    </AnimatePresence>
                  </motion.div>
                );
              })}
            </div>
          </div>
        </section>

        {/* ========================================================
            SECTION: DEVELOPER SPOTLIGHT (3D INTERACTIVE TILT TICKET)
            ======================================================== */}
        <section className="editorial-section spotlight-section">
          <div className="section-container">
            <div className="spotlight-card">
              <div className="spotlight-content">
                <span className="editorial-eyebrow">Verified Credentials</span>
                <h2 className="editorial-huge-title" style={{ fontSize: "clamp(32px, 4vw, 54px)" }}>
                  Your code. Your reputation.
                </h2>
                <p className="editorial-paragraph">
                  Step into the developer ecosystem built for university capstones and ambitious software builders.
                  Pitch projects, form squads, push code, and claim credit that carries into your career.
                </p>

                <div className="spotlight-actions">
                  <Link to="/register" className="matrix-btn-primary">
                    <span>Create Developer Profile</span>
                    <ArrowRight size={16} />
                  </Link>
                  <Link to="/login" className="matrix-btn-secondary">
                    <span>Sign In</span>
                  </Link>
                </div>
              </div>

              {/* Developer Ticket Profile Preview with Framer Motion 3D Tilt */}
              <TiltDeveloperTicket />
            </div>
          </div>
        </section>
      </main>

      {/* ========================================================
          EDITORIAL FOOTER
          ======================================================== */}
      <footer className="editorial-footer">
        <div className="footer-top">
          <div className="footer-brand">
            <span className="navbar-logo">
              PROJ<span>NaN.</span>
            </span>
            <p>Collaborative developer platform for verifiable engineering reputation.</p>
          </div>
          <div className="footer-links">
            <div>
              <span className="mono-tag">PLATFORM</span>
              <a href="#matrix">Activity Matrix</a>
              <a href="#quests">Sprint Quests</a>
              <a href="#pipeline">Contribution Pipeline</a>
              <a href="#accountability">Developer Trust</a>
              <a href="#architecture">Architecture</a>
            </div>
            <div>
              <span className="mono-tag">PORTAL</span>
              <Link to="/login">Sign In</Link>
              <Link to="/register">Register Squad</Link>
              <Link to="/dashboard">Workspace</Link>
            </div>
          </div>
        </div>
        <div className="footer-bottom">
          <span className="mono-tag">© 2026 PROJNAN. ALL RIGHTS RESERVED.</span>
          <span className="mono-tag">BUILT FOR CAPSTONES & ENGINEERING LABS</span>
        </div>
      </footer>
    </div>
  );
}

export default Landing;
