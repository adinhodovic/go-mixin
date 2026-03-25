local util = import './util.libsonnet';
local mixinUtils = import 'github.com/adinhodovic/mixin-utils/utils.libsonnet';
local g = import 'github.com/grafana/grafonnet/gen/grafonnet-latest/main.libsonnet';

local dashboard = g.dashboard;
local row = g.panel.row;
local grid = g.util.grid;

local tablePanel = g.panel.table;
local tbStandardOptions = tablePanel.standardOptions;
local tbQueryOptions = tablePanel.queryOptions;
local tbOverride = tbStandardOptions.override;

{
  local dashboardName = 'go-overview',
  grafanaDashboards+:: {
    ['%s.json' % dashboardName]:
      local defaultVariables = util.variables($._config);
      local variables = [
        defaultVariables.datasource,
        defaultVariables.cluster,
        defaultVariables.namespace,
        defaultVariables.job,
        defaultVariables.pod,
        defaultVariables.container,
        defaultVariables.instance,
      ];

      local defaultFilters = util.filters($._config);
      local queries = {
        instancesCount: |||
          count(
            count(
              go_info{
                %(default)s
              }
            ) by
            (instance)
          )
        ||| % defaultFilters,

        totalCpuUsage: |||
          sum(
            rate(
              process_cpu_seconds_total{
                %(default)s
              }[$__rate_interval]
            )
          )
        ||| % defaultFilters,

        totalGoroutines: |||
          sum(
            go_sched_goroutines_goroutines{
              %(default)s
            }
          )
        ||| % defaultFilters,

        averageRssBytes: |||
          avg(
            process_resident_memory_bytes{
              %(default)s
            }
          )
        ||| % defaultFilters,

        gcCpuRatio: |||
          sum(
            rate(
              go_cpu_classes_gc_total_cpu_seconds_total{
                %(default)s
              }[$__rate_interval]
            )
          )
          /
          sum(
            rate(
              go_cpu_classes_total_cpu_seconds_total{
                %(default)s
              }[$__rate_interval]
            )
          )
        ||| % defaultFilters,

        maxFdUsageRatio: |||
          max(
            max(
              process_open_fds{
                %(default)s
              }
            ) by
            (pod)
            /
            max(
              process_max_fds{
                %(default)s
              }
            ) by
            (pod)
          )
        ||| % defaultFilters,

        goVersion: |||
          sum(
            go_info{
              %(default)s
            }
          ) by
          (pod, container, instance, version)
        ||| % defaultFilters,

        goMaxProcs: |||
          sum(
            go_sched_gomaxprocs_threads{
              %(default)s
            }
          ) by
          (pod, container, instance)
        ||| % defaultFilters,

        goMemLimit: |||
          sum(
            go_gc_gomemlimit_bytes{
              %(default)s
            } < 8e18
          ) by
          (pod, container, instance)
        ||| % defaultFilters,

        cpuUsageByTarget: |||
          sum(
            rate(
              process_cpu_seconds_total{
                %(default)s
              }[$__rate_interval]
            )
          ) by
          (pod, container, instance)
        ||| % defaultFilters,

        memoryUsageByTarget: |||
          sum(
            process_resident_memory_bytes{
              %(default)s
            }
          ) by
          (pod, container, instance)
        ||| % defaultFilters,

        goroutinesByTarget: |||
          sum(
            go_sched_goroutines_goroutines{
              %(default)s
            }
          ) by
          (pod, container, instance)
        ||| % defaultFilters,

        runnableGoroutines: |||
          sum(
            go_sched_goroutines_waiting{
              %(default)s
            }
          )
        ||| % defaultFilters,

        runnableGoroutinesByTarget: |||
          sum(
            go_sched_goroutines_waiting{
              %(default)s
            }
          ) by
          (pod, container, instance)
        ||| % defaultFilters,

        threadsByTarget: |||
          sum(
            go_threads{
              %(default)s
            }
          ) by
          (pod, container, instance)
        ||| % defaultFilters,

        schedulerLatencyP95: |||
          histogram_quantile(
            0.95,
            sum(
              rate(
                go_sched_latencies_seconds_bucket{
                  %(default)s
                }[$__rate_interval]
              )
            ) by
            (le)
          )
        ||| % defaultFilters,
        schedulerLatencyP99: std.strReplace(self.schedulerLatencyP95, '0.95', '0.99'),

        nextGcTargetTotal: |||
          sum(
            go_memstats_next_gc_bytes{
              %(default)s
            }
          )
        ||| % defaultFilters,

        gcMarkAssistCpuRate: |||
          sum(
            rate(
              go_cpu_classes_gc_mark_assist_cpu_seconds_total{
                %(default)s
              }[$__rate_interval]
            )
          )
        ||| % defaultFilters,
        gcMarkDedicatedCpuRate: std.strReplace(self.gcMarkAssistCpuRate, 'go_cpu_classes_gc_mark_assist_cpu_seconds_total', 'go_cpu_classes_gc_mark_dedicated_cpu_seconds_total'),
        gcPauseCpuRate: std.strReplace(self.gcMarkAssistCpuRate, 'go_cpu_classes_gc_mark_assist_cpu_seconds_total', 'go_cpu_classes_gc_pause_cpu_seconds_total'),
        gcScavengeAssistCpuRate: std.strReplace(self.gcMarkAssistCpuRate, 'go_cpu_classes_gc_mark_assist_cpu_seconds_total', 'go_cpu_classes_scavenge_assist_cpu_seconds_total'),
        gcScavengeBackgroundCpuRate: std.strReplace(self.gcMarkAssistCpuRate, 'go_cpu_classes_gc_mark_assist_cpu_seconds_total', 'go_cpu_classes_scavenge_background_cpu_seconds_total'),

        gcCyclesAutomatic: |||
          sum(
            increase(
              go_gc_cycles_automatic_gc_cycles_total{
                %(default)s
              }[$__rate_interval]
            )
          )
        ||| % defaultFilters,
        gcCyclesForced: std.strReplace(self.gcCyclesAutomatic, 'go_gc_cycles_automatic_gc_cycles_total', 'go_gc_cycles_forced_gc_cycles_total'),

        gcDurationByQuantile: |||
          sum(
            go_gc_duration_seconds{
              %(default)s
            }
          ) by
          (quantile)
        ||| % defaultFilters,

        gcPauseLatencyP95: |||
          histogram_quantile(
            0.95,
            sum(
              rate(
                go_gc_pauses_seconds_bucket{
                  %(default)s
                }[$__rate_interval]
              )
            ) by
            (le)
          )
        ||| % defaultFilters,
        gcPauseLatencyP99: std.strReplace(self.gcPauseLatencyP95, '0.95', '0.99'),

        heapFreeBytesMax: |||
          max(
            go_memory_classes_heap_free_bytes{
              %(default)s
            }
          )
        ||| % defaultFilters,
        heapObjectsBytesMax: std.strReplace(self.heapFreeBytesMax, 'go_memory_classes_heap_free_bytes', 'go_memory_classes_heap_objects_bytes'),
        heapReleasedBytesMax: std.strReplace(self.heapFreeBytesMax, 'go_memory_classes_heap_free_bytes', 'go_memory_classes_heap_released_bytes'),
        heapStacksBytesMax: std.strReplace(self.heapFreeBytesMax, 'go_memory_classes_heap_free_bytes', 'go_memory_classes_heap_stacks_bytes'),
        heapUnusedBytesMax: std.strReplace(self.heapFreeBytesMax, 'go_memory_classes_heap_free_bytes', 'go_memory_classes_heap_unused_bytes'),
        osStacksBytesMax: std.strReplace(self.heapFreeBytesMax, 'go_memory_classes_heap_free_bytes', 'go_memory_classes_os_stacks_bytes'),
        metadataOtherBytesMax: std.strReplace(self.heapFreeBytesMax, 'go_memory_classes_heap_free_bytes', 'go_memory_classes_metadata_other_bytes'),
        otherBytesMax: std.strReplace(self.heapFreeBytesMax, 'go_memory_classes_heap_free_bytes', 'go_memory_classes_other_bytes'),

        heapScannableBytesMax: |||
          max(
            go_gc_scan_heap_bytes{
              %(default)s
            }
          )
        ||| % defaultFilters,
        scanGlobalsBytesMax: std.strReplace(self.heapScannableBytesMax, 'go_gc_scan_heap_bytes', 'go_gc_scan_globals_bytes'),
        scanStackBytesMax: std.strReplace(self.heapScannableBytesMax, 'go_gc_scan_heap_bytes', 'go_gc_scan_stack_bytes'),
        scanTotalBytesMax: std.strReplace(self.heapScannableBytesMax, 'go_gc_scan_heap_bytes', 'go_gc_scan_total_bytes'),

        runtimeTotalMemoryBytes: |||
          sum(
            go_memory_classes_total_bytes{
              %(default)s
            }
          )
        ||| % defaultFilters,

        gomemlimitMax: |||
          max(
            go_gc_gomemlimit_bytes{
              %(default)s
            } < 8e18
          )
        ||| % defaultFilters,

        nextGcTargetByTarget: |||
          sum(
            go_memstats_next_gc_bytes{
              %(default)s
            }
          ) by
          (pod, container, instance)
        ||| % defaultFilters,

        heapAllocsObjectsMax: |||
          max(
            rate(
              go_gc_heap_allocs_objects_total{
                %(default)s
              }[$__rate_interval]
            )
          )
        ||| % defaultFilters,
        heapTinyAllocsObjectsMax: std.strReplace(self.heapAllocsObjectsMax, 'go_gc_heap_allocs_objects_total', 'go_gc_heap_tiny_allocs_objects_total'),
        heapFreesObjectsMax: std.strReplace(self.heapAllocsObjectsMax, 'go_gc_heap_allocs_objects_total', 'go_gc_heap_frees_objects_total'),

        heapFreesBytesMax: |||
          max(
            rate(
              go_gc_heap_frees_bytes_total{
                %(default)s
              }[$__rate_interval]
            )
          )
        ||| % defaultFilters,
        heapAllocsBytesMax: std.strReplace(self.heapFreesBytesMax, 'go_gc_heap_frees_bytes_total', 'go_gc_heap_allocs_bytes_total'),

        heapAllocsBySizeBytesP95: |||
          histogram_quantile(
            0.95,
            sum(
              rate(
                go_gc_heap_allocs_by_size_bytes_bucket{
                  %(default)s
                }[$__rate_interval]
              )
            ) by
            (le)
          )
        ||| % defaultFilters,
        heapAllocsBySizeBytesP99: std.strReplace(self.heapAllocsBySizeBytesP95, '0.95', '0.99'),

        openFdsByTarget: |||
          max(
            process_open_fds{
              %(default)s
            }
          ) by
          (pod, container, instance)
        ||| % defaultFilters,

        fdUsageRatioByTarget: |||
          max(
            process_open_fds{
              %(default)s
            }
          ) by
          (pod, container, instance)
          /
          max(
            process_max_fds{
              %(default)s
            }
          ) by
          (pod, container, instance)
        ||| % defaultFilters,

        mutexWaitSecondsByTarget: |||
          sum(
            rate(
              go_sync_mutex_wait_total_seconds_total{
                %(default)s
              }[$__rate_interval]
            )
          ) by
          (pod, container, instance)
        ||| % defaultFilters,

        cgoCallsRate: |||
          sum(
            increase(
              go_cgo_go_to_c_calls_calls_total{
                %(default)s
              }[$__rate_interval]
            )
          ) by
          (pod, container, instance)
        ||| % defaultFilters,
      };

      local panels = {
        instancesCount:
          mixinUtils.dashboards.statPanel(
            'Instances',
            'short',
            queries.instancesCount,
            description='Number of instances exposing Go runtime metrics for the current filters. This gives a quick sense of fleet size for the selected job.',
          ),

        totalCpuUsage:
          mixinUtils.dashboards.statPanel(
            'CPU Cores',
            'short',
            queries.totalCpuUsage,
            description='Total CPU cores consumed across the selected processes. Use this as the top-line runtime CPU usage signal.',
          ),

        totalGoroutines:
          mixinUtils.dashboards.statPanel(
            'Goroutines',
            'short',
            queries.totalGoroutines,
            description='Current goroutine count across all selected targets. This helps spot sudden concurrency growth or leaks.',
          ),

        averageRss:
          mixinUtils.dashboards.statPanel(
            'Memory Used',
            'bytes',
            queries.averageRssBytes,
            description='Average resident memory used across the selected targets. This reflects memory currently held in RAM by the processes.',
          ),

        goInfoTable:
          mixinUtils.dashboards.tablePanel(
            'Pod Runtime Config',
            'short',
            [
              { expr: queries.goVersion, legend: 'Go Version' },
              { expr: queries.goMaxProcs, legend: 'Max Procs' },
              { expr: queries.goMemLimit, legend: 'Go Memory Limit' },
            ],
            description='Configured Go runtime settings for each target, including Go version, GOMAXPROCS, and GOMEMLIMIT when it is explicitly set.',
            sortBy={ name: 'Pod', desc: false },
            transformations=[
              tbQueryOptions.transformation.withId('merge'),
              tbQueryOptions.transformation.withId('organize') +
              tbQueryOptions.transformation.withOptions({
                renameByName: {
                  instance: 'Instance',
                  pod: 'Pod',
                  container: 'Container',
                  version: 'Go Version',
                  'Value #A': 'Go Version',
                  'Value #B': 'Max Procs',
                  'Value #C': 'Go Memory Limit',
                },
                indexByName: {
                  instance: 0,
                  pod: 1,
                  container: 2,
                  version: 3,
                  'Value #A': 4,
                  'Value #B': 5,
                  'Value #C': 6,
                },
                excludeByName: {
                  Time: true,
                  job: true,
                  'Value #A': true,
                },
              }),
            ],
            overrides=[
              tbOverride.byName.new('Go Memory Limit') +
              tbOverride.byName.withPropertiesFromOptions(tbStandardOptions.withUnit('bytes')),
            ],
          ) +
          tablePanel.gridPos.withX(0) +
          tablePanel.gridPos.withY(9) +
          tablePanel.gridPos.withW(24) +
          tablePanel.gridPos.withH(10),

        cpuUsageByTarget:
          mixinUtils.dashboards.timeSeriesPanel(
            'CPU Usage by Pod / Container / Instance',
            'short',
            queries.cpuUsageByTarget,
            '{{ pod }} {{ container }} {{ instance }}',
            description='CPU cores consumed by each pod, container, and instance combination when labels are available. Use it to see which target is driving runtime CPU cost.',
            stack='normal',
          ),

        memoryUsageByTarget:
          mixinUtils.dashboards.timeSeriesPanel(
            'Memory Usage by Pod / Container / Instance',
            'bytes',
            queries.memoryUsageByTarget,
            '{{ pod }} {{ container }} {{ instance }}',
            description='Resident memory usage by pod, container, and instance combination when labels are available. This is the most direct per-target memory view in the dashboard.',
            stack='normal',
          ),

        runtimeFootprint:
          mixinUtils.dashboards.timeSeriesPanel(
            'Runtime Footprint',
            'bytes',
            [
              { expr: queries.runtimeTotalMemoryBytes, legend: 'Total Runtime Memory' },
              { expr: queries.heapObjectsBytesMax, legend: 'Heap Objects' },
              { expr: queries.nextGcTargetTotal, legend: 'Next GC Target' },
              { expr: queries.gomemlimitMax, legend: 'GOMEMLIMIT' },
            ],
            description='Current runtime memory footprint versus heap target and configured limit. This helps relate actual usage to the next GC goal and any configured memory cap.',
          ),

        goroutinesByTarget:
          mixinUtils.dashboards.timeSeriesPanel(
            'Goroutines by Pod / Container / Instance',
            'short',
            queries.goroutinesByTarget,
            '{{ pod }} {{ container }} {{ instance }}',
            description='Number of goroutines by pod, container, and instance. Use this to identify the specific targets contributing most of the concurrency load.',
            stack='normal',
          ),

        runnableGoroutinesByTarget:
          mixinUtils.dashboards.timeSeriesPanel(
            'Runnable Goroutines by Pod / Container / Instance',
            'short',
            queries.runnableGoroutinesByTarget,
            '{{ pod }} {{ container }} {{ instance }}',
            description='Goroutines waiting to be scheduled by pod, container, and instance. When present, this helps pinpoint which targets are building scheduler backlog.',
            stack='normal',
          ),

        threadsByTarget:
          mixinUtils.dashboards.timeSeriesPanel(
            'Threads by Pod / Container / Instance',
            'short',
            queries.threadsByTarget,
            '{{ pod }} {{ container }} {{ instance }}',
            description='Operating system threads currently used by each Go process, grouped by pod, container, and instance. This is useful for spotting thread growth caused by blocking work or cgo activity.',
            stack='normal',
          ),

        schedulerLatency:
          mixinUtils.dashboards.timeSeriesPanel(
            'Scheduler Latency',
            's',
            [
              { expr: queries.schedulerLatencyP95, legend: 'P95' },
              { expr: queries.schedulerLatencyP99, legend: 'P99' },
            ],
            description='How long runnable goroutines wait to be scheduled. Rising P95 or P99 values usually indicate scheduler contention or overloaded targets.',
          ),

        gcCpuRatioTimeSeries:
          mixinUtils.dashboards.timeSeriesPanel(
            'GC CPU Ratio',
            'percentunit',
            queries.gcCpuRatio,
            'GC',
            description='Share of CPU time spent in garbage collection over time. Use it to distinguish short spikes from sustained GC pressure.',
          ),

        gcTargetOverview:
          mixinUtils.dashboards.timeSeriesPanel(
            'Next GC Target',
            'bytes',
            [
              { expr: queries.nextGcTargetTotal, legend: 'Total' },
              { expr: queries.nextGcTargetByTarget, legend: '{{ pod }} {{ container }} {{ instance }}' },
            ],
            description='Heap target for the next GC cycle, both in aggregate and by pod, container, and instance. This is a good way to see how quickly the runtime is raising its next collection goal.',
          ),

        gcCpuPhase:
          mixinUtils.dashboards.timeSeriesPanel(
            'GC CPU Phase',
            's',
            [
              { expr: queries.gcMarkAssistCpuRate, legend: 'Mark Assist' },
              { expr: queries.gcMarkDedicatedCpuRate, legend: 'Mark Dedicated' },
              { expr: queries.gcPauseCpuRate, legend: 'Pause' },
              { expr: queries.gcScavengeAssistCpuRate, legend: 'Scavenge Assist' },
              { expr: queries.gcScavengeBackgroundCpuRate, legend: 'Scavenge Background' },
            ],
            description='CPU time spent in each GC and scavenger phase when exposed by the runtime. Some environments will not expose all of these runtime CPU-class metrics.',
            stack='normal',
          ),

        gcCycles:
          mixinUtils.dashboards.timeSeriesPanel(
            'GC Cycles',
            'short',
            [
              { expr: queries.gcCyclesAutomatic, legend: 'Automatic' },
              { expr: queries.gcCyclesForced, legend: 'Forced' },
            ],
            description='Garbage collection cycle frequency. This shows whether collection pressure comes from many small cycles or occasional forced work.',
            stack='normal',
          ),

        gcDurationByQuantile:
          mixinUtils.dashboards.timeSeriesPanel(
            'GC Duration by Quantile',
            's',
            queries.gcDurationByQuantile,
            'p{{ quantile }}',
            description='Summary quantiles reported by the Go runtime for GC duration. This complements pause histograms with the runtime-provided summary view.',
          ),

        gcPauseLatency:
          mixinUtils.dashboards.timeSeriesPanel(
            'GC Pause Latency',
            's',
            [
              { expr: queries.gcPauseLatencyP95, legend: 'P95' },
              { expr: queries.gcPauseLatencyP99, legend: 'P99' },
            ],
            description='Stop-the-world pause latency percentiles. These are often the most user-visible GC latency signals for request-driven services.',
          ),

        heapBreakdown:
          mixinUtils.dashboards.timeSeriesPanel(
            'Heap Breakdown',
            'bytes',
            [
              { expr: queries.heapFreeBytesMax, legend: 'Heap Free' },
              { expr: queries.heapObjectsBytesMax, legend: 'Heap Objects' },
              { expr: queries.heapReleasedBytesMax, legend: 'Heap Released' },
              { expr: queries.heapStacksBytesMax, legend: 'Heap Stacks' },
              { expr: queries.heapUnusedBytesMax, legend: 'Heap Unused' },
              { expr: queries.osStacksBytesMax, legend: 'OS Stacks' },
              { expr: queries.metadataOtherBytesMax, legend: 'Metadata Other' },
              { expr: queries.otherBytesMax, legend: 'Other' },
            ],
            description='Heap and runtime memory classes across the selected targets. Use this to understand where the runtime is holding memory, not just how much.',
            stack='normal',
          ),

        gcScanPressure:
          mixinUtils.dashboards.timeSeriesPanel(
            'GC Scan Pressure',
            'bytes',
            [
              { expr: queries.heapScannableBytesMax, legend: 'Heap Scan' },
              { expr: queries.scanGlobalsBytesMax, legend: 'Global Scan' },
              { expr: queries.scanStackBytesMax, legend: 'Stack Scan' },
              { expr: queries.scanTotalBytesMax, legend: 'Total Scan' },
            ],
            description='Bytes the garbage collector must scan across heap, globals, and stacks. This is a good proxy for total GC scan pressure.',
          ),

        heapObjectsRate:
          mixinUtils.dashboards.timeSeriesPanel(
            'Heap Object Churn',
            'short',
            [
              { expr: queries.heapAllocsObjectsMax, legend: 'Allocs Objects' },
              { expr: queries.heapTinyAllocsObjectsMax, legend: 'Tiny Allocs' },
              { expr: queries.heapFreesObjectsMax, legend: 'Frees Objects' },
            ],
            description='Object allocation and free rate. Large gaps between allocs and frees can indicate growing live heap or churn-heavy workloads.',
            stack='normal',
          ),

        heapBytesRate:
          mixinUtils.dashboards.timeSeriesPanel(
            'Heap Byte Churn',
            'bytes',
            [
              { expr: queries.heapAllocsBytesMax, legend: 'Allocs Bytes' },
              { expr: queries.heapFreesBytesMax, legend: 'Frees Bytes' },
            ],
            description='Byte allocation and free throughput. This highlights how much heap traffic the runtime is processing over time.',
            stack='normal',
          ),

        heapAllocSize:
          mixinUtils.dashboards.timeSeriesPanel(
            'Heap Allocation Size',
            'bytes',
            [
              { expr: queries.heapAllocsBySizeBytesP95, legend: 'P95' },
              { expr: queries.heapAllocsBySizeBytesP99, legend: 'P99' },
            ],
            description='Allocation size percentiles. Larger allocation sizes can change GC behavior even when allocation counts look stable.',
          ),

        openFdsByTarget:
          mixinUtils.dashboards.timeSeriesPanel(
            'Open File Descriptors by Pod / Container / Instance',
            'short',
            queries.openFdsByTarget,
            '{{ pod }} {{ container }} {{ instance }}',
            description='Open file descriptors by pod, container, and instance. Use this alongside FD ratio to see both absolute descriptor counts and limit pressure.',
            stack='normal',
          ),

        fdUsageRatioByTarget:
          mixinUtils.dashboards.timeSeriesPanel(
            'File Descriptor Usage Ratio by Pod / Container / Instance',
            'percentunit',
            queries.fdUsageRatioByTarget,
            '{{ pod }} {{ container }} {{ instance }}',
            description='Open file descriptors divided by the configured maximum, grouped by pod, container, and instance. This is the better alert-style view for descriptor exhaustion risk.',
          ),

        mutexWaitSecondsByTarget:
          mixinUtils.dashboards.timeSeriesPanel(
            'Mutex Wait by Pod / Container / Instance',
            's',
            queries.mutexWaitSecondsByTarget,
            '{{ pod }} {{ container }} {{ instance }}',
            description='Time spent waiting on mutexes by pod, container, and instance. Rising values can indicate lock contention or blocked internal coordination.',
            stack='normal',
          ),

        cgoCallsRate:
          mixinUtils.dashboards.timeSeriesPanel(
            'cgo Calls Rate by Pod / Container / Instance',
            'short',
            queries.cgoCallsRate,
            '{{ pod }} {{ container }} {{ instance }}',
            description='Rate of cgo callbacks into Go by pod, container, and instance. This can help explain thread growth, scheduler behavior, or CPU patterns caused by native code boundaries.',
          ),
      };

      local rows =
        [
          row.new('Overview') +
          row.gridPos.withX(0) +
          row.gridPos.withY(0) +
          row.gridPos.withW(24) +
          row.gridPos.withH(1),
        ] +
        grid.wrapPanels(
          [
            panels.instancesCount,
            panels.averageRss,
            panels.totalCpuUsage,
            panels.totalGoroutines,
          ],
          panelWidth=6,
          panelHeight=4,
          startY=1,
        ) +
        [panels.goInfoTable] +
        [
          row.new('CPU and Scheduling') +
          row.gridPos.withX(0) +
          row.gridPos.withY(19) +
          row.gridPos.withW(24) +
          row.gridPos.withH(1),
        ] +
        grid.wrapPanels(
          [
            panels.cpuUsageByTarget,
            panels.goroutinesByTarget,
            panels.runnableGoroutinesByTarget,
            panels.threadsByTarget,
            panels.schedulerLatency,
            panels.gcCpuRatioTimeSeries,
          ],
          panelWidth=12,
          panelHeight=8,
          startY=20,
        ) +
        [
          row.new('Memory') +
          row.gridPos.withX(0) +
          row.gridPos.withY(44) +
          row.gridPos.withW(24) +
          row.gridPos.withH(1),
        ] +
        grid.wrapPanels(
          [
            panels.memoryUsageByTarget,
            panels.runtimeFootprint,
            panels.heapBreakdown,
            panels.gcScanPressure,
            panels.gcTargetOverview,
            panels.heapAllocSize,
          ],
          panelWidth=12,
          panelHeight=8,
          startY=45,
        ) +
        [
          row.new('Garbage Collection') +
          row.gridPos.withX(0) +
          row.gridPos.withY(69) +
          row.gridPos.withW(24) +
          row.gridPos.withH(1),
        ] +
        grid.wrapPanels(
          [
            panels.gcCpuPhase,
            panels.gcCycles,
            panels.gcDurationByQuantile,
            panels.gcPauseLatency,
            panels.heapObjectsRate,
            panels.heapBytesRate,
          ],
          panelWidth=12,
          panelHeight=8,
          startY=70,
        ) +
        [
          row.new('Contention and OS') +
          row.gridPos.withX(0) +
          row.gridPos.withY(94) +
          row.gridPos.withW(24) +
          row.gridPos.withH(1),
        ] +
        grid.wrapPanels(
          [
            panels.openFdsByTarget,
            panels.fdUsageRatioByTarget,
            panels.mutexWaitSecondsByTarget,
            panels.cgoCallsRate,
          ],
          panelWidth=12,
          panelHeight=8,
          startY=95,
        );

      mixinUtils.dashboards.bypassDashboardValidation +
      dashboard.new('Go / Overview') +
      dashboard.withDescription('Go runtime health dashboard for CPU, memory, garbage collection, scheduling, and file descriptor pressure. %s' % mixinUtils.dashboards.dashboardDescriptionLink('go-mixin', 'https://github.com/adinhodovic/go-mixin')) +
      dashboard.withUid($._config.dashboardIds[dashboardName]) +
      dashboard.withTags($._config.tags) +
      dashboard.withTimezone('utc') +
      dashboard.withEditable(false) +
      dashboard.time.withFrom('now-1h') +
      dashboard.time.withTo('now') +
      dashboard.withVariables(variables) +
      dashboard.withPanels(rows) +
      dashboard.withAnnotations(mixinUtils.dashboards.annotations($._config, defaultFilters)),
  },
}
