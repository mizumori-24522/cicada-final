#!/bin/zsh
project_dir=${0:A:h:h}
godot_app=/Applications/Godot.app/Contents/MacOS/Godot
if [[ ! -x "$godot_app" ]]; then
  print 'Godot.appをApplicationsフォルダに置いてください。'
  read -k 1
  exit 1
fi
"$godot_app" --headless --editor --path "$project_dir" --import || exit $?
exec "$godot_app" --path "$project_dir" res://observation/distant_grass_observation.tscn "$@"
