# Go review checklist

> **Load rule:** read when the diff names Go (`.go`). Carries the checklist, framework-specific checks, and this language's consumer-coverage grep patterns for the direct-consumer gate (no CodeGraph). Home: the `language-review-checklists-skill` router (SKILL.md).

## Go Review Checklist

1. Go Idioms
   - Proper package naming (lowercase, single word, no underscores)?
   - `gofmt` compliant formatting?
   - Exported names have doc comments?
   - Receiver names consistent within a type (not mixing `s` and `self`)?
   - Error messages lowercase, no trailing punctuation?
   - `go vet` clean?

2. Error Handling
   - Explicit error checking (no `_ = someFunc()`)?
   - Errors wrapped with context (`fmt.Errorf("doing X: %w", err)`)?
   - Custom error types for sentinel errors (`errors.Is`/`errors.As`)?
   - No `panic` in library code (only in `main`/tests)?

3. Concurrency
   - Goroutines properly managed (no leaked goroutines)?
   - Channels vs mutexes chosen correctly?
   - `sync.WaitGroup` used for goroutine coordination?
   - `context.Context` passed as first parameter?
   - No shared mutable state without synchronization?
   - `select` with proper default/cancel handling?

4. Interfaces
   - Small, focused interfaces (1-2 methods)?
   - Interfaces defined by consumer, not producer?
   - Implicit satisfaction (no `var _ Interface = (*Type)(nil)`)?
   - `io.Reader`/`io.Writer` patterns followed?

5. Data Structures
   - Slices pre-allocated when size known (`make([]T, 0, n)`)?
   - Maps with proper concurrency protection if shared?
   - Structs organized by field size (alignment)?
   - Proper use of value vs pointer receivers?

6. Testing
   - Table-driven tests with `t.Run` subtests?
   - Test files in same package (`_test` suffix)?
   - Benchmark tests (`BenchmarkXxx`) for hot paths?
   - `t.Parallel()` where safe?
   - Test helpers use `t.Helper()`?

7. Performance
   - No unnecessary allocations in hot paths?
   - `strings.Builder` for string concatenation?
   - `sync.Pool` for reusable allocations?
   - Proper use of `copy()` for slice operations?
   - Buffered I/O where appropriate?

### Go Framework-Specific Checks

| Framework | Key Patterns to Check |
|-----------|----------------------|
| **net/http** | Handler signatures, proper response writing, context usage, middleware pattern |
| **Gin/Echo** | Route grouping, middleware ordering, proper error handling middleware |
| **gRPC** | Proto file conventions, streaming patterns, interceptors, error codes |
| **Cobra** | Command structure, flag handling, proper help text |

### Go
- Imported packages: `grep -rn '"<pkg/path>"' --include="*.go"`
- Symbol usage: `grep -rn '\b<SymbolName>\b' --include="*.go"`
- Interface implementations: `grep -rn 'func\s.*(.*).*<InterfaceName>' --include="*.go"`
