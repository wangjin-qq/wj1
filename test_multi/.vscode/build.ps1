param([Parameter(Mandatory=$true)][string]$Src)

# Toolchain and temp dir are on D drive
$env:TEMP = 'D:\msys64\tmp'
$env:TMP  = 'D:\msys64\tmp'
$env:Path = 'D:\msys64\ucrt64\bin;' + $env:Path

$gcc = 'D:\msys64\ucrt64\bin\gcc.exe'
$gpp = 'D:\msys64\ucrt64\bin\g++.exe'

$srcDir   = Split-Path -Parent $Src
$ext      = [System.IO.Path]::GetExtension($Src)
$baseName = [System.IO.Path]::GetFileNameWithoutExtension($Src)
$exeName  = $baseName + '.exe'
$isC      = $ext -ieq '.c'
$compiler = if ($isC) { $gcc } else { $gpp }

# Collect all sources of the same language living in the same folder.
# One file  -> single-file build (fast, keeps relative-name trick for CJK names).
# More than one -> multi-file build in an ASCII temp folder (avoids any CJK name issue).
$others = @(Get-ChildItem -LiteralPath $srcDir -File -ErrorAction SilentlyContinue |
            Where-Object { $_.Extension -ieq $ext -and $_.Name -notlike '_tmpbuild_*' })
$multi = $others.Count -gt 1

if (-not $multi) {
    Push-Location -LiteralPath $srcDir

    # MinGW cannot handle CJK file names: copy to an ASCII temp name, build, rename back
    $tmpName = $null
    if ($baseName -match '[^\x00-\x7F]') {
        $tmpName = '_tmpbuild_' + [guid]::NewGuid().ToString('N').Substring(0,8) + $ext
        Copy-Item -LiteralPath ($baseName + $ext) -Destination $tmpName -Force
        $compileSrc = $tmpName
        $linkOut    = [System.IO.Path]::GetFileNameWithoutExtension($tmpName) + '.exe'
    } else {
        $compileSrc = $baseName + $ext
        $linkOut    = $exeName
    }

    & $compiler $compileSrc -g -O0 -Wall -static -o $linkOut
    $rc = $LASTEXITCODE

    if ($rc -eq 0 -and $tmpName) {
        if (Test-Path -LiteralPath $exeName) { Remove-Item -LiteralPath $exeName -Force }
        Move-Item -LiteralPath $linkOut -Destination $exeName -Force
    }
    if ($tmpName) { Remove-Item -LiteralPath $tmpName -Force -ErrorAction SilentlyContinue }

    Pop-Location

    if ($rc -eq 0) { Write-Host "[build] OK -> $exeName" } else { Write-Host "[build] FAILED (exit $rc)" }
    exit $rc
}

# ---------- multi-file build ----------
$work = Join-Path $env:TEMP ('mk_' + [guid]::NewGuid().ToString('N').Substring(0,8))
New-Item -ItemType Directory -Path $work -Force | Out-Null

$argsList = @()
$i = 0
foreach ($f in $others) {
    $i++
    $newName = 'src' + $i + $ext
    Copy-Item -LiteralPath $f.FullName -Destination (Join-Path $work $newName) -Force
    $argsList += $newName
}

# copy headers as-is so that #include "...h" still resolves
Get-ChildItem -LiteralPath $srcDir -File -ErrorAction SilentlyContinue |
    Where-Object { $_.Extension -ieq '.h' } |
    ForEach-Object { Copy-Item -LiteralPath $_.FullName -Destination (Join-Path $work $_.Name) -Force }

Write-Host ('[build] multi-file (' + $others.Count + ' sources): ' + ($others.Name -join ', '))

Push-Location -LiteralPath $work
& $compiler @argsList -g -O0 -Wall -static -o 'out.exe'
$rc = $LASTEXITCODE
Pop-Location

if ($rc -eq 0) {
    $target = Join-Path $srcDir $exeName
    if (Test-Path -LiteralPath $target) { Remove-Item -LiteralPath $target -Force }
    Move-Item -LiteralPath (Join-Path $work 'out.exe') -Destination $target -Force
}

Remove-Item -LiteralPath $work -Recurse -Force -ErrorAction SilentlyContinue

if ($rc -eq 0) { Write-Host "[build] OK -> $exeName (multi-file)" } else { Write-Host "[build] FAILED (exit $rc)" }
exit $rc
