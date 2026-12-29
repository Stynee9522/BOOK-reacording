# BOOK-reacording

## 아이별 주소와 클라우드 동기화 설정

기본 실행은 기존처럼 현재 브라우저의 `localStorage`에 저장됩니다. 여러 기기에서 같은 아이의 데이터를 쓰고 관리자 현황을 보려면 Supabase를 연결해야 합니다.

1. Supabase 프로젝트를 만들고 SQL Editor에서 [`supabase-setup.sql`](supabase-setup.sql)을 실행합니다.
2. Supabase Authentication에서 보호자 계정을 만듭니다. SQL Editor에서 해당 계정을 관리자로 등록합니다.

   ```sql
   insert into public.admins (user_id)
   select id from auth.users where email = '보호자_이메일';
   ```

3. Supabase **Authentication → URL Configuration**에서 Site URL을 배포 주소(`https://stynee9522.github.io/BOOK-reacording/`)로 설정하고, Redirect URLs에 `https://stynee9522.github.io/BOOK-reacording/v2.html`을 추가합니다. 비밀번호 재설정 메일은 이 주소로 돌아와 새 비밀번호를 설정합니다.
4. `v2.html`의 `SUPABASE_URL`과 `SUPABASE_ANON_KEY`에 프로젝트 URL과 publishable/anon key를 입력합니다. **service role key는 브라우저 코드에 넣지 마세요.**
5. 수정한 페이지를 배포하고 설정에서 **관리자 책 등록 현황**에 로그인한 뒤 아이를 추가합니다. 생성된 아이별 주소를 북마크하거나 공유하면, 그 주소로 등록한 책과 데이터가 클라우드에 저장되어 다른 기기에서도 열 수 있습니다.
6. 관리자는 아이별 한글책·영어책 등록 수와 별 보유량을 확인할 수 있습니다. 현황은 관리자 화면의 새로고침 버튼으로 다시 불러옵니다.

기존 브라우저에 있는 기록을 옮기려면 먼저 설정에서 JSON 백업을 다운로드하고, 아이별 주소로 접속한 다음 설정에서 해당 JSON을 복원하세요. 아이별 주소는 비밀 링크이므로 보호자만 보관·공유해야 합니다.

관리자 계정은 Supabase Authentication으로 인증되고 `public.admins`에 등록된 계정만 현황을 조회하거나 아이 주소를 만들 수 있습니다. 아이 링크에는 무작위 접근 토큰이 포함되므로 공개 게시하지 마세요.