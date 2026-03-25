{
  _config+:: {
    local this = self,

    serviceSelector: 'job=~".*"',
    discoveryMetric: 'go_info',

    datasourceName: 'default',
    datasourceFilterRegex: '',

    showMultiCluster: false,
    clusterLabel: 'cluster',

    grafanaUrl: 'https://grafana.com',

    dashboardIds: {
      'go-overview': 'go-overview-skj2',
    },
    dashboardUrls: {
      'go-overview': '%s/d/%s/go-overview' % [this.grafanaUrl, this.dashboardIds['go-overview']],
    },

    tags: ['go', 'go-runtime', 'go-mixin'],

    alerts: {
      enabled: true,

      // Shared defaults for every configured alert target.
      defaults: {
        highGcCpu: {
          enabled: true,
          severity: 'warning',
          interval: '15m',
          threshold: 0.25,
        },

        highSchedulerLatency: {
          enabled: true,
          severity: 'warning',
          interval: '15m',
          threshold: 0.01,
        },

        highFdUsage: {
          enabled: true,
          severity: 'warning',
          interval: '15m',
          threshold: 0.80,
        },
      },

      // Per-job or per-selector overrides. Each entry can be disabled with
      // enabled: false, uses matcher (or selector for backwards compatibility),
      // and inherits unset values from alerts.defaults.
      jobs: {
        all: {
          enabled: false,
          matcher: this.serviceSelector,
        },

        nodeExporter: {
          enabled: true,
          matcher: 'job="node-exporter"',
        },

        kubelet: {
          enabled: true,
          matcher: 'job="kubelet"',
        },

        kubeApiserver: {
          enabled: true,
          matcher: 'job="kube-apiserver"',
        },
      },
    },

    annotation: {
      enabled: false,
      name: 'Custom Annotation',
      tags: [],
      datasource: '-- Grafana --',
      iconColor: 'blue',
      type: 'tags',
    },
  },
}
