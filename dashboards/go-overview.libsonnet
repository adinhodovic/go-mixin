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
            description='Number of targets currently exposing Go runtime metrics for the selected filters. Use it to confirm scope before comparing totals or averages.',
          ),

        totalCpuUsage:
          mixinUtils.dashboards.statPanel(
            'CPU Cores',
            'short',
            queries.totalCpuUsage,
            description='Total CPU cores consumed by the selected Go processes. Start here for saturation checks: if this climbs unexpectedly, compare it with scheduler latency and then use the per-target CPU panel to see whether one target or the whole fleet is driving the increase.',
          ),

        totalGoroutines:
          mixinUtils.dashboards.statPanel(
            'Goroutines',
            'short',
            queries.totalGoroutines,
            description='Current goroutine count across all selected targets. Watch for sharp growth, sustained elevation, or leaks.',
          ),

        averageRss:
          mixinUtils.dashboards.statPanel(
            'Memory Used',
            'bytes',
            queries.averageRssBytes,
            description='Average resident memory across the selected targets. Start here for memory-pressure checks: it reflects memory currently resident in RAM and is the fastest way to spot leaks, step changes in working set size, or steady growth that needs a deeper look in Runtime Footprint and Heap Breakdown.',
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
            description='Runtime settings reported by each target, including Go version, GOMAXPROCS, and GOMEMLIMIT when it is set.',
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
            description='CPU cores consumed by each pod, container, and instance. Use this after the aggregate CPU stat to see whether elevated usage is concentrated in a few hot targets or spread across the fleet, which is often the quickest clue about whether you are dealing with skew, noisy neighbors, or broad workload growth.',
            stack='normal',
          ),

        memoryUsageByTarget:
          mixinUtils.dashboards.timeSeriesPanel(
            'Memory Usage by Pod / Container / Instance',
            'bytes',
            queries.memoryUsageByTarget,
            '{{ pod }} {{ container }} {{ instance }}',
            description='Resident memory by pod, container, and instance. This is the clearest per-target view of process memory use.',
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
            description='Runtime memory footprint compared with the next GC target and configured memory limit. This is the key interpretation panel for memory pressure: it shows whether current growth still fits within the runtime\'s expected GC envelope or whether the process is pushing toward its next GC goal or a configured cap such as GOMEMLIMIT.',
          ),

        goroutinesByTarget:
          mixinUtils.dashboards.timeSeriesPanel(
            'Goroutines by Pod / Container / Instance',
            'short',
            queries.goroutinesByTarget,
            '{{ pod }} {{ container }} {{ instance }}',
            description='Goroutine count by pod, container, and instance. Use it to find which targets are carrying the most concurrency.',
            stack='normal',
          ),

        runnableGoroutinesByTarget:
          mixinUtils.dashboards.timeSeriesPanel(
            'Runnable Goroutines by Pod / Container / Instance',
            'short',
            queries.runnableGoroutinesByTarget,
            '{{ pod }} {{ container }} {{ instance }}',
            description='Runnable goroutines waiting to be scheduled by pod, container, and instance. Growth here points to scheduler backlog on specific targets.',
            stack='normal',
          ),

        threadsByTarget:
          mixinUtils.dashboards.timeSeriesPanel(
            'Threads by Pod / Container / Instance',
            'short',
            queries.threadsByTarget,
            '{{ pod }} {{ container }} {{ instance }}',
            description='Operating system threads used by each Go process, grouped by pod, container, and instance. Use it to spot thread growth from blocking work or cgo.',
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
            description='How long runnable goroutines wait to be scheduled. This is the main contention signal in the dashboard: rising P95 or P99 usually means scheduler pressure, CPU saturation, or overloaded targets, especially when runnable goroutines and thread counts are increasing at the same time.',
          ),

        gcCpuRatioTimeSeries:
          mixinUtils.dashboards.timeSeriesPanel(
            'GC CPU Ratio',
            'percentunit',
            queries.gcCpuRatio,
            'GC',
            description='Share of CPU time spent in garbage collection over time. Start here for GC-pressure checks: it separates brief spikes from sustained GC cost and helps answer whether elevated CPU is coming from application work or from the runtime spending more time reclaiming memory.',
          ),

        gcTargetOverview:
          mixinUtils.dashboards.timeSeriesPanel(
            'Next GC Target',
            'bytes',
            [
              { expr: queries.nextGcTargetTotal, legend: 'Total' },
              { expr: queries.nextGcTargetByTarget, legend: '{{ pod }} {{ container }} {{ instance }}' },
            ],
            description='Heap target for the next GC cycle in total and by pod, container, and instance. Rising targets show the runtime allowing more live heap before collecting.',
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
            description='CPU time spent in each GC and scavenger phase when the runtime exposes those metrics. Missing series are normal in some environments.',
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
            description='Garbage collection cycle frequency, split between automatic and forced runs. Use it to see whether pressure comes from steady churn or forced work.',
            stack='normal',
          ),

        gcDurationByQuantile:
          mixinUtils.dashboards.timeSeriesPanel(
            'GC Duration by Quantile',
            's',
            queries.gcDurationByQuantile,
            'p{{ quantile }}',
            description='GC duration quantiles reported by the Go runtime. This complements pause histograms with the runtime\'s own summary view.',
          ),

        gcPauseLatency:
          mixinUtils.dashboards.timeSeriesPanel(
            'GC Pause Latency',
            's',
            [
              { expr: queries.gcPauseLatencyP95, legend: 'P95' },
              { expr: queries.gcPauseLatencyP99, legend: 'P99' },
            ],
            description='Stop-the-world pause latency percentiles. This is usually the most user-visible GC panel for request-driven services: sustained increases here often correlate with tail-latency regressions even when total GC CPU looks acceptable, so it is a good place to confirm whether GC is affecting service behavior.',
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
            description='Heap and runtime memory classes across the selected targets. Use it to see where memory is held, not just the total amount.',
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
            description='Bytes the garbage collector must scan across heap, globals, and stacks. This is a strong proxy for overall GC scan pressure.',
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
            description='Object allocation and free rate. Large gaps between allocs and frees can point to live-heap growth or churn-heavy workloads.',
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
            description='Byte allocation and free throughput. Use it to measure how much heap traffic the runtime is processing over time.',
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
            description='Allocation size percentiles. Larger allocations can change GC behavior even when allocation counts stay flat.',
          ),

        openFdsByTarget:
          mixinUtils.dashboards.timeSeriesPanel(
            'Open File Descriptors by Pod / Container / Instance',
            'short',
            queries.openFdsByTarget,
            '{{ pod }} {{ container }} {{ instance }}',
            description='Open file descriptors by pod, container, and instance. Pair it with FD ratio to compare absolute usage with limit pressure.',
            stack='normal',
          ),

        fdUsageRatioByTarget:
          mixinUtils.dashboards.timeSeriesPanel(
            'File Descriptor Usage Ratio by Pod / Container / Instance',
            'percentunit',
            queries.fdUsageRatioByTarget,
            '{{ pod }} {{ container }} {{ instance }}',
            description='Open file descriptors divided by the configured maximum, grouped by pod, container, and instance. Start here for exhaustion checks: it normalizes raw descriptor usage against each target\'s limit, makes unlike targets comparable, and shows who is actually closest to running out.',
          ),

        mutexWaitSecondsByTarget:
          mixinUtils.dashboards.timeSeriesPanel(
            'Mutex Wait by Pod / Container / Instance',
            's',
            queries.mutexWaitSecondsByTarget,
            '{{ pod }} {{ container }} {{ instance }}',
            description='Time spent waiting on mutexes by pod, container, and instance. Rising values can indicate lock contention or blocked coordination.',
            stack='normal',
          ),

        cgoCallsRate:
          mixinUtils.dashboards.timeSeriesPanel(
            'cgo Calls Rate by Pod / Container / Instance',
            'short',
            queries.cgoCallsRate,
            '{{ pod }} {{ container }} {{ instance }}',
            description='Rate of cgo callbacks into Go by pod, container, and instance. Use it to explain thread growth, scheduler shifts, or CPU patterns tied to native code.',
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
      dashboard.withDescription('Go runtime health dashboard covering CPU, memory, garbage collection, scheduling, contention, and file descriptor pressure. %s' % mixinUtils.dashboards.dashboardDescriptionLink('go-mixin', 'https://github.com/adinhodovic/go-mixin')) +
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
