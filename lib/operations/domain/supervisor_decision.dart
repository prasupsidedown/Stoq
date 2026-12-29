import 'sales_activity.dart';

enum PlanStatus { pending, approved, replanning, rejected }

enum ReportStatus { pending, validated, returned }

class SupervisorReport {
  SupervisorReport(
    this.id,
    this.location,
    this.product,
    this.expected,
    this.actual,
    this.note, {
    this.photos = const [],
  });

  final String id, location, product;
  final int? expected;
  int actual;
  String note;
  List<SalesPhoto> photos;
  ReportStatus status = ReportStatus.pending;
  String reason = '';
  String get reference => '$id · $location';
}

class DistributionPlan {
  DistributionPlan(this.id, this.revision, this.jobs);

  final String id;
  final int revision;
  final List<SalesJob> jobs;
  PlanStatus status = PlanStatus.pending;
  String reason = '';
}

class AuditEntry {
  const AuditEntry(
    this.title,
    this.detail, {
    this.plan,
    this.report,
    this.history = false,
    this.time,
  });

  final String title, detail;
  final DistributionPlan? plan;
  final SupervisorReport? report;
  final bool history;
  final String? time;
}
