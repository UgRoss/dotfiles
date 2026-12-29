#!/bin/sh
input=$(cat)

# One jq call, one value per line, so that missing values stay as empty lines
{
  read -r model
  read -r used_display
  read -r worktree
  read -r total_cost
  read -r current_dir
  read -r rl_5h_pct
  read -r rl_5h_reset
  read -r rl_7d_pct
  read -r rl_7d_reset
} <<EOF
$(echo "$input" | jq -r '
  # Security: names must stay on one line, and the shell does arithmetic on the numeric fields,
  # which runs commands hidden in text. So strip control characters and accept only real numbers.
  def text: if type == "string" then gsub("[[:cntrl:]]"; "") else "" end;
  def number: if type == "number" then . else "" end;
  def whole: if type == "number" then round else "" end;
  (.model.display_name | text),
  (.context_window.used_percentage | whole),
  (.worktree.name | text),
  (.cost.total_cost_usd | number),
  (.worktree.original_cwd // .workspace.current_dir | text),
  (.rate_limits.five_hour.used_percentage | whole),
  (.rate_limits.five_hour.resets_at | whole),
  (.rate_limits.seven_day.used_percentage | whole),
  (.rate_limits.seven_day.resets_at | whole)
')
EOF

# Defaults for when the input is empty or unreadable
model="${model:-Unknown Model}"
used_display="${used_display:-0}"
current_dir="${current_dir:-$PWD}"

# If Claude Code didn't populate worktree.name, detect it from git (handles externally-created worktrees)
if [ -z "$worktree" ]; then
  git_dir=$(git rev-parse --git-dir 2>/dev/null)
  case "$git_dir" in
    */.git/worktrees/*)
      worktree=$(basename "$git_dir")
      # Name the folder after the main repo rather than the worktree's own directory
      current_dir="${git_dir%/.git/worktrees/*}"
      ;;
  esac
fi

GREEN='\033[38;5;114m'
CYAN='\033[38;5;80m'
MAGENTA='\033[38;5;176m'
BLUE='\033[38;5;111m'
TEAL='\033[38;5;79m'
YELLOW='\033[33m'
ORANGE='\033[38;5;214m'
RED='\033[38;5;203m'
RESET='\033[0m'
BOLD='\033[1m'
GREY='\033[90m'

# Grey text for labels and dividers, so that the values stand out
dim() {
  printf "${GREY}%s${RESET}" "$1"
}
SEP=" $(dim "│") "

git_str=""
if git rev-parse --git-dir > /dev/null 2>&1; then
  branch=$(git branch --show-current 2>/dev/null)
  [ -z "$branch" ] && branch=$(git rev-parse --abbrev-ref HEAD 2>/dev/null)
  staged=$(git diff --cached --numstat 2>/dev/null | wc -l | tr -d ' ')
  modified=$(git diff --numstat 2>/dev/null | wc -l | tr -d ' ')

  git_str=$(printf "${MAGENTA}%s${RESET}" "$branch")
  [ "$staged" -gt 0 ] && git_str="${git_str} $(printf "${GREEN}+${staged}${RESET}")"
  [ "$modified" -gt 0 ] && git_str="${git_str} $(printf "${YELLOW}~${modified}${RESET}")"
fi


# Draws 10 line segments, colored for the used part and grey for the rest.
# Box-drawing characters fit exactly one cell, so neighbors do not overlap.
make_bar() {
  pct="$1"
  color="$2"
  width=10
  # Rounded to the nearest segment, but any usage at all fills at least one
  filled=$(( (pct * width + 50) / 100 ))
  [ "$filled" -eq 0 ] && [ "$pct" -gt 0 ] && filled=1
  bar="$color"
  i=0
  while [ $i -lt $width ]; do
    [ $i -eq $filled ] && bar="${bar}${GREY}"
    bar="${bar}━"
    i=$(( i + 1 ))
  done
  printf "${bar}${RESET}"
}

# The meter's own color, replaced by a warning color when it runs high
level_color() {
  pct="$1"
  base="$2"
  if [ "$pct" -ge 80 ]; then printf "%s" "$RED"
  elif [ "$pct" -ge 70 ]; then printf "%s" "$ORANGE"
  else printf "%s" "$base"
  fi
}

usage_color=$(level_color "$used_display" "$BLUE")
usage_bar=$(make_bar "$used_display" "$usage_color")
usage_str="$(dim ctx) ${usage_bar} $(printf "${usage_color}%s%%${RESET}" "$used_display")"

# Short lowercase clock time without empty minutes, e.g. "2pm", "4:30pm" or "fri,3am"
format_time() {
  { date -r "$1" "+$2%-I:%M%p" 2>/dev/null || date -d "@$1" "+$2%-I:%M%p"; } | tr '[:upper:]' '[:lower:]' | sed 's/:00//'
}

format_rl() {
  pct="$1"
  reset_ts="$2"
  label="$3"
  base_color="$4"
  day_format="$5"
  [ -z "$pct" ] && return
  color=$(level_color "$pct" "$base_color")
  reset_str=""
  [ -n "$reset_ts" ] && reset_str=" $(dim "($(format_time "$reset_ts" "$day_format"))")"
  bar=$(make_bar "$pct" "$color")
  printf "%s %s ${color}%s%%${RESET}%s" "$(dim "$label")" "$bar" "$pct" "$reset_str"
}

rate_limit_str=$(format_rl "$rl_5h_pct" "$rl_5h_reset" "lim" "$GREEN")
# The weekly limit stays out of the way until it is running low
if [ -n "$rl_7d_pct" ] && [ "$rl_7d_pct" -ge 70 ]; then
  rl_7d_str=$(format_rl "$rl_7d_pct" "$rl_7d_reset" "wk" "$TEAL" "%a,")
  rate_limit_str="${rate_limit_str:+${rate_limit_str}${SEP}}${rl_7d_str}"
fi

# Smart truncation: keep first N chars of prefix + "..." + last N chars of suffix
# e.g. "site-generative-search-sandbox" → "site-gen...-sandbox"
smart_truncate() {
  str="$1"
  max=20
  if [ "${#str}" -le "$max" ]; then
    printf "%s" "$str"
    return
  fi
  # Without a '-' there is no suffix to keep, so cut the end off
  case "$str" in
    *-*) ;;
    *) printf "%.17s..." "$str"; return ;;
  esac
  # Split on last '-' to preserve the meaningful suffix segment
  suffix="${str##*-}"
  prefix="${str%-*}"
  # Keep up to 8 chars of prefix, then "...", then the suffix
  short_prefix=$(printf "%.8s" "$prefix")
  printf "%s...-%s" "$short_prefix" "$suffix"
}

repo_root=$(cd "$current_dir" 2>/dev/null && git rev-parse --show-toplevel 2>/dev/null || echo "$current_dir")
dir_display=$(smart_truncate "$(basename "$repo_root")")

# Subscription accounts get rate limits; API/Bedrock accounts don't, so they get the cost.
# Limits are also absent before a subscription's first response, when the cost is still zero.
if [ -n "$rl_5h_pct$rl_7d_pct" ]; then
  spend_str="${rate_limit_str:+${SEP}${rate_limit_str}}"
else
  cost_str=$(awk -v cost="${total_cost:-0}" 'BEGIN { if (cost > 0) printf "$%.2f", cost }')
  spend_str="${cost_str:+${SEP}$(dim cost) ${cost_str}}"
fi

# Folder names from git or the file system may hold terminal escape codes
dir_display=$(printf "%s" "$dir_display" | tr -d '[:cntrl:]')
worktree=$(printf "%s" "$worktree" | tr -d '[:cntrl:]')

# Reads like a shell prompt: folder/worktree on branch
location_str=$(printf "${CYAN}%s${RESET}" "${dir_display}${worktree:+/$worktree}")
[ -n "$git_str" ] && location_str="${location_str} $(dim on) ${git_str}"

top_str=$(printf "${BOLD}%s${RESET}%s%s%s" "$model" "$SEP" "$usage_str" "$spend_str")

# Width on screen, which leaves out the color codes
visible_length() {
  plain=$(printf "%s" "$1" | sed "s/$(printf '\033')\[[0-9;]*m//g")
  printf "%s" "${#plain}"
}

# One line if it fits, otherwise two. Claude Code sets COLUMNS and pads the line by 4 columns.
one_line="${top_str}${SEP}${location_str}"
if [ "$(visible_length "$one_line")" -le $(( ${COLUMNS:-0} - 4 )) ]; then
  printf "%s" "$one_line"
else
  printf "%s\n%s" "$top_str" "$location_str"
fi

# A spacer row above Claude Code's mode hint. It holds a Braille blank, which looks empty but is not trimmed as whitespace.
printf "\n⠀"
