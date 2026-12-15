# Copy only a pre-existing, locally supplied badge to a private release.
[CmdletBinding()]
param([Parameter(Mandatory)][string]$ReleaseFolder)
$ErrorActionPreference = 'Stop'
$root = (Resolve-Path -LiteralPath (Join-Path $PSScriptRoot '../..')).Path
$build = (Resolve-Path -LiteralPath (Join-Path $root 'build')).Path
$release = (Resolve-Path -LiteralPath $ReleaseFolder).Path
if (-not $release.StartsWith($build + [IO.Path]::DirectorySeparatorChar, [StringComparison]::OrdinalIgnoreCase)) {
    throw 'Choose a private release directory inside build'
}
if (-not (Test-Path -LiteralPath (Join-Path $release 'Murshrut.exe') -PathType Leaf)) {
    throw 'Export the Windows game first'
}
$source = Join-Path $build 'private/crest.png'
$external = Join-Path $release 'private'
$target = Join-Path $external 'crest.png'
if (Test-Path -LiteralPath $target) { throw 'Private release was already prepared' }
New-Item -ItemType Directory -Force -Path $external | Out-Null
[IO.File]::Copy($source, $target, $false)
if ((Get-FileHash -LiteralPath $source).Hash -ne (Get-FileHash -LiteralPath $target).Hash) {
    throw 'Badge hash mismatch'
}
[IO.File]::WriteAllText((Join-Path $external 'LOCAL.txt'), 'Эмблема принадлежит ФК «Шахтёр» Донецк. Локальная копия с официального сайта https://shakhtar.com/assets/images/global/logo.svg для личного просмотра. Сборку и содержащие эмблему изображения не публиковать. Разрешение на распространение не получено.')
