# Prometheus Monitoring Mixin for Go Runtime

A Grafana dashboard and Prometheus alerts for monitoring Go runtime behavior.

It focuses on CPU, memory, scheduler latency, garbage collection, heap churn, mutex contention, and file descriptor pressure.

## How to use

This mixin is designed to be vendored into the repo with your infrastructure config. To do this, use [jsonnet-bundler](https://github.com/jsonnet-bundler/jsonnet-bundler):

You then have three options for deploying your dashboards:

1. Generate the config files and deploy them yourself.
2. Use jsonnet to deploy this mixin along with Prometheus and Grafana.
3. Use prometheus-operator to deploy this mixin.

Or import the dashboard JSON in `./dashboards_out`.

## Generate config files

You can manually generate the alerts, dashboards, and rules files, but first you must install some tools:

```sh
go get github.com/jsonnet-bundler/jsonnet-bundler/cmd/jb
brew install jsonnet
```

Then, grab the mixin and its dependencies:

```sh
git clone https://github.com/adinhodovic/go-mixin
cd go-mixin
jb install
```

Finally, build the mixin:

```sh
make prometheus_alerts.yaml
make dashboards_out
```

The `prometheus_alerts.yaml` file should be loaded into Prometheus, and the files in `dashboards_out` should be imported into Grafana.

## Alerts

The mixin follows the [monitoring-mixins guidelines](https://github.com/monitoring-mixins/docs#guidelines-for-alert-names-labels-and-annotations) for alerts.

Included alerts:

- `GoHighGcCpu`
- `GoHighSchedulerLatency`
- `GoHighFdUsage`

### Per-job configuration

Alert thresholds can be configured globally and then overridden per job.

By default, the mixin ships with built-in job entries for:

- `node-exporter`
- `kubelet`
- `kube-apiserver`

The generic `all` matcher is present but disabled by default.

The default structure in `config.libsonnet` looks like this:

```jsonnet
alerts: {
  enabled: true,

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
}
```

`alerts.defaults` defines the shared alert behavior. `alerts.jobs` defines one or more named matchers and optional per-job overrides.

Example with overrides for `kubelet` and `kube-apiserver`:

```jsonnet
alerts: {
  enabled: true,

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

  jobs: {
    all: {
      enabled: false,
      matcher: 'job=~".*"',
    },

    nodeExporter: {
      enabled: true,
      matcher: 'job="node-exporter"',
    },

    kubelet: {
      enabled: true,
      matcher: 'job="kubelet"',
      highGcCpu: {
        threshold: 0.40,
      },
      highFdUsage: {
        severity: 'critical',
        threshold: 0.90,
      },
    },

    kubeApiserver: {
      enabled: true,
      matcher: 'job="kube-apiserver"',
      highSchedulerLatency: {
        severity: 'critical',
        threshold: 0.02,
        interval: '10m',
      },
    },
  },
}
```

How it works:

- each entry in `alerts.jobs` generates a set of alert rules for that selector
- each entry in `alerts.jobs` can be disabled entirely with `enabled: false`
- each job inherits from `alerts.defaults`
- per-job values only override the fields you set
- the mixin includes built-in matcher entries for common Kubernetes Go targets
- matchers do not need to be exact job matches; any valid Prometheus label selector string works
- `selector` is still accepted for backwards compatibility, but `matcher` is preferred

For example, this is valid too:

```jsonnet
jobs: {
  controlPlane: {
    matcher: 'job=~"apiserver|kube-controller-manager|kube-scheduler"',
    highSchedulerLatency: {
      threshold: 0.02,
    },
  },
}
```

## Dashboard

Generate the dashboard JSON with `make dashboards_out` and import `dashboards_out/go-overview.json` into Grafana.
