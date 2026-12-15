locals {
  do-grafana = {
    hostnames = ["do-grafana.haxe.org"]
    user      = "admin"
    password  = random_password.grafana-admin-pw.result
  }

  do-kube-prometheus-stack = {
    version = "96.2.2"
    grafana-additional-datasources = [{
      "name" : "Loki",
      # Same uid as the datasource previously provisioned by loki-stack, to keep existing links working.
      "uid" : "P8E80F9AEF21F6940",
      "type" : "loki",
      "access" : "proxy",
      "url" : local.do-loki.url,
    }]
  }
}

output "grafana" {
  value     = local.do-grafana
  sensitive = true
}

resource "random_password" "grafana-admin-pw" {
  length  = 32
  special = false
}

resource "kubernetes_secret_v1" "do-grafana-admin" {
  provider = kubernetes.do
  metadata {
    name      = "grafana-admin"
    namespace = kubernetes_namespace_v1.do-monitoring.metadata[0].name
  }

  data = {
    admin-user     = local.do-grafana.user
    admin-password = local.do-grafana.password
  }
}

# kubectl -n monitoring create secret generic grafana-github-oauth-client-secret --from-literal=GRAFANA_GITHUB_OAUTH_CLIENT_SECRET=FIXME
data "kubernetes_secret_v1" "do-grafana-github-oauth-client-secret" {
  provider = kubernetes.do
  metadata {
    name      = "grafana-github-oauth-client-secret"
    namespace = kubernetes_namespace_v1.do-monitoring.metadata[0].name
  }
}

# earthly +kube-prometheus-stack.crds
module "do-kube-prometheus-stack-crds" {
  source = "./kube-prometheus-stack.crds"
  providers = {
    kubernetes = kubernetes.do
  }
}

resource "helm_release" "do-prometheus" {
  provider = helm.do

  name       = "prometheus-stack"
  repository = "https://prometheus-community.github.io/helm-charts"
  chart      = "kube-prometheus-stack"
  namespace  = kubernetes_namespace_v1.do-monitoring.metadata[0].name
  version    = local.do-kube-prometheus-stack.version
  values = [
    yamlencode({
      # https://github.com/aws/containers-roadmap/issues/657
      "kubeProxy" : {
        "enabled" : false,
      },
      "kubeScheduler" : {
        "enabled" : false,
      },
      "kubeControllerManager" : {
        "enabled" : false,
      },

      "defaultRules" : {
        "disabled" : {
          # It fires when the pods wouldn't fit after losing the largest node.
          # With the cluster autoscaler, which adds nodes only until requests fit, that is the normal state.
          # Pods that can't be scheduled are reported by KubePodNotReady instead.
          "KubeMemoryOvercommit" : true,
        },
      },

      # Resources below are based on the measured usage (Nov 2026): requests ~ steady state, memory limits ~ 2-4x the peak.
      # No CPU limits, to avoid throttling.
      "prometheusOperator" : {
        "resources" : {
          "requests" : { "cpu" : "10m", "memory" : "64Mi" }, # peak 72Mi
          "limits" : { "memory" : "256Mi" },
        },
        # The config-reloader sidecars and init containers of Prometheus and Alertmanager.
        "prometheusConfigReloader" : {
          "resources" : {
            "requests" : { "cpu" : "5m", "memory" : "24Mi" }, # peak 31Mi
            "limits" : { "memory" : "64Mi" },
          },
        },
        # The pre/post-install/upgrade Jobs that create the webhook certificate and patch it into the webhook configurations.
        # They run too briefly for Prometheus to sample them, so their usage was measured in Docker against a kind cluster.
        "admissionWebhooks" : {
          "patch" : {
            "resources" : {
              "requests" : { "cpu" : "10m", "memory" : "32Mi" }, # peak 31Mi
              "limits" : { "memory" : "128Mi" },
            },
          },
        },
      },
      "alertmanager" : {
        "alertmanagerSpec" : {
          # Without this, the operator requests 200Mi.
          "resources" : {
            "requests" : { "cpu" : "5m", "memory" : "32Mi" }, # p50 25Mi, peak 31Mi; CPU p99 1m
            "limits" : { "memory" : "128Mi" },
          },
        },
      },
      "kube-state-metrics" : {
        "resources" : {
          "requests" : { "cpu" : "10m", "memory" : "64Mi" }, # peak 81Mi
          "limits" : { "memory" : "256Mi" },
        },
      },
      "prometheus-node-exporter" : {
        "priorityClassName" : kubernetes_priority_class_v1.do-node-agent.metadata[0].name,
        "podAnnotations" : {
          # Node agent: reads the host's /proc, /sys and / by design.
          "clusterlint.digitalocean.com/disabled-checks" : "hostpath-volume",
        },
        "resources" : {
          "requests" : { "cpu" : "10m", "memory" : "32Mi" }, # peak 34Mi
          "limits" : { "memory" : "128Mi" },
        },
      },

      "prometheus" : {
        "enabled" : true,
        "prometheusSpec" : {
          "resources" : {
            "requests" : { "cpu" : "50m", "memory" : "512Mi" }, # peak 812Mi
            "limits" : { "memory" : "1536Mi" },
          },

          # https://github.com/prometheus-community/helm-charts/tree/main/charts/kube-prometheus-stack#prometheusioscrape
          "podMonitorSelectorNilUsesHelmValues" : false,
          "serviceMonitorSelectorNilUsesHelmValues" : false,

          "storageSpec" : {
            "volumeClaimTemplate" : {
              "metadata" : {
                "name" : "prometheus"
              },
              "spec" : {
                "storageClassName" : "do-block-storage",
                "accessModes" : [
                  "ReadWriteOnce"
                ],
                "resources" : {
                  "requests" : {
                    "storage" : "30Gi"
                  }
                }
              }
            }
          }
        }
      },

      # https://github.com/grafana/helm-charts/blob/main/charts/grafana/values.yaml
      "grafana" : {
        "priorityClassName" : kubernetes_priority_class_v1.do-best-effort.metadata[0].name,
        # Served by the Gateway (see do-k8s-gateway.tf).
        # HTTP is redirected to HTTPS by kubernetes_manifest.do-gateway-https-redirect.
        "route" : {
          "main" : {
            "enabled" : true,
            "hostnames" : local.do-grafana.hostnames,
            "parentRefs" : [merge(local.do-gateway.parent_ref, { "sectionName" : "https-grafana" })],
          }
        },
        "persistence" : {
          "enabled" : true,
          "size" : "10Gi",
        },
        # The PVC is ReadWriteOnce, so a rolling update can deadlock (Multi-Attach error)
        # if the new pod is scheduled onto another node.
        "deploymentStrategy" : {
          "type" : "Recreate",
        },
        # Resources based on the measured usage of Grafana 13 (Nov-Dec 2026)
        # with the unused plugins disabled (see "disable_plugins" below).
        "resources" : {
          "requests" : { "cpu" : "20m", "memory" : "384Mi" }, # p50 352Mi, peak 435Mi; CPU p50 18m, p99 22m
          "limits" : { "memory" : "1Gi" },
        },
        # Load the datasources and dashboards (ConfigMaps with the grafana_datasource / grafana_dashboard label)
        # once at startup with init containers, instead of keeping 2 sidecars (~80Mi each) watching them.
        # Changes are picked up when the pod restarts; see the "checksum/provisioning" pod annotation.
        # LIST: load once and exit (WATCH would never finish, blocking the pod in Init).
        # skipReload: Grafana isn't running yet during init, and reads the files when it starts.
        "sidecar" : {
          "dashboards" : {
            "initDashboards" : true,
            "watchMethod" : "LIST",
            "skipReload" : true,
          },
          "datasources" : {
            "initDatasources" : true,
            "watchMethod" : "LIST",
            "skipReload" : true,
          },
          # The init containers run before Grafana starts, so they don't add to the pod's requests.
          # They run too briefly for Prometheus to sample them, so their usage was measured in Docker against a kind
          # cluster with the same dashboards and datasources.
          "resources" : {
            "requests" : { "cpu" : "10m", "memory" : "112Mi" }, # peak 107Mi (Python startup); 1.7s CPU time
            "limits" : { "memory" : "256Mi" },
          },
        },
        # chown of the data volume at startup.
        "initChownData" : {
          "resources" : {
            "requests" : { "cpu" : "5m", "memory" : "16Mi" },
            "limits" : { "memory" : "64Mi" },
          },
        },
        # Restart Grafana when the provisioned datasources or dashboards may have changed:
        # the datasources are defined below, and the dashboards are bundled with the chart.
        "podAnnotations" : {
          "checksum/provisioning" : sha256(jsonencode([
            local.do-kube-prometheus-stack.version,
            local.do-kube-prometheus-stack.grafana-additional-datasources,
          ])),
          # The check guards against a rolling update deadlocking on the ReadWriteOnce volume,
          # which the "Recreate" deploymentStrategy above already prevents.
          "clusterlint.digitalocean.com/disabled-checks" : "dobs-pod-owner",
        },
        "adminPassword" : random_password.grafana-admin-pw.result,
        "admin" : {
          "existingSecret" : kubernetes_secret_v1.do-grafana-admin.metadata[0].name,
        },
        "env" : {
          "HOSTNAME" : local.do-grafana.hostnames[0],
        },
        "envValueFrom" : {
          "GRAFANA_GITHUB_OAUTH_CLIENT_SECRET" : {
            "secretKeyRef" : {
              "name" : data.kubernetes_secret_v1.do-grafana-github-oauth-client-secret.metadata[0].name,
              "key" : "GRAFANA_GITHUB_OAUTH_CLIENT_SECRET",
            },
          },
        },
        "grafana.ini" : {
          "server" : {
            # https://grafana.com/docs/grafana/latest/administration/configuration/#root_url
            "root_url" : "https://${local.do-grafana.hostnames[0]}/",
          },
          # https://grafana.com/docs/grafana/latest/auth/github/
          "auth.github" : {
            "enabled" : true,
            "allow_sign_up" : true,
            "client_id" : "3bcf3d74e9be175a63ab",
            # The grafana chart rejects secrets in plain text; read it from the env var set by envValueFrom.
            "client_secret" : "$__env{GRAFANA_GITHUB_OAUTH_CLIENT_SECRET}",
            "scopes" : "user:email,read:org",
            "auth_url" : "https://github.com/login/oauth/authorize",
            "token_url" : "https://github.com/login/oauth/access_token",
            "api_url" : "https://api.github.com/user",
            "allowed_organizations" : "HaxeFoundation",
            "team_ids" : data.github_team.system-admin.id,
          },
          "plugins" : {
            # Grafana preinstalls many datasource plugins, each running a backend process.
            # Only Prometheus, Loki, and Alertmanager are used here, so don't load the others.
            # Measured with Grafana 13.3.0: 15 -> 3 processes, 293Mi -> 219Mi.
            # Frontend-only apps (e.g. Logs/Metrics Drilldown) cost nothing and are kept.
            "disable_plugins" : join(",", [
              "cloudwatch",
              "elasticsearch",
              "grafana-postgresql-datasource",
              "grafana-pyroscope-datasource",
              "influxdb",
              "jaeger",
              "mssql",
              "mysql",
              "opentsdb",
              "stackdriver",
              "tempo",
              "zipkin",
              "grafana-advisor-app",
              "grafana-pyroscope-app",
              "grafana-exploretraces-app",
            ]),
          },
        },
        "defaultDashboardsTimezone" : "browser",
        "additionalDataSources" : local.do-kube-prometheus-stack.grafana-additional-datasources,
      }
    }),
  ]

  skip_crds = true

  timeout = 60 * 20 # 20 minutes

  depends_on = [
    module.do-kube-prometheus-stack-crds
  ]
}

resource "aws_route53_record" "do-grafana-haxe-org" {
  zone_id = aws_route53_zone.haxe-org.zone_id
  name    = "do-grafana"
  type    = "CNAME"
  ttl     = "86400"
  records = ["do-k8s.haxe.org"]
}


resource "cloudflare_dns_record" "do-grafana-haxe-org" {
  zone_id = local.cloudflare.zones.haxe-org.zone_id
  name    = "do-grafana"
  type    = "CNAME"
  ttl     = "86400"
  content = "do-k8s.haxe.org"
}
