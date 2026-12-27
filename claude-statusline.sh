# Claude Code status line, styled after the Starship prompt (Aura powerline).
# Segments: directory > git/jj > model > context > plan usage

IFS=$'\x1f' read -r dir model effort ctx tokens size h5 h5_reset d7 cost < <(
  jq -r '[
    (.workspace.current_dir // .cwd // ""),
    (.model.display_name // "?"),
    (.effort.level // ""),
    (.context_window.used_percentage // 0 | round),
    (.context_window.total_input_tokens // 0),
    (.context_window.context_window_size // 0),
    (.rate_limits.five_hour.used_percentage // "" | if . == "" then . else round end),
    (.rate_limits.five_hour.resets_at // ""),
    (.rate_limits.seven_day.used_percentage // "" | if . == "" then . else round end),
    (.cost.total_cost_usd // 0)
  ] | map(tostring) | join("\u001f")'
)
[ -n "$dir" ] || dir=$PWD
cd "$dir" 2>/dev/null || true

PURPLE='162;119;255' RED='255;103;103' ORANGE='255;180;84'
GREEN='97;255;202' BLUE='130;226;255' GRAY='109;109;109' DARK='21;20;27'
CAP=$'\xee\x82\xb6' ARROW=$'\xee\x82\xb0' BRANCH=$'\xee\x82\xa0'

out='' prev=''
segment() { # colour, text
  if [ -z "$prev" ]; then
    out+=$'\e'"[38;2;$1m$CAP"
  else
    out+=$'\e'"[38;2;$prev;48;2;$1m$ARROW"
  fi
  out+=$'\e'"[48;2;$1;38;2;${DARK}m $2 "
  prev=$1
}

human() { # token count -> 45k / 1M
  if [ "$1" -ge 1000000 ]; then
    awk -v n="$1" 'BEGIN { s = sprintf("%.1f", n / 1000000); sub(/\.0$/, "", s); print s "M" }'
  elif [ "$1" -ge 1000 ]; then echo "$(($1 / 1000))k"
  else echo "$1"; fi
}

export GIT_OPTIONAL_LOCKS=0
jj_root=$(jj root --ignore-working-copy 2>/dev/null)
git_root=$(git rev-parse --show-toplevel 2>/dev/null)
root=${jj_root:-$git_root}

# Directory: relative to the repo root (or ~), last three components
if [ -n "$root" ] && [ "$root" != "$HOME" ] && [[ "$dir/" == "$root/"* ]]; then
  path="${root##*/}${dir#"$root"}" cut=1
elif [[ "$dir/" == "$HOME/"* ]]; then
  path="~${dir#"$HOME"}" cut=
else
  path=$dir cut=
fi
IFS=/ read -ra parts <<<"${path#/}"
if [ "${#parts[@]}" -gt 3 ]; then
  path="${parts[-3]}/${parts[-2]}/${parts[-1]}" cut=1
fi
segment "$PURPLE" "${cut:+…/}$path"

if [ -n "$jj_root" ]; then
  info=$(jj log --ignore-working-copy --no-graph --color never -r @ -T '
    separate(" ", change_id.shortest(8), bookmarks.join(" "),
      if(empty, "(empty)"), if(conflict, "×conflict"), if(divergent, "÷divergent"))' 2>/dev/null)
  segment "$ORANGE" "jj $info"
elif [ -n "$git_root" ]; then
  info=$(git symbolic-ref --short HEAD 2>/dev/null || git rev-parse --short HEAD 2>/dev/null)
  [ -n "$(git status --porcelain 2>/dev/null | head -n1)" ] && info+=' ●'
  read -r behind ahead < <(git rev-list --left-right --count '@{u}...HEAD' 2>/dev/null)
  [ "${ahead:-0}" -gt 0 ] && info+=" ⇡$ahead"
  [ "${behind:-0}" -gt 0 ] && info+=" ⇣$behind"
  segment "$RED" "$BRANCH $info"
fi

segment "$GREEN" "$model${effort:+ · $effort}"

context="ctx $ctx%"
[ "$size" -gt 0 ] && context+=" $(human "$tokens")/$(human "$size")"
segment "$BLUE" "$context"

# Plan limits when reported, otherwise the session's cost
usage=''
if [ -n "$h5" ]; then
  usage="5h $h5%"
  # bash's own strftime: `date -d` is GNU-only and this also runs on macOS
  [ -n "$h5_reset" ] && printf -v usage '%s ↻%(%-I:%M %p)T' "$usage" "$h5_reset"
fi
[ -n "$d7" ] && usage+="${usage:+ · }7d $d7%"
[ -n "$usage" ] || usage=$(printf '$%.2f' "$cost")
segment "$GRAY" "$usage"

printf '%s\e[0m\e[38;2;%sm%s\e[0m' "$out" "$prev" "$ARROW"
