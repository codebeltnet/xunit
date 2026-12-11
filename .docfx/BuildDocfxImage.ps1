#requires -Version 7.0
# Builds the framework-view documentation image with the shared codebeltnet/docfx builder.
# Generated site, NGINX configuration and logs are written to .bot/docfx (ignored by Git).
$ErrorActionPreference = 'Stop'

function Invoke-Checked {
    $command, $arguments = $args
    & $command @arguments
    if ($LASTEXITCODE -ne 0) { throw "$command failed with exit code $LASTEXITCODE." }
}

$builder = 'codebeltnet/docfx:2'
$repoRoot = Split-Path -Parent $PSScriptRoot
$outputRoot = Join-Path $repoRoot '.bot/docfx'
$work = Join-Path ([IO.Path]::GetTempPath()) "xunit-docfx-$([Guid]::NewGuid().ToString('N'))"

Push-Location $repoRoot
try {
    $version = Invoke-Checked minver -i -t v -v w
    New-Item -ItemType Directory -Path $work, $outputRoot -Force | Out-Null

    # Stage authored inputs (no host bin/obj) plus generated run-action scripts, the ignored NuGet page and the signing key.
    & (Join-Path $PSScriptRoot 'BuildRunActions.ps1')
    $inputs = @(Invoke-Checked git -c core.quotePath=false ls-files --cached --others --exclude-standard) + '.docfx/run-actions', '.docfx/packages'
    $signed = Test-Path -LiteralPath xunit.snk -PathType Leaf
    if ($signed) { $inputs += 'xunit.snk' }
    [IO.File]::WriteAllText("$work/inputs.txt", (@($inputs | Where-Object { Test-Path -LiteralPath $_ }) -join "`n"))
    Push-Location $work # a relative archive path keeps tar from treating "C:" as a remote host
    try { Invoke-Checked tar -cf inputs.tar -C $repoRoot -T "$work/inputs.txt" } finally { Pop-Location }

    Invoke-Checked docker pull -q $builder
    Invoke-Checked docker run --rm -e "SkipSignAssembly=$(!$signed)" `
        --mount "type=bind,source=$work,target=/work" `
        --mount "type=bind,source=$outputRoot,target=/out" $builder sh -ec (@(
            'mkdir /workspace && tar -xf /work/inputs.tar -C /workspace && cd /workspace'
            'pwsh -NoProfile -File /opt/docfx/framework-views/Build-DocfxFrameworkViews.ps1 -OutputRoot /out'
            'cp /opt/docfx/framework-views/framework-views.Dockerfile /work/'
        ) -join ' && ')

    # BuildKit reads <Dockerfile>.dockerignore, keeping the context to site/ and nginx.conf.
    Set-Content -LiteralPath "$work/framework-views.Dockerfile.dockerignore" -Value '*', '!site/', '!nginx.conf'
    Invoke-Checked docker buildx build -t "xunit-docfx:$version" --platform 'linux/arm64,linux/amd64' --load `
        -f "$work/framework-views.Dockerfile" $outputRoot
}
finally {
    Remove-Item -LiteralPath $work, (Join-Path $PSScriptRoot 'run-actions') -Recurse -Force -ErrorAction Ignore
    Pop-Location
}
