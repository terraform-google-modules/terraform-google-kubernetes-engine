# Copyright 2026 Google LLC
#
# Licensed under the Apache License, Version 2.0 (the "License");
# you may not use this file except in compliance with the License.
# You may obtain a copy of the License at
#
#     https://www.apache.org/licenses/LICENSE-2.0
#
# Unless required by applicable law or agreed to in writing, software
# distributed under the License is distributed on an "AS IS" BASIS,
# WITHOUT WARRANTIES OR CONDITIONS OF ANY KIND, either express or implied.
# See the License for the specific language governing permissions and
# limitations under the License.

# All providers are mocked; these tests do not create cloud resources.
mock_provider "google" {
  mock_resource "google_container_cluster" {
    defaults = {
      endpoint = "192.0.2.1"
    }
  }
}

mock_provider "kubernetes" {}
mock_provider "random" {}
mock_provider "google-beta" {
  mock_resource "google_container_cluster" {
    defaults = {
      endpoint = "192.0.2.1"
    }
  }
}

variables {
  project_id                 = "test-project"
  name                       = "optional-features-test"
  region                     = "europe-west1"
  zones                      = ["europe-west1-b"]
  network                    = "test-network"
  subnetwork                 = "default-subnet"
  ip_range_pods              = "pods"
  ip_range_services          = "services"
  kubernetes_version         = "1.35.0-gke.1"
  dns_allow_external_traffic = false
  create_service_account     = false
  service_account            = "nodes@test-project.iam.gserviceaccount.com"
}

run "features_unset_are_unmanaged" {
  command = apply

  assert {
    condition     = length(google_container_cluster.primary.cost_management_config) == 0
    error_message = "cost_management_config must be omitted when enable_cost_allocation is not set."
  }

  assert {
    condition     = length(google_container_cluster.primary.addons_config[0].gcs_fuse_csi_driver_config) == 0
    error_message = "gcs_fuse_csi_driver_config must be omitted when gcs_fuse_csi_driver is not set."
  }
}

run "features_enabled" {
  command = apply

  variables {
    enable_cost_allocation = true
    gcs_fuse_csi_driver    = true
  }

  assert {
    condition     = one(google_container_cluster.primary.cost_management_config[*].enabled) == true
    error_message = "enable_cost_allocation = true must enable cost allocation."
  }

  assert {
    condition     = one(google_container_cluster.primary.addons_config[0].gcs_fuse_csi_driver_config[*].enabled) == true
    error_message = "gcs_fuse_csi_driver = true must enable the GCS FUSE CSI driver."
  }
}

run "features_explicitly_disabled" {
  command = apply

  variables {
    enable_cost_allocation = false
    gcs_fuse_csi_driver    = false
  }

  assert {
    condition     = one(google_container_cluster.primary.cost_management_config[*].enabled) == false
    error_message = "enable_cost_allocation = false must send enabled = false, because the provider keeps the current value when the block is omitted."
  }

  assert {
    condition     = one(google_container_cluster.primary.addons_config[0].gcs_fuse_csi_driver_config[*].enabled) == false
    error_message = "gcs_fuse_csi_driver = false must send enabled = false, because the provider keeps the current value when the block is omitted."
  }
}

run "autopilot_cost_allocation_explicitly_disabled" {
  command = apply

  module {
    source = "./modules/beta-autopilot-public-cluster"
  }

  variables {
    enable_cost_allocation = false
  }

  assert {
    condition     = one(google_container_cluster.primary.cost_management_config[*].enabled) == false
    error_message = "Autopilot modules must send enabled = false when enable_cost_allocation = false."
  }
}
