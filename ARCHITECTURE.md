# Mobile architecture

Wanderlust Mobile uses a feature-first, pragmatic Clean Architecture layout.

## Dependency direction

```text
presentation -> application -> domain
data ------------------------> domain
app/core -> feature composition and shared infrastructure
```

- `domain`: Pure Dart entities and repository contracts. It must not import Flutter, HTTP,
  persistence, or presentation code.
- `application`: Pure use cases and business orchestration. It may depend on domain code only.
- `data`: API/Drift implementations, DTO mapping, cache and synchronization behavior.
- `presentation`: Widgets and Riverpod controllers. UI labels, colors and icons belong here.
- `core`: Shared technical capabilities such as networking, database and search normalization.

`test/architecture/layer_boundaries_test.dart` protects the most important inner-layer rule.
New external integrations should implement a domain contract instead of being called directly
from widgets.

## State and failure policy

- Server data is synchronized into Drift and observed as streams.
- Access and refresh tokens are stored only in secure storage.
- A single in-flight refresh operation serves concurrent API requests.
- Transient image failures are not cached, so a later request can retry.
- Managed copy is loaded from `/content`, cached in Drift and rendered with bundled fallbacks.
- Presentation shows recoverable failures; domain/application code stays UI-agnostic.
