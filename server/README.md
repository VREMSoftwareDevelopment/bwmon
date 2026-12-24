# Bandwidth Monitor Server Scripts

Shell scripts for bandwidth monitoring on AsusWRT-Merlin routers.

## Files

| File | Purpose |
|------|---------|
| bwmon.sh | Core monitoring script - uses iptables to count traffic |
| S80bwmon | Init script - manages cron jobs for scheduled updates |
| install.sh | Installer - sets up dependencies and copies files |
| uninstall.sh | Clean removal of all installed files |
| sample-lighttpd-index.html | Sample landing page for lighttpd |

## How It Works

### Data Collection

1. **iptables chain** (`RRDIPT`) counts bytes per IP address
2. **Cron job** runs `bwmon.sh update` to collect data (see [Cron Schedule](#cron-schedule))
3. **MAC lookup** attributes the traffic of each IP address to a MAC, in this order:
   - ARP table (`/proc/net/arp`), zero MACs excluded
   - `hosts.seen`, for devices that left the network
   - No MAC: `WARNING` in the log, the traffic is not saved
4. **User resolution** maps MAC/IP to usernames via:
   - `/etc/hosts.dnsmasq`
   - `/etc/dnsmasq/hosts/hosts`
   - `/etc/hosts`
   - NVRAM `custom_clientlist`

### Data Flow

```
Router Traffic
      │
      ▼ (iptables RRDIPT chain)
bwmon.sh update
      │
      ▼ (writes)
usage.db ──► lighttpd ──► React Frontend
```

## Commands

### bwmon.sh

```bash
bwmon.sh setup <path>    # Create iptables rules
bwmon.sh update <path>   # Collect data and publish
bwmon.sh publish <path>  # Publish without collecting
```

### S80bwmon (Service)

```bash
/opt/etc/init.d/S80bwmon start    # Start cron jobs
/opt/etc/init.d/S80bwmon stop     # Stop cron jobs
/opt/etc/init.d/S80bwmon restart  # Restart service
/opt/etc/init.d/S80bwmon check    # List active cron jobs
```

## Cron Schedule

| Job | Frequency | Purpose |
|-----|-----------|---------|
| bwmon_setup | Every 1 minute | Ensure iptables rules exist |
| bwmon_update | Every 30 minutes | Collect and publish data |

## Data Format

### Input Database (bwmonUsage.db)

```
YYYY-MM,MAC,IP,USAGE_IN,USAGE_OUT,CREATE_TIME,UPDATE_TIME
```

### Seen Hosts (hosts.seen)

Written by `bwmon.sh setup`, one line per IP address with the newest MAC:

```
IP MAC
```

### Output Database (usage.db)

Served to the React frontend:

```
YYYY-MM,IP,MAC,USER,USAGE_IN,USAGE_OUT,CREATE_TIME,UPDATE_TIME
```

- The first line is a `/*Bandwidth Monitor Data*/` header; the UI skips it (it ignores lines with fewer than 8 fields)
- Usage values are in kilobytes
- Times are Unix timestamps

## Development Constraints

- **POSIX shell only** - No bash-isms (runs on router's busybox shell)
- **No `command -v`, no `mktemp`** - The router (BusyBox v1.25.1) has neither; use `type` and `/tmp/<name>_$$.tmp`. Exception: the temporary file of `hosts.seen` is in the data folder, because `mv` is atomic only inside one file system
- **Use `bc` for math** - Shell has no built-in arithmetic for large numbers
- **`awk` for full-field matches** - `bwmon.sh setup` and `bwmon.sh publish` need the BusyBox `awk` of the router (v1.25.1 has it, with `-v`)
- **File locking** - Uses `/tmp/bwmon.lock` to prevent concurrent updates
- **Flow Cache** - Disabled automatically for accurate packet counting (`install.sh` and every `bwmon.sh update` run `fc disable`); this can reduce router throughput
- **ShellCheck** - CI runs `shellcheck -s sh server/*.sh server/S80bwmon scripts/release.sh test/server/*.sh test/server/stubs/*`; scripts must pass

## Tests

Precondition: a running Docker daemon.

```bash
sh test/server/run.sh
```

The `server_tests` job in CI runs them.

## Installation Paths

| Source | Destination |
|--------|-------------|
| bwmon.sh | /opt/share/bwmon/ |
| S80bwmon | /opt/etc/init.d/ |
| react/build/* | /opt/share/www/bwmon/ |
| sample-lighttpd-index.html | /opt/share/www/ |

## Logs

Log file: `/opt/var/log/bwmon.log`

---

For requirements and installation instructions, see the main [README.md](../README.md).
