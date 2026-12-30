#!/bin/sh
# Claude에게 짧은 안내를 덧붙인다. 해당이 없으면 아무것도 출력하지 않아 토큰을 쓰지 않는다.
#  - "모드1" / "모드2"라고 하면 깊게 생각하기를 켜고 끈다(실제 생각 깊이는 mode.ts가 올린다)
#  - 지적이 보이거나 명령을 여러 번 돌리며 헤매면 실수 노트에 적으라고 알린다
# 다른 프로그램(jq, node, python) 없이 sh, sed, grep만 쓴다.
event=$1
input=$(cat)
out=

field() { printf '%s' "$input" | tr '\n' ' ' | sed -nE 's/.*"'"$1"'"[[:space:]]*:[[:space:]]*"(([^"\\]|\\.)*)".*/\1/p'; }
has() { printf '%s' "$1" | grep -qiE "$2"; }

id=$(field session_id | tr -cd 'A-Za-z0-9-')
base="${TMPDIR:-/tmp}/mistake-note-$id"

mode_in() { # 말한 모드 번호를 출력. mode.ts의 START, END, ASK와 같은 규칙
  if has "$1" '(모드|mode)[[:space:]]*[12][[:space:]]*(\?|？|뭐|뭔|무슨|차이|설명|켜졌|켜져)'; then return; fi
  for n in 1 2; do
    if has "$1" "^[[:space:]]*(모드|mode)[[:space:]]*$n([[:space:]]|로|으로|켜|[,.!:~]|\\\\n|\$)"; then echo $n; return; fi
  done
  for n in 1 2; do
    if has "$1" "(모드|mode)[[:space:]]*$n[[:space:]]*(로|으로)?[[:space:]]*((켜|해|바꿔|전환|전환해|진행해|하자|가자)(줘)?)?([[:space:].!~]|\\\\n)*\$"; then echo $n; return; fi
  done
}

why=
if [ "$event" = UserPromptSubmit ]; then
  text=$(field prompt)
  mode=$(mode_in "$text")
  if [ -n "$mode" ] && [ -n "$id" ]; then
    if [ "$mode" = 1 ]; then : >"$base.deep"; name='모드1(깊게)'; else rm -f "$base.deep"; name='모드2(보통)'; fi 2>/dev/null
    out="[모드] $name 로 바뀌었다. 답 첫 줄에 '$name'라고 적는다. 메시지에 다른 요청이 없으면 그 한 줄만 답한다. "
  fi
  [ -n "$id" ] && [ -f "$base.deep" ] && out="$out[모드1] 요청 뒤의 목적과 빠진 조건까지 따져 보고, 방법을 둘 이상 견줘 고른다. 만든 뒤 처음 보는 사람 눈으로 다시 검토해 틀린 곳과 아쉬운 곳을 고치고 나서 보여준다. 요청 범위는 늘리지 않고 그 안의 완성도를 높인다. "
  has "$(printf '%s' "$text" | sed -e 's/아니면//g' -e 's/아니어도//g')" '아니[ ,.]|아니라|아닌데|말라고|하지 ?마|쓰지 ?마|넣지 ?마|넘기지 ?마|빼라고|말고|왜 자꾸|왜 또|몇 번|또 그러|앞으로|항상|절대|매번|다음부터|이제부터|기억해|잊지 ?마|틀렸|잘못|빼먹|(^|[^a-z])(don.?t|always|never|wrong|remember|from now on|i said|i told you|stop [a-z]+ing)([^a-z]|$)' &&
    why='방금 메시지에 지적, 취향, 알아야 할 사실이 있을 수 있다.'
elif [ -n "$id" ] && echo x >>"$base" 2>/dev/null && [ "$(grep -c x "$base")" -eq 4 ]; then
  why='명령을 여러 번 돌리고 있다. 시행착오로 알아낸 실행 방법이나 숨은 준비물이 있으면, 다음에 한 번에 되도록 통한 명령을 그대로 적는다.'
fi

if [ -n "$why" ]; then
  dir=$(git rev-parse --show-toplevel 2>/dev/null) || dir=$(pwd)
  link=
  [ -f "$dir/CLAUDE.md" ] && ! grep -q '@AGENTS\.md' "$dir/CLAUDE.md" && link=" CLAUDE.md 맨 위에 '@AGENTS.md' 한 줄도 넣는다(그래야 함께 읽힌다)."
  keep=
  [ "$CLAUDE_CODE_REMOTE" = true ] && keep=' 클라우드 세션이라 커밋해서 올려야 남는다는 것도 함께 알린다.'
  file=$(printf '%s/AGENTS.md' "$dir" | sed -e 's/\\/\\\\/g' -e 's/"/\\"/g')
  out="$out[실수 노트] $why 다음 대화의 AI도 알아야 할 내용이면 요청한 일과 함께 $file 의 '## 실수 노트' 항목에 '- 규칙 (이유)' 한 줄로 저장한다(없으면 만든다).$link 이번 한 번만 해당하거나 파일 하나만 열면 바로 아는 것은 저장하지 않는다. 같은 주제가 있으면 그 줄을 고치고, 30줄을 넘기지 않는다. 비밀번호와 개인정보는 적지 않는다. 저장했으면 답 끝에 '실수 노트에 저장: ...' 한 줄로 알린다.$keep"
fi

[ -n "$out" ] || exit 0
printf '{"hookSpecificOutput":{"hookEventName":"%s","additionalContext":"%s"}}\n' "$event" "$out"
