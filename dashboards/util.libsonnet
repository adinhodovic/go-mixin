local g = import 'github.com/grafana/grafonnet/gen/grafonnet-latest/main.libsonnet';

local dashboard = g.dashboard;
local variable = dashboard.variable;
local datasource = variable.datasource;
local query = variable.query;

{
  filters(config):: {
    local this = self,
    cluster: '%(clusterLabel)s="$%(clusterLabel)s"' % config,
    namespace: 'namespace=~"$namespace"',
    job: 'job=~"$job"',
    pod: 'pod=~"$pod"',
    instance: 'instance=~"$instance"',

    base: |||
      %(cluster)s,
      %(namespace)s,
      %(job)s,
      %(pod)s,
      %(instance)s
    ||| % this,

    default: |||
      %(base)s
    ||| % this,
  },

  variables(config):: {
    local this = self,
    local defaultFilters = $.filters(config),
    local discovery = config { metric: config.discoveryMetric },

    datasource:
      datasource.new('datasource', 'prometheus') +
      datasource.withRegex(config.datasourceFilterRegex) +
      datasource.generalOptions.withLabel('Data source') +
      {
        current: {
          selected: true,
          text: config.datasourceName,
          value: config.datasourceName,
        },
      },

    cluster:
      query.new(
        config.clusterLabel,
        'label_values(%(metric)s{}, %(clusterLabel)s)' % discovery,
      ) +
      query.withDatasourceFromVariable(this.datasource) +
      query.withSort() +
      query.generalOptions.withLabel('Cluster') +
      query.refresh.onLoad() +
      query.refresh.onTime() +
      (
        if config.showMultiCluster
        then query.generalOptions.showOnDashboard.withLabelAndValue()
        else query.generalOptions.showOnDashboard.withNothing()
      ),

    namespace:
      query.new(
        'namespace',
        'label_values(%(metric)s{%(cluster)s}, namespace)' % (discovery + defaultFilters),
      ) +
      query.withDatasourceFromVariable(this.datasource) +
      query.withSort() +
      query.generalOptions.withLabel('Namespace') +
      query.selectionOptions.withMulti(true) +
      query.selectionOptions.withIncludeAll(true) +
      {
        current: {
          selected: true,
          text: 'All',
          value: '$__all',
        },
      } +
      query.refresh.onLoad() +
      query.refresh.onTime(),

    job:
      query.new(
        'job',
        'label_values(%(metric)s{%(cluster)s, %(namespace)s}, job)' % (discovery + defaultFilters),
      ) +
      query.withDatasourceFromVariable(this.datasource) +
      query.withSort() +
      query.generalOptions.withLabel('Job') +
      query.selectionOptions.withMulti(false) +
      query.selectionOptions.withIncludeAll(false) +
      query.refresh.onLoad() +
      query.refresh.onTime(),

    pod:
      query.new(
        'pod',
        'label_values(%(metric)s{%(cluster)s, %(namespace)s, %(job)s}, pod)' % (discovery + defaultFilters),
      ) +
      query.withDatasourceFromVariable(this.datasource) +
      query.withSort() +
      query.generalOptions.withLabel('Pod') +
      query.selectionOptions.withMulti(true) +
      query.selectionOptions.withIncludeAll(true) +
      {
        current: {
          selected: true,
          text: 'All',
          value: '$__all',
        },
      } +
      query.refresh.onLoad() +
      query.refresh.onTime(),

    container:
      query.new(
        'container',
        'label_values(%(metric)s{%(cluster)s, %(namespace)s, %(job)s, %(pod)s}, container)' % (discovery + defaultFilters),
      ) +
      query.withDatasourceFromVariable(this.datasource) +
      query.withSort() +
      query.generalOptions.withLabel('Container') +
      query.selectionOptions.withMulti(true) +
      query.selectionOptions.withIncludeAll(true) +
      {
        current: {
          selected: true,
          text: 'All',
          value: '$__all',
        },
      } +
      query.refresh.onLoad() +
      query.refresh.onTime(),

    instance:
      query.new(
        'instance',
        'label_values(%(metric)s{%(cluster)s, %(namespace)s, %(job)s, %(pod)s}, instance)' % (discovery + defaultFilters),
      ) +
      query.withDatasourceFromVariable(this.datasource) +
      query.withSort() +
      query.generalOptions.withLabel('Instance') +
      query.selectionOptions.withMulti(true) +
      query.selectionOptions.withIncludeAll(true) +
      {
        current: {
          selected: true,
          text: 'All',
          value: '$__all',
        },
      } +
      query.refresh.onLoad() +
      query.refresh.onTime(),
  },
}
