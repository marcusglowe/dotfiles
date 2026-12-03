# Tests
tu() {
  yarn test:unit --watchAll "$@";
}

# Biome
biomef() {
  yarn biome format --log-kind=compact ./
}

biomefix() {
  yarn biome format --fix --log-kind=compact ./
}

biomefixchanged() {
  yarn biome check --fix --unsafe --staged ./
}

biome_porcelain() {
  npx biome ci --max-diagnostics=none --diagnostic-level=error 2>&1 | sed -n 's/^\([^ :]*\):[0-9]*:[0-9]*.*/\1/p' | sort -u
}

fix() {
  root && biome check --write --unsafe;
}

# Tmux
resettmux() {
  tmux source-file ~/.tmux.conf;
  tmux kill-server;
}

killdev() {
  tmux kill-session
}
