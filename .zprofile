if uwsm check may-start; then
	exec uwsm start hyprland.desktop &> /dev/null
fi
