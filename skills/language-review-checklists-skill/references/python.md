# Python review checklist

> **Load rule:** read when the diff names Python (`.py`). Carries the checklist, framework-specific checks, and this language's consumer-coverage grep patterns for the direct-consumer gate (no CodeGraph). Home: the `language-review-checklists-skill` router (SKILL.md).

## Python Review Checklist

1. PEP 8 & Style
   - Line length <= 88 (black default) or 79 (PEP 8 strict)?
   - Naming: snake_case for functions/variables, PascalCase for classes, UPPER_SNAKE for constants
   - Imports: stdlib → third-party → local, no wildcard imports
   - Docstrings present for public functions/classes (PEP 257)?

2. Type Hints
   - Function signatures have type annotations?
   - Return types specified?
   - `Optional[T]` used instead of `T | None` for Python <3.10?
   - `typing.Protocol` for structural typing over ABC where appropriate?
   - Pydantic models for API boundaries?

3. Pythonic Patterns
   - List/dict/set comprehensions over loops where appropriate?
   - Context managers (`with`) for resources?
   - Generator expressions for large data (`yield`)?
   - `dataclasses` or `attrs` instead of manual `__init__`?
   - `pathlib.Path` instead of `os.path`?
   - f-strings instead of `.format()` or `%`?

4. Error Handling
   - Specific exceptions, not bare `except:` or `except Exception:`
   - Custom exception hierarchy for the project?
   - `try/except/else/finally` used correctly?
   - No silent catches (empty `except` blocks)?

5. Security
   - No `eval()`, `exec()`, or `__import__()` with user input?
   - SQL parameterization (not string formatting)?
   - No hardcoded secrets or credentials?
   - Input validation at API boundaries?
   - `pickle.loads()` avoided for untrusted data?

6. Async & Concurrency
   - `asyncio` patterns correct (no blocking calls in async functions)?
   - `async with` for async resources?
   - Proper task cancellation and cleanup?
   - Thread safety for shared state?

7. Testing
   - pytest conventions followed?
   - Fixtures used appropriately (not over-mocked)?
   - Parametrized tests for edge cases?
   - Test isolation (no shared mutable state)?

### Python Framework-Specific Checks

| Framework | Key Patterns to Check |
|-----------|----------------------|
| **FastAPI** | Dependency injection, Pydantic models, async handlers, proper status codes |
| **Django** | ORM efficiency (select_related/prefetch_related), middleware, view patterns |
| **Flask** | Blueprint organization, proper app factory, request context |
| **SQLAlchemy** | Session management, relationship loading, migration compatibility |

**Backend Patterns**: use `civiltekk-python-backend-skill` (`scaffold` + `patterns` routes) for SQLAlchemy detached-instance bugs, Pydantic-on-JSONB pitfalls, async SSE durability, enum strategy resolution, two-phase dataclass initialization, and `global _service` singletons (prefer FastAPI `Depends()` with `app.state` lifecycle).

### Python
- Imports: `grep -rn 'from\s\+<module>\s\+import\|import\s\+<module>' --include="*.py"`
- Symbol usage: `grep -rn '\b<SymbolName>\b' --include="*.py"`
- Subclass overrides: `grep -rn 'class\s\+\w+\s*(.*<BaseClassName>' --include="*.py"`
- Decorator usage: `grep -rn '@<decorator>' --include="*.py"`
