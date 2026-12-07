---
name: verify-english-study
description: 영어 공부 웹앱(빌드 없는 정적 파일)을 사용자처럼 실제로 띄워 누르고 증거를 남긴다 — 8775에 따로 띄우고, 브라우저에서 Supabase를 막아 운영 진도 DB를 건드리지 않은 채 목록·진도 체크·화면 세 크기(1280·820×700·400)를 확인한다. 화면·진도·목록을 고친 뒤 push(=배포) 전에 쓴다.
---

# verify-english-study — 영어 공부 확인

처음 보는 에이전트가 작업 도중에 읽는 문서다. 순서대로 따른다. 몰기 규칙과 증명 상태는 [features/README.md](features/README.md), 기능별 조리법:
[진도 체크(이 기기)](features/progress-local.md) · [화면 세 크기](features/layout-sizes.md) · [채널·목록·검색](features/channels-list.md) · [재생 조작](features/playback.md)

```
진행 체크리스트:
- [ ] 1. 켜기 (verify.sh launch) — 증거 폴더 경로를 받아 둔다
- [ ] 2. 점검 (verify.sh doctor) — 「판정: 몰아도 됨」이 아니면 멈춘다
- [ ] 3. Supabase 막고 열기 — 막지 않으면 운영 DB에 새 진도 줄이 생긴다
- [ ] 4. 몰기 — features/ 의 해당 기능 파일대로
- [ ] 5. 증거 — 증거 폴더에 바로 저장
- [ ] 6. 끄기 (verify.sh stop) + browser_close — 증거가 남았는지 ls
```

## 1. 켜기 (Launch)

```bash
.claude/skills/verify-english-study/scripts/verify.sh launch
```
이 저장소 뿌리에서 실행한다. `python3 -m http.server 8775 --bind 127.0.0.1`을 백그라운드로 띄우고 페이지가 `id="channels"`를 낼 때까지 기다린다. 출력의 `증거 폴더: …/.verify/runs/<시각>/`를 받아 둔다. 8765는 다른 쓰임이 있어 피한다.

## 2. 점검 (Doctor) — 읽기 전용

```bash
.claude/skills/verify-english-study/scripts/verify.sh doctor
```
8775의 주인이 launch가 띄운 프로세스인가, 채널 줄이 나오는가, `data/videos.json`이 해석되는가(채널 수), 커밋 상태를 본다. 「몰지 않음」이면 몰지 않는다.

## 3. Supabase 막고 열기 — 꼭

새 브라우저는 진도 열쇠가 없어 **새 열쇠를 만들고 운영 Supabase(`english-study`)에 새 줄을 쓴다**. 대표 진도와 섞이지는 않지만 확인할 때마다 운영 DB에 쓰레기 줄이 쌓인다. 그래서 열기 전에 막는다. `browser_run_code_unsafe`:

```js
async (page) => {
  await page.context().route(/supabase\.co/, (r) => r.abort('blockedbyclient'));
  await page.setViewportSize({ width: 1280, height: 800 });
  await page.goto('http://127.0.0.1:8775/');
  await page.waitForSelector('#channels > *');
  await page.waitForTimeout(1500);
  return await page.evaluate(() => document.body.innerText.match(/(진도 맞춤|오프라인[^\n]*)/)?.[0]);
}
```
결과가 `오프라인 — 이 기기에만 저장`이면 막힌 것이다. 끝에 `browser_network_requests`(`all: true`, `filter: "supabase"`)로 **모든 요청이 `ERR_BLOCKED_BY_CLIENT`이고 성공 0건**인지 증거로 남긴다. 「진도 맞춤」이 보이면 막기가 실패한 것이니 멈춘다.

## 4. 몰기 (Drive)

- 도구: playwright MCP. 여러 동작과 저장을 한 번에 할 때는 `browser_run_code_unsafe`(page 객체). 단추는 id(`#chkDone`, `#btnNext`), 목록·채널은 화면 글자로 고른다.
- 상태: 이 기기 진도는 `localStorage['es.state']`(JSON, `v[영상id] = [고친 시각, 다 봤음, 위치(초), 다시 볼 것]`). 채널 단추 글자 「N / 전체편」이 다 본 수다.
- 기다림은 고정 sleep보다 `waitForSelector`나 조건 반복을 쓴다.

## 5. 증거 (Evidence)

- 누르기 전·후 상태(위 `es.state` 요약, 채널 숫자), 스크린샷, 새로 고침 뒤 상태(저장됐는지), Supabase 차단 기록.
- **저장 위치:** `browser_run_code_unsafe` 안의 `page.screenshot({ path: '<증거 폴더 절대 경로>/이름.png' })`는 증거 폴더에 바로 저장된다. `browser_take_screenshot`의 `filename`은 세션 작업 폴더 밖에 못 쓴다. `browser_run_code_unsafe`의 `filename` 칸은 **코드를 파일에서 읽는다**는 뜻이라 결과 저장에 쓰지 않는다(쓰면 코드가 무시된다) — 결과 JSON은 셸로 증거 폴더에 적는다.
- 보고할 때 각 주장에 「측정함(증거 파일)」·「추론함」을 붙이고, 못 간 경로는 「미확인 — 이유」로 따로 적는다.

## 6. 끄기 (Cleanup)

`browser_close` → `verify.sh stop` → `ls <증거 폴더>`. launch가 띄운 것만 끈다(이름으로 죽이지 않는다). `.verify/`는 git 제외.

## 이 스킬로 확인할 수 없는 것

- **기기 간 진도 공유**(Supabase 동기화)와 「기기 연결」 링크로 진도 합치기 — 운영 DB를 쓰므로 막아 둔다. 확인하려면 시험용 프로젝트가 필요하다(대표 결재 사항).
- 실제 폰(안드로이드 크롬)의 터치·소리 — 400px 화면은 데스크톱 크롬 흉내다.
- 배포본(psykim.github.io) — 이 스킬은 로컬 파일을 본다. push 뒤 1~2분 지나 배포본을 따로 연다.
