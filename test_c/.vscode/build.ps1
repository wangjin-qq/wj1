param([Parameter(Mandatory=$true)][string]$Src)

# 工具链在 D 盘，临时目录也强制指向 D 盘
$env:TEMP = 'D:\msys64\tmp'
$env:TMP  = 'D:\msys64\tmp'
$env:Path = 'D:\msys64\ucrt64\bin;' + $env:Path

$gcc = 'D:\msys64\ucrt64\bin\gcc.exe'
$gpp = 'D:\msys64\ucrt64\bin\g++.exe'

$srcDir   = Split-Path -Parent $Src
$ext      = [System.IO.Path]::GetExtension($Src)
$baseName = [System.IO.Path]::GetFileNameWithoutExtension($Src)
$exeName  = $baseName + '.exe'

Push-Location -LiteralPath $srcDir

# MinGW 工具链处理不了中文文件名，先复制成 ASCII 临时名再编译，最后改回中文名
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

if ($ext -ieq '.c') {
    & $gcc $compileSrc -g -O0 -Wall -static -o $linkOut
} else {
    & $gpp $compileSrc -g -O0 -Wall -static -o $linkOut
}
$rc = $LASTEXITCODE

if ($rc -eq 0 -and $tmpName) {
    if (Test-Path -LiteralPath $exeName) { Remove-Item -LiteralPath $exeName -Force }
    Move-Item -LiteralPath $linkOut -Destination $exeName -Force
}
if ($tmpName) { Remove-Item -LiteralPath $tmpName -Force -ErrorAction SilentlyContinue }

Pop-Location

if ($rc -eq 0) { Write-Host "[build] OK -> $exeName" } else { Write-Host "[build] FAILED (exit $rc)" }
exit $rc
