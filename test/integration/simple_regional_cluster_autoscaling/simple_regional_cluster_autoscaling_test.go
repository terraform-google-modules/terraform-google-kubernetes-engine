// Copyright 2022-2024 Google LLC
//
// Licensed under the Apache License, Version 2.0 (the "License");
// you may not use this file except in compliance with the License.
// You may obtain a copy of the License at
//
//	http://www.apache.org/licenses/LICENSE-2.0
//
// Unless required by applicable law or agreed to in writing, software
// distributed under the License is distributed on an "AS IS" BASIS,
// WITHOUT WARRANTIES OR CONDITIONS OF ANY KIND, either express or implied.
// See the License for the specific language governing permissions and
// limitations under the License.
package simple_regional_cluster_autoscaling

import (
	"strings"
	"testing"
	"time"

	"github.com/GoogleCloudPlatform/cloud-foundation-toolkit/infra/blueprint-test/pkg/gcloud"
	"github.com/GoogleCloudPlatform/cloud-foundation-toolkit/infra/blueprint-test/pkg/golden"
	"github.com/GoogleCloudPlatform/cloud-foundation-toolkit/infra/blueprint-test/pkg/tft"
	"github.com/stretchr/testify/assert"
	"github.com/terraform-google-modules/terraform-google-kubernetes-engine/test/integration/testutils"
)

func TestSimpleRegionalClusterAutoscaling(t *testing.T) {
	bpt := tft.NewTFBlueprintTest(t,
		tft.WithParallelism(testutils.DefaultTerraformParallelism),
		tft.WithRetryableTerraformErrors(testutils.RetryableTransientErrors, testutils.RetriesOnTransientErrors, 2*time.Minute),
	)

	bpt.DefineVerify(func(assert *assert.Assertions) {
		projectId := bpt.GetStringOutput("project_id")
		location := bpt.GetStringOutput("location")
		clusterName := bpt.GetStringOutput("cluster_name")
		serviceAccount := bpt.GetStringOutput("service_account")

		op := gcloud.Runf(t, "container clusters describe %s --zone %s --project %s", clusterName, location, projectId)
		g := golden.NewOrUpdate(t, op.String(),
			golden.WithSanitizer(testutils.GKEClusterSanitizer(serviceAccount, projectId, clusterName, op)),
		)
		validateJSONPaths := []string{
			"location",
			"privateClusterConfig.enablePrivateEndpoint",
			"privateClusterConfig.enablePrivateNodes",
			"databaseEncryption",
			"shieldedNodes",
			"binaryAuthorization",
			"nodePools.autoscaling",
			"nodePools.config",
			"nodePools.config.tags",
			"nodePools.management",
			"addonsConfig.gcePersistentDiskCsiDriverConfig.enabled",
			"addonsConfig.kubernetesDashboard.disabled",
			"addonsConfig.networkPolicyConfig.disabled",
		}
		for _, pth := range validateJSONPaths {
			g.JSONEq(assert, op, pth)
		}
		assert.Contains([]string{"RUNNING", "RECONCILING"}, op.Get("status").String())

		napLocations := op.Get("autoscaling.autoprovisioningLocations").Array()
		assert.Len(napLocations, 2)
		for _, zone := range napLocations {
			assert.True(strings.HasPrefix(zone.String(), location+"-"), "auto-provisioning location %s should be in %s", zone.String(), location)
		}

	})

	bpt.Test()
}
