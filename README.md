[![bugsplat-github-banner-basic-outline](https://user-images.githubusercontent.com/20464226/149019306-3186103c-5315-4dad-a499-4fd1df408475.png)](https://bugsplat.com)
<br/>

# <div align="center">BugSplat</div>

### **<div align="center">Crash and error reporting built for busy developers.</div>**

<div align="center">
    <a href="https://bsky.app/profile/bugsplatco.bsky.social"><img alt="Follow @bugsplatco on Bluesky" src="https://img.shields.io/badge/dynamic/json?url=https%3A%2F%2Fpublic.api.bsky.app%2Fxrpc%2Fapp.bsky.actor.getProfile%2F%3Factor%3Dbugsplatco.bsky.social&query=%24.followersCount&style=social&logo=bluesky&label=Follow%20%40bugsplatco.bsky.social"></a>
    <a href="https://discord.gg/bugsplat"><img alt="Join BugSplat on Discord" src="https://img.shields.io/discord/664965194799251487?label=Join%20Discord&logo=Discord&style=social"></a>
</div>

<br/>

## Introduction 👋

This repository contains sample applications demonstrating how to integrate BugSplat crash reporting into Windows C++ and .NET applications.

C++ samples, using `BugSplat.h`:

- **MyConsoleCrasher** - A console application demonstrating BugSplat integration with various crash types
- **MyCrasher** - An ATL/MFC Windows application sample
- **MyWinUI3Crasher** - A WinUI 3 application sample (requires WER configuration to work properly)

.NET samples, using `BugSplatDotNet.dll` (see [.NET Samples](#net-samples-)):

- **MyDotNetCrasher** - A .NET 10 console application with crash, error, and user feedback modes
- **MyDotNetWinUI3Crasher** - A .NET 10 WinUI 3 application sample
- **MyDotNetFrameworkWpfCrasher** - A .NET Framework 4.7.2 WPF application sample
- **MyDotNetFrameworkHostCrasher** - A native C++ application that hosts the .NET Framework runtime and crashes in C# code
- **MyDotNetHostCrasher** - A native C++ application that hosts the .NET 10 runtime and crashes in C# code
- **MyDotNetCrasherNative** - The native DLL the .NET samples call to produce mixed-mode C#/C++ crashes

The samples build against the BugSplat for Windows SDK (9.3.0) in the `BugSplat` folder:

```
BugSplat/
  inc/                      BugSplat.h (C++ API), BugSplatC.h (C API), BugSplatVersion.h
  <platform>/<config>/      platform: x64, ARM64, Win32; config: Release, Debug
    bin/                    runtime files to ship next to your .exe: BugSplatMonitor.exe,
                            BugSplatReporter.exe, BugSplatWer.dll, BugSplat.dll, their PDBs,
                            and the optional BugSplatTheme/ folder for the crash dialog
    lib/md/BugSplat.lib     static library, /MD (dynamic CRT)
    lib/mt/BugSplat.lib     static library, /MT (static CRT)
    lib/dll/BugSplat.lib    import library for bin/BugSplat.dll
  dotnet/<config>/<tfm>/    BugSplatDotNet.dll for net10.0 and net472, with its PDB and XML docs
```

Each sample follows similar integration patterns. Detailed instructions are provided below for `MyConsoleCrasher`, and the similar principles apply to the other samples. Note that `MyWinUI3Crasher` requires Windows Error Reporting (WER) to be configured via registry settings as described in the Integration section.


## Sample Applications 🧑‍🏫

The following steps demonstrate how to get up and running with the `MyConsoleCrasher` sample application.

1. Open `MyConsoleCrasher.sln` with Visual Studio 2022 or later, with the **Desktop development with C++** workload. The samples use the MSVC `v143` build tools, which Visual Studio 2022 includes; in Visual Studio 2026, add the **MSVC v143** component in the Visual Studio Installer
2. Define values for `BUGSPLAT_DATABASE`, `APPLICATION_NAME`, and `APPLICATION_VERSION` in `Samples\MyConsoleCrasher\MyConsoleCrasher.h`
3. Create a Client ID and Client Secret pair for your BugSplat database on the [Integrations](https://app.bugsplat.com/v2/database/integrations#oauth) page
4. Create a file `Samples\MyConsoleCrasher\Scripts\env.ps1` and populate it with the following (being sure to substitute your `your-client-id` and `your-client-secret` values from the previous step):

```powershell
$BUGSPLAT_CLIENT_ID = "your-client-id"
$BUGSPLAT_CLIENT_SECRET = "your-client-secret"
```

5. Set the command-line arguments for the project to `/MemoryException`, or one of the other supported arguments from the sample's source code, to test various crashes. To set the command-line arguments, right-click the `MyConsoleCrasher` project and select **Properties > Debugging > Command Arguments**.

<img width="1536" height="1059" alt="Visual Studio Project Properties" src="https://github.com/user-attachments/assets/11fee98f-22da-4e27-8ad4-2dece5b19d97" />

6. Rebuild the project. A post-build step uploads its symbols with the [BugSplat CLI](https://github.com/BugSplat-Git/bugsplat-cli), `Tools\bugsplat.exe`, which `Tools\Get-BugSplatCli.ps1` downloads on the first build; to build without uploading, pass `/p:PostBuildEventUseInBuild=false`. Run the sample outside of the Visual Studio debugger (Ctrl+F5). This is important since the debugger interferes with the BugSplat library's exception handling. You should see a dialog such as that shown below:

<img alt="BugSplat Crash Dialog" src="https://raw.githubusercontent.com/BugSplat-Git/bugsplat-docs/master/.gitbook/assets/windows-crash-dialog-light.png" />

7. Enter some descriptive text to help you identify the crash you are about to upload. Click the `Send report` button, and voilà! The report will be sent! In the BugSplat web app, look for the crash report with the description you entered.

8. Navigate to the BugSplat [Dashboard](https://app.bugsplat.com/v2/dashboard) and click the link in the ID column to view details about your crash, including the full symbolicated stack trace and various crash metadata.

Finally, experiment with other features of the library by examining the `MyConsoleCrasher` source code and supplying different command-line arguments.

## .NET Samples 🟣

The .NET samples reference `BugSplatDotNet.dll` from `BugSplat\dotnet\` and copy the native runtime (`BugSplat.dll`, `BugSplatMonitor.exe`, `BugSplatReporter.exe` and `BugSplatWer.dll`) from `BugSplat\x64\` next to the app. Each sample has its own solution and README with setup and run instructions:

| Sample | Solution | Runtime |
| --- | --- | --- |
| [MyDotNetCrasher](Samples/MyDotNetCrasher) | `MyDotNetCrasher.sln` | .NET 10 console |
| [MyDotNetWinUI3Crasher](Samples/MyDotNetWinUI3Crasher) | `MyDotNetWinUI3Crasher.sln` | .NET 10 WinUI 3 |
| [MyDotNetFrameworkWpfCrasher](Samples/MyDotNetFrameworkWpfCrasher) | `MyDotNetFrameworkWpfCrasher.sln` | .NET Framework 4.7.2 WPF |
| [MyDotNetFrameworkHostCrasher](Samples/MyDotNetFrameworkHostCrasher) | `MyDotNetFrameworkHostCrasher.sln` | Native C++ hosting .NET Framework 4.7.2 |
| [MyDotNetHostCrasher](Samples/MyDotNetHostCrasher) | `MyDotNetHostCrasher.sln` | Native C++ hosting .NET 10 |

As with the C++ samples, set your database in the sample's source, add your Client ID and Client Secret to the sample's `Scripts\env.ps1` so that the build uploads symbols, and run outside the debugger.

The mixed-mode modes in `MyDotNetCrasher`, `MyDotNetWinUI3Crasher` and `MyDotNetFrameworkWpfCrasher` call into [MyDotNetCrasherNative](Samples/MyDotNetCrasherNative), which is built by the same solutions.

If your application is a native C++ program that loads .NET, use the two host samples instead: they integrate the C++ SDK (`BugSplat.h`) in the host and call `SetCrashType(8)` so BugSplat names the managed frames. On .NET 10, access violations in managed code fail fast and are reported only when `BugSplatWer.dll` is registered (see [Registry Configuration](#registry-configuration)).

## Integration 🏗️

This section explains how to modify your Microsoft Visual C++ application to upload crashes with full debug information to the BugSplat web application. Before getting started, please download the BugSplat SDK for Windows by clicking [here](https://docs.bugsplat.com/integrations/desktop/windows).

### Getting Started

> [!WARNING]
> For WinUI 3 applications (like `MyWinUI3Crasher`), BugSplat must be registered as a WER RuntimeExceptionModule. This process is demonstrated in our `MyWinUI3Crasher` sample project. The WER registry configuration is required for WinUI 3 applications to properly capture crashes. See the [Registry Configuration](#registry-configuration) section below for details.

Add BugSplat to your application using the following steps:

1. **Link with `BugSplat.lib`** by adding an entry to `Linker > Input > Additional Dependencies`. Pick one flavor from `lib\`: `md` if your app builds with `/MD`, `mt` if it builds with `/MT`, or `dll` to load `BugSplat.dll`, whose C API (`BugSplatC.h`) works with either CRT.

2. **Add redistributable files** from `bin\` to your application's installer:
   - `BugSplatMonitor.exe`
   - `BugSplatReporter.exe`, which shows the crash dialog
   - `BugSplatWer.dll`
   - `BugSplat.dll`, if you linked `lib\dll\BugSplat.lib`
   - the `BugSplatTheme` folder, if you [customize the crash dialog](https://docs.bugsplat.com/education/how-tos/customize-the-crash-dialog)

3. **Ensure your installer runs with Administrator privileges** and creates a `RuntimeExceptionHelperModules` registry key with a name containing the full path to `BugSplatWer.dll`. For more information about configuring WER see [this doc](https://learn.microsoft.com/en-us/windows/win32/wer/wer-settings).

4. **Include `BugSplat.h`** in your application's source.

5. **Create an instance of `BugSplat`** following the example in MyConsoleCrasher. The BugSplat constructor requires three parameters: `database`, `application`, and `version`. A new BugSplat database can be created on the Database page. Choose values for application name and version to match your product release. These same values are typically used when uploading symbol files for your application. To learn more about symbol uploads, please see our [docs](https://docs.bugsplat.com/guides/working-with-symbol-files/upload-symbols-with-symbol-upload).

```cpp
#include "BugSplat.h"

BugSplat g_BugSplat(BUGSPLAT_DATABASE, APPLICATION_NAME, APPLICATION_VERSION);
```

6. **Modify your build settings** so that symbol files are created for release builds. Set `C/C++ > General > Debug Information Format` to `Program Database /Zi`. Be sure to also set `Linker > Debugging > Generate Debug Info` to `Yes (/DEBUG)`.

7. **Configure a Post-Build step** to upload your application's symbol files. Your script should authenticate using OAuth Client Credentials. You can create credentials on the Integrations page under the OAuth tab.

```
bugsplat.exe symbols upload -b your-database -a your-app -v your-version --client-id your-client-id --client-secret your-client-secret -d "$(OutputDir)\" -f "*.{pdb,exe,dll}"
```

To get complete symbolicated call stacks and variable names for each crash, you should upload all `**.exe**`, `**.dll**`, and `**.pdb**` files for your product every time you build a release version of your application for distribution or internal testing.

### Registry Configuration

> [!WARNING]
> The registry configuration below is required for WinUI 3 applications (like `MyWinUI3Crasher`) to properly capture crashes. It's also recommended for other application types to ensure all crash types are captured.

To enable BugSplat to register for WER callbacks, register the `BugSplatWer.dll` module as shown below. This registry entry should be a `DWORD` whose name is the path to the `BugSplatWer.dll` file installed in the same location as your executable. The value should be `0`.

Create the WER registry key at the following location:

```
Computer\HKEY_LOCAL_MACHINE\SOFTWARE\Microsoft\Windows\Windows Error Reporting\RuntimeExceptionHelperModules
```

Here is that value shown highlighted in the registry editor for one of our sample applications:

<img width="1530" height="662" alt="BugSplat WER Registry Settings" src="https://github.com/user-attachments/assets/9ea6f3e7-7244-49f1-a524-c92c5fd33152" />


By default, WER will stop creating crash dumps after it has seen a few of the same type. To disable this, create the following registry key:

```
Computer\HKEY_LOCAL_MACHINE\SOFTWARE\Microsoft\Windows\Windows Error Reporting\LocalDumps\{Application Name}
```

Add the following values under the new key you created:

| Registry Key Setting | Description | Value |
|---------------------|-------------|-------|
| DumpType | Sets the type of dump to create. | 0 |
| DumpCount | Sets the maximum number of dumps. | 0 |

Here's an example of this shown in the registry editor:

<img width="1532" height="246" alt="LocalDumps Registry Configuration" src="https://github.com/user-attachments/assets/dac8ec1e-3b17-486a-9e41-93d49bee15f7" />


For additional information, see [Windows Error Reporting Settings](https://learn.microsoft.com/en-us/windows/win32/wer/wer-settings)

### Verification

Test your application by forcing a crash.

```cpp
*(volatile int *)0 = 0;
```

Verify that the BugSplat dialog appears, and that crashes are posted to your BugSplat account. Ensure that symbol names in the call stack are resolved correctly. If they aren't, double-check that the correct version of symbol files and all executables for your application have been uploaded to BugSplat.

If everything is configured correctly, you should see a crash report that resembles this one in your BugSplat database.

<img width="1536" height="859" alt="BugSplat Crash Page" src="https://github.com/user-attachments/assets/5d2f95de-1454-4e62-ac16-05c932da3491" />

### Crash Dialog

Instructions for modifying the default crash dialog can be found on the [Windows Dialog Box page](https://docs.bugsplat.com/integrations/desktop/windows).

## Additional Resources 📚

- [Address Sanitizer Reports](https://docs.bugsplat.com/getting-started/posting-a-test-crash/myconsolecrasher-c-plus-plus/address-sanitizer-reports)
- [BugSplat for Windows API Documentation](https://docs.bugsplat.com/integrations/desktop/windows/bugsplat-for-windows-api-documentation)
- [BugSplat for Windows Upgrade Guide](https://docs.bugsplat.com/integrations/desktop/windows/bugsplat-for-windows-upgrade-guide)
- [BugSplat for Windows Dependencies](https://docs.bugsplat.com/integrations/desktop/windows/dependencies)

## Updating the Samples 🔄

This repository is the contents of the `BugSplat.zip` and `BugSplatDotNet.zip` assets from a [bugsplat-windows release](https://github.com/BugSplat-Git/bugsplat-windows/releases). To update it to a new release:

1. Download both zips from the release
2. Extract `BugSplatDotNet.zip` over the repository, then `BugSplat.zip`. Both zips contain the x64 runtime, signed separately, so extracting `BugSplat.zip` last keeps those binaries the same as the C++ SDK's
3. Delete `Samples/MyWinUI3Crasher/MyWinUI3Crasher/Scripts/Prepare.ps1` if the zip includes it. It is a release build script, and [bugsplat-windows#264](https://github.com/BugSplat-Git/bugsplat-windows/pull/264) removes it from the zip
4. Update the version in this README, then commit everything except the exes in `Tools`, which `.gitignore` excludes

## License 🪪

See [LICENSE](LICENSE) file for details.

