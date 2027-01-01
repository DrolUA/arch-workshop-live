# Workshop Live (Arch Linux based)

Unofficial x86_64 live image for an Intel MacBook Air, especially the 2014 model with 4 GB RAM. Built using the official Archiso releng profile and signed packages from the official Arch repositories.

- IceWM, Firefox, PCManFM, Geany and xterm.
- NetworkManager + tray icon; Broadcom STA DKMS and matching kernel headers.
- Intel Haswell H.264 video acceleration support, PipeWire audio and USB serial group.
- Automatic local desktop login as the non-root workshop user. The live account can use sudo locally; remote SSH is disabled. No credentials or Wi-Fi passwords are included.
- No automatic installation, partitioning, or mounting of internal disks. Do not open or change internal disks unless you intend to.
- Normal live sessions do not persist changes after reboot. Wi-Fi compatibility must be checked on the actual Mac.

Download the ISO and SHA256SUMS artifact from the successful GitHub Actions run. Verify the checksum. Write the ISO to a separate USB drive using DD mode. Hold Option (Alt) at Mac power-on and choose EFI Boot. Do not run an installer.

Build method: standard free GitHub-hosted runner, official Arch Linux container, archiso; EFI boot test in a VM. The ISO is not an official Arch Linux release.
