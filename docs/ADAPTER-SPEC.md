# Simulation Platform — Adapter Interface Specification

> 中文摘要：本文档定义了仿真平台如何把外部求解器（GMAT、NRLMSIS 等）接入进来的接口规范：
> 统一的时间/坐标系/单位约定、Python 适配层架构、UI 与后端的数据契约，以及首个
> 「碎片轨道 + 大气密度」演示的耦合流程。Codex 应按本规范实现适配器和界面联调。
> 不要另起炉灶定义新的格式；本文档是唯一权威契约。

## 1. Architecture

```
Godot UI (SimWorkbench)          Python orchestration service         External solvers
┌─────────────────────┐  HTTP   ┌──────────────────────────┐  CLI     ┌──────────────┐
│ palette / canvas /  │  JSON   │ workflow runner          │ ───────▶ │ GMAT.exe     │
│ parameters / results│ ──────▶ │ - validates connections  │          │ (R2026a)     │
└─────────────────────┘         │ - runs adapters in order │  Python  ├──────────────┤
                                │ - converts frames/units  │  import  │ nrlmsise00   │
                                └──────────────────────────┘ ───────▶ │ (0.1.2)     │
                                                                      └──────────────┘
```

- The UI never calls solvers directly. It sends a **workflow request** to the Python
  service and receives **results JSON**.
- Each solver is wrapped by a Python **adapter** class that implements `AdapterBase`.

## 2. Environment (already installed on this machine)

| Component | Location |
|---|---|
| Python 3.12 | `C:\Users\zhang\AppData\Local\Programs\Python\Python312\python.exe` |
| `nrlmsise00` | version 0.1.2 (verified: 550 km, F107=150, Ap=4 → 2.29e-13 kg/m³), with `numpy` 2.5.5 |
| GMAT | `C:\Users\zhang\Documents\仿真平台\GMAT\` (R2026a, zip extracted; executable inside `bin\`) |

Run GMAT from a script headlessly with:
`"C:\Users\zhang\Documents\仿真平台\GMAT\bin\GmatConsole.exe" --run <script.script>`

**Verified GMAT R2026a facts (do not relearn these the hard way):**

- Script files must be **CRLF** line endings; `--run <file>` is the batch mode flag.
- **Do not write `EndMissionSequence`** — R2026a misparses it as a GmatFunction call
  and aborts the run. End the script after the last `Propagate` command.
- Disable drag with `fm.Drag.AtmosphereModel = None;` (the old `fm.Drag = Off;`
  is rejected). `fm.SRP = Off;` still works.
- `rf.Spacecraft` is no longer a permitted ReportFile field; `rf.Add = {...}` alone
  is enough.
- A working reference script (7100 km circular LEO, 1 h propagation, J2000 report)
  is at `C:\Users\zhang\Documents\仿真平台\GMAT\test_orbit.script` — verified end-to-end.

## 3. Canonical units and frames

| Quantity | Unit | Notes |
|---|---|---|
| time | ISO 8601 UTC string, e.g. `"2026-12-03T00:00:00Z"` | GMAT epoch default `UTCModJulian`; convert with `GMAT.ElapsedSecs` |
| position | meters, ECI **MJ2000Eq** (J2000 equatorial) | GMAT default frame; never mix with ECEF without conversion |
| velocity | m/s, same frame | |
| geodetic lat/lon | degrees (−90..90, −180..180), altitude in **m** above ellipsoid (WGS84) | required input for NRLMSIS |
| atmospheric density | kg/m³ | output of NRLMSIS. **The `nrlmsise00` 0.1.2 wrapper returns densities only, in g/cm³ at index 5 of the row tuple — multiply by 1000.** Use `method='gtd7d'` so anomalous oxygen (index 8) is included. |
| temperature | K | `nrlmsise00` 0.1.2 does **not** return temperatures in the wrapper output (verified: row length 9, densities only). Omit temperature from the first demo; add it later via the underlying gtd7 call if needed. |
| drag area-to-mass | m²/kg | user parameter of the drag model |
| Cd | dimensionless | user parameter |
| acceleration | m/s², ECI | drag model output |

**Frame conversion (ECI → ECEF)** for atmosphere lookup: rotate by Greenwich mean
sidereal time (GMST) about the Z axis:
`r_ecef = Rz(gmst) · r_eci`. NRLMSIS needs geodetic lat/lon/alt, which are computed
from the ECEF position (WGS84).

## 4. Data contract between UI and Python service

Request (HTTP POST `http://127.0.0.1:8765/run`, JSON):

```json
{
  "workflow": ["gmat_orbit", "nrlmsis", "drag"],
  "parameters": {
    "gmat_orbit": {
      "altitude_km": 550.0,
      "inclination_deg": 51.6,
      "area_to_mass": 0.01,
      "epoch": "2026-12-03T00:00:00Z",
      "duration_days": 1.0
    },
    "nrlmsis": {"f107": 150.0, "ap": 4.0}
  }
}
```

Response:

```json
{
  "status": "ok",
  "points": [
    {"t": "2026-12-03T00:00:00Z", "x": 1.2e6, "y": 2.3e6, "z": -6.5e6,
     "vx": 7.6e3, "vy": -1.2e3, "vz": 3.4e2,
     "alt_km": 550.0, "rho": 4.2e-13, "temp_k": 900.0,
     "drag_m_s2": 1.1e-6}
  ],
  "summary": {"min_alt_km": 549.8, "max_rho": 4.5e-13}
}
```

The UI displays this as a table and as time-series curves
(altitude vs time, density vs time, drag vs time).

## 5. AdapterBase (Python) — the contract every adapter must implement

```python
class AdapterBase:
    model_id: str              # e.g. "gmat_orbit"
    model_name: str            # e.g. "GMAT Debris Orbit"
    category: str              # "astrodynamics" | "atmosphere" | "forces"
    inputs: dict               # name -> {"unit": str, "default": float, "min": float, "max": float}
    outputs: list[str]         # field names produced in the result stream

    def validate(self, params: dict) -> list[str]:  # return list of errors ([] = ok)
        ...

    def run(self, params: dict, context: dict) -> dict:
        # context carries upstream results (e.g. ephemeris points)
        ...
```

Rules:

- Adapters exchange data **only through the standard fields in section 3**.
  Every value crossing an adapter boundary must carry the unit/frame declared above.
- `run()` must be deterministic-ish: record the exact solver version and parameters
  used, and include them in the response (`versions` block) so runs are reproducible.
- Adapters must not open GUI windows. Solver subprocesses run headless; capture
  stdout/stderr into the run log.
- Model palette metadata in the Godot UI must be generated from the same
  `inputs`/`outputs` dicts (single source of truth), not hand-duplicated.

## 6. First demo: debris orbit + atmosphere (sequential coupling)

This is the milestone to build first. Keep it **sequential** (one-way) before
attempting real-time two-way coupling:

1. **GMAT adapter**: generate a `.script` for a circular LEO debris orbit
   (altitude/inclination from UI), propagate `duration_days`, write an ephemeris
   report (columns: time, x, y, z, vx, vy, vz in MJ2000Eq). Parse the report file.
2. **NRLMSIS adapter**: for each ephemeris point (or every Nth point to save time):
   convert ECI→ECEF→geodetic, call
   `msise_model(dt, alt_km, lat_deg, lon_deg, f107a, f107, ap, method='gtd7d')`,
   take `out[0][5] * 1000.0` as total density in kg/m³. (`out[0]` is the row;
   indices 0–8 are species number densities plus total density.)
3. **Drag adapter**: `a_drag = -0.5 * rho * Cd * (A/m) * v_rel * |v_rel|` in ECI,
   accumulate per point. (Atmosphere co-rotates with Earth; for the first demo,
   assuming a non-rotating atmosphere is acceptable — document it in the UI note.)
4. **Results**: write results JSON per section 4 and (later) render curves in the UI.

Two-way coupling (drag fed back into propagation) is a later milestone; it requires
either iterated re-runs or GMAT's external-force plugin path. Do not claim two-way
coupling until it is actually implemented.

## 7. Implementation checklist for the Godot UI (in order)

1. Run button → POST the workflow JSON to `http://127.0.0.1:8765/run`;
   show "service offline" clearly if the Python service is not running.
2. Result panel: table of points + curves (alt/rho/drag vs time).
3. Until the Python service exists, the UI may use **mock data** in the exact same
   response schema (section 4) so curves and layout can be built and tested now.
4. Palette metadata (model names, parameter fields, ranges) must match section 5's
   `inputs` dicts. Do not invent new parameter names.

## 9. Backend service — IMPLEMENTED and verified

The Python orchestration service **already exists and works**:

- Path: `C:\Users\zhang\Documents\仿真平台\SimWorkbench\backend\service.py`
- Start: run `start_service.bat` in that folder, or
  `"C:\Users\zhang\AppData\Local\Programs\Python\Python312\python.exe" backend\service.py`
- Listens on `http://127.0.0.1:8765`; `GET /health`, `POST /run` (schema in section 4).
- **`GET /mock`** returns 120 schema-compliant mock points (no solver runs), and
  `POST /run` with `"mock": true` returns mock data too. Use these to build and
  test the UI curves without waiting for GMAT.

**Verified end-to-end on 2026-12-03**: 550 km / 51.6° debris orbit, 0.5 days,
460 ephemeris points → densities 2.6e-13 … 6.5e-13 kg/m³ → drag 2.6e-7 … 4.1e-7 m/s².
The altitude varies 550→563 km over the orbit because the Earth is oblate —
that is real physics, not noise.

**The UI should treat this service as the single source of truth.** Do not
reimplement GMAT/NRLMSIS calls or the frame conversions in GDScript. The UI only:
1. POSTs the workflow JSON (section 4) to `/run`;
2. renders the returned `points` as curves/table;
3. shows `summary` and `versions`.

Curves may be built first with **mock data in the same schema** (section 7.3),
then switched to the real service. The service stays compatible with that mock
because the schema is fixed.

## 10. What not to do

- Do not invent other units or frames in the UI; convert in the adapter layer.
- Do not hardcode solver paths in the UI; the Python service owns solver discovery.
- Do not run GMAT/NRLMSIS from the Godot process directly.

## 11. Coordination notes for the implementing agent (read first)

1. **The backend service already exists and is running.** `SimWorkbench\backend\service.py`
   listens on `http://127.0.0.1:8765` right now (`GET /health` returns ok).
   Do **not** write a second service on port 8765. Reuse the running one for UI
   integration. If you must experiment with your own copy inside this workspace,
   bind it to port 8766 and keep the exact endpoints/schema from section 4.
2. **The Python path in section 2 is correct.** Verify with:
   `& "C:\Users\zhang\AppData\Local\Programs\Python\Python312\python.exe" --version`
   (PowerShell). If a path check fails, the tool sandbox path handling is the
   suspect, not the installation.
3. **The Godot UI files contain valid UTF-8 Chinese text.** If Chinese strings
   look like mojibake in your shell output, that is a console display artifact.
   Do not rewrite the strings "to fix" them; re-writing with a different encoding
   is what corrupts them. Edit files as UTF-8 without BOM and keep existing
   Chinese strings unchanged.
4. Mock curves must use the exact response schema of section 4, and the UI must
   fall back cleanly when `http://127.0.0.1:8765` is offline (show
   "service offline", keep the last mock/real data).
5. Keep all UI changes in `scripts/main.gd`; do not restructure the scene or
   rename project files without being asked.
