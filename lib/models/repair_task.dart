// Employee repair-task mock model (interface states). Live tasks
// are [Report]s assigned to the employee; see report_service.dart.

enum TaskStatus { assigned, inProgress, awaitingVerification, verified }

extension TaskStatusLabel on TaskStatus {
  String get label {
    switch (this) {
      case TaskStatus.assigned:
        return 'Assigned';
      case TaskStatus.inProgress:
        return 'In progress';
      case TaskStatus.awaitingVerification:
        return 'Awaiting verification';
      case TaskStatus.verified:
        return 'Verified';
    }
  }

  String get tab {
    switch (this) {
      case TaskStatus.assigned:
        return 'Assigned';
      case TaskStatus.inProgress:
      case TaskStatus.awaitingVerification:
        return 'In progress';
      case TaskStatus.verified:
        return 'Completed';
    }
  }
}

class RepairTask {
  const RepairTask({
    required this.id,
    required this.title,
    required this.locationLabel,
    required this.status,
    required this.severity,
    required this.reportId,
  });

  final String id;
  final String title;
  final String locationLabel;
  final TaskStatus status;
  final int severity;
  final String reportId;
}

const List<RepairTask> mockTasks = [
  RepairTask(
    id: 'T-204',
    title: 'Repair pothole',
    locationLabel: 'Model Town, Lahore',
    status: TaskStatus.assigned,
    severity: 72,
    reportId: 'FL-1043',
  ),
  RepairTask(
    id: 'T-205',
    title: 'Repair pothole',
    locationLabel: 'Garden Town, Lahore',
    status: TaskStatus.assigned,
    severity: 65,
    reportId: 'FL-1041',
  ),
  RepairTask(
    id: 'T-198',
    title: 'Repair pothole',
    locationLabel: 'Johar Town, Lahore',
    status: TaskStatus.inProgress,
    severity: 58,
    reportId: 'FL-1031',
  ),
  RepairTask(
    id: 'T-190',
    title: 'Repair pothole',
    locationLabel: 'Model Town, Lahore',
    status: TaskStatus.verified,
    severity: 48,
    reportId: 'FL-1019',
  ),
];
