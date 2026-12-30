#!/bin/sh
# 지적이 보이거나 명령을 여러 번 돌리며 헤맬 때만 Claude에게 "실수 노트에 적어라"라고 알려 준다.
# 해당이 없으면 아무것도 출력하지 않으므로 토큰을 쓰지 않는다.
# 다른 프로그램(jq, node, python) 없이 sh, sed, grep만 쓴다.
kind=$1
event=${2:-UserPromptSubmit}
input=$(cat)

field() { printf '%s' "$input" | tr '\n' ' ' | sed -nE 's/.*"'"$1"'"[[:space:]]*:[[:space:]]*"(([^"\\]|\\.)*)".*/\1/p'; }

if [ "$kind" = correction ]; then
  text=$(field prompt | sed -e 's/아니면//g' -e 's/아니어도//g')
  printf '%s' "$text" | grep -qiE '아니[ ,.]|아니라|아닌데|말라고|하지 ?마|쓰지 ?마|넣지 ?마|넘기지 ?마|빼라고|말고|왜 자꾸|왜 또|몇 번|또 그러|앞으로|항상|절대|매번|다음부터|이제부터|기억해|잊지 ?마|틀렸|잘못|빼먹|(^|[^a-z])(don.?t|always|never|wrong|remember|from now on|i said|i told you|stop [a-z]+ing)([^a-z]|$)' || exit 0
  why='방금 메시지에 지적, 취향, 알아야 할 사실이 있을 수 있다.'
else
  id=$(field session_id | tr -cd 'A-Za-z0-9-')
  [ -n "$id" ] || exit 0
  seen="${TMPDIR:-/tmp}/mistake-note-$id"
  echo x >>"$seen" 2>/dev/null || exit 0
  [ "$(grep -c x "$seen")" -eq 4 ] || exit 0
  why='명령을 여러 번 돌리고 있다. 시행착오로 알아낸 실행 방법이나 숨은 준비물이 있으면, 다음에 한 번에 되도록 통한 명령을 그대로 적는다.'
fi

dir=$(git rev-parse --show-toplevel 2>/dev/null) || dir=$(pwd)
file=$(printf '%s/CLAUDE.md' "$dir" | sed -e 's/\\/\\\\/g' -e 's/"/\\"/g')
keep=
[ "$CLAUDE_CODE_REMOTE" = true ] && keep=' 클라우드 세션이라 커밋해서 올려야 남는다는 것도 함께 알린다.'

printf '{"hookSpecificOutput":{"hookEventName":"%s","additionalContext":"%s"}}\n' "$event" \
"[실수 노트] $why 다음 대화의 Claude도 알아야 할 내용이면 요청한 일과 함께 $file 의 '## 실수 노트' 항목에 '- 규칙 (이유)' 한 줄로 저장한다(없으면 만든다). 이번 한 번만 해당하거나 파일 하나만 열면 바로 아는 것은 저장하지 않는다. 같은 주제가 있으면 그 줄을 고치고, 30줄을 넘기지 않는다. 비밀번호와 개인정보는 적지 않는다. 저장했으면 답 끝에 '실수 노트에 저장: ...' 한 줄로 알린다.$keep"
