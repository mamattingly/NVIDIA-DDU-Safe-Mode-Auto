# NVIDIA DDU Safe Mode Auto

A Windows batch workflow for checking and updating Display Driver Uninstaller (DDU), restarting into Safe Mode, running DDU, restoring normal Windows startup, and opening NVIDIA's official NVIDIA App download page.

## Walkthrough

The process follows these steps:

1. **Run as Administrator** — launch `NVIDIA_DDU_Safe_Mode_Auto.bat` from File Explorer.
2. **Check DDU version** — the script compares the installed version with the latest version listed by Wagnardsoft. If an update is needed, it opens the official download page and checks again every 15 seconds while you update DDU.
3. **Prepare Safe Mode** — after the version check succeeds, the script configures the next startup and schedules its continuation.
4. **Restart into Safe Mode** — Windows restarts and the script launches DDU.
5. **Choose the cleanup option** — in DDU, select **Clean and do NOT restart** and allow the cleanup to finish.
6. **Return to normal Windows** — close DDU when prompted; the script restores normal startup and restarts the PC.
7. **Install the graphics driver** — after Windows returns to normal mode, the NVIDIA App download page opens so you can install/update your driver.

> **Walkthrough visual:** The accompanying generated walkthrough is an illustrative recreation of these screens and stages, not a recording of a real Windows session. The script does not silently download DDU or automatically install the NVIDIA driver; those steps require your confirmation.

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

### 1. Set the DDU executable path

Open `NVIDIA_DDU_Safe_Mode_Auto.bat` in Notepad (right-click the file → **Edit**). At the top, find the **GLOBAL CONFIGURATION** section:

```bat
set "DDU_EXE=C:\Program Files\Display Driver Uninstaller\Display Driver Uninstaller.exe"
```

Change only the path between the equals sign and the final quote. Keep the surrounding `set "` and `"` syntax, and do not put extra quotation marks around the path.

**Example A — DDU installed in the default Program Files folder:**

```bat
set "DDU_EXE=C:\Program Files\Display Driver Uninstaller\Display Driver Uninstaller.exe"
```

**Example B — DDU extracted to a folder on the D: drive:**

```bat
set "DDU_EXE=D:\Tools\DDU\Display Driver Uninstaller.exe"
```

**Example C — DDU extracted into your Downloads folder:**

```bat
set "DDU_EXE=%USERPROFILE%\Downloads\DDU\Display Driver Uninstaller.exe"
```

The path must point to the actual file named **Display Driver Uninstaller.exe**, not merely to the folder containing it.

### 2. Find the correct path in File Explorer

1. Open File Explorer and browse to the folder containing `Display Driver Uninstaller.exe`.
2. Hold **Shift**, right-click `Display Driver Uninstaller.exe`, and select **Copy as path** (the wording may vary by Windows version).
3. Paste the copied path into Notepad temporarily. Windows may include outer quotation marks.
4. Copy the path text *inside* those quotation marks into the `DDU_EXE` setting.

For example, if Copy as path gives:

```text
"D:\Apps\Display Driver Uninstaller\Display Driver Uninstaller.exe"
```

Set the batch file line to:

```bat
set "DDU_EXE=D:\Apps\Display Driver Uninstaller\Display Driver Uninstaller.exe"
```

Save the batch file after editing.

### 3. Understand the saved path

When the script finds or asks you for a DDU location, it saves that exact executable path here:

```text
%ProgramData%\DDU_AutoSafeMode_DDUPath.txt
```

A saved path takes priority over the default `DDU_EXE` value on later runs. The script reloads this saved path after the Safe Mode reboot so it launches the same DDU copy you selected.

If you move DDU to a different folder and want to choose a new location, edit or delete the saved path file above. You can open it by pasting this into File Explorer's address bar:

```text
%ProgramData%\DDU_AutoSafeMode_DDUPath.txt
```

To reset the saved location, delete that text file, then run the batch file again. It will use the configured default path, search common folders, or prompt you to select the new path.

### 4. Other configuration options

You can also change these values in the same **GLOBAL CONFIGURATION** section:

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

## Acknowledgments

Special thanks to **Orlando Gonzales** for his contribution and support.

## Disclaimer

This is an automation helper, provided as-is. It changes Windows boot configuration and schedules a restart. Review the batch file before running it, save your work, and ensure you have a way to recover Windows boot settings. Always obtain DDU and NVIDIA software from their official websites.
