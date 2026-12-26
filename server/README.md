# Bandwidth Monitor Server Scripts

Shell scripts for bandwidth monitoring on AsusWRT-Merlin routers.

## Files

| File | Purpose |
|------|---------|
| bwmon.sh | Core monitoring script - uses iptables and ip6tables to count traffic |
| S80bwmon | Init script - manages cron jobs for scheduled updates |
| install.sh | Installer - sets up dependencies and copies files |
| uninstall.sh | Clean removal of all installed files |
| sample-lighttpd-index.html | Sample landing page for lighttpd |

## How It Works

### Data Collection

1. **iptables and ip6tables chains** (`RRDIPT`) count bytes per IP address
2. **Cron job** runs `bwmon.sh update` to collect data (see [Cron Schedule](#cron-schedule))
3. **MAC lookup** attributes the traffic of each IP address to a MAC, in this order:
   - ARP table (`/proc/net/arp`), zero MACs excluded; for an IPv6 address, the neighbor table (`ip -6 neigh`)
   - `hosts.seen`, for devices that left the network
   - No MAC: `WARNING` in the log, the traffic is not saved
4. **IPv6**
   - Skipped when `ip6tables -nL FORWARD` fails (no IPv6 support on the router)
   - Link-local addresses (`fe80::/10`) are not counted
   - IPv6 traffic is added to the record of the MAC; an IPv6 address does not replace the IPv4 address of a record
5. **User resolution** maps MAC/IP to usernames, in this order:
   - The IP address in the first of these files that exists: `/etc/hosts.dnsmasq`, `/etc/dnsmasq/hosts/hosts`, `/etc/hosts`
   - The MAC in NVRAM `custom_clientlist`
   - No name: the MAC is the username

### Data Flow

```
Router Traffic
      │
      ▼ (iptables and ip6tables RRDIPT chains)
bwmon.sh update
      │
      ▼ (writes)
usage.db ──► lighttpd ──► React Frontend
```

## Commands

### bwmon.sh

```bash
bwmon.sh setup <path>    # Create iptables and ip6tables rules, disable the Flow Cache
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
| bwmon_setup | Every 1 minute | Ensure iptables and ip6tables rules exist and the Flow Cache is disabled |
| bwmon_update | Every 30 minutes | Collect and publish data |

## Data Format

### Input Database (bwmonUsage.db)

```
YYYY-MM,MAC,IP,USAGE_IN,USAGE_OUT,CREATE_TIME,UPDATE_TIME
```

### Seen Hosts (hosts.seen)

Written by `bwmon.sh setup`, one line per IPv4 or IPv6 address with the newest MAC:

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
- `IP` is an IPv4 address, or an IPv6 address when the device has no IPv4 traffic record
- Times are Unix timestamps

## Development Constraints

- **POSIX shell only** - No bash-isms (runs on router's busybox shell)
- **No `command -v`, no `mktemp`** - The router (BusyBox v1.25.1) has neither; use `type` and `/tmp/<name>_$$.tmp`. Exceptions: the Flow Cache test in `bwmon.sh` and `install.sh` tries `type fc` first and `command -v fc` second; the temporary file of `hosts.seen` is in the data folder, because `mv` is atomic only inside one file system
- **Use `bc` for math** - Shell has no built-in arithmetic for large numbers
- **`awk` for full-field matches** - `bwmon.sh setup` and `bwmon.sh publish` need the BusyBox `awk` of the router (v1.25.1 has it, with `-v`)
- **File locking** - Uses `/tmp/bwmon.lock` to prevent concurrent updates
- **Flow Cache** - Disabled automatically for accurate packet counting (`install.sh` and every `bwmon.sh update` run `fc disable`; `bwmon.sh setup` runs it when `fc status` shows that the Flow Cache is enabled, for example after a reboot); this can reduce router throughput
- **ShellCheck** - CI runs `shellcheck -s sh` on the scripts (see `.github/workflows/ci.yml`); scripts must pass

## Tests

Precondition: a running Docker daemon.

```bash
sh server/test/run.sh
```

The run prints the line coverage of `server/bwmon.sh` (minimum 100%) and writes the reports to `server/test/reports/coverage`.

The `server_tests` job in CI runs them.

### Router check

`server/test/check.sh` is a developer tool that runs on the router. It is not in the install package, and it has no tests.

```bash
scp server/test/check.sh <user>@<router_ip>:/tmp/check.sh
ssh <user>@<router_ip> sh /tmp/check.sh          # PASS, FAIL and SKIP lines
ssh <user>@<router_ip> sh /tmp/check.sh raw      # Also the command output that bwmon.sh reads
ssh <user>@<router_ip> sh /tmp/check.sh summary <path>  # Data folder other than /opt/share/bwmon
ssh <user>@<router_ip> sh /tmp/check.sh probe    # Real rule format of iptables and ip6tables
```

- `summary` and `raw` are read-only: they list rules and counters without a reset, and they write no file
- `probe` is not read-only: it creates the chain `BWMON_CHECK` in `iptables` and `ip6tables`, adds two rules for a documentation address, lists them and deletes the chain; no chain refers to it, thus no traffic goes through it. It shows if `bwmon.sh` finds its rules and reads its counter rows with the tools of the router
- `INFO` lines show counts and ages, not addresses
- `FAIL`: `bwmon.sh` does not work correctly on this router; the error output of the failed command is above the line
- `SKIP`: the check does not apply (for example no `ip6tables`, or `bwmon.sh setup` did not run)
- Exit code 1 when a check fails
- The `raw` output has the IP and MAC addresses of the network; remove them before you publish the report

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
