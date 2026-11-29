# Új kiadás előtt futtasd: minden fájl-link és a lábléc verziószáma frissül,
# így a böngészők (és a telefonra kitett app) biztosan az új fájlokat töltik be.
#   powershell -ExecutionPolicy Bypass -File bump-version.ps1
$path = Join-Path $PSScriptRoot 'index.html'
$html = [IO.File]::ReadAllText($path)
$new = Get-Date -Format 'yyyyMMddHHmm'
$html = [regex]::Replace($html, '\?v=\d+"', "?v=$new`"")
$html = [regex]::Replace($html, '(class="ver"[^>]*>)v\d+', "`${1}v$new")
[IO.File]::WriteAllText($path, $html, (New-Object Text.UTF8Encoding($false)))
Write-Host "Version: $new"
