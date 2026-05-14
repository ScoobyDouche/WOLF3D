Wolfenstein 3D — Linux installer

Automated installer for Wolfenstein 3D (id Software, 1992) shareware DOS version on Linux Mint, Ubuntu, and Debian via DOSBox. Copies the game from the original CD, writes a DOSBox config, and drops a launcher and desktop entry so the disc is never needed again. One command from disc to playable.

What's in here

A single script, install-wolf3d.sh. Run it once with the disc inserted and it handles the whole pipeline from dependency install through launching the game.

Requirements

A 64-bit Linux Mint, Ubuntu, or Debian system with sudo access. The first run will install dosbox if it is missing. You also need the original Wolfenstein 3D CD inserted — on a default Mint desktop this auto-mounts somewhere under /media/$USER/. The disc is needed only during install; once the script finishes you can eject it and never need it again.

Usage

Insert the disc and let it auto-mount, then from the directory containing the script:

    chmod +x install-wolf3d.sh
    ./install-wolf3d.sh -y

The -y flag skips all confirmation prompts. The game launches as soon as the install finishes. Future launches: run wolf3d from a terminal, or click "Wolfenstein 3D" in your application menu.

If the auto-detect can't find the disc, pass it explicitly:

    ./install-wolf3d.sh -y -s /media/$USER/WOLF3D

Under the hood

The script scans /media/$USER/, /run/media/$USER/, /media/, and /mnt/ for a directory containing wolf3d.exe within two levels of the root. Filename matching is case-insensitive, so it works whether the mount exposes uppercase (typical for ISO9660) or lowercase names. Once located, it installs dosbox if needed and copies all disc files into ~/.local/share/wolf3d/.

The .WL1 data files on the disc (audiohed, audiot, gamemaps, maphead, vgadict, vgagraph, vgahead, vswap) are already decompressed and ready to use — the script copies them directly with no intermediate installer step.

A DOSBox config is written to ~/.local/share/wolf3d/dosbox.conf with cycles set to 7000, which matches the original hardware speed. The autoexec section mounts the install directory as C: and launches wolf3d.exe directly. If the game feels sluggish, raise the cycles value in that config file.

Finally, a launcher script lands at ~/.local/bin/wolf3d and a .desktop entry in ~/.local/share/applications/ so the game appears in your application menu under Games.

File locations

Everything lives under your home directory. The game files and DOSBox config are at ~/.local/share/wolf3d/. The launcher script is ~/.local/bin/wolf3d and the desktop menu entry is ~/.local/share/applications/wolf3d.desktop. Set WOLF3D_DIR in the environment before running the script if you want a different install path.

    WOLF3D_DIR=~/games/wolf3d ./install-wolf3d.sh

Uninstall

    rm -rf ~/.local/share/wolf3d
    rm -f ~/.local/bin/wolf3d
    rm -f ~/.local/share/applications/wolf3d.desktop
    update-desktop-database ~/.local/share/applications 2>/dev/null

Notes

The script assumes you own the original CD. This is the shareware release — episode 1 only. Unlike the Doom 95 installer there is no fake CD setup; the DOS version has no runtime disc check and runs entirely from the install directory. DOSBox version requirements are loose — anything from the last several years should work.
