"""Finder layout for the Pigeon disk image. Run via Tools/package.sh."""
files = [defines["app"]]
symlinks = {"Applications": "/Applications"}
icon = "Sources/Pigeon.icns"
background = ".build/distribution/install.png"
window_rect = ((180, 160), (620, 370))
icon_locations = {"Pigeon.app": (158, 226), "Applications": (462, 226)}
icon_size = 112
text_size = 14
format = "UDZO"
