class TaskVerificationModel {
  final int? id;
  final int? taskId;
  final int? activityId;
  final double confidenceScore; // 0.0 .. 1.0
  final String? explanation;
  final String? verificationState;
  final String? suggestedEvidence;
  final String? verifiedByName;

  const TaskVerificationModel({
    this.id,
    this.taskId,
    this.activityId,
    this.confidenceScore = 0.0,
    this.explanation,
    this.verificationState,
    this.suggestedEvidence,
    this.verifiedByName,
  });

  int get confidencePercent => confidenceScore <= 1.0
      ? (confidenceScore * 100).round()
      : confidenceScore.round().clamp(0, 100);

  factory TaskVerificationModel.fromJson(Map<String, dynamic> json) {
    final rawScore = json['confidence_score'] ?? json['confidenceScore'];
    final score = rawScore is num
        ? rawScore.toDouble()
        : (double.tryParse(rawScore?.toString() ?? '0') ?? 0.0);

    return TaskVerificationModel(
      id: json['id'] != null ? int.tryParse(json['id'].toString()) : null,
      taskId: json['task_id'] != null
          ? int.tryParse(json['task_id'].toString())
          : null,
      activityId: json['activity_id'] != null
          ? int.tryParse(json['activity_id'].toString())
          : null,
      confidenceScore: score,
      explanation: json['explanation'] as String?,
      verificationState:
          json['verification_state'] as String? ??
          json['verificationState'] as String?,
      suggestedEvidence:
          json['suggested_evidence'] as String? ??
          json['suggestedEvidence'] as String?,
      verifiedByName:
          json['verified_by_name'] as String? ??
          json['verifiedByName'] as String?,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'task_id': taskId,
      'activity_id': activityId,
      'confidence_score': confidenceScore,
      'explanation': explanation,
      'verification_state': verificationState,
      'suggested_evidence': suggestedEvidence,
      'verified_by_name': verifiedByName,
    };
  }
}

class TaskModel {
  final int id;
  final int projectId;
  final String? projectName;
  final int? milestoneId;
  final String? milestoneTitle;
  final String title;
  final String? description;
  final int? assignedToId;
  final String? assignedToName;
  final String? assignedToAvatar;
  final String priority; // 'low', 'medium', 'high', 'urgent'
  final String? deadline;
  final String taskType; // 'daily', 'weekly', 'monthly'
  final String status; // 'Planned', 'In Progress', 'Verification Pending', 'Completed'
  final int xpValue;
  final String? verificationStatus; // 'pending', 'verified', 'rejected'
  final String? completionEvidence;
  final TaskVerificationModel? verification;

  const TaskModel({
    required this.id,
    required this.projectId,
    this.projectName,
    this.milestoneId,
    this.milestoneTitle,
    required this.title,
    this.description,
    this.assignedToId,
    this.assignedToName,
    this.assignedToAvatar,
    this.priority = 'medium',
    this.deadline,
    this.taskType = 'weekly',
    this.status = 'Planned',
    this.xpValue = 50,
    this.verificationStatus,
    this.completionEvidence,
    this.verification,
  });

  bool get isCompleted => status.toLowerCase() == 'completed';
  bool get isInProgress => status.toLowerCase() == 'in progress';
  bool get isPendingVerification => status.toLowerCase() == 'verification pending';
  bool get isVerified => verificationStatus?.toLowerCase() == 'verified';
  bool get isRejected => verificationStatus?.toLowerCase() == 'rejected';
  bool get hasEvidence =>
      completionEvidence != null && completionEvidence!.trim().isNotEmpty;

  factory TaskModel.fromJson(Map<String, dynamic> json) {
    final verJson = json['verification'];
    return TaskModel(
      id: json['id'] is int
          ? json['id'] as int
          : int.parse(json['id'].toString()),
      projectId: json['project_id'] is int
          ? json['project_id'] as int
          : (int.tryParse(json['project_id']?.toString() ?? '0') ?? 0),
      projectName: json['project_name'] as String?,
      milestoneId: json['milestone_id'] != null
          ? int.tryParse(json['milestone_id'].toString())
          : null,
      milestoneTitle: json['milestone_title'] as String?,
      title: json['title'] as String? ?? 'Untitled Task',
      description: json['description'] as String?,
      assignedToId: json['assigned_to_id'] != null
          ? int.tryParse(json['assigned_to_id'].toString())
          : null,
      assignedToName: json['assigned_to_name'] as String?,
      assignedToAvatar: json['assigned_to_avatar'] as String?,
      priority: (json['priority'] as String?)?.toLowerCase() ?? 'medium',
      deadline: json['deadline'] as String?,
      taskType: (json['task_type'] as String?)?.toLowerCase() ?? 'weekly',
      status: json['status'] as String? ?? 'Planned',
      xpValue: json['xp_value'] is int
          ? json['xp_value'] as int
          : (int.tryParse(json['xp_value']?.toString() ?? '50') ?? 50),
      verificationStatus: json['verification_status'] as String?,
      completionEvidence: json['completion_evidence'] as String?,
      verification: verJson is Map
          ? TaskVerificationModel.fromJson(Map<String, dynamic>.from(verJson))
          : null,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'project_id': projectId,
      'project_name': projectName,
      'milestone_id': milestoneId,
      'milestone_title': milestoneTitle,
      'title': title,
      'description': description,
      'assigned_to_id': assignedToId,
      'assigned_to_name': assignedToName,
      'assigned_to_avatar': assignedToAvatar,
      'priority': priority,
      'deadline': deadline,
      'task_type': taskType,
      'status': status,
      'xp_value': xpValue,
      'verification_status': verificationStatus,
      'completion_evidence': completionEvidence,
      if (verification != null) 'verification': verification!.toJson(),
    };
  }

  TaskModel copyWith({
    int? id,
    int? projectId,
    String? projectName,
    int? milestoneId,
    String? milestoneTitle,
    String? title,
    String? description,
    int? assignedToId,
    String? assignedToName,
    String? assignedToAvatar,
    String? priority,
    String? deadline,
    String? taskType,
    String? status,
    int? xpValue,
    String? verificationStatus,
    String? completionEvidence,
    TaskVerificationModel? verification,
  }) {
    return TaskModel(
      id: id ?? this.id,
      projectId: projectId ?? this.projectId,
      projectName: projectName ?? this.projectName,
      milestoneId: milestoneId ?? this.milestoneId,
      milestoneTitle: milestoneTitle ?? this.milestoneTitle,
      title: title ?? this.title,
      description: description ?? this.description,
      assignedToId: assignedToId ?? this.assignedToId,
      assignedToName: assignedToName ?? this.assignedToName,
      assignedToAvatar: assignedToAvatar ?? this.assignedToAvatar,
      priority: priority ?? this.priority,
      deadline: deadline ?? this.deadline,
      taskType: taskType ?? this.taskType,
      status: status ?? this.status,
      xpValue: xpValue ?? this.xpValue,
      verificationStatus: verificationStatus ?? this.verificationStatus,
      completionEvidence: completionEvidence ?? this.completionEvidence,
      verification: verification ?? this.verification,
    );
  }
}
