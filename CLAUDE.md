# Aevora — instructions Claude

@AGENTS.md

## Commandes
- Build macOS : `xcodebuild -project Aevora.xcodeproj -scheme Aevora -destination 'platform=macOS' build`
- Tests macOS : `xcodebuild -project Aevora.xcodeproj -scheme Aevora -destination 'platform=macOS' test`
- SwiftPM : `swift test --disable-sandbox --scratch-path "${TMPDIR:-/tmp}/aevora-validation/build"` (cache : `CLANG_MODULE_CACHE_PATH` et `SWIFTPM_MODULECACHE_OVERRIDE` vers le même dossier de validation, voir README.md)
- Validation statique : `python3 scripts/validate-static.py`
- Préférer le MCP Xcode (`BuildProject`, `RunSomeTests`, `XcodeRefreshCodeIssuesInFile`) aux commandes ci-dessus quand il est disponible.

## Navigation
- Structure, cibles et modules : `CODEBASE_MAP.md`, puis `graphify-out/GRAPH_REPORT.md` si présent.
- Symboles et références Swift : outil `LSP`, sinon `rg`.
- Routage des skills : voir la section « Routage des skills Codex » de AGENTS.md. Ne charger qu'un skill de domaine à la fois.

## Ne pas toucher
- `Delivery/` : captures lourdes et non suivies (plus de 70 Mo), à ignorer.
- `xcuserdata/`, `graphify-out/`, `.serena/`, `.codex-validation-temporary/`, `.build/`, `DerivedData/`.
- Ne jamais commiter, pousser ou réécrire l'historique sans demande explicite.
