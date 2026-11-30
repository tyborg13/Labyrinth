#!/bin/sh
# The visual runner validates frames and crops. The task runner owns Godot.
set -eu
tools_dir=$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd)
if [ -n "${FEL45_ROUTE_MOVIE:-}" ]; then
	case " $* " in
		*" --script "*)
			exec python3 "$tools_dir/godot_task_runner.py" --task-id fel-45 --timeout 900 --stream -- godot \
				--resolution 1920x1080 --write-movie "$FEL45_ROUTE_MOVIE" --fixed-fps 30 "$@"
			;;
	esac
fi
exec python3 "$tools_dir/godot_task_runner.py" --task-id fel-45 --stream -- godot --resolution 1920x1080 "$@"
