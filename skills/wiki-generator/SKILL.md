---
name: wiki-generator
description: Generate, sync, and maintain concise project wiki suites for repositories. Use when the user asks to create a project wiki, scan a codebase into docs, summarize architecture, APIs, database schema, business flows, modules, conventions, update an existing wiki after code changes, or keep 07-changelog.md in sync. Enforce Vietnamese outputs unless the developer explicitly requests English.
---

# Wiki Generator

## Language Rule

Reply in Vietnamese for every output: questions, progress updates, reports, wiki content, error messages, and confirmations.

Switch to English only when the developer explicitly requests English.

## Mandatory Workflow

### 1. Request Context Before Scanning

Before reading, scanning, or editing the project, ask the developer these questions once in a single Vietnamese message:

```text
Trước khi tạo wiki, mình cần biết:

1. Wiki nên được lưu ở thư mục nào?
   Ví dụ: ./docs/wiki, ./.codex/wiki, ./wiki

2. Công nghệ/framework chính của dự án là gì?
   Nếu chưa rõ, mình sẽ tự phát hiện từ package.json, requirements.txt, go.mod...

3. Những luồng nghiệp vụ quan trọng nhất cần tập trung mô tả là gì?
   Ví dụ: auth flow, payment flow, AI scan flow, data pipeline...

4. Có module/thư mục nào cần bỏ qua không?
   Ví dụ: node_modules, .git, migrations, test fixtures...

5. Wiki mặc định sẽ viết bằng tiếng Việt. Bạn có muốn chuyển sang tiếng Anh không?
```

Wait for the developer's response before continuing.

### 2. Check For Existing Wiki

Before scanning, check whether the target wiki folder already exists and contains files.

If the folder is empty or missing, continue with full generation.

If the folder already has files, ask the developer to choose:

```text
Wiki đã tồn tại tại [folder]. Chọn cách xử lý:

A) Regenerate - ghi đè toàn bộ file wiki
B) Sync - chỉ cập nhật phần đã lỗi thời so với code hiện tại
C) Cancel - hủy thao tác
```

Wait for the choice before continuing.

### 3. Scan The Project

Scan enough of the codebase to describe the system accurately while keeping context lean.

Always ignore developer-specified folders plus these defaults: `node_modules`, `.git`, `__pycache__`, `.next`, `dist`, `build`, `venv`, `.venv`.

Read these first when present:

- Critical config: `package.json`, `requirements.txt`, `pyproject.toml`, `docker-compose.yml`, `.env.example`, `Dockerfile`
- Entrypoints: `main.py`, `app.py`, `index.ts`, `server.ts`, `App.tsx`, `_layout.tsx`
- Main router/API files
- Core models/schemas
- Core services
- Modules related to the developer's important flows

Prefer targeted search with `rg` and focused file reads over loading large files wholesale.

### 4. Generate The Wiki Suite

Create these files in the target folder:

- `README.md` - wiki index and recommended reading order
- `00-overview.md` - project name, purpose, detected tech stack, 2-level directory structure, local run commands, critical env vars
- `01-architecture.md` - layer diagram, services/modules, communication patterns, database architecture, external services, infrastructure
- `02-database.md` - tables, critical columns, relationships, notable indexes, enum types, migration tool and commands
- `03-api.md` - base URL, authentication, endpoint table, error format, rate limiting
- `04-flows.md` - developer-prioritized business flows with steps, file/function references, diagrams, edge cases
- `05-modules.md` - core modules/services, locations, responsibilities, public interfaces, dependencies, modification precautions
- `06-conventions.md` - coding style, naming, error handling, logging, adding models/endpoints/migrations, testing conventions
- `07-changelog.md` - every wiki update, including initial generation

Use this changelog format:

```markdown
| Date | Trigger | Files Updated | Sections Changed | Summary |
|------|---------|---------------|------------------|---------|
| YYYY-MM-DD | Initial wiki generation | all | all | Created project wiki from current codebase |
```

## Writing Principles

- Be concise; describe logic, design decisions, and edge cases instead of copying code.
- Quote code only when necessary, with at most 10 lines per block.
- Use tables for long lists.
- Use mermaid diagrams for complex architecture or sequence flows.
- Make each wiki file self-contained.
- Avoid explaining what names already make obvious.
- Always include concrete file paths when referencing implementations.
- Use exact dates in `07-changelog.md`.

## Sync Rules

When syncing wiki after code changes, identify affected wiki sections before editing:

| Code change type | Wiki section to update |
|---|---|
| New API endpoint | `03-api.md` -> endpoint table |
| Modified API request/response | `03-api.md` -> affected endpoint row |
| New DB table or column | `02-database.md` -> tables/columns/relationships |
| New migration | `02-database.md` -> migration tool and commands |
| New service/module | `05-modules.md` -> module entry |
| Flow logic changed | `04-flows.md` -> affected flow |
| New external service | `01-architecture.md` -> external services |
| New env variable | `00-overview.md` -> critical environment variables |
| New convention/pattern | `06-conventions.md` -> relevant convention |

Read only the relevant wiki file and section when possible. Do not reread the whole wiki unless needed.

Always append a row to `07-changelog.md` after any wiki update:

```markdown
| YYYY-MM-DD | [what changed] | [wiki file updated] | [section updated] | [one-line summary] |
```

If current code contradicts an existing wiki section, fix the drift immediately and log it with summary prefix `[DRIFT FIX]`.

## Completion Report

After creating or syncing the wiki, report in Vietnamese:

```text
Wiki đã được tạo/cập nhật tại [folder].

Files:
- README.md
- 00-overview.md
- 01-architecture.md
- 02-database.md
- 03-api.md
- 04-flows.md
- 05-modules.md
- 06-conventions.md
- 07-changelog.md

Để dùng với skill khác, hãy thêm vào prompt:
"Trước khi bắt đầu: đọc [wiki-folder]/README.md để xem index,
sau đó chỉ đọc các phần wiki liên quan đến task.
Sau khi hoàn tất: cập nhật phần wiki bị ảnh hưởng và thêm dòng vào 07-changelog.md."
```
