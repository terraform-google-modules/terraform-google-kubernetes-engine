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
mock_provider "google" {}
mock_provider "google-beta" {}
mock_provider "kubernetes" {}
mock_provider "random" {}

variables {
  project_id = "test-project"
  name       = "test-pool"
  cluster    = "test-cluster"
  location   = "europe-west1"
}

run "gpu_without_driver_or_sharing_config" {
  command = plan

  module {
    source = "./modules/gke-node-pool"
  }

  variables {
    node_config = {
      guest_accelerator = { type = "nvidia-tesla-t4", count = 1 }
    }
  }

  assert {
    condition     = google_container_node_pool.main.node_config[0].guest_accelerator[0].type == "nvidia-tesla-t4" && google_container_node_pool.main.node_config[0].guest_accelerator[0].count == 1
    error_message = "A GPU node pool must be plannable without the optional driver and sharing settings."
  }
}

run "gpu_with_driver_config_only" {
  command = plan

  module {
    source = "./modules/gke-node-pool"
  }

  variables {
    node_config = {
      guest_accelerator = {
        type                           = "nvidia-tesla-t4"
        count                          = 1
        gpu_driver_installation_config = { gpu_driver_version = "LATEST" }
      }
    }
  }

  assert {
    condition     = google_container_node_pool.main.node_config[0].guest_accelerator[0].gpu_driver_installation_config[0].gpu_driver_version == "LATEST"
    error_message = "The GPU driver version must be passed through when GPU sharing is not configured."
  }
}

run "gpu_with_driver_and_sharing_config" {
  command = plan

  module {
    source = "./modules/gke-node-pool"
  }

  variables {
    node_config = {
      guest_accelerator = {
        type                           = "nvidia-tesla-t4"
        count                          = 1
        gpu_driver_installation_config = { gpu_driver_version = "LATEST" }
        gpu_sharing_config             = { gpu_sharing_strategy = "TIME_SHARING", max_shared_clients_per_gpu = 2 }
      }
    }
  }

  assert {
    condition     = google_container_node_pool.main.node_config[0].guest_accelerator[0].gpu_sharing_config[0].gpu_sharing_strategy == "TIME_SHARING" && google_container_node_pool.main.node_config[0].guest_accelerator[0].gpu_sharing_config[0].max_shared_clients_per_gpu == 2
    error_message = "GPU sharing settings must be passed through when they are configured."
  }
}

run "linux_node_config_without_hugepages" {
  command = plan

  module {
    source = "./modules/gke-node-pool"
  }

  variables {
    node_config = {
      linux_node_config = { sysctls = { "net.core.somaxconn" = "4096" } }
    }
  }

  assert {
    condition     = google_container_node_pool.main.node_config[0].linux_node_config[0].sysctls["net.core.somaxconn"] == "4096" && length(google_container_node_pool.main.node_config[0].linux_node_config[0].hugepages_config) == 0
    error_message = "Sysctls must be plannable without the optional hugepages settings."
  }
}

run "linux_node_config_with_hugepages" {
  command = plan

  module {
    source = "./modules/gke-node-pool"
  }

  variables {
    node_config = {
      linux_node_config = { hugepages_config = { hugepage_size_2m = 1024 } }
    }
  }

  assert {
    condition     = google_container_node_pool.main.node_config[0].linux_node_config[0].hugepages_config[0].hugepage_size_2m == 1024
    error_message = "Hugepages settings must be passed through when they are configured."
  }
}
