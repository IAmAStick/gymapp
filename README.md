# GymApp

A personal offline Android gym tracker built with Flutter. The app source, tests, and development/install instructions are in [`app/`](app/README.md). Design references and SVG exports are kept alongside the app. See [`AGENTS.md`](AGENTS.md) for the implementation handoff and data-preservation requirements.

Private repository: [IAmAStick/gymapp](https://github.com/IAmAStick/gymapp).

## Penpot layout

The editable source is saved in the local Penpot workspace as **GymApp • Training flows**. It contains nine mobile frames covering the five tabs, current session in ready and live states, template creation/editing, exercise selection and creation, and the finish/override choice.

Open the Penpot file: [GymApp • Training flows](https://localhost:3449/?screen=workspace&team-id=8f485f78-5ce3-8096-8008-e05a3d2d3298&project-id=8f485f78-5ce3-8096-8008-e05a3d2fabbc&file-id=8f485f78-5ce3-8096-8008-e05a949c223e&page-id=8f485f78-5ce3-8096-8008-e05a949c223f)

## Local exports

- `GymApp-Training-Flows.svg` — nine-screen overview sheet.
- `exports/` — individual SVG vectors for each screen.

The local Penpot development server saved the editable project, but its `.penpot` archive and image export endpoints are currently returning server errors. The SVG files are generated from the Penpot frames and are available here as portable vector exports.

The bottom navigation uses vector icons rather than font glyphs. The layout dimensions and alignment checks are recorded in [Dimension-Audit.md](Dimension-Audit.md).
