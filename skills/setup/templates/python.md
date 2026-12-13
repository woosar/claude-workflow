---
paths:
  - "**/*.py"
  - "**/pyproject.toml"
  - "**/setup.cfg"
  - "**/requirements*.txt"
---

# Python Code Rules

These rules apply to anyone writing Python in this project, human or LLM. They describe the default style. A rule can be broken when there is a clear reason, and the reason should be visible in the code or the review.

The examples assume Python 3.11 or newer. `requires-python` in `pyproject.toml` decides what the project can use: on an older version, use the equivalent that exists there.

1. [Bug patterns](#1-bug-patterns): the highest priority. Check every change for these first.
2. [Loops and control flow](#2-loops-and-control-flow)
3. [Data, strings and collections](#3-data-strings-and-collections)
4. [Functions, classes, errors and resources](#4-functions-classes-errors-and-resources)
5. [Magic values](#5-magic-values)
6. [Naming](#6-naming)
7. [Project structure](#7-project-structure)

---

## 1. Bug patterns

Each of these is a real defect, never a matter of style.

**No mutable default arguments.** They are shared between calls.

```python
# Avoid
def add(item, items=[]): ...

# Prefer
def add(item, items: list | None = None):
    items = [] if items is None else items
```

The same goes for dataclass fields: `field(default_factory=list)`, never `= []`.

**Bind loop variables in closures.** Otherwise every lambda sees the final `i`.

```python
handlers = [lambda: i for i in range(3)]      # avoid
handlers = [lambda i=i: i for i in range(3)]  # prefer
```

**Compare values with `==`.** `is` is only for `None`, `True`, `False` and sentinels: `x == 0` and `s == "abc"`, not `x is 0` and `s is "abc"`, but `x is None`, not `x == None`.

**Don't swallow exceptions.** `except:` and `except Exception: pass` hide bugs, and a bare `except:` also catches `KeyboardInterrupt`. Catch the narrowest type, and log or re-raise. Keep the cause when you raise another exception inside `except`: `raise NewError(...) from err`.

**Don't change a collection while iterating over it.** `for k in d: del d[k]` raises a `RuntimeError`, and `for x in lst: lst.remove(x)` skips items. Iterate over a copy or build a new one: `d = {k: v for k, v in d.items() if keep(v)}`.

**Don't confuse falsy with missing.** `if not value:` treats `0`, `""` and `[]` as missing. When `None` is the only "missing" value, write `if value is None:`.

**Use `with` for everything that must be closed.** Files, sockets, locks, database connections and `tempfile` objects leak on the error path without it.

**Don't compare floats with `==`.** Use `math.isclose(a, 0.3)`. Money is a `decimal.Decimal`, never a float.

**Use aware datetimes.** `datetime.now(tz=UTC)`, not `datetime.now()` or `utcnow()`, which break when mixed with aware values.

**Async code:**

- `await` every coroutine. Without it, the coroutine never runs.
- Nothing inside `async def` blocks: no `time.sleep`, `requests` or blocking file I/O. Use `asyncio.sleep`, an async client and `asyncio.to_thread`.
- Keep a reference to every task from `create_task`. Otherwise it may be garbage-collected before it finishes.

**Don't shadow names.** Assigning to a builtin (`list`, `id`, `type`, `input`, `file`, `filter`, `format`, `hash`) breaks later calls in the same scope. Don't shadow imported modules or outer variables either.

**Copy deep enough.** `copy.copy`, `list(x)` and `[[0] * n] * m` share the inner objects. Use `copy.deepcopy` or `[[0] * n for _ in range(m)]`.

**Give `dict.get` its default.** `d.get(k) or default` replaces stored falsy values; `d.get(k, default)` doesn't.

**Numbers and strings:**

- `//` for integer division, not `/`.
- `s.removesuffix("abc")` to remove a suffix. `s.strip("abc")` removes any of those characters from both ends.
- `split()` splits on any whitespace, `split(" ")` on every single space. Pick the one you mean.

**Security:**

- No `eval` or `exec` on input.
- `subprocess` gets a list of arguments, never `shell=True` with an interpolated string.
- SQL gets parameters, never an f-string.
- Untrusted data is read with `json` or `yaml.safe_load`, never with `pickle` or `yaml.load`.
- Validation is `if ...: raise`, never `assert`, which disappears with `-O`.

**Check the bounds** in `range`, slices and pagination: which end is inclusive, and which is exclusive?

**Return on every path.** A function that returns a value on some paths must not fall through to an implicit `None` on others.

---

## 2. Loops and control flow

**Iterate directly, not by index.**

```python
# Avoid
for i in range(len(items)):
    use(items[i])

# Prefer
for item in items:
    use(item)
```

**Use `enumerate` when you need the index.**

```python
# Avoid
i = 1
for row in rows:
    print(i, row)
    i += 1

# Prefer
for i, row in enumerate(rows, start=1):
    print(i, row)
```

**Use `zip` to iterate in parallel,** with `strict=True` when the lengths must match.

```python
# Avoid
for i in range(len(names)):
    greet(names[i], ages[i])

# Prefer
for name, age in zip(names, ages, strict=True):
    greet(name, age)
```

**Use comprehensions instead of append loops.**

```python
# Avoid
emails = []
for user in users:
    if user.is_active:
        emails.append(user.email)

# Prefer
emails = [user.email for user in users if user.is_active]
```

- Use a generator expression when the result is consumed once: `sum(x.price for x in cart)`, not `sum([x.price for x in cart])`.
- Never nest more than two `for` clauses in one comprehension. Extract a function instead.

**Use `any` and `all` instead of flag loops.**

```python
# Avoid
found = False
for user in users:
    if user.is_admin:
        found = True
        break

# Prefer
found = any(user.is_admin for user in users)
```

**Test containers by truthiness:** `if items:`, not `if len(items) > 0:` or `if items != []:`. When `None` is the only missing value, use `is None` (section 1).

**Test membership with `in`:** `if x in {"a", "b", "c"}:`, not `if x == "a" or x == "b" or x == "c":`.

**Chain comparisons:** `if 0 <= n < 10:`, not `if 0 <= n and n < 10:`.

**Return early instead of nesting.**

```python
# Avoid
def run(user):
    if user:
        if user.is_active:
            return work(user)

# Prefer
def run(user):
    if not user or not user.is_active:
        return None
    return work(user)
```

**Try first instead of checking first** when the check can race or does the same work twice.

```python
# Avoid: two lookups
def cached(key):
    if key in cache:
        return cache[key]
    return load(key)

# Prefer
def cached(key):
    try:
        return cache[key]
    except KeyError:
        return load(key)
```

For dicts, prefer `cache.get(key)` when a default is fine.

**Unpack tuples:** `a, b = b, a` instead of a `tmp` variable, and `first, *rest = row` instead of `first = row[0]; rest = row[1:]`.

**Use `match` to dispatch on the shape of data** instead of long `isinstance` or `elif type ==` ladders.

**Use the walrus operator only to remove duplication.** `if m := pattern.search(s):` is fine, and so is assigning `m` on the line before. Don't use it to be clever inside a complex expression.

**Use `for ... else` instead of a `found` flag** when a loop searches for something. The `else` runs when the loop ends without `break`, not when the loop is empty.

**Use the ternary only for simple values.** `x = a if cond else b` is fine. Nested ternaries become `if` statements.

---

## 3. Data, strings and collections

**Let the dict handle defaults.**

```python
# Avoid
if k not in groups:
    groups[k] = []
groups[k].append(v)

# Prefer
groups = defaultdict(list)
groups[k].append(v)
```

Likewise `d.get(k, 0)`, not `d[k] if k in d else 0`.

**Count with `collections.Counter`.**

```python
# Avoid
counts = {}
for word in words:
    counts[word] = counts.get(word, 0) + 1

# Prefer
counts = Counter(words)
```

**Iterate over dicts properly:** `for k in d:`, not `for k in d.keys():`, and `for k, v in d.items():` when you need the values too.

**Merge dicts** with `a | b` or `{**a, **b}`, not with an update loop.

**Format with f-strings:** `f"Hello {name}!"`, not `+`, `%` or `.format()`. The exception is logging, which takes its arguments separately: `log.info("user %s", user_id)`.

**Build strings with `str.join`.**

```python
# Avoid
s = ""
for part in parts:
    s += part + ","

# Prefer
s = ",".join(parts)
```

**Use the string helpers:** `s.startswith("http")`, not `s[:4] == "http"`, and `removeprefix()` or `removesuffix()` instead of slicing by length.

**Slice from the end:** `lst[-1]`, not `lst[len(lst) - 1]`. Reverse with `reversed()` or `[::-1]`.

**Sort with `key`:** `sorted(users, key=lambda u: u.age)` or `key=attrgetter("age")`. Never write a sort by hand, and never use a `cmp` function. Use `max(xs, key=...)` instead of a loop.

**Records are a `dataclass`, `NamedTuple` or `TypedDict`,** not raw dicts or tuples.

```python
# Avoid
user = {"name": n, "age": a}  # fields are only strings
user = (n, a)                 # meaning depends on the position

# Prefer
@dataclass(frozen=True, slots=True)
class User:
    name: str
    age: int
```

Validate external input, such as API payloads and config, with Pydantic models and their validators, not with hand-written `isinstance` checks.

**Use enums instead of string or int constants.** Not `status = "active"` in many places, but one `class Status(StrEnum)` with `ACTIVE = "active"`.

**Use `pathlib` instead of `os.path`.**

```python
# Avoid
path = os.path.join(base, "data", name + ".csv")
text = open(path).read()

# Prefer
path = base / "data" / f"{name}.csv"
text = path.read_text(encoding="utf-8")
```

Always pass `encoding=` when you open a text file.

**Use sets for membership and dicts to deduplicate.** Build a set once instead of testing `x in big_list` in a loop. `list(dict.fromkeys(xs))` removes duplicates and keeps the order.

**Use `itertools` and `functools`** instead of your own versions: `chain`, `groupby`, `islice`, `pairwise`, `batched` (3.12), `cache` and `lru_cache`.

**Unpack in calls:** `f(*args)`, not `f(args[0], args[1])`, when it is the whole sequence.

**Check types with `isinstance(x, T)`,** not `type(x) == T`.

---

## 4. Functions, classes, errors and resources

**Use a context manager for every resource.**

```python
# Avoid
f = open(p)
data = f.read()
f.close()

lock.acquire()
update()
lock.release()

# Prefer
with open(p, encoding="utf-8") as f:
    data = f.read()

with lock:
    update()
```

Write your own with `@contextmanager` instead of paired setup and teardown calls.

**Raise and catch specific exceptions.**

- Raise a domain exception (`class UserNotFoundError(LookupError)`) or a fitting builtin (`ValueError`, `KeyError`, `FileNotFoundError`), not `Exception("not found")`.
- Signal an error by raising, not with `return -1` or `return None`.
- Keep `try` blocks minimal: only the line that can fail.

**Type public functions, in modern syntax.**

- `list[int]`, `dict[str, Any]`, `str | None` and `a | b`, not `List[int]`, `Dict[str, Any]`, `Optional[str]` and `Union[a, b]`.
- Accept abstract types and return concrete ones: `def f(items: Iterable[str]) -> list[str]`.
- No `Any` where the real type can be known.

**Make flags and options keyword-only.**

```python
# Avoid: what do the bools mean?
export(path, True, False)

# Prefer
def export(path: Path, *, overwrite: bool = False, compress: bool = False): ...

export(path, overwrite=True)
```

**Use generators for streams.** A function that builds a huge list only to have it iterated once should `yield`. Use `yield from g` instead of `for x in g: yield x`.

**Use `@property`, not `get_x()` and `set_x()`.** Without any logic, a plain attribute is enough.

**Methods that don't use `self`** become module functions, or a `@staticmethod` if they have to stay. Alternative constructors are a `@classmethod`: `def from_json(cls, ...)`.

**Implement dunder methods** instead of inventing names: `__repr__` for debugging, `__eq__` and `__hash__` (or a `dataclass`), `__len__`, `__iter__`, `__contains__`, `__enter__` and `__exit__`.

**Prefer composition and protocols to deep inheritance.** Use `typing.Protocol` for duck-typed interfaces, not an abstract base hierarchy that is used once.

**Use `logging`, not `print`,** in library and service code: `logger = logging.getLogger(__name__)` at module level, and `logger.exception("failed to load %s", path)` inside `except`.

**Guard the entry point.** No executable code at the top level.

```python
def main() -> int:
    ...


if __name__ == "__main__":
    raise SystemExit(main())
```

**Parse arguments with `argparse`, `click` or `typer`,** not by indexing `sys.argv`.

**Imports** go at the top of the module, one per line, absolute, and grouped into standard library, third-party and local. No `from x import *`. Import inside a function only to break a cycle or defer a heavy import, and say why. For a cycle, extracting the shared piece is better (section 7).

**Cache with `functools.cache` or `lru_cache`,** not with a hand-made memo dict.

**Run programs with `subprocess.run([...], check=True, capture_output=True, text=True)`,** not with `os.system` or `os.popen`.

**Keep functions small, on one level of abstraction.** If each block needs a comment such as `# step 2: parse`, extract named functions.

**No global mutable state.** Don't let functions change module-level dicts or lists. Pass the state in, or wrap it in a class.

---

## 5. Magic values

A magic value is a literal whose meaning isn't obvious from the literal itself. Give every one a name.

**These need a name:**

- Numbers with a domain meaning: `86400`, `3`, `0.15`, `1024`, `443`, `255`.
- Strings used as identifiers, states, keys or modes: `"admin"`, `"PENDING"`, `"%Y-%m-%d"`, dict keys repeated across functions.
- Status and error codes: `if resp.status == 404`, `exit(2)`.
- Indexes with a meaning: `row[3]`, `parts[2]`.
- Bit masks, offsets, buffer sizes, retry counts, timeouts and limits.
- File paths, URLs, hostnames and names of environment variables inside logic.
- The same literal in two or more places.

**These don't:**

- `0`, `1` and `-1` in plain arithmetic, as start or step, or as the index of the last element.
- `""`, `[]`, `{}`, `None`, `True` and `False` as neutral initial values.
- `2` in `x / 2` or `x ** 2` when the math explains itself.
- The input and expected values of a test.
- Literals that a keyword argument already names: `retry(times=3)`, `encoding="utf-8"`.

### What to use instead

**A module-level constant** in `UPPER_SNAKE_CASE`, typed with `Final`:

```python
# Avoid
time.sleep(86400)

# Prefer
SECONDS_PER_DAY: Final = 24 * 60 * 60
time.sleep(SECONDS_PER_DAY)
```

Prefer `timedelta(days=1)` to raw seconds where an API accepts it.

**An enum** for a closed set of states, roles or modes:

```python
# Avoid
if user.role == "admin":
    allow()

# Prefer
class Role(StrEnum):
    ADMIN = "admin"
    VIEWER = "viewer"

if user.role == Role.ADMIN:
    allow()
```

**A constant from the standard library** if there is one: `http.HTTPStatus.NOT_FOUND`, `errno.ENOENT`, `signal.SIGTERM`, `string.ascii_letters`, `math.pi`, `logging.WARNING`.

**Named fields** instead of access by index:

```python
# Avoid
price = row[3]

# Prefer
class Row(NamedTuple):
    sku: str
    name: str
    qty: int
    price: Decimal

price = Row(*row).price
```

For CSV files, `csv.DictReader` gives you the names directly.

**Configuration** for everything that depends on the environment, such as URLs, credentials and timeouts that operations may tune: a settings object (`pydantic-settings`, or a frozen dataclass loaded from the environment), not literals in the logic.

**Exceptions** instead of return codes such as `-1` (section 4).

### Naming the constant

- The name says what the value means, not what it is: `MAX_UPLOAD_BYTES`, not `TEN_MB`, and `DEFAULT_TIMEOUT_S`, not `THIRTY`.
- Put the unit in the name when the type doesn't carry it: `_S`, `_MS`, `_BYTES`, `_PERCENT`.
- Constants go at the top of the module that owns the concept. Use a `constants.py` only for those that several modules share.

---

## 6. Naming

A reader must understand what a name holds or does without reading its definition.

### Casing (PEP 8)

| Kind | Convention | Example |
|---|---|---|
| module, package | `lower_snake` | `data_loader.py`, not `DataLoader.py` |
| function, method, variable | `lower_snake` | `get_user`, not `getUser` |
| class, exception, type alias | `PascalCase` | `UserRepository`, not `user_repo` |
| exception class | ends in `Error` | `InvalidInputError`, not `BadInput` |
| constant | `UPPER_SNAKE` | `MAX_RETRIES = 5`, not `maxRetries = 5` |
| private or internal | leading `_` | `_parse_line` for a helper used only in its module |
| type variable | short `PascalCase` | `T` or `KeyT`, not `t` |

Never use `l`, `O` or `I` as a name.

### Expressiveness

**No meaningless names:** `data`, `info`, `obj`, `item`, `val`, `tmp`, `res`, `ret`, `stuff`, `thing`, `manager`, `handler`, `do_it`, `process`. Loop variables are the exception: generic names such as `item`, `entry` or `value` are fine there, as in `for item in items`.

```python
# Avoid
def process(data): ...

# Prefer
def parse_invoice_lines(csv_text: str) -> list[InvoiceLine]: ...
```

**No abbreviations,** except universal ones: `id`, `url`, `db`, `io`, and `i` and `j` as counters in short math. Write `user_count`, not `usr_cnt`, and `calculate_total_amount`, not `calc_tot_amt`.

**Single letters only in tiny scopes,** such as comprehensions and math. In a loop with a 20-line body, write `for user in users`, not `for u in users`.

**Functions are verbs, values are nouns:** `def fetch_user(user_id)`, not `def user(id)`. Don't store a function under a name that reads like a value, such as `validated = validate`.

**Booleans read as yes/no questions,** with `is_`, `has_`, `can_` or `should_`: `is_active = True`, not `active = True`, and `def has_permission()`, not `def check_permission()`, for a function that returns a bool.

**Collections are plural, single elements singular:** `users`, not `user_list`. `for users in user` is probably a bug. Mappings name both sides: `price_by_sku`, `users_by_id`.

**Put the unit in the name** when the type doesn't carry it: `timeout_s` (or a `timedelta`), not `timeout`, and `size_bytes`, not `size`.

**No type in the name.** Type hints say it already: `name`, `user` and `user_id`, not `name_str`, `user_dict` and `id_int`.

**Names match behavior.** `get_x` doesn't change anything or do heavy I/O; that is `load_x`, `fetch_x` or `compute_x`. `is_valid` doesn't raise, and `to_dict` doesn't save.

**One word per concept.** Choose `fetch_`, `get_` or `retrieve_` for the same kind of operation and use it everywhere. Before you add a name, check what the code already calls it.

**No negated booleans:** `has_items`, not `is_not_empty`, and `use_cache = True`, not `disable_cache = False`.

**No framework noise:** not `IUserService`, `UserServiceImpl`, `MyClass` or `NewHandler2`. Name the role: `UserService`, `SqlUserRepository`.

Names that shadow others are a bug pattern (section 1).

---

## 7. Project structure

This is the layout for a package. Put new code where it belongs here, and don't move existing code unless that is the task.

```text
project-root/
├── pyproject.toml          # the only source of metadata, dependencies and tool config
├── README.md
├── src/
│   └── package_name/
│       ├── __init__.py     # re-exports of the public API, no logic
│       ├── __main__.py     # entry point for `python -m package_name`
│       ├── cli.py          # parses arguments and calls domain code
│       ├── config.py       # settings loaded from the environment or files
│       ├── models.py       # dataclasses or Pydantic models
│       ├── errors.py       # the domain's exceptions
│       └── <feature>/      # one sub-package per cohesive feature
│           ├── __init__.py
│           ├── service.py
│           └── repository.py
└── tests/
    ├── conftest.py
    └── <feature>/test_service.py   # mirrors src/
```

**The package lives in `src/`,** not at the root of the repo, so tests run against the installed package and not the working directory.

**`pyproject.toml` holds the metadata,** not `setup.py`, `setup.cfg` or `requirements.txt`. Dependencies go in `[project]`, and development dependencies in `[project.optional-dependencies]` or `[dependency-groups]`. Tools such as `ruff`, `mypy` and `pytest` are configured in `[tool.*]` tables, not in separate dotfiles.

**No grab-bag modules** such as `utils.py`, `helpers.py`, `common.py` or `misc.py`. A function goes next to the feature that uses it, or into a module named for what it does, such as `text_formatting.py` or `retry.py`.

**No god modules.** A file that mixes argument parsing, I/O, business rules and models gets split by responsibility, as in the layout above.

**Dependencies point inward:** `cli → service → repository/models`, never the reverse. Domain and service code doesn't import from `cli.py` or a web framework, and models don't import services.

**No circular imports.** Extract the shared piece into its own module instead of hiding the cycle in a function-level import.

**No logic in `__init__.py`.** Put it in a named module and re-export the public names with `__all__`.

**Separate public from private.** Helpers that only one module uses start with `_`, and internal sub-packages go in `_internal/`.

**Tests** live in `tests/`, which mirrors `src/`, and are named `test_<behavior>`. Shared fixtures go in `conftest.py`. Use plain pytest functions where a unittest-style class adds nothing.

**Modules and packages don't shadow** the standard library or a dependency: no `logging.py`, `json.py`, `requests.py` or `test.py`.

**Scripts are entry points.** Instead of a standalone `script.py` with top-level code inside the package, add a `[project.scripts]` entry that calls `main()`.

**Generated files stay out of git:** `__pycache__/`, `*.pyc`, `.venv/`, `*.egg-info`, `dist/` and `.pytest_cache/` belong in `.gitignore`.

**No config or secrets in code.** Credentials, paths and URLs come from the environment through `config.py`, with example values in `.env.example`.

**Load data files inside the package** with `importlib.resources.files("package_name") / "data.json"`, not with paths built from `__file__`.
