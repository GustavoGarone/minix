# Wrapped by theme-switch.nix, which adds the shebang, strict mode and PATH.
user=$(id -un)
themes=/etc/theme-switch/$user
state=${XDG_STATE_HOME:-$HOME/.local/state}/theme-switch
export XDG_RUNTIME_DIR=${XDG_RUNTIME_DIR:-/run/user/$(id -u)}

usage() {
  echo "usage: theme-switch toggle|dark|light|restore" >&2
  exit 2
}

current() {
  if [[ $(cat "$state/mode" 2>/dev/null) == light ]]; then
    echo light
  else
    echo dark
  fi
}

# Same driver version as the NixOS module: no extra Home Manager profile.
activate() {
  "$(readlink -e "$themes/$1")/activate" --driver-version 1
}

# {"<output>": "<image>"} for every connected output showing an image.
shown_wallpapers() {
  awww query --json | jq '[.[][] | select(.displaying.image) | {(.name): .displaying.image}] | add // {}'
}

# Merge into the saved file, so unplugged outputs keep their wallpaper.
save_wallpapers() {
  local file=$state/wallpapers-$1.json shown
  shown=$(shown_wallpapers) || return 0
  { cat "$file" 2>/dev/null || true; echo "$shown"; } | jq -s add >"$file.tmp" &&
    mv "$file.tmp" "$file"
}

# Calls awww directly, as waypaper takes about half a second to start. The
# transition matches waypaper's settings.
restore_wallpapers() {
  local file=$state/wallpapers-$1.json shown output image pid status=0
  local -a pids=()
  [[ -s $file ]] || return 0
  shown=$(shown_wallpapers) || return 0

  while IFS=$'\t' read -r output image; do
    [[ -f $image ]] || continue
    awww img --outputs "$output" --transition-type random --transition-step 200 \
      --transition-duration 1 --transition-fps 60 "$image" &
    pids+=($!)
  done < <(jq -r --argjson shown "$shown" \
    'to_entries[] | select($shown[.key]) | [.key, .value] | @tsv' "$file")

  for pid in "${pids[@]}"; do
    wait "$pid" || status=1
  done
  return "$status"
}

# Only one runs at a time: it is always started as theme-switch.service.
switch_to() {
  local target=$1 from
  from=$(current)
  if [[ $target == toggle ]]; then
    if [[ $from == dark ]]; then target=light; else target=dark; fi
  fi
  [[ $target != "$from" ]] || return 0

  save_wallpapers "$from" || echo "could not save the $from wallpaper" >&2
  # Alongside the activation, which takes seconds the wallpaper need not wait for.
  restore_wallpapers "$target" &
  if ! activate "$target"; then
    wait $! || true
    restore_wallpapers "$from" || true
    notify-send -u critical "Theme switch failed" \
      "See: journalctl --user -u theme-switch" || true
    exit 1
  fi
  echo "$target" >"$state/mode"
  wait $! || echo "could not set the $target wallpaper" >&2
}

mkdir -p "$state"

case ${1-} in
toggle | dark | light)
  # Run outside the caller's cgroup: activation reloads Waybar, whose button
  # starts this. The fixed unit name makes a double click a no-op.
  if systemctl --user --quiet is-active theme-switch.service; then exit 0; fi
  exec systemd-run --user --quiet --collect --unit=theme-switch "$0" _switch "$1"
  ;;
_switch) switch_to "${2-toggle}" ;;
restore)
  # Runs from a system unit, right after dark was activated.
  if [[ $(current) == light ]]; then
    while IFS= read -r line; do
      case $line in
      DBUS_SESSION_BUS_ADDRESS=* | DISPLAY=* | WAYLAND_DISPLAY=* | XAUTHORITY=*)
        export "${line?}"
        ;;
      esac
    done < <(systemctl --user show-environment 2>/dev/null || true)
    activate light
  fi
  ;;
*) usage ;;
esac
