# --- Integration Keys (for Alertmanager config) ---

output "critical_integration_key" {
  description = "Integration key for production-critical service (Alertmanager)"
  value       = pagerduty_service_integration.critical_prometheus.integration_key
  sensitive   = true
}

output "warning_integration_key" {
  description = "Integration key for production-warning service (Alertmanager)"
  value       = pagerduty_service_integration.warning_prometheus.integration_key
  sensitive   = true
}

output "info_integration_key" {
  description = "Integration key for production-info service (Alertmanager)"
  value       = pagerduty_service_integration.info_prometheus.integration_key
  sensitive   = true
}

# --- Schedule IDs ---

output "primary_schedule_id" {
  description = "Primary on-call schedule ID"
  value       = pagerduty_schedule.primary.id
}

output "secondary_schedule_id" {
  description = "Secondary on-call schedule ID"
  value       = pagerduty_schedule.secondary.id
}

output "manager_schedule_id" {
  description = "Manager escalation schedule ID"
  value       = pagerduty_schedule.manager.id
}

# --- Escalation Policy IDs ---

output "p1_p2_escalation_policy_id" {
  description = "P1-P2 escalation policy ID"
  value       = pagerduty_escalation_policy.p1_p2.id
}

output "p3_escalation_policy_id" {
  description = "P3 escalation policy ID"
  value       = pagerduty_escalation_policy.p3.id
}

output "p4_p5_escalation_policy_id" {
  description = "P4-P5 escalation policy ID"
  value       = pagerduty_escalation_policy.p4_p5.id
}
