# Config editing
config() {
  nvim ~/.zshrc;
}

vimconfig() {
  nvim ~/.config/nvim/init.lua;
}

gitconfig () {
  nvim ~/.gitconfig;
}

# Override cd to list files — but only in an interactive shell writing to a
# real terminal. Skips the listing in non-interactive subshells (scripts,
# command substitution, piped `cd x | ...`, and agents like Claude Code),
# where a surprise `ls` corrupts captured output.
cd() {
  builtin cd "$@" || return
  [[ -o interactive && -t 1 ]] && ls -a
  return 0
}

ip() {
  ipconfig getifaddr en0;
}

# Port management
list_port() { lsof -t -i :$1; }
free_port() { list_port $1 | xargs kill }
kill_port() { list_port $1 | xargs kill -kill }

# Docker
docker_reset() {
  docker stop $(docker ps -a -q);
  docker rm $(docker ps -a -q);
}

verdaccio() {
  (cd "$eng/verdaccio" && docker compose up verdaccio -d) > /dev/null || true;
  yarn config set registry http://localhost:4873;
}

noverdaccio() {
  yarn config set registry https://registry.yarnpkg.com;
}

# Notifications
notify () {
  osascript -e 'display notification "$1" with title "iTerm"'
}

set_tab_title() {
  echo -ne "\033]0;$1\007"
}

# Retry
getrdun() {
  until $@; do sleep 1; done;
}

# Debug tools
debugrm() {
  pbpaste | jq -r 'map(
  "\n[" + .role + "]\n" +
  (
    if .children and .strings then
      ([.strings, .children] | transpose | map(join(" ")) | join("\n"))
    elif (.content | type) == "string" then
      .content
    elif (.content | type) == "array" then
      ([.content[] | .text]) | join("\n")
    else
      ""
    end
  )
  ) | join("\n")' | bat --language md | nvimpager
}

stringifyrm() {
  pbpaste | jq -r 'map(
  "\n[" + .role + "]\n" +
  (
    if .children and .strings then
      ([.strings, .children] | transpose | map(join(" ")) | join("\n"))
    elif (.content | type) == "string" then
      .content
    elif (.content | type) == "array" then
      ([.content[] | .text]) | join("\n")
    else
      ""
    end
  )
  ) | join("\n")'
}

search() {
  local files=($2)
  if [ ${#files[@]} -eq 0 ]; then
    echo "No files match the pattern: $2"
    return 1
  fi

  ag -l --print0 "$1" "${files[@]}" | xargs -0 nvim -p
}

agsrc() {
  command ag --ignore "*.test.*" --ignore "*.spec.*" --ignore "__tests__" --ignore "tests" --ignore "test" --ignore "__mocks__" --ignore "*.snap" --ignore "*.map" --ignore "**.d.ts" "$@";
}

# E2B sandboxes
e2bcn() {
  if [[ -z $1 ]]; then
    echo "Please provide a sandbox search parameter";
    return 1;
  fi
  local id=$(e2b sbx ls | grep $1 | awk '{print $2}' | sed -r "s/\x1B\[([0-9]{1,2}(;[0-9]{1,2})?)?[m|K]//g")
  if [[ -z $id ]]; then
    echo "No sandbox found with that name";
    return 1;
  fi
  e2b sbx cn $id;
}

e2bkillall() {
  if [[ -z $1 ]]; then
    echo "Please provide a sandbox search parameter";
    return 1;
  fi
  local ids=$(e2b sbx ls | grep $1 | awk '{print $2}' | sed -r "s/\x1B\[([0-9]{1,2}(;[0-9]{1,2})?)?[m|K]//g")
  if [[ -z $ids ]]; then
    echo "No sandboxes found matching '$1'";
    return 1;
  fi
  local count=$(echo "$ids" | wc -l | tr -d ' ')
  echo "Killing $count sandbox(es) matching '$1'..."
  echo "$ids" | xargs e2b sbx kill
}

captive() {
  open "https://captive.apple.com/hotspot-detect.html";
}

# Wrap agent-browser to require a session
agent-browser() {
  if [[ -z "$AGENT_BROWSER_SESSION" && -z "$AGENT_BROWSER_SESSION_NAME" ]]; then
    local has_session=false
    for arg in "$@"; do
      if [[ "$arg" == "--session" || "$arg" == "--session-name" ]]; then
        has_session=true
        break
      fi
    done
    if ! $has_session; then
      echo "Error: agent-browser requires a session." >&2
      echo "Pass --session <name> or --session-name <name>, or set AGENT_BROWSER_SESSION / AGENT_BROWSER_SESSION_NAME." >&2
      return 1
    fi
  fi
  command agent-browser "$@"
}

# iTerm scrollback
scrollback() {
  python3 - "${1:-10k}" <<'PYEOF'
import subprocess, plistlib, sys, re
raw = sys.argv[1].lower().strip()
if raw in ("unlimited", "inf", "0"):
    lines = 0
else:
    m = re.fullmatch(r"(\d+)\s*([km]?)", raw)
    if not m:
        print(f"Usage: scrollback <number>[k|m] | unlimited")
        sys.exit(1)
    n, suffix = int(m.group(1)), m.group(2)
    lines = n * {"k": 1000, "m": 1000000}.get(suffix, 1)
result = subprocess.run(["defaults", "export", "com.googlecode.iterm2", "-"], capture_output=True)
prefs = plistlib.loads(result.stdout)
for p in prefs.get("New Bookmarks", []):
    p["Unlimited Scrollback"] = lines == 0
    p["Scrollback Lines"] = lines
subprocess.run(["defaults", "import", "com.googlecode.iterm2", "-"], input=plistlib.dumps(prefs), check=True)
print(f"Scrollback set to {'unlimited' if lines == 0 else f'{lines:,} lines'}")
PYEOF
}

# Decode base64-encoded UUID
decode_uuid() {
  if [[ -z $1 ]]; then
    echo "Usage: decode_uuid <base64-uuid>" >&2
    return 1
  fi
  python3 -c "
import sys, uuid, base64
raw = sys.argv[1]
padded = raw + '=' * (-len(raw) % 4)
print(uuid.UUID(bytes=base64.urlsafe_b64decode(padded)))
" "$1"
}

