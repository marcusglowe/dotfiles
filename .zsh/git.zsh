pullhere() { git pull origin $(_branch_name); }
pullmain() { git pull origin $(_default_branch_name); }
pullbase() { git pull origin "$(git rev-parse --abbrev-ref @{upstream} | sed 's|^origin/||')"; }

doppler-wt() {
  local target="${1:-$PWD}"
  target="${target:a}"

  local doppler_config="$HOME/.doppler/.doppler.yaml"

  if [[ ! -f "$doppler_config" ]]; then
    echo "No Doppler config found — run 'doppler login' first" >&2
    return 1
  fi

  if [[ "$1" == "--clean" ]]; then
    echo "Scanning for stale Doppler entries..."
    local stale=()
    while IFS= read -r path; do
      [[ "$path" == "/" ]] && continue
      [[ -d "$path" ]] || stale+=("$path")
    done < <(yq -r '.scoped | keys | .[]' "$doppler_config")

    if [[ ${#stale[@]} -eq 0 ]]; then
      echo "No stale entries found."
      return 0
    fi

    echo "Found ${#stale[@]} stale entries:"
    printf '  %s\n' "${stale[@]}"
    read -rq "confirm?Remove these entries? [y/N] "
    echo
    if [[ "$confirm" == "y" ]]; then
      for p in "${stale[@]}"; do
        yq -i "del(.scoped.\"$p\")" "$doppler_config"
      done
      echo "Removed ${#stale[@]} stale entries."
    fi
    return 0
  fi

  if [[ ! -f "$target/doppler.yaml" ]]; then
    echo "No doppler.yaml in $target — skipping" >&2
    return 1
  fi

  local main_wt
  main_wt="$(git -C "$target" worktree list --porcelain | head -1 | sed 's/^worktree //')"
  if [[ -z "$main_wt" ]]; then
    echo "Could not determine main worktree" >&2
    return 1
  fi

  if [[ "$target" == "$main_wt" ]]; then
    echo "Already in the main worktree — nothing to do"
    return 0
  fi

  local token
  token="$(yq -r '.scoped."'"$main_wt"'".token // ""' "$doppler_config")"
  [[ -z "$token" || "$token" == "null" ]] && token="$(yq -r '.scoped."/".token // ""' "$doppler_config")"

  if [[ -z "$token" || "$token" == "null" ]]; then
    echo "No Doppler token found for $main_wt — run 'doppler login' in the main repo" >&2
    return 1
  fi

  local existing
  existing="$(yq -r '.scoped."'"$target"'".token // ""' "$doppler_config")"
  if [[ "$existing" != "$token" ]]; then
    yq -i ".scoped.\"$target\".token = \"$token\"" "$doppler_config"
    yq -i ".scoped.\"$target\".\"api-host\" = \"https://api.doppler.com\"" "$doppler_config"
    yq -i ".scoped.\"$target\".\"dashboard-host\" = \"https://dashboard.doppler.com\"" "$doppler_config"
    echo "Doppler token scoped to $target"
  fi

  (cd "$target" && doppler setup --no-interactive)
  echo "Done — Doppler configured for $target"
}

gotoworktree() {
  cd $worktrees/$1 2>/dev/null;
}

switch() {
  git fetch origin main;
  git checkout $1 2>/dev/null || git checkout -b $1 || git checkout $1 || wt $1;
}

offlinewt() {
  output=$(gotoworktree $1);
  rc=$?
  if [[ $rc != 0 ]]; then
    git worktree add "$worktrees/$1" $1;
    rc2=$?

    if [[ $rc2 != 0 ]]; then
      branch_name=$(_branch_name);
      output3=$(command git worktree add "$worktrees/$1" -b $1 ${2:-$branch_name});
      rc2=$?
    fi

    if [[ $rc2 == 0 ]]; then
      cd $(git rev-parse --show-toplevel);
      (( $+functions[cpenv] )) && cpenv "$worktrees/$1";
      gotoworktree $1;
      if [ -f $worktrees/$1/setup.sh ]; then
        nohup $worktrees/$1/setup.sh > /dev/null 2>&1 &
      fi
      if [ -f $worktrees/$1/yarn.lock ]; then
        $(nohup yarn --prefer-offline > /dev/null 2>&1 &)
      fi
    fi
  else
    gotoworktree $1;
  fi
}

wt() {
  if [[ -z "$1" ]] && [[ ! -t 0 ]]; then
    set -- "$(cat)"
  fi
  git fetch origin main;
  output=$(gotoworktree $1);
  rc=$?
  if [[ $rc != 0 ]]; then
    pullhere;
    git worktree add "$worktrees/$1" $1;
    rc2=$?

    if [[ $rc2 != 0 ]]; then
      # If the branch is already checked out in another worktree, just cd there
      existing_wt=$(git worktree list --porcelain | awk -v b="refs/heads/$1" '/^worktree /{wt=$2} $0 == "branch "b{print wt}')
      if [[ -n "$existing_wt" ]]; then
        cd "$existing_wt"
        return
      fi
      branch_name=$(_branch_name);
      output3=$(command git worktree add "$worktrees/$1" -b $1 ${2:-$branch_name});
      rc2=$?
    fi

    if [[ $rc2 == 0 ]]; then
      cd $(git rev-parse --show-toplevel);
      (( $+functions[cpenv] )) && cpenv "$worktrees/$1";
      gotoworktree $1;
      pullhere || true;
      if [ -f $worktrees/$1/setup.sh ]; then
        $worktrees/$1/setup.sh > /dev/null 2>&1 &
      fi
      if [ -f $worktrees/$1/yarn.lock ]; then
        $(nohup yarn > /dev/null 2>&1)
      fi
      doppler-wt
    fi
  else
    gotoworktree $1;
  fi
}

branchencode() {
  echo $@ | sed "s/[^[:alnum:]-]/-/g"
}

feature() {
  switch $(_default_branch_name);
  pullhere;
  name=$(branchencode $@)
  wt feature/$name $(_default_branch_name);
}

diffmain() { git difftool "origin/$(_default_branch_name)"; }
theirs() { git checkout --theirs $1; git add $1; }
ours() {  git checkout --ours $1; git add $1; }

_remove_branch() {
  git branch -D $1;
}
_remove_worktree() {
  rm -rf "$worktrees/$1";
  git worktree prune;
  _remove_branch $1;
}

point() { git reset --hard $1; }

_github_repo_path() {
  git config --get remote.origin.url | sed 's/\.git$//' | sed 's|.*github.com[:/]||';
}

_remote_url() {
  repo_path=$(_github_repo_path);
  echo "https://github.com/${repo_path}";
}

_git_email() {
  echo -e `git config --get user.email`;
}

# List all worktree paths (excluding main repos).
# Scans $worktrees for directories, then reads .git/worktrees/*/gitdir
# to find worktrees outside $worktrees (e.g. Claude Code isolation worktrees
# created in /tmp).
_all_worktree_paths() {
  local base_dir="${1:-$worktrees}"
  [[ -d "$base_dir" ]] || return

  # Emit worktrees under $base_dir and collect unique .git dirs
  local -A seen_gitdirs
  local dir gitdir_file wt_path
  for dir in "$base_dir"/*/*(/N); do
    echo "$dir"
    gitdir_file="$dir/.git"
    # Worktrees have a .git file (not dir) pointing to the main repo
    if [[ -f "$gitdir_file" ]]; then
      # e.g. "gitdir: /path/to/main/.git/worktrees/name"
      local target="${$(<"$gitdir_file")#gitdir: }"
      # Walk up to the main .git dir
      target="${target%/worktrees/*}"
      seen_gitdirs[$target]=1
    elif [[ -d "$gitdir_file" ]]; then
      seen_gitdirs["$dir/.git"]=1
    fi
  done

  # For each unique repo, emit worktrees that live outside $base_dir
  for gitdir_file in "${(@k)seen_gitdirs}"; do
    [[ -d "$gitdir_file/worktrees" ]] || continue
    for wt_meta in "$gitdir_file"/worktrees/*(N); do
      [[ -f "$wt_meta/gitdir" ]] || continue
      wt_path="$(<"$wt_meta/gitdir")"
      wt_path="${wt_path%/.git}"
      [[ "$wt_path" == "$base_dir"/* ]] && continue
      [[ -d "$wt_path" ]] || continue
      echo "$wt_path"
    done
  done
}

# Worktree cleanup
safe_to_cleanup() {
  (
    setopt typeset_silent 2>/dev/null

    local aggro=false closed=false target_gb=100 debug=false

    while [[ $# -gt 0 ]]; do
      case "$1" in
        --aggro) aggro=true; closed=true; shift ;;
        --closed) closed=true; shift ;;
        --target) target_gb="$2"; shift 2 ;;
        --debug) debug=true; shift ;;
        *) shift ;;
      esac
    done

    # Fast pass: collect worktree roots with branch + timestamp, skip non-roots
    local -a candidates=()
    local toplevel b last_commit

    $debug && echo "pass 1: collecting worktrees..." >&2

    while read -r dir; do
      toplevel=$(command git -C "$dir" rev-parse --show-toplevel 2>/dev/null) || continue
      [ "$toplevel" = "$dir" ] || continue
      [ -f "$dir/.permanent" ] && { $debug && echo "  skip: $dir (permanent)" >&2; continue; }

      b=$(command git -C "$dir" rev-parse --abbrev-ref HEAD 2>/dev/null) || continue
      [ -z "$b" ] && continue

      last_commit=$(command git -C "$dir" log -1 --format=%ct 2>/dev/null)
      candidates+=("${last_commit:-0}|$b|$dir")
    done < <(_all_worktree_paths)

    $debug && echo "pass 1: found ${#candidates[@]} worktrees" >&2

    # Sort oldest first, then run expensive checks and stream output
    local -A pr_states=()
    local -A repo_fetched=()
    local -a safe_dirs=()
    local current_usage_kb sz ahead pr_state common_dir commits_off_base

    local free_kb reclaimed_kb=0
    free_kb=$(df -k "$worktrees" 2>/dev/null | awk 'NR==2{print $4}')
    local target_kb=$((target_gb * 1024 * 1024))

    $debug && echo "pass 2: checking worktrees (oldest first)..." >&2

    printf '%s\n' "${candidates[@]}" | sort -t'|' -k1 -n | while IFS='|' read -r _ts wt_branch wt_dir; do
      $debug && echo "checking: $wt_dir ($wt_branch)" >&2

      if ! command git -C "$wt_dir" diff --quiet 2>/dev/null; then
        $debug && echo "  skip: dirty working tree" >&2
        continue
      fi
      if ! command git -C "$wt_dir" diff --cached --quiet 2>/dev/null; then
        $debug && echo "  skip: staged changes" >&2
        continue
      fi

      ahead=$(command git -C "$wt_dir" rev-list --count @{upstream}..HEAD 2>/dev/null)
      if [ "${ahead:-0}" -ne 0 ]; then
        $debug && echo "  skip: $ahead unpushed commit(s)" >&2
        continue
      fi

      common_dir=$(command git -C "$wt_dir" rev-parse --git-common-dir 2>/dev/null)
      if [ -n "$common_dir" ] && [ -z "${repo_fetched[$common_dir]}" ]; then
        repo_fetched[$common_dir]=1
        $debug && echo "  fetching PRs for repo: $common_dir" >&2
        while IFS=$'\t' read -r ref state; do
          pr_states[$ref]="$state"
        done < <(GIT_DIR="$common_dir" gh pr list --state all --limit 500 --json headRefName,state 2>/dev/null \
          | jq -r '.[] | [.headRefName, .state] | @tsv' 2>/dev/null)
      fi

      if [ -z "${pr_states[$wt_branch]+_}" ] && [ -n "$common_dir" ]; then
        $debug && echo "  fallback PR query for: $wt_branch" >&2
        pr_states[$wt_branch]=$(GIT_DIR="$common_dir" gh pr view "$wt_branch" --json state -q '.state' 2>/dev/null)
      fi

      pr_state="${pr_states[$wt_branch]}"

      if [ "$pr_state" = "MERGED" ]; then
        $debug && echo "  -> safe (merged)" >&2
        safe_dirs+=("$wt_dir")
        echo "$wt_dir"
      elif $closed && [ "$pr_state" = "CLOSED" ]; then
        $debug && echo "  -> safe (closed PR)" >&2
        echo "$wt_dir"
      elif $aggro; then
        commits_off_base=$(command git -C "$wt_dir" rev-list --count main..HEAD 2>/dev/null)

        if [ "${commits_off_base:-1}" -eq 0 ]; then
          $debug && echo "  -> aggro (no commits off main)" >&2
        elif [ -n "$pr_state" ]; then
          $debug && echo "  -> aggro (pr: $pr_state)" >&2
        else
          $debug && echo "  -> skipped (no pr, has commits)" >&2
          continue
        fi

        if [ "$((free_kb + reclaimed_kb))" -lt "$target_kb" ]; then
          sz=$(du -sk "$wt_dir" 2>/dev/null | awk '{print $1}')
          reclaimed_kb=$((reclaimed_kb + ${sz:-0}))
          $debug && echo "  -> would free ${sz:-0}kb (total reclaim: ${reclaimed_kb}kb)" >&2
          echo "$wt_dir"
        fi
      fi
    done
  )
}

unsafe_to_cleanup() {
  _all_worktree_paths | while read -r dir; do
    (
      cd "$dir" >/dev/null 2>&1 || {
        echo "$dir :: cannot cd into directory"
        exit
      }

      if [ -f ".permanent" ]; then
        echo "$dir :: marked as permanent"
        exit
      fi

      branch=$(git rev-parse --abbrev-ref HEAD 2>/dev/null)
      if [ -z "$branch" ]; then
        echo "$dir :: detached HEAD (no branch)"
        exit
      fi

      pr_json=$(gh pr view "$branch" --json state 2>/dev/null)
      if [ -z "$pr_json" ]; then
        echo "$dir :: no GitHub PR for branch '$branch'"
        exit
      fi

      pr_state=$(echo "$pr_json" | jq -r '.state' 2>/dev/null)
      if [ "$pr_state" != "MERGED" ]; then
        echo "$dir :: PR state is $pr_state"
        exit
      fi

      if ! git diff --quiet; then
        echo "$dir :: working tree has unstaged changes"
        exit
      fi

      if ! git diff --cached --quiet; then
        echo "$dir :: working tree has staged changes"
        exit
      fi

      if git ls-remote --exit-code --heads origin "$branch" >/dev/null 2>&1; then
        git fetch origin "$branch" >/dev/null 2>&1

        ahead=$(git rev-list --count origin/"$branch"..HEAD 2>/dev/null)
        if [ "${ahead:-0}" -ne 0 ]; then
          echo "$dir :: has $ahead unpushed commit(s)"
          exit
        fi
      fi

      exit
    )
  done
}

# Interactive worktree review with fzf
wt-review() {
  local main_repo
  main_repo="$(git rev-parse --show-toplevel 2>/dev/null)"

  local pr_data
  pr_data=$(gh pr list --state all --limit 500 --json headRefName,state,number,title,additions,deletions,isDraft,reviewDecision 2>/dev/null || echo '[]')

  _wt_all_entries() {
    local count branch head_sha lr behind ahead pr_num pr_state status_tag info
    git worktree list --porcelain \
      | awk '/^worktree /{print $2}' \
      | while IFS= read -r wt_path; do
          [[ "$wt_path" == "$main_repo" ]] && continue

          if [[ ! -d "$wt_path/.git" && ! -f "$wt_path/.git" ]]; then
            printf '[PRUNABLE]\t%s\t \t \t%s\n' "$(basename "$wt_path")" "${wt_path/#$HOME/~}"
            continue
          fi

          branch=$(git -C "$wt_path" rev-parse --abbrev-ref HEAD 2>/dev/null || echo "detached")
          head_sha=$(git -C "$wt_path" rev-parse HEAD 2>/dev/null)

          count=$(git -C "$wt_path" status --porcelain 2>/dev/null | wc -l | tr -d ' ')

          lr=$(git rev-list --left-right --count "origin/main...$head_sha" 2>/dev/null)
          behind=$(echo "$lr" | awk '{print $1}')
          ahead=$(echo "$lr" | awk '{print $2}')

          pr_num=$(echo "$pr_data" | jq -r --arg b "$branch" '[.[] | select(.headRefName == $b)] | first | .number // ""' 2>/dev/null)
          pr_state=$(echo "$pr_data" | jq -r --arg b "$branch" '[.[] | select(.headRefName == $b)] | first | .state // ""' 2>/dev/null)

          if [[ "$count" -gt 0 ]]; then
            status_tag="DIRTY"
          elif [[ "$pr_state" == "OPEN" ]]; then
            status_tag="OPEN-PR"
          elif [[ "$pr_state" == "MERGED" ]]; then
            status_tag="SAFE"
          elif [[ "${ahead:-0}" -gt 0 ]]; then
            status_tag="UNMERGED"
          else
            status_tag="SAFE"
          fi

          info=""
          [[ "$count" -gt 0 ]] && info="${count} dirty"
          if [[ -n "$pr_num" ]]; then
            local pr_extra pr_adds pr_dels pr_draft pr_review review_icon
            pr_extra=$(echo "$pr_data" | jq -r --arg b "$branch" '[.[] | select(.headRefName == $b)] | first | "\(.additions // 0)\t\(.deletions // 0)\t\(.isDraft // false)\t\(.reviewDecision // "")"')
            pr_adds=$(echo "$pr_extra" | cut -f1)
            pr_dels=$(echo "$pr_extra" | cut -f2)
            pr_draft=$(echo "$pr_extra" | cut -f3)
            pr_review=$(echo "$pr_extra" | cut -f4)

            case "$pr_review" in
              APPROVED)          review_icon="✓" ;;
              CHANGES_REQUESTED) review_icon="✗" ;;
              REVIEW_REQUIRED)   review_icon="◯" ;;
              *)                 review_icon="" ;;
            esac

            local draft_marker=""
            [[ "$pr_draft" == "true" ]] && draft_marker="draft "

            [[ -n "$info" ]] && info="$info " || info=""
            info+="#${pr_num} ${draft_marker}+${pr_adds}-${pr_dels}"
            [[ -n "$review_icon" ]] && info+=" ${review_icon}"
          fi
          [[ -z "$info" && "${ahead:-0}" -gt 0 ]] && info="${ahead} ahead"

          printf '[%s]\t%s\t%s\t↑%s ↓%s\t%s\n' \
            "$status_tag" "$branch" "${info:--}" "${ahead:-0}" "${behind:-0}" "${wt_path/#$HOME/~}"
        done
  }

  local list out key selected dir branch tag files picked fkey ffiles pr_num_val
  while true; do
    list=$(_wt_all_entries)

    if [[ -z "$list" ]]; then
      echo "No worktrees found."
      return 0
    fi
    out=$(echo "$list" | column -t -s $'\t' | fzf \
      --ansi \
      --expect 'ctrl-s,ctrl-x,ctrl-d' \
      --header $'enter: review/open │ ctrl-s: stash │ ctrl-x: discard │ ctrl-d: remove │ esc: quit' \
      --preview 'dir=$(echo {} | awk "{print \$NF}"); dir="${dir/#\~/$HOME}"; tag=$(echo {} | awk "{print \$1}"); branch=$(echo {} | awk "{print \$2}");
if [[ "$tag" == *OPEN* ]]; then
  pr_json=$(cd "$dir" && gh pr view "$branch" --json title,reviewDecision,reviews,statusCheckRollup,additions,deletions,isDraft 2>/dev/null)
  if [[ -n "$pr_json" ]]; then
    title=$(echo "$pr_json" | jq -r .title)
    adds=$(echo "$pr_json" | jq -r .additions)
    dels=$(echo "$pr_json" | jq -r .deletions)
    draft=$(echo "$pr_json" | jq -r .isDraft)
    decision=$(echo "$pr_json" | jq -r ".reviewDecision // """)
    if [[ -z "$decision" ]]; then
      decision=$(echo "$pr_json" | jq -r "[.reviews[]? | .state] | if any(. == \"CHANGES_REQUESTED\") then \"CHANGES_REQUESTED\" elif any(. == \"APPROVED\") then \"APPROVED\" else \"\" end")
    fi
    case "$decision" in
      APPROVED) rc="\033[0;32mapproved\033[0m" ;;
      CHANGES_REQUESTED) rc="\033[0;31mchanges requested\033[0m" ;;
      REVIEW_REQUIRED) rc="\033[0;33mreview required\033[0m" ;;
      *) rc="\033[0;90mno reviews\033[0m" ;;
    esac
    ci_pass=$(echo "$pr_json" | jq "[.statusCheckRollup[]? | select(.conclusion == \"SUCCESS\")] | length")
    ci_fail=$(echo "$pr_json" | jq "[.statusCheckRollup[]? | select(.conclusion == \"FAILURE\" or .conclusion == \"ERROR\")] | length")
    ci_pending=$(echo "$pr_json" | jq "[.statusCheckRollup[]? | select(.conclusion == null or .conclusion == \"\" or .conclusion == \"PENDING\")] | length")
    ci=""
    [[ "$ci_pass" -gt 0 ]] && ci+="\033[0;32m${ci_pass} passed\033[0m"
    [[ "$ci_fail" -gt 0 ]] && ci+="${ci:+, }\033[0;31m${ci_fail} failed\033[0m"
    [[ "$ci_pending" -gt 0 ]] && ci+="${ci:+, }\033[0;33m${ci_pending} pending\033[0m"
    [[ -z "$ci" ]] && ci="\033[0;90mno checks\033[0m"
    fn=$(echo "$pr_json" | jq -r "[.statusCheckRollup[]? | select(.conclusion == \"FAILURE\" or .conclusion == \"ERROR\") | .name] | join(\", \")")
    dl=""; [[ "$draft" == "true" ]] && dl=" \033[0;90m(draft)\033[0m"
    echo -e "\033[1;34m── PR${dl} ──\033[0m"
    echo -e "  $title"
    echo -e "  \033[0;32m+${adds}\033[0m \033[0;31m-${dels}\033[0m  │  $rc"
    echo -e "  CI: $ci"
    [[ -n "$fn" ]] && echo -e "  \033[0;31mFailed: $fn\033[0m"
    echo ""
  fi
fi
echo "\033[1;34m=== Git Status ===\033[0m"; git -C "$dir" status --short 2>/dev/null || echo "(prunable)"; echo ""; if [[ "$tag" == *DIRTY* || "$tag" == *UNMERGED* ]]; then echo "\033[1;34m=== Diff Stat ===\033[0m"; git -C "$dir" diff --stat 2>/dev/null; fi; echo ""; echo "\033[1;34m=== Recent Commits ===\033[0m"; git -C "$dir" log --oneline -10 2>/dev/null' \
      --preview-window 'right:60%' \
    )

    key=$(echo "$out" | head -1)
    selected=$(echo "$out" | sed -n '2p')
    [[ -z "$selected" ]] && break

    dir=$(echo "$selected" | awk '{print $NF}')
    dir="${dir/#\~/$HOME}"
    branch=$(echo "$selected" | awk '{print $2}')
    tag=$(echo "$selected" | awk '{print $1}')

    case "$key" in
      ctrl-s)
        if [[ "$tag" == *DIRTY* ]]; then
          echo "Stashing changes in \033[1m$branch\033[0m..."
          git -C "$dir" stash push -m "wt-review: auto-stash"
        else
          echo "Nothing to stash in $branch."
        fi
        ;;
      ctrl-x)
        if [[ "$tag" == *DIRTY* ]]; then
          echo -n "Discard all changes in \033[1m$branch\033[0m? [y/N] "
          read -r confirm
          if [[ "$confirm" == [yY] ]]; then
            git -C "$dir" checkout -- .
            git -C "$dir" clean -fd
            echo "Discarded."
          fi
        else
          echo "Nothing to discard in $branch."
        fi
        ;;
      ctrl-d)
        echo -n "Remove worktree \033[1m$branch\033[0m? [y/N] "
        read -r confirm
        [[ "$confirm" == [yY] ]] && _remove_worktree "$branch"
        ;;
      *)
        case "$tag" in
          *DIRTY*)
            files=$(git -C "$dir" status --porcelain 2>/dev/null | awk '{print $NF}')
            [[ -z "$files" ]] && continue

            picked=$(echo "$files" | fzf \
              --multi \
              --ansi \
              --header $'tab: select │ enter: open review │ ctrl-x: discard selected │ esc: back' \
              --expect 'ctrl-x' \
              --preview "git -C \"$dir\" diff --color -- {} 2>/dev/null || git -C \"$dir\" diff --color --no-index -- /dev/null {} 2>/dev/null" \
              --preview-window 'up:75%' \
            )

            fkey=$(echo "$picked" | head -1)
            ffiles=$(echo "$picked" | tail -n +2)
            [[ -z "$ffiles" ]] && continue

            if [[ "$fkey" == "ctrl-x" ]]; then
              echo -n "Discard $(echo "$ffiles" | wc -l | tr -d ' ') file(s) in \033[1m$branch\033[0m? [y/N] "
              read -r confirm
              if [[ "$confirm" == [yY] ]]; then
                echo "$ffiles" | while IFS= read -r f; do
                  git -C "$dir" checkout -- "$f" 2>/dev/null || git -C "$dir" clean -f -- "$f" 2>/dev/null
                done
                echo "Discarded."
              fi
            else
              (cd "$dir" && git_review)
            fi
            ;;
          *OPEN-PR*)
            pr_num_val=$(echo "$selected" | grep -o '#[0-9]*' | tr -d '#')
            if [[ -n "$pr_num_val" ]]; then
              echo "Opening PR #$pr_num_val..."
              gh pr view "$pr_num_val" --web 2>/dev/null
            fi
            ;;
          *)
            echo "$branch: nothing to review (status: $tag)"
            ;;
        esac
        ;;
    esac
  done
}
