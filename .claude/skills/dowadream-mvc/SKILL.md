---
name: dowadream-mvc
description: "이름을 받아 Flutter MVC 파일(model, service, controller, page)을 템플릿으로 생성합니다. 사용법: /dowadream-mvc home"
argument-hint: "[이름]"
---
# dowadream-mvc

생성할 이름: `$ARGUMENTS`

## 규칙

1. 이름이 비어 있으면 파일을 만들지 말고 이름을 물어본다.
2. 이름을 두 형식으로 바꾼다. (예: `user profile` → `user_profile`, `UserProfile`)
   - `{{snake_name}}`: snake_case
   - `{{PascalName}}`: PascalCase
3. `${CLAUDE_SKILL_DIR}/templates/`의 템플릿을 읽고 두 값을 치환해 아래 위치에 만든다.

| 템플릿 | 생성 위치 |
|---|---|
| `model.dart.tmpl` | `lib/{{snake_name}}/models/{{snake_name}}_model.dart` |
| `service.dart.tmpl` | `lib/{{snake_name}}/services/{{snake_name}}_service.dart` |
| `controller.dart.tmpl` | `lib/{{snake_name}}/controllers/{{snake_name}}_controller.dart` |
| `page.dart.tmpl` | `lib/{{snake_name}}/pages/{{snake_name}}_page.dart` |

4. 같은 파일이 이미 있으면 덮어쓰기 전에 사용자에게 확인한다.
5. page의 Material import는 `lib/main.dart`가 쓰는 패키지와 맞춘다.
6. `lib/main.dart`는 사용자가 요청할 때만 수정하고, `lib/` 바로 아래에서 옮기지 않는다.
7. 생성 후 `flutter analyze`를 실행하고, 만든 파일 목록과 분석 결과를 보고한다.
