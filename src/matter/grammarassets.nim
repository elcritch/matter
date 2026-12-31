## Metadata for downloadable Matter grammar ZIP release assets.
##
## The catalog is embedded at compile time. This module performs no file or
## network I/O at runtime; callers choose a URL and perform any download.

import std/[json, options, strutils, uri]

type
  GrammarReleaseAsset* = object
    ## One bundled grammar ZIP, optionally with a pinned upstream source archive.
    packageKey*: string
    namespace*: string
    name*: string
    version*: string
    assetName*: string
    archiveSha256*: string
    sourceKind*: string
    pinnedSourceUrl*: string
    pinnedVsixUrl*: string

  GrammarDownloadSource* {.pure.} = enum
    ## The location from which a Matter ZIP or its upstream source is obtained.
    MatterRelease
    Upstream

const
  githubRepository* = "elcritch/matter"
  ## The GitHub repository that publishes Matter grammar release assets.
  githubReleaseDownloadBaseUrl* =
    "https://github.com/" & githubRepository & "/releases/download"
  ## Base URL for a GitHub release selected by tag.
  githubLatestReleaseDownloadBaseUrl* =
    "https://github.com/" & githubRepository & "/releases/latest/download"
  ## Base URL for assets on the latest GitHub release.
  grammarCatalog = staticRead("../data/grammars/catalog.json")

func assetName(archivePath: string): string =
  archivePath.rsplit('/', maxsplit = 1)[^1]

proc grammarReleaseAssets*(): seq[GrammarReleaseAsset] =
  ## Returns every grammar ZIP uploaded with each Matter release.
  ##
  ## Each call parses the embedded catalog, so keep the result when you need it
  ## more than once. Programs that never read the catalog do not embed it.
  let catalog = parseJson(grammarCatalog)
  for package in catalog["packages"]:
    let archivePath = package["dataArchivePath"].getStr()
    let sourceKind = package{"sourceKind"}.getStr("vsix")
    let sourceUrl = package["downloadUrl"].getStr()
    result.add GrammarReleaseAsset(
      packageKey: package["namespace"].getStr() & "." & package["name"].getStr(),
      namespace: package["namespace"].getStr(),
      name: package["name"].getStr(),
      version: package["version"].getStr(),
      assetName: assetName(archivePath),
      archiveSha256: package["archiveSha256"].getStr(),
      sourceKind: sourceKind,
      pinnedSourceUrl: sourceUrl,
      pinnedVsixUrl: if sourceKind == "vsix": sourceUrl else: "",
    )

func githubReleaseAssetUrl*(asset: GrammarReleaseAsset, releaseTag: string): string =
  ## Returns this asset's URL on the exact Matter release identified by `releaseTag`.
  githubReleaseDownloadBaseUrl & "/" & releaseTag.encodeUrl(false) & "/" &
    asset.assetName.encodeUrl(false)

func githubLatestReleaseAssetUrl*(asset: GrammarReleaseAsset): string =
  ## Returns this asset's URL on the latest Matter release.
  githubLatestReleaseDownloadBaseUrl & "/" & asset.assetName.encodeUrl(false)

func upstreamVsixUrl*(asset: GrammarReleaseAsset): string =
  ## Returns the exact pinned VSIX URL, or empty for another source kind.
  asset.pinnedVsixUrl

func upstreamArchiveUrl*(asset: GrammarReleaseAsset): string =
  ## Returns the pinned upstream archive URL, or empty for a local grammar.
  asset.pinnedSourceUrl

func downloadUrl*(
    asset: GrammarReleaseAsset, source: GrammarDownloadSource, releaseTag = ""
): string =
  ## Returns a Matter release ZIP URL or the asset's pinned upstream archive URL.
  ## An empty `releaseTag` selects the latest Matter release.
  ## `Upstream` returns empty for locally authored grammars.
  case source
  of MatterRelease:
    if releaseTag.len == 0:
      asset.githubLatestReleaseAssetUrl()
    else:
      asset.githubReleaseAssetUrl(releaseTag)
  of Upstream:
    asset.upstreamArchiveUrl()

proc findGrammarReleaseAsset*(packageKey: string): Option[GrammarReleaseAsset] =
  ## Finds a grammar release asset by its upstream extension ID.
  ## Each call parses the embedded catalog.
  for asset in grammarReleaseAssets():
    if asset.packageKey == packageKey:
      return some(asset)
  none(GrammarReleaseAsset)
