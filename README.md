# blood-top

A Linux system monitor written in [Blood](https://github.com/anomalyco/blood) 0.0.25 with `pkg/tui` and `pkg/terminal`. It uses your terminal’s foreground, background and ANSI palette by default, including transparent backgrounds.

## Features

- **Processes (`1`)** keeps the selected PID or app group in view across refreshes. Press `g` (or click **Group**) to roll multi-process apps like browsers into one row with summed CPU %, memory, and threads — expand/collapse inline with `Enter`, `→`/`←`, or click. Micro-bars show CPU use from 112 columns and memory from 140. Click a summary card to open its chart, click a header to sort, or use `/` to filter by name, PID, user or command. A command/group preview follows the selected row. A GPU card joins the summary from 108 columns when telemetry is available. The summary hides below 22 rows. At 80×24 the table shows name, status, CPU, memory and PID.
- **Performance (`2`)** shows CPU, memory, disk, network and GPU history. The category sidebar becomes a row of buttons below 90 columns. Charts are solid eighth-block areas with gridlines, or ASCII where the terminal needs it. Disk and network mirror the two directions around a shared zero line. The GPU page shows clock, temperature, power state, driver, power and VRAM or shared memory.
- **System (`3`)** shows CPU, GPU and OS details, per-core load, a stacked memory bar, swap, temperature bars, device and interface rates, and the monitor’s own sampling and rendering times.
- **Help (`4` or `?`)** lists keyboard and mouse actions.

Process states have symbols and plain-English labels. The inspector shows the sanitized command and metadata. End Task and Force Kill require confirmation. Pause and resume take effect immediately. External strings such as process and device names are displayed through `v.text_untrusted`.

## Performance vs `btop`

Historical measurements before the appearance update, on Linux x86_64 (Arch Linux, Intel Core Ultra 9 288V, 8 logical cores, 361 processes / 1,047 threads, `120×36` PTY):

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

## Install

```sh
curl -fsSL https://raw.githubusercontent.com/NachoOsella/blood-top/main/install.sh | bash
```

This installs the latest release in `~/.local/bin/blood-top` after checking its SHA-256, without sudo. Run it again to update. Set `BLOOD_TOP_BIN_DIR` to use another folder. The binary is built on Arch Linux for x86_64.

To publish a release, bump the version in `package.blood` and `src/main.blood` and push to `main`. CI does the rest.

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

### CLI Options

| Flag | Description |
| --- | --- |
| `-i, --interval MS` | Refresh interval in milliseconds (`250..5000`, default `1000`) |
| `--theme MODE` | Set the base preset for this run. Defaults to `terminal` when unconfigured |
| `--accent COLOR` | Override the accent for this run |
| `--config PATH` | Load and save appearance settings at this path |
| `--no-config` | Disable config reads and writes, including when `--config` is present |
| `-g, --group` | Start with processes grouped by application |
| `--once` | Collect two samples (150 ms apart), print a plain-text summary, and exit |
| `--bench-samples N` | Benchmark `N` collector samples after 3 warmups and report min/avg/max µs + RSS |
| `-V, --version` | Print version and exit |
| `-h, --help` | Print help and keybindings and exit |

## Colors and presets

Press `T` to cycle through the 14 presets below. Your choice is remembered for the next run. Terminal is the default and uses ANSI accents and a reverse-video selection with a `▸` marker. The UI also supports 256-color, 16-color and monochrome terminals.

| Preset | `--theme` and file name | Aliases |
| --- | --- | --- |
| Terminal | `terminal` | `auto` |
| Gruvbox Material (Dark Hard) | `gruvbox-material` | `gruvbox-material-dark-hard`, `gruvbox` |
| Catppuccin Mocha | `catppuccin-mocha` | `catppuccin` |
| Tokyo Night | `tokyo-night` | `tokyonight` |
| Kanagawa Wave | `kanagawa-wave` | `kanagawa` |
| Rose Pine | `rose-pine` | `rosepine` |
| Nord | `nord` | |
| Everforest Dark (Hard) | `everforest-dark-hard` | `everforest` |
| One Dark Pro | `one-dark` | `onedark` |
| Dracula | `dracula` | |
| Solarized Dark | `solarized-dark` | `solarized` |
| Dark | `dark` | |
| Light | `light` | |
| High Contrast | `hc` | `high-contrast` |

```sh
./blood-top --theme nord --accent '#ff6b6b'
./blood-top --config ./work.conf --accent palette:208
./blood-top --no-config --theme terminal
```

### Edit colors interactively

Press **`C`** or click **[C Colors]**. Changes preview immediately. Switching presets keeps your overrides. Choosing a preset saves it right away. Color overrides and **Reset Terminal** last for this session unless you press **Save**, which writes the active preset and overrides to disk, including any CLI values currently in use.

| Action | Keyboard | Mouse |
| --- | --- | --- |
| Choose the preset or a slot | `↑` / `↓` or `k` / `j` | Click a preset or slot label |
| Cycle a preset or color | `←` / `→` or `h` / `l` | Click a preset or a swatch |
| Type a color | `e` or `Enter` on a slot | Click its value |
| Apply or cancel an edit | `Enter` / `Esc` | |
| Remove the selected override | `d` or `Backspace` | |
| Reset to Terminal and clear overrides | `r` | Reset Terminal |
| Save the current appearance | `s` | Save |
| Close | `Esc` | Close or click outside |

### Theme file

The interactive UI uses `--config PATH` first, then `$XDG_CONFIG_HOME/blood-top/theme.conf` when that variable is nonempty, otherwise `~/.config/blood-top/theme.conf`. CLI theme and accent settings take precedence over the file. A missing file is fine. Choosing a preset updates only the `theme` line. Save rewrites the file with the active settings and standard comments. Both create missing parent directories.

```ini
# Example theme.conf
theme = terminal
accent = cyan
surface = default
selection_bg = palette:24
selection_fg = bright-white
chart_cpu = #4cc9f0
chart_mem = magenta
```

Omit a slot to follow the preset. Use `default` to request the terminal’s native color explicitly. Other accepted values are `#RRGGBB` (either case), `palette:0` through `palette:255`, `ansi:0` through `ansi:15`, or a named ANSI color. Names are `black`, `red`, `green`, `yellow`, `blue`, `magenta`, `cyan` and `white`, each with an optional `bright-` prefix. Empty lines, lines starting with `#` and unknown keys are ignored. An invalid setting raises a brief warning and other valid settings still apply.

| Group | Config keys |
| --- | --- |
| Interface | `accent`, `bg`, `surface`, `border`, `text`, `muted` |
| Status | `ok`, `warn`, `danger` |
| Selection | `selection_bg`, `selection_fg` |
| Charts | `chart_cpu`, `chart_mem`, `chart_disk_r`, `chart_disk_w`, `chart_net_rx`, `chart_net_tx`, `chart_gpu` |

## Keyboard & Mouse Shortcuts

| Scope | Key / Action | Effect |
| --- | --- | --- |
| Global | `1`–`4` / `Tab` / `Shift+Tab` | Switch tabs (`Processes`, `Performance`, `System`, `Help`) |
| Global | `Space` / `F5` | Pause updates / refresh immediately |
| Global | `+` or `=` / `-` | Faster / slower refresh (`250`, `500`, `1000`, `2000`, `5000` ms) |
| Global | `T` | Cycle the 14 presets |
| Global | `C` / click [C Colors] | Open the live color editor |
| Global | `?` | Open Help or return to Processes |
| Global | `q` / `Ctrl+C` | Quit cleanly (restores terminal state) |
| Processes | `/` | Focus live search. `Enter` keeps the filter and `Esc` clears it |
| Processes | `↑`/`↓`, `j`/`k`, `PgUp`/`PgDn`, `Home`/`End`, mouse wheel | Move selection (PID-sticky across refreshes) |
| Processes | `s` / `S` or `R` | Cycle sort column / flip sort direction |
| Processes | `g` / `t` / `u` / `K` | Group apps / tree view / my processes / kernel threads |
| Processes | `←`/`→` or `h`/`l` | Collapse / expand selected process group (or jump from child to group) |
| Processes | `Enter` | Open Process Inspector modal (or toggle group expand/collapse) |
| Processes | `x` / `Delete` | End task or process group (`SIGTERM`, confirmation dialog) |
| Processes | `X` | Force kill task or process group (`SIGKILL`, confirmation dialog) |
| Processes | `p` | Pause / resume selected process (`SIGSTOP` / `SIGCONT`) |
| Inspector | `Enter`, `Esc`, `q` | Close the inspector. `x`, `X` and `p` act on the inspected process |
| Confirmation | `Enter` or `y` / `Esc` or `n` | Send the signal / cancel |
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
│   ├── theme_config.blood  # Color specs and theme file codec
│   ├── colors.blood        # Live editing and keyboard navigation
│   ├── reducer.blood
│   └── app_tests.blood
└── ui/                    # 14 presets, solid block charts, Task Manager views
    ├── colors.blood        # Appearance dialog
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
