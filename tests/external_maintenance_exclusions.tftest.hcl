# SPDX-License-Identifier: Apache-2.0

mock_provider "google" {}
mock_provider "google-beta" {}
mock_provider "kubernetes" {}
mock_provider "random" {}

variables {
  dns_allow_external_traffic = false
  project_id                 = "test-project"
  name                       = "test-cluster"
  region                     = "us-central1"
  zones                      = ["us-central1-a", "us-central1-b", "us-central1-c"]
  network                    = "test-vpc"
  subnetwork                 = "test-subnet"
  ip_range_pods              = "test-pods"
  ip_range_services          = "test-services"
  kubernetes_version         = "1.34.2-gke.123"
  configure_ip_masq          = false
  create_service_account     = false
  service_account            = "test@test-project.iam.gserviceaccount.com"
  maintenance_start_time     = "2026-10-01T00:00:00Z"
  maintenance_end_time       = "2026-10-01T04:00:00Z"
  maintenance_recurrence     = "FREQ=WEEKLY;BYDAY=MO,TU"
  node_pools = [
    {
      name         = "test-pool"
      machine_type = "e2-standard-2"
      min_count    = 1
      max_count    = 2
    }
  ]
}

run "seed_existing_cluster_with_exclusion" {
  command   = apply
  state_key = "existing-cluster"

  module {
    source = "./modules/beta-private-cluster-update-variant"
  }

  variables {
    maintenance_exclusions = [
      {
        name            = "external-freeze"
        start_time      = "2026-12-22T00:00:00Z"
        end_time        = "2026-12-29T00:00:00Z"
        exclusion_scope = "NO_UPGRADES"
      }
    ]
  }

  assert {
    condition     = one(one(google_container_cluster.primary.maintenance_policy).maintenance_exclusion).exclusion_name == "external-freeze"
    error_message = "The mock state must contain the seeded exclusion."
  }
}

run "default_variant_removes_exclusion" {
  command   = plan
  state_key = "existing-cluster"

  module {
    source = "./modules/beta-private-cluster-update-variant"
  }

  assert {
    condition     = length(one(google_container_cluster.primary.maintenance_policy).maintenance_exclusion) == 0
    error_message = "The original variant should continue to plan removal of an unconfigured exclusion."
  }
}

run "opt_in_preserves_exclusion_and_updates_maintenance_window" {
  command   = plan
  state_key = "existing-cluster"

  module {
    source = "./modules/beta-private-cluster-update-variant-external-exclusions"
  }

  variables {
    maintenance_start_time = "2026-10-01T01:00:00Z"
    maintenance_end_time   = "2026-10-01T05:00:00Z"
  }

  assert {
    condition     = one(one(google_container_cluster.primary.maintenance_policy).maintenance_exclusion).exclusion_name == "external-freeze"
    error_message = "The opt-in plan must retain the existing exclusion on an in-place update."
  }

  assert {
    condition     = one(one(google_container_cluster.primary.maintenance_policy).recurring_window).start_time == "2026-10-01T01:00:00Z"
    error_message = "The regular maintenance window should remain configurable."
  }
}
