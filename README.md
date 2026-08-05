# AI Usage Banner

Codex와 Claude 구독 사용량을 한눈에 보는 macOS 메뉴바 앱입니다. 여러 계정을 각각 분리해 연결하고, 메뉴바에는 원하는 계정을 원하는 개수만큼 표시할 수 있습니다.

![Popover preview](docs/preview.png)

![Dual battery preview](docs/status-preview.png)

![Compact batteries preview](docs/compact-batteries-preview.png)

## 주요 기능

- Codex와 Claude 계정을 원하는 만큼 등록
- 기본 프로필: Codex Pro·Plus·Go, Claude Pro 2개
- 세 디자인에서 메뉴바 표시 계정을 1개 이상 원하는 만큼 선택
- 메인 계정 카드를 드래그앤드롭해 메뉴바 순서 지정
- 팝오버에서 계정 추가·이름 변경·제거와 메뉴바 표시 ON/OFF
- 잔량 숫자와 상태 색상을 배터리 안에 담은 `Compact Batteries` 테마
- `Compact Batteries` 크기를 105~200% 범위에서 조절
- 5시간·주간 잔여량과 초기화 시각 표시
- 마지막 정상 데이터를 로컬에 보관해 일시적인 네트워크 오류에도 표시 유지
- `Dual Battery`, `Minimal Text`, `Compact Batteries` 테마
- 한국어·영어 시스템 언어 대응
- 네이티브 Swift/AppKit·SwiftUI, 외부 런타임 의존성 없음

## 설치

1. [Releases](https://github.com/beyejin/ai-usage-banner/releases)에서 Mac에 맞는 ZIP을 받습니다.
2. 압축을 풀고 `AI Usage Banner.app`을 Applications 폴더로 옮깁니다.
3. 앱을 열고 팝오버의 **설정**에서 각 계정의 **로그인**을 누릅니다.

여러 계정을 한 줄에 표시하려면 팝오버 카드의 **메뉴바** 스위치를 켭니다. 현재 디자인을 유지하면서 최소 1개부터 등록된 계정 수만큼 표시할 수 있습니다.

메인 화면의 계정 카드 위→아래 순서가 메뉴바의 왼쪽→오른쪽 순서입니다. 카드 왼쪽 핸들을 드래그해 순서를 바꾸며, 설정에서는 `Compact Batteries` 크기만 조절합니다.

별도 설정 창은 없습니다. 팝오버 하단 **설정**을 누르면 같은 팝오버 안에서 테마·크기·자동 실행·새로고침·로그인·플랜·경로를 관리하고, 뒤로가기로 계정 목록에 돌아옵니다. 계정 추가는 상단 `+`, 이름 변경과 제거는 각 카드의 `···`에서 처리합니다.

### macOS Gatekeeper 안내

> [!IMPORTANT]
> 현재 Release는 **ad-hoc 서명**되어 있지만 Apple Developer ID로 **공증(notarization)** 되지는 않았습니다. 따라서 인터넷에서 받은 앱을 처음 더블클릭하면 macOS가 `Apple은 악성 코드가 없음을 확인할 수 없습니다`라고 차단할 수 있습니다. 이는 코드 서명 손상이 아니라 배포자 공증이 없어서 표시되는 경고입니다.

공식 [Releases](https://github.com/beyejin/ai-usage-banner/releases)에서 받은 앱이라면 다음 순서로 여세요.

1. 경고창에서 **휴지통으로 이동** 대신 **완료**를 누릅니다.
2. Applications 폴더에서 `AI Usage Banner.app`을 Control-클릭합니다.
3. 메뉴의 **열기**를 선택하고, 다음 확인창에서도 **열기**를 누릅니다.
4. **열기**가 나오지 않으면 `시스템 설정 → 개인정보 보호 및 보안`에서 차단된 앱의 **확인 없이 열기**를 선택합니다.

출처를 확인하지 않은 앱에 `xattr`로 격리를 일괄 해제하는 방식은 권장하지 않습니다. 경고 없이 더블클릭으로 실행되는 공개 배포에는 유료 Apple Developer Program의 Developer ID 서명과 공증이 필요합니다.

## 계정 분리 방식

앱은 서비스별 CLI에 별도 설정 디렉터리를 넘겨 로그인 창을 엽니다.

- Codex: 계정마다 별도 `CODEX_HOME`
- Claude: 계정마다 별도 `CLAUDE_CONFIG_DIR`에 계정·조직 메타데이터 보관

토큰이나 이메일은 `config.json`에 저장하지 않습니다. 계정 프로필에는 표시 이름, 예상 플랜, 로컬 설정 경로만 들어갑니다.

### Claude macOS 다중 계정 제한

현재 Claude Code는 macOS 인증 토큰을 전역 Keychain 항목 하나에 저장하므로 `CLAUDE_CONFIG_DIR`만으로 토큰까지 계정별로 분리할 수 없습니다. 관련 제한은 [Claude Code 다중 프로필 요청](https://github.com/anthropics/claude-code/issues/24963)에서도 확인할 수 있습니다.

AI Usage Banner는 계정을 섞어 표시하지 않기 위해 Keychain 토큰을 임의로 복사하거나 교체하지 않습니다. 프로필의 조직 ID와 Claude Desktop의 로컬 `plan-usage-history.json`을 매칭해 각 계정의 최근 5시간·주간 사용률을 폴백으로 표시하며, 이 값은 화면에 **캐시된 사용량**으로 구분됩니다. 프로필별 `.credentials.json`이 있으면 해당 계정은 OAuth 사용량 API로 실시간 조회합니다.

기본 설정 파일:

```text
~/Library/Application Support/AIUsageBanner/config.json
```

## 개인정보와 네트워크

- 대화 내용, 프롬프트, 프로젝트 파일을 읽거나 전송하지 않습니다.
- Codex 인증은 각 프로필의 `auth.json`, Claude 인증은 각 프로필의 `.credentials.json` 또는 표준 macOS Keychain 항목에서 읽습니다.
- Claude 실시간 조회가 불가능하면 프로필 조직 ID와 일치하는 로컬 `plan-usage-history.json`의 최근 값만 읽습니다.
- 사용량 조회는 각 서비스의 OAuth 사용량 엔드포인트로 직접 전송됩니다.
- 별도 분석 서버, 추적 SDK, 자체 백엔드가 없습니다.
- 인증 토큰을 복사·삭제하거나 로그·사용량 캐시·Git 저장소에 기록하지 않습니다.

사용량 엔드포인트는 공개 제품 API가 아니므로 서비스 변경 시 Provider 업데이트가 필요할 수 있습니다.

## 개발

요구 사항은 macOS 13 이상과 Swift 5.9 이상입니다.

```bash
swift build
scripts/test.sh
swift run AIUsageBanner --demo
swift run AIUsageBanner --render-compact-status /tmp/compact-batteries.png
```

설치용 앱 번들 만들기:

```bash
scripts/build-app.sh 0.1.0
```

## 확장하기

핵심 데이터 계층은 `AIUsageKit`, macOS UI는 `AIUsageBanner` 타깃에 분리되어 있습니다.

- 새 서비스: `UsageProvider`를 구현하고 `UsageCollector`에 등록
- 새 테마: `BannerTheme`을 구현하고 `BannerThemeRegistry`에 등록
- 새 계정: 설정 화면의 **추가** 또는 `config.json` 편집

자세한 구조와 기여 절차는 [CONTRIBUTING.md](CONTRIBUTING.md)를 참고하세요.

## 참고한 프로젝트

- [claude-codex-battery](https://github.com/dennykim123/claude-codex-battery) — 메뉴바 배터리 표현과 로컬 우선 개인정보 원칙
- [ai-usage-widget](https://github.com/kimju1416/ai-usage-widget) — 항상 보이는 사용량 위젯과 장애 상태 UX
- [CodexBar](https://github.com/steipete/CodexBar) — macOS 네이티브 사용량 앱의 Provider 구성

구현 코드는 이 저장소의 목적에 맞게 새로 작성했습니다.

## License

[MIT](LICENSE)

---

## English

AI Usage Banner is an open-source macOS menu bar app for monitoring multiple Codex and Claude subscription accounts. Every theme can show any number of enabled accounts in card order; drag the handle on a card to reorder the menu bar. Inspect every profile in the popover and add providers or themes through small extension points. See the sections above for installation, privacy, and development details.

On macOS, Claude Code keeps OAuth credentials in one global Keychain item rather than isolating them by `CLAUDE_CONFIG_DIR`. AI Usage Banner never swaps that credential. It matches each Claude profile's organization ID to Claude Desktop's local usage history and clearly marks fallback values as cached.

### Gatekeeper notice

The current release is ad-hoc signed but not notarized with an Apple Developer ID. macOS may therefore block the first launch of a downloaded copy. Click **Done**, Control-click the app in Applications, choose **Open**, and confirm **Open** again. If that option is unavailable, use **System Settings → Privacy & Security → Open Anyway**. A warning-free public build requires Apple Developer Program signing and notarization.
