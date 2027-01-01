# Workshop Live (Arch Linux based)

Unofficial x86_64 live image for Intel MacBook Air, especially the 2014 model with 4 GB RAM. Official Archiso releng profile and signed Arch packages.

## Version 2
- Lightweight IceWM dark panel with quick launch buttons and PCManFM desktop, including right-click folder creation and text file template.
- Firefox, Geany, Git, Python, terminal, screenshots, archive manager, sound settings and display arrangement.
- LibreOffice Writer, Calc, Impress; Russian and Ukrainian translations.
- Arduino CLI and checksum-verified official Arduino IDE 2.3.11. Board cores are installed separately when needed.
- KiCad with symbol/footprint libraries; 3D libraries not preloaded. Local SQLite components inventory supports search, quantity, bin, notes, CSV export and database copy.
- Games menu: OpenTTD, DOSBox and optional game catalog. DOSBox requires your own game data.
- NetworkManager/Broadcom STA DKMS as in v1; Intel graphics; PipeWire; USB serial access.
- No automatic installation, partitioning or mounting of internal disks; no Wi-Fi passwords embedded. Remote SSH disabled.
- Live changes disappear on reboot. Save source code, office files, and inventory database on persistent external storage. Do not install large packages on the 4 GB live session.

## Download and boot
Use the verified GitHub release or full ISO from the successful GitHub Actions artifact. If release contains numbered parts, download all parts, concatenate in numeric order into the original ISO filename, then verify SHA256SUMS. Use DD mode on an explicitly selected USB drive; its existing contents will be erased. Hold Option (Alt) during Mac power-on and choose EFI Boot. Do not run an installer.

Build: free GitHub-hosted Linux runner, Arch Linux container, archiso, UEFI boot smoke test. Physical Mac hardware compatibility and GUI applications still require testing. The ISO is not an official Arch Linux release.
