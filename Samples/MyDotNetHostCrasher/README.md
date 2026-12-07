# MyDotNetHostCrasher

A native C++ console program that hosts the .NET runtime, calls into C# code, and crashes there.
BugSplat is initialized natively, before the runtime loads, so the report's minidump has managed
frames on top of native ones: the mixed-mode call stack this sample exists to put in front of
BugSplat. It is the reverse of [`MyDotNetCrasher`](../MyDotNetCrasher), where C# code P/Invokes
into native code that crashes.

Two projects make up the sample:

| Project | What it is |
| --- | --- |
| `MyDotNetHostCrasher` (this folder) | x64 C++ console app. Initializes BugSplat from `BugSplat.lib`, loads the .NET 10 runtime through `nethost`/`hostfxr`, and calls `Crashers.Run`. |
| [`MyDotNetHostCrasherManaged`](../MyDotNetHostCrasherManaged) | `net10.0` class library with the entry point and the crash modes. |

## Build

1. Set `BUGSPLAT_DATABASE` in `MyDotNetHostCrasher.h`.
2. Create `Scripts\env.ps1` with the OAuth client id and secret the post build event uses to
   upload symbols (the header comment in `MyDotNetHostCrasher.cpp` shows the two lines).
3. Build `MyDotNetHostCrasher.sln` for x64. The C++ project builds the managed project through a
   project reference and copies its assembly, PDB, `runtimeconfig.json` and `deps.json`, plus
   `nethost.dll`, into the SDK's `bin` folder next to the exe.

Requirements: the `v143` toolset, a .NET 10 SDK (its `Microsoft.NETCore.App.Host.win-x64` pack
under `%ProgramFiles%\dotnet\packs` provides the hosting headers, `nethost.lib` and
`nethost.dll`; pass `/p:NetHostDir=<pack>\runtimes\win-x64\native\` to use another copy), and an
x64 .NET 10 runtime on the machine that runs the sample.

## Run

```
MyDotNetHostCrasher.exe /Throw [/Quiet]
```

Every mode starts in C#. Just before crashing, the managed code writes
`bugsplat-expected-stack.txt` next to the exe, and the host attaches it to the report: it lists
the managed frames, with metadata tokens and source lines, that the symbolicated stack should show.

| Mode | What happens | Captured by |
| --- | --- | --- |
| `/Throw` | Unhandled C# exception in the method the host called. | In-process filter |
| `/DeepThrow` | Unhandled C# exception four managed frames below the entry point. | In-process filter |
| `/Thread` | A managed worker thread throws. | In-process filter |
| `/AccessViolation` | C# writes to an unmapped address. | WER only |
| `/NativeCallback` | C# calls back into a native host function that faults (native → managed → native). | WER only |
| `/NoCrash` | Calls into C# and returns. | — |

The host calls `SetCrashType(8)`, the .NET crash type, so BugSplat resolves the managed frames in
the dump. Without it the report is processed as a native crash and the managed frames stay unnamed.

### Crashes the in-process filter sees

An unhandled managed exception is a Win32 exception (`0xE0434352`) that the runtime lets reach the
process's unhandled exception filter, so BugSplat captures a minidump in-process and the process
exits with code 123. The crashing thread of a `/DeepThrow` dump, before symbolication:

```
KERNELBASE!RaiseException
coreclr!SfiNextWorker / DispatchExSecondPass / DispatchManagedException / IL_Throw
<jitted>  Crashers.DeepD
<jitted>  Crashers.DeepC
<jitted>  Crashers.DeepB
<jitted>  Crashers.DeepA
<jitted>  Crashers.Dispatch
<jitted>  Crashers.Run
MyDotNetHostCrasher!wmain
```

Naming the six managed frames takes the runtime's DAC (`mscordaccore.dll`), and BugSplat does that
from a plain `MiniDumpNormal` dump, which is what the host requests. Pass
`/DumpType:<hex MINIDUMP_TYPE flags>` to try other shapes; the value used is stamped on the report
as the `dumpType` attribute. Shapes that include `MiniDumpWithPrivateReadWriteMemory` or
`MiniDumpWithFullMemory` are written only when the application's full dump flag is enabled in the
BugSplat database; otherwise BugSplatMonitor falls back to `MiniDumpNormal`.

### Crashes that need WER

For an access violation, whether in managed code or in native code called from managed code, the
.NET runtime fails fast: it prints `Fatal error.` and calls `RaiseFailFastException`, which bypasses
every in-process handler. These crashes reach
BugSplat only through `BugSplatWer.dll`, which WER calls when the DLL's full path is listed under
`HKLM\SOFTWARE\Microsoft\Windows\Windows Error Reporting\RuntimeExceptionHelperModules`. From an
elevated prompt:

```
reg add "HKLM\SOFTWARE\Microsoft\Windows\Windows Error Reporting\RuntimeExceptionHelperModules" /v "<path to bin>\BugSplatWer.dll" /t REG_DWORD /d 0 /f
```

Without that entry the sample prints a warning at startup and those two modes end the process
with no report. A stack overflow is reported through WER as well (`MyDotNetCrasher`'s `native-so`
mode exercises it); this sample doesn't have a stack overflow mode.

## How the hosting works

`LoadManagedEntryPoint` in `MyDotNetHostCrasher.cpp` is the standard custom-host sequence:
`get_hostfxr_path` finds the installed x64 runtime, `hostfxr_initialize_for_runtime_config` reads
`MyDotNetHostCrasherManaged.runtimeconfig.json`, `hostfxr_get_runtime_delegate` loads coreclr and
returns `load_assembly_and_get_function_pointer`, which resolves `Crashers.Run`. The BugSplat
global object is constructed before any of that, so its exception filter is in place when the
runtime installs its own. See Microsoft's
[Write a custom .NET host](https://learn.microsoft.com/dotnet/core/tutorials/netcore-hosting) for
the hosting API.
