import { Check, X, ArrowRight, Sparkles } from "lucide-react";

function Taskcard({ task, onStatusChange, onSubmitEvidence, onConfirmVerification, isTeacher = false }) {
  const getPriorityColor = (priority) => {
    switch (priority) {
      case "urgent":
        return "#ef4444";
      case "high":
        return "#f97316";
      case "medium":
        return "#eab308";
      default:
        return "#6b7280";
    }
  };

  const getStatusBadge = (status) => {
    switch (status) {
      case "Completed":
        return { bg: "var(--pillar-emerald-bg)", border: "var(--pillar-emerald-border)", text: "var(--pillar-emerald-dark)" };
      case "Verification Pending":
        return { bg: "var(--pillar-amber-bg)", border: "var(--pillar-amber-border)", text: "var(--pillar-amber-dark)" };
      case "In Progress":
        return { bg: "var(--pillar-cobalt-bg)", border: "var(--pillar-cobalt-border)", text: "var(--pillar-cobalt)" };
      default:
        return { bg: "var(--bg-surface-subtle)", border: "var(--border-subtle)", text: "var(--text-secondary)" };
    }
  };

  const statusBadge = getStatusBadge(task.status);
  const verification = task.verification;

  return (
    <div
      style={{
        padding: "20px",
        borderRadius: "var(--radius-lg)",
        background: "var(--bg-surface)",
        border: "1.5px solid var(--border-medium)",
        boxShadow: "var(--shadow-card)",
        display: "flex",
        flexDirection: "column",
        gap: "12px",
        transition: "all 0.2s ease",
      }}
    >
      <div style={{ display: "flex", justifyContent: "space-between", alignItems: "center" }}>
        <div style={{ display: "flex", gap: "6px", alignItems: "center" }}>
          <span
            style={{
              padding: "3px 8px",
              borderRadius: "4px",
              fontSize: "9px",
              fontWeight: "700",
              letterSpacing: "0.08em",
              textTransform: "uppercase",
              fontFamily: "var(--font-mono)",
              background: "var(--bg-surface-subtle)",
              color: getPriorityColor(task.priority),
              border: `1px solid ${getPriorityColor(task.priority)}40`,
            }}
          >
            {task.priority}
          </span>
          <span
            style={{
              padding: "3px 8px",
              borderRadius: "4px",
              fontSize: "9px",
              fontFamily: "var(--font-mono)",
              color: "var(--text-secondary)",
              background: "var(--bg-surface-subtle)",
              border: "1px solid var(--border-subtle)",
              textTransform: "capitalize",
            }}
          >
            {task.task_type}
          </span>
        </div>

        <span
          style={{
            padding: "4px 10px",
            borderRadius: "var(--radius-full)",
            fontSize: "10px",
            fontWeight: "700",
            fontFamily: "var(--font-mono)",
            background: statusBadge.bg,
            border: `1px solid ${statusBadge.border}`,
            color: statusBadge.text,
          }}
        >
          {task.status}
        </span>
      </div>

      <div>
        <h4 style={{ margin: "0 0 6px", fontSize: "15px", fontFamily: "var(--font-display)", fontWeight: "700", color: "var(--text-primary)" }}>{task.title}</h4>
        {task.description && (
          <p style={{ margin: 0, fontSize: "12px", color: "var(--text-secondary)", lineHeight: "1.5" }}>
            {task.description}
          </p>
        )}
      </div>

      {/* EVIDENCE & AI VERIFICATION DISPLAY */}
      {task.completion_evidence && (
        <div
          style={{
            padding: "10px",
            borderRadius: "6px",
            background: "#13141b",
            border: "1px solid #20222b",
            fontSize: "10px",
            color: "#a1a1aa",
          }}
        >
          <strong style={{ color: "#a78bfa", display: "flex", alignItems: "center", gap: "5px", marginBottom: "3px" }}>
            <Sparkles size={12} />
            Submitted Evidence:
          </strong>
          <div style={{ marginBottom: "6px" }}>{task.completion_evidence}</div>

          {verification && (
            <div
              style={{
                marginTop: "6px",
                paddingTop: "6px",
                borderTop: "1px solid #1c1d25",
                display: "flex",
                flexDirection: "column",
                gap: "3px",
              }}
            >
              <div style={{ display: "flex", justifyContent: "space-between", alignItems: "center" }}>
                <span style={{ fontSize: "9px", color: "#71717a" }}>AI Confidence Score</span>
                <span
                  style={{
                    fontSize: "9px",
                    fontWeight: "700",
                    color: verification.confidence_score >= 0.7 ? "#4ade80" : "#facc15",
                  }}
                >
                  {Math.round(verification.confidence_score * 100)}% Match
                </span>
              </div>
              <div style={{ fontSize: "9px", color: "#60a5fa", fontStyle: "italic" }}>
                {verification.explanation}
              </div>
            </div>
          )}
        </div>
      )}

      <div
        style={{
          display: "flex",
          justifyContent: "space-between",
          alignItems: "center",
          paddingTop: "12px",
          borderTop: "1px solid var(--border-subtle)",
          marginTop: "auto",
        }}
      >
        <div style={{ display: "flex", alignItems: "center", gap: "8px" }}>
          <div
            style={{
              width: "24px",
              height: "24px",
              borderRadius: "50%",
              background: "#111216",
              color: "#ffffff",
              fontSize: "9px",
              fontWeight: "700",
              fontFamily: "var(--font-display)",
              display: "flex",
              alignItems: "center",
              justifyContent: "center",
            }}
          >
            {task.assigned_to_avatar || "U"}
          </div>
          <span style={{ fontSize: "11px", color: "var(--text-secondary)" }}>
            {task.assigned_to_name || "Unassigned"}
          </span>
        </div>

        <div style={{ display: "flex", gap: "6px" }}>
          {task.status === "Planned" && onStatusChange && (
            <button
              onClick={() => onStatusChange(task.id, "In Progress")}
              className="secondary-button"
              style={{ padding: "5px 9px", fontSize: "9px", display: "inline-flex", alignItems: "center", gap: "4px" }}
            >
              <span>Start Task</span>
              <ArrowRight size={11} />
            </button>
          )}

          {task.status === "In Progress" && onSubmitEvidence && (
            <button
              onClick={() => onSubmitEvidence(task)}
              className="primary-button"
              style={{ padding: "5px 9px", fontSize: "9px" }}
            >
              Submit Evidence
            </button>
          )}

          {task.status === "Verification Pending" && (
            <>
              {onConfirmVerification ? (
                <>
                  <button
                    onClick={() => onConfirmVerification(task.id, true)}
                    className="primary-button"
                    style={{ padding: "5px 9px", fontSize: "9px", background: "#16a34a", display: "inline-flex", alignItems: "center", gap: "4px" }}
                  >
                    <span>Confirm</span>
                    <Check size={11} />
                  </button>
                  <button
                    onClick={() => onConfirmVerification(task.id, false)}
                    className="secondary-button"
                    style={{ padding: "5px 9px", fontSize: "9px", color: "#f87171", display: "inline-flex", alignItems: "center", gap: "4px" }}
                  >
                    <span>Reject</span>
                    <X size={11} />
                  </button>
                </>
              ) : onStatusChange ? (
                <button
                  onClick={() => onStatusChange(task.id, "Completed")}
                  className="primary-button"
                  style={{ padding: "5px 9px", fontSize: "9px", background: "#16a34a", display: "inline-flex", alignItems: "center", gap: "4px" }}
                >
                  <span>Mark Completed</span>
                  <Check size={11} />
                </button>
              ) : null}
            </>
          )}
        </div>
      </div>
    </div>
  );
}

export default Taskcard;
