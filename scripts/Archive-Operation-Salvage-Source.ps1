param(
    [Parameter(Mandatory = $true)]
    [string] $SourceRevision,

    [string] $SourceRepository = "https://github.com/GITitdoneboi/GeneralsGameCode-resync.git",

    [string] $OperationRepository = ".",

    [string] $SourceReleaseBranch = "salvage-source-release"
)

$ErrorActionPreference = "Stop"

$operationRepository = (Resolve-Path $OperationRepository).Path
$sourceRevision = (& git -C $operationRepository rev-parse "$SourceRevision^{commit}").Trim()
if (-not $sourceRevision) {
    throw "Source revision '$SourceRevision' is unavailable."
}

Push-Location $operationRepository
try {
    & git fetch --prune $SourceRepository "+refs/heads/*:refs/remotes/archive-source/*" | Out-Host
    $sourceRevision = (& git rev-parse "$sourceRevision^{commit}").Trim()

    $temporaryDirectory = Join-Path ([System.IO.Path]::GetTempPath()) ("operation-salvage-source-" + [guid]::NewGuid().ToString("N"))
    New-Item -ItemType Directory -Path $temporaryDirectory | Out-Null

    $archiveName = "Operation-Salvage-Source-$sourceRevision.zip"
    $archivePath = Join-Path $temporaryDirectory $archiveName
    & git archive --format=zip --output $archivePath $sourceRevision
    if ($LASTEXITCODE -ne 0) {
        throw "git archive failed for $sourceRevision"
    }

    $archiveHash = (Get-FileHash $archivePath -Algorithm SHA256).Hash.ToUpperInvariant()
    & git fetch origin "+refs/heads/$SourceReleaseBranch:refs/remotes/origin/$SourceReleaseBranch"

    $tip = (& git rev-parse "origin/$SourceReleaseBranch").Trim()
    $temporaryIndex = Join-Path ([System.IO.Path]::GetTempPath()) ("operation-salvage-source-" + [guid]::NewGuid().ToString("N") + ".index")
    $oldIndex = $env:GIT_INDEX_FILE
    $env:GIT_INDEX_FILE = $temporaryIndex
    try {
        & git read-tree $tip

        $archiveBlob = (& git hash-object -w $archivePath).Trim()
        & git update-index --add --cacheinfo 100644 $archiveBlob $archiveName

        $existingReadme = & git show "${tip}:README.md"
        $description = "Latest player source archive."
        if ($existingReadme -match "(?m)^Latest source revision $sourceRevision\.") {
            $readme = $existingReadme
        } else {
            $readme = ($existingReadme -join "`r`n").TrimEnd() +
                "`r`n`r`nLatest source revision $sourceRevision." +
                "`r`nArchive SHA-256 $archiveHash." +
                "`r`n$description"
        }

        $readmeBlob = ($readme | & git hash-object -w --stdin).Trim()
        & git update-index --add --cacheinfo 100644 $readmeBlob README.md

        $tree = (& git write-tree).Trim()
        $commit = (& git -c user.name="GitHub Copilot" -c user.email="223556219+Copilot@users.noreply.github.com" commit-tree $tree -p $tip -m "Archive corresponding Salvage source $sourceRevision").Trim()
        & git push origin "${commit}:refs/heads/$SourceReleaseBranch"

        Write-Output "SOURCE_REVISION=$sourceRevision"
        Write-Output "ARCHIVE_SHA256=$archiveHash"
        Write-Output "SOURCE_RELEASE_COMMIT=$commit"
    } finally {
        if ($oldIndex) { $env:GIT_INDEX_FILE = $oldIndex } else { Remove-Item Env:GIT_INDEX_FILE -ErrorAction SilentlyContinue }
        Remove-Item $temporaryIndex -Force -ErrorAction SilentlyContinue
        Remove-Item $temporaryDirectory -Recurse -Force -ErrorAction SilentlyContinue
    }
} finally {
    Pop-Location
}
