---
paths:
  - "**/*.cs"
  - "**/*.asmdef"
  - "**/csc.rsp"
---

# C# / Unity Code Rules

These rules apply to anyone writing C# in this Unity project, human or LLM. They describe the default style. A rule can be broken when there is a clear reason, and the reason should be visible in the code or the review.

The guiding idea: **model the data first, then express behavior as operations on it.** C# lets you write almost anything as a mutable class with public fields, and Unity tutorials push you that way. Most rules below push back.

### How this compares to Rust

These rules grew out of a set of Rust rules, so some of them mention the Rust counterpart. You don't need to know Rust or have those rules to follow them. C# and Unity force three structural differences:

- **No re-exports, no module privacy.** The only real privacy boundary above a type is the **assembly**. Assembly definitions (`.asmdef`) take over the role of Rust modules plus re-exports (Rules 0, 8, 25).
- **No sum types and no ownership.** Closed hierarchies stand in for enums with data (Rule 5), and immutability stands in for ownership (Rules 10, 16, 17).
- **Unity builds your objects, not you.** MonoBehaviours have no constructors and are filled in by the serializer. This is why the Unity-specific rules (26 onward) exist: keep the engine at the edge, and keep the domain model in plain C#.

### Language baseline

Unity 6.x on Mono compiles **C# 9** against .NET Standard 2.1. Unity 6.8 / Unity 7 move to CoreCLR with .NET 10 and C# 14. These rules are written for C# 9. Where a newer feature makes a rule cheaper (`readonly record struct`, `required`, the `field` keyword), it's noted, and projects on the new runtime use it.

C# 9 caveat: `init` accessors and records need `System.Runtime.CompilerServices.IsExternalInit`, which Unity doesn't ship. Each project declares it once in its foundation assembly:

```csharp
namespace System.Runtime.CompilerServices
{
    internal static class IsExternalInit { }
}
```

---

## Rule 0 - Visibility: types are internal, fields are private, `public` is the assembly's contract

- Types are `internal` by default. `public` on a type means "part of this assembly's API". The set of `public` types **is** the re-export list from the Rust rules. Each assembly is small enough (Rule 25) that `internal` works like "visible within this module".
- Fields are **never** `public`, and never `protected`. That includes Unity-serialized fields: `[SerializeField] private`, never `public` (Rule 24).
- Members are `private` by default. Make one `public` when another type needs it. Don't sprinkle `internal` on members to shape the API, because the type's own accessibility already caps them. The exception is an `internal` constructor on a type that only its own assembly may create (typestate transitions, Rule 10).
- `protected` is rare, because classes are `sealed` by default (Rule 14).
- Tests get access through `[assembly: InternalsVisibleTo("Orders.Tests")]` in the production assembly, not by making things `public` (Rule 2).

**Why fields are never public, even without invariants:** same three reasons as in Rust (invariants, representation independence, definition vs. surface). C# softens the third reason, since turning a field into a property is source-compatible for most callers. It's still binary-breaking, it breaks `ref`/`out` uses, and in Unity it breaks serialized data (Rule 24). Write the property from the start.

**Accessors: only when needed.**

- No getter or setter by reflex. If nothing outside the type needs a value, it has no property.
- Expose values as get-only properties named after the concept: `Start`, not `GetStart()`.
- Properties are cheap and free of side effects (.NET guideline). A computation that scales with the data is a method: `Total()`, not `Total`.
- No public setters on types with invariants. Change the value through a method that validates, or replace the whole value (immutable types with `With...` methods, Rule 10).
- If an invariant spans several fields (`Start <= End`), replace the whole value instead of setting fields one by one.
- Never return a mutable internal collection. Return `IReadOnlyList<T>` / `IReadOnlyDictionary<K, V>`, and use `AsReadOnly()` when the value leaves the assembly (an `IReadOnlyList<T>` that is really a `List<T>` can be cast back).

```csharp
public sealed class Order
{
    private readonly List<OrderLine> _lines = new();

    public IReadOnlyList<OrderLine> Lines => _lines;
    public Cents Total() => _lines.Aggregate(Cents.Zero, (sum, line) => sum + line.Subtotal());
}
```

---

## Rule 1 - One type per file

Every class, struct, enum, interface and record gets its own file, named exactly after the type (`OrderLine.cs`). Unity requires this anyway for MonoBehaviours and ScriptableObjects.

**Exception: helper types are nested in the type they serve.** A helper type exists only to make another type possible or easier to use. C# gives you the right tool for this: a **nested type** can read the outer type's private members, just like a helper in the same Rust file.

```csharp
// Store.cs
public sealed class Store : IEnumerable<Item>
{
    private readonly List<Item> _items = new();

    public Enumerator GetEnumerator() => new Enumerator(this);
    IEnumerator<Item> IEnumerable<Item>.GetEnumerator() => GetEnumerator();
    IEnumerator IEnumerable.GetEnumerator() => GetEnumerator();

    // Callers name Store.Enumerator (foreach uses it, allocation-free),
    // but it only exists to iterate a Store, so it lives inside it.
    public struct Enumerator : IEnumerator<Item>
    {
        private readonly Store _store;
        private int _position;

        internal Enumerator(Store store)
        {
            _store = store;
            _position = -1;
        }

        public Item Current => _store._items[_position];
        object IEnumerator.Current => Current;
        public bool MoveNext() => ++_position < _store._items.Count;
        public void Reset() => _position = -1;
        public void Dispose() { }
    }
}
```

Typical helper types: enumerators, a type's builder (Rule 21), closed-hierarchy variants (Rule 5) and private state records. Once a helper takes on a purpose of its own, it moves to its own file.

**Placement of related code:**

- Interface implementations live in the type, which is natural in C#.
- Extension methods for a type live in `<Type>Extensions.cs`, a static class with one job (Rule 9).
- Conversions live with the type that owns them semantically, and otherwise with the target type (Rule 9).
- No `partial` classes except for generated code. A type split across files is a type that's too big.
- A feature's error types sit together in the feature folder (`OrderError.cs`).

---

## Rule 2 - Tests mirror the code they test

C# can't put tests in the same file, so we get as close as we can.

- Every production assembly `Orders` has a test assembly `Orders.Tests` with the same folder layout. A test for `Orders/Pricing/Discount.cs` lives in `Orders.Tests/Pricing/DiscountTests.cs`.
- Test assemblies see internals through `InternalsVisibleTo` (Rule 0). Tests check the internal model directly, as they would in a Rust `mod tests`.
- **EditMode tests are the default.** They run in milliseconds and test plain C# (Rule 26). PlayMode tests are only for things that need the engine's frame loop, physics or scene lifecycle.
- If you need PlayMode tests to check logic, the logic sits in the wrong place: move it out of the MonoBehaviour.
- If a test class grows much larger than the code it tests, take it as a sign the type is doing too much.

---

## Rule 3 - Using-aliases are discouraged

`using UserId = System.Int64;` adds a name and no safety. If a type deserves a name, it deserves a newtype (Rule 11).

- **Allowed:** an alias that resolves a name clash, e.g. `using Random = System.Random;` in a file that also imports `UnityEngine`. Unity and `System` collide often (`Random`, `Object`, `Debug`).
- **Allowed:** an alias that switches with a platform `#if`.
- Not allowed: aliases that just shorten generic types. Write the type, or give it a real name.

---

## Rule 4 - Use industry defaults unless there is a clear reason not to

- **Naming and API shape:** the .NET Framework Design Guidelines and Microsoft's C# coding conventions. PascalCase types and members, `_camelCase` private fields, `I` prefix on interfaces, `Try` pattern for expected failures, `Async` suffix on async methods. No `m_`, no Hungarian notation, even though Unity's own source uses it.
- **Formatting:** one `.editorconfig` at the repo root with .NET defaults. The IDE formats from it, with no per-developer settings.
- **Analysis:** `Microsoft.Unity.Analyzers` (or Rider's Unity inspections) on, with warnings treated as errors in CI. Compiler options that the rules depend on go in `csc.rsp` (Rules 18, 22).
- **Nullable reference types:** enabled in plain-C# assemblies (Rule 26). In Unity-facing assemblies they're optional, because Unity's API isn't annotated and `UnityEngine.Object` has its own idea of null (Rule 27).
- **Packages**, unless the project specifies otherwise:
  - JSON: Newtonsoft (`com.unity.nuget.newtonsoft-json`), not `JsonUtility`
  - async: `Awaitable` (Unity 6), or UniTask if the project already uses it
  - input: the Input System package
  - DI: none, constructors and one composition root (Rule 15)
  - logging: an injected logger interface, `Debug.Log` only inside its Unity implementation
  - tests: Unity Test Framework (NUnit)

Deviating is fine, but it needs a reason, not a preference.

---

## Rule 5 - Choose dispatch in this order: enum or closed hierarchy, generics, interfaces

1. **Closed set, no data per case -> `enum`,** matched with switch expressions (Rule 18).
2. **Closed set, data per case -> closed hierarchy.** C# has no enums with data. Build one from an abstract class with a **private constructor** and **nested sealed variants**. Only the nested types can derive, so the set is closed. A `Match` method gives you exhaustiveness: adding a variant changes its signature and breaks every call site, which is what Rust's exhaustive `match` gives you.

   ```csharp
   public abstract class ViewState
   {
       private ViewState() { }

       public abstract T Match<T>(
           Func<Loading, T> loading,
           Func<Failed, T> failed,
           Func<Ready, T> ready);

       public sealed class Loading : ViewState
       {
           public override T Match<T>(Func<Loading, T> loading, Func<Failed, T> failed, Func<Ready, T> ready)
               => loading(this);
       }

       public sealed class Failed : ViewState
       {
           public Failed(LoadError error) => Error = error;
           public LoadError Error { get; }

           public override T Match<T>(Func<Loading, T> loading, Func<Failed, T> failed, Func<Ready, T> ready)
               => failed(this);
       }

       public sealed class Ready : ViewState
       {
           public Ready(Inventory data) => Data = data;
           public Inventory Data { get; }

           public override T Match<T>(Func<Loading, T> loading, Func<Failed, T> failed, Func<Ready, T> ready)
               => ready(this);
       }
   }

   // Every case must be handled, or it doesn't compile
   string label = state.Match(
       loading: _ => "Loading...",
       failed: f => f.Error.Message,
       ready: r => r.Data.Title);
   ```

   Use `Match` where every case needs a decision. A type pattern (`if (state is ViewState.Failed failed)`) is fine when you only care about one case. Lambdas that capture nothing are cached by the compiler and don't allocate.

3. **Open set, concrete type matters to the caller -> generics with constraints.** Use them when you need the concrete type back, or need to avoid boxing structs (`where T : struct, IShape`).
4. **Open set -> interface.** This is the idiomatic C# default for open sets, and unlike `dyn` in Rust it costs little. The order above isn't about cost: it puts **knowing every case** first. Don't reach for an interface while you still know every implementation.

**Boundary exception:** at boundaries where implementations get swapped (hardware or device access, platform services, save storage, time, test doubles), depend on an interface from the start (Rule 15).

---

## Rule 6 - No boolean flags; use a named two-variant enum

```csharp
// Avoid
Render(doc, true);

// Prefer
public enum Layout { Compact, Expanded }
Render(doc, Layout.Compact);
```

Named arguments (`Render(doc, compact: true)`) help at the call site, but stored state and the inspector still show a bare `bool`. An enum also shows up in the inspector as a dropdown that can grow a third option later.

**Scope:** parameters, fields and serialized fields. Predicates are exempt (`IsEmpty`, `Contains(x)`, `TryGetValue`).

---

## Rule 7 - A method stays on one level of abstraction

A high-level workflow reads like a list of domain steps. This matters most for Unity message methods: `Update()` should read like a list of what happens this frame, not a wall of vector math.

```csharp
// Avoid
private void Update()
{
    var input = new Vector2(Input.GetAxis("Horizontal"), Input.GetAxis("Vertical"));
    if (input.sqrMagnitude > 1f) input.Normalize();
    _body.velocity = new Vector3(input.x, _body.velocity.y, input.y) * _speed;
    if (transform.position.y < -50f) transform.position = _spawn;
}

// Prefer
private void Update()
{
    _movement.Steer(_input.ReadMove(), Time.deltaTime);
    _respawn.CheckFall();
}
```

---

## Rule 8 - Dependencies form a DAG

**As a code rule:** assemblies form a DAG, and Unity enforces that for asmdef references. Inside an assembly, namespaces can reference each other in cycles; we don't allow that. A cycle means a boundary is in the wrong place, or a shared type needs to move down a layer.

The layers in a typical project, from bottom to top:

1. **Foundation:** newtypes, shared value types. No engine references.
2. **Domain:** feature logic in plain C#. No engine references where possible (Rule 26).
3. **Unity adapters:** MonoBehaviours, ScriptableObjects, views. They reference the domain, never the reverse.
4. **Composition root:** wires everything together (Rule 15).
5. **Editor:** editor tooling, in separate Editor-only assemblies.

**As an analysis rule:** when reviewing a whole project, start with the asmdef graph and the layers. Judge the design against them before looking at individual files.

---

## Rule 9 - Data first, then methods

- **Conversions** are a constructor, a static factory (`Percentage.TryCreate`, `Cents.FromEuros`) or an `explicit` operator. **No `implicit` conversions to or from newtypes**: they silently undo the type safety the newtype exists for. `implicit` is only for lossless widening between types of the same meaning.
- **An operation on two types of equal weight** is an instance method on one of them (`a.DistanceTo(b)`) or a static method on the type (`Point.Distance(a, b)`).
- **Behavior on foreign types** (Unity's `Vector3`, `Transform`, BCL types) goes in extension methods when it's a natural operation of that type: `VectorExtensions.Flatten(this Vector3 v)`.
- **No grab-bag static classes.** C# has no free functions, so a static class is sometimes the right place for an operation that no type owns. Name it after the operation's domain (`Ballistics`, `GridMath`), never `Utils`, `Helpers` or `Common`. A static class with mixed responsibilities is the C# version of the fake namespace.

---

## Rule 10 - Make illegal states unrepresentable

**Combinations of flags -> one closed set of valid states.**

```csharp
// Avoid: IsLoading && HasError is possible but meaningless
public sealed class View
{
    private bool _isLoading;
    private bool _hasError;
}

// Prefer: ViewState from Rule 5
private ViewState _state = new ViewState.Loading();
```

**Data that only exists in one state lives in that state.** A `Failed` view has an error, and a `Ready` view has data. There's no nullable `_error` field that is "only set when failed".

**Fields that are only valid together are grouped** into one type, and the group is nullable as a whole.

**Parse, don't validate.** Untrusted input is converted once, at the boundary, into a type that can only hold valid values. Use a private constructor and a `TryCreate` factory, or a closed result type when the caller needs to know *why* it failed.

```csharp
public readonly struct Percentage : IEquatable<Percentage>
{
    private readonly double _value; // invariant: 0.0..=100.0

    private Percentage(double value) => _value = value;

    public double Value => _value;

    public static bool TryCreate(double value, out Percentage percentage)
    {
        if (value >= 0.0 && value <= 100.0)
        {
            percentage = new Percentage(value);
            return true;
        }

        percentage = default;
        return false;
    }

    // Equality members per Rule 20
}
```

**The `default` trap:** every struct can be `default`, which bypasses the constructor. For `Percentage` that's fine, since `0.0` is valid. If zero isn't a valid value of your newtype, either define `default` as a deliberate "none" and check for it at use, or make it a class. Never let `default` be a silently invalid value.

**Typestate works with immutable types.** C# can't consume `self`, so an old reference stays usable after a transition. Immutability makes that harmless: the old `DraftOrder` is still a valid draft. Each state is its own type, later states have `internal` constructors, and operations only exist on the states where they are valid.

```csharp
// DraftOrder.cs
public sealed class DraftOrder
{
    private readonly OrderLine[] _lines;

    public DraftOrder() : this(Array.Empty<OrderLine>()) { }
    internal DraftOrder(OrderLine[] lines) => _lines = lines;

    [Pure] public DraftOrder WithLine(OrderLine line) => new DraftOrder(_lines.Append(line).ToArray());
    [Pure] public SubmittedOrder Submit() => new SubmittedOrder(_lines);
}

// SubmittedOrder.cs
public sealed class SubmittedOrder
{
    private readonly OrderLine[] _lines;

    internal SubmittedOrder(OrderLine[] lines) => _lines = lines;

    [Pure] public ApprovedOrder Approve() => new ApprovedOrder(_lines);
    [Pure] public DraftOrder Reject() => new DraftOrder(_lines);
}
```

Calling `Approve()` on a draft doesn't compile. The states can share the array because nobody mutates it.

**Where typestate stops:**

- **Mutable resources** (a connection, a file, a running animation) can't use it, because the stale reference is not harmless. Model the lifecycle as a closed state set (Rule 5) inside the owning object, and use exhaustive matching instead of guard clauses where you can.
- **State known only at runtime** (a loaded save, a collection of mixed states): wrap the states in a closed hierarchy (`AnyOrder`) as the storage form, and `Match` back into the typed form at the boundary.
- **MonoBehaviours** live for many frames and are mutated by the engine. Their state is a closed state set, not typestate.

The deciding question is the same as in Rust: **is it worth enough here that wrong code can't compile?** If the friction dominates, use the closed state set.

This rule depends on Rule 0: an invariant set up by a constructor only holds if nobody can write to the fields afterwards.

---

## Rule 11 - Domain values are newtypes, not primitives

IDs, units, money and indices into specific collections get their own `readonly struct`.

```csharp
// Avoid: nothing stops Transfer(to, from, amount)
void Transfer(long from, long to, long amount);

// Prefer
void Transfer(AccountId from, AccountId to, Cents amount);
```

```csharp
public readonly struct AccountId : IEquatable<AccountId>
{
    private readonly long _value;

    public AccountId(long value) => _value = value;

    public bool Equals(AccountId other) => _value == other._value;
    public override bool Equals(object? obj) => obj is AccountId other && Equals(other);
    public override int GetHashCode() => _value.GetHashCode();
    public override string ToString() => $"AccountId({_value})";

    public static bool operator ==(AccountId left, AccountId right) => left.Equals(right);
    public static bool operator !=(AccountId left, AccountId right) => !left.Equals(right);
}
```

The boilerplate is the price of C# 9. Copy it, or use a source generator if the project adopts one. On C# 10+ this collapses to `public readonly record struct AccountId(long Value);`, but `Value` is then public: only use the record form for newtypes without invariants.

**Unity note:** positions, directions and rotations stay `Vector3` / `Quaternion`. The engine is built around them, and wrapping every vector costs more than it buys. Newtype the *domain* values: `Health`, `Cents`, `ItemId`, `Meters` where units get mixed up.

---

## Rule 12 - No unchecked assumptions outside tests

C# has no `unwrap()`, but it has many quiet ways to say "this can't fail". They're all banned outside tests unless an invariant guarantees them:

- the null-forgiving operator `!`
- `.Value` on a `Nullable<T>` without a check
- `First()`, `Single()`, `Last()` on a sequence that could be empty
- `dict[key]` where the key might be missing (use `TryGetValue`)
- hard casts `(T)x` where `x` might be something else
- `GetComponent<T>()` without a guarantee that the component exists

When an invariant does make failure impossible, say so with an exception that states the invariant, the equivalent of `expect("...")`:

```csharp
var first = _items.Count > 0
    ? _items[0]
    : throw new InvalidOperationException("_items is non-empty: checked by constructor");
```

```csharp
[RequireComponent(typeof(Rigidbody))]
public sealed class Mover : MonoBehaviour
{
    private Rigidbody _body = null!; // invariant: RequireComponent, assigned in Awake

    private void Awake() => _body = GetComponent<Rigidbody>();
}
```

- **Inspector-assigned references** (`[SerializeField] private Rigidbody _body = null!;`) are the one standing use of `null!`. They count as an invariant only if they're checked: `OnValidate` warns in the editor, and `Awake` throws with the field name if one is missing.
- **Expected failures** (parsing input, loading files, lookups) use the `Try` pattern, or a closed result type when the caller needs the reason.
- **Exceptions are for bugs and broken invariants,** not for control flow.
- **No swallowing.** No empty `catch`, no `catch (Exception)` that logs and continues, unless this is the outermost boundary of an operation that is allowed to fail as a whole.
- If the reason in the message would be "probably fine", it's not an invariant: return a `Try` result instead.

---

## Rule 13 - Transform data with LINQ pipelines, not loops, except in hot paths

When code turns a collection into something else, write it as a LINQ pipeline:

```csharp
// Avoid
var names = new List<string>();
foreach (var user in users)
{
    if (user.IsActive)
        names.Add(user.Name.ToUpperInvariant());
}

// Prefer
var names = users
    .Where(user => user.IsActive)
    .Select(user => user.Name.ToUpperInvariant())
    .ToList();
```

- **The pipeline runs inside the type that owns the data** (Rule 9): `order.Total()`, not callers summing `order.Lines`.
- **Long lambdas get names:** move the body into a method on the element type, so the pipeline reads `.Select(line => line.Subtotal())` (Rule 7).
- **Side effects use `foreach`.** No `List<T>.ForEach`, and no side effects inside `Select`.
- **Materialize once.** Don't enumerate the same `IEnumerable<T>` twice: call `ToList()` / `ToArray()`, or take `IReadOnlyList<T>`.
- **Complex control flow may use a loop** when the LINQ version needs `Aggregate` with tuple state.

**Hot-path exception (Rule 31):** LINQ allocates enumerators and closures. In per-frame code, use `for` / `foreach` over arrays and `List<T>` instead. That's a deviation with a reason built into the rules, not a style choice.

---

## Rule 14 - Build types by composition

- **Classes are `sealed` by default.** Inheritance is opt-in and needs a reason. The two standing reasons are closed hierarchies (Rule 5) and engine base classes (`MonoBehaviour`, `ScriptableObject`, `Editor`). Sealed classes also let IL2CPP devirtualize calls.
- **No base classes for code reuse.** No `BaseEnemy : BaseCharacter : BaseEntity : MonoBehaviour`. Shared behavior goes in interfaces (with default implementations only where you control every implementor) or in a smaller type held as a field.
- **Shared data is a field holding a smaller type:**

  ```csharp
  public sealed class Machine
  {
      private readonly MachineIdentity _identity;
      private readonly AxisSet _axes;
      private readonly DeviceLink _link;
  }
  ```

- **Unity is composition-native:** a GameObject is a set of components. One component per responsibility (`Health`, `Mover`, `Targeting`), not one god-component per entity type.
- **Delegation is explicit.** If `Machine` exposes something from `AxisSet`, it does so through its own member.

---

## Rule 15 - Inject dependencies; no hidden globals

Plain C# types get their dependencies through the constructor. MonoBehaviours can't have constructors, so they get them through **one `Init` method called by the composition root**, the constructor's stand-in.

```csharp
public sealed class GameBootstrap : MonoBehaviour
{
    [SerializeField] private GameConfigAsset _config = null!;
    [SerializeField] private PlayerView _playerView = null!;

    private void Awake()
    {
        var config = _config.ToConfig();            // parsed once (Rule 24)
        var clock = new UnityClock();
        var inventory = new Inventory(config.InventorySize);

        _playerView.Init(new PlayerController(inventory, clock));
    }
}
```

- **Banned as dependency lookups:** singletons (`static Instance`), `FindObjectOfType` / `FindAnyObjectByType`, `GameObject.Find`, `Resources.Load` deep inside logic, static events, and service locators.
- **Hidden globals Unity hands you** are passed in instead of read: `Time.deltaTime` becomes a parameter (`Tick(float deltaTime)`), `UnityEngine.Random` becomes an injected random source, `Input` becomes an input interface. That's what makes the domain testable in EditMode (Rule 2).
- **At boundaries, dependencies are interfaces:** storage, network, hardware, platform services, time, randomness. No mocking framework needed.
- **Wire everything in one place:** a bootstrap scene or composition-root MonoBehaviour. No DI container by default; if a project adopts VContainer, that's a documented deviation, and the rules about not reaching for globals still hold.
- **No mutable static state,** apart from caches that are invisible to behavior (hashed property IDs, Rule 23). Read-only constants are fine.
- **Configuration lives in ScriptableObjects,** read once at startup, converted to typed config (Rule 24) and passed down.

**Across folders.** Inside one folder, types may use each other directly. When code in one folder depends on another folder (Rule 25), *how* it depends decides whether that is fine. Inject, don't construct; and prefer an interface, so that the owner of the other folder can't break you by changing their type. Where the use also crosses an assembly, the asmdef reference must exist and follow the DAG (Rule 8), so the compiler enforces part of this.

```text
Assets/_Project/
|-- Orders/                    Orders.asmdef -> Foundation
|   |-- IOrderStore.cs         the contract, owned by the consumer
|   `-- OrderService.cs        takes an IOrderStore in its constructor
|-- Persistence/               Persistence.asmdef -> Orders
|   `-- FileOrderStore.cs      implements IOrderStore
`-- Bootstrap/                 Bootstrap.asmdef -> Orders, Persistence
    `-- GameBootstrap.cs       the only place that knows both: builds FileOrderStore, injects it
```

| Use across folders | Verdict |
|---|---|
| Through an interface defined at the lowest common folder (or by the consumer) | fine: this is the goal |
| Through an interface defined inside the implementing folder or assembly | note: its owner can still change it and break you; move the interface up |
| Naming a concrete type, calling methods on an injected value, constructing a value | note: allowed, but it couples you to that folder |
| Calling a static method of a service directly | warning: it can't be injected or swapped |
| Constructing a service (`new`, `AddComponent`, `Instantiate`) | violation: have it injected; the composition root builds and wires both sides |

- **Values vs services.** Values are data: enums, newtypes (Rule 11), records and readonly structs, error types, DTOs. Anyone may construct them, like `string`. Services have behavior you might want to swap: storage, clients, engines, formatters, and the MonoBehaviours in front of them. Only services are injected.
- **An interface doesn't belong to its implementer.** If `Persistence/` defines `IOrderStore` and `Orders/` uses it, `Orders/` still depends on `Persistence/`. Across assemblies, the interface lives in the consuming assembly, which the implementer's asmdef references, or in a lower assembly that both reference, such as one next to Foundation. Never in the implementing assembly. Inside one assembly, it lives in the lowest common folder.
- **Serialized references count as injected.** A `[SerializeField]` reference wired in a scene or prefab is wiring outside the code, like the composition root. Calling methods on it is the note above. Where swapping matters, hand the view an interface through its `Init` instead.
- **Interfaces at real seams, not one per class.** A concrete type across folders is a note, not an error; add the interface where swapping or isolation actually matters (Rule 5's boundary exception).

---

## Rule 16 - Accept general, own explicitly, return read-only

C# has no ownership, so callers and callees can silently share mutable objects. These rules make ownership a visible convention.

- **Parameters take the most general form you need:** `IEnumerable<T>` if you iterate once, `IReadOnlyList<T>` if you need indexing or counts, `ReadOnlySpan<T>` for hot-path slices. Not `List<T>`.
- **A type that keeps a collection copies it.** The caller still holds a reference to what they passed in. Copying at the boundary (`_lines = lines.ToArray();`) is the C# equivalent of taking ownership.
- **Return read-only views of your own data** (Rule 0), and newly built collections when you computed them.
- **Large structs** (`Matrix4x4`, your own big value types) go in as `in` parameters on hot paths.

---

## Rule 17 - Don't share mutable state by accident

In C#, every class reference is effectively an `Rc<RefCell<T>>`: shared, mutable, checked by nobody. The Rust rule against reaching for `Rc<RefCell>` becomes a rule against relying on that.

- **Prefer immutable value objects:** `readonly struct`, classes with only readonly fields, records outside of serialized data.
- **Mutable state has one owner.** Others get read-only views, IDs or events, not the mutable object.
- **For graphs and cross-references, prefer IDs into an owning collection** over webs of object references. In Unity this matters even more: references to destroyed objects turn into fake nulls (Rule 27).
- **Threads:** the Unity API is main-thread only. Parallel data work goes through the Job System with native containers. Plain C# work can go to `Task.Run`, and comes back with `await Awaitable.MainThreadAsync()` before touching Unity objects. Shared mutable state across threads uses `lock` or `System.Collections.Concurrent`; consider channels or queues when threads mainly hand work to each other.

---

## Rule 18 - Match exhaustively on your own enums

Use **switch expressions** for enums: only they get exhaustiveness checks. Turn the check into an error and ignore the warning about unnamed values, which C# enums allow but we never create:

```text
# csc.rsp
-warnaserror:CS8509
-nowarn:CS8524
```

```csharp
// No discard arm: adding Gait.Crawl breaks compilation here
float Speed(Gait gait) => gait switch
{
    Gait.Walk => 1.5f,
    Gait.Run => 4f,
    Gait.Sprint => 7f,
};
```

- **No `_` arm on your own enums.** A discard swallows the next variant silently; without it, an out-of-range value throws at runtime.
- `switch` *statements* don't get this check. When you need statements, switch on the enum in a switch expression that returns the action, or restructure.
- **Closed hierarchies** get exhaustiveness through `Match` (Rule 5).
- Discards are fine for foreign enums and for primitives.

---

## Rule 19 - Write expressions

- **Bindings come from expressions:** switch expressions and ternaries instead of declaring a variable and assigning it in branches.
- **Minimize mutation:** `readonly` fields by default, `readonly struct` for value types, `var` locals that are assigned once.
- **Return early** with guard clauses and `is not` patterns:

  ```csharp
  if (!_repository.TryFind(id, out var user))
      return LoginResult.UnknownUser(id);
  ```

- **Pattern matching** over `is` checks followed by casts.
- `?.` and `??` for short transformations on plain C# types. **Never on `UnityEngine.Object`** (Rule 27).
- Expression-bodied members for one-liners.

---

## Rule 20 - Implement the standard interfaces and overrides

- **`ToString()` on every type**, for logs and the debugger, the equivalent of `Debug`. `[DebuggerDisplay]` where `ToString()` is meant for users.
- **Value types implement `IEquatable<T>`** with matching `Equals(object)`, `GetHashCode()`, `==` and `!=`. Without it, `Dictionary` keys and `Contains` box the struct on every call, which turns into GC pressure in Unity.
- **`IComparable<T>`** when the type has a natural order.
- **`IDisposable`** for anything holding a native resource, a subscription or a native container.
- **`IEnumerable<T>`** for collection-like types, with a struct enumerator if they're used in hot paths (Rule 1 example).
- **No `ICloneable`.** Immutable types don't need cloning; mutable ones get an explicit copy method that says what's copied.
- **Default values:** see the `default` trap in Rule 10. A parameterless constructor that produces an invalid object breaks Rule 10.

---

## Rule 21 - Builders only where C# doesn't already cover it

C# has named and optional arguments and object initializers, so builders are rarer than in Rust.

- Required parameters go in the constructor. Optional ones are optional parameters with sensible defaults, or `init` properties on types without cross-field invariants.
- **Use a builder** when several optional parts need joint validation, or when construction is staged. `Build()` validates and returns a `Try` result if construction can fail.
- **Unity-side authoring data** (inspector-filled ScriptableObjects) is the designer-facing builder: it gets converted and validated once (Rule 24).

---

## Rule 22 - Mark results that must not be ignored

C# has no `#[must_use]`, so we use the closest tools:

- `[Pure]` on methods whose return value is the whole point: `With...` methods, typestate transitions, `Normalized()`. Rider flags ignored results. Use `System.Diagnostics.Contracts.PureAttribute`, which works in engine-free assemblies. `[MustUseReturnValue]` from JetBrains.Annotations (shipped inside `UnityEngine`) is fine in Unity-facing assemblies.
- **Tasks and Awaitables are always awaited or explicitly handed off.** Make an un-awaited call an error with `-warnaserror:CS4014` in `csc.rsp`. Fire-and-forget goes through one explicit helper (or UniTask's `Forget()`) that logs exceptions.
- **Immutable types make this matter:** `order.WithLine(line);` on its own line does nothing, so it must be flagged.

---

## Rule 23 - `unsafe`, reflection and string lookups only with a written justification

- **"Allow unsafe code" is off** in every asmdef except one dedicated low-level assembly. Every `unsafe` block there has a `// SAFETY:` comment, and the assembly exposes a safe API.
- **String-based engine APIs are Unity's unchecked code.** They skip the compiler the same way `unsafe` does. Banned:
  - `SendMessage`, `BroadcastMessage`, `Invoke("MethodName")`, `StartCoroutine("Name")`
  - `GameObject.Find("name")`, tag strings scattered across code
  - string parameters to `Animator` and `Material`. Hash them once:

    ```csharp
    private static readonly int SpeedId = Animator.StringToHash("Speed");
    private static readonly int TintId = Shader.PropertyToID("_Tint");
    ```

- **Tags and layers** go through one generated or hand-written constants class, never inline strings.
- **Reflection** is for editor tooling and serialization infrastructure, not for gameplay.

---

## Rule 24 - Serialized data is a contract; domain types stay out of it

Unity's serializer is a wire format you're using all the time: every scene, prefab and asset stores your **field names**. And like serde's `Deserialize`, it builds objects without calling constructors, which bypasses every invariant.

- **Serialized field names are API.** Renaming one silently loses data in every scene and prefab. Rename with `[FormerlySerializedAs("oldName")]` and keep it until all assets are re-saved.
- **Prefer explicit `[SerializeField] private` fields** over `[field: SerializeField]` on auto-properties. The latter serializes as `<Name>k__BackingField`, which ties the data to the property name and shows up badly in the inspector.
- **Authoring types are the DTOs.** Inspector-facing fields on MonoBehaviours and ScriptableObjects, plus `[Serializable]` structs, are the stable boundary type. They don't carry invariants. They're converted into domain types **once**, in `Awake` or the composition root, through a validating factory (parse, don't validate):

  ```csharp
  [CreateAssetMenu(menuName = "Config/Game")]
  public sealed class GameConfigAsset : ScriptableObject
  {
      [SerializeField] private int _inventorySize = 20;
      [SerializeField] private float _dropChancePercent = 10f;

      public GameConfig ToConfig()
      {
          if (!InventorySize.TryCreate(_inventorySize, out var size))
              throw new InvalidOperationException($"{name}: inventory size {_inventorySize} is out of range");
          if (!Percentage.TryCreate(_dropChancePercent, out var dropChance))
              throw new InvalidOperationException($"{name}: drop chance {_dropChancePercent} is out of range");

          return new GameConfig(size, dropChance);
      }

      private void OnValidate()
      {
          // Same checks, logged as warnings, so designers see problems in the editor
      }
  }
  ```

- **Save files and network messages** get explicit DTOs with a version field. Never serialize domain types or MonoBehaviours directly. Their serialized shape is a contract, and changing it is treated as a breaking change.
- **`[SerializeReference]`** stores type names. Renaming or moving the class needs `[MovedFrom]`. Use it deliberately.
- **Records don't go in Unity-serialized data** (Unity's serializer doesn't support them). Use them for runtime-only types.

---

## Rule 25 - Deep folder hierarchies, assemblies as the encapsulation boundary

C# has no per-folder privacy, so the Rust rule splits in two: **folders and namespaces** give the structure, and **assemblies** give the encapsulation.

```text
Assets/_Project/
|-- Foundation/                Foundation.asmdef (no engine references)
|-- Orders/                    Orders.asmdef -> Foundation
|   |-- Order.cs
|   |-- OrderLine.cs
|   `-- Pricing/
|       |-- PricingEngine.cs
|       |-- Discount.cs        internal: never seen outside Orders
|       `-- TaxRule.cs
|-- Orders.Unity/              Orders.Unity.asmdef -> Orders (MonoBehaviours, views)
|-- Bootstrap/                 Bootstrap.asmdef -> everything (composition root)
|-- Editor/                    Editor-only asmdefs
`-- Tests/
    |-- Orders.Tests/          EditMode
    `-- Orders.Unity.Tests/    PlayMode, only where needed
```

- **Feature folders, not type folders.** `Orders/` holds the code for orders, not `Scripts/`, `Managers/`, `Controllers/`. Art, prefabs and audio can keep their own top-level folders; code follows features.
- **Namespaces mirror folders** (`Project.Orders.Pricing`). Set the root namespace in each asmdef, and keep Rider's namespace/folder inspection on.
- **One asmdef per composition that deserves a privacy boundary,** not one per folder. Inside an assembly, a subfolder is structure only; `internal` is what hides `Discount` from the rest of the project.
- **Domain assemblies set `noEngineReferences`** where they can. The compiler then guarantees the domain doesn't touch Unity (Rule 26).
- **The tree follows the DAG** (Rule 8). Deeper folders are building blocks; higher folders orchestrate them. Inside one folder, types may use each other and anything below them: `PricingEngine` uses `Discount` freely. Code that leaves its folder (up two or more levels, then down into another branch) crosses a boundary, and Rule 15's rules for crossing folders apply. Where it also crosses an assembly, the asmdef reference has to exist and follow the DAG, so the compiler enforces part of it.
- **Shared things live at the lowest common parent.** An interface or value type that several folders use is defined in the lowest folder that contains all of its users, in its own file next to those folders, not inside one of them. If only `Orders/Pricing/` and `Orders/Shipping/` share it, it goes in `Orders/`, not in `Foundation/`. Across assemblies, it goes in an assembly every user can see: for an interface, the consumer's own assembly (Rule 15); otherwise a lower one they all reference, such as `Foundation/`. No `Interfaces/` or `Types/` bucket folders: one type per file (Rule 1), named after what it is.
- **The structure emerges.** Same triggers as in Rust: as soon as you can name a group of files that belong together more closely than to the rest, they become a subfolder. More than about seven files at one level almost always hides such a group. A subfolder whose internals others keep reaching into becomes its own assembly.

---

# Unity-specific rules

These have no Rust counterpart. They exist because the engine owns object creation, lifetime and the frame loop.

## Rule 26 - MonoBehaviours are thin adapters; the model is plain C#

A MonoBehaviour translates between the engine and the domain: it reads input and engine state, calls domain methods, and writes the results back to transforms, renderers and UI. It holds no rules of its own.

```csharp
public sealed class PlayerView : MonoBehaviour
{
    [SerializeField] private Transform _visual = null!;

    private PlayerController? _controller;

    public void Init(PlayerController controller) => _controller = controller;

    private void Update()
    {
        if (_controller is null)
            return;

        var state = _controller.Tick(Time.deltaTime);
        _visual.localPosition = state.Position;
    }
}
```

- Domain logic (`PlayerController`, `Inventory`, `Order`) lives in assemblies without engine references, is built with constructors, and is tested in EditMode.
- A MonoBehaviour with more than a few lines of logic in its message methods is hiding a domain type. Extract it.
- `Init` is called once, by the composition root (Rule 15). A second call is a bug and may throw.

## Rule 27 - Respect Unity's null

`UnityEngine.Object` overrides `==`: a destroyed object compares equal to `null` even though the C# reference isn't null. `?.`, `??`, `is null` and `is not null` skip that override and see a live reference to a dead object.

- **On anything deriving from `UnityEngine.Object`,** compare with `== null` / `!= null` or the implicit bool (`if (_target)`). Never `?.`, `??`, `??=`, `is null` or `is not null`.
- **Cached references can die.** A reference held across frames to another object's component must be re-checked or replaced by an ID (Rule 17).
- This is another reason for Rule 26: plain C# types have normal null semantics and nullable reference types work properly for them.

## Rule 28 - Lifecycle methods have fixed jobs

- **`Awake`:** initialize yourself, cache your own components. Don't touch other objects.
- **`OnEnable` / `OnDisable`:** subscribe and unsubscribe, always in pairs. Every `+=` in `OnEnable` has its `-=` in `OnDisable`.
- **`Start`:** only for work that needs other objects to be initialized, and prefer the composition root for that.
- **No Script Execution Order settings** to fix ordering bugs. An ordering dependency is a wiring problem: make it explicit in the composition root.
- **Empty message methods are deleted.** Unity calls `Update` through native-to-managed transitions even when it's empty.

## Rule 29 - Events: C# events for code, UnityEvents for designers

- **Code-to-code notification** uses C# `event Action<T>` (or a small observer interface). It's typed, refactorable and visible in Find Usages.
- **`UnityEvent`** is only for hooks a designer wires in the inspector. Wiring through the inspector is invisible to the compiler and to code search, so it's the inspector's tool, not ours.
- **No static events.** They're global state (Rule 15) and leak subscribers across scene loads.
- **Event payloads are immutable** (Rule 17).

## Rule 30 - Async work is tied to a lifetime

- **`Awaitable` (or UniTask) over coroutines** for new code. Coroutines are fine for simple timed sequences in existing code.
- **Every async operation takes a `CancellationToken`,** usually `destroyCancellationToken` on a MonoBehaviour. Code that keeps running after its owner is destroyed is the async version of a dangling pointer.
- **`async void`** only on Unity message methods and UI event handlers. Everything else returns `Awaitable` / `Task` and is awaited (Rule 22).
- **After an `await`, re-check Unity objects** you hold (Rule 27). The world may have changed while you waited.

## Rule 31 - Per-frame code doesn't allocate

Anything that runs every frame (`Update`, `FixedUpdate`, `LateUpdate`, physics callbacks and everything they call) produces no garbage. GC spikes show up as frame hitches, and Unity's incremental GC softens them but doesn't make them free.

- No LINQ, no capturing lambdas, no `string` concatenation or interpolation (except behind a disabled log level), no `new` on classes, no boxing (Rule 20).
- `foreach` over `List<T>` and arrays is fine (struct enumerators). `foreach` over an `IEnumerable<T>` interface is not.
- Reuse buffers: `Physics.RaycastNonAlloc`, `GetComponents(List<T>)`, pooled lists.
- Pool objects that are spawned often (`UnityEngine.Pool.ObjectPool<T>`).
- **Verify, don't guess:** the Profiler's GC Alloc column is the judge. Code outside the frame loop follows the normal rules, LINQ included.

## Rule 32 - Editor code stays out of the player

- Editor tooling lives in Editor-only asmdefs, not behind `#if UNITY_EDITOR` scattered through runtime code.
- `#if UNITY_EDITOR` in a runtime type is allowed for small, contained cases (`OnValidate` helpers, gizmos) and always with an `#else` path that compiles.
- Editor code follows the same rules as runtime code. Tools are code people depend on, too.
