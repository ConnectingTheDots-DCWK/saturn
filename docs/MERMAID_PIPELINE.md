# Mermaid pipeline (docs)

Shard of [docs CLAUDE.md](CLAUDE.md). Covers how a `.mmd` file becomes a theme-aware image. Diagram writing rules are in [DOCS_STYLE_GUIDE.md](DOCS_STYLE_GUIDE.md), section 11.

## Flow

1. `src/mmds/<name>.mmd` is the versioned source.
2. `scripts/sync_mermaid.mjs` runs first in `pnpm run dev` and `pnpm run build`. It renders `src/assets/mmds/<name>_light.svg` (Mermaid theme `default`) and `<name>_dark.svg` (theme `dark`) with `mmdc`, on a transparent background, using `puppeteer-config.json`.
3. It renders a pair only when an SVG is missing or the `.mmd` is newer than it.
4. It deletes any SVG in `src/assets/mmds/` that has no matching `.mmd`.
5. `MermaidDiagram` in `src/components/mmd_diagram.tsx` reads `data-theme` from `<html>`, observes changes with a MutationObserver, and shows the matching SVG. It loads SVGs with an absolute glob, `/src/assets/mmds/*.svg`; keep that form when moving the component.

## Usage

Import the component from the page, then pass the `.mmd` file name without its extension:

```mdx
import MermaidDiagram from "../../../components/mmd_diagram";

<MermaidDiagram name="dependency_hierarchy" alt="Module dependency tiers" />
```

The import path is relative to the page, so its depth depends on the page folder. The component opens the diagram in a modal with wheel zoom and drag.

## Environment

- `mmdc` drives headless Chrome through puppeteer. `puppeteer-config.json` passes `--no-sandbox`, so render only trusted `.mmd` input.
- Rendering needs Chrome available to puppeteer. A failed render is logged and does not stop the build (see the traps in [docs CLAUDE.md](CLAUDE.md)).
