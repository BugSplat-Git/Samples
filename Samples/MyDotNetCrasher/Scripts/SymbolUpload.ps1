param(
    [string] $projectDir,
    [string] $outDir
)

if (!$projectDir)
{
    Write-Host "Please provide a value for command line argument -projectDir"
    Exit 1
}

if (!$outDir)
{
    Write-Host "Please provide a value for command line argument -outDir"
    Exit 1
}

try
{
    . $projectDir\Scripts\env.ps1
}
catch
{
    $BUGSPLAT_CLIENT_ID = $Env:BUGSPLAT_CLIENT_ID
    $BUGSPLAT_CLIENT_SECRET = $Env:BUGSPLAT_CLIENT_SECRET
}

if (!$BUGSPLAT_CLIENT_ID)
{
    Write-Host 'Please add "$BUGSPLAT_CLIENT_ID={id}" to .\Scripts\env.ps1 or add BUGSPLAT_CLIENT_ID as an env variable'

    Exit 1
}

if (!$BUGSPLAT_CLIENT_SECRET)
{
    Write-Host 'Please add "$BUGSPLAT_CLIENT_SECRET={secret}" to .\Scripts\env.ps1  or add BUGSPLAT_CLIENT_SECRET as an env variable'

    Exit 1
}

$programPath = $projectDir + "Program.cs"
$programSource = Get-Content -Raw $programPath

# Only an uncommented line counts; Prepare.ps1 comments it out in the SDK download
if ($programSource -notmatch '(?m)^[ \t]*const string Database = "(.*)";')
{
    Write-Host "Please set 'const string Database = `"{your BugSplat database}`";' in ..\Program.cs"
    Exit 1
}
$database = $matches[1]

if ($programSource -notmatch 'const string Application = "(.*)";')
{
    Write-Host "Please set 'const string Application = `"{your application name}`";' in ..\Program.cs"
    Exit 1
}
$appName = $matches[1]

if ($programSource -notmatch 'const string Version = "(.*)";')
{
    Write-Host "Please set 'const string Version = `"{your application version}`";' in ..\Program.cs"
    Exit 1
}
$appVersion = $matches[1]

$bugsplatPath = $projectDir + "..\..\Tools\bugsplat.exe"
# bugsplat.exe reads the Client ID and Client Secret from the environment, which keeps the secret off its command line
$Env:BUGSPLAT_CLIENT_ID = $BUGSPLAT_CLIENT_ID
$Env:BUGSPLAT_CLIENT_SECRET = $BUGSPLAT_CLIENT_SECRET
# A trailing backslash would escape the closing quote around -d
$outDir = $outDir.TrimEnd('\')
Write-Host "Running bugsplat.exe symbols upload -b $database -a `"$appName`" -v `"$appVersion`" -d `"$outDir`" -f `"*.{pdb,exe,dll}`""
# Run it directly (not Start-Process) so a failed upload fails the build
& $bugsplatPath symbols upload -b $database -a $appName -v $appVersion -d $outDir -f "*.{pdb,exe,dll}"
Exit $LASTEXITCODE

