# SPDX-License-Identifier: Apache-2.0

mock_provider "google" {}
mock_provider "kubernetes" {}
mock_provider "random" {}
mock_provider "google-beta" {
  mock_data "google_container_cluster" {
    override_during = plan
    defaults = {
      maintenance_policy = [{
        maintenance_exclusion = [
          {
            exclusion_name    = "freeze"
            start_time        = "2026-12-22T00:00:00Z"
            end_time          = "2026-12-29T00:00:00Z"
            exclusion_options = [{ scope = "NO_UPGRADES", end_time_behavior = "" }]
          },
          {
            exclusion_name    = "track-support"
            start_time        = "2026-10-01T00:00:00Z"
            end_time          = "2027-10-01T00:00:00Z"
            exclusion_options = [{ scope = "NO_MINOR_OR_NODE_UPGRADES", end_time_behavior = "UNTIL_END_OF_SUPPORT" }]
          },
          {
            exclusion_name    = "no-options"
            start_time        = "2027-01-06T00:00:00Z"
            end_time          = "2027-01-07T00:00:00Z"
            exclusion_options = []
          }
        ]
      }]
    }
  }
}

variables {
  project_id = "test-project"
  name       = "test-cluster"
  network    = "test-vpc"
  subnetwork = "test-subnet"

  region                     = "us-central1"
  zones                      = ["us-central1-a", "us-central1-b", "us-central1-c"]
  ip_range_pods              = "pods"
  ip_range_services          = "services"
  kubernetes_version         = "1.34.2-gke.123"
  dns_allow_external_traffic = false
  configure_ip_masq          = false
  create_service_account     = false
  service_account            = "test@test-project.iam.gserviceaccount.com"

  managed_exclusions = [{
    name            = "managed"
    start_time      = "2026-12-22T00:00:00Z"
    end_time        = "2026-12-25T00:00:00Z"
    exclusion_scope = "NO_UPGRADES"
  }]
}

run "default_does_not_look_up_an_existing_cluster" {
  command = plan
  module { source = "./modules/beta-private-cluster-update-variant" }

  assert {
    condition = (
      length(data.google_container_cluster.maintenance) == 0 &&
      length(google_container_cluster.primary.maintenance_policy[0].maintenance_exclusion) == 0
    )
    error_message = "A new cluster must not require an existing cluster lookup."
  }
}

run "explicit_exclusions_still_work" {
  command = plan
  module { source = "./modules/beta-private-cluster-update-variant" }
  variables { maintenance_exclusions = var.managed_exclusions }

  assert {
    condition     = one(google_container_cluster.primary.maintenance_policy[0].maintenance_exclusion).exclusion_name == "managed"
    error_message = "Terraform must still manage declared exclusions by default."
  }
}

run "empty_list_preserves_exclusions_during_window_update" {
  command = plan
  module { source = "./modules/beta-private-cluster-update-variant" }

  variables {
    preserve_maintenance_exclusions = true
    maintenance_exclusions          = []
    maintenance_start_time          = "2026-10-01T01:00:00Z"
    maintenance_end_time            = "2026-10-01T05:00:00Z"
    maintenance_recurrence          = "FREQ=WEEKLY;BYDAY=MO,TU"
  }

  assert {
    condition = (
      length(google_container_cluster.primary.maintenance_policy[0].maintenance_exclusion) == 3 &&
      one(google_container_cluster.primary.maintenance_policy[0].recurring_window).start_time == var.maintenance_start_time
    )
    error_message = "A window change must keep all three exclusions."
  }

  assert {
    condition = (
      one([for e in google_container_cluster.primary.maintenance_policy[0].maintenance_exclusion :
        e.end_time == null && e.exclusion_options[0].scope == "NO_MINOR_OR_NODE_UPGRADES" &&
        e.exclusion_options[0].end_time_behavior == "UNTIL_END_OF_SUPPORT" if e.exclusion_name == "track-support"
      ]) &&
      one([for e in google_container_cluster.primary.maintenance_policy[0].maintenance_exclusion :
        e.end_time == "2026-12-29T00:00:00Z" && e.exclusion_options[0].scope == "NO_UPGRADES" if e.exclusion_name == "freeze"
      ]) &&
      one([for e in google_container_cluster.primary.maintenance_policy[0].maintenance_exclusion :
        length(e.exclusion_options) == 0 if e.exclusion_name == "no-options"
      ])
    )
    error_message = "Keep fixed dates, end-of-support tracking and exclusions without options."
  }
}

run "new_plan_picks_up_external_cleanup" {
  command = plan
  module { source = "./modules/beta-private-cluster-update-variant" }
  variables { preserve_maintenance_exclusions = true }

  override_data {
    target          = data.google_container_cluster.maintenance
    override_during = plan
    values          = { maintenance_policy = [{ maintenance_exclusion = [] }] }
  }

  assert {
    condition     = length(google_container_cluster.primary.maintenance_policy[0].maintenance_exclusion) == 0
    error_message = "A fresh plan must keep externally removed exclusions absent."
  }
}

run "zonal_cluster_reads_the_current_exclusion" {
  command = plan
  module { source = "./modules/beta-private-cluster-update-variant" }

  variables {
    regional                        = false
    zones                           = ["us-central1-a"]
    preserve_maintenance_exclusions = true
  }

  override_data {
    target          = data.google_container_cluster.maintenance
    override_during = plan
    values = {
      maintenance_policy = [{
        maintenance_exclusion = [{
          exclusion_name    = "monthly"
          start_time        = "2027-01-28T00:00:00Z"
          end_time          = "2027-01-29T00:00:00Z"
          exclusion_options = [{ scope = "NO_MINOR_UPGRADES", end_time_behavior = "" }]
        }]
      }]
    }
  }

  assert {
    condition = (
      one(data.google_container_cluster.maintenance).location == "us-central1-a" &&
      one(google_container_cluster.primary.maintenance_policy[0].maintenance_exclusion).exclusion_name == "monthly" &&
      one(google_container_cluster.primary.maintenance_policy[0].maintenance_exclusion).exclusion_options[0].scope == "NO_MINOR_UPGRADES"
    )
    error_message = "Read the cluster in its zone and keep its current exclusion and scope."
  }
}

run "no_live_policy" {
  command = plan
  module { source = "./modules/beta-private-cluster-update-variant" }
  variables { preserve_maintenance_exclusions = true }

  override_data {
    override_during = plan
    target          = data.google_container_cluster.maintenance
    values          = { maintenance_policy = [] }
  }

  assert {
    condition     = length(google_container_cluster.primary.maintenance_policy[0].maintenance_exclusion) == 0
    error_message = "An existing cluster without a policy has no exclusions to preserve."
  }
}

run "reject_two_sources" {
  command = plan
  module { source = "./modules/beta-private-cluster-update-variant" }

  variables {
    preserve_maintenance_exclusions = true
    maintenance_exclusions          = var.managed_exclusions
  }

  expect_failures = [data.google_container_cluster.maintenance]
}
