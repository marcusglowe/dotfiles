resolve_comment() {
  gh api graphql -f query="mutation { resolveReviewThread(input: {threadId: \"$1\"}) { thread { isResolved } } }" --silent && echo "Comment resolved." || echo "Failed to resolve comment."
}

reply_comment() {
  if [[ -z "$1" || -z "$2" ]]; then
    echo "Usage: reply_comment <thread_id> <body>"
    return 1
  fi
  gh api graphql -f query='mutation($threadId: ID!, $body: String!) { addPullRequestReviewThreadReply(input: {pullRequestReviewThreadId: $threadId, body: $body}) { comment { url } } }' -f threadId="$1" -f body="$2" --silent && echo "Reply posted." || echo "Failed to post reply."
}

status() {
  git status

  # Determine if we're offline: --offline flag or no default route
  local offline=false
  if [[ "$1" == "--offline" ]]; then
    offline=true
  elif ! /sbin/route get default &>/dev/null; then
    offline=true
  fi

  if $offline; then
    return
  fi

  local branch
  branch=$(git rev-parse --abbrev-ref HEAD 2>/dev/null) || return
  if [[ "$branch" != "main" && "$branch" != "master" ]]; then
    local remote_url repo_nwo owner repo
    remote_url=$(git remote get-url origin 2>/dev/null) || return
    repo_nwo=$(echo "$remote_url" | sed -E 's#(git@github\.com:|https://github\.com/)##; s#\.git$##')
    owner="${repo_nwo%%/*}"
    repo="${repo_nwo##*/}"

    local gql_result
    gql_result=$(gh api graphql -f query='
      query($owner: String!, $repo: String!, $branch: String!) {
        repository(owner: $owner, name: $repo) {
          pullRequests(headRefName: $branch, first: 1, orderBy: {field: CREATED_AT, direction: DESC}, states: [OPEN, CLOSED, MERGED]) {
            nodes {
              number
              title
              state
              reviewDecision
              url
              additions
              deletions
              isDraft
              reviews(first: 100) {
                nodes {
                  state
                  author { login }
                  submittedAt
                }
              }
              commits(last: 1) {
                nodes {
                  commit {
                    statusCheckRollup {
                      contexts(first: 100) {
                        nodes {
                          ... on CheckRun {
                            name
                            conclusion
                            __typename
                          }
                          ... on StatusContext {
                            context
                            state
                            __typename
                          }
                        }
                      }
                    }
                  }
                }
              }
              reviewThreads(first: 100) {
                nodes {
                  id
                  isResolved
                  comments(first: 50) {
                    nodes {
                      author { login }
                      body
                      path
                      line
                    }
                  }
                }
              }
            }
          }
        }
      }
    ' -f owner="$owner" -f repo="$repo" -f branch="$branch" 2>/dev/null)

    local pr_json
    pr_json=$(jq '.data.repository.pullRequests.nodes[0] // empty' <<< "$gql_result")
    if [[ -n "$pr_json" && "$pr_json" != "null" ]]; then
      local number title state decision url adds dels draft
      number=$(jq -r '.number' <<< "$pr_json")
      title=$(jq -r '.title' <<< "$pr_json")
      state=$(jq -r '.state' <<< "$pr_json")
      decision=$(jq -r '.reviewDecision // ""' <<< "$pr_json")
      url=$(jq -r '.url' <<< "$pr_json")
      adds=$(jq -r '.additions' <<< "$pr_json")
      dels=$(jq -r '.deletions' <<< "$pr_json")
      draft=$(jq -r '.isDraft' <<< "$pr_json")

      if [[ -z "$decision" ]]; then
        decision=$(jq -r '
          [.reviews.nodes[]? | select(.state != "COMMENTED" and .state != "DISMISSED")]
          | group_by(.author.login)
          | map(sort_by(.submittedAt) | last)
          | if any(.state == "CHANGES_REQUESTED") then "CHANGES_REQUESTED"
            elif any(.state == "APPROVED") then "APPROVED"
            else ""
            end
        ' <<< "$pr_json")
      fi

      local state_color
      case "$state" in
        OPEN)   state_color="\033[0;32m" ;;
        CLOSED) state_color="\033[0;31m" ;;
        MERGED) state_color="\033[0;35m" ;;
        *)      state_color="\033[0m" ;;
      esac

      local review_color review_label
      case "$decision" in
        APPROVED)          review_color="\033[0;32m"; review_label="approved" ;;
        CHANGES_REQUESTED) review_color="\033[0;31m"; review_label="changes requested" ;;
        REVIEW_REQUIRED)   review_color="\033[0;33m"; review_label="review required" ;;
        *)                 review_color="\033[0;90m"; review_label="no reviews" ;;
      esac

      local ci_contexts ci_pass ci_fail ci_pending ci_summary
      ci_contexts=$(jq '[
        .commits.nodes[0].commit.statusCheckRollup.contexts.nodes[]? |
        if .__typename == "CheckRun" then {name: .name, conclusion: .conclusion}
        elif .__typename == "StatusContext" then {name: .context, conclusion: (if .state == "SUCCESS" then "SUCCESS" elif .state == "FAILURE" then "FAILURE" elif .state == "ERROR" then "ERROR" else null end)}
        else empty end
      ]' <<< "$pr_json")
      ci_pass=$(jq '[.[] | select(.conclusion == "SUCCESS")] | length' <<< "$ci_contexts")
      ci_fail=$(jq '[.[] | select(.conclusion == "FAILURE" or .conclusion == "ERROR")] | length' <<< "$ci_contexts")
      ci_pending=$(jq '[.[] | select(.conclusion == null or .conclusion == "" or .conclusion == "PENDING")] | length' <<< "$ci_contexts")
      ci_summary=""
      [[ "$ci_pass" -gt 0 ]] && ci_summary+="\033[0;32m${ci_pass} passed\033[0m"
      [[ "$ci_fail" -gt 0 ]] && ci_summary+="${ci_summary:+, }\033[0;31m${ci_fail} failed\033[0m"
      [[ "$ci_pending" -gt 0 ]] && ci_summary+="${ci_summary:+, }\033[0;33m${ci_pending} pending\033[0m"
      [[ -z "$ci_summary" ]] && ci_summary="\033[0;90mno checks\033[0m"

      local failed_names
      failed_names=$(jq -r '[.[] | select(.conclusion == "FAILURE" or .conclusion == "ERROR") | .name] | join(", ")' <<< "$ci_contexts" 2>/dev/null)

      local draft_label=""
      [[ "$draft" == "true" ]] && draft_label=" \033[0;90m(draft)\033[0m"

      echo ""
      echo -e "\033[1;34m── PR #${number}${draft_label} ──\033[0m"
      echo -e "  ${title}"
      echo -e "  ${state_color}${state}\033[0m  │  ${review_color}${review_label}\033[0m  │  \033[0;32m+${adds}\033[0m \033[0;31m-${dels}\033[0m"
      echo -e "  CI: ${ci_summary}"
      if [[ -n "$failed_names" ]]; then
        echo -e "  \033[0;31mFailed: ${failed_names}\033[0m"
      fi
      echo -e "  \033[0;90m${url}\033[0m"
      if [[ "$state" == "OPEN" ]]; then
        if (( $+functions[_preview_urls] )); then
          local preview_url
          _preview_urls "$repo" "$number" | while IFS= read -r preview_url; do
            echo -e "  \033[0;36m${preview_url}\033[0m"
          done
        fi
      fi

      local unresolved_count
      unresolved_count=$(jq '[.reviewThreads.nodes[]? | select(.isResolved == false)] | length' <<< "$pr_json" 2>/dev/null)

      if [[ "${unresolved_count:-0}" -gt 0 ]]; then
        echo ""
        echo -e "  \033[1;33m${unresolved_count} unresolved comment(s):\033[0m"
        jq -r '
          .reviewThreads.nodes[]
          | select(.isResolved == false)
          | . as $thread
          | "---",
            "**\(.comments.nodes[0].author.login)** `\(.comments.nodes[0].path // "")\(if .comments.nodes[0].line then ":\(.comments.nodes[0].line)" else "" end)`",
            "",
            (.comments.nodes[] | "**\(.author.login)**: \(.body)", ""),
            "resolve_comment \($thread.id)",
            "reply_comment \($thread.id)"
        ' <<< "$pr_json" 2>/dev/null | glow -w 80 -s dark
      fi
    fi
  fi
}

prdesc() {
  gh pr view --json body --jq '.body'
}

# because pr is a built in, must override
pr() {
  pullrequest "$@";
}

approved_prs() {
  local jq_fmt='#\(.number) \(.title) [\(.headRefName)] \(.url)'
  [[ "$1" == "--branch" ]] && jq_fmt='\(.headRefName)'

  GH_PAGER= gh api graphql --paginate -f query='
    query($endCursor: String) {
      search(query: "is:pr is:open author:@me", type: ISSUE, first: 50, after: $endCursor) {
        pageInfo { hasNextPage endCursor }
        nodes {
          ... on PullRequest {
            number
            title
            url
            headRefName
            reviews(states: APPROVED, first: 1) {
              totalCount
            }
          }
        }
      }
    }' --jq ".data.search.nodes[] | select(.reviews.totalCount > 0) | \"$jq_fmt\""
}

preview() {
  local branch pr_number
  branch=$(git rev-parse --abbrev-ref HEAD 2>/dev/null) || { echo "Not in a git repo"; return 1; }
  pr_number=$(gh pr view "$branch" --json number --jq '.number' 2>/dev/null) || { echo "No PR found for branch '$branch'"; return 1; }
  local repo
  repo=$(basename -s .git "$(git remote get-url origin 2>/dev/null)")
  local -a urls
  (( $+functions[_preview_urls] )) && urls=("${(@f)$(_preview_urls "$repo" "$pr_number")}")
  urls=(${urls:#})
  if (( ! ${#urls} )); then
    echo "No preview URL configured for repo '$repo' (define _preview_urls in ~/.zsh/local.zsh)"
    return 1
  fi
  local url
  for url in "${urls[@]}"; do
    echo "Opening $url"
    open "$url"
  done
}

merge() {
  if gh pr merge --squash --delete-branch 2>/dev/null; then
    echo "PR merged!"
  else
    echo "Not ready to merge yet, enabling auto-merge..."
    gh pr merge --squash --delete-branch --auto
  fi
}

automerge() {
  gh pr merge --squash --delete-branch --auto
}

# Interactive diff review with fzf
git_review() {
  [[ -t 0 ]] || return 1
  local show_all=false
  local args=()
  for arg in "$@"; do
    if [[ "$arg" == "-a" ]]; then
      show_all=true
    else
      args+=("$arg")
    fi
  done

  if (( ${#args[@]} > 0 )); then
    local ref="${args[0]}"
    if git rev-parse --verify "origin/$ref" &>/dev/null; then
      ref="origin/$ref"
    fi
    local base
    base=$(git merge-base HEAD "$ref" 2>/dev/null)
    if [[ -n "$base" ]]; then
      args[1]="$base"
    fi
  fi

  if $show_all; then
    git diff "${args[@]}" | git-split-diffs --color | nvimpager
    return
  fi

  local diff_args=""
  (( ${#args[@]} > 0 )) && diff_args="${args[*]} "

  local changed_cmd="{ git diff --name-only ${diff_args}; git diff --staged --name-only ${diff_args}; git ls-files --others --exclude-standard; } | sort -u"
  local all_files_cmd="git ls-files"
  local diff_preview="{ git diff -U99999 ${diff_args}-- {}; git diff --staged -U99999 ${diff_args}-- {}; git diff --no-index -U99999 -- /dev/null {} 2>/dev/null; } | git-split-diffs --color"
  local diff_hunk_preview="{ git diff ${diff_args}-- {}; git diff --staged ${diff_args}-- {}; git diff --no-index -- /dev/null {} 2>/dev/null; } | git-split-diffs --color"
  local file_preview="bat --color=always --style=numbers {} 2>/dev/null || cat -n {}"

  local selected
  while true; do
    selected=$(eval "$changed_cmd" | fzf \
      --multi \
      --ansi \
      --disabled \
      --header 'j/k: nav │ /: search │ esc: back │ ctrl-e: edit │ ctrl-h: hunks │ ctrl-a: full file │ ctrl-f: all files │ ctrl-d: changed │ ctrl-/: preview' \
      --bind 'j:down,k:up,G:last,g:first' \
      --bind '(:preview-up+preview-up+preview-up+preview-up+preview-up,):preview-down+preview-down+preview-down+preview-down+preview-down' \
      --bind '/:enable-search+unbind(j,k,g,G,(,))+clear-query' \
      --bind 'esc:disable-search+rebind(j,k,g,G,(,))+clear-query' \
      --bind 'enter:accept' \
      --bind "ctrl-e:become(echo EDIT:{+})" \
      --bind "ctrl-h:change-preview($diff_hunk_preview)+change-header(HUNKS │ ctrl-a: full file │ ctrl-f: all files │ ctrl-d: changed │ ctrl-/: preview)" \
      --bind "ctrl-a:change-preview($diff_preview)+change-header(FULL FILE │ ctrl-h: hunks │ ctrl-f: all files │ ctrl-d: changed │ ctrl-/: preview)" \
      --bind "ctrl-f:reload($all_files_cmd)+change-preview($file_preview)+change-preview-window(right:50%)+change-header(ALL FILES │ ctrl-d: changed │ ctrl-/: preview)" \
      --bind "ctrl-d:reload($changed_cmd)+change-preview($diff_hunk_preview)+change-preview-window(up:90%)+change-header(HUNKS │ ctrl-a: full file │ ctrl-f: all files │ ctrl-/: preview)" \
      --bind 'ctrl-/:toggle-preview' \
      --preview "$diff_hunk_preview" \
      --preview-window 'up:90%')

    [[ -z "$selected" ]] && break

    if [[ "$selected" == EDIT:* ]]; then
      local edit_files=("${(@s: :)selected#EDIT:}")
      ${EDITOR:-nvim} "${edit_files[@]}"
      continue
    fi

    local sel_files=("${(@f)selected}")
    local tmp=$(mktemp)
    for f in "${sel_files[@]}"; do
      if git diff --name-only "${args[@]}" -- "$f" 2>/dev/null | grep -q . \
        || git diff --staged --name-only "${args[@]}" -- "$f" 2>/dev/null | grep -q . \
        || git ls-files --others --exclude-standard -- "$f" 2>/dev/null | grep -q .; then
        {
          git diff -U99999 "${args[@]}" -- "$f"
          git diff --staged -U99999 "${args[@]}" -- "$f"
          git ls-files --others --exclude-standard -- "$f" | grep -q . && \
            git diff --no-index -U99999 -- /dev/null "$f" 2>/dev/null
        } | git-split-diffs --color >> "$tmp"
      else
        { bat --color=always --style=numbers "$f" 2>/dev/null || cat -n "$f"; } >> "$tmp"
      fi
    done
    nvimpager < "$tmp"
    rm -f "$tmp"
  done
}

# CI checks display
_checks_display() {
  local raw="$1"

  local -a fail_lines pending_lines pass_lines skipping_lines other_lines
  while IFS=$'\t' read -r name state duration url extra; do
    case "$state" in
      fail)     fail_lines+=("$name") ;;
      pending)  pending_lines+=("$name") ;;
      pass)     pass_lines+=("$name") ;;
      skipping) skipping_lines+=("$name") ;;
      *)        other_lines+=("$name") ;;
    esac
  done <<< "$raw"

  if (( ${#fail_lines} )); then
    echo "\033[1;31m✗ Failed (${#fail_lines})\033[0m"
    for name in "${fail_lines[@]}"; do
      printf "  \033[31m✗\033[0m  %s\n" "$name"
    done
    echo ""
  fi

  if (( ${#pending_lines} )); then
    echo "\033[1;33m● Pending (${#pending_lines})\033[0m"
    for name in "${pending_lines[@]}"; do
      printf "  \033[33m●\033[0m  %s\n" "$name"
    done
    echo ""
  fi

  if (( ${#skipping_lines} )); then
    echo "\033[1;90m○ Skipped (${#skipping_lines})\033[0m"
    for name in "${skipping_lines[@]}"; do
      printf "  \033[90m○\033[0m  %s\n" "$name"
    done
    echo ""
  fi

  if (( ${#pass_lines} )); then
    echo "\033[1;32m✓ Passed (${#pass_lines})\033[0m"
    for name in "${pass_lines[@]}"; do
      printf "  \033[32m✓\033[0m  %s\n" "$name"
    done
    echo ""
  fi

  if (( ${#other_lines} )); then
    echo "\033[1;90m? Other (${#other_lines})\033[0m"
    for name in "${other_lines[@]}"; do
      printf "  ?  %s\n" "$name"
    done
    echo ""
  fi

  printf -- "--- "
  local need_comma=0
  if (( ${#fail_lines} )); then
    printf "\033[31m%d failed\033[0m" "${#fail_lines}"
    need_comma=1
  fi
  if (( ${#pending_lines} )); then
    (( need_comma )) && printf ", "
    printf "\033[33m%d pending\033[0m" "${#pending_lines}"
    need_comma=1
  fi
  if (( ${#skipping_lines} )); then
    (( need_comma )) && printf ", "
    printf "\033[90m%d skipped\033[0m" "${#skipping_lines}"
    need_comma=1
  fi
  if (( ${#pass_lines} )); then
    (( need_comma )) && printf ", "
    printf "\033[32m%d passed\033[0m" "${#pass_lines}"
    need_comma=1
  fi
  if (( ${#other_lines} )); then
    (( need_comma )) && printf ", "
    printf "%d other" "${#other_lines}"
  fi
  printf " ---\n"
}

_checks() {
  local gh_args=() watch=0 wait=0 timeout=1200 interval=10

  while [[ $# -gt 0 ]]; do
    case "$1" in
      --watch)   watch=1; shift ;;
      --wait)    wait=1; shift ;;
      --timeout) timeout=$(( $2 * 60 )); shift 2 ;;
      *)         gh_args+=("$1"); shift ;;
    esac
  done

  _checks_status() {
    local has_pending=0 has_fail=0
    while IFS=$'\t' read -r _name state _rest; do
      case "$state" in
        pending) has_pending=1 ;;
        fail)    has_fail=1 ;;
      esac
    done <<< "$1"
    if (( has_pending )); then echo "pending"
    elif (( has_fail )); then echo "fail"
    else echo "done"
    fi
  }

  local branch pr_title
  branch=$(git rev-parse --abbrev-ref HEAD 2>/dev/null)
  pr_title=$(gh pr view "$branch" --json title --jq '.title' 2>/dev/null)

  _checks_header() {
    printf "\033[1;34m%s\033[0m" "$branch"
    [[ -n "$pr_title" ]] && printf "  \033[0;90m—\033[0m  %s" "$pr_title"
    printf "\n\n"
  }

  if (( !watch && !wait )); then
    local raw
    raw=$(GH_PAGER= gh pr checks "${gh_args[@]}" 2>&1)
    _checks_header
    _checks_display "$raw"
    [[ $(_checks_status "$raw") == "fail" ]] && return 1
    return 0
  fi

  local _checks_rc=0 _checks_raw="" _checks_msg=""
  {
    tput smcup
    local start=$SECONDS
    local deadline=$(( start + timeout ))

    while true; do
      tput cup 0 0
      tput ed
      local elapsed=$(( SECONDS - start ))
      local remaining=$(( deadline - SECONDS ))
      local elapsed_min=$(( elapsed / 60 ))
      local elapsed_sec=$(( elapsed % 60 ))
      local remaining_min=$(( remaining / 60 ))
      local remaining_sec=$(( remaining % 60 ))
      printf "\033[90m%dm%02ds elapsed · %dm%02ds remaining\033[0m\n\n" \
        "$elapsed_min" "$elapsed_sec" "$remaining_min" "$remaining_sec"

      _checks_header

      _checks_raw=$(GH_PAGER= gh pr checks "${gh_args[@]}" 2>&1)
      _checks_display "$_checks_raw"

      local resolved
      resolved=$(_checks_status "$_checks_raw")

      if (( wait )); then
        if [[ "$resolved" == "done" ]]; then
          _checks_msg="\033[1;32mAll checks passed.\033[0m"
          _checks_rc=0
          break
        elif [[ "$resolved" == "fail" ]]; then
          _checks_msg="\033[1;31mChecks finished with failures.\033[0m"
          _checks_rc=1
          break
        fi
      fi

      if (( SECONDS >= deadline )); then
        _checks_msg="$(printf '\033[1;31mTimed out after %d minutes.\033[0m' "$(( timeout / 60 ))")"
        _checks_rc=1
        break
      fi

      printf "\033[90mPress q to quit\033[0m\n"
      local key=""
      read -t "$interval" -sk 1 key 2>/dev/null
      [[ "$key" == "q" ]] && break
    done
  } always {
    tput rmcup
  }

  if [[ -n "$_checks_msg" ]]; then
    _checks_header
    _checks_display "$_checks_raw"
    echo ""
    echo -e "$_checks_msg"
  fi
  return $_checks_rc
}
