# 재생 조작

YouTube 공식 플레이어 아래의 앱 단추로 이전·다음 영상, 5초 뒤로·앞으로, 재생 속도, 구간 반복을 한다. 「끝나면 다음 영상」이 켜져 있으면 다 본 뒤 다음으로 넘어간다.

## Sub-features

- `play-next` 「다음 ▶」(`#btnNext`)·「◀ 이전」(`#btnPrev`)으로 지금 영상이 바뀐다.
- `play-seek` 「5초 뒤로」(`#btnBack`)·「5초 앞으로」(`#btnFwd`), 키보드 ←→.
- `play-speed` 속도 단추(`#speeds`) 0.75·1.0·1.25·1.5.
- `play-ab` 「구간 반복」(`#btnAB`): 두 번 눌러 A·B를 정하면 그 사이를 되풀이.
- `play-auto` 「끝나면 다음 영상」(`#chkAuto`).

## How to get to it (user POV)

- 영상 바로 아래 단추 줄.

## Driving it with playwright

Preconditions:

- Supabase를 막고 열었다. YouTube 퍼가기가 로드됐다(`#embedError`가 숨김).

- **다음.** `#btnNext` → `#nowNum`이 「… 2 / 631」, 제목(`document.title`)이 바뀐다. (미증명)
- **속도.** 「1.25」 단추 → 그 단추가 눌린 표시. 실제 재생 속도는 플레이어 API(`player.getPlaybackRate()`)가 페이지 밖으로 열려 있지 않으면 화면 표시로만 판단한다. (미증명)
- **5초 이동·구간 반복.** 재생 중이어야 의미가 있다. 헤드리스에서 자동 재생이 막히면 「미확인 — 재생 시작 안 됨」으로 적는다. (미증명)
- **증거.** 단추 전후 `#nowNum`·제목, 스크린샷.

## Gotchas

- 플레이어 안쪽은 youtube.com iframe이다. 그 안을 누르거나 읽지 않는다.
- 재생이 안 되면(광고·자동 재생 막힘) 앱 버그로 적지 않는다. 먼저 `#embedError`를 본다.
