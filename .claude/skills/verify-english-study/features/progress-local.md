# 진도 체크 (이 기기)

지금 영상 아래의 「다 봤음」·「다시 볼 것」을 체크하면 이 기기에 바로 저장되고, 채널 단추의 「N / 전체편」 숫자가 바뀐다. 원래는 Supabase로 다른 기기와 맞추지만 확인에서는 막는다.

## Sub-features

- `prog-done` 「다 봤음」(`#chkDone`) 체크 → 저장값 `v[id][1]` 참, 채널 숫자 +1.
- `prog-star` 「다시 볼 것」(`#chkStar`) 체크 → `v[id][3]` 참, 목록에 ★ 표시.
- `prog-persist` 새로 고침 뒤에도 체크와 숫자가 남는다.
- `prog-offline` Supabase가 막히면 「오프라인 — 이 기기에만 저장」이 보이고 화면은 그대로 된다.

## How to get to it (user POV)

- 페이지를 열면 첫 영상이 지금 영상이다. 영상 아래 체크 칸 줄.

## Driving it with playwright

Preconditions:

- SKILL.md 3절대로 Supabase를 막고 열었다. 진도 0(새 브라우저).

- **전.** `es.state`에서 다 본 수(`Object.values(v).filter(r => r && r[1]).length`), `#chkDone.checked`, 첫 채널 단추 글자를 읽는다 → 0, false, 「에스텔잉글리쉬0 / 631편」(2026-12-07 실측).
- **체크.** `page.locator('#chkDone').check()` → 2.5초 뒤 같은 값을 읽는다 → 1, true, 「에스텔잉글리쉬1 / 631편」(실측).
- **유지.** `page.reload()` → 채널 줄을 기다린 뒤 다시 읽는다 → 그대로 1, true(실측).
- **차단 확인.** `browser_network_requests`(`all: true`, `filter: "supabase"`) → 모두 `ERR_BLOCKED_BY_CLIENT`(실측: get_progress 5건, 성공 0).
- **다시 볼 것.** `#chkStar`로 같은 절차, 저장값 `r[3]`과 목록 ★. (미증명)
- **증거.** 전후 스크린샷, 상태 JSON, 차단 기록.

## Gotchas

- 저장 요청은 먼저 `get_progress`로 원격을 읽고 나서 `save_progress`를 부른다. 막아 두면 첫 읽기에서 실패해 `save_progress`는 아예 안 나간다 — 차단 기록에 `save_progress`가 없는 것이 정상이다.
- 체크 직후 바로 읽지 말고 잠깐 기다린다(저장·표시가 다음 틀에서 바뀐다).
