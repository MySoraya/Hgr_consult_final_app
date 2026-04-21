# HGR Consult Architecture (Safe Transitional)

This project now uses a transitional professional structure that keeps all
existing functional code while preparing a clean feature-based layout.

## Layers

- `core/`: app bootstrap, router and cross-cutting concerns
- `shared/`: reusable widgets/models/services
- `features/`: domain-focused entry points (`auth`, `appointments`,
  `teleconsultation`, dashboards, etc.)

## Important

- Existing implementation files remain in place to avoid regressions.
- New files under `features/**` are compatibility entry points that re-export
  current working pages.
- Migration to fully move implementations can be done incrementally.
