 # Operation Salvage
Download Operation-Salvage-Launcher.zip, extract it, and double-click Operation-Salvage-Launcher.cmd. Requires Windows and an installed copy of Zero Hour. No Git required. The launcher checks and repairs player packages automatically. Original game INI changes require confirmation and can be restored from backups.
The salvage-player-release branch contains the current player package.
Automatically detects EA App, Origin, Steam (including extra libraries) and registered Zero Hour installations; only asks to browse when none is detected.
Recommended: download and run Operation-Salvage-Setup.exe. It installs for the current Windows user, creates desktop and Start menu shortcuts, and preserves existing saves and cached updates. The unsigned installer may trigger a Windows SmartScreen prompt.
Incremental updates: the launcher downloads the manifest and only changed or missing files, reuses verified local assets, and validates SHA-256 checksums. No formal GitHub release required.
If a download or verification fails after an update is found, the launcher tries the last verified local package.
