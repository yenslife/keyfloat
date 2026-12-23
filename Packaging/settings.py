"""Finder layout in points. Run package.sh from the project root."""
from pathlib import Path

files = ["dist/KeyFloat.app"]
# Finder must resolve the destination on the host, outside the mounted image.
symlinks = {"Applications": str(Path.home().anchor + "Applications")}
icon = "Assets/KeyFloat.icns"
background = ".build/Install.tiff"
window_rect = ((140, 120), (740, 490))
icon_size = 100
text_size = 13
icon_locations = {"KeyFloat.app": (204, 330), "Applications": (536, 330)}
show_icon_preview = False
format = "UDZO"
