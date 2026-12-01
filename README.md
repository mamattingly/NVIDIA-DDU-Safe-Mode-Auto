# NVIDIA DDU Safe Mode Auto

A Windows batch workflow for checking and updating Display Driver Uninstaller (DDU), restarting into Safe Mode, running DDU, restoring normal Windows startup, and opening NVIDIA's official NVIDIA App download page.

## What it does

1. Requires an elevated (Administrator) Command Prompt.
2. Finds the DDU executable at the configured location, searches common folders, or prompts you for its path.
3. Checks the installed DDU executable version against the version published on the official Wagnardsoft DDU page.
4. If a newer DDU release is detected, opens the official download page and waits for the installed executable to report the current version. The check repeats every 15 seconds; press **C** at a check to cancel before reboot settings are changed.
5. Verifies the DDU path and version again, then configures Windows to start in Safe Mode and registers the batch file to continue at sign-in.
6. In Safe Mode, launches DDU. In DDU, select **Clean and do NOT restart**. Close DDU when the cleaning operation is complete.
7. Restores normal Windows startup and restarts.
8. Opens the official NVIDIA App page after normal Windows starts.

> **Important:** This script does not download or install the NVIDIA graphics driver automatically. After DDU cleanup and the return to normal Windows, it opens NVIDIA's official NVIDIA App page so you can install/update your driver. It also does not automate choices inside DDU.

## Requirements

- Windows 10 or Windows 11.
- Administrator privileges.
- Internet access for the DDU version check and official download pages.
- DDU downloaded from the official Wagnardsoft website.
- PowerShell (included with supported Windows versions).

## Quick start

1. Download the repository ZIP or the batch file from the [latest repository version](https://github.com/mamattingly/NVIDIA-DDU-Safe-Mode-Auto).
2. Place/extract DDU in its desired folder. The default expected path is:

   `C:\Program Files\Display Driver Uninstaller\Display Driver Uninstaller.exe`

3. Save your work and close applications.
4. Right-click `NVIDIA_DDU_Safe_Mode_Auto.bat` and choose **Run as administrator**.
5. If prompted, enter the full path to `Display Driver Uninstaller.exe` or its containing folder.
6. If a DDU update is available, use the official download page that opens. Extract/install the updated DDU over the configured location. The script checks every 15 seconds until the executable reports the latest version, or you cancel.
7. Review the console output and allow the restart into Safe Mode.
8. In DDU, choose **Clean and do NOT restart**. Wait for cleanup to finish, then close DDU.
9. The script restores normal boot and restarts Windows. The NVIDIA App download page is opened after the cleanup phase.

## Configuration

Open the batch file in Notepad to edit the values in the **GLOBAL CONFIGURATION** section:

| Setting | Default | Purpose |
|---|---|---|
| `DDU_EXE` | `C:\Program Files\Display Driver Uninstaller\Display Driver Uninstaller.exe` | Full path to DDU executable |
| `DDU_UPDATE_URL` | `https://www.wagnardsoft.com/software` | Official DDU download page |
| `NVIDIA_APP_URL` | `https://www.nvidia.com/en-us/software/nvidia-app/` | Official NVIDIA App page |
| `SAFE_MODE_TYPE` | `minimal` | Windows Safe Mode boot type |
| `INITIAL_RESTART_SECONDS` | `15` | Delay before entering Safe Mode |
| `FINAL_RESTART_SECONDS` | `10` | Delay before returning to normal Windows |
| `UPDATE_POLL_SECONDS` | `15` | Delay between DDU version checks |

## Recovery and safety

- **Do not interrupt power** while Windows is changing boot mode or restarting.
- Keep this batch file available until the process has completed.
- If Windows remains in Safe Mode after a failure, open **Command Prompt as Administrator** and run:

  ```bat
  bcdedit /deletevalue {current} safeboot
  ```

  Then restart Windows.

- The script stores its workflow state under `%ProgramData%\DDU_AutoSafeMode` and the selected DDU path in `%ProgramData%\DDU_AutoSafeMode_DDUPath.txt`.
- If the script reports that a previous workflow is still in progress, first confirm Windows is back in normal mode. Only then remove the stale state folder shown in the console.

## Official downloads

- [Display Driver Uninstaller (Wagnardsoft)](https://www.wagnardsoft.com/software)
- [NVIDIA App](https://www.nvidia.com/en-us/software/nvidia-app/)

## Disclaimer

This is an automation helper, provided as-is. It changes Windows boot configuration and schedules a restart. Review the batch file before running it, save your work, and ensure you have a way to recover Windows boot settings. Always obtain DDU and NVIDIA software from their official websites.
