{
  den.aspects.escalate.nixos.codyos.escalate.problems =
    let
      heat = "Find what is driving it and whether that work is succeeding.";
      disk = "Find what is reading or writing and whether it needs to.";
      memory = "Find what used the memory and whether that is normal for it.";
    in
    {
      memory-low = {
        when = "node_memory_MemAvailable_bytes / node_memory_MemTotal_bytes * 100 < 10";
        for = "15m";
        message = ''{{ $labels.host }} is almost out of memory. Less than 10% has been free for 15 minutes, and {{ $value | printf "%.0f" }}% is left.'';
        task = memory;
      };

      memory-kill = {
        when = "max by (host) (increase(node_vmstat_oom_kill[10m])) > 0";
        message = "{{ $labels.host }} ran out of memory. It had to kill a running process to recover.";
        task = memory;
      };

      gpu-hot = {
        when = "max by (host) (nvidia_smi_temperature_gpu) > 83";
        for = "10m";
        message = ''The {{ $labels.host }} graphics card is running hot. It has been above 83°C for 10 minutes and is now at {{ $value | printf "%.0f" }}°C.'';
        task = heat;
      };

      cpu-hot = {
        when = ''max by (host) (node_hwmon_temp_celsius{chip="platform_coretemp_0"}) > 85'';
        for = "10m";
        message = ''The {{ $labels.host }} processor is running hot. It has been above 85°C for 10 minutes and is now at {{ $value | printf "%.0f" }}°C.'';
        task = heat;
      };

      ssd-hot = {
        when = ''max by (host, chip) (node_hwmon_temp_celsius{chip=~"nvme.*", sensor="temp1"}) > 80'';
        for = "10m";
        message = ''An SSD in {{ $labels.host }} is running hot. {{ $labels.chip }} has been above 80°C for 10 minutes and is now at {{ $value | printf "%.0f" }}°C.'';
        task = heat;
      };

      cpu-busy = {
        when = ''(100 * (1 - avg by (host) (rate(node_cpu_seconds_total{mode="idle"}[2h]))) > 70 and on (host) count_over_time(node_load1[2h]) > 110) unless on () (hour() >= 6 < 14)'';
        message = ''{{ $labels.host }} has been working unusually hard. Its processor has averaged {{ $value | printf "%.0f" }}% over two hours.'';
        task = heat;
      };

      disk-stalled = {
        when = "rate(node_pressure_io_waiting_seconds_total[30m]) * 100 > 20";
        message = ''{{ $labels.host }} keeps waiting on its disks. Programs were stalled {{ $value | printf "%.0f" }}% of the last 30 minutes.'';
        task = disk;
      };

      ssd-writes = {
        when = ''increase(node_disk_written_bytes_total{device=~"nvme.*"}[24h]) / 1e9 > 500'';
        message = ''An SSD in {{ $labels.host }} is being worn down quickly. {{ $labels.device }} took {{ $value | printf "%.0f" }} GB of writes in a day.'';
        task = disk;
      };

      disk-full = {
        when = ''node_filesystem_avail_bytes{mountpoint="/"} / node_filesystem_size_bytes * 100 < 10'';
        for = "10m";
        message = ''The {{ $labels.host }} main disk is almost full. {{ $value | printf "%.0f" }}% is left.'';
        task = "Find what is growing and stop it at the source.";
      };

      zfs-unhealthy = {
        when = ''node_zfs_zpool_state{state!="online"} == 1'';
        message = "The {{ $labels.zpool }} storage pool on {{ $labels.host }} is not healthy. ZFS reports it as {{ $labels.state }}.";
        task = "Work out whether it is a setting, a cable or a drive. Ask before changing the pool.";
      };

      drive-failing = {
        when = "smartctl_device_smart_status != 1 or smartctl_device_critical_warning > 0 or smartctl_device_media_errors > 0";
        message = "A drive in {{ $labels.host }} may be failing. {{ $labels.device }} is reporting errors or a failed health check.";
        task = "Confirm which drive, check the backups, and tell me what to buy.";
      };

      drive-bad-sectors = {
        when = ''max by (host, device) (smartctl_device_attribute{attribute_id=~"197|198", attribute_value_type="raw"} > 0 or increase(smartctl_device_attribute{attribute_id=~"5|187", attribute_value_type="raw"}[7d]) > 0)'';
        message = "A hard drive in {{ $labels.host }} may be starting to fail. {{ $labels.device }} has unreadable sectors or has had new ones in the last week.";
        task = "Confirm which drive, check the backups, and tell me what to buy.";
      };

      ssd-worn = {
        when = "smartctl_device_percentage_used >= 80";
        message = ''An SSD in {{ $labels.host }} is nearly worn out. {{ $labels.device }} has used {{ $value | printf "%.0f" }}% of its rated life.'';
        task = "Confirm which drive, check the backups, and tell me what to buy.";
      };
    };
}
