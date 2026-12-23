/**
 * Copyright 2022 Google LLC
 *
 * Licensed under the Apache License, Version 2.0 (the "License");
 * you may not use this file except in compliance with the License.
 * You may obtain a copy of the License at
 *
 *      http://www.apache.org/licenses/LICENSE-2.0
 *
 * Unless required by applicable law or agreed to in writing, software
 * distributed under the License is distributed on an "AS IS" BASIS,
 * WITHOUT WARRANTIES OR CONDITIONS OF ANY KIND, either express or implied.
 * See the License for the specific language governing permissions and
 * limitations under the License.
 */

// This file was automatically generated from a template in ./autogen/main

/******************************************
  Create Container Cluster
 *****************************************/
resource "google_container_cluster" "primary" {
  provider = google-beta

  name            = var.name
  description     = var.description
  project         = var.project_id
  resource_labels = var.cluster_resource_labels

  location            = local.location
  node_locations      = local.node_locations
  cluster_ipv4_cidr   = var.cluster_ipv4_cidr
  network             = "projects/${local.network_project_id}/global/networks/${var.network}"
  deletion_protection = var.deletion_protection

  dynamic "enable_k8s_beta_apis" {
    for_each = length(var.enable_k8s_beta_apis) > 0 ? [1] : []
    content {
      enabled_apis = var.enable_k8s_beta_apis
    }
  }

  dynamic "network_policy" {
    for_each = local.cluster_network_policy

    content {
      enabled  = network_policy.value.enabled
      provider = network_policy.value.provider
    }
  }

  dynamic "release_channel" {
    for_each = local.release_channel

    content {
      channel = release_channel.value.channel
    }
  }

  dynamic "gateway_api_config" {
    for_each = local.gateway_api_config

    content {
      channel = gateway_api_config.value.channel
    }
  }

  dynamic "gke_auto_upgrade_config" {
    for_each = var.gke_auto_upgrade_config_patch_mode != null ? [1] : []

    content {
      patch_mode = var.gke_auto_upgrade_config_patch_mode
    }
  }

  dynamic "cost_management_config" {
    for_each = var.enable_cost_allocation ? [1] : []
    content {
      enabled = var.enable_cost_allocation
    }
  }

  dynamic "confidential_nodes" {
    for_each = local.confidential_node_config
    content {
      enabled                    = confidential_nodes.value.enabled
      confidential_instance_type = confidential_nodes.value.confidential_instance_type
    }
  }

  subnetwork = "projects/${local.network_project_id}/regions/${local.region}/subnetworks/${var.subnetwork}"

  default_snat_status {
    disabled = var.disable_default_snat
  }

  min_master_version = var.release_channel == null || var.release_channel == "UNSPECIFIED" ? local.master_version : var.kubernetes_version == "latest" ? null : var.kubernetes_version

  dynamic "cluster_telemetry" {
    for_each = local.cluster_telemetry_type_is_set ? [1] : []
    content {
      type = var.cluster_telemetry_type
    }
  }
  dynamic "logging_config" {
    for_each = length(var.logging_enabled_components) > 0 ? [1] : []

    content {
      enable_components = var.logging_enabled_components
    }
  }

  dynamic "monitoring_config" {
    for_each = local.cluster_telemetry_type_is_set || local.logmon_config_is_set ? [1] : []
    content {
      enable_components = var.monitoring_enabled_components
      managed_prometheus {
        enabled = var.monitoring_enable_managed_prometheus == null ? false : var.monitoring_enable_managed_prometheus
        dynamic "auto_monitoring_config" {
          for_each = var.monitoring_enable_managed_prometheus == true && var.monitoring_auto_monitoring_config_scope != null ? [1] : []
          content {
            scope = var.monitoring_auto_monitoring_config_scope
          }
        }
      }
      advanced_datapath_observability_config {
        enable_metrics = var.monitoring_enable_observability_metrics
        enable_relay   = var.monitoring_enable_observability_relay
      }
    }
  }

  # only one of logging/monitoring_service or logging/monitoring_config can be specified
  logging_service    = local.cluster_telemetry_type_is_set || local.logmon_config_is_set ? null : var.logging_service
  monitoring_service = local.cluster_telemetry_type_is_set || local.logmon_config_is_set ? null : var.monitoring_service

  cluster_autoscaling {
    enabled                       = var.cluster_autoscaling.enabled
    default_compute_class_enabled = lookup(var.cluster_autoscaling, "enable_default_compute_class", false)
    dynamic "auto_provisioning_defaults" {
      for_each = local.autoscaling_or_compute_class_enabled ? [1] : []

      content {
        service_account = local.service_account
        oauth_scopes    = local.node_pools_oauth_scopes["all"]

        boot_disk_kms_key = var.boot_disk_kms_key

        management {
          auto_repair  = lookup(var.cluster_autoscaling, "auto_repair", true)
          auto_upgrade = lookup(var.cluster_autoscaling, "auto_upgrade", true)
        }

        disk_size = lookup(var.cluster_autoscaling, "disk_size", 100)
        disk_type = lookup(var.cluster_autoscaling, "disk_type", "pd-standard")

        upgrade_settings {
          strategy        = lookup(var.cluster_autoscaling, "strategy", "SURGE")
          max_surge       = lookup(var.cluster_autoscaling, "strategy", "SURGE") == "SURGE" ? lookup(var.cluster_autoscaling, "max_surge", 0) : null
          max_unavailable = lookup(var.cluster_autoscaling, "strategy", "SURGE") == "SURGE" ? lookup(var.cluster_autoscaling, "max_unavailable", 0) : null

          dynamic "blue_green_settings" {
            for_each = lookup(var.cluster_autoscaling, "strategy", "SURGE") == "BLUE_GREEN" ? [1] : []
            content {
              node_pool_soak_duration = lookup(var.cluster_autoscaling, "node_pool_soak_duration", null)

              standard_rollout_policy {
                batch_soak_duration = lookup(var.cluster_autoscaling, "batch_soak_duration", null)
                batch_percentage    = lookup(var.cluster_autoscaling, "batch_percentage", null)
                batch_node_count    = lookup(var.cluster_autoscaling, "batch_node_count", null)
              }
            }
          }
        }

        shielded_instance_config {
          enable_secure_boot          = lookup(var.cluster_autoscaling, "enable_secure_boot", false)
          enable_integrity_monitoring = lookup(var.cluster_autoscaling, "enable_integrity_monitoring", true)
        }

        min_cpu_platform = lookup(var.cluster_autoscaling, "min_cpu_platform", "")

        image_type = lookup(var.cluster_autoscaling, "image_type", "COS_CONTAINERD")
      }
    }
    autoscaling_profile = var.cluster_autoscaling.autoscaling_profile != null ? var.cluster_autoscaling.autoscaling_profile : "BALANCED"
    dynamic "resource_limits" {
      for_each = local.autoscaling_resource_limits
      content {
        resource_type = resource_limits.value["resource_type"]
        minimum       = resource_limits.value["minimum"]
        maximum       = resource_limits.value["maximum"]
      }
    }
  }
  vertical_pod_autoscaling {
    enabled = var.enable_vertical_pod_autoscaling
  }
  default_max_pods_per_node = var.default_max_pods_per_node
  enable_shielded_nodes     = var.enable_shielded_nodes

  dynamic "binary_authorization" {
    for_each = var.enable_binary_authorization ? [var.enable_binary_authorization] : []
    content {
      evaluation_mode = "PROJECT_SINGLETON_POLICY_ENFORCE"
    }
  }

  dynamic "identity_service_config" {
    for_each = var.enable_identity_service != null ? [var.enable_identity_service] : []
    content {
      enabled = identity_service_config.value
    }
  }

  enable_kubernetes_alpha     = var.enable_kubernetes_alpha
  enable_tpu                  = var.enable_tpu
  enable_intranode_visibility = var.enable_intranode_visibility

  dynamic "pod_security_policy_config" {
    for_each = var.enable_pod_security_policy ? [var.enable_pod_security_policy] : []
    content {
      enabled = pod_security_policy_config.value
    }
  }

  enable_l4_ilb_subsetting = var.enable_l4_ilb_subsetting

  disable_l4_lb_firewall_reconciliation = var.disable_l4_lb_firewall_reconciliation

  enable_multi_networking = var.enable_multi_networking

  enable_cilium_clusterwide_network_policy = var.enable_cilium_clusterwide_network_policy

  in_transit_encryption_config = var.in_transit_encryption_config

  dynamic "anonymous_authentication_config" {
    for_each = var.anonymous_authentication_config_mode != null ? [1] : []
    content {
      mode = var.anonymous_authentication_config_mode
    }
  }

  dynamic "network_performance_config" {
    for_each = var.total_egress_bandwidth_tier != null ? [1] : []
    content {
      total_egress_bandwidth_tier = var.total_egress_bandwidth_tier
    }
  }

  dynamic "rbac_binding_config" {
    for_each = var.rbac_binding_config.enable_insecure_binding_system_unauthenticated != null || var.rbac_binding_config.enable_insecure_binding_system_authenticated != null ? [var.rbac_binding_config] : []
    content {
      enable_insecure_binding_system_unauthenticated = rbac_binding_config.value["enable_insecure_binding_system_unauthenticated"]
      enable_insecure_binding_system_authenticated   = rbac_binding_config.value["enable_insecure_binding_system_authenticated"]
    }
  }

  dynamic "secret_manager_config" {
    for_each = var.enable_secret_manager_addon ? [var.enable_secret_manager_addon] : []
    content {
      enabled = secret_manager_config.value
    }
  }

  dynamic "secret_sync_config" {
    for_each = var.enable_secret_sync ? [true] : []
    content {
      enabled = true
    }
  }

  dynamic "managed_machine_learning_diagnostics_config" {
    for_each = var.enable_managed_machine_learning_diagnostics != null ? [1] : []
    content {
      enabled = var.enable_managed_machine_learning_diagnostics
    }
  }

  dynamic "pod_autoscaling" {
    for_each = length(var.hpa_profile) > 0 ? [1] : []
    content {
      hpa_profile = var.hpa_profile
    }
  }

  dynamic "enterprise_config" {
    for_each = var.enterprise_config != null ? [1] : []
    content {
      desired_tier = var.enterprise_config
    }
  }

  enable_fqdn_network_policy = var.enable_fqdn_network_policy
  dynamic "master_authorized_networks_config" {
    for_each = var.enable_private_endpoint || var.gcp_public_cidrs_access_enabled != null || length(var.master_authorized_networks) > 0 ? [true] : []
    content {
      gcp_public_cidrs_access_enabled = var.gcp_public_cidrs_access_enabled
      dynamic "cidr_blocks" {
        for_each = var.master_authorized_networks
        content {
          cidr_block   = lookup(cidr_blocks.value, "cidr_block", "")
          display_name = lookup(cidr_blocks.value, "display_name", "")
        }
      }
    }
  }

  dynamic "node_pool_auto_config" {
    for_each = (var.cluster_autoscaling.enabled && (length(var.network_tags) > 0 || var.add_cluster_firewall_rules)) || (local.autoscaling_or_compute_class_enabled && (length(var.resource_manager_tags) > 0 || local.node_pools_cgroup_mode["all"] != "")) ? [1] : []
    content {
      # The API accepts network tags only with node auto-provisioning (or Autopilot), not with only the default compute class
      dynamic "network_tags" {
        for_each = var.cluster_autoscaling.enabled && (length(var.network_tags) > 0 || var.add_cluster_firewall_rules) ? [1] : []
        content {
          tags = var.add_cluster_firewall_rules ? (concat(var.network_tags, [local.cluster_network_tag])) : var.network_tags
        }
      }

      resource_manager_tags = length(var.resource_manager_tags) > 0 ? var.resource_manager_tags : null

      dynamic "linux_node_config" {
        for_each = local.node_pools_cgroup_mode["all"] != "" ? [1] : []
        content {
          cgroup_mode = local.node_pools_cgroup_mode["all"]
        }
      }
    }
  }

  master_auth {
    client_certificate_config {
      issue_client_certificate = var.issue_client_certificate
    }
  }

  dynamic "service_external_ips_config" {
    for_each = var.service_external_ips == null ? [] : [var.service_external_ips]
    content {
      enabled = service_external_ips_config.value
    }
  }

  addons_config {
    http_load_balancing {
      disabled = !var.http_load_balancing
    }

    horizontal_pod_autoscaling {
      disabled = !var.horizontal_pod_autoscaling
    }

    gcp_filestore_csi_driver_config {
      enabled = var.filestore_csi_driver
    }

    dynamic "lustre_csi_driver_config" {
      for_each = var.lustre_csi_driver == null ? [] : ["lustre_csi_driver_config"]
      content {
        enabled                   = var.lustre_csi_driver
        enable_legacy_lustre_port = var.enable_legacy_lustre_port
      }
    }

    network_policy_config {
      disabled = !var.network_policy
    }

    dns_cache_config {
      enabled = var.dns_cache
    }

    dynamic "gce_persistent_disk_csi_driver_config" {
      for_each = local.cluster_gce_pd_csi_config

      content {
        enabled = gce_persistent_disk_csi_driver_config.value.enabled
      }
    }

    config_connector_config {
      enabled = var.config_connector
    }

    dynamic "gcs_fuse_csi_driver_config" {
      for_each = local.gcs_fuse_csi_driver_config

      content {
        enabled = gcs_fuse_csi_driver_config.value.enabled
      }
    }

    dynamic "gke_backup_agent_config" {
      for_each = local.gke_backup_agent_config

      content {
        enabled = gke_backup_agent_config.value.enabled
      }
    }

    dynamic "agent_sandbox_config" {
      for_each = var.agent_sandbox_enabled != null ? [1] : []
      content {
        enabled = var.agent_sandbox_enabled
      }
    }

    dynamic "stateful_ha_config" {
      for_each = local.stateful_ha_config

      content {
        enabled = stateful_ha_config.value.enabled
      }
    }

    dynamic "ray_operator_config" {
      for_each = local.ray_operator_config

      content {

        enabled = ray_operator_config.value.enabled

        ray_cluster_logging_config {
          enabled = ray_operator_config.value.logging_enabled
        }
        ray_cluster_monitoring_config {
          enabled = ray_operator_config.value.monitoring_enabled
        }
      }
    }

    dynamic "parallelstore_csi_driver_config" {
      for_each = local.parallelstore_csi_driver_config

      content {
        enabled = parallelstore_csi_driver_config.value.enabled
      }
    }

    dynamic "cloudrun_config" {
      for_each = local.cluster_cloudrun_config

      content {
        disabled = cloudrun_config.value.disabled
      }
    }
  }

  datapath_provider = var.datapath_provider

  networking_mode = "VPC_NATIVE"

  protect_config {
    workload_config {
      audit_mode = var.workload_config_audit_mode
    }
    workload_vulnerability_mode = var.workload_vulnerability_mode
  }

  dynamic "security_posture_config" {
    for_each = var.security_posture_mode != null || var.security_posture_vulnerability_mode != null ? [1] : []
    content {
      mode               = var.security_posture_mode
      vulnerability_mode = var.security_posture_vulnerability_mode
    }
  }

  dynamic "user_managed_keys_config" {
    for_each = var.user_managed_keys_config != null ? [var.user_managed_keys_config] : []
    content {
      aggregation_ca                    = user_managed_keys_config.value.aggregation_ca
      cluster_ca                        = user_managed_keys_config.value.cluster_ca
      control_plane_disk_encryption_key = user_managed_keys_config.value.control_plane_disk_encryption_key
      etcd_api_ca                       = user_managed_keys_config.value.etcd_api_ca
      etcd_peer_ca                      = user_managed_keys_config.value.etcd_peer_ca
      gkeops_etcd_backup_encryption_key = user_managed_keys_config.value.gkeops_etcd_backup_encryption_key
      service_account_signing_keys      = user_managed_keys_config.value.service_account_signing_keys
      service_account_verification_keys = user_managed_keys_config.value.service_account_verification_keys
    }
  }

  dynamic "fleet" {
    for_each = var.fleet_project != null ? [1] : []
    content {
      project = var.fleet_project
    }
  }

  ip_allocation_policy {
    cluster_secondary_range_name  = var.ip_range_pods
    services_secondary_range_name = var.ip_range_services
    dynamic "auto_ipam_config" {
      for_each = var.auto_ipam_enabled != null ? [1] : []
      content {
        enabled = var.auto_ipam_enabled
      }
    }
    dynamic "additional_pod_ranges_config" {
      for_each = length(var.additional_ip_range_pods) != 0 ? [1] : []
      content {
        pod_range_names = var.additional_ip_range_pods
      }
    }
    dynamic "additional_ip_ranges_config" {
      for_each = var.additional_ip_ranges_config
      content {
        subnetwork           = additional_ip_ranges_config.value.subnetwork
        pod_ipv4_range_names = additional_ip_ranges_config.value.pod_ipv4_range_names
      }
    }
    dynamic "network_tier_config" {
      for_each = var.network_tier_config != null ? [1] : []
      content {
        network_tier = var.network_tier_config
      }
    }
    stack_type = var.stack_type
  }

  maintenance_policy {
    dynamic "recurring_window" {
      for_each = local.cluster_maintenance_window_is_recurring
      content {
        start_time = var.maintenance_start_time
        end_time   = var.maintenance_end_time
        recurrence = var.maintenance_recurrence
      }
    }

    dynamic "daily_maintenance_window" {
      for_each = local.cluster_maintenance_window_is_daily
      content {
        start_time = var.maintenance_start_time
      }
    }

    dynamic "maintenance_exclusion" {
      for_each = var.maintenance_exclusions
      content {
        exclusion_name = maintenance_exclusion.value.name
        start_time     = maintenance_exclusion.value.start_time
        end_time       = maintenance_exclusion.value.end_time

        dynamic "exclusion_options" {
          for_each = maintenance_exclusion.value.exclusion_scope == null ? [] : [maintenance_exclusion.value.exclusion_scope]
          content {
            scope             = exclusion_options.value
            end_time_behavior = maintenance_exclusion.value.exclusion_end_time_behavior
          }
        }
      }
    }

    dynamic "disruption_budget" {
      for_each = var.maintenance_disruption_budget == null ? [] : [var.maintenance_disruption_budget]
      content {
        minor_version_disruption_interval = disruption_budget.value.minor_version_disruption_interval
        patch_version_disruption_interval = disruption_budget.value.patch_version_disruption_interval
      }
    }
  }

  lifecycle {
    precondition {
      condition     = var.ip_range_services == null && var.kubernetes_version != "latest" ? tonumber(split(".", var.kubernetes_version)[0]) >= 1 && tonumber(split(".", var.kubernetes_version)[1]) >= 29 : true
      error_message = "Setting ip_range_services is required for this GKE version. Please set ip_range_services or use kubernetes_version 1.29 or later."
    }

    ignore_changes = [node_pool, initial_node_count, resource_labels["asmv"]]
  }

  dynamic "dns_config" {
    for_each = !(var.cluster_dns_provider == "PROVIDER_UNSPECIFIED" && var.cluster_dns_scope == "DNS_SCOPE_UNSPECIFIED" && var.cluster_dns_domain == "") ? [1] : []
    content {
      additive_vpc_scope_dns_domain = var.additive_vpc_scope_dns_domain
      cluster_dns                   = var.cluster_dns_provider
      cluster_dns_scope             = var.cluster_dns_scope
      cluster_dns_domain            = var.cluster_dns_domain
    }
  }

  timeouts {
    create = lookup(var.timeouts, "create", "45m")
    update = lookup(var.timeouts, "update", "45m")
    delete = lookup(var.timeouts, "delete", "45m")
  }
  dynamic "node_pool" {
    for_each = var.skip_default_node_pool ? [] : [1]
    content {
      name               = "default-pool"
      initial_node_count = var.initial_node_count

      management {
        auto_repair  = lookup(var.cluster_autoscaling, "auto_repair", true)
        auto_upgrade = lookup(var.cluster_autoscaling, "auto_upgrade", true)
      }

      node_config {
        image_type                  = lookup(local.head_node_pool, "image_type", "COS_CONTAINERD")
        machine_type                = lookup(local.head_node_pool, "machine_type", "e2-medium")
        min_cpu_platform            = lookup(local.head_node_pool, "min_cpu_platform", "")
        enable_confidential_storage = lookup(local.head_node_pool, "enable_confidential_storage", false)
        disk_type                   = lookup(local.head_node_pool, "disk_type", null)

        dynamic "boot_disk" {
          for_each = lookup(local.head_node_pool, "provisioned_iops", null) != null || lookup(local.head_node_pool, "provisioned_throughput", null) != null ? [1] : []
          content {
            provisioned_iops       = lookup(local.head_node_pool, "provisioned_iops", null)
            provisioned_throughput = lookup(local.head_node_pool, "provisioned_throughput", null)
          }
        }

        dynamic "gcfs_config" {
          for_each = lookup(local.head_node_pool, "enable_gcfs", null) != null ? [local.head_node_pool.enable_gcfs] : []
          content {
            enabled = gcfs_config.value
          }
        }

        dynamic "gvnic" {
          for_each = lookup(local.head_node_pool, "enable_gvnic", false) ? [true] : []
          content {
            enabled = gvnic.value
          }
        }

        dynamic "fast_socket" {
          for_each = lookup(local.head_node_pool, "enable_fast_socket", null) != null ? [local.head_node_pool.enable_fast_socket] : []
          content {
            enabled = fast_socket.value
          }
        }

        dynamic "kubelet_config" {
          for_each = length(setintersection(
            keys(local.head_node_pool),
            ["cpu_manager_policy", "cpu_cfs_quota", "cpu_cfs_quota_period", "insecure_kubelet_readonly_port_enabled", "pod_pids_limit", "container_log_max_size", "container_log_max_files", "image_gc_low_threshold_percent", "image_gc_high_threshold_percent", "image_minimum_gc_age", "image_maximum_gc_age", "allowed_unsafe_sysctls", "shutdown_grace_period_seconds", "shutdown_grace_period_critical_pods_seconds", "single_process_oom_kill"]
          )) != 0 || var.insecure_kubelet_readonly_port_enabled != null ? [1] : []

          content {
            cpu_manager_policy                          = lookup(local.head_node_pool, "cpu_manager_policy", "static")
            cpu_cfs_quota                               = lookup(local.head_node_pool, "cpu_cfs_quota", null)
            cpu_cfs_quota_period                        = lookup(local.head_node_pool, "cpu_cfs_quota_period", null)
            insecure_kubelet_readonly_port_enabled      = lookup(local.head_node_pool, "insecure_kubelet_readonly_port_enabled", var.insecure_kubelet_readonly_port_enabled) != null ? upper(tostring(lookup(local.head_node_pool, "insecure_kubelet_readonly_port_enabled", var.insecure_kubelet_readonly_port_enabled))) : null
            pod_pids_limit                              = lookup(local.head_node_pool, "pod_pids_limit", null)
            container_log_max_size                      = lookup(local.head_node_pool, "container_log_max_size", null)
            container_log_max_files                     = lookup(local.head_node_pool, "container_log_max_files", null)
            image_gc_low_threshold_percent              = lookup(local.head_node_pool, "image_gc_low_threshold_percent", null)
            image_gc_high_threshold_percent             = lookup(local.head_node_pool, "image_gc_high_threshold_percent", null)
            image_minimum_gc_age                        = lookup(local.head_node_pool, "image_minimum_gc_age", null)
            image_maximum_gc_age                        = lookup(local.head_node_pool, "image_maximum_gc_age", null)
            allowed_unsafe_sysctls                      = lookup(local.head_node_pool, "allowed_unsafe_sysctls", null) == null ? null : [for s in split(",", lookup(local.head_node_pool, "allowed_unsafe_sysctls", null)) : trimspace(s)]
            shutdown_grace_period_seconds               = lookup(local.head_node_pool, "shutdown_grace_period_seconds", null)
            shutdown_grace_period_critical_pods_seconds = lookup(local.head_node_pool, "shutdown_grace_period_critical_pods_seconds", null)
            single_process_oom_kill                     = lookup(local.head_node_pool, "single_process_oom_kill", null)
          }
        }

        dynamic "sole_tenant_config" {
          # node_affinity is currently the only member of sole_tenant_config
          for_each = lookup(local.head_node_pool, "node_affinity", null) != null ? [true] : []
          content {
            dynamic "node_affinity" {
              for_each = lookup(local.head_node_pool, "node_affinity", null) != null ? [lookup(local.head_node_pool, "node_affinity", null)] : []
              content {
                key      = lookup(jsondecode(node_affinity.value), "key", null)
                operator = lookup(jsondecode(node_affinity.value), "operator", null)
                values   = lookup(jsondecode(node_affinity.value), "values", [])
              }
            }
          }
        }

        service_account = lookup(local.head_node_pool, "service_account", local.service_account)

        tags = concat(
          lookup(local.node_pools_tags, "default_values", [true, true])[0] ? [local.cluster_network_tag] : [],
          lookup(local.node_pools_tags, "default_values", [true, true])[1] ? ["${local.cluster_network_tag}-default-pool"] : [],
          lookup(local.node_pools_tags, "all", []),
          length(var.node_pools) > 0 ? lookup(local.node_pools_tags, local.head_node_pool.name, []) : [],
        )

        logging_variant = lookup(local.head_node_pool, "logging_variant", "DEFAULT")

        dynamic "workload_metadata_config" {
          for_each = local.cluster_node_metadata_config

          content {
            mode = workload_metadata_config.value.mode
          }
        }

        metadata = local.node_pools_metadata["all"]

        dynamic "sandbox_config" {
          for_each = tobool((lookup(local.head_node_pool, "sandbox_enabled", var.sandbox_enabled))) ? ["gvisor"] : []
          content {
            sandbox_type = sandbox_config.value
          }
        }

        boot_disk_kms_key = lookup(local.head_node_pool, "boot_disk_kms_key", var.boot_disk_kms_key)

        storage_pools = lookup(local.head_node_pool, "storage_pools", null) != null ? [local.head_node_pool.storage_pools] : []

        shielded_instance_config {
          enable_secure_boot          = lookup(local.head_node_pool, "enable_secure_boot", false)
          enable_integrity_monitoring = lookup(local.head_node_pool, "enable_integrity_monitoring", true)
        }

        local_ssd_encryption_mode = lookup(local.head_node_pool, "local_ssd_encryption_mode", null)
        max_run_duration          = lookup(local.head_node_pool, "max_run_duration", null)
        flex_start                = lookup(local.head_node_pool, "flex_start", null)
      }
    }
  }

  dynamic "resource_usage_export_config" {
    for_each = var.resource_usage_export_dataset_id != "" ? [{
      enable_network_egress_metering       = var.enable_network_egress_export
      enable_resource_consumption_metering = var.enable_resource_consumption_export
      dataset_id                           = var.resource_usage_export_dataset_id
    }] : []

    content {
      enable_network_egress_metering       = resource_usage_export_config.value.enable_network_egress_metering
      enable_resource_consumption_metering = resource_usage_export_config.value.enable_resource_consumption_metering
      bigquery_destination {
        dataset_id = resource_usage_export_config.value.dataset_id
      }
    }
  }

  dynamic "private_cluster_config" {
    for_each = var.enable_private_nodes ? [{
      enable_private_nodes        = var.enable_private_nodes,
      enable_private_endpoint     = var.enable_private_endpoint
      master_ipv4_cidr_block      = var.master_ipv4_cidr_block
      private_endpoint_subnetwork = var.private_endpoint_subnetwork
    }] : []

    content {
      enable_private_endpoint     = private_cluster_config.value.enable_private_endpoint
      enable_private_nodes        = private_cluster_config.value.enable_private_nodes
      master_ipv4_cidr_block      = var.private_endpoint_subnetwork == null ? private_cluster_config.value.master_ipv4_cidr_block : null
      private_endpoint_subnetwork = private_cluster_config.value.private_endpoint_subnetwork
      dynamic "master_global_access_config" {
        for_each = var.master_global_access_enabled && var.enable_private_endpoint ? [var.master_global_access_enabled] : []
        content {
          enabled = master_global_access_config.value
        }
      }
    }
  }

  dynamic "control_plane_endpoints_config" {
    for_each = var.dns_allow_external_traffic != null || var.dns_enable_k8s_tokens_via_dns != null || var.ip_endpoints_enabled != null ? [1] : []
    content {
      dynamic "dns_endpoint_config" {
        for_each = var.dns_allow_external_traffic != null || var.dns_enable_k8s_tokens_via_dns != null ? [1] : []
        content {
          allow_external_traffic    = var.dns_allow_external_traffic
          enable_k8s_tokens_via_dns = var.dns_enable_k8s_tokens_via_dns
        }
      }
      dynamic "ip_endpoints_config" {
        for_each = var.ip_endpoints_enabled != null ? [1] : []
        content {
          enabled = var.ip_endpoints_enabled
        }
      }
    }
  }

  remove_default_node_pool = var.skip_default_node_pool ? null : var.remove_default_node_pool

  dynamic "database_encryption" {
    for_each = var.database_encryption

    content {
      key_name = database_encryption.value.key_name
      state    = database_encryption.value.state
    }
  }

  dynamic "workload_identity_config" {
    for_each = local.cluster_workload_identity_config

    content {
      workload_pool = workload_identity_config.value.workload_pool
    }
  }

  dynamic "mesh_certificates" {
    for_each = local.cluster_mesh_certificates_config

    content {
      enable_certificates = mesh_certificates.value.enable_certificates
    }
  }

  dynamic "authenticator_groups_config" {
    for_each = local.cluster_authenticator_security_group
    content {
      security_group = authenticator_groups_config.value.security_group
    }
  }

  notification_config {
    pubsub {
      enabled = var.notification_config_topic != "" ? true : false
      topic   = var.notification_config_topic

      dynamic "filter" {
        for_each = length(var.notification_filter_event_type) > 0 ? [1] : []
        content {
          event_type = var.notification_filter_event_type
        }
      }
    }
  }

  node_pool_defaults {
    node_config_defaults {
      logging_variant = var.logging_variant
      gcfs_config {
        enabled = var.enable_gcfs
      }
      insecure_kubelet_readonly_port_enabled = var.insecure_kubelet_readonly_port_enabled != null ? upper(tostring(var.insecure_kubelet_readonly_port_enabled)) : null

      dynamic "containerd_config" {
        for_each = var.containerd_registry_hosts == null ? [] : [var.containerd_registry_hosts]
        content {
          dynamic "registry_hosts" {
            for_each = containerd_config.value
            content {
              server = registry_hosts.value.server

              dynamic "hosts" {
                for_each = registry_hosts.value.hosts
                content {
                  host          = hosts.value.host
                  capabilities  = hosts.value.capabilities
                  override_path = hosts.value.override_path
                  dial_timeout  = hosts.value.dial_timeout

                  dynamic "header" {
                    for_each = hosts.value.header
                    content {
                      key   = header.value.key
                      value = header.value.value
                    }
                  }

                  dynamic "ca" {
                    for_each = hosts.value.ca
                    content {
                      gcp_secret_manager_secret_uri = ca.value.gcp_secret_manager_secret_uri
                    }
                  }

                  dynamic "client" {
                    for_each = hosts.value.client
                    content {
                      cert {
                        gcp_secret_manager_secret_uri = client.value.cert.gcp_secret_manager_secret_uri
                      }

                      dynamic "key" {
                        for_each = client.value.key == null ? [] : [client.value.key]
                        content {
                          gcp_secret_manager_secret_uri = key.value.gcp_secret_manager_secret_uri
                        }
                      }
                    }
                  }
                }
              }
            }
          }
        }
      }
    }
  }

  depends_on = [google_project_iam_member.service_agent]
}
/******************************************
  Create Container Cluster node pools
 *****************************************/
locals {
  force_node_pool_recreation_resources = [
    "accelerator_count",
    "accelerator_type",
    "gpu_partition_size",
    "gpu_driver_version",
    "gpu_sharing_strategy",
    "max_shared_clients_per_gpu",
    "enable_secure_boot",
    "enable_integrity_monitoring",
    "local_ssd_count",
    "local_ssd_ephemeral_count",
    "placement_policy",
    "policy_name",
    "tpu_topology",
    "max_pods_per_node",
    "min_cpu_platform",
    "pod_range",
    "subnetwork",
    "preemptible",
    "spot",
    "service_account",
    "boot_disk_kms_key",
    "queued_provisioning",
    "enable_confidential_storage",
    "confidential_instance_type",
    "consume_reservation_type",
    "reservation_affinity_key",
    "reservation_affinity_values",
    "secondary_boot_disk",
    "local_ssd_encryption_mode",
    "max_run_duration",
    "flex_start",
    "local_ssd_ephemeral_storage_count",
    "ephemeral_storage_local_ssd_data_cache_count",
    "pod_cidr_overprovision_disabled",
  ]
}

# This keepers list is based on the terraform google provider schemaNodeConfig
# resources where "ForceNew" is "true". schemaNodeConfig can be found in resource_container_node_pool.go at
# https://github.com/hashicorp/terraform-provider-google/blob/main/google/services/container/resource_container_node_pool.go and node_config.go at
# https://github.com/hashicorp/terraform-provider-google/blob/main/google/services/container/node_config.go
resource "random_id" "name" {
  for_each    = merge(local.node_pools, local.windows_node_pools)
  byte_length = 2
  prefix      = "${each.key}-"
  keepers = merge(
    {
      for keeper in local.force_node_pool_recreation_resources : keeper => lookup(each.value, keeper, "")
      if contains(keys(each.value), keeper) && (keeper != "confidential_instance_type" || lookup(each.value, keeper, null) != null)
    },
    {
      taints = join(",",
        sort(
          flatten(
            concat(
              [for all_taints in local.node_pools_taints["all"] : "all/${all_taints.key}/${all_taints.value}/${all_taints.effect}"],
              [for each_pool_taint in local.node_pools_taints[each.value["name"]] : "${each.value["name"]}/${each_pool_taint.key}/${each_pool_taint.value}/${each_pool_taint.effect}"],
            )
          )
        )
      )
    },
    {
      metadata = join(",",
        sort(
          concat(
            keys(local.node_pools_metadata["all"]),
            values(local.node_pools_metadata["all"]),
            keys(local.node_pools_metadata[each.value["name"]]),
            values(local.node_pools_metadata[each.value["name"]])
          )
        )
      )
    },
    {
      oauth_scopes = join(",",
        sort(
          concat(
            local.node_pools_oauth_scopes["all"],
            local.node_pools_oauth_scopes[each.value["name"]]
          )
        )
      )
    }
  )
}

resource "google_container_node_pool" "pools" {
  provider = google-beta
  for_each = local.node_pools
  name     = { for k, v in random_id.name : k => v.hex }[each.key]
  project  = var.project_id
  location = local.location
  // use node_locations if provided, defaults to cluster level node_locations if not specified
  node_locations = lookup(each.value, "node_locations", "") != "" ? split(",", each.value["node_locations"]) : null

  cluster = google_container_cluster.primary.name

  version = lookup(each.value, "auto_upgrade", local.default_auto_upgrade) ? "" : lookup(
    each.value,
    "version",
    google_container_cluster.primary.min_master_version,
  )

  initial_node_count = lookup(each.value, "autoscaling", true) ? lookup(
    each.value,
    "initial_node_count",
    lookup(each.value, "min_count", 1)
  ) : null

  max_pods_per_node = lookup(each.value, "max_pods_per_node", null)

  node_count = lookup(each.value, "autoscaling", true) ? null : lookup(each.value, "node_count", 1)

  dynamic "autoscaling" {
    for_each = lookup(each.value, "autoscaling", true) ? [each.value] : []
    content {
      min_node_count       = contains(keys(autoscaling.value), "total_min_count") ? null : lookup(autoscaling.value, "min_count", 1)
      max_node_count       = contains(keys(autoscaling.value), "total_max_count") ? null : lookup(autoscaling.value, "max_count", 100)
      location_policy      = lookup(autoscaling.value, "location_policy", null)
      total_min_node_count = lookup(autoscaling.value, "total_min_count", null)
      total_max_node_count = lookup(autoscaling.value, "total_max_count", null)
    }
  }

  dynamic "placement_policy" {
    for_each = length(lookup(each.value, "placement_policy", "")) > 0 ? [each.value] : []
    content {
      type         = lookup(placement_policy.value, "placement_policy", null)
      policy_name  = lookup(placement_policy.value, "policy_name", null)
      tpu_topology = lookup(placement_policy.value, "tpu_topology", null)
    }
  }

  dynamic "network_config" {
    for_each = length(lookup(each.value, "pod_range", "")) > 0 || lookup(each.value, "enable_private_nodes", null) != null || lookup(each.value, "total_egress_bandwidth_tier", null) != null || lookup(each.value, "pod_cidr_overprovision_disabled", null) != null || lookup(each.value, "subnetwork", null) != null ? [each.value] : []
    content {
      pod_range            = lookup(network_config.value, "pod_range", null)
      enable_private_nodes = lookup(network_config.value, "enable_private_nodes", var.enable_private_nodes)
      subnetwork           = lookup(network_config.value, "subnetwork", null)

      dynamic "network_performance_config" {
        for_each = lookup(network_config.value, "total_egress_bandwidth_tier", "") != "" ? [1] : []
        content {
          total_egress_bandwidth_tier = lookup(network_config.value, "total_egress_bandwidth_tier", null)
        }
      }

      dynamic "pod_cidr_overprovision_config" {
        for_each = lookup(network_config.value, "pod_cidr_overprovision_disabled", null) != null ? [1] : []
        content {
          disabled = lookup(network_config.value, "pod_cidr_overprovision_disabled", null)
        }
      }
    }
  }

  dynamic "node_drain_config" {
    for_each = lookup(each.value, "respect_pdb_during_node_pool_deletion", null) != null ? [each.value] : []
    content {
      respect_pdb_during_node_pool_deletion = lookup(each.value, "respect_pdb_during_node_pool_deletion", null)
    }
  }

  management {
    auto_repair  = lookup(each.value, "auto_repair", true)
    auto_upgrade = lookup(each.value, "auto_upgrade", local.default_auto_upgrade)
  }

  dynamic "upgrade_settings" {
    for_each = contains(["SURGE", "BLUE_GREEN"], lookup(each.value, "strategy", "SURGE")) ? [1] : []
    content {
      strategy        = lookup(each.value, "strategy", "SURGE")
      max_surge       = lookup(each.value, "strategy", "SURGE") == "SURGE" ? lookup(each.value, "max_surge", 1) : null
      max_unavailable = lookup(each.value, "strategy", "SURGE") == "SURGE" ? lookup(each.value, "max_unavailable", 0) : null

      dynamic "blue_green_settings" {
        for_each = lookup(each.value, "strategy", "SURGE") == "BLUE_GREEN" ? [1] : []
        content {
          node_pool_soak_duration = lookup(each.value, "node_pool_soak_duration", null)

          standard_rollout_policy {
            batch_soak_duration = lookup(each.value, "batch_soak_duration", null)
            batch_percentage    = lookup(each.value, "batch_percentage", null)
            batch_node_count    = lookup(each.value, "batch_node_count", null)
          }
        }
      }
    }
  }

  dynamic "queued_provisioning" {
    for_each = lookup(each.value, "queued_provisioning", null) != null ? [true] : []
    content {
      enabled = lookup(each.value, "queued_provisioning", null)
    }
  }

  node_config {
    image_type                  = lookup(each.value, "image_type", "COS_CONTAINERD")
    machine_type                = lookup(each.value, "machine_type", "e2-medium")
    min_cpu_platform            = lookup(each.value, "min_cpu_platform", "")
    enable_confidential_storage = lookup(each.value, "enable_confidential_storage", false)
    dynamic "gcfs_config" {
      for_each = lookup(each.value, "enable_gcfs", null) != null ? [each.value.enable_gcfs] : []
      content {
        enabled = gcfs_config.value
      }
    }
    dynamic "gvnic" {
      for_each = lookup(each.value, "enable_gvnic", false) ? [true] : []
      content {
        enabled = gvnic.value
      }
    }
    dynamic "fast_socket" {
      for_each = lookup(each.value, "enable_fast_socket", null) != null ? [each.value.enable_fast_socket] : []
      content {
        enabled = fast_socket.value
      }
    }
    dynamic "reservation_affinity" {
      for_each = lookup(each.value, "queued_provisioning", false) || lookup(each.value, "consume_reservation_type", "") != "" ? [each.value] : []
      content {
        consume_reservation_type = lookup(reservation_affinity.value, "queued_provisioning", false) ? "NO_RESERVATION" : lookup(reservation_affinity.value, "consume_reservation_type", null)
        key                      = lookup(reservation_affinity.value, "reservation_affinity_key", null)
        values                   = lookup(reservation_affinity.value, "reservation_affinity_values", null) == null ? null : [for s in split(",", lookup(reservation_affinity.value, "reservation_affinity_values", null)) : trimspace(s)]
      }
    }
    labels = merge(
      lookup(lookup(local.node_pools_labels, "default_values", {}), "cluster_name", true) ? { "cluster_name" = var.name } : {},
      lookup(lookup(local.node_pools_labels, "default_values", {}), "node_pool", true) ? { "node_pool" = each.value["name"] } : {},
      local.node_pools_labels["all"],
      local.node_pools_labels[each.value["name"]],
    )
    resource_labels = merge(
      local.node_pools_resource_labels["all"],
      local.node_pools_resource_labels[each.value["name"]],
    )
    resource_manager_tags = merge(
      local.node_pools_resource_manager_tags["all"],
      local.node_pools_resource_manager_tags[each.value["name"]],
    )
    metadata = merge(
      lookup(lookup(local.node_pools_metadata, "default_values", {}), "cluster_name", var.enable_default_node_pools_metadata) ? { "cluster_name" = var.name } : {},
      lookup(lookup(local.node_pools_metadata, "default_values", {}), "node_pool", var.enable_default_node_pools_metadata) ? { "node_pool" = each.value["name"] } : {},
      local.node_pools_metadata["all"],
      local.node_pools_metadata[each.value["name"]],
      {
        "disable-legacy-endpoints" = var.disable_legacy_metadata_endpoints
      },
    )
    dynamic "taint" {
      for_each = concat(
        local.node_pools_taints["all"],
        local.node_pools_taints[each.value["name"]],
      )
      content {
        effect = taint.value.effect
        key    = taint.value.key
        value  = taint.value.value
      }
    }
    tags = concat(
      lookup(local.node_pools_tags, "default_values", [true, true])[0] ? [local.cluster_network_tag] : [],
      lookup(local.node_pools_tags, "default_values", [true, true])[1] ? ["${local.cluster_network_tag}-${each.value["name"]}"] : [],
      local.node_pools_tags["all"],
      local.node_pools_tags[each.value["name"]],
    )

    logging_variant = lookup(each.value, "logging_variant", "DEFAULT")

    local_ssd_count = lookup(each.value, "local_ssd_count", 0)
    disk_size_gb    = lookup(each.value, "disk_size_gb", 100)
    disk_type       = lookup(each.value, "disk_type", "pd-standard")

    dynamic "boot_disk" {
      for_each = lookup(each.value, "provisioned_iops", null) != null || lookup(each.value, "provisioned_throughput", null) != null ? [1] : []
      content {
        provisioned_iops       = lookup(each.value, "provisioned_iops", null)
        provisioned_throughput = lookup(each.value, "provisioned_throughput", null)
      }
    }

    dynamic "ephemeral_storage_local_ssd_config" {
      for_each = lookup(each.value, "local_ssd_ephemeral_storage_count", 0) > 0 || lookup(each.value, "ephemeral_storage_local_ssd_data_cache_count", 0) > 0 ? [1] : []
      content {
        local_ssd_count  = lookup(each.value, "local_ssd_ephemeral_storage_count", 0)
        data_cache_count = lookup(each.value, "ephemeral_storage_local_ssd_data_cache_count", 0)
      }
    }
    dynamic "ephemeral_storage_config" {
      for_each = lookup(each.value, "local_ssd_ephemeral_count", 0) > 0 ? [each.value.local_ssd_ephemeral_count] : []
      content {
        local_ssd_count = ephemeral_storage_config.value
      }
    }

    dynamic "local_nvme_ssd_block_config" {
      for_each = lookup(each.value, "local_nvme_ssd_count", 0) > 0 ? [each.value.local_nvme_ssd_count] : []
      content {
        local_ssd_count = local_nvme_ssd_block_config.value
      }
    }

    # Supports a single secondary boot disk because `map(any)` must have the same values type.
    dynamic "secondary_boot_disks" {
      for_each = lookup(each.value, "secondary_boot_disk", "") != "" ? [each.value.secondary_boot_disk] : []
      content {
        disk_image = secondary_boot_disks.value
        mode       = lookup(each.value, "secondary_boot_disk_mode", "CONTAINER_IMAGE_CACHE")
      }
    }

    service_account = lookup(
      each.value,
      "service_account",
      local.service_account,
    )
    preemptible = lookup(each.value, "preemptible", false)
    spot        = lookup(each.value, "spot", false)

    oauth_scopes = concat(
      local.node_pools_oauth_scopes["all"],
      local.node_pools_oauth_scopes[each.value["name"]],
    )

    dynamic "guest_accelerator" {
      for_each = lookup(each.value, "accelerator_count", 0) > 0 ? [1] : []
      content {
        type               = lookup(each.value, "accelerator_type", "")
        count              = lookup(each.value, "accelerator_count", 0)
        gpu_partition_size = lookup(each.value, "gpu_partition_size", null)

        dynamic "gpu_driver_installation_config" {
          for_each = lookup(each.value, "gpu_driver_version", "") != "" ? [1] : []
          content {
            gpu_driver_version = lookup(each.value, "gpu_driver_version", "")
          }
        }

        dynamic "gpu_sharing_config" {
          for_each = lookup(each.value, "gpu_sharing_strategy", "") != "" ? [1] : []
          content {
            gpu_sharing_strategy       = lookup(each.value, "gpu_sharing_strategy", "")
            max_shared_clients_per_gpu = lookup(each.value, "max_shared_clients_per_gpu", 2)
          }
        }
      }
    }

    dynamic "advanced_machine_features" {
      for_each = lookup(each.value, "threads_per_core", null) != null || lookup(each.value, "enable_nested_virtualization", null) != null || lookup(each.value, "performance_monitoring_unit", null) != null ? [1] : []
      content {
        threads_per_core             = lookup(each.value, "threads_per_core", 0)
        enable_nested_virtualization = lookup(each.value, "enable_nested_virtualization", null)
        performance_monitoring_unit  = lookup(each.value, "performance_monitoring_unit", null)
      }
    }

    dynamic "workload_metadata_config" {
      for_each = local.cluster_node_metadata_config

      content {
        mode = lookup(each.value, "node_metadata", workload_metadata_config.value.mode)
      }
    }

    dynamic "kubelet_config" {
      for_each = length(setintersection(
        keys(each.value),
        ["cpu_manager_policy", "cpu_cfs_quota", "cpu_cfs_quota_period", "insecure_kubelet_readonly_port_enabled", "pod_pids_limit", "container_log_max_size", "container_log_max_files", "image_gc_low_threshold_percent", "image_gc_high_threshold_percent", "image_minimum_gc_age", "image_maximum_gc_age", "allowed_unsafe_sysctls", "shutdown_grace_period_seconds", "shutdown_grace_period_critical_pods_seconds", "single_process_oom_kill"]
      )) != 0 ? [1] : []

      content {
        cpu_manager_policy                          = lookup(each.value, "cpu_manager_policy", "static")
        cpu_cfs_quota                               = lookup(each.value, "cpu_cfs_quota", null)
        cpu_cfs_quota_period                        = lookup(each.value, "cpu_cfs_quota_period", null)
        insecure_kubelet_readonly_port_enabled      = lookup(each.value, "insecure_kubelet_readonly_port_enabled", null) != null ? upper(tostring(each.value.insecure_kubelet_readonly_port_enabled)) : null
        pod_pids_limit                              = lookup(each.value, "pod_pids_limit", null)
        container_log_max_size                      = lookup(each.value, "container_log_max_size", null)
        container_log_max_files                     = lookup(each.value, "container_log_max_files", null)
        image_gc_low_threshold_percent              = lookup(each.value, "image_gc_low_threshold_percent", null)
        image_gc_high_threshold_percent             = lookup(each.value, "image_gc_high_threshold_percent", null)
        image_minimum_gc_age                        = lookup(each.value, "image_minimum_gc_age", null)
        image_maximum_gc_age                        = lookup(each.value, "image_maximum_gc_age", null)
        allowed_unsafe_sysctls                      = lookup(each.value, "allowed_unsafe_sysctls", null) == null ? null : [for s in split(",", lookup(each.value, "allowed_unsafe_sysctls", null)) : trimspace(s)]
        shutdown_grace_period_seconds               = lookup(each.value, "shutdown_grace_period_seconds", null)
        shutdown_grace_period_critical_pods_seconds = lookup(each.value, "shutdown_grace_period_critical_pods_seconds", null)
        single_process_oom_kill                     = lookup(each.value, "single_process_oom_kill", null)
      }
    }

    dynamic "sole_tenant_config" {
      # node_affinity is currently the only member of sole_tenant_config
      for_each = lookup(each.value, "node_affinity", null) != null ? [true] : []
      content {
        dynamic "node_affinity" {
          for_each = lookup(each.value, "node_affinity", null) != null ? [lookup(each.value, "node_affinity", null)] : []
          content {
            key      = lookup(jsondecode(node_affinity.value), "key", null)
            operator = lookup(jsondecode(node_affinity.value), "operator", null)
            values   = lookup(jsondecode(node_affinity.value), "values", [])
          }
        }
      }
    }

    dynamic "sandbox_config" {
      for_each = tobool((lookup(each.value, "sandbox_enabled", var.sandbox_enabled))) ? ["gvisor"] : []
      content {
        sandbox_type = sandbox_config.value
      }
    }

    dynamic "windows_node_config" {
      for_each = lookup(each.value, "windows_node_config_os_version", null) != null ? [true] : []

      content {
        osversion = lookup(each.value, "windows_node_config_os_version", null)
      }
    }

    dynamic "linux_node_config" {
      for_each = length(merge(
        local.node_pools_linux_node_configs_sysctls["all"],
        local.node_pools_linux_node_configs_sysctls[each.value["name"]],
        local.node_pools_cgroup_mode["all"] == "" ? {} : { cgroup = local.node_pools_cgroup_mode["all"] },
        local.node_pools_cgroup_mode[each.value["name"]] == "" ? {} : { cgroup = local.node_pools_cgroup_mode[each.value["name"]] },
        local.node_pools_transparent_hugepage_enabled["all"] == "" ? {} : { transparent_hugepage_enabled = local.node_pools_transparent_hugepage_enabled["all"] },
        local.node_pools_transparent_hugepage_enabled[each.value["name"]] == "" ? {} : { transparent_hugepage_enabled = local.node_pools_transparent_hugepage_enabled[each.value["name"]] },
        local.node_pools_transparent_hugepage_defrag["all"] == "" ? {} : { transparent_hugepage_defrag = local.node_pools_transparent_hugepage_defrag["all"] },
        local.node_pools_transparent_hugepage_defrag[each.value["name"]] == "" ? {} : { transparent_hugepage_defrag = local.node_pools_transparent_hugepage_defrag[each.value["name"]] },
        local.node_pools_hugepage_size_2m["all"] == "" ? {} : { cgroup = local.node_pools_hugepage_size_2m["all"] },
        local.node_pools_hugepage_size_2m[each.value["name"]] == "" ? {} : { cgroup = local.node_pools_hugepage_size_2m[each.value["name"]] },
        local.node_pools_hugepage_size_1g["all"] == "" ? {} : { cgroup = local.node_pools_hugepage_size_1g["all"] },
        local.node_pools_hugepage_size_1g[each.value["name"]] == "" ? {} : { cgroup = local.node_pools_hugepage_size_1g[each.value["name"]] },
      )) != 0 ? [1] : []

      content {
        sysctls = merge(
          local.node_pools_linux_node_configs_sysctls["all"],
          local.node_pools_linux_node_configs_sysctls[each.value["name"]]
        )
        cgroup_mode                  = try(coalesce(local.node_pools_cgroup_mode[each.value["name"]], local.node_pools_cgroup_mode["all"]), null)
        transparent_hugepage_enabled = try(coalesce(local.node_pools_transparent_hugepage_enabled[each.value["name"]], local.node_pools_transparent_hugepage_enabled["all"]), null)
        transparent_hugepage_defrag  = try(coalesce(local.node_pools_transparent_hugepage_defrag[each.value["name"]], local.node_pools_transparent_hugepage_defrag["all"]), null)
        dynamic "hugepages_config" {
          for_each = length(merge(
            local.node_pools_hugepage_size_2m["all"] == "" ? {} : { cgroup = local.node_pools_hugepage_size_2m["all"] },
            local.node_pools_hugepage_size_2m[each.value["name"]] == "" ? {} : { cgroup = local.node_pools_hugepage_size_2m[each.value["name"]] },
            local.node_pools_hugepage_size_1g["all"] == "" ? {} : { cgroup = local.node_pools_hugepage_size_1g["all"] },
            local.node_pools_hugepage_size_1g[each.value["name"]] == "" ? {} : { cgroup = local.node_pools_hugepage_size_1g[each.value["name"]] },
          )) != 0 ? [1] : []

          content {
            hugepage_size_2m = try(coalesce(local.node_pools_hugepage_size_2m[each.value["name"]], local.node_pools_hugepage_size_2m["all"]), null)
            hugepage_size_1g = try(coalesce(local.node_pools_hugepage_size_1g[each.value["name"]], local.node_pools_hugepage_size_1g["all"]), null)
          }
        }
      }
    }

    boot_disk_kms_key = lookup(each.value, "boot_disk_kms_key", "")
    storage_pools     = lookup(each.value, "storage_pools", null) != null ? [each.value.storage_pools] : []

    shielded_instance_config {
      enable_secure_boot          = lookup(each.value, "enable_secure_boot", false)
      enable_integrity_monitoring = lookup(each.value, "enable_integrity_monitoring", true)
    }

    dynamic "confidential_nodes" {
      for_each = lookup(each.value, "enable_confidential_nodes", null) != null || lookup(each.value, "confidential_instance_type", null) != null ? [each.value] : []
      content {
        enabled                    = lookup(confidential_nodes.value, "confidential_instance_type", null) != null ? true : tobool(lookup(confidential_nodes.value, "enable_confidential_nodes", false))
        confidential_instance_type = lookup(confidential_nodes.value, "confidential_instance_type", null)
      }
    }

    local_ssd_encryption_mode = lookup(each.value, "local_ssd_encryption_mode", null)
    max_run_duration          = lookup(each.value, "max_run_duration", null)
    flex_start                = lookup(each.value, "flex_start", null)
  }

  lifecycle {
    ignore_changes = [initial_node_count]

    create_before_destroy = true

    precondition {
      condition     = local.node_pool_confidential_instance_types[each.key] == null || local.cluster_confidential_instance_type == null || local.node_pool_confidential_instance_types[each.key] == local.cluster_confidential_instance_type
      error_message = "Node pool \"${each.key}\" effective confidential node type (${coalesce(local.node_pool_confidential_instance_types[each.key], "none")}) must match the cluster-level confidential node type (${coalesce(local.cluster_confidential_instance_type, "none")})."
    }
  }

  timeouts {
    create = lookup(var.timeouts, "create", "45m")
    update = lookup(var.timeouts, "update", "45m")
    delete = lookup(var.timeouts, "delete", "45m")
  }

  depends_on = [
    google_compute_firewall.intra_egress,
  ]
}
resource "google_container_node_pool" "windows_pools" {
  provider = google-beta
  for_each = local.windows_node_pools
  name     = { for k, v in random_id.name : k => v.hex }[each.key]
  project  = var.project_id
  location = local.location
  // use node_locations if provided, defaults to cluster level node_locations if not specified
  node_locations = lookup(each.value, "node_locations", "") != "" ? split(",", each.value["node_locations"]) : null

  cluster = google_container_cluster.primary.name

  version = lookup(each.value, "auto_upgrade", local.default_auto_upgrade) ? "" : lookup(
    each.value,
    "version",
    google_container_cluster.primary.min_master_version,
  )

  initial_node_count = lookup(each.value, "autoscaling", true) ? lookup(
    each.value,
    "initial_node_count",
    lookup(each.value, "min_count", 1)
  ) : null

  max_pods_per_node = lookup(each.value, "max_pods_per_node", null)

  node_count = lookup(each.value, "autoscaling", true) ? null : lookup(each.value, "node_count", 1)

  dynamic "autoscaling" {
    for_each = lookup(each.value, "autoscaling", true) ? [each.value] : []
    content {
      min_node_count       = contains(keys(autoscaling.value), "total_min_count") ? null : lookup(autoscaling.value, "min_count", 1)
      max_node_count       = contains(keys(autoscaling.value), "total_max_count") ? null : lookup(autoscaling.value, "max_count", 100)
      location_policy      = lookup(autoscaling.value, "location_policy", null)
      total_min_node_count = lookup(autoscaling.value, "total_min_count", null)
      total_max_node_count = lookup(autoscaling.value, "total_max_count", null)
    }
  }

  dynamic "placement_policy" {
    for_each = length(lookup(each.value, "placement_policy", "")) > 0 ? [each.value] : []
    content {
      type         = lookup(placement_policy.value, "placement_policy", null)
      policy_name  = lookup(placement_policy.value, "policy_name", null)
      tpu_topology = lookup(placement_policy.value, "tpu_topology", null)
    }
  }

  dynamic "network_config" {
    for_each = length(lookup(each.value, "pod_range", "")) > 0 || lookup(each.value, "enable_private_nodes", null) != null || lookup(each.value, "total_egress_bandwidth_tier", null) != null || lookup(each.value, "pod_cidr_overprovision_disabled", null) != null || lookup(each.value, "subnetwork", null) != null ? [each.value] : []
    content {
      pod_range            = lookup(network_config.value, "pod_range", null)
      enable_private_nodes = lookup(network_config.value, "enable_private_nodes", var.enable_private_nodes)
      subnetwork           = lookup(network_config.value, "subnetwork", null)

      dynamic "network_performance_config" {
        for_each = lookup(network_config.value, "total_egress_bandwidth_tier", "") != "" ? [1] : []
        content {
          total_egress_bandwidth_tier = lookup(network_config.value, "total_egress_bandwidth_tier", null)
        }
      }

      dynamic "pod_cidr_overprovision_config" {
        for_each = lookup(network_config.value, "pod_cidr_overprovision_disabled", null) != null ? [1] : []
        content {
          disabled = lookup(network_config.value, "pod_cidr_overprovision_disabled", null)
        }
      }
    }
  }

  dynamic "node_drain_config" {
    for_each = lookup(each.value, "respect_pdb_during_node_pool_deletion", null) != null ? [each.value] : []
    content {
      respect_pdb_during_node_pool_deletion = lookup(each.value, "respect_pdb_during_node_pool_deletion", null)
    }
  }

  management {
    auto_repair  = lookup(each.value, "auto_repair", true)
    auto_upgrade = lookup(each.value, "auto_upgrade", local.default_auto_upgrade)
  }

  dynamic "upgrade_settings" {
    for_each = contains(["SURGE", "BLUE_GREEN"], lookup(each.value, "strategy", "SURGE")) ? [1] : []
    content {
      strategy        = lookup(each.value, "strategy", "SURGE")
      max_surge       = lookup(each.value, "strategy", "SURGE") == "SURGE" ? lookup(each.value, "max_surge", 1) : null
      max_unavailable = lookup(each.value, "strategy", "SURGE") == "SURGE" ? lookup(each.value, "max_unavailable", 0) : null

      dynamic "blue_green_settings" {
        for_each = lookup(each.value, "strategy", "SURGE") == "BLUE_GREEN" ? [1] : []
        content {
          node_pool_soak_duration = lookup(each.value, "node_pool_soak_duration", null)

          standard_rollout_policy {
            batch_soak_duration = lookup(each.value, "batch_soak_duration", null)
            batch_percentage    = lookup(each.value, "batch_percentage", null)
            batch_node_count    = lookup(each.value, "batch_node_count", null)
          }
        }
      }
    }
  }

  dynamic "queued_provisioning" {
    for_each = lookup(each.value, "queued_provisioning", null) != null ? [true] : []
    content {
      enabled = lookup(each.value, "queued_provisioning", null)
    }
  }

  node_config {
    image_type                  = lookup(each.value, "image_type", "COS_CONTAINERD")
    machine_type                = lookup(each.value, "machine_type", "e2-medium")
    min_cpu_platform            = lookup(each.value, "min_cpu_platform", "")
    enable_confidential_storage = lookup(each.value, "enable_confidential_storage", false)
    dynamic "gcfs_config" {
      for_each = lookup(each.value, "enable_gcfs", null) != null ? [each.value.enable_gcfs] : []
      content {
        enabled = gcfs_config.value
      }
    }
    dynamic "gvnic" {
      for_each = lookup(each.value, "enable_gvnic", false) ? [true] : []
      content {
        enabled = gvnic.value
      }
    }
    dynamic "fast_socket" {
      for_each = lookup(each.value, "enable_fast_socket", null) != null ? [each.value.enable_fast_socket] : []
      content {
        enabled = fast_socket.value
      }
    }
    dynamic "reservation_affinity" {
      for_each = lookup(each.value, "queued_provisioning", false) || lookup(each.value, "consume_reservation_type", "") != "" ? [each.value] : []
      content {
        consume_reservation_type = lookup(reservation_affinity.value, "queued_provisioning", false) ? "NO_RESERVATION" : lookup(reservation_affinity.value, "consume_reservation_type", null)
        key                      = lookup(reservation_affinity.value, "reservation_affinity_key", null)
        values                   = lookup(reservation_affinity.value, "reservation_affinity_values", null) == null ? null : [for s in split(",", lookup(reservation_affinity.value, "reservation_affinity_values", null)) : trimspace(s)]
      }
    }
    labels = merge(
      lookup(lookup(local.node_pools_labels, "default_values", {}), "cluster_name", true) ? { "cluster_name" = var.name } : {},
      lookup(lookup(local.node_pools_labels, "default_values", {}), "node_pool", true) ? { "node_pool" = each.value["name"] } : {},
      local.node_pools_labels["all"],
      local.node_pools_labels[each.value["name"]],
    )
    resource_labels = merge(
      local.node_pools_resource_labels["all"],
      local.node_pools_resource_labels[each.value["name"]],
    )
    resource_manager_tags = merge(
      local.node_pools_resource_manager_tags["all"],
      local.node_pools_resource_manager_tags[each.value["name"]],
    )
    metadata = merge(
      lookup(lookup(local.node_pools_metadata, "default_values", {}), "cluster_name", var.enable_default_node_pools_metadata) ? { "cluster_name" = var.name } : {},
      lookup(lookup(local.node_pools_metadata, "default_values", {}), "node_pool", var.enable_default_node_pools_metadata) ? { "node_pool" = each.value["name"] } : {},
      local.node_pools_metadata["all"],
      local.node_pools_metadata[each.value["name"]],
      {
        "disable-legacy-endpoints" = var.disable_legacy_metadata_endpoints
      },
    )
    dynamic "taint" {
      for_each = concat(
        local.node_pools_taints["all"],
        local.node_pools_taints[each.value["name"]],
      )
      content {
        effect = taint.value.effect
        key    = taint.value.key
        value  = taint.value.value
      }
    }
    tags = concat(
      lookup(local.node_pools_tags, "default_values", [true, true])[0] ? [local.cluster_network_tag] : [],
      lookup(local.node_pools_tags, "default_values", [true, true])[1] ? ["${local.cluster_network_tag}-${each.value["name"]}"] : [],
      local.node_pools_tags["all"],
      local.node_pools_tags[each.value["name"]],
    )

    logging_variant = lookup(each.value, "logging_variant", "DEFAULT")

    local_ssd_count = lookup(each.value, "local_ssd_count", 0)
    disk_size_gb    = lookup(each.value, "disk_size_gb", 100)
    disk_type       = lookup(each.value, "disk_type", "pd-standard")

    dynamic "boot_disk" {
      for_each = lookup(each.value, "provisioned_iops", null) != null || lookup(each.value, "provisioned_throughput", null) != null ? [1] : []
      content {
        provisioned_iops       = lookup(each.value, "provisioned_iops", null)
        provisioned_throughput = lookup(each.value, "provisioned_throughput", null)
      }
    }

    dynamic "ephemeral_storage_local_ssd_config" {
      for_each = lookup(each.value, "local_ssd_ephemeral_storage_count", 0) > 0 || lookup(each.value, "ephemeral_storage_local_ssd_data_cache_count", 0) > 0 ? [1] : []
      content {
        local_ssd_count  = lookup(each.value, "local_ssd_ephemeral_storage_count", 0)
        data_cache_count = lookup(each.value, "ephemeral_storage_local_ssd_data_cache_count", 0)
      }
    }
    dynamic "ephemeral_storage_config" {
      for_each = lookup(each.value, "local_ssd_ephemeral_count", 0) > 0 ? [each.value.local_ssd_ephemeral_count] : []
      content {
        local_ssd_count = ephemeral_storage_config.value
      }
    }

    dynamic "local_nvme_ssd_block_config" {
      for_each = lookup(each.value, "local_nvme_ssd_count", 0) > 0 ? [each.value.local_nvme_ssd_count] : []
      content {
        local_ssd_count = local_nvme_ssd_block_config.value
      }
    }

    # Supports a single secondary boot disk because `map(any)` must have the same values type.
    dynamic "secondary_boot_disks" {
      for_each = lookup(each.value, "secondary_boot_disk", "") != "" ? [each.value.secondary_boot_disk] : []
      content {
        disk_image = secondary_boot_disks.value
        mode       = lookup(each.value, "secondary_boot_disk_mode", "CONTAINER_IMAGE_CACHE")
      }
    }

    service_account = lookup(
      each.value,
      "service_account",
      local.service_account,
    )
    preemptible = lookup(each.value, "preemptible", false)
    spot        = lookup(each.value, "spot", false)

    oauth_scopes = concat(
      local.node_pools_oauth_scopes["all"],
      local.node_pools_oauth_scopes[each.value["name"]],
    )

    dynamic "guest_accelerator" {
      for_each = lookup(each.value, "accelerator_count", 0) > 0 ? [1] : []
      content {
        type               = lookup(each.value, "accelerator_type", "")
        count              = lookup(each.value, "accelerator_count", 0)
        gpu_partition_size = lookup(each.value, "gpu_partition_size", null)

        dynamic "gpu_driver_installation_config" {
          for_each = lookup(each.value, "gpu_driver_version", "") != "" ? [1] : []
          content {
            gpu_driver_version = lookup(each.value, "gpu_driver_version", "")
          }
        }

        dynamic "gpu_sharing_config" {
          for_each = lookup(each.value, "gpu_sharing_strategy", "") != "" ? [1] : []
          content {
            gpu_sharing_strategy       = lookup(each.value, "gpu_sharing_strategy", "")
            max_shared_clients_per_gpu = lookup(each.value, "max_shared_clients_per_gpu", 2)
          }
        }
      }
    }

    dynamic "advanced_machine_features" {
      for_each = lookup(each.value, "threads_per_core", null) != null || lookup(each.value, "enable_nested_virtualization", null) != null || lookup(each.value, "performance_monitoring_unit", null) != null ? [1] : []
      content {
        threads_per_core             = lookup(each.value, "threads_per_core", 0)
        enable_nested_virtualization = lookup(each.value, "enable_nested_virtualization", null)
        performance_monitoring_unit  = lookup(each.value, "performance_monitoring_unit", null)
      }
    }

    dynamic "workload_metadata_config" {
      for_each = local.cluster_node_metadata_config

      content {
        mode = lookup(each.value, "node_metadata", workload_metadata_config.value.mode)
      }
    }

    dynamic "kubelet_config" {
      for_each = length(setintersection(
        keys(each.value),
        ["cpu_manager_policy", "cpu_cfs_quota", "cpu_cfs_quota_period", "insecure_kubelet_readonly_port_enabled", "pod_pids_limit", "container_log_max_size", "container_log_max_files", "image_gc_low_threshold_percent", "image_gc_high_threshold_percent", "image_minimum_gc_age", "image_maximum_gc_age", "allowed_unsafe_sysctls", "shutdown_grace_period_seconds", "shutdown_grace_period_critical_pods_seconds", "single_process_oom_kill"]
      )) != 0 ? [1] : []

      content {
        cpu_manager_policy                          = lookup(each.value, "cpu_manager_policy", "static")
        cpu_cfs_quota                               = lookup(each.value, "cpu_cfs_quota", null)
        cpu_cfs_quota_period                        = lookup(each.value, "cpu_cfs_quota_period", null)
        insecure_kubelet_readonly_port_enabled      = lookup(each.value, "insecure_kubelet_readonly_port_enabled", null) != null ? upper(tostring(each.value.insecure_kubelet_readonly_port_enabled)) : null
        pod_pids_limit                              = lookup(each.value, "pod_pids_limit", null)
        container_log_max_size                      = lookup(each.value, "container_log_max_size", null)
        container_log_max_files                     = lookup(each.value, "container_log_max_files", null)
        image_gc_low_threshold_percent              = lookup(each.value, "image_gc_low_threshold_percent", null)
        image_gc_high_threshold_percent             = lookup(each.value, "image_gc_high_threshold_percent", null)
        image_minimum_gc_age                        = lookup(each.value, "image_minimum_gc_age", null)
        image_maximum_gc_age                        = lookup(each.value, "image_maximum_gc_age", null)
        allowed_unsafe_sysctls                      = lookup(each.value, "allowed_unsafe_sysctls", null) == null ? null : [for s in split(",", lookup(each.value, "allowed_unsafe_sysctls", null)) : trimspace(s)]
        shutdown_grace_period_seconds               = lookup(each.value, "shutdown_grace_period_seconds", null)
        shutdown_grace_period_critical_pods_seconds = lookup(each.value, "shutdown_grace_period_critical_pods_seconds", null)
        single_process_oom_kill                     = lookup(each.value, "single_process_oom_kill", null)
      }
    }

    dynamic "sole_tenant_config" {
      # node_affinity is currently the only member of sole_tenant_config
      for_each = lookup(each.value, "node_affinity", null) != null ? [true] : []
      content {
        dynamic "node_affinity" {
          for_each = lookup(each.value, "node_affinity", null) != null ? [lookup(each.value, "node_affinity", null)] : []
          content {
            key      = lookup(jsondecode(node_affinity.value), "key", null)
            operator = lookup(jsondecode(node_affinity.value), "operator", null)
            values   = lookup(jsondecode(node_affinity.value), "values", [])
          }
        }
      }
    }

    dynamic "sandbox_config" {
      for_each = tobool((lookup(each.value, "sandbox_enabled", var.sandbox_enabled))) ? ["gvisor"] : []
      content {
        sandbox_type = sandbox_config.value
      }
    }

    dynamic "windows_node_config" {
      for_each = lookup(each.value, "windows_node_config_os_version", null) != null ? [true] : []

      content {
        osversion = lookup(each.value, "windows_node_config_os_version", null)
      }
    }


    boot_disk_kms_key = lookup(each.value, "boot_disk_kms_key", "")
    storage_pools     = lookup(each.value, "storage_pools", null) != null ? [each.value.storage_pools] : []

    shielded_instance_config {
      enable_secure_boot          = lookup(each.value, "enable_secure_boot", false)
      enable_integrity_monitoring = lookup(each.value, "enable_integrity_monitoring", true)
    }

    dynamic "confidential_nodes" {
      for_each = lookup(each.value, "enable_confidential_nodes", null) != null ? [each.value.enable_confidential_nodes] : []
      content {
        enabled = confidential_nodes.value
      }
    }

    local_ssd_encryption_mode = lookup(each.value, "local_ssd_encryption_mode", null)
    max_run_duration          = lookup(each.value, "max_run_duration", null)
    flex_start                = lookup(each.value, "flex_start", null)
  }

  lifecycle {
    ignore_changes = [initial_node_count]

    create_before_destroy = true
  }

  timeouts {
    create = lookup(var.timeouts, "create", "45m")
    update = lookup(var.timeouts, "update", "45m")
    delete = lookup(var.timeouts, "delete", "45m")
  }

  depends_on = [
    google_compute_firewall.intra_egress,
    google_container_node_pool.pools[0],
  ]
}
