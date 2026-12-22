# Workbench: quickshell

Shared notes between me and Claude for this project. Read this first every session.

## Project

- Quickshell config for Hyprland on Arch. Lives at `~/.config/quickshell`.
- Entry point `shell.qml`. Modules: `bar`, `notifications`, `launcher`, `controlcenter`, `wifimenu`, `btmenu`, `osd`, `todo`, plus `fx` (open/close shader) and `theme.qml` (`Theme` singleton).
- `todo/style.qml` (`TodoStyle`) is the todo menu's palette. The other menus follow the shared palette below.
- `HANDOVER.md` is from an older refactor session. The refactor never happened. Do not follow its git steps and do not restructure folders. Treat it as a map only.

## Workflow

- **Not a git project.** No `git init`, no commits, no tags.
- Safety net is a manual backup at `~/.config/quickshell.bak`. Never touch it.
- Claude cannot reach my machine. Claude never sends files. Claude gives code blocks and I paste them in.
- Small change: give only the snippet and say where it goes. Many edits: give the whole file as one code block.
- For many edits in a very large file (`todomenu.qml`), a paste-into-terminal Python patch script worked well: it asserts every match and changes nothing if one fails.
- Snippets must name the exact block. "Near the top" once led to a paste into `TagChip` (pink boxes over the menu).
- Always list exactly which files changed.
- Claude cannot run Quickshell. Anything not run on my machine is marked unverified.
- I tune colors and icons by hand. The file I paste back is the new source of truth. Never overwrite `todo/style.qml` wholesale without my current copy.

## Rules

- Only Neovim. No IDE files.
- camelCase. Type annotations. Newest QML syntax: typed function signatures, `required property`, `component X: Y`, arrow functions.
- Priority order for code: speed, functionality, low hardware load.
- Do not rename IPC targets (`controlcenter`, `wifimenu`, `btmenu`, `launcher`, `todo`, `github`) or `OpenFx` names. Keybinds outside this folder call them.
- Do not touch `fx/openfx.frag.qsb` (compiled shader).
- Keep `FOCUS FIX` comments and the code they mark in place. They fix real bugs.
- Never generate files.

## QML gotchas

- Qt's JS engine has no `flatMap`. Use `[].concat.apply([], list.map(...))`.
- A vertical `ListView` owns its delegate's `x`. Indent the content inside the delegate instead.
- Rich text cannot elide. List titles are cut by character count (`TodoStyle.clip`), which relies on a monospace font.
- System warning: Quickshell was built against Qt 6.12.0, system has 6.12.1. Rebuild the package (not our code).

## Command output (the `C` alias)

When Claude asks me to run something and wants the output back, it appends `C`. That copies stdout and stderr to my clipboard so I can paste it straight in.

```sh
command C
{ command1; command2; } C
```

Reload and check the log:

```sh
pkill qs; qs -d; sleep 2; qs ipc call todo toggle; sleep 4; { qs log | tail -n 20; } C
```

## Frozen: never edit or recolor

`bar/bar.qml`, the `notifications` module (popups, battery) and the `launcher` module (+ `modes/`) are perfect.
The `todo` module is **unfrozen** while the board and GitHub work is in progress.
"Notification colors" means the cards inside the control center.

`bar/calendar.qml` is no longer frozen. It was restyled and is done (see Log). Ask before touching it again.

## Shared palette (from control center, tuned by hand)

Applies to every module except `todo`, `launcher`, `bar/bar.qml` and `notifications`.
Border is the same as the bg. For gradients, border = bottom color.

| Role                | Idle                  | Hover / focus         |
| ------------------- | --------------------- | --------------------- |
| Panel (top, bottom) | `#000024` → `#001C5B` | none                  |
| Button bg           | `#00003D`             | `#00005B`             |
| Button fg           | `#abb2bf`             | `#ffffff`             |
| Active bg           | `#004d20` → `#081f19` | `#146b38` → `#081f19` |
| Active fg           | `#47cd8e`             | `#5CD797`             |
| Warning bg          | `#1f0f0b` → `#331b17` | `#1f0f0b` → `#492621` |
| Warning fg          | `#e09066`             | `#e49971`             |
| Error bg            | `#550000` → `#710202` | `#550000` → `#850909` |
| Error fg            | `#ff4a4a`             | `#ff7777`             |

- Section titles: `#767eb8`
- Description text: `#4C5593`
- Password field (wifi): bg `#B6B5B1`, text `#031B2A`, hint `#77756F`
- Clear all button: same values as the normal button, in its own `clear*` variables.

### Control center notification cards

| Role     | Normal                | Critical              |
| -------- | --------------------- | --------------------- |
| bg       | `#00003D` → `#000037` | `#550000` → `#4F0000` |
| fg       | `#abb2bf`             | `#ff4a4a`             |
| Side bar | `#00003D`             | `#5B0000`             |

- Scroll indicator: `#4C5593`

## Module status

| Module                            | Status                                |
| --------------------------------- | ------------------------------------- |
| `todo`                            | in progress (see Remaining)           |
| `bar/bar.qml`                     | frozen                                |
| `notifications` (popups, battery) | frozen                                |
| `launcher` (+ `modes/`)           | frozen, excluded from the new palette |
| `controlcenter`                   | done                                  |
| `wifimenu`                        | done                                  |
| `btmenu`                          | colors applied, test not confirmed    |
| `osd`                             | done                                  |
| `bar/calendar.qml`                | done                                  |

## Todo module: current state (tested on my machine)

### Files

- `todo/todo.qml`: singleton `Todo`, markdown parsing and edits, `bulk()` for multi-select.
- `todo/todomenu.qml`: all UI and keys.
- `todo/style.qml`: singleton `TodoStyle`.
- `todo/github.qml`: singleton `GitHub`, fetch, cache, repo list.
- `todo/feed.qml`: singleton `Feed`, merges local tasks with issues. Issue rows have `line <= -10` and are read only.
- `todo/qmldir`: registers all of the above.
- Data: tasks in `~/Documents/Developer/workbench/lancelot.md`, repos in `~/.config/quickshell-todo-repos.json`, issue cache in `~/.cache/quickshell-todo-issues.json`.
- Stage backups: `~/todoStage1`, `~/todoStage2`, `~/todoStage3`.

### Features

- Board is 80% x 70% of the screen. List and Notes keep their size. Columns stay backlog, active, done.
- GitHub issues (all, open and closed, no PRs) in List and Board, read only, via `gh` (user `theamallalgi`). Cached, refreshed on open if older than 5 minutes.
- State: open = backlog, open with a linked PR = active, closed = done.
- A repo merges with the local title of the same name (case-insensitive). Local tasks can live under it.
- Sub issues are indented with their own icon. Subtask progress shows as `2/5`.
- Two filter rows: titles/repos, and labels/#tags. Works on List and Board.
- List rows are one line, truncated. Board cards wrap.
- Details pane on card click or `K`. Multi-select with `v`, one undo step.
- Repo manager: `Repos` button or `+`. Click a repo twice to remove it.

### Keys added

`f` filter (`hjkl` inside), `K` details, `ctrl+d`/`ctrl+u` scroll details, `v` mark, `+` add repo, `R` refresh, `gx` open issue.

### IPC

- `qs ipc call todo toggle`
- `qs ipc call todo add "text"` (goes to Inbox)
- `qs ipc call github refresh` / `status` / `repo owner/name` (prefix `-` to remove)

### Decided against

Review/blocked columns, WIP limit, short done column, swimlanes, priority/due dates, PRs, GitLab, writing back to GitHub, drag and drop, background sync.

## Remaining, in order

1. **Repo shorthand:** typing just `hermes` should mean `theamallalgi/hermes` (use the logged-in `gh` user, for example `gh api user -q .login`). Full `owner/name` and URLs should still work. Applies to removal too.
2. **Misspelled repos:** a repo that fails on first fetch must not stay in the list in red. Drop it automatically and show the error in the footer. A repo that worked before and fails once (offline) must stay.
3. **Delete a repo group:** `dd` on a repo-only title currently says "read only". It should remove the repo. For a title that has both local tasks and a repo, ask me what `dd` should do (today it deletes the local section and the issues remain).
4. **Colors** for details and multi-select: I will give them. Variables: `detailBg`, `detailBorder`, `cardTextFocus`, `cardText`, `issueChipBg`, `markBorder`.
5. Confirm `btmenu` works: hover and focus on normal, ok, warn and bad buttons, and the paired-devices view.
6. Optional cleanup session, only when I feel like it (see open questions).

## Log

### Todo: board and GitHub

- Built in stages: fetch and board size, issues in List and Board, details and multi-select, repo manager. All tested and passing apart from the points in Remaining.

### Control center: toggles

- Two rows of three: Wifi, Bluetooth, Tailscale / Warm Light, Samba, DND.
- Warm Light works (`hyprsunset` installed). Settings: `warmBin`, `warmTemp`.
- DND is `Store.dnd` in `notifications/store.qml`. Resets when the shell restarts.
- Keyboard indices: power 0..4, tiles 5..10, profile 11..13, clear 14 (only when the notifications section is shown and has history).

### Tailscale

- `tailscaled` is deliberately **not** enabled at boot. The tile starts and stops the daemon and connects or disconnects.
- A stopped daemon shows `OFF`.
- Needs `/etc/polkit-1/rules.d/50-tailscaled.rules` (start/stop `tailscaled` only, `wheel` group) and `sudo tailscale set --operator=$USER`.
- Cold start measured at 343 ms.

### Control center: colors

- All colors are literal variables at the top of `controlcenter.qml`.
- The gradient and border live in the `Box` component, so `Tile` and the profile bar share them.
- Notification cards have their own variables (`card*`, `crit*`, `scrollBar`).

### Control center: options and animation

- `showRecentNotifications` (bool) shows or hides the notifications section through a `Loader`.
- Clear all collapses smoothly (`collapseMs`, 90 ms, `OutCubic`). Works.
- To keep it fluid, the window does not resize per frame: full height with `mask: Region { item: panel }`. Never bind a window's height to an animating value.
- With the section hidden, the window is sized to the panel: `bottom: root.showRecentNotifications` plus `implicitHeight: panel.height` (unverified).

### Wifi and Bluetooth menus: colors

- Same shared palette, literal variables at the top of each file.

### OSD: colors

- Shared palette, literal variables at the top of `osd/osd.qml`.
- Normal: panel gradient. Muted: error tone (gradient, red text). Border is the bottom color in both.
- A gradient ignores `color`, so the fade lives on each `GradientStop` (`animMs`, 90 ms).
- Text: `#abb2bf` when not muted (the palette has no panel text role).
- `theme.qml` untouched. Nothing outside `osd` uses `navy0`, `navy2`, `badBg`, `badHi` or `silver`.

### Calendar: colors and layout

- Shared palette, literal variables at the top of `bar/calendar.qml`. `bar.qml` untouched, and the interface it uses (`clockWindow`, `clockHovered`, `calendarHovered`, `show()`, `hideLater()`) is unchanged.
- Text roles: month name and in-month days `textFg`, year and weekday letters `titleFg`, out-of-month days `descFg`.
- Today marker is a red square (`todayTop`, `todayBottom`, `todayFg`), tuned by hand.
- Size: `cellW 36`, `cellH 32`, `btnSize 30`, `pad 16`, `textPt 11`, `smallPt 10`.
- Header row is previous, today, next. The today button shows only the symbol `\udb81\udf65`, in red (`resetFg`, `resetFgHover`). The bottom TODAY button is gone.
- `Btn` takes optional `fg` and `fgHover`, defaulting to the normal button colors.

## Open questions

- Toggle states refresh only when the control center opens. **Decided: no live updates.**
- Move the shared palette into `theme.qml`, so one edit updates every module? **Deferred** to an optional refactoring and cleanup session, when I feel like it. Not now.
