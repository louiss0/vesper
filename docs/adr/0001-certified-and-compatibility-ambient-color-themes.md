# Certified and compatibility ambient color themes

Status: accepted

The project will offer 50 selectable ambient color themes without changing the curated structural-theme model: 44 certified ambient color themes defined by this project plus the 6 ambient color themes already built into Nocterm. The certified themes will be exposed as immutable, color-only, top-level `TuiThemeData` constants in a separate public themes library; forms themselves remain color-blind and consuming applications continue to supply the ambient theme through `TuiTheme` or `NoctermApp`.

Certified ambient color themes must satisfy strict quality gates: semantic adaptation and hand review rather than blind palette copying, 4.5:1 contrast for semantic text pairs after ANSI-256 quantization, color-vision-deficiency simulation with a documented CIEDE2000 separation threshold, verified strict-permissive licensing, and meaningful visual distinctness. The six Nocterm themes are compatibility ambient color themes: they count toward the 50 and are documented as selectable, but they remain upstream-controlled and are exempt from the certified quality gates because changing or redefining them would fork their established visual identity.

A metadata-rich runtime catalog, generated structural permutations, mutable theme refinement, and direct form color parameters were rejected. Runtime code stays color-only; provenance lives in non-runtime audit data and documentation. Certified constant names and exact colors are immutable once published, so the final list requires explicit maintainer approval before release.
