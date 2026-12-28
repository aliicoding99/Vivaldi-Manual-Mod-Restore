# Vivaldi Manual Mod Restore

A simple Windows utility that restores custom JavaScript (JS) modifications after Vivaldi browser updates.

Vivaldi stores its browser interface files in version-specific installation folders. When the browser updates, it can replace `window.html` and leave your injected JavaScript mods behind. This utility copies your saved mods into the latest installed version and adds the required script entries to `window.html` again.

**Everything runs manually.** There are no scheduled checks, background services, startup scripts, or automatic update watchers. Run the batch file only when you want to restore your mods.

> [!IMPORTANT]
> This is an unofficial Vivaldi UI modification utility. Only use JavaScript mods from sources you trust. Keep copies of your original modifications and remember that Vivaldi updates may change the browser UI in ways that require individual mods to be updated.

## Table of contents

- [Features](#features)
- [Requirements](#requirements)
- [Installation](#installation)
- [How to restore mods after a Vivaldi update](#how-to-restore-mods-after-a-vivaldi-update)
- [Managing your mods](#managing-your-mods)
- [How it works](#how-it-works)
- [Backups and logs](#backups-and-logs)
- [Troubleshooting](#troubleshooting)
- [Uninstalling](#uninstalling)
- [Compatibility and limitations](#compatibility-and-limitations)

## Features

- One-click restoration of custom JavaScript mods.
- Automatically identifies the latest versioned Vivaldi installation folder in supported locations.
- Copies new or changed `.js` files from a permanent mod folder.
- Injects missing script tags into `window.html` without adding duplicate entries for the same supported filename.
- Backs up `window.html` before modifying it and verifies the updated contents.
- Retains the PowerShell file-replacement fix for the `The path is not of a legal form` error.
- Removes the earlier `Vivaldi Custom Mods Restore` scheduled task, if installed.
- Runs only when you launch it manually.
- Records restoration results and errors in a local log.

## Requirements

- Windows with Windows PowerShell 5.1 and Task Scheduler (typically Windows 10 or Windows 11).
- Vivaldi installed in a supported installation location, listed below.
- Your own compatible JavaScript mod files (`.js`).
- Permission to modify the Vivaldi installation folder. Standard per-user installations normally do not require administrator privileges.

The utility uses Windows PowerShell and does not require Python, Node.js, Git, or a separate installer. It does not download or bundle any JavaScript mods.

## Installation

### 1. Download and extract the utility

Download the project files using **Code > Download ZIP**, or use the manual-mod-restore ZIP in the repository's Releases section if one has been published.

Extract the archive to a permanent folder of your choice, for example:

```text
C:\Tools\Vivaldi-Mod-Restore\
```

Keep the following files together:

```text
Vivaldi-Mod-Restore\
├── Restore-Mods.bat
└── Restore-Mods.ps1
```

`Restore-Mods.bat` is the file you run. `Restore-Mods.ps1` contains the restoration logic. Do not run the batch file directly from inside the ZIP archive.

### 2. Create the permanent JavaScript mod folder

Press **Win + R**, enter the following path, and press Enter:

```text
%LOCALAPPDATA%\Vivaldi
```

Create a folder named `Custom Mods`, then create a folder named `JS` inside it.

Your permanent JavaScript mod folder should be:

```text
%LOCALAPPDATA%\Vivaldi\Custom Mods\JS
```

If you are upgrading from an earlier release of this utility and this folder already exists, keep it. Your existing mod files will be reused automatically.

### 3. Add your JavaScript mods

Copy the `.js` files you want to restore into the `JS` folder. For example:

```text
Custom Mods\
└── JS\
    ├── easy-files.js
    ├── global-media-controls.js
    └── my-custom-mod.js
```

These names are examples, not included mod downloads. You may use other compatible `.js` files. Filenames must contain only letters, numbers, underscores, hyphens, and periods. Store them directly in the `JS` folder, not in subfolders.

If you already installed mods directly in Vivaldi's application directory, copy your known original mod files from that directory into the permanent `JS` folder **before** updating. On a typical per-user installation, the old files are located in:

```text
%LOCALAPPDATA%\Vivaldi\Application\<version>\resources\vivaldi\
```

Replace `<version>` with the actual installed version number, such as `8.3.4191.64`. Copy only your custom mod files, not Vivaldi's own JavaScript files or its entire resources directory. If an update has already removed the original files, recover them from your own backup or trusted source.

### 4. Run the utility for the first time

1. Completely exit Vivaldi. If it is still running in the background, close the remaining Vivaldi processes before continuing.
2. Open the folder where you extracted the utility.
3. Double-click `Restore-Mods.bat`.
4. Wait for a success message. The console stays open so you can read the results.
5. Press any key to close the console, then reopen Vivaldi.

No separate setup script or installation wizard is required.

**Previously used the automatic edition?** The manual utility attempts to disable, stop, and remove the old `Vivaldi Custom Mods Restore` scheduled task on its first run. This also stops the task-based watcher if you installed the event-driven edition. Your saved JS mods and HTML backups will remain intact. If task removal fails, resolve the error before relying on the manual edition alone.

## How to restore mods after a Vivaldi update

Whenever Vivaldi installs an update and your custom UI mods disappear:

1. Allow the Vivaldi update to finish completely.
2. Fully close Vivaldi.
3. Double-click `Restore-Mods.bat`.
4. Wait for the restoration to succeed, then reopen Vivaldi.

You do not need to download the utility again after every browser update. Keep the same extracted files and reuse them whenever you need them, as long as they remain compatible with the installed Vivaldi version.

If the installed version is already patched and the mod files have not changed, the utility reports that the files are up to date instead of rewriting `window.html`.

## Managing your mods

### Add a new mod

1. Obtain a trusted, compatible JavaScript mod.
2. Copy its `.js` file into `%LOCALAPPDATA%\Vivaldi\Custom Mods\JS`.
3. Close Vivaldi and run `Restore-Mods.bat`.
4. Reopen Vivaldi.

### Update an existing mod

Replace the old `.js` file in the permanent `JS` folder with the new version, keeping its filename unchanged. Close Vivaldi, run the batch file, and reopen the browser. The utility compares file hashes, so changed mod files are copied even when the HTML script tag is already present.

### Remove a mod

The utility adds and restores mods; it does **not** automatically remove previously injected script tags when a source file is deleted.

To remove an individual mod from the current installation:

1. Close Vivaldi.
2. Move the mod's `.js` file out of the permanent `JS` folder to a separate backup location.
3. Locate the active Vivaldi version's `resources\vivaldi` folder.
4. Make a backup of `window.html`, then remove only the `<script src="...">` entry corresponding to that mod.
5. Remove the corresponding custom `.js` file from the active resources folder, if desired. Do not delete any of Vivaldi's original files.
6. Reopen Vivaldi.

Other mods are unaffected when their entries and files are left intact. The removed mod will not be added to future versions unless you put it back into the permanent `JS` folder.

## How it works

The utility performs the following operations each time it is run:

1. Checks for and removes the previous automatic restoration task, if present.
2. Reads supported `.js` files from the permanent mod directory.
3. Locates the newest versioned folder containing `resources\vivaldi\window.html` under each supported installation root.
4. Copies missing or changed custom JavaScript files to the Vivaldi resources folder.
5. Adds missing `<script>` entries before the closing `</body>` tag. Existing matching entries are preserved.
6. If `window.html` needs to change, saves an original copy, writes the updated file through a temporary file, and verifies the patched HTML.
7. Reports the result and exits. Nothing remains running in the background.

For example, with two mod files, the end of `window.html` may look like this:

```html
<body>
<script src="easy-files.js"></script>
<script src="global-media-controls.js"></script>
</body>
```

The utility preserves the rest of Vivaldi's existing HTML rather than replacing it with this example.

### Supported installation locations

```text
%LOCALAPPDATA%\Vivaldi\Application\
%ProgramFiles%\Vivaldi\Application\
%ProgramFiles(x86)%\Vivaldi\Application\
```

The newest version is selected separately under each discovered installation root. A nonstandard or portable installation path is not scanned automatically.

## Backups and logs

The utility stores its mod files, logs, and generated HTML backups under:

```text
%LOCALAPPDATA%\Vivaldi\Custom Mods\
```

Example structure:

```text
Custom Mods\
├── JS\
│   ├── easy-files.js
│   └── global-media-controls.js
├── restore.log
└── window-8.3.4191.64-<timestamp>-<id>.html.bak
```

- **`JS`** — your permanent source mod files.
- **`restore.log`** — restoration messages, copied file details, and errors.
- **`window-*.html.bak`** — the pre-patch HTML saved when the utility makes an HTML change. A backup may already contain earlier script entries if the file was previously modified.

If you need to recover a damaged HTML file, completely close Vivaldi, keep a copy of the current `window.html`, and restore an appropriate backup from the **same Vivaldi version**. Do not restore an HTML file from a different version. Use a known-good backup that represents the configuration you intend to restore.

## Troubleshooting

| Problem | What to do |
| --- | --- |
| `No JavaScript mods found` | Add your trusted `.js` files directly to `%LOCALAPPDATA%\Vivaldi\Custom Mods\JS`. |
| `Vivaldi installation not found` | Verify Vivaldi is installed in one of the supported locations. Check the browser's executable path in `vivaldi://about` if needed. Portable and custom paths require adjustments to the script. |
| `Access is denied` | Ensure you have permission to write to the Vivaldi resources folder. Per-user installations are recommended. For an all-users installation under Program Files, administrator permissions may be necessary. |
| `The path is not of a legal form` | Make sure you are using the latest fixed manual script, not the older automatic version. |
| Mod is copied but does not appear | Fully exit and reopen Vivaldi. Check that `window.html` contains the correct script entry and that the JavaScript mod itself supports your Vivaldi version. |
| A filename was skipped | Remove spaces or other unsupported characters from the filename in the permanent JS folder. |
| Previous automation could not be removed | Open Windows Task Scheduler, locate the exact task named `Vivaldi Custom Mods Restore`, stop it, and delete it if appropriate. Then rerun the manual utility. Do not delete unrelated scheduled tasks. |

### Reporting a problem

If a restoration fails, include the following in your GitHub issue:

- Vivaldi version and Windows version.
- Whether Vivaldi is installed per-user, system-wide, or in a custom location.
- The names of the affected JavaScript mods.
- The relevant error shown in the console.
- The relevant lines from `restore.log`.

To find the log, press **Win + R** and enter:

```text
%LOCALAPPDATA%\Vivaldi\Custom Mods\restore.log
```

Review and redact your Windows username, personal file paths, or other private information before posting the log publicly. A `window-*.html.bak` file is an HTML backup, not an error log.

## Uninstalling

There is no installed background service or new scheduled task to uninstall. To stop using the utility, simply delete the extracted utility folder or keep it for later.

This does not remove mods that have already been injected into the current Vivaldi installation. To remove the injected changes, use the individual mod removal steps above or restore a suitable same-version HTML backup. Keep the permanent `JS` folder if you want to preserve your mods for future use; delete it only if you no longer need those files and have any desired backups.

## Compatibility and limitations

- This utility is designed for Windows and is not intended for macOS or Linux.
- It supports JavaScript UI mods, not automatic installation of CSS styles or browser extensions.
- It does not download mods, adapt their code to new Vivaldi versions, or guarantee that every custom script is compatible.
- For mods that require dependencies, additional resources, specific loading order, or additional installation steps, follow the mod author's own instructions. Scripts here are processed by filename order; only `.js` files directly inside the permanent folder are copied.
- The original file-replacement fix was confirmed to work in a user's Vivaldi 8.3.4191.64 installation. The manual edition retains that patching logic; the newer task-cleanup step has not been independently tested on Windows.

---

**Usage in one line:** Update Vivaldi → close it → run `Restore-Mods.bat` → reopen Vivaldi.
