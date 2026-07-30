# Security Policy

## Reporting a vulnerability

토큰 노출이나 인증 처리 취약점은 공개 Issue에 세부 정보를 남기지 마세요. GitHub의 private vulnerability reporting을 이용해 주세요.

## Credential handling

- 인증 토큰은 메모리에서 사용한 뒤 폐기합니다.
- 캐시에는 잔여율, 초기화 시각, 플랜 이름만 저장합니다.
- `config.json`에는 표시 이름과 로컬 디렉터리 경로만 저장합니다.
- 로그와 오류 메시지에 HTTP 요청 헤더나 인증 JSON을 포함하지 않습니다.
