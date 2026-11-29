# Java review checklist

> **Load rule:** read when the diff names Java (`.java`). Carries the checklist, framework-specific checks, and this language's consumer-coverage grep patterns for the direct-consumer gate (no CodeGraph). Home: the `language-review-checklists-skill` router (SKILL.md).

## Java Review Checklist

1. Java Idioms
   - Effective Java compliance (Bloch's items respected)?
   - Naming: camelCase for methods/variables, PascalCase for classes/interfaces, UPPER_SNAKE for constants?
   - Package names lowercase, no underscores, reverse-DNS style?
   - `final` used for effectively-final locals, parameters, and fields where appropriate?
   - `equals`/`hashCode`/`toString` overridden together (or none)?
   - Checkstyle/SpotBugs clean?

2. Exceptions
   - Checked vs unchecked chosen correctly (checked for recoverable, unchecked for programmer errors)?
   - No swallowed exceptions (empty `catch` blocks)?
   - Custom exception hierarchy follows `RuntimeException` base for most modern code?
   - Exceptions chained (`new X("msg", cause)`) rather than losing the cause?
   - try-with-resources used for all `AutoCloseable`?
   - No `catch (Exception e)` or `catch (Throwable t)` over-broad catches?

3. Generics & Types
   - No raw types (`List` instead of `List<String>`)?
   - Generic bounds used correctly (`<T extends Comparable<T>>`)?
   - PECS principle applied (`<? extends T>` for producers, `<? super T>` for consumers)?
   - Diamond operator `<>` used for instantiation?
   - Generic methods favored over `Object` + casts?

4. Concurrency
   - `java.util.concurrent` primitives preferred over `synchronized`/`wait`/`notify`?
   - Proper synchronization of shared mutable state (no data races)?
   - `volatile` used only for visibility flags, not atomicity?
   - `Atomic*` classes for atomic counters/references?
   - `CompletableFuture` composed correctly (no blocking joins in async chains)?
   - `ExecutorService` shut down properly (try-with-resources or `shutdown()` in `finally`)?
   - No shared mutable state across threads without synchronization?

5. Null Handling
   - `Optional<T>` used as return type for methods that may not return a value (never as field/parameter)?
   - `Objects.requireNonNull` on constructor/method parameters?
   - Null-annotations (`@NonNull`, `@Nullable`) consistent (JSR-305, JSpecify, or Spring)?
   - No `Optional.get()` without `isPresent()` check?
   - Stream pipelines null-safe (no `null` in streams)?

6. Modern Java (11+/17+/21)
   - `record` for transparent data carriers (vs manual POJO with getters/equals/hashCode)?
   - `sealed` classes/interfaces used to restrict subtypes?
   - Pattern matching for `instanceof` (`if (o instanceof Foo f)`)?
   - Switch expressions with arrow syntax and exhaustiveness (esp. with sealed types)?
   - Text blocks (`"""..."""`) for multi-line strings?
   - `var` used only where type is obvious from initializer (not for "shorter code")?

7. Streams & Collections
   - Stream chains single-purpose and side-effect-free?
   - `.collect(Collectors.toList())` produces mutable copy (or `.toUnmodifiableList()` for immutable)?
   - `EnumSet`/`EnumMap` chosen for enum-keyed collections?
   - `List.of()`/`Map.of()` for immutable literals (not `Collections.unmodifiableList`)?
   - No mutation of collection elements inside `forEach`?
   - No `.stream()` used purely for iteration (use enhanced `for` loop)?

8. Resource Management
   - try-with-resources for all `Closeable`/`AutoCloseable` (streams, connections, files)?
   - No `finalizer` methods (`finalize()`) — deprecated for removal (JEP 421, Java 18+) but NOT yet removed; verify current status before asserting removal.
   - `Cleaner` used only as last resort for native resources?
   - I/O streams properly chained and closed in correct order?
   - Connection pools (`HikariCP`) used for database access (not raw `DriverManager`)?

9. Testing
   - JUnit 5 conventions followed (`@Test`, `@BeforeEach`/`@AfterEach`, `@ParameterizedTest`)?
   - Mockito patterns clean (no over-mocking; prefer interface mocks over concrete)?
   - AssertJ fluent assertions used (`assertThat(x).isEqualTo(y)`) over JUnit `assertEquals`?
   - Test isolation (no shared mutable state across tests)?
   - Test names follow a convention (`methodName_state_expected` or `should_X_when_Y`)?
   - No production code reaching into test internals via reflection?

10. Security
    - Input validation at API boundaries (Bean Validation `@Valid`, manual checks)?
    - SQL via `PreparedStatement`/JPA named queries — never string concatenation?
    - No `Runtime.exec()` or `ProcessBuilder` with user-controlled input?
    - No hardcoded secrets, API keys, or passwords (use env vars / secret managers)?
    - XML parsing hardened against XXE (`XMLConstants.FEATURE_SECURE_PROCESSING`)?
    - Deserialization of untrusted input avoided (no `ObjectInputStream` on untrusted data)?

### Java Framework-Specific Checks

| Framework | Key Patterns to Check |
|-----------|----------------------|
| **Spring Boot** | `@Transactional` boundaries correct (not on private methods), `@RestController` signatures, `@ControllerAdvice` exception handlers, DI via constructors (not `@Autowired` on fields), proper `@RequestMapping` paths and HTTP methods, `@Service`/`@Repository` stereotypes used, configuration properties validated |
| **Quarkus** | CDI vs Spring DI (no `@Autowired`), native image compatibility (no runtime reflection), `@Blocking`/`@NonBlocking` on reactive paths, `@ConfigProperty` usage, Panache repository patterns |
| **Micronaut** | Compile-time DI (no reflection), `@Singleton` vs `@Context` scope, AOP via `@Around`, proper HTTP filters, no `@Inject` on private fields (compile-time constraints) |
| **Jakarta EE** | CDI scopes correct (`@RequestScoped`, `@SessionScoped`, `@ApplicationScoped`), JPA session management (no `LazyInitializationException`), EJB patterns (`@Stateless` vs `@Singleton`), Bean Validation on JAX-RS endpoints, proper `persistence.xml` config |

**Java Linting**: `language-linting-skill` for Checkstyle/SpotBugs/PMD command guidance and rule references.

### Java
- Imports: `grep -rn 'import\s\+.*\.<ClassName>;' --include="*.java"`
- Method calls: `grep -rn '\.<methodName>(' --include="*.java"`
- Implementations: `grep -rn 'implements\s\+.*<InterfaceName>' --include="*.java"`
- Subclasses: `grep -rn 'extends\s\+<BaseClassName>' --include="*.java"`
