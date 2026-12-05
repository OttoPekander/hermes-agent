#!/usr/bin/env bash
# Owner rule 2026-12-05: no session polls GitHub. Waiting happens on events (pr-wait, LehtiLens kq2).
cmd=$(jq -r '.tool_input.command // ""')
block() { echo "Polling GitHub is forbidden (owner rule 2026-12-05): $1. Wait on events with pr-wait (LehtiLens kq2) instead." >&2; exit 2; }
grep -qE 'gh +run +watch' <<<"$cmd" && block "gh run watch"
grep -qE 'gh +pr +checks.*--watch' <<<"$cmd" && block "gh pr checks --watch"
# The three waiters are event-based (they source scripts/ci/pr-events.sh and block on pr-wait) from the
# version that does; a checkout still holding the old polling version stays blocked.
while read -r script; do
  [ -n "$script" ] || continue
  f="${script#\~/}"; [ "$f" != "$script" ] && f="$HOME/$f"
  # A relative path is read in the directory the command cds to first, else the session's.
  if [ "${f#/}" = "$f" ]; then
    cdto="$(grep -oE '(^|[;&|( ])cd +[^ ;&|)]+' <<<"$cmd" | head -n 1 | sed -E 's/^[;&|( ]*cd +//; s/^~/'"${HOME//\//\\/}"'/')"
    [ -n "$cdto" ] && [ -d "$cdto" ] && f="$cdto/$f"
  fi
  if [ ! -f "$f" ] || ! grep -q 'pr-events\.sh' "$f"; then block "polling wait script ($script is not the event-based version)"; fi
done < <(grep -oE '[^ "'"'"';&|()]*(ralph-wait-fast-ci|lehtilens-wait|ci-wait-run)\.sh' <<<"$cmd")
if grep -qE '(^|[;&|( ])(while|until|for) ' <<<"$cmd" && grep -qE '(^|[;&|( ])sleep ' <<<"$cmd" && grep -qE '(^|[;&|( ])gh ' <<<"$cmd"; then block "a sleep loop around gh"; fi
exit 0
