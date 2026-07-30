# Contributing

AI Usage Banner는 계정 수나 AI 서비스가 늘어나도 UI와 데이터 수집 코드를 독립적으로 바꿀 수 있도록 구성되어 있습니다.

## 구조

```text
Sources/
├── AIUsageKit/
│   ├── Models.swift
│   ├── UsageProvider.swift
│   ├── UsageCollector.swift
│   └── Providers/
└── AIUsageBanner/
    ├── AppState.swift
    └── UI/
```

`AIUsageKit`에는 AppKit·SwiftUI 의존성을 넣지 않습니다. Provider는 인증정보를 로그에 남기거나 `AccountUsage` 밖으로 노출하면 안 됩니다.

## Provider 추가

1. `ServiceKind`에 서비스를 추가합니다.
2. `UsageProvider`를 구현합니다.
3. 서비스 응답 파서를 UI와 분리하고 테스트를 작성합니다.
4. `UsageCollector` 기본 Provider 목록에 등록합니다.

Provider 실패는 앱 전체 오류로 던지지 말고 해당 계정의 `ConnectionStatus`로 반환합니다.

## 테마 추가

1. `ThemeID`에 테마를 추가합니다.
2. `BannerTheme`을 구현합니다.
3. `BannerThemeRegistry`에 등록합니다.

팝오버의 계정 데이터 구조는 테마와 무관하게 유지합니다.

## 확인

```bash
scripts/test.sh
swift build -c release
swift run AIUsageBanner --render-preview docs/preview.png
```

커밋에는 인증 파일, 실제 이메일, 토큰, 개인 계정 경로를 포함하지 마세요.
