#requires -Version 7.3
# Regression gate for the framework-view documentation image. With -Build, it first builds the image through
# BuildDocfxImage.ps1 and checks that the build leaves the working tree and temp directory as it found them.
[CmdletBinding()]
param(
    [string] $Image,
    [switch] $Build,
    [string] $Platform = 'linux/amd64,linux/arm64',
    [switch] $SkipLayout
)
$ErrorActionPreference = 'Stop'
$PSNativeCommandUseErrorActionPreference = $true

$builder = 'codebeltnet/docfx:2'
$views = 'net-11.0', 'net-10.0', 'netstandard-2.0'
$failures = [Collections.Generic.List[string]]::new()
function Assert-That([bool] $Condition, [string] $Message) {
    if ($Condition) { Write-Host "  ok   $Message" } else { Write-Host "  FAIL $Message"; $failures.Add($Message) }
}

$repoRoot = Split-Path -Parent $PSScriptRoot
$work = [IO.Directory]::CreateTempSubdirectory('xunit-docfx-gate-').FullName
$server = $null
Push-Location $repoRoot
try {
    if (-not $Image) { $Image = "xunit-docfx:$(minver -i -t v -v w)" }
    if ($Build) {
        Write-Host 'Build'
        $status = git status --porcelain --untracked-files=all
        $temp = @(Get-ChildItem ([IO.Path]::GetTempPath()) -Directory -Filter 'docfx-input-*'; Get-ChildItem ([IO.Path]::GetTempPath()) -Directory -Filter 'xunit-docfx-tools-*').Name
        $timer = [Diagnostics.Stopwatch]::StartNew()
        & (Join-Path $PSScriptRoot 'BuildDocfxImage.ps1') -Platform $Platform
        Write-Host "  build completed in $([int]$timer.Elapsed.TotalSeconds) seconds"
        Assert-That ((@($status) -join "`n") -ceq (@(git status --porcelain --untracked-files=all) -join "`n")) 'working tree is unchanged by the build'
        Assert-That (-not (Test-Path -LiteralPath (Join-Path $PSScriptRoot 'run-actions'))) 'generated run-actions directory is removed'
        $after = @(Get-ChildItem ([IO.Path]::GetTempPath()) -Directory -Filter 'docfx-input-*'; Get-ChildItem ([IO.Path]::GetTempPath()) -Directory -Filter 'xunit-docfx-tools-*').Name
        Assert-That ((@($temp) -join ',') -ceq (@($after) -join ',')) 'staging and tool directories are removed'
    }

    Write-Host "Serve $Image"
    $server = docker run --rm -d -p 127.0.0.1::8080 $Image
    $origin = 'http://' + (docker port $server 8080/tcp | Select-Object -First 1)
    $http = [Net.Http.HttpClient]::new([Net.Http.HttpClientHandler]@{ AllowAutoRedirect = $false })
    function Get-Page([string] $Path) {
        $response = $http.GetAsync("$origin$Path").GetAwaiter().GetResult()
        [pscustomobject]@{
            Status = [int]$response.StatusCode
            Location = "$($response.Headers.Location)"
            Body = $response.Content.ReadAsStringAsync().GetAwaiter().GetResult()
        }
    }
    for ($i = 0; ; $i++) {
        try {
            $status = (Get-Page '/').Status
            if ($status -eq 200) { break }
            throw "GET $origin/ returned HTTP $status during startup. Expected HTTP 200."
        } catch {
            if ($i -ge 50) { throw }
        }
        Start-Sleep -Milliseconds 200
    }

    Write-Host 'Framework views'
    $manifest = (Get-Page '/framework-views.json').Body | ConvertFrom-Json
    Assert-That (($manifest.viewOrder -join ',') -eq ($views -join ',')) "views are $($views -join ', ')"
    Assert-That ($manifest.defaultView -eq 'net-11.0') '.NET 11 is the default view'
    Assert-That (($views | ForEach-Object { $manifest.views.$_.tfm }) -join ',' -eq 'net11.0,net10.0,netstandard2.0') 'views map to net11.0, net10.0 and netstandard2.0'
    Assert-That (@($manifest.views.'netstandard-2.0'.projects -match 'AspNetCore').Count -eq 0)'ASP.NET Core API is absent from .NET Standard 2.0'

    Write-Host 'Availability, navigation and fallback'
    foreach ($view in $views) {
        Assert-That ((Get-Page "/api/Codebelt.Extensions.Xunit.Test.html?view=$view").Status -eq 200) "shared API page is served for $view"
    }
    $page = Get-Page '/api/Codebelt.Extensions.Xunit.Hosting.AspNetCore.html?view=netstandard-2.0&keep=1'
    Assert-That ($page.Status -eq 302 -and $page.Location -match 'view=net-11\.0' -and $page.Location -match 'keep=1') 'modern-only page falls back to .NET 11 and keeps other parameters'
    $page = Get-Page '/api/Codebelt.Extensions.Xunit.StringExtensions.html'
    Assert-That ($page.Status -eq 302 -and $page.Location -match 'view=netstandard-2\.0') '.NET Standard-only page redirects from the default view'
    Assert-That ((Get-Page '/api/Codebelt.Extensions.Xunit.StringExtensions.html?view=netstandard-2.0').Status -eq 200) '.NET Standard-only page is served in its view'
    $page = Get-Page '/api/Codebelt.Extensions.Xunit.Test.html?view=net-10.0'
    Assert-That ($page.Body -match 'docfx:framework-directory" content="net10"') 'non-default view serves its own framework copy'

    Write-Host 'HTTP errors'
    Assert-That ((Get-Page '/api/Codebelt.Extensions.Xunit.Test.html?view=net-9.0').Status -eq 400) 'unknown view returns 400'
    Assert-That ((Get-Page '/api/Codebelt.Extensions.Xunit.DoesNotExist.html').Status -eq 404) 'missing API page returns 404'
    Assert-That ((Get-Page '/does-not-exist.html').Status -eq 404) 'missing conceptual page returns 404'
    Assert-That ((Get-Page '/_frameworks/net10/api/Codebelt.Extensions.Xunit.Test.html').Status -eq 404) 'internal framework copies return 404'

    Write-Host 'Public URLs, source links and NuGet page'
    foreach ($path in '/', '/index.html', '/api/Codebelt.Extensions.Xunit.html', '/api/Codebelt.Extensions.Xunit.Hosting.html',
        '/api/Codebelt.Extensions.Xunit.Hosting.AspNetCore.html', '/packages/', '/packages/index.html', '/toc.json', '/xrefmap.yml',
        '/sitemap.xml', '/images/50x50.png', '/images/favicon.ico') {
        Assert-That ((Get-Page $path).Status -eq 200) "$path returns 200"
    }
    $packages = (Get-Page '/packages/').Body
    Assert-That (@('Codebelt.Extensions.Xunit/', 'Codebelt.Extensions.Xunit.Hosting/', 'Codebelt.Extensions.Xunit.Hosting.AspNetCore/', 'Codebelt.Extensions.Xunit.App/' |
        Where-Object { $packages.Contains("https://www.nuget.org/packages/$_") }).Count -eq 4) 'NuGet page lists the four packages'
    $page = Get-Page '/packages'
    Assert-That ($page.Status -eq 301 -and $page.Location -match '/packages/$') 'NuGet navigation link redirects to /packages/'
    Assert-That ((Get-Page '/toc.json').Body -match '"href":\s*"packages"') 'NuGet page is in the top navigation'
    $api = (Get-Page '/api/Codebelt.Extensions.Xunit.Hosting.AspNetCore.WebApplicationTestFactory.Create.html').Body
    Assert-That ($api -match 'title="View Source" href="https://github\.com/codebeltnet/xunit/blob/[^"]+/src/Codebelt\.Extensions\.Xunit\.Hosting\.AspNetCore/WebApplicationTestFactory\.cs/#L\d+') 'View Source links to the repository'
    Assert-That ((Get-Page '/sitemap.xml').Body.Contains('https://xunit.codebelt.net/')) 'sitemap uses the public base URL'

    Write-Host 'Branding, theme and search'
    $index = (Get-Page '/').Body
    Assert-That ($index.Contains('Extensions for xUnit by Codebelt')) 'application title'
    Assert-That ($index.Contains('images/50x50.png') -and $index.Contains('images/favicon.ico')) 'logo and favicon'
    Assert-That ($index.Contains('Copyright 2024-2026 Geekle')) 'footer'
    Assert-That ($index.Contains('public/ms-style.css') -and $index.Contains('public/ms-style.js') -and $index.Contains('public/framework-view.js')) 'ms-style theme and framework selector'
    Assert-That ($index.Contains('G-S3WBFFNKBL')) 'analytics tag'
    Assert-That ($index -notmatch '<form[^>]*\bsearch\b') 'search stays disabled'

    Write-Host 'Run actions'
    & (Join-Path $PSScriptRoot 'BuildRunActions.ps1') -OutputRoot "$work/run-actions" | Out-Null
    $entries = (Get-Content -LiteralPath (Join-Path $PSScriptRoot 'run-actions.manifest.json') -Raw | ConvertFrom-Json).examples
    $linked = @(Get-ChildItem (Join-Path $PSScriptRoot 'api') -Recurse -Filter *.md | Select-String 'data-example-id="([0-9a-f]{24})"' -AllMatches |
        ForEach-Object { $_.Matches.Groups[1].Value } | Sort-Object -Unique)
    Assert-That ((@($entries.id | Sort-Object) -join ',') -ceq ($linked -join ',')) "$($entries.Count) manifest entries match the authored associations"
    $mismatches = @(foreach ($entry in $entries) {
        foreach ($transport in $entry.transports) {
            $expected = [IO.File]::ReadAllText("$work/run-actions/$($entry.id)/$transport.ps1")
            $served = Get-Page "/run-actions/$($entry.id)/$transport.ps1"
            if ($served.Status -ne 200 -or $served.Body -cne $expected) { "$($entry.id)/$transport" }
        }
    })
    Assert-That ($mismatches.Count -eq 0) "served run-action scripts match the manifest $($mismatches -join ', ')"
    Assert-That ((Get-Page '/public/run-actions.js').Status -eq 200) 'run-action toolbar module'

    if (-not $SkipLayout) {
        Write-Host 'Responsive layout (390, 768 and 1280 px)'
        if (-not (docker images --quiet $builder)) { docker pull --quiet $builder }
        $builderId = docker image inspect --format '{{.Id}}' $builder
        $container = docker create $builderId
        try { docker cp "${container}:/opt/docfx/tools/Test-Layout.cs" "$work/Test-Layout.cs" }
        finally { docker rm $container | Out-Null }
        $base = "$origin/api/Codebelt.Extensions.Xunit.Hosting.AspNetCore"
        dotnet run --file "$work/Test-Layout.cs" -- "$base.html" "$base.WebApplicationTestFactory.html" `
            "$base.ManagedWebApplicationFixture-1.html" "$origin/api/Codebelt.Extensions.Xunit.Test.Match.html" `
            "$origin/api/Codebelt.Extensions.Xunit.StringExtensions.html?view=netstandard-2.0"
        Assert-That ($LASTEXITCODE -eq 0) 'layout fits at every width'
    }
}
finally {
    if ($server) { docker stop $server | Out-Null }
    Pop-Location
    Remove-Item -LiteralPath $work -Recurse -Force -ErrorAction Ignore
}
if ($failures.Count) { throw "$($failures.Count) documentation check(s) failed: $($failures -join '; ')" }
Write-Host 'All documentation checks passed.'
