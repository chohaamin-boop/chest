# 상자 감정사 첫 버전 Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** 모험가 1~2명, 상자 2종, 돌려서/그림자 열쇠 퍼즐, 연쇄, 나눔, 의심도·신뢰, 이탈과 벌금, 코인, 능력 아이템 1종이 도는 첫 버전을 만든다.

**Architecture:** 게임 규칙은 Roblox API를 쓰지 않는 순수 Luau 모듈(`src/shared/Logic`)로 만들고 Lune으로 테스트한다. 서버(`src/server`)는 이 모듈을 엮어 모든 판정과 저장을 맡고, 클라이언트(`src/client`)는 화면과 입력만 맡는다. 모든 수치는 `Config.luau` 한곳에 둔다.

**Tech Stack:** Luau, Rojo 7.8.0, Lune(순수 로직 테스트), Roblox DataStore, Rokit.

**Spec:** `docs/superpowers/specs/2026-12-17-chest-appraiser-design.md`

## Global Constraints

- 언어는 Luau, 파일 확장자는 `.luau` (`*.server.luau`, `*.client.luau`는 스크립트).
- Rojo 7.8.0, 도구는 Rokit으로 `rokit.toml`에 고정. git remote는 `https://github.com/chohaamin-boop/chest.git`, 브랜치 `main`. **push는 사용자가 승인하기 전엔 하지 않는다.**
- 서버가 모든 걸 결정한다: 희귀도, 연쇄, 내용물, 퍼즐 정답 확인, 의심도, 코인. 클라이언트는 판정하지 않는다.
- 모든 확률과 수치는 `src/shared/Config.luau` 한곳에 둔다.
- 퍼즐은 **첫 상자에만** 풀고, 연쇄로 나온 상자는 퍼즐 없이 바로 열린다. 틀리면 그 상자(와 그 연쇄)의 보상은 없다. 속도 보너스는 없다.
- 연쇄에는 최대 횟수 상한이 있다.
- 모험가의 기대는 **첫 상자의 희귀도(빛)만** 기준으로 한다. 연쇄 보너스는 모험가가 모른다.
- 의심도·신뢰는 모험가별로 따로. 의심도가 가득 차면 모험가가 한동안 떠나고 벌금(코인)을 낸다. 경고 단계는 없다. 코인은 0 아래로 내려가지 않는다.
- `src/shared/Logic/*` 모듈은 다른 모듈을 `require`하지 않고, Roblox 전역(`game`, `Instance`, `Random` 등)을 쓰지 않는다. 필요한 것은 인자로 받는다.
- 첫 버전의 UI는 코드로 만든 임시 UI다. Studio에서 만든 `.rbxm`으로 교체하는 것은 첫 버전 이후다.
- 모든 작업 설명과 사용자 안내는 한국어.

## Review Focus

1. 라운드 도중 플레이어가 나가면: 라운드는 폐기, 보상 없음, 모험가 의심도는 변하지 않는다.
2. 클라이언트가 잘못된 값을 보내면: 범위 밖/숫자가 아닌 선택지, 퍼즐을 풀기 전의 나눔 요청, 같은 라운드의 이중 제출은 모두 거절되고 상태가 바뀌지 않는다.
3. 나눔 요청의 챙길 목록에 중복·범위 밖 번호가 있으면: 거절한다(정규화하지 않는다).
4. DataStore 불러오기가 실패하면: 빈 프로필로 덮어쓰지 않는다. 저장을 끄고 플레이어에게 알린다.
5. 코인이 부족한 상태에서 벌금이 나오면: 코인은 0까지만 줄고 음수가 되지 않는다. 모든 모험가가 떠난 상태에서는 상자가 오지 않는다.

---

## 파일 구조

```
default.project.json  rokit.toml  .gitignore  CLAUDE.md
tests/helpers.luau  tests/run.luau  tests/*.test.luau
src/shared/Config.luau
src/shared/Logic/{Rng,Loot,Chain,Puzzle,Suspicion,Profile,Round}.luau
src/server/{Main.server,ProfileStore,Remotes,Adventurers,RoundService}.luau
src/client/{Main.client,Ui}.luau
```

공용 타입(이후 작업이 모두 쓴다):
- `Rng = { float: () -> number, int: (lo: number, hi: number) -> number }` (float는 [0,1))
- `LootItem = { name: string, value: number }`
- `Shape = { { x: number, y: number } }` (정규화됨: 최소 x,y가 0, 정렬됨)
- `AdventurerState = { id: string, suspicion: number, trust: number, absentUntil: number }`
- `Profile = { coins: number, upgrades: { [string]: number }, adventurers: { [string]: AdventurerState } }`

---

### Task 1: 도구, 프로젝트 뼈대, 테스트 하네스

**Files:**
- Create: `default.project.json`, `.gitignore`, `CLAUDE.md`, `tests/helpers.luau`, `tests/run.luau`, `tests/smoke.test.luau`, `src/shared/.gitkeep`
- Modify: `rokit.toml` (Lune 추가)

**Interfaces:**
- Produces: `tests/helpers.luau`는 `T.test(name: string, fn: () -> ())`, `T.eq(actual: any, expected: any, msg: string?)`(깊은 비교), `T.near(a: number, b: number, eps: number)`, `T.throws(fn: () -> ()) -> ()`(안 던지면 실패), `T.finish()`(실패가 있으면 종료 코드 1)를 내보낸다. `tests/run.luau`는 모든 `*.test.luau`를 `require`한 뒤 `T.finish()`를 부른다.

- [ ] **Step 1:** `rokit add lune-org/lune`(필요하면 먼저 `rokit trust lune-org/lune`)으로 Lune을 `rokit.toml`에 고정한다.
- [ ] **Step 2: 실패하는 테스트 작성** — `tests/smoke.test.luau`: `T.test("eq compares deeply", ...)`에서 `T.eq({a={1,2}}, {a={1,2}})`가 통과하고, `T.throws(function() T.eq(1, 2) end)`가 통과하는지 확인한다.
- [ ] **Step 3:** `lune run tests/run`을 실행해 `helpers.luau`가 없어 실패하는지 확인한다.
- [ ] **Step 4:** `tests/helpers.luau`와 `tests/run.luau`를 위 Interfaces대로 구현한다. 실패 시 이름과 비교 결과를 출력한다.
- [ ] **Step 5:** `default.project.json`을 만든다. 매핑: `src/shared` → ReplicatedStorage.Shared, `src/server` → ServerScriptService.Server, `src/client` → StarterPlayer.StarterPlayerScripts.Client. `.gitignore`에 `build/`, `*.rbxl.lock`, `sourcemap.json`, Studio 저장 파일(`*.rbxl`, `*.rbxlx`)을 넣는다.
- [ ] **Step 6:** `CLAUDE.md`에 Rojo 폴더 매핑, 명령(`rojo serve`, `rojo build -o build/chest.rbxl`, `lune run tests/run`), 규칙(순수 로직은 `src/shared/Logic`, 수치는 `Config.luau`, 서버가 판정)을 적는다.
- [ ] **Step 7:** 검증. `lune run tests/run`이 통과하고(`0 failed`), `rojo build -o build/chest.rbxl`이 오류 없이 끝난다.
- [ ] **Step 8:** 커밋(`rokit.toml`, 위 파일들): `git commit -m "Set up Rojo project, Lune test harness"`.

---

### Task 2: Rng와 Config

**Files:**
- Create: `src/shared/Logic/Rng.luau`, `src/shared/Config.luau`, `tests/config.test.luau`

**Interfaces:**
- Produces: `Rng.fromSeed(seed: number) -> Rng`, `Rng.fromList(values: {number}) -> Rng`(float는 순서대로 값을 돌려주고, `int(lo,hi)`는 `lo + floor(float()*(hi-lo+1))`, 값이 모자라면 오류). `Config`의 모양:
  `chests: {[chestType]: {glow: boolean, chainChance: number, rolls: number, loot: {{name, value, weight}}}}` (chestType은 `"common"`, `"rare"`),
  `chain: {maxChests: number}`,
  `puzzle: {[chestType]: {mode: "rotate"|"shadow", cells: number, candidates: number, mirrorDecoys: number}}`,
  `suspicion: {max: number, gainScale: number, trustMax: number, trustGain: number, trustMaxReduction: number, decayPerSecond: number, leaveSeconds: number, fine: number}`,
  `upgrades: {[id]: {price: number, chainChanceBonus: number, maxLevel: number}}` (첫 버전은 `luckyKey` 하나),
  `adventurers: {{id: string, name: string}}` (2명), `arrivalSeconds: number`.

- [ ] **Step 1: 실패하는 테스트** — `tests/config.test.luau`: `Rng.fromList({0.5}).int(1,4)`가 `3`이다. 모든 상자의 `chainChance`는 `[0,1)`이고 `rare > common`이다. 모든 상자의 `chainChance + 최대 업그레이드 보너스`는 `0.9`보다 작다(연쇄 폭주 방지). `puzzle[...]`의 `candidates >= mirrorDecoys + 2`이다. 희귀 상자(`glow == true`)만 `mode == "shadow"`다.
- [ ] **Step 2:** 실행해 실패하는지 확인한다.
- [ ] **Step 3:** `Rng.luau`와 `Config.luau`를 구현한다. 초기값(임시): common `chainChance=0.05`, rare `0.15`, `maxChests=8`, `suspicion.max=100`, `leaveSeconds=300`, `fine=50`, `luckyKey` 가격 100/레벨당 +0.05/최대 5레벨. 퍼즐: common `cells=5, candidates=3, mirrorDecoys=1`, rare `cells=6, candidates=4, mirrorDecoys=2`. 나머지 수치는 임의의 합리적 임시값이고 이 파일만 고치면 바뀐다.
- [ ] **Step 4:** 테스트가 통과하는지 확인하고 커밋한다.

---

### Task 3: Loot와 Chain

**Files:**
- Create: `src/shared/Logic/Loot.luau`, `src/shared/Logic/Chain.luau`, `tests/loot_chain.test.luau`

**Interfaces:**
- Consumes: `Config`, `Rng`.
- Produces: `Loot.roll(config, chestType: string, rng: Rng) -> {LootItem}`(상자의 `rolls`번 가중치로 뽑음), `Loot.expectedValue(config, chestType) -> number`(`rolls × Σ(value×weight)/Σweight`), `Chain.roll(config, firstChestType: string, chainChanceBonus: number, rng: Rng) -> {string}`(첫 상자 포함 상자 종류 목록).

- [ ] **Step 1: 실패하는 테스트** — `Loot.roll`은 `rolls`개를 돌려주고 가중치 경계값에 맞게 뽑는다(`fromList`로 결정적). `Loot.expectedValue(config,"common")`은 손으로 계산한 값과 `T.near`. `Chain.roll`: `chainChance=0`이면 `{first}`만 반환. `float()`가 항상 0이면 `Config.chain.maxChests`개에서 멈춘다(상한). 보너스는 `chainChance`에 더해져 적용된다. 연쇄로 나온 상자의 종류는 첫 상자와 같다(첫 버전).
- [ ] **Step 2:** 실행해 실패 확인. **Step 3:** 두 모듈을 구현한다(연쇄: 상자를 열 때마다 `float() < chainChance + bonus`면 하나 추가, 총 `maxChests`에서 중단). **Step 4:** 통과 확인 후 커밋.

---

### Task 4: Puzzle

**Files:**
- Create: `src/shared/Logic/Puzzle.luau`, `tests/puzzle.test.luau`

**Interfaces:**
- Consumes: `Config`, `Rng`.
- Produces: `Puzzle.rotate(shape: Shape, quarterTurns: number) -> Shape`, `Puzzle.mirror(shape: Shape) -> Shape`, `Puzzle.sameUnderRotation(a: Shape, b: Shape) -> boolean`, `Puzzle.generate(config, chestType: string, rng: Rng) -> Puzzle` with `Puzzle = { mode: "rotate"|"shadow", target: Shape, candidates: { {shape: Shape} }, answer: number }`, `Puzzle.toClientView(p: Puzzle) -> {mode, target, candidates}`(`answer` 제거), `Puzzle.check(p: Puzzle, choice: any) -> boolean`(정수이고 범위 안이고 `answer`와 같을 때만 true).

- [ ] **Step 1: 실패하는 테스트** — 속성 테스트를 `Rng.fromSeed`로 모든 `chestType`에 대해 200번 돈다.
  - `generate`의 `target`은 **거울 대칭이 아니다**(`sameUnderRotation(target, mirror(target)) == false`), 칸 수는 `cells`, 모든 칸이 상하좌우로 이어져 있다.
  - 후보 중 `sameUnderRotation(candidate.shape, target)`인 것은 **정확히 하나**이고 그 번호가 `answer`다. 그 후보는 `target`과 같은 방향이 아니다(회전됨, 0턴 제외).
  - `mirrorDecoys`개의 후보는 `target`의 거울상(+임의 회전)이고, 어떤 회전으로도 `target`과 같지 않다. 나머지 오답은 칸 수가 같고 다른 모양이다.
  - `toClientView` 결과에 `answer` 필드가 없다. `check`는 `answer`에서만 true이고 `0`, `-1`, `99`, `1.5`, `"1"`, `nil`, `true`에서는 false다.
  - `rotate(rotate(s,1),3)`는 `s`와 같다. 정규화 때문에 `rotate(s,4)`도 `s`와 같다.
- [ ] **Step 2:** 실행해 실패 확인. **Step 3:** 구현한다. 접근: 무작위로 이어진 폴리오미노를 키우고(거울 대칭이면 다시 뽑음), 정규화는 최소 x,y를 0으로 옮긴 뒤 `x,y` 순 정렬. **Step 4:** 통과 확인 후 커밋.

---

### Task 5: Suspicion (의심도·신뢰·이탈)

**Files:**
- Create: `src/shared/Logic/Suspicion.luau`, `tests/suspicion.test.luau`

**Interfaces:**
- Consumes: `Config`, `AdventurerState`.
- Produces: `Suspicion.newState(id: string) -> AdventurerState`, `Suspicion.settle(config, state: AdventurerState, expectedValue: number, givenValue: number, keptValue: number, now: number) -> (AdventurerState, boolean)`(새 상태와 `caught`; 원본은 바꾸지 않는다), `Suspicion.decay(config, state, seconds: number) -> AdventurerState`, `Suspicion.isAway(state, now: number) -> boolean`.

- [ ] **Step 1: 실패하는 테스트** — 부족분 `shortfall = max(0, expected - given)/expected`일 때 의심도 증가는 `shortfall × gainScale × (1 - trustMaxReduction × trust/trustMax)`다. (a) `given >= expected`이면 증가 0. (b) `keptValue == 0`이고 `given < expected`(정직했지만 운이 나쁨)이어도 증가가 `> 0`이다. 부족분이 같으면 `keptValue`가 0이든 아니든 증가량은 같다. 신뢰가 `trustMax`일 때 증가는 신뢰 0일 때의 `1 - trustMaxReduction`배다. (c) `keptValue == 0`이면 `trust`가 `trustGain`만큼 늘고 `trustMax`를 넘지 않는다. `keptValue > 0`이면 `trust`는 변하지 않는다. (d) `suspicion >= max`가 되면 `caught == true`, `absentUntil == now + leaveSeconds`, `suspicion`은 0으로 초기화, `trust`는 0으로 초기화. (e) `decay`는 `decayPerSecond × seconds`만큼 내리고 0 아래로 내려가지 않는다. (f) `expectedValue <= 0`이어도 0으로 나누지 않는다(증가 0). (g) 입력 `state` 테이블이 바뀌지 않는다.
- [ ] **Step 2:** 실행해 실패 확인. **Step 3:** 구현. **Step 4:** 통과 확인 후 커밋.

---

### Task 6: Profile (코인·능력 아이템·벌금)

**Files:**
- Create: `src/shared/Logic/Profile.luau`, `tests/profile.test.luau`

**Interfaces:**
- Consumes: `Config`, `Suspicion`은 쓰지 않는다(상태는 데이터로만 보관).
- Produces: `Profile.new() -> Profile`, `Profile.addCoins(p: Profile, amount: number)`, `Profile.applyFine(p: Profile, fine: number) -> number`(실제로 낸 금액, 코인은 0 아래로 안 감), `Profile.buyUpgrade(config, p: Profile, id: string) -> (boolean, string?)`(실패 이유: `"unknown"`, `"maxLevel"`, `"coins"`), `Profile.chainBonus(config, p: Profile) -> number`(레벨 × `chainChanceBonus`), `Profile.sanitize(raw: any) -> Profile`(저장된 값의 손상된 필드를 기본값으로 대체).

- [ ] **Step 1: 실패하는 테스트** — 코인이 모자라면 `buyUpgrade`는 `false, "coins"`이고 상태가 변하지 않는다. 최대 레벨에서는 `"maxLevel"`. 성공하면 코인이 가격만큼 줄고 레벨이 1 오른다. `applyFine(p, 50)`에서 코인이 20이면 `20`을 돌려주고 코인은 `0`이다. `chainBonus`는 레벨 2에서 `2 × 보너스`. `sanitize({coins="abc"})`는 코인 0인 유효한 프로필을 돌려준다.
- [ ] **Step 2:** 실행해 실패 확인. **Step 3:** 구현. **Step 4:** 통과 확인 후 커밋.

---

### Task 7: Round (한 번의 상자 흐름 상태 기계)

**Files:**
- Create: `src/shared/Logic/Round.luau`, `tests/round.test.luau`

**Interfaces:**
- Consumes: Task 2~6의 모듈은 직접 `require`하지 않고 `deps = { config, rng, Loot, Chain, Puzzle, Suspicion }`로 받는다.
- Produces: `Round.start(deps, adventurer: AdventurerState, chestType: string, chainBonus: number) -> Round`(상태 `"puzzle"`). `Round.view(round) -> {chestType, glow: boolean, puzzle = Puzzle.toClientView(...)}`. `Round.submit(round, choice: any) -> {ok: boolean, chests: {string}?, pool: {LootItem}?, reason: string?}`: 정답이면 상태 `"settling"`, `Chain.roll`로 상자를 정하고 상자마다 `Loot.roll`을 모아 `pool`에 담는다. 오답이면 상태 `"failed"`, 보상 없음. 이미 풀었거나 끝난 라운드에서는 `ok=false, reason="state"`이고 상태가 변하지 않는다. `Round.settle(round, keepIndices: {number}, now: number) -> {ok: boolean, reason: string?, keptValue: number, givenValue: number, adventurer: AdventurerState, caught: boolean, fine: number, coinsGained: number}`: `"settling"`에서만 가능하고 한 번만 된다. `keepIndices`는 `pool` 번호의 중복 없는 목록이어야 하고, 아니면 `ok=false, reason="keep"`이며 상태가 변하지 않는다. 기대값은 `Loot.expectedValue(config, 첫 상자 종류)`다.

- [ ] **Step 1: 실패하는 테스트** (모두 `Rng.fromList`로 결정적)
  - 정답 제출 → `chests`가 첫 상자를 포함하고 `pool`이 상자 수 × `rolls` 길이다. 오답 → `ok=true`로 응답하되 `pool`은 `nil`이고 이후 `settle`은 `reason="state"`로 실패한다.
  - 같은 라운드에서 `submit`을 두 번 하면 두 번째는 `reason="state"`. `settle`을 `submit` 전에 부르면 `reason="state"`. (Review Focus 2)
  - `keepIndices`에 `{1,1}`, `{0}`, `{99}`, `{"a"}`가 있으면 `reason="keep"`이다. (Review Focus 3)
  - 하나도 안 챙기면 `keptValue == 0`, `coinsGained == 0`이고 `adventurer.trust`가 오른다. 전부 챙기면 `givenValue == 0`이고 `caught`는 의심도가 `max`에 도달할 때만 true. 챙긴 값은 `coinsGained`와 같다.
  - 기대는 첫 상자 종류만 쓴다: 연쇄로 `pool`이 커져도 `Suspicion.settle`에 넘기는 `expectedValue`는 변하지 않는다.
- [ ] **Step 2:** 실행해 실패 확인. **Step 3:** 구현. **Step 4:** 통과 확인 후 커밋.

---

### Task 8: 서버 연결 (저장, 리모트, 모험가 도착, 라운드 서비스)

**Files:**
- Create: `src/server/ProfileStore.luau`, `src/server/Remotes.luau`, `src/server/Adventurers.luau`, `src/server/RoundService.luau`, `src/server/Main.server.luau`

**Interfaces:**
- Consumes: `ReplicatedStorage.Shared.Config`, `ReplicatedStorage.Shared.Logic.*`.
- Produces: `Remotes.luau`가 `ReplicatedStorage.Remotes` 폴더에 만드는 객체(이름은 정확히 아래 그대로):
  - RemoteEvent `AdventurerArrived`(서버→클라이언트): `{ id: string, name: string, chestType: string, glow: boolean }`
  - RemoteFunction `StartRound`(클라→서버): 인자 `adventurerId: string`, 반환 `{ ok: boolean, view: RoundView?, reason: string? }`
  - RemoteFunction `SubmitKey`: 인자 `choice: any`, 반환 `Round.submit` 결과 중 `{ ok, chests, pool, reason }`
  - RemoteFunction `Settle`: 인자 `keepIndices: {number}`, 반환 `Round.settle` 결과
  - RemoteFunction `BuyUpgrade`: 인자 `id: string`, 반환 `{ ok: boolean, reason: string?, profile: Profile }`
  - RemoteEvent `ProfileUpdated`(서버→클라): `Profile`
  - `ProfileStore.load(player: Player) -> (Profile?, string?)`(실패 시 `nil, reason`), `ProfileStore.save(player: Player, p: Profile) -> boolean`, 저장은 `UpdateAsync` + `pcall`, `Profile.sanitize`를 거친다.

- [ ] **Step 1:** `ProfileStore`: 불러오기 실패(`pcall` 오류)면 `nil, "load_failed"`를 돌려주고, 그 플레이어는 **저장하지 않는다**(`Main`이 플레이어에게 알림 이벤트를 보내고 저장 대상에서 제외). 플레이어가 나갈 때와 `BindToClose`에서 저장한다. (Review Focus 4)
- [ ] **Step 2:** `Adventurers`: 플레이어마다 `Config.arrivalSeconds`마다 `Suspicion.isAway`가 아닌 모험가 중 하나를 골라 `AdventurerArrived`를 보낸다. 모두 떠났으면 보내지 않는다. 의심도 감소는 `Suspicion.decay`를 도착 주기마다 적용한다. (Review Focus 5)
- [ ] **Step 3:** `RoundService`: 플레이어당 진행 중인 라운드는 하나(`{[Player]: Round}`). `StartRound`는 해당 모험가가 도착해 있고 떠나지 않은 경우에만 `Round.start`한다. 인자 타입을 검사해서 이상하면 `ok=false`. 플레이어가 나가면 그 라운드를 버린다(의심도 변화 없음). (Review Focus 1) `Settle` 결과의 `coinsGained`는 `Profile.addCoins`, `fine`은 `Profile.applyFine`으로 반영하고 `ProfileUpdated`를 보낸다. `BuyUpgrade`는 `Profile.buyUpgrade`.
- [ ] **Step 4:** `Main.server.luau`에서 위를 연결하고 `Rng.fromSeed(os.time())`을 `deps`에 넣는다.
- [ ] **Step 5: 검증.** `rojo build -o build/chest.rbxl`이 오류 없이 끝난다. `lune run tests/run`이 통과한다. 수동: `rojo serve` 후 Studio 플러그인으로 연결하고 Play 했을 때 Output에 오류가 없고 `ReplicatedStorage.Remotes`에 위 6개가 있다.
- [ ] **Step 6:** 커밋.

---

### Task 9: 클라이언트 임시 UI와 한 바퀴 검증

**Files:**
- Create: `src/client/Ui.luau`, `src/client/Main.client.luau`

**Interfaces:**
- Consumes: Task 8의 리모트와 `Puzzle.rotate`(후보 도형을 그리기 위해 도형 좌표만 사용, 판정은 하지 않음).
- Produces: `Ui.luau`가 코드로 만든 임시 화면: 모험가 도착 알림(빛나는 상자는 테두리 강조), 퍼즐 화면(대상 도형 + 후보 버튼, `shadow` 모드면 대상이 검은 실루엣), 결과 화면(연쇄로 나온 상자 수와 `pool` 목록, 각 항목에 챙김 체크, "확정" 버튼), 상단에 코인과 능력 아이템 구매 버튼.

- [ ] **Step 1:** 클라이언트는 서버가 준 `view`/`pool`만 그린다. 선택은 번호로 보내고 어떤 판정도 하지 않는다.
- [ ] **Step 2:** 수동 검증(Studio, `rojo serve`): ① 모험가가 도착 → 클릭 → 퍼즐 → 정답이면 결과, 오답이면 "열리지 않았어요" 메시지, ② 연쇄 상자 수가 표시되고 `maxChests`를 넘지 않는다, ③ 모두 챙기면 의심도가 올라가 어느 시점에서 모험가가 떠나고 벌금으로 코인이 줄되 0 아래로 가지 않는다, ④ 아무것도 안 챙기면 코인이 안 늘고 신뢰가 쌓인다, ⑤ 코인으로 `luckyKey`를 사면 이후 연쇄가 더 자주 나온다, ⑥ 나갔다 다시 들어오면 코인과 능력 아이템이 남아 있다. 확인한 결과를 표로 기록한다.
- [ ] **Step 3:** 임시 수치(`Config.luau`)를 플레이하며 한 바퀴가 재미있게 도는지 사용자와 함께 조정한다.
- [ ] **Step 4:** 커밋. push는 사용자 승인 후에만 한다.

---

## 자체 검토 기록

- **명세 범위**: 5.1~5.7과 7장 첫 버전 범위는 Task 2~9로 덮인다. 그림자 퍼즐은 Task 4의 `mode`와 Task 9의 실루엣 표시로 포함, 모험가 성격·`.rbxm` UI·상자 종류 확장은 명세대로 제외.
- **이름 일치**: `chainBonus`, `keepIndices`, `absentUntil`, `Round.submit/settle` 이름이 Task 3, 5, 6, 7, 8에서 같다.
- **Review Focus**: 1→Task 8 Step 3, 2→Task 4·7, 3→Task 7, 4→Task 8 Step 1, 5→Task 6·8.
