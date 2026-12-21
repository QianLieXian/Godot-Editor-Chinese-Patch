[CmdletBinding()]
param([Parameter(Position=0)][string]$Project, [switch]$PickProject, [switch]$VerifyOnly)
Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'
function Get-Sha([string]$Name) {
    $digest=[Security.Cryptography.SHA256]::Create()
    try {
        $stream=[IO.File]::OpenRead($Name)
        try { return [BitConverter]::ToString($digest.ComputeHash($stream)).Replace('-','').ToLowerInvariant() }
        finally { $stream.Dispose() }
    } finally { $digest.Dispose() }
}
function Write-Utf8([string]$Path,[string]$Value) { [IO.File]::WriteAllText($Path,$Value,[Text.UTF8Encoding]::new($false)) }
function Set-LocalSettings([string]$Portable) {
    $policy=[ordered]@{
        'interface/editor/localization/editor_language'='"zh_Hans"'
        'interface/editor/localization/localize_settings'='true'
        'interface/inspector/default_property_name_style'='2'
    }
    $marker=Join-Path $Portable '_sc_'
    $preset="[presets]`n"
    foreach ($key in $policy.Keys) { $preset+="$key = $($policy[$key])`n" }
    if (!(Test-Path -LiteralPath $marker)) { Write-Utf8 $marker $preset }
    $config=Join-Path (Join-Path $Portable 'editor_data') 'editor_settings-4.8.tres'
    if (!(Test-Path -LiteralPath $config -PathType Leaf)) { return }
    $original=[IO.File]::ReadAllText($config)
    if ($original -notmatch '(?m)^\[resource\][ \t]*\r?$') { throw '无法识别汉化副本的编辑器设置，未改动配置。' }
    $updated=$original
    foreach ($key in $policy.Keys) {
        $line="$key = $($policy[$key])"
        $pattern='(?m)^'+[regex]::Escape($key)+'[ \t]*=[^\r\n]*'
        if ([regex]::IsMatch($updated,$pattern)) { $updated=[regex]::Replace($updated,$pattern,$line) }
        else { $updated=$updated.TrimEnd()+"`n$line`n" }
    }
    if ($updated -cne $original) {
        $temp=$config+'.'+[guid]::NewGuid().ToString('N')+'.tmp'
        try { Write-Utf8 $temp $updated; [IO.File]::Replace($temp,$config,$temp+".bak"); Remove-Item -LiteralPath ($temp+".bak") -Force }
        finally { if (Test-Path -LiteralPath $temp) { Remove-Item -LiteralPath $temp -Force } }
    }
}
try {
    $root=Split-Path -Parent $PSScriptRoot
    $data=Join-Path $PSScriptRoot 'data'
    $manifest=Get-Content -LiteralPath (Join-Path $data 'manifest.json') -Raw -Encoding UTF8 | ConvertFrom-Json
    $source=$null
    $files=@(Get-ChildItem -LiteralPath $root -Filter '*.exe' -File |
        Where-Object { $_.Length -eq [long]$manifest.inputSize } |
        Sort-Object @{ Expression={ $_.Name -ne 'Godot_v4.8-stable_win64.exe' } }, Name)
    foreach ($f in $files) { if ((Get-Sha $f.FullName) -eq $manifest.inputSha256) { $source=$f; break } }
    if ($null -eq $source) { throw '未找到官方 Godot 4.8-stable Windows x64 标准版。请把 BAT 和 Godot-ZH 文件夹放在原版 EXE 旁；其他版本、.NET、ARM64 不适用。' }
    if ((Get-Sha (Join-Path $data 'overlay.json')) -ne $manifest.patchDigest) { throw '翻译文件不完整。请重新解压。' }
    if ((Get-Sha (Join-Path $data 'inspector.json')) -ne $manifest.inspectorDigest) { throw '检视器补译词表校验失败。请完整解压新版补丁，不要混用旧文件。' }
    foreach ($scriptFile in 'Overlay.gd','InspectorZh.gd','ClassHeaderZh.gd') {
        if (!(Test-Path -LiteralPath (Join-Path $PSScriptRoot $scriptFile) -PathType Leaf)) {
            throw ('缺少补丁文件：'+$scriptFile+'。请完整解压新版补丁。')
        }
    }
    if ($PickProject -and !$Project) {
        Add-Type -AssemblyName System.Windows.Forms
        $dialog=[Windows.Forms.OpenFileDialog]::new()
        try {
            $dialog.Title='选中要以补全汉化打开的 project.godot'
            $dialog.Filter='Godot 项目 (project.godot)|project.godot'
            $dialog.CheckFileExists=$true
            if ($dialog.ShowDialog() -ne [Windows.Forms.DialogResult]::OK) { exit 0 }
            $Project=$dialog.FileName
        } finally { $dialog.Dispose() }
    }
    $mode=@('--project-manager')
    $work=$root
    if ($Project) {
        $p=(Resolve-Path -LiteralPath $Project).ProviderPath
        if (Test-Path -LiteralPath $p -PathType Container) { $p=Join-Path $p 'project.godot' }
        if ((Split-Path -Leaf $p) -ine 'project.godot' -or !(Test-Path -LiteralPath $p -PathType Leaf)) { throw '请拖入项目目录或 project.godot。' }
        $work=Split-Path -Parent $p
        # Forward slashes avoid escaping the closing Windows quote for paths at a drive root.
        $mode=@('--editor','--path', ('"' + $work.Replace('\','/') + '"'))
    }
    $portable=Join-Path $PSScriptRoot 'Godot-4.8-zh-Hans'
    [void][IO.Directory]::CreateDirectory($portable)
    $exe=Join-Path $portable 'Godot_v4.8-stable_win64.exe'
    if (!(Test-Path -LiteralPath $exe -PathType Leaf)) {
        $tmp=Join-Path $portable ('copy-'+[guid]::NewGuid().ToString('N')+'.tmp')
        try {
            Copy-Item -LiteralPath $source.FullName -Destination $tmp
            if ((Get-Sha $tmp) -ne $manifest.inputSha256) { throw '隔离副本校验失败，未启动。' }
            Move-Item -LiteralPath $tmp -Destination $exe
        } finally { if (Test-Path -LiteralPath $tmp) { Remove-Item -LiteralPath $tmp -Force } }
    } elseif ((Get-Sha $exe) -ne $manifest.inputSha256) {
        throw '隔离副本与官方原版哈希不同。请移走 Godot-ZH 内的副本 EXE，保留原版，再重试。'
    }
    # No changes to AppData/Godot. The marker keeps editor settings in this private copy.
    Set-LocalSettings $portable
    if ($VerifyOnly) { Write-Host '校验通过：原版与隔离副本字节完全相同。'; exit 0 }
    $loader=Join-Path $PSScriptRoot 'Overlay.gd'
    $argsAll=@($mode)+@('--language','zh_Hans','--script', ('"' + $loader.Replace('\','/') + '"'))
    Start-Process -FilePath $exe -ArgumentList $argsAll -WorkingDirectory $work
} catch {
    Write-Host ('未能启动汉化：'+$_.Exception.Message) -ForegroundColor Red
    exit 1
}
