# Usage: _cached_eval <cache-name> <binary> <command...>
# Sources the command's output from a cache, regenerating only when the binary is newer.
_cached_eval() {
  local name=$1 bin=${commands[$2]}
  shift 2
  [[ -z $bin ]] && return
  local cache=${XDG_CACHE_HOME:-$HOME/.cache}/zsh/eval-$name.zsh
  if [[ ! -s $cache || $bin -nt $cache ]]; then
    mkdir -p ${cache:h}
    local out
    out=$("$@") && [[ -n $out ]] && print -r -- "$out" >| $cache
  fi
  [[ -s $cache ]] && source $cache
}
