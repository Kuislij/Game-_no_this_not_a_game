param(
    [string]$Glb,
    [string]$Clip,
    [string]$Godot = $env:GODOT_EXE,
    [switch]$CheckOnly
)

$ErrorActionPreference = 'Stop'
$project = Split-Path -Parent $PSScriptRoot
$workspace = Split-Path -Parent $project
if ([string]::IsNullOrWhiteSpace($Glb)) {
    $Glb = Read-Host 'Введите имя .glb рядом с лаунчером или перетащите файл сюда'
}
$Glb = $Glb.Trim().Trim('"')
if ([string]::IsNullOrWhiteSpace($Glb)) { return }
if (-not [IO.Path]::HasExtension($Glb)) { $Glb += '.glb' }
if ([IO.Path]::GetExtension($Glb) -ine '.glb') {
    throw 'Укажите файл с расширением .glb.'
}

$candidates = @($Glb)
if (-not [IO.Path]::IsPathRooted($Glb)) {
    $candidates = @((Join-Path $workspace $Glb), $Glb)
}
$source = $candidates | Where-Object { Test-Path -LiteralPath $_ -PathType Leaf } | Select-Object -First 1
if (-not $source) { throw "Файл не найден: $Glb. Укажите полный путь или положите его рядом с лаунчером." }
$source = (Resolve-Path -LiteralPath $source).ProviderPath

if (-not $Godot) {
    $portable = Join-Path $env:USERPROFILE '.codex\worktrees\murshrut-cat-gait\tools\Godot-4.7.2\Godot_v4.7.2-stable_win64.exe'
    if (Test-Path -LiteralPath $portable -PathType Leaf) {
        $Godot = $portable
    } else {
        $command = Get-Command -Name godot.exe,godot4.exe -CommandType Application -ErrorAction SilentlyContinue | Select-Object -First 1
        if ($command) { $Godot = $command.Source }
    }
}
if (-not $Godot -or -not (Test-Path -LiteralPath $Godot -PathType Leaf)) {
    throw 'Godot не найден. Укажите путь к Godot 4.7.2 через -Godot или переменную GODOT_EXE.'
}
$Godot = (Resolve-Path -LiteralPath $Godot).ProviderPath
$console = Join-Path (Split-Path -Parent $Godot) ([IO.Path]::GetFileNameWithoutExtension($Godot) + '_console.exe')
if (-not (Test-Path -LiteralPath $console -PathType Leaf)) { $console = $Godot }

$cache = Join-Path $project '.godot\editor\filesystem_cache10'
if (-not (Test-Path -LiteralPath $cache -PathType Leaf)) {
    Write-Host 'Godot импортирует ресурсы игры при первом запуске.'
    & $console --headless --path $project --import
    if ($LASTEXITCODE -ne 0) { throw 'Godot не завершил первый импорт ресурсов игры.' }
}

$arguments = @('--', "--cat-animation=$source")
if (-not [string]::IsNullOrWhiteSpace($Clip)) { $arguments += "--cat-clip=$($Clip.Trim())" }

$validationLog = Join-Path ([IO.Path]::GetTempPath()) ('murshrut-cat-' + [guid]::NewGuid() + '.log')
try {
    & $console --headless --path $project --log-file $validationLog --quit-after 2 res://memory/cat/tabby/hero.tscn @arguments
    if ($LASTEXITCODE -ne 0 -or -not (Test-Path -LiteralPath $validationLog -PathType Leaf) -or
        -not (Select-String -LiteralPath $validationLog -SimpleMatch 'Cat animation clips:' -Quiet)) {
        throw 'Godot не смог подключить анимации. Подробности выведены выше.'
    }
} finally {
    if (Test-Path -LiteralPath $validationLog -PathType Leaf) { Remove-Item -LiteralPath $validationLog }
}

if (-not $CheckOnly) {
    & $Godot --path $project @arguments
    if ($LASTEXITCODE -ne 0) { throw "Игра завершилась с кодом $LASTEXITCODE." }
}
