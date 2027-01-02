{ den, ... }:
{
  den.aspects.monitoring.collector.includes = [ den.aspects.healthy-hosts ];

  den.aspects.healthy-hosts.meta.need = {
    experience = "Both machines stay fast and healthy, and I hear about a failing part before I lose anything.";
    partOf = null;
    servedBy = [ "services.prometheus" ];
    alerts =
      { config, lib, ... }:
      let
        heat = "Find what is driving it and whether that work is succeeding.";
        disk = "Find what is reading or writing and whether it needs to.";
        memory = "Find what used the memory and whether that is normal for it.";
      in
      {
        service-failed = {
          expr = ''node_systemd_unit_state{state="failed", name!~"${lib.concatStringsSep "|" config.codyos.escalate.handledUnits}"} == 1'';
          for = "1h";
          summary = "{{ $labels.name }} failed on {{ $labels.host }}. It has been in a failed state for over an hour.";
          runbook = "If the system manager on that host does not know the unit, it is a user service: use systemctl --user and journalctl --user there.";
        };

        system-degraded = {
          expr = ''node_systemd_system_running{job=~"server|client"} == 0 unless on (host) node_systemd_unit_state{state="failed", job=~"server|client"} == 1'';
          for = "1h";
          summary = "{{ $labels.host }} reports a degraded system. It has done so for over an hour with no failed service to explain it.";
          runbook = "No unit may show as failed. Check for startup ordering loops.";
        };

        memory-low = {
          expr = "node_memory_MemAvailable_bytes / node_memory_MemTotal_bytes * 100 < 10";
          for = "15m";
          summary = ''{{ $labels.host }} is almost out of memory. Less than 10% has been free for 15 minutes, and {{ $value | printf "%.0f" }}% is left.'';
          runbook = memory;
        };

        memory-kill = {
          expr = "max by (host) (increase(node_vmstat_oom_kill[10m])) > 0";
          summary = "{{ $labels.host }} ran out of memory. It had to kill a running process to recover.";
          runbook = memory;
        };

        cpu-hot = {
          expr = ''max by (host) (node_hwmon_temp_celsius{chip="platform_coretemp_0"}) > 85'';
          for = "10m";
          summary = ''The {{ $labels.host }} processor is running hot. It has been above 85°C for 10 minutes and is now at {{ $value | printf "%.0f" }}°C.'';
          runbook = heat;
        };

        ssd-hot = {
          expr = ''max by (host, chip) (node_hwmon_temp_celsius{chip=~"nvme.*", sensor="temp1"}) > 80'';
          for = "10m";
          summary = ''An SSD in {{ $labels.host }} is running hot. {{ $labels.chip }} has been above 80°C for 10 minutes and is now at {{ $value | printf "%.0f" }}°C.'';
          runbook = heat;
        };

        cpu-busy = {
          expr = ''(100 * (1 - avg by (host) (rate(node_cpu_seconds_total{mode="idle"}[2h]))) > 70 and on (host) count_over_time(node_load1[2h]) > 110) unless on () (hour() >= 6 < 14)'';
          summary = ''{{ $labels.host }} has been working unusually hard. Its processor has averaged {{ $value | printf "%.0f" }}% over two hours.'';
          runbook = heat;
        };

        disk-stalled = {
          expr = "rate(node_pressure_io_waiting_seconds_total[30m]) * 100 > 20";
          summary = ''{{ $labels.host }} keeps waiting on its disks. Programs were stalled {{ $value | printf "%.0f" }}% of the last 30 minutes.'';
          runbook = disk;
        };

        ssd-writes = {
          expr = ''increase(node_disk_written_bytes_total{device=~"nvme.*"}[24h]) / 1e9 > 500'';
          summary = ''An SSD in {{ $labels.host }} is being worn down quickly. {{ $labels.device }} took {{ $value | printf "%.0f" }} GB of writes in a day.'';
          runbook = disk;
        };

        disk-full = {
          expr = ''node_filesystem_avail_bytes{mountpoint="/"} / node_filesystem_size_bytes * 100 < 10'';
          for = "10m";
          summary = ''The {{ $labels.host }} main disk is almost full. {{ $value | printf "%.0f" }}% is left.'';
          runbook = "Find what is growing and stop it at the source.";
        };

        zfs-unhealthy = {
          expr = ''node_zfs_zpool_state{state!="online"} == 1'';
          summary = "The {{ $labels.zpool }} storage pool on {{ $labels.host }} is not healthy. ZFS reports it as {{ $labels.state }}.";
          runbook = "Work out whether it is a setting, a cable or a drive. Ask before changing the pool.";
        };

        drive-failing = {
          expr = "smartctl_device_smart_status != 1 or smartctl_device_critical_warning > 0 or smartctl_device_media_errors > 0";
          summary = "A drive in {{ $labels.host }} may be failing. {{ $labels.device }} is reporting errors or a failed health check.";
          runbook = "Confirm which drive, check the backups, and tell me what to buy.";
        };

        drive-bad-sectors = {
          expr = ''max by (host, device) (smartctl_device_attribute{attribute_id=~"197|198", attribute_value_type="raw"} > 0 or increase(smartctl_device_attribute{attribute_id=~"5|187", attribute_value_type="raw"}[7d]) > 0)'';
          summary = "A hard drive in {{ $labels.host }} may be starting to fail. {{ $labels.device }} has unreadable sectors or has had new ones in the last week.";
          runbook = "Confirm which drive, check the backups, and tell me what to buy.";
        };

        ssd-worn = {
          expr = "smartctl_device_percentage_used >= 80";
          summary = ''An SSD in {{ $labels.host }} is nearly worn out. {{ $labels.device }} has used {{ $value | printf "%.0f" }}% of its rated life.'';
          runbook = "Confirm which drive, check the backups, and tell me what to buy.";
        };
      };
  };
}
