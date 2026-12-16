# 상자 감정사 (Roblox, Rojo)

설계: `docs/superpowers/specs/2026-12-17-chest-appraiser-design.md`
계획: `docs/superpowers/plans/2026-12-17-chest-appraiser-first-version.md`

## 폴더 매핑 (`default.project.json`)
- `src/shared` → ReplicatedStorage.Shared (`Config.luau`, `Logic/*`)
- `src/server` → ServerScriptService.Server
- `src/client` → StarterPlayer.StarterPlayerScripts.Client

## 명령 (Rokit으로 rojo, lune 설치됨)
- 테스트: `lune run tests/run` (순수 로직만. Roblox API 없음)
- 빌드 확인: `rojo build -o build/chest.rbxl`
- Studio 동기화: `rojo serve` 후 Studio 플러그인에서 Connect

## 규칙
- 모든 확률/수치는 `src/shared/Config.luau` 한곳에만 둔다.
- `src/shared/Logic/*`는 순수 모듈: 서로 `require`하지 않고 Roblox 전역을 쓰지 않는다. 필요한 건 인자로 받는다.
- 서버가 모든 판정(퍼즐 정답, 연쇄, 보상, 의심도, 코인)을 한다. 클라이언트는 화면과 입력만.
- 새 로직은 테스트를 먼저 쓴다(`tests/*.test.luau`는 자동으로 실행됨).
- 대화와 설명은 한국어. 기술 선택은 해당 분야 전문가의 표준 방식으로 정하고, 코드는 최적화한다.
