param(
    [Parameter(Mandatory = $true)] [string] $Godot
)

$ErrorActionPreference = 'Stop'
$projectRoot = Split-Path -Parent $PSScriptRoot
$clientRoot = Join-Path $projectRoot 'client'
$buildRoot = Join-Path $projectRoot 'builds'
New-Item -ItemType Directory -Path $buildRoot -Force | Out-Null
$tag = [Guid]::NewGuid().ToString('N')
$staging = Join-Path $buildRoot ('.web-staging-' + $tag)
$zipTemp = Join-Path $buildRoot ('Altaris_Web-' + $tag + '.zip')
New-Item -ItemType Directory -Path $staging | Out-Null

& $Godot --headless --path $clientRoot --editor --import --quit
if ($LASTEXITCODE -ne 0) { throw 'A importação do Godot falhou.' }
& $Godot --headless --path $clientRoot --export-release Web (Join-Path $staging 'index.html')
if ($LASTEXITCODE -ne 0) { throw "Exportação falhou. A pasta de preparação foi preservada: $staging" }
foreach ($required in @('index.html', 'index.js', 'index.wasm', 'index.pck', 'index.manifest.json', 'index.service.worker.js')) {
    $file = Join-Path $staging $required
    if (-not (Test-Path -LiteralPath $file -PathType Leaf) -or (Get-Item -LiteralPath $file).Length -eq 0) {
        throw "Arquivo de exportação ausente ou vazio: $required"
    }
}
$htmlPath = Join-Path $staging 'index.html'
$html = [System.IO.File]::ReadAllText($htmlPath)
if (-not $html.Contains('width=device-width, user-scalable=no, initial-scale=1.0')) { throw 'Viewport padrão do template não encontrado; revise a configuração da área segura.' }
$html = $html.Replace('<html lang="en">', '<html lang="pt-BR">').Replace('width=device-width, user-scalable=no, initial-scale=1.0', 'width=device-width, user-scalable=no, initial-scale=1.0, viewport-fit=contain')
[System.IO.File]::WriteAllText($htmlPath, $html, (New-Object System.Text.UTF8Encoding($false)))
$workerPath = Join-Path $staging 'index.service.worker.js'
$worker = [System.IO.File]::ReadAllText($workerPath)
$lookup = 'let cached = await cache.match(event.request);'
if (-not $worker.Contains($lookup)) { throw 'Implementação do service worker mudou; revise o fallback offline antes de publicar.' }
$worker = $worker.Replace($lookup, "let cached = await cache.match(event.request);`n`t`t`t`tif (!cached && isNavigate && new URL(event.request.url).pathname.endsWith('/')) cached = await cache.match(CACHED_FILES[0]);")
[System.IO.File]::WriteAllText($workerPath, $worker, (New-Object System.Text.UTF8Encoding($false)))
$manifestPath = Join-Path $staging 'index.manifest.json'
$manifest = Get-Content -LiteralPath $manifestPath -Raw -Encoding UTF8 | ConvertFrom-Json
$manifest | Add-Member -NotePropertyName short_name -NotePropertyValue 'Altaris' -Force
$manifest | Add-Member -NotePropertyName theme_color -NotePropertyValue '#1A1430' -Force
$json = $manifest | ConvertTo-Json -Depth 10
[System.IO.File]::WriteAllText($manifestPath, $json, (New-Object System.Text.UTF8Encoding($false)))
Copy-Item -LiteralPath (Join-Path $projectRoot 'web/hostinger.htaccess') -Destination (Join-Path $staging '.htaccess')
$files = @(Get-ChildItem -LiteralPath $staging -File -Force | ForEach-Object { $_.FullName })
Compress-Archive -LiteralPath $files -DestinationPath $zipTemp

$finalWeb = Join-Path $buildRoot 'web'
$finalZip = Join-Path $buildRoot 'Altaris_Web.zip'
if (Test-Path -LiteralPath $finalWeb) { Move-Item -LiteralPath $finalWeb -Destination (Join-Path $buildRoot ('web-anterior-' + $tag)) }
if (Test-Path -LiteralPath $finalZip) { Move-Item -LiteralPath $finalZip -Destination (Join-Path $buildRoot ('Altaris_Web-anterior-' + $tag + '.zip')) }
Move-Item -LiteralPath $staging -Destination $finalWeb
Move-Item -LiteralPath $zipTemp -Destination $finalZip
Write-Output "Exportação: $finalWeb"
Write-Output "ZIP: $finalZip"
