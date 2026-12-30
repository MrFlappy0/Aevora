# Lot 1 : fiabilité de la synchronisation, plan d'implémentation

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** prouver par des tests qu'aucune donnée n'est perdue ni dupliquée, combler trois manques (choix par conflit, version trop ancienne, copie de secours), puis mesurer sur deux appareils.

**Architecture:** le moteur V3 reste inchangé (`CloudSyncV3SyncEngine`, journal, transport). Les ajouts vivent dans `CloudMerge`, `CloudSyncService` et un fichier neuf `CloudSafetyCopy.swift`. Aucun changement de schéma SwiftData ni CloudKit.

**Tech Stack:** Swift 6, Swift Testing, SwiftData, CKSyncEngine.

**Spec:** [fonctionnalités, §4](../specs/2026-12-27-aevora-fonctionnalites.md)

## Global Constraints

- Rien n'est perdu, rien n'est dupliqué, rien n'est effacé par absence.
- « À jour » seulement après confirmation d'iCloud.
- Aucun cutover, aucun déploiement de schéma Production, CloudKit Development seulement.
- Tests avec stockage en mémoire et données synthétiques ; aucun compte iCloud dans les tests automatiques.
- Toute chaîne visible passe par `Aevora/Localizable.xcstrings`, dans toutes les langues du catalogue.
- Commits : fichiers de la tâche seulement ; jamais de build et de commit dans la même commande ; aucun push.
- **Avant de commencer :** `Aevora/Localizable.xcstrings` a des changements non commités. Les traiter d'abord (lot 0), sinon les tâches 3 à 5 les embarquent.
- Lancer les tests : MCP Xcode `RunSomeTests`, cible `AevoraTests`. Les suites CloudKit sont sous `#if !SWIFT_PACKAGE`.

## Review Focus

- **Un conflit non résolu arrête toute la synchro** (`synchronize` exige `conflicts.isEmpty`). Attendu par la spec : le reste continue. Non traité ici : décision à prendre après la tâche 3.
- Appareil ancien face à un nouveau type de fragment (V4, lot 2) : refus, jamais d'abandon silencieux (tâche 4).
- Copie de secours impossible à écrire (disque plein) : ne rien appliquer (tâche 5).
- Données locales modifiées entre la revue d'un conflit et le choix : redemander (tâche 3).
- Horloge décalée d'un appareil : la fusion compare à la référence commune, pas aux heures (tâche 1).

## Déjà couvert par les tests existants (ne pas réécrire)

Reprise après arrêt et journal corrompu (`CloudSyncV3JournalTests`) ; changement de compte, espace plein, hors ligne, `retryAfter`, modification locale pendant l'envoi (`CloudSyncServiceTests`) ; fragments bornés et absence non interprétée comme suppression (`CloudSyncV3ArchiveTests`).

---

### Task 1: garanties de fusion

**Files:** Create `AevoraTests/CloudMergeGuaranteeTests.swift`

**Interfaces:** Consumes `CloudMerge.merge(local:remote:baseline:preferRemote:) throws -> CloudMerge.Result` (`archive`, `conflicts`, `conflictDetails`).

Tests de caractérisation : ils doivent **passer** sur le code actuel. Un échec est un bug à diagnostiquer avant la suite.

- [ ] **Step 1: écrire les tests**

```swift
#if !SWIFT_PACKAGE
import Foundation
import Testing
@testable import Aevora

struct CloudMergeGuaranteeTests {
    private let start = Date(timeIntervalSince1970: 1_800_000_000)
    private let id = UUID()

    private func archive(_ sessions: [LocalBackup.Session] = [],
                         organization: [LocalBackup.Organization] = []) -> LocalBackup {
        LocalBackup(sessions: sessions, tasks: [], projects: [], organization: organization,
                    preferences: .init(focusMinutes: 25, breakMinutes: 5, appearanceMode: 0,
                                       dailyGoalMinutes: 0, autoStartBreak: false,
                                       autoStartFocus: false, immersionAutomatically: false))
    }
    private func session(_ title: String) -> LocalBackup.Session {
        .init(id: id, title: title, startedAt: start, minutes: 25)
    }

    @Test func absenceOnOneSideNeverDeletes() throws {
        let both = archive([session("Brief")])
        let merged = try CloudMerge.merge(local: both, remote: archive(), baseline: both)
        #expect(merged.archive.sessions.map(\.id) == [id])
    }

    @Test func oneSidedEditWinsWithoutConflict() throws {
        let base = archive([session("Brief")])
        let merged = try CloudMerge.merge(local: base, remote: archive([session("Brief v2")]), baseline: base)
        #expect(merged.archive.sessions.first?.title == "Brief v2")
        #expect(merged.conflicts.isEmpty)
    }

    @Test func sameFieldEditedTwiceReportsBothValues() throws {
        let merged = try CloudMerge.merge(local: archive([session("Mac")]), remote: archive([session("iPhone")]),
                                          baseline: archive([session("Brief")]))
        #expect(merged.conflicts.count == 1)
        #expect(merged.conflictDetails.first?.localSummary.contains("Mac") == true)
        #expect(merged.conflictDetails.first?.remoteSummary.contains("iPhone") == true)
    }

    @Test func trashOnOneDeviceAndRenameOnTheOtherBothSurvive() throws {
        let trashed = LocalBackup.Organization(sessionID: id, taskID: nil, projectID: nil,
                                               projectName: "", deletedAt: start)
        let base = archive([session("Brief")])
        let merged = try CloudMerge.merge(local: archive([session("Brief")], organization: [trashed]),
                                          remote: archive([session("Brief v2")]), baseline: base)
        #expect(merged.archive.sessions.first?.title == "Brief v2")
        #expect(merged.archive.organization.first?.deletedAt == start)
        #expect(merged.conflicts.isEmpty)
    }

    @Test func mergingTwiceAddsNothing() throws {
        let base = archive([session("Brief")])
        let once = try CloudMerge.merge(local: base, remote: base, baseline: nil).archive
        let twice = try CloudMerge.merge(local: once, remote: base, baseline: once).archive
        #expect(twice.sessions.count == 1)
    }
}
#endif
```

- [ ] **Step 2:** `RunSomeTests` `CloudMergeGuaranteeTests`. Attendu : 5 réussis.
- [ ] **Step 3:** commit `test(sync): pin merge guarantees` (ce fichier seul).

### Task 2: réponse perdue et grand volume

**Files:** Modify `AevoraTests/CloudSyncV3SyncEngineTests.swift`, `AevoraTests/CloudSyncV3ArchiveTests.swift`

**Interfaces:** Consumes `recordFailedSave(_:error:)`, `CloudSyncV3ArchiveCodec.encode(_:)`, `.decode(manifest:indices:shards:)`.

- [ ] **Step 1:** ajouter `identicalServerRecordAcknowledgesALostResponse` à côté de `sentV3SaveAcknowledgesOutboxAtomicallyWithCheckpoint` : même montage ; après `enqueue(outgoing)`, appeler `recordFailedSave(outgoing, error: CKError(.serverRecordChanged, userInfo: [CKRecordChangedErrorServerRecordKey: outgoing]))`, puis `persistCheckpoint(..., pendingChanges: [])`. Attendu : `journal.load().outbox.isEmpty`.
- [ ] **Step 2:** ajouter `hundredThousandSessionsRoundTripWithinRecordLimits`, sur le modèle de `oversizedUUIDPartitionSplitsWithoutInferringDeletionFromAbsence` avec `0..<100_000`. Attendu : 100 000 sessions décodées, `shards.allSatisfy { $0.payload.count <= CloudSyncV3Shard.maximumPayloadBytes }`, `shards.count + indices.count < 20_000`.
- [ ] **Step 3:** lancer les deux suites. Si le volume échoue, noter la taille atteinte dans `VALIDATION.md` et s'arrêter : relever une limite est une décision, pas un correctif.
- [ ] **Step 4:** commit `test(sync): cover lost response and large history`.

### Task 3: choisir conflit par conflit

**Files:** Modify `Aevora/Services/CloudMerge.swift`, `Aevora/Services/CloudSyncService.swift` ; Test `AevoraTests/CloudMergeGuaranteeTests.swift`, `AevoraTests/CloudSyncServiceTests.swift`

**Interfaces — Produces:**
- `CloudMerge.merge(local:remote:baseline:preferRemote:choices: [String: Bool] = [:])` ; clé = `ConflictDetail.id`, `true` = valeur iCloud. `choices` prime sur `preferRemote`. Un conflit sans choix reste dans `conflicts`.
- `CloudSyncService.synchronize(choices: [String: Bool]) async`, déclenchement `.manual`.

- [ ] **Step 1: test qui échoue** `eachConflictTakesItsOwnChoice` : deux sessions modifiées des deux côtés ; choisir `false` pour la première, `true` pour la seconde ; attendre les titres « local » puis « iCloud » et `conflicts.isEmpty`. Second test `unchosenConflictStaysListed` : un seul choix sur deux, `conflicts.count == 1`.
- [ ] **Step 2:** lancer : échec de compilation sur `choices`.
- [ ] **Step 3:** implémenter dans `combine` et dans la branche `portablePreferences` (clé `preference:<nom>`).
- [ ] **Step 4: test de service** `changedDataInvalidatesEarlierChoices` : créer un conflit, modifier le distant, appeler `synchronize(choices:)` avec l'ancien choix ; attendu : `uploads == 0` et `syncState == .conflict(count: 1)`.
- [ ] **Step 5:** dans `CloudSyncService`, passer `choices` aux deux appels à `merge` qui reçoivent `effectiveResolution` (les deux autres restent sans choix), les inclure dans la condition `dataChangedSinceReview`, et autoriser la garde d'entrée quand `choices` couvre tous les `conflictDetails.id`.
- [ ] **Step 6:** lancer les deux suites, puis commit `feat(sync): resolve conflicts one by one`.

L'écran de revue côte à côte et « garder les deux » ne sont pas dans ce lot.

### Task 4: version trop ancienne

**Files:** Modify `Aevora/Services/CloudSyncV3SyncEngine.swift`, `CloudSyncV3Transport.swift`, `CloudSyncService.swift`, `Aevora/Localizable.xcstrings` ; Test `CloudSyncV3SyncEngineTests.swift`, `CloudSyncServiceTests.swift`

**Interfaces — Produces:** `CloudSyncV3SyncEngine.SyncError.newerFormat`, `CloudTransportError.updateRequired`, `CloudSyncService.SyncState.updateRequired` (`hasAttention == true`).

- [ ] **Step 1: tests qui échouent**
  - `newerRecordVersionIsReportedAndNotStored` : enregistrement avec `formatVersion = CloudSyncV3Manifest.currentFormatVersion + 1` ; `recordFetchedChanges` lève `.newerFormat`, inbox vide.
  - `unknownShardKindIsRejected` : charge utile avec `kind` « budgets » ; lève une erreur, inbox vide.
  - `updateRequiredKeepsLocalDataAndUploadsNothing` : `setNextFetchError(CloudTransportError.updateRequired)` ; `syncState == .updateRequired`, `uploads == 0`, projet local intact.
- [ ] **Step 2:** lancer : échecs de compilation.
- [ ] **Step 3:** `validateV3Record` lève `.newerFormat` quand la version reçue est supérieure ; le transport traduit cette erreur et `CloudSyncV3ArchiveError.unsupportedVersion(v)` avec `v > currentFormatVersion` en `.updateRequired`. Aucune relance automatique.
- [ ] **Step 4:** textes. État court : « Mise à jour requise ». Détail : « Cette version d'Aevora ne peut pas lire les données iCloud plus récentes. Mets à jour l'app sur cet appareil ; les données locales sont conservées. »
- [ ] **Step 5:** lancer les suites, commit `feat(sync): report data from a newer version`.

### Task 5: copie de secours avant fusion

**Files:** Create `Aevora/Services/CloudSafetyCopy.swift`, `AevoraTests/CloudSafetyCopyTests.swift` ; Modify `Aevora/Services/CloudSyncService.swift`, `Package.swift` (ajouter le fichier à `sources`)

**Interfaces — Produces:**
```swift
nonisolated enum CloudSafetyCopy {
    static func writeIfNeeded(local: LocalBackup, merged: LocalBackup, directory: URL, now: Date) throws -> URL?
    static func copies(in directory: URL) -> [URL]   // plus récente d'abord
}
```
Écrit si la fusion change au moins un élément **et** qu'aucune copie n'a moins de 24 h, ou si elle en change 20 ou plus. Supprime les copies de plus de 30 jours, jamais la plus récente. Encodage : `CloudSyncV3ArchiveCodec.encodeLocalBaseline` (la sauvegarde ordinaire refuse les gros volumes).

`CloudSyncService.init` reçoit `safetyCopyDirectory: URL? = nil` (défaut : `Application Support/Pomodoro/SafetyCopies`).

- [ ] **Step 1: tests qui échouent** avec `now` injecté : `smallMergeWritesOneCopyPerDay` (second appel à +1 h renvoie `nil`), `largeMergeAlwaysWrites` (20 changements à +1 h), `unchangedMergeWritesNothing`, `copiesOlderThanThirtyDaysArePrunedExceptTheNewest`, `copyDecodesToTheLocalState` (`decodeLocalBaseline` == `local`).
- [ ] **Step 2:** lancer : échec, type absent.
- [ ] **Step 3:** implémenter.
- [ ] **Step 4: test de service** `failedSafetyCopyBlocksTheApply` : `safetyCopyDirectory` pointe sur un fichier existant ; après `synchronize()`, le store local est inchangé et `lastSyncedAt == nil`.
- [ ] **Step 5:** appeler `writeIfNeeded` juste avant `BackupStore.apply` sous `verification.needsApply` ; l'erreur suit le chemin `applyFailure`.
- [ ] **Step 6:** lancer les suites, `python3 scripts/validate-static.py`, commit `feat(sync): keep a local copy before merging`.

La restauration depuis l'interface arrive avec les nouveaux Réglages.

### Task 6: recette sur deux appareils (manuelle)

**Files:** Modify `VALIDATION.md`

Demande un Mac et un iPhone signés, le même compte iCloud de test, le conteneur **Development**. Aucune donnée réelle.

- [ ] **Step 1:** relever build, OS, appareils, environnement CloudKit sur chacun.
- [ ] **Step 2:** passer et noter : hors ligne 24 h des deux côtés ; même session modifiée des deux côtés ; arrêt forcé pendant l'envoi ; réinstallation sur un appareil vide ; horloge avancée d'une heure ; changement de compte ; départ, pause, reprise, +5 min et fin dans les deux sens.
- [ ] **Step 3:** 30 mesures de propagation par cas. Publier p50, p95, p99. Cibles : p95 ≤ 5 s avec notification, ≤ 20 s app active sans, ≤ 70 s au repos.
- [ ] **Step 4:** après chaque cas, comparer nombre et total des sessions sur les deux appareils : ils doivent être égaux.
- [ ] **Step 5:** commit `docs(sync): record two-device results`.

« Espace iCloud plein » reste couvert par simulation seulement.

## Écarts avec la spécification, à reporter

- « 3 changes waiting » : le journal compte des fragments, pas des modifications. Afficher « Changes waiting » sans nombre.
- Liste des appareils, journal d'activité, « garder les deux », synchro qui continue malgré un conflit : hors de ce lot.
