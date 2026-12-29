# blood-top

A fast, accessible, traditional Task-Manager-style terminal system monitor for Linux written in pure [Blood](https://github.com/anomalyco/blood) (`blood 0.0.25`) using `pkg/tui` and `pkg/terminal` — with zero C sources.

Instead of `btop`'s dense multi-panel grid, `blood-top` is organized like a classic Task Manager: four clear tabs, plain-English labels, PID-sticky selection, safe signal confirmation dialogs, and high-contrast themes.

## Features

- **4 clean Task-Manager tabs**:
  - **Processes (`1`)**: clickable summary strip (auto-hidden below 20 rows), instant search (`/`), filter chips (`Tree`, `My Procs`, `Kernel`), sortable headers with `▼`/`▲` indicators, virtualized rendering, responsive column hiding on narrow terminals (down to `80×24`), and PID-sticky row selection.
  - **Performance (`2`)**: split view with CPU, Memory, Disk, Network, and GPU categories, high-resolution **Braille 2×4 charts** (with automatic fallback to quadrant blocks or ASCII on limited terminals), Y-axis labels, and per-core CPU bars.
  - **System (`3`)**: hardware & OS summary, per-core utilization grid, memory & swap breakdown, thermal sensors, disk devices, network interfaces, and `blood-top` self-performance counters (sample latency µs, render latency µs).
  - **Help (`4` or `?`)**: scannable keyboard and mouse reference.
- **Safe process management**: Process Inspector modal (`Enter`) showing full sanitized command line and metadata, plus confirmation dialogs before `End Task` (`SIGTERM`) or `Force Kill` (`SIGKILL`), and one-key pause/resume (`SIGSTOP`/`SIGCONT`).
- **Accessibility first**:
  - 3 built-in themes: **Dark**, **Light**, and **High Contrast** (`T` to cycle, or `--theme dark|light|hc`), with graceful `Mono`/`C16`/`C256` fallback.
  - Plain-English process states (`Running`, `Sleeping`, `Disk Wait`, `Stopped`, `Zombie`, `Idle`).
  - Every external string (`name`, `cmdline`, `user`, `hostname`, devices, sensors) is rendered via `v.text_untrusted(...)` to prevent terminal escape injection.
- **Full keyboard & mouse support**: clickable tabs, summary cards, column headers, filter toggles, modal buttons, table rows, and mouse-wheel scrolling.

## Performance vs `btop`

Measured on Linux x86_64 (Arch Linux, Intel Core Ultra 9 288V, 8 logical cores, 361 processes / 1,047 threads, `120×36` PTY):

| Metric | `blood-top` (`--opt 3 --lto thin`) | `/usr/bin/btop` |
| --- | --- | --- |
| Resident memory (RSS, initial PTY) | **3.8 MB** (`3,844 KiB`) | 9.0 MB (`9,208 KiB`) |
| Resident memory (RSS, after all tabs/themes) | **3.9 MB** (`4,012 KiB`) | — |
| Collector sample latency (`--bench-samples 50`) | **4.28 ms avg** (`3.04` min / `5.33` max) | — |
| Time to first frame bytes (PTY) | **1.2 ms** | — |
| Initial frame size (PTY bytes) | **10.7 KB** (`10,681 B`) | 36.6 KB (`37,457 B`) |
| Binary size | **1.4 MB** | 1.6 MB |
| C sources in project | **0** (pure Blood + `pkg/tui`) | C++ |

### Why it stays fast & tiny

- **Persistent file descriptors** for `/proc/stat`, `/proc/meminfo`, `/proc/loadavg`, `/proc/uptime`, `/proc/diskstats`, and `/proc/net/dev`, read via `pread(..., 0)` into a reused scratch buffer.
- **One-time startup discovery** for `/etc/passwd`, `/proc/cpuinfo`, hostname/kernel, `hwmon` thermal sensors, and DRM GPU paths.
- **PID metadata cache** keyed by `pid` and validated by `starttime_ticks` (detecting PID reuse) with O(1) dead-PID pruning via `Set<u32>`.
- **Virtualized table rendering**: only visible rows (`visible_bounds`) are declared into the TUI tree per frame.
- **Zero-copy reused ring buffers** (`HISTORY_CAP = 120`) for all charts.

## Build & Run

Requires [Blood](https://github.com/anomalyco/blood) `0.0.25` and Clang 16+ (plus `ld.lld` if using `--lto thin`).

```sh
# Run checks, lints, and tests
blood check
blood lint
blood test

# Build optimized release binary
blood build btop.main -o ./blood-top --opt 3 --lto thin

# Launch interactive TUI
./blood-top
```

If your terminal supports Braille/octant glyphs and doesn't answer `XTVERSION`, force them with:

```sh
BLOOD_TERM_GLYPHS=octant ./blood-top
```

### CLI Options

| Flag | Description |
| --- | --- |
| `-i, --interval MS` | Refresh interval in milliseconds (`250..5000`, default `1000`) |
| `--theme MODE` | Initial theme: `dark`, `light`, or `hc` (High Contrast) |
| `--once` | Collect two samples (150 ms apart), print a plain-text summary, and exit |
| `--bench-samples N` | Benchmark `N` collector samples after 3 warmups and report min/avg/max µs + RSS |
| `-V, --version` | Print version and exit |
| `-h, --help` | Print help and keybindings and exit |

## Keyboard & Mouse Shortcuts

| Scope | Key / Action | Effect |
| --- | --- | --- |
| Global | `1`–`4` / `Tab` / `Shift+Tab` | Switch tabs (`Processes`, `Performance`, `System`, `Help`) |
| Global | `Space` / `F5` | Pause updates / refresh immediately |
| Global | `+` or `=` / `-` | Faster / slower refresh (`250`, `500`, `1000`, `2000`, `5000` ms) |
| Global | `T` | Cycle theme (`Dark` → `Light` → `High Contrast`) |
| Global | `?` | Toggle Help tab |
| Global | `q` / `Ctrl+C` | Quit cleanly (restores terminal state) |
| Processes | `/` | Focus live search box (`Esc` clears/exits) |
| Processes | `↑`/`↓`, `j`/`k`, `PgUp`/`PgDn`, `Home`/`End`, mouse wheel | Move selection (PID-sticky across refreshes) |
| Processes | `Enter` | Open Process Inspector modal |
| Processes | `x` / `Delete` | End task (`SIGTERM`, confirmation dialog) |
| Processes | `X` | Force kill (`SIGKILL`, confirmation dialog) |
| Processes | `p` | Pause / resume selected process (`SIGSTOP` / `SIGCONT`) |
| Processes | `s` / `S` or `R` | Cycle sort column / flip sort direction |
| Processes | `t` / `u` / `K` | Toggle tree view / my processes / kernel threads |
| Performance | `↑`/`↓`, `j`/`k`, or `c`/`m`/`d`/`n`/`g` | Switch CPU / Memory / Disk / Network / GPU |

## Project Layout

```text
src/
├── main.blood             # CLI flags, --once, --bench-samples, custom TUI canvas loop
├── model/types.blood      # Shared snapshots, RingBuf, Msg, ModalKind, AppState
├── util/format.blood      # Human-readable units, durations, ASCII matching, padding
├── sys/                   # Persistent-FD Linux /proc & /sys collector + MemFs/live tests
│   ├── collector.blood
│   ├── proc_io.blood
│   ├── cpu.blood
│   ├── mem.blood
│   ├── disk_net.blood
│   ├── gpu_therm.blood
│   ├── procs.blood
│   └── sys_tests.blood
├── app/                   # Filtering, sorting, cycle-safe DFS tree, CLI parser, reducer
│   ├── filter_sort.blood
│   ├── reducer.blood
│   └── app_tests.blood
└── ui/                    # 3 accessible themes, Braille charts, Task Manager views
    ├── theme.blood
    ├── charts.blood
    ├── components.blood
    ├── view_processes.blood
    ├── view_performance.blood
    ├── view_system.blood
    ├── render.blood
    └── ui_tests.blood
```

## License

Built with [Blood](https://github.com/anomalyco/blood). Add a license file if you redistribute binaries.
