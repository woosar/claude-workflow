---
paths:
  - "src-tauri/**/*.rs"
  - "src/**/*.{ts,tsx,js,jsx,vue,svelte}"
---

# Tauri Code Rules

- Every Tauri command gets exactly one TypeScript wrapper function, and all wrappers live in a single `src/lib/invocations.ts`. Views and components import these functions and never call `invoke` themselves.
- A wrapper is named for what it does in camelCase (`listItems`, not `items_list`), takes typed arguments and returns a typed `Promise`. The command name string appears only inside its wrapper.

```ts
// src/lib/invocations.ts
import { invoke } from "@tauri-apps/api/core";

export function listItems(folder: string): Promise<Item[]> {
  return invoke<Item[]>("items_list", { folder });
}
```
