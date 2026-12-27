#!/usr/bin/env bash
# xcodon installer — Linux (x86_64, aarch64), macOS, WSL2, and HPC clusters.
#
#   curl -fsSL <url>/install.sh | bash
#   curl -fsSL <url>/install.sh | bash -s -- --prefix /scratch/$USER/xcodon
#   Windows, in PowerShell:  irm <url>/install.ps1 | iex   (runs this script inside WSL2)
#   bash install.sh --wheel ./xcodon-0.6.2-py3-none-any.whl
#
# No root needed. uv supplies its own Python, so the system Python (an old CentOS 3.6, a conda
# build with a broken sqlite) is never touched. xcodon goes into its own environment with the
# `xcodon`, `coala`, `coala-runtime` and `xcrunner` commands on PATH.
#
# Options (each also reads the environment variable in brackets):
#   --version V        install xcodon V, default the latest            [XCODON_VERSION]
#   --wheel PATH|URL   install this wheel instead of looking one up    [XCODON_WHEEL]
#   --prefix DIR       keep everything (uv, Python, xcodon, container
#                      images and caches) under DIR — for HPC home
#                      quotas; DIR should be on a shared filesystem.
#                      Rerun with the same --prefix to upgrade/remove  [XCODON_PREFIX]
#   --python V         Python version for xcodon, default 3.12        [XCODON_PYTHON]
#   --no-modify-rc     do not add xcodon to your shell startup file
#   --projects DIR     where the desktop launcher keeps projects,
#                      default ~/xcodon-projects                     [XCODON_PROJECTS]
#   --no-launcher      no desktop launcher (an xcodon app on macOS, an
#                      app-menu entry on a Linux desktop)             [XCODON_NO_LAUNCHER=1]
#   --check            report what this host has; install nothing
#   --uninstall        remove xcodon (projects and settings are kept)
#   -h, --help
#
# Where xcodon comes from, first match wins: --wheel; PyPI; a GitHub release, read through a
# logged-in `gh` or $GITHUB_TOKEN (needed while the repository is private).
set -euo pipefail

REPO="${XCODON_REPO:-xcodon-ai/xcodon}"
VERSION="${XCODON_VERSION:-}"
WHEEL="${XCODON_WHEEL:-}"
PREFIX="${XCODON_PREFIX:-}"
PY_VERSION="${XCODON_PYTHON:-3.12}"
MODIFY_RC=1
MODE=install
PROJECTS="${XCODON_PROJECTS:-$HOME/xcodon-projects}"
WANT_LAUNCHER=1
[ "${XCODON_NO_LAUNCHER:-}" = 1 ] && WANT_LAUNCHER=0
# Executables from xcodon's dependencies that xcodon runs by name.
DEP_COMMANDS="coala-client,coala-runtime,xcrunner"
RC_BEGIN="# >>> xcodon >>>"
RC_END="# <<< xcodon <<<"

say()  { printf '%s\n' "$*"; }
step() { printf '\n==> %s\n' "$*"; }
warn() { printf 'warning: %s\n' "$*" >&2; }
die()  { printf 'error: %s\n' "$*" >&2; exit 1; }
have() { command -v "$1" >/dev/null 2>&1; }

usage() {
  { sed -n '2,/^set -euo/p' "$0" | sed '$d' | sed 's/^# \{0,1\}//'; } 2>/dev/null \
    || say "Options: --version V --wheel PATH|URL --prefix DIR --python V --no-modify-rc --projects DIR --no-launcher --check --uninstall"
}

while [ $# -gt 0 ]; do
  case "$1" in
    --version) VERSION="${2:?--version needs a value}"; shift 2 ;;
    --wheel) WHEEL="${2:?--wheel needs a path or URL}"; shift 2 ;;
    --prefix) PREFIX="${2:?--prefix needs a directory}"; shift 2 ;;
    --python) PY_VERSION="${2:?--python needs a version}"; shift 2 ;;
    --no-modify-rc) MODIFY_RC=0; shift ;;
    --projects) PROJECTS="${2:?--projects needs a directory}"; shift 2 ;;
    --no-launcher) WANT_LAUNCHER=0; shift ;;
    --check) MODE=check; shift ;;
    --uninstall) MODE=uninstall; shift ;;
    -h | --help) usage; exit 0 ;;
    *) die "unknown option: $1 (see --help)" ;;
  esac
done
VERSION="${VERSION#v}"

TMP="$(mktemp -d 2>/dev/null || mktemp -d -t xcodon)"
trap 'rm -rf "$TMP"' EXIT

# ---------------------------------------------------------------------------------------------
# Host
# ---------------------------------------------------------------------------------------------

OS="$(uname -s)"
ARCH="$(uname -m)"
IS_WSL=0
case "$OS" in
  Linux)
    if grep -qi microsoft /proc/version 2>/dev/null; then IS_WSL=1; fi ;;
  Darwin) ;;
  MINGW* | MSYS* | CYGWIN*)
    die "this script does not run on Windows itself. Open PowerShell and run:
  irm https://xcodon.ai/install.ps1 | iex
It sets up WSL2 (Windows Subsystem for Linux) and installs xcodon there. By hand:
  https://xcodon-ai.github.io/windows-wsl" ;;
  *) die "unsupported operating system: $OS" ;;
esac
case "$ARCH" in
  x86_64 | amd64) ARCH=x86_64 ;;
  aarch64 | arm64) ARCH=aarch64 ;;
  *) die "unsupported CPU architecture: $ARCH (xcodon needs x86_64 or arm64)" ;;
esac

IS_HPC=0
if [ -n "${SLURM_CLUSTER_NAME:-}${SLURM_JOB_ID:-}${PBS_JOBID:-}${LSB_JOBID:-}${SGE_ROOT:-}" ] \
  || have sbatch || have qsub || have bsub; then
  IS_HPC=1
fi
HAS_MODULES=0
if [ -n "${LMOD_CMD:-}${MODULESHOME:-}" ]; then HAS_MODULES=1; fi

# A local wheel is named relative to where the user ran this; the install itself runs elsewhere.
case "$WHEEL" in
  "" | http://* | https://*) ;;
  *)
    [ -f "$WHEEL" ] || die "no such wheel: $WHEEL"
    WHEEL="$(cd "$(dirname "$WHEEL")" && pwd)/$(basename "$WHEEL")" ;;
esac
case "$PROJECTS" in /*) ;; *) PROJECTS="$PWD/$PROJECTS" ;; esac

if [ -n "$PREFIX" ]; then
  mkdir -p "$PREFIX" || die "cannot create --prefix $PREFIX"
  PREFIX="$(cd "$PREFIX" && pwd)"
  BIN_DIR="$PREFIX/bin"
  ENV_FILE="$PREFIX/env.sh"
else
  BIN_DIR="${UV_TOOL_BIN_DIR:-$HOME/.local/bin}"
  ENV_FILE="$HOME/.xcodon/env.sh"
fi

# With a prefix, every large or growing directory lives under it. A variable the user already
# set wins.
prefix_env() {
  [ -n "$PREFIX" ] || return 0
  export UV_INSTALL_DIR="${UV_INSTALL_DIR:-$BIN_DIR}"
  export UV_TOOL_BIN_DIR="${UV_TOOL_BIN_DIR:-$BIN_DIR}"
  export UV_TOOL_DIR="${UV_TOOL_DIR:-$PREFIX/tools}"
  export UV_PYTHON_INSTALL_DIR="${UV_PYTHON_INSTALL_DIR:-$PREFIX/python}"
  export UV_CACHE_DIR="${UV_CACHE_DIR:-$PREFIX/cache/uv}"
  export XCODON_RUNTIME_HOME="${XCODON_RUNTIME_HOME:-$PREFIX/runtime}"
  export APPTAINER_CACHEDIR="${APPTAINER_CACHEDIR:-$PREFIX/cache/apptainer}"
  export SINGULARITY_CACHEDIR="${SINGULARITY_CACHEDIR:-$PREFIX/cache/apptainer}"
}
prefix_env
export PATH="$BIN_DIR:$PATH"

fetch() {  # fetch URL OUTFILE [extra curl/wget header]
  if have curl; then
    if [ -n "${3:-}" ]; then curl -fsSL -H "$3" -o "$2" "$1"; else curl -fsSL -o "$2" "$1"; fi
  elif have wget; then
    if [ -n "${3:-}" ]; then wget -q --header="$3" -O "$2" "$1"; else wget -q -O "$2" "$1"; fi
  else
    die "neither curl nor wget is installed"
  fi
}
url_ok() { fetch "$1" "$TMP/probe" 2>/dev/null; }

fetch_github_asset() {  # fetch_github_asset API_URL OUTFILE — a private release asset
  local auth="Authorization: Bearer $GITHUB_TOKEN" accept="Accept: application/octet-stream"
  if have curl; then
    curl -fsSL -H "$auth" -H "$accept" -o "$2" "$1"
  else
    wget -q --header="$auth" --header="$accept" -O "$2" "$1"
  fi
}

# ---------------------------------------------------------------------------------------------
# Container engines — xcodon runs most tools inside containers
# ---------------------------------------------------------------------------------------------

run_quick() {  # run a probe without letting a hung daemon stall the installer
  if have timeout; then timeout 10 "$@"; else "$@"; fi
}

ENGINE_LINES=""
ENGINE_FLAG=""
engine_note() { ENGINE_LINES="${ENGINE_LINES}  $1"$'\n'; }

detect_engines() {
  ENGINE_LINES=""
  ENGINE_FLAG=""
  local found=""
  if have docker && run_quick docker info >/dev/null 2>&1; then
    engine_note "docker       daemon reachable"; found=docker
  elif have docker; then
    engine_note "docker       installed, but the daemon does not answer"
  fi
  if have podman; then
    engine_note "podman       installed"; [ -n "$found" ] || found=podman
  fi
  local xc_ok=0
  if have xcrunner; then
    local info
    info="$(run_quick xcrunner info 2>/dev/null || true)"
    if printf '%s' "$info" | grep -Eq '"engine": *"(ns|proot)"'; then
      xc_ok=1
      engine_note "xcrunner     works here ($(printf '%s' "$info" | sed -n 's/.*"engine": *"\([a-z]*\)".*/\1/p'))"
    else
      engine_note "xcrunner     installed, but this host blocks it (no user namespaces or ptrace)"
    fi
  fi
  if have apptainer; then engine_note "apptainer    installed"; fi
  if have singularity; then engine_note "singularity  installed"; fi

  # xcodon defaults to docker and switches to xcrunner by itself when Docker is unusable. It does
  # not switch to Apptainer/Singularity: those need --container-engine at `xcodon init`.
  if [ "$found" = docker ]; then
    :
  elif [ "$found" = podman ]; then
    ENGINE_FLAG="--container-engine podman"
  elif [ "$xc_ok" = 1 ]; then
    :
  elif have apptainer; then
    ENGINE_FLAG="--container-engine apptainer"
  elif have singularity; then
    ENGINE_FLAG="--container-engine singularity"
  else
    engine_note "none usable  tools that run in containers will fail"
    if [ "$HAS_MODULES" = 1 ]; then
      engine_note "             try: module load apptainer   (or: module load singularity)"
    fi
  fi
}

report_host() {
  local wsl="" hpc="" pre=""
  [ "$IS_WSL" = 1 ] && wsl=" (WSL2)"
  [ "$IS_HPC" = 1 ] && hpc=" — HPC cluster"
  [ -n "$PREFIX" ] && pre="  (prefix $PREFIX)"
  say "host:    $OS $ARCH$wsl$hpc"
  say "install: $BIN_DIR$pre"
  detect_engines
  say "containers:"
  printf '%s' "$ENGINE_LINES"
}

# ---------------------------------------------------------------------------------------------
# uv and Python
# ---------------------------------------------------------------------------------------------

UV=""
uv_supports() { "$UV" tool install --help 2>/dev/null | grep -q -- "$1"; }

ensure_uv() {
  if have uv; then UV="$(command -v uv)"; fi
  if [ -n "$UV" ] && uv_supports --with-executables-from && uv_supports --excludes; then
    say "uv:      $UV ($("$UV" --version 2>/dev/null))"
    return
  fi
  [ -n "$UV" ] && say "uv:      $UV is too old; installing a current copy into $BIN_DIR"
  mkdir -p "$BIN_DIR"
  fetch https://astral.sh/uv/install.sh "$TMP/uv-install.sh" || die "could not download the uv installer"
  UV_INSTALL_DIR="$BIN_DIR" UV_NO_MODIFY_PATH=1 sh "$TMP/uv-install.sh" >/dev/null \
    || die "the uv installer failed"
  UV="$BIN_DIR/uv"
  [ -x "$UV" ] || die "uv was not installed to $BIN_DIR"
  say "uv:      $UV ($("$UV" --version))"
}

# ---------------------------------------------------------------------------------------------
# Where xcodon comes from
# ---------------------------------------------------------------------------------------------

SPEC=""
resolve_source() {
  if [ -n "$WHEEL" ]; then
    case "$WHEEL" in
      http://* | https://*)
        fetch "$WHEEL" "$TMP/$(basename "$WHEEL")" || die "could not download $WHEEL"
        SPEC="$TMP/$(basename "$WHEEL")" ;;
      *)
        [ -f "$WHEEL" ] || die "no such wheel: $WHEEL"
        SPEC="$(cd "$(dirname "$WHEEL")" && pwd)/$(basename "$WHEEL")" ;;
    esac
    say "source:  $SPEC"
    return
  fi

  if url_ok "https://pypi.org/pypi/xcodon/${VERSION:+$VERSION/}json"; then
    SPEC="xcodon${VERSION:+==$VERSION}"
    say "source:  PyPI ($SPEC)"
    return
  fi

  local tag=""
  if have gh && gh auth status >/dev/null 2>&1; then
    tag="${VERSION:+v$VERSION}"
    [ -n "$tag" ] || tag="$(gh release view --repo "$REPO" --json tagName -q .tagName 2>/dev/null || true)"
    if [ -n "$tag" ] && gh release download "$tag" --repo "$REPO" --pattern 'xcodon-*-py3-none-any.whl' \
      --dir "$TMP" --clobber >/dev/null 2>&1; then
      for SPEC in "$TMP"/xcodon-*-py3-none-any.whl; do break; done
      say "source:  GitHub release $tag via gh"
      return
    fi
  fi

  if [ -n "${GITHUB_TOKEN:-}" ]; then
    local api="https://api.github.com/repos/$REPO/releases/${VERSION:+tags/v$VERSION}"
    [ -n "$VERSION" ] || api="${api}latest"
    local auth="Authorization: Bearer $GITHUB_TOKEN"
    if fetch "$api" "$TMP/release.json" "$auth" 2>/dev/null; then
      local asset
      asset="$("$UV" run --no-project --python "$PY_VERSION" python - "$TMP/release.json" <<'PY'
import json, sys
release = json.load(open(sys.argv[1]))
for a in release.get("assets", []):
    if a["name"].startswith("xcodon-") and a["name"].endswith("-py3-none-any.whl"):
        print(a["url"], a["name"])
        break
PY
)"
      if [ -n "$asset" ]; then
        local url="${asset%% *}" name="${asset##* }"
        if fetch_github_asset "$url" "$TMP/$name" 2>/dev/null; then
          SPEC="$TMP/$name"
          say "source:  GitHub release via GITHUB_TOKEN ($name)"
          return
        fi
      fi
    fi
  fi

  die "could not find an xcodon package to install.
  xcodon is not on PyPI yet and its GitHub repository ($REPO) is private, so one of these is needed:
    --wheel PATH_OR_URL        a wheel you were given, e.g. xcodon-0.6.2-py3-none-any.whl
    gh auth login              then rerun (needs access to $REPO)
    GITHUB_TOKEN=<token>       a token with read access to $REPO"
}

# ---------------------------------------------------------------------------------------------
# Install
# ---------------------------------------------------------------------------------------------

# A proxy that re-signs HTTPS (common on managed company machines) makes uv's built-in
# certificates reject PyPI and GitHub: "invalid peer certificate: UnknownIssuer". The machine's own
# certificate store trusts that proxy, so a uv run that fails this way is retried once with it.
tls_rejected() { grep -qiE "invalid peer certificate|UnknownIssuer|certificate verify failed" "$1"; }

use_system_certs() {
  [ "${UV_SYSTEM_CERTS:-}" = 1 ] && return 1  # already in use: retrying would change nothing
  export UV_SYSTEM_CERTS=1 UV_NATIVE_TLS=1     # UV_NATIVE_TLS: the same switch in older uv
  warn "this network's HTTPS certificate is not one uv trusts (a company proxy?); retrying with this machine's certificate store"
}

# Runs uv with its output shown and kept in $TMP/uv.log; retries once on a rejected certificate.
uv_net() {
  local rc=0
  "$UV" "$@" 2>&1 | tee "$TMP/uv.log" || rc=$?
  if [ "$rc" -ne 0 ] && tls_rejected "$TMP/uv.log" && use_system_certs; then
    rc=0
    "$UV" "$@" 2>&1 | tee "$TMP/uv.log" || rc=$?
  fi
  return "$rc"
}

install_xcodon() {
  local args=(tool install --force --python "$PY_VERSION" --with-executables-from "$DEP_COMMANDS")
  # pysqlite3-binary publishes x86_64 Linux wheels only and no source package, so on ARM Linux it
  # cannot install at all. xcodon needs it only when a conda Python ships a broken sqlite3; uv's
  # own Python does not, so leave it out there.
  if [ "$OS" = Linux ] && [ "$ARCH" != x86_64 ]; then
    printf 'pysqlite3-binary\n' > "$TMP/excludes.txt"
    args+=(--excludes "$TMP/excludes.txt")
  fi
  args+=("$SPEC")
  uv_net "${args[@]}" || die "uv could not install xcodon (see the output above)"
}

write_env_file() {
  mkdir -p "$(dirname "$ENV_FILE")"
  {
    printf '# Written by the xcodon installer. Sourced from your shell startup file.\n'
    # shellcheck disable=SC2016  # $PATH stays literal: it expands when the file is sourced
    printf 'case ":$PATH:" in *":%s:"*) ;; *) export PATH="%s:$PATH" ;; esac\n' "$BIN_DIR" "$BIN_DIR"
    if [ -n "$PREFIX" ]; then
      local v
      # Only what xcodon reads at run time. uv's own directories stay out of your shell, so a
      # later `uv tool install` of something else does not land in this prefix; rerun this
      # script with the same --prefix to upgrade or uninstall.
      for v in XCODON_RUNTIME_HOME APPTAINER_CACHEDIR SINGULARITY_CACHEDIR; do
        printf 'export %s="%s"\n' "$v" "$(eval "printf '%s' \"\${$v}\"")"
      done
    fi
    # This network needed the machine's certificate store; a later `uv` upgrade will too.
    if [ "${UV_SYSTEM_CERTS:-}" = 1 ]; then
      printf 'export UV_SYSTEM_CERTS=1 UV_NATIVE_TLS=1\n'
    fi
  } > "$ENV_FILE"
}

rc_file() {
  case "${SHELL:-}" in
    */zsh) printf '%s' "$HOME/.zshrc" ;;
    */bash)
      if [ "$OS" = Darwin ]; then printf '%s' "$HOME/.bash_profile"; else printf '%s' "$HOME/.bashrc"; fi ;;
    *) printf '' ;;
  esac
}

strip_rc_block() {  # remove our block from FILE, leaving the rest untouched
  [ -f "$1" ] || return 0
  grep -qF "$RC_BEGIN" "$1" || return 0
  awk -v b="$RC_BEGIN" -v e="$RC_END" '$0==b{skip=1;next} $0==e{skip=0;next} !skip' "$1" > "$TMP/rc" \
    && cat "$TMP/rc" > "$1"
}

update_rc() {
  RC=""
  [ "$MODIFY_RC" = 1 ] || return 0
  RC="$(rc_file)"
  [ -n "$RC" ] || return 0
  touch "$RC"
  strip_rc_block "$RC"
  printf '\n%s\n[ -f "%s" ] && . "%s"\n%s\n' "$RC_BEGIN" "$ENV_FILE" "$ENV_FILE" "$RC_END" >> "$RC"
}

# ---------------------------------------------------------------------------------------------
# Desktop launcher — click to open the web UI
# ---------------------------------------------------------------------------------------------

LAUNCHER_MARK="Written by the xcodon installer"
LAUNCH_DIR="$(dirname "$ENV_FILE")"
MAC_APP="$HOME/Applications/xcodon.app"
DESKTOP_ENTRY="${XDG_DATA_HOME:-$HOME/.local/share}/applications/xcodon.desktop"
ICON_FILE="$LAUNCH_DIR/launcher-icon.png"
LAUNCHER=""
LAUNCH_ICON=""

# A machine someone sits at. Not a cluster or an SSH session: the web UI there is reached through
# a tunnel, and there is no desktop to put an icon on.
has_desktop() {
  [ "$IS_HPC" = 0 ] && [ -z "${SSH_CONNECTION:-}" ] || return 1
  case "$OS" in
    Darwin) return 0 ;;
    *) [ "$IS_WSL" = 0 ] && [ -n "${DISPLAY:-}${WAYLAND_DISPLAY:-}${XDG_CURRENT_DESKTOP:-}" ] ;;
  esac
}

ours() { grep -qsF "$LAUNCHER_MARK" "$1"; }  # never touch a file the installer did not write

# The script both launchers run: open the web UI when it is already up, else start it in this
# terminal window, where its log shows and closing the window stops it.
write_launcher() {
  LAUNCHER="$LAUNCH_DIR/xcodon-web"
  [ "$OS" = Darwin ] && LAUNCHER="$LAUNCHER.command"  # Terminal runs a .command file
  mkdir -p "$LAUNCH_DIR"
  cat > "$LAUNCHER" <<EOF
#!/bin/sh
# $LAUNCHER_MARK. Opens the xcodon web UI, and starts it first when it is not running.
[ -f "$ENV_FILE" ] && . "$ENV_FILE"
PORT="\${XCODON_PORT:-8420}"
URL="http://127.0.0.1:\$PORT/"
up() {
  if command -v curl >/dev/null 2>&1; then curl -fsS -o /dev/null --max-time 2 "\${URL}api/ui-build"
  else wget -q -O /dev/null --timeout=2 "\${URL}api/ui-build"; fi
} 2>/dev/null
if up; then
  echo "The xcodon web UI is already running: \$URL"
  if [ "\$(uname -s)" = Darwin ]; then open "\$URL"
  elif command -v wslview >/dev/null 2>&1; then wslview "\$URL"
  elif command -v explorer.exe >/dev/null 2>&1; then explorer.exe "\$URL"
  else xdg-open "\$URL" >/dev/null 2>&1 & fi
  exit 0
fi
mkdir -p "$PROJECTS" && cd "$PROJECTS" || exit 1
echo "Starting the xcodon web UI at \$URL — projects in $PROJECTS"
echo "Leave this window open while you use it; close it or press Ctrl-C to stop."
exec "$BIN_DIR/xcodon" onboard --base "$PROJECTS" --port "\$PORT"
EOF
  chmod +x "$LAUNCHER"
}

# The xcodon icon ships in the package (the web UI uses it). Copy it next to the launcher, where an
# upgrade that moves the package's files does not break the link. Older releases have no icon;
# the launcher then gets the desktop's default one.
copy_icon() {  # copy_icon [FILE] — FILE is a name in the package's brand folder
  local py src
  py="$("$UV" tool dir 2>/dev/null)/xcodon/bin/python"
  [ -x "$py" ] || return 1
  src="$("$py" -I -c 'import importlib.util, pathlib, sys
p = pathlib.Path(importlib.util.find_spec("xcodon").origin).parent / "web/static/brand" / sys.argv[1]
print(p if p.is_file() else "")' "${1:-xcodon-icon-512.png}" 2>/dev/null)"
  [ -n "$src" ] && cp "$src" "$ICON_FILE"
}

write_mac_app() {
  if [ -e "$MAC_APP" ] && ! ours "$MAC_APP/Contents/MacOS/xcodon"; then
    warn "$MAC_APP exists and was not made by this installer; leaving it alone"
    return 1
  fi
  rm -rf "$MAC_APP"
  mkdir -p "$MAC_APP/Contents/MacOS" "$MAC_APP/Contents/Resources"
  # Finder wants an .icns file; sips ships with macOS and converts the PNG.
  local icon_key=""
  if copy_icon && have sips \
    && sips -s format icns "$ICON_FILE" --out "$MAC_APP/Contents/Resources/xcodon.icns" >/dev/null 2>&1; then
    icon_key="<key>CFBundleIconFile</key><string>xcodon</string>"
  fi
  cat > "$MAC_APP/Contents/Info.plist" <<EOF
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
  <key>CFBundleExecutable</key><string>xcodon</string>
  <key>CFBundleIdentifier</key><string>ai.xcodon.launcher</string>
  <key>CFBundleName</key><string>xcodon</string>
  <key>CFBundleDisplayName</key><string>xcodon</string>
  <key>CFBundlePackageType</key><string>APPL</string>
  <key>CFBundleShortVersionString</key><string>1.0</string>
  $icon_key
</dict>
</plist>
EOF
  cat > "$MAC_APP/Contents/MacOS/xcodon" <<EOF
#!/bin/sh
# $LAUNCHER_MARK. Opens a Terminal window that runs the xcodon web UI.
exec open -a Terminal "$LAUNCHER"
EOF
  chmod +x "$MAC_APP/Contents/MacOS/xcodon"
}

write_desktop_entry() {
  if [ -e "$DESKTOP_ENTRY" ] && ! ours "$DESKTOP_ENTRY"; then
    warn "$DESKTOP_ENTRY exists and was not made by this installer; leaving it alone"
    return 1
  fi
  mkdir -p "$(dirname "$DESKTOP_ENTRY")"
  local icon_line=""
  if copy_icon; then icon_line="Icon=$ICON_FILE"; fi
  cat > "$DESKTOP_ENTRY" <<EOF
[Desktop Entry]
# $LAUNCHER_MARK.
Type=Application
Name=xcodon
Comment=Open the xcodon web UI
Exec="$LAUNCHER"
Terminal=true
Categories=Science;Biology;
$icon_line
EOF
  if have update-desktop-database; then
    update-desktop-database "$(dirname "$DESKTOP_ENTRY")" >/dev/null 2>&1 || true
  fi
}

install_launcher() {
  # On WSL the desktop is Windows: install.ps1 makes a Start menu entry that runs this script. Its
  # icon file holds at most 256 pixels.
  if [ "$WANT_LAUNCHER" = 1 ] && [ "$IS_WSL" = 1 ]; then
    write_launcher
    copy_icon apple-touch-icon.png || true
    return 0
  fi
  [ "$WANT_LAUNCHER" = 1 ] && has_desktop || return 0
  write_launcher
  case "$OS" in
    Darwin) if write_mac_app; then LAUNCH_ICON="$MAC_APP"; fi ;;
    *) if write_desktop_entry; then LAUNCH_ICON="$DESKTOP_ENTRY"; fi ;;
  esac
  say "launcher: ${LAUNCH_ICON:-$LAUNCHER} (projects in $PROJECTS)"
}

remove_launcher() {
  local f
  for f in "$LAUNCH_DIR/xcodon-web" "$LAUNCH_DIR/xcodon-web.command" "$DESKTOP_ENTRY"; do
    if ours "$f"; then rm -f "$f"; fi
  done
  if ours "$MAC_APP/Contents/MacOS/xcodon"; then rm -rf "$MAC_APP"; fi
  rm -f "$ICON_FILE"
}

# ---------------------------------------------------------------------------------------------
# Modes
# ---------------------------------------------------------------------------------------------

if [ "$MODE" = check ]; then
  report_host
  if have xcodon; then say "xcodon:  $(xcodon --version 2>/dev/null) at $(command -v xcodon)"; else say "xcodon:  not installed"; fi
  exit 0
fi

if [ "$MODE" = uninstall ]; then
  step "Removing xcodon"
  if have uv; then uv tool uninstall xcodon || true
  elif [ -x "$BIN_DIR/uv" ]; then "$BIN_DIR/uv" tool uninstall xcodon || true
  else warn "uv not found; nothing to uninstall"; fi
  remove_launcher
  rm -f "$ENV_FILE"
  for f in "$HOME/.bashrc" "$HOME/.bash_profile" "$HOME/.zshrc"; do strip_rc_block "$f"; done
  say "Removed xcodon. Your projects and settings in ~/.xcodon are kept."
  [ -n "$PREFIX" ] && say "To free the space it used, delete: $PREFIX"
  exit 0
fi

step "Checking this host"
report_host
if [ "$IS_HPC" = 1 ] && [ -z "$PREFIX" ]; then
  warn "On a cluster, home quotas are often small. uv, Python, xcodon and container images take
  several GB. Consider rerunning with --prefix on a shared filesystem, e.g. --prefix /scratch/\$USER/xcodon"
fi

step "Getting uv"
ensure_uv

# uv's own Python only — never a system, conda or project interpreter — and run uv from a
# directory with no pyproject.toml or .venv in it, so the folder the user ran this from cannot
# change what gets installed.
export UV_MANAGED_PYTHON=1
cd "$TMP"

step "Getting Python $PY_VERSION"
uv_net python install "$PY_VERSION" >/dev/null || die "uv could not install Python $PY_VERSION:
$(tail -n 5 "$TMP/uv.log")"
say "python:  $PY_VERSION, managed by uv"

step "Finding xcodon"
resolve_source

step "Installing xcodon (first install downloads a few hundred MB of dependencies)"
install_xcodon

step "Setting up your shell"
write_env_file
update_rc
hash -r 2>/dev/null || true
XC="$BIN_DIR/xcodon"
[ -x "$XC" ] || die "xcodon was not installed to $BIN_DIR"
"$XC" --version >/dev/null 2>&1 || die "$XC is installed but does not run"
say "env:     $ENV_FILE"
[ -n "$RC" ] && say "shell:   $RC sources it"
install_launcher

detect_engines

step "Done: $("$XC" --version)"
say "containers:"
printf '%s' "$ENGINE_LINES"
WHERE=""
case "$LAUNCH_ICON" in
  *.app) WHERE="Applications or Launchpad" ;;
  *.desktop) WHERE="your app menu" ;;
esac
cat <<EOF

Next steps:${WHERE:+
  open xcodon from $WHERE: the web UI, to set your model and API key}
  $( if [ -n "$RC" ]; then printf 'open a new terminal, or run:  . "%s"' "$ENV_FILE"; else printf 'add to your shell startup:  . "%s"' "$ENV_FILE"; fi )
  xcodon onboard          the web UI: set your model and API key, then create projects
  xcodon init myproject${ENGINE_FLAG:+ $ENGINE_FLAG}
                          or create a project from the command line
EOF
if [ "$IS_HPC" = 1 ] || [ -n "${SSH_CONNECTION:-}" ]; then
  cat <<EOF

On a remote host the web UI listens on this machine only. From your own computer:
  ssh -L 8420:localhost:8420 $(whoami)@$(hostname -f 2>/dev/null || hostname)
then open http://localhost:8420
EOF
fi
if [ "$IS_HPC" = 1 ]; then
  say "Install on a login node (it needs the internet); compute nodes can use the same install if it is on a shared filesystem."
fi
say ""
say "Uninstall: bash install.sh --uninstall${PREFIX:+ --prefix $PREFIX}"

# Offer to start it now, only when someone is at a terminal to answer (`curl | bash` reads the
# script from stdin, so the answer comes from /dev/tty).
if [ -n "$LAUNCHER" ] && [ -t 1 ]; then
  printf '\nStart the web UI now? [Y/n] '
  if answer="$( { head -n 1 </dev/tty; } 2>/dev/null )"; then
    case "$answer" in
      [nN]*) ;;
      *) cd "$HOME" && "$LAUNCHER" || true ;;
    esac
  else
    say ""
  fi
fi
