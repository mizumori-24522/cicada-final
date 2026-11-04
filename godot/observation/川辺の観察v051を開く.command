#!/bin/zsh
project_dir=${0:A:h:h}
godot_app=/Applications/Godot.app/Contents/MacOS/Godot
if [[ ! -x "$godot_app" ]]; then
  print 'Godot.appをApplicationsフォルダに置いてください。'
  read -k 1
  exit 1
fi
screen_index=$(/usr/bin/swift -e 'import AppKit; print(NSScreen.screens.firstIndex(where: {$0.localizedName.contains("Built-in") || $0.localizedName.contains("内蔵")}) ?? 0)' 2>/dev/null)
[[ "$screen_index" == <-> ]] || screen_index=0
"$godot_app" --headless --editor --path "$project_dir" --import || exit $?
exec "$godot_app" --screen "$screen_index" --path "$project_dir" res://observation/expansion/loading_observation.tscn "$@"
