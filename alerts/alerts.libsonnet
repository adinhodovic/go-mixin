{
  local clusterVariableQueryString =
    if $._config.showMultiCluster
    then '&var-%(clusterLabel)s={{ $labels.%(clusterLabel)s }}' % $._config
    else '',

  local defaultAlerts = $._config.alerts.defaults,
  local jobs = $._config.alerts.jobs,
  local jobNames = std.objectFields(jobs),

  local alertConfig(jobConfig, alertName) =
    defaultAlerts[alertName] +
    (if std.objectHas(jobConfig, alertName) then jobConfig[alertName] else {}),

  local alertRulesForJob(jobName) =
    local jobConfig = jobs[jobName];
    local matcher = std.get(jobConfig, 'matcher', std.get(jobConfig, 'selector', $._config.serviceSelector));
    if std.objectHas(jobConfig, 'enabled') && !jobConfig.enabled then [] else [
      local highGcCpu = alertConfig(jobConfig, 'highGcCpu');
      if highGcCpu.enabled then {
        alert: 'GoHighGcCpu',
        expr: |||
          sum(
            rate(
              go_cpu_classes_gc_total_cpu_seconds_total{
                %(matcher)s
              }[5m]
            )
          ) by (%(clusterLabel)s, namespace, job, pod)
          /
          sum(
            rate(
              go_cpu_classes_total_cpu_seconds_total{
                %(matcher)s
              }[5m]
            )
          ) by (%(clusterLabel)s, namespace, job, pod)
          > %(threshold)s
        ||| % ($._config {
                 matcher: matcher,
                 threshold: highGcCpu.threshold,
               }),
        'for': highGcCpu.interval,
        labels: {
          alert_target: jobName,
          severity: highGcCpu.severity,
        },
        annotations: {
          summary: 'Go runtime is spending too much CPU time in GC.',
          description: 'GC CPU usage is above %(thresholdPercent)s%% for pod {{ $labels.pod }} in {{ $labels.namespace }} for the past %(interval)s.' % {
            thresholdPercent: highGcCpu.threshold * 100,
            interval: highGcCpu.interval,
          },
          dashboard_url: $._config.dashboardUrls['go-overview'] + '?var-namespace={{ $labels.namespace }}&var-job={{ $labels.job }}&var-pod={{ $labels.pod }}' + clusterVariableQueryString,
        },
      },

      local highSchedulerLatency = alertConfig(jobConfig, 'highSchedulerLatency');
      if highSchedulerLatency.enabled then {
        alert: 'GoHighSchedulerLatency',
        expr: |||
          histogram_quantile(
            0.99,
            sum(
              rate(
                go_sched_latencies_seconds_bucket{
                  %(matcher)s
                }[5m]
              )
            ) by (%(clusterLabel)s, namespace, job, pod, le)
          ) > %(threshold)s
        ||| % ($._config {
                 matcher: matcher,
                 threshold: highSchedulerLatency.threshold,
               }),
        'for': highSchedulerLatency.interval,
        labels: {
          alert_target: jobName,
          severity: highSchedulerLatency.severity,
        },
        annotations: {
          summary: 'Go scheduler latency is high.',
          description: 'Go scheduler P99 latency is above %(threshold)s seconds for pod {{ $labels.pod }} in {{ $labels.namespace }} for the past %(interval)s.' % highSchedulerLatency,
          dashboard_url: $._config.dashboardUrls['go-overview'] + '?var-namespace={{ $labels.namespace }}&var-job={{ $labels.job }}&var-pod={{ $labels.pod }}' + clusterVariableQueryString,
        },
      },

      local highFdUsage = alertConfig(jobConfig, 'highFdUsage');
      if highFdUsage.enabled then {
        alert: 'GoHighFdUsage',
        expr: |||
          max(
            process_open_fds{
              %(matcher)s
            }
          ) by (%(clusterLabel)s, namespace, job, pod)
          /
          max(
            process_max_fds{
              %(matcher)s
            }
          ) by (%(clusterLabel)s, namespace, job, pod)
          > %(threshold)s
        ||| % ($._config {
                 matcher: matcher,
                 threshold: highFdUsage.threshold,
               }),
        'for': highFdUsage.interval,
        labels: {
          alert_target: jobName,
          severity: highFdUsage.severity,
        },
        annotations: {
          summary: 'Go process is using too many file descriptors.',
          description: 'Open file descriptors are above %(thresholdPercent)s%% for pod {{ $labels.pod }} in {{ $labels.namespace }} for the past %(interval)s.' % {
            thresholdPercent: highFdUsage.threshold * 100,
            interval: highFdUsage.interval,
          },
          dashboard_url: $._config.dashboardUrls['go-overview'] + '?var-namespace={{ $labels.namespace }}&var-job={{ $labels.job }}&var-pod={{ $labels.pod }}' + clusterVariableQueryString,
        },
      },
    ],

  prometheusAlerts+:: {
    groups+: [
      {
        name: 'go-runtime.rules',
        rules: if $._config.alerts.enabled then std.prune(std.flattenArrays([
          alertRulesForJob(jobName)
          for jobName in jobNames
        ])) else [],
      },
    ],
  },
}
