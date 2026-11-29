# Rust review checklist

> **Load rule:** read when the diff names Rust (`.rs`). Carries the checklist, framework-specific checks, and this language's consumer-coverage grep patterns for the direct-consumer gate (no CodeGraph). Home: the `language-review-checklists-skill` router (SKILL.md).

## Rust Review Checklist

1. Ownership & Borrowing
   - Borrow checker satisfied without excessive cloning?
   - Lifetimes annotated where needed, elided where possible?
   - No unnecessary `Arc<Mutex<T>>` when `Rc<RefCell<T>>` suffices (single-threaded)?
   - Proper use of `Cow<str>` for borrowed/owned string flexibility?
   - `Rc`/`Arc` cycles avoided (no `Rc<RefCell>` circular references)?

2. Error Handling
   - `Result<T, E>` used instead of panics for recoverable errors?
   - `thiserror`/`anyhow` used appropriately (thiserror for libraries, anyhow for apps)?
   - Error types implement `std::error::Error`?
   - `?` operator used instead of `match` on Result?
   - No `unwrap()` or `expect()` in library code (only in tests/main)?

3. Unsafe Safety
   - `unsafe` blocks minimized and clearly documented with safety invariants?
   - Raw pointer dereferences justified?
   - No undefined behavior (aliasing violations, uninitialized memory)?
   - `unsafe` blocks reviewed with extra scrutiny?

4. Idiomatic Patterns
   - Builder pattern for complex construction?
   - `From`/`Into` traits for conversions?
   - `Iterator` trait implemented for custom iterators?
   - `newtype` pattern for domain primitives?
   - `Deref`/`DerefMut` not abused (only for smart pointers)?
   - Proper trait object (`dyn`) vs generics trade-off?

5. Concurrency
   - `Send`/`Sync` bounds respected?
   - Proper channel usage (`mpsc`, `crossbeam`)?
   - `tokio`/`async-std` patterns correct (no blocking in async)?
   - `parking_lot` vs `std::sync` chosen appropriately?
   - Lock ordering consistent to prevent deadlocks?

6. Performance
   - Zero-cost abstractions used (generics, enums, traits)?
   - No unnecessary heap allocations (`String` vs `&str`, `Vec` vs slice)?
   - `#[inline]` only where benchmarks justify?
   - Proper use of `Cow` to avoid allocations?
   - Stack allocation preferred where possible?

7. Testing
   - `#[test]` unit tests present?
   - `#[tokio::test]` for async tests?
   - Property-based testing (`proptest`) for complex logic?
   - Integration tests in `tests/` directory?
   - Doc tests for public API examples?

### Rust Framework-Specific Checks

| Framework | Key Patterns to Check |
|-----------|----------------------|
| **Tokio** | Runtime configuration, task spawning, proper `async`/`await`, channel patterns |
| **Axum** | Handler signatures, extractor usage, middleware with layers, state management |
| **Actix** | Actor patterns, message handling, supervisor strategy |
| **Clap** | Command-line argument parsing, derive vs builder patterns |

### Rust
- Use statements: `grep -rn 'use\s\+crate::<path>::<Symbol>' --include="*.rs"`
- Symbol usage: `grep -rn '\b<SymbolName>\b' --include="*.rs"`
- Trait implementations: `grep -rn 'impl\s\+<TraitName>\s\+for' --include="*.rs"`
- Macro invocations: `grep -rn '<macro_name>!' --include="*.rs"`
