# 모든 테마 다중 계정 및 카드 드래그 정렬 구현 계획

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** 세 메뉴바 테마가 메인 카드 순서대로 여러 계정을 표시하고, 카드 드래그앤드롭으로 순서를 변경하며 설정의 중복 순서 UI를 제거합니다.

**Architecture:** `AppConfiguration.accounts`를 유일한 순서 기준으로 삼고 `menuBarAccountIDs`는 표시 여부만 보관합니다. 테마는 공통 `MenuBarAccount` 배열과 라벨 생성기를 사용하며, SwiftUI 카드의 전용 핸들이 모델의 계정 이동 메서드를 호출합니다.

**Tech Stack:** Swift 5.9, Swift Package Manager, Swift Testing, SwiftUI, AppKit, macOS 13+

## Global Constraints

- 계정 인증·사용량 수집 로직과 `Compact Batteries` 디자인은 변경하지 않습니다.
- 현재 작업 트리의 기존 변경을 보존하고 요청과 직접 관련된 줄만 수정합니다.
- 메뉴바 표시 계정은 최소 한 개를 유지합니다.
- 소스 커밋·푸시는 별도 사용자 승인 전 실행하지 않습니다.

---

### Task 1: 카드 순서를 설정의 기준 순서로 전환

**Files:**
- Modify: `Sources/AIUsageKit/Models.swift`
- Test: `Tests/AIUsageKitTests/ConfigurationTests.swift`

**Interfaces:**
- Produces: `AppConfiguration.moveAccount(id:to:)`, 카드 순서를 따르는 `menuBarAccounts`, 스키마 3→4 순서 마이그레이션

- [ ] **Step 1: 실패 테스트 작성**

```swift
@Test func menuBarAccountsFollowCardOrder() {
    var configuration = AppConfiguration.defaults(
        home: URL(fileURLWithPath: "/tmp/ai-usage-banner-test-home", isDirectory: true))
    configuration.menuBarAccountIDs = ["claude-one", "codex-pro"]
    configuration.moveAccount(id: "claude-one", to: "codex-pro")
    #expect(configuration.menuBarAccounts.map(\.id) == ["claude-one", "codex-pro"])
}

@Test func schemaThreeMenuOrderMigratesIntoVisibleCardSlots() throws {
    let original = AppConfiguration.defaults(
        home: URL(fileURLWithPath: "/tmp/ai-usage-banner-test-home", isDirectory: true))
    let encoded = try JSONEncoder().encode(original)
    var json = try #require(JSONSerialization.jsonObject(with: encoded) as? [String: Any])
    json["schemaVersion"] = 3
    json["menuBarAccountIDs"] = ["claude-one", "codex-go", "codex-pro"]
    let legacyData = try JSONSerialization.data(withJSONObject: json)

    let migrated = try JSONDecoder().decode(AppConfiguration.self, from: legacyData)

    #expect(migrated.schemaVersion == 4)
    #expect(migrated.accounts.map(\.id) == [
        "claude-one", "codex-plus", "codex-go", "codex-pro", "claude-two",
    ])
    #expect(migrated.menuBarAccounts.map(\.id) == ["claude-one", "codex-go", "codex-pro"])
}
```

- [ ] **Step 2: 실패 확인**

Run: `scripts/test.sh`

Expected: `moveAccount(id:to:)` 부재 또는 스키마·순서 기대값 불일치로 FAIL

- [ ] **Step 3: 최소 모델 구현**

```swift
public mutating func moveAccount(id: String, to targetID: String) {
    guard id != targetID,
          let source = accounts.firstIndex(where: { $0.id == id }),
          let target = accounts.firstIndex(where: { $0.id == targetID }) else { return }
    let profile = accounts.remove(at: source)
    accounts.insert(profile, at: min(target, accounts.count))
    normalize()
}
```

`normalize()`에서 표시 ID를 `accounts` 순서로 동기화하고, 스키마 3 디코딩 시 기존 표시 카드가 차지하던 슬롯에 저장된 메뉴바 순서대로 다시 배치한 뒤 스키마를 4로 올립니다.

- [ ] **Step 4: 모델 테스트 통과 확인**

Run: `scripts/test.sh`

Expected: Configuration 테스트 포함 전체 PASS

### Task 2: 모든 테마에서 공통 다중 계정 출력

**Files:**
- Modify: `Package.swift`
- Modify: `Sources/AIUsageBanner/AppState.swift`
- Modify: `Sources/AIUsageBanner/UI/BannerThemes.swift`
- Modify: `Sources/AIUsageBanner/UI/BatteryStatusRenderer.swift`
- Modify: `Sources/AIUsageBanner/UI/PreviewRenderer.swift`
- Create: `Tests/AIUsageBannerTests/MenuBarPresentationTests.swift`

**Interfaces:**
- Consumes: `AppConfiguration.menuBarAccounts`
- Produces: `MenuBarAccountLabeler.labels(for:)`, `BatteryStatusRenderer.render(accounts:ink:isTemplate:)`

- [ ] **Step 1: 실패 테스트 작성**

```swift
@Test @MainActor func minimalTextShowsEveryVisibleAccountInOrder() {
    let state = AppState(demo: true)
    state.configuration.theme = .minimalText
    state.configuration.menuBarAccountIDs = ["codex-pro", "codex-plus", "claude-one"]
    let accounts = state.menuBarProfiles().map {
        MenuBarAccount(profile: $0, usage: state.usage(id: $0.id))
    }
    let result = BannerThemeRegistry.theme(for: .minimalText)
        .presentation(accounts: accounts, configuration: state.configuration)
    #expect(result.title == "X1 39% · X2 68% · C 48%")
}

@Test func dualBatteryWidthGrowsWithAccountCount() {
    #expect(BatteryStatusRenderer.render(accounts: threeAccounts).size.width
        > BatteryStatusRenderer.render(accounts: twoAccounts).size.width)
}
```

- [ ] **Step 2: 실패 확인**

Run: `scripts/test.sh`

Expected: 테스트 타깃 또는 새 API 부재, 기존 단일 계정 출력 때문에 FAIL

- [ ] **Step 3: 최소 출력 구현**

```swift
enum MenuBarAccountLabeler {
    static func labels(for accounts: [MenuBarAccount]) -> [String] {
        let totals = Dictionary(grouping: accounts, by: { $0.profile.service }).mapValues(\.count)
        var seen: [ServiceKind: Int] = [:]
        return accounts.map { account in
            seen[account.profile.service, default: 0] += 1
            let base = account.profile.service.shortLabel
            return totals[account.profile.service] == 1
                ? base
                : "\(base)\(seen[account.profile.service]!)"
        }
    }
}
```

`AppState.menuBarProfiles()`의 테마 분기를 제거하고, `Minimal Text`와 `Dual Battery`가 전체 배열을 순서대로 렌더링하게 합니다. 배터리 이미지는 라벨·배터리·숫자 폭의 합으로 동적 너비를 계산합니다.

- [ ] **Step 4: 테마 테스트 통과 확인**

Run: `scripts/test.sh`

Expected: AIUsageKitTests와 AIUsageBannerTests 전체 PASS

### Task 3: 카드 드래그앤드롭과 설정 중복 UI 제거

**Files:**
- Modify: `Sources/AIUsageBanner/AppState.swift`
- Modify: `Sources/AIUsageBanner/UI/DashboardView.swift`
- Modify: `Sources/AIUsageBanner/UI/SettingsView.swift`
- Modify: `README.md`

**Interfaces:**
- Consumes: `AppConfiguration.moveAccount(id:to:)`
- Produces: `AppState.moveAccount(id:to:)`, `AccountDropDelegate`

- [ ] **Step 1: 테마 유지 실패 테스트 작성**

```swift
@Test @MainActor func visibilityChangeKeepsCurrentTheme() {
    let state = AppState(demo: true)
    state.configuration.theme = .minimalText
    state.setMenuBarVisibility(id: "codex-plus", visible: true)
    #expect(state.configuration.theme == .minimalText)
}
```

- [ ] **Step 2: 실패 확인**

Run: `scripts/test.sh`

Expected: 현재 `setMenuBarVisibility`가 `.compactBatteries`로 바꿔 FAIL

- [ ] **Step 3: 드래그 UI와 설정 정리 구현**

```swift
private struct AccountDropDelegate: DropDelegate {
    let targetID: String
    @Binding var draggedID: String?
    let move: (String, String) -> Void

    func dropEntered(info: DropInfo) {
        guard let draggedID, draggedID != targetID else { return }
        move(draggedID, targetID)
    }

    func performDrop(info: DropInfo) -> Bool {
        draggedID = nil
        return true
    }
}
```

카드 왼쪽에 `line.3.horizontal` 핸들을 추가하고 핸들에만 `.onDrag`를 적용합니다. 각 카드에는 `.onDrop`을 적용해 이동 중인 카드와 대상 카드를 강조합니다. 설정에서는 순서 설명·표시 개수·번호·화살표·계정 목록을 삭제하고 Compact 테마의 크기 슬라이더만 유지합니다.

- [ ] **Step 4: 테스트·빌드·미리보기 확인**

Run: `scripts/test.sh`

Run: `swift build`

Run: `swift run AIUsageBanner --render-preview /tmp/ai-usage-banner-drag-preview.png`

Expected: 명령 모두 exit 0, 미리보기의 각 카드 왼쪽에 드래그 핸들 표시

### Task 4: 설치 앱 교체와 실제 실행 확인

**Files:**
- Build artifact: `dist/AI Usage Banner.app`
- Install target: `/Users/han-yejin/Applications/AI Usage Banner.app`

**Interfaces:**
- Consumes: 검증된 release 빌드
- Produces: 새 코드로 실행되는 로컬 메뉴바 앱

- [ ] **Step 1: 기존 앱 버전 확인 후 release 번들 생성**

Run: `defaults read '/Users/han-yejin/Applications/AI Usage Banner.app/Contents/Info' CFBundleShortVersionString`

Run: `scripts/build-app.sh 0.2.7`

Expected: 서명된 `dist/AI Usage Banner.app`과 ZIP 생성

- [ ] **Step 2: 실행 중인 앱을 종료하고 기존 번들을 임시 백업한 뒤 교체**

정확한 두 앱 경로만 사용하고 `mktemp -d`에 기존 번들을 보존합니다. 새 번들 복사와 실행 확인에 실패하면 백업을 원위치합니다.

- [ ] **Step 3: 새 앱 실행 확인**

Run: `open '/Users/han-yejin/Applications/AI Usage Banner.app'`

Expected: `AIUsageBanner` 프로세스의 실행 파일 경로가 설치 대상과 일치하고 팝오버에서 드래그 핸들이 보임

- [ ] **Step 4: 최종 회귀 검증**

Run: `scripts/test.sh`

Run: `swift build -c release`

Expected: 모든 테스트 0 failures, release build exit 0
