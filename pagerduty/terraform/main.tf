locals {
  users_map = { for u in var.users : u.name => u }
}

# --- Team ---

resource "pagerduty_team" "platform" {
  name        = var.team_name
  description = "${var.team_name} on-call team"
}

# --- Users ---

resource "pagerduty_user" "users" {
  for_each = local.users_map

  name  = each.value.name
  email = each.value.email
  role  = each.value.role
}

resource "pagerduty_team_membership" "members" {
  for_each = local.users_map

  user_id = pagerduty_user.users[each.key].id
  team_id = pagerduty_team.platform.id
  role    = each.key == "oncall-manager" ? "manager" : "responder"
}

# --- Schedules ---

resource "pagerduty_schedule" "primary" {
  name      = "primary-oncall"
  time_zone = var.timezone

  layer {
    name                         = "Primary On-Call"
    start                        = "2025-01-01T00:00:00-03:00"
    rotation_virtual_start       = "2025-01-01T00:00:00-03:00"
    rotation_turn_length_seconds = 604800 # 7 days

    users = [
      pagerduty_user.users["oncall-primary"].id,
      pagerduty_user.users["oncall-secondary"].id,
      pagerduty_user.users["oncall-manager"].id,
    ]
  }
}

resource "pagerduty_schedule" "secondary" {
  name      = "secondary-oncall"
  time_zone = var.timezone

  layer {
    name                         = "Secondary On-Call"
    start                        = "2025-01-02T00:00:00-03:00"
    rotation_virtual_start       = "2025-01-02T00:00:00-03:00"
    rotation_turn_length_seconds = 604800 # 7 days

    users = [
      pagerduty_user.users["oncall-secondary"].id,
      pagerduty_user.users["oncall-primary"].id,
      pagerduty_user.users["oncall-manager"].id,
    ]
  }
}

resource "pagerduty_schedule" "manager" {
  name      = "manager-escalation"
  time_zone = var.timezone

  layer {
    name                         = "Manager Escalation"
    start                        = "2025-01-01T00:00:00-03:00"
    rotation_virtual_start       = "2025-01-01T00:00:00-03:00"
    rotation_turn_length_seconds = 604800 # 7 days

    users = [
      pagerduty_user.users["oncall-manager"].id,
    ]
  }
}

# --- Escalation Policies ---

resource "pagerduty_escalation_policy" "p1_p2" {
  name      = "P1-P2 Escalation"
  num_loops = 3
  teams     = [pagerduty_team.platform.id]

  rule {
    escalation_delay_in_minutes = 5

    target {
      type = "schedule_reference"
      id   = pagerduty_schedule.primary.id
    }
  }

  rule {
    escalation_delay_in_minutes = 15

    target {
      type = "schedule_reference"
      id   = pagerduty_schedule.secondary.id
    }
  }

  rule {
    escalation_delay_in_minutes = 30

    target {
      type = "schedule_reference"
      id   = pagerduty_schedule.manager.id
    }
  }
}

resource "pagerduty_escalation_policy" "p3" {
  name      = "P3 Escalation"
  num_loops = 2
  teams     = [pagerduty_team.platform.id]

  rule {
    escalation_delay_in_minutes = 30

    target {
      type = "schedule_reference"
      id   = pagerduty_schedule.primary.id
    }
  }

  rule {
    escalation_delay_in_minutes = 120

    target {
      type = "schedule_reference"
      id   = pagerduty_schedule.manager.id
    }
  }
}

resource "pagerduty_escalation_policy" "p4_p5" {
  name      = "P4-P5 Escalation"
  num_loops = 0
  teams     = [pagerduty_team.platform.id]

  rule {
    escalation_delay_in_minutes = 1440 # next business day

    target {
      type = "schedule_reference"
      id   = pagerduty_schedule.primary.id
    }
  }
}

# --- Services ---

resource "pagerduty_service" "production_critical" {
  name                    = "production-critical"
  description             = "Critical production services — P1/P2 incidents"
  escalation_policy       = pagerduty_escalation_policy.p1_p2.id
  acknowledgement_timeout = 300  # 5 min
  auto_resolve_timeout    = 1800 # 30 min
  alert_creation          = "create_alerts_and_incidents"

  incident_urgency_rule {
    type    = "constant"
    urgency = "high"
  }
}

resource "pagerduty_service" "production_warning" {
  name                    = "production-warning"
  description             = "Warning-level production alerts — P3 incidents"
  escalation_policy       = pagerduty_escalation_policy.p3.id
  acknowledgement_timeout = 1800  # 30 min
  auto_resolve_timeout    = 14400 # 4 hours
  alert_creation          = "create_alerts_and_incidents"

  incident_urgency_rule {
    type    = "constant"
    urgency = "high"
  }
}

resource "pagerduty_service" "production_info" {
  name                    = "production-info"
  description             = "Informational production alerts — P4/P5 incidents"
  escalation_policy       = pagerduty_escalation_policy.p4_p5.id
  acknowledgement_timeout = "null"
  auto_resolve_timeout    = "null"
  alert_creation          = "create_alerts_and_incidents"

  incident_urgency_rule {
    type    = "constant"
    urgency = "low"
  }
}

# --- Service Integrations (Prometheus/Alertmanager) ---

resource "pagerduty_service_integration" "critical_prometheus" {
  name    = "Prometheus/Alertmanager"
  service = pagerduty_service.production_critical.id
  vendor  = data.pagerduty_vendor.prometheus.id
}

resource "pagerduty_service_integration" "warning_prometheus" {
  name    = "Prometheus/Alertmanager"
  service = pagerduty_service.production_warning.id
  vendor  = data.pagerduty_vendor.prometheus.id
}

resource "pagerduty_service_integration" "info_prometheus" {
  name    = "Prometheus/Alertmanager"
  service = pagerduty_service.production_info.id
  vendor  = data.pagerduty_vendor.prometheus.id
}

data "pagerduty_vendor" "prometheus" {
  name = "Prometheus"
}

# --- Maintenance Window ---

resource "pagerduty_maintenance_window" "planned" {
  count = var.maintenance_window == null ? 0 : 1

  description = "Planned infrastructure maintenance"
  start_time  = var.maintenance_window.start_time
  end_time    = var.maintenance_window.end_time

  services = [
    pagerduty_service.production_critical.id,
    pagerduty_service.production_warning.id,
    pagerduty_service.production_info.id,
  ]
}

# --- Response Play (P1 Incident Response) ---

resource "pagerduty_response_play" "p1_response" {
  name        = "P1 Incident Response"
  description = "Mobilize responders and subscribe the team to P1 incidents"
  from        = pagerduty_user.users["oncall-manager"].email
  team        = pagerduty_team.platform.id

  responder {
    type = "escalation_policy_reference"
    id   = pagerduty_escalation_policy.p1_p2.id
  }

  subscriber {
    type = "team_reference"
    id   = pagerduty_team.platform.id
  }

  runnability = "services"
}
